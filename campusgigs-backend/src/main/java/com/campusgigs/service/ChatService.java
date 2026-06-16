package com.campusgigs.service;

import com.campusgigs.domain.ChatAttachment;
import com.campusgigs.domain.ChatMessage;
import com.campusgigs.domain.ChatRead;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.User;
import com.campusgigs.dto.response.ChatAttachmentResponse;
import com.campusgigs.dto.response.ChatMessageResponse;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.ChatAttachmentMeta;
import com.campusgigs.repository.ChatAttachmentRepository;
import com.campusgigs.repository.ChatMessageRepository;
import com.campusgigs.repository.ChatReadRepository;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import com.campusgigs.service.attachment.AttachmentSupport;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

@Service
public class ChatService {

    private static final int DEFAULT_PAGE_SIZE = 20;
    private static final int MAX_PAGE_SIZE = 50;

    private final ChatMessageRepository chatMessageRepository;
    private final ChatAttachmentRepository chatAttachmentRepository;
    private final ChatReadRepository chatReadRepository;
    private final ContractRepository contractRepository;
    private final UserRepository userRepository;
    private final ResourceAccessPolicy authProxy;
    private final ContractEventPublisher eventPublisher;

    public ChatService(
            ChatMessageRepository chatMessageRepository,
            ChatAttachmentRepository chatAttachmentRepository,
            ChatReadRepository chatReadRepository,
            ContractRepository contractRepository,
            UserRepository userRepository,
            ResourceAccessPolicy authProxy,
            ContractEventPublisher eventPublisher) {
        this.chatMessageRepository = chatMessageRepository;
        this.chatAttachmentRepository = chatAttachmentRepository;
        this.chatReadRepository = chatReadRepository;
        this.contractRepository = contractRepository;
        this.userRepository = userRepository;
        this.authProxy = authProxy;
        this.eventPublisher = eventPublisher;
    }

    @Transactional
    public ChatMessageResponse sendMessage(
            UUID contractId,
            String body,
            List<MultipartFile> files) {
        authProxy.requireContractParticipant(contractId);
        UUID senderId = authProxy.currentUserId();
        Contract contract = findContract(contractId);

        String cleanBody = clean(body);
        List<MultipartFile> attachmentFiles = AttachmentSupport.nonEmpty(files);
        if (cleanBody == null && attachmentFiles.isEmpty()) {
            throw new IllegalStateException("Message must contain text or an attachment");
        }
        AttachmentSupport.validate(attachmentFiles);

        ChatMessage message = new ChatMessage();
        message.setContractId(contractId);
        message.setSenderId(senderId);
        message.setBody(cleanBody);
        ChatMessage saved = chatMessageRepository.save(message);

        List<ChatAttachmentResponse> attachmentResponses =
                persistAttachments(saved.getId(), contractId, attachmentFiles);

        String senderUsername = username(senderId);
        eventPublisher.publishChatMessageSent(
                saved,
                contract.getTask().getId(),
                senderUsername,
                attachmentResponses.size());

        return ChatMessageResponse.from(saved, senderUsername, attachmentResponses);
    }

    @Transactional(readOnly = true)
    public List<ChatMessageResponse> getMessages(
            UUID contractId,
            Instant before,
            Integer size) {
        authProxy.requireContractParticipant(contractId);
        Pageable pageable = PageRequest.of(0, pageSize(size));
        List<ChatMessage> messages = before == null
                ? chatMessageRepository
                        .findByContractIdOrderByCreatedAtDesc(contractId, pageable)
                : chatMessageRepository
                        .findByContractIdAndCreatedAtLessThanOrderByCreatedAtDesc(
                                contractId, before, pageable);
        if (messages.isEmpty()) {
            return List.of();
        }
        return toResponses(contractId, messages);
    }

    @Transactional
    public void markRead(UUID contractId) {
        authProxy.requireContractParticipant(contractId);
        UUID userId = authProxy.currentUserId();
        ChatRead read = chatReadRepository.findByContractIdAndUserId(contractId, userId)
                .orElseGet(() -> {
                    ChatRead created = new ChatRead();
                    created.setContractId(contractId);
                    created.setUserId(userId);
                    return created;
                });
        read.setLastReadAt(Instant.now());
        chatReadRepository.save(read);
    }

    @Transactional(readOnly = true)
    public long unreadCount(UUID contractId) {
        authProxy.requireContractParticipant(contractId);
        UUID userId = authProxy.currentUserId();
        Instant since = chatReadRepository.findByContractIdAndUserId(contractId, userId)
                .map(ChatRead::getLastReadAt)
                .orElse(Instant.EPOCH);
        return chatMessageRepository.countUnread(contractId, userId, since);
    }

    @Transactional(readOnly = true)
    public ChatAttachment getAttachment(
            UUID contractId,
            UUID messageId,
            UUID attachmentId) {
        authProxy.requireContractParticipant(contractId);
        ChatAttachment attachment = chatAttachmentRepository.findById(attachmentId)
                .orElseThrow(() -> new ResourceNotFoundException("Attachment not found"));
        if (!attachment.getMessageId().equals(messageId)) {
            throw new ResourceNotFoundException("Attachment not found for message");
        }
        ChatMessage message = chatMessageRepository.findById(messageId)
                .orElseThrow(() -> new ResourceNotFoundException("Message not found"));
        if (!message.getContractId().equals(contractId)) {
            throw new ResourceNotFoundException("Message not found for contract");
        }
        return attachment;
    }

    private List<ChatAttachmentResponse> persistAttachments(
            UUID messageId,
            UUID contractId,
            List<MultipartFile> files) {
        List<ChatAttachmentResponse> responses = new ArrayList<>();
        for (MultipartFile file : files) {
            ChatAttachment attachment = new ChatAttachment();
            attachment.setMessageId(messageId);
            attachment.setFileName(AttachmentSupport.fileName(file));
            attachment.setContentType(file.getContentType());
            attachment.setFileSize(file.getSize());
            attachment.setData(AttachmentSupport.bytes(file));
            ChatAttachment savedAttachment = chatAttachmentRepository.save(attachment);
            responses.add(new ChatAttachmentResponse(
                    savedAttachment.getId(),
                    savedAttachment.getFileName(),
                    savedAttachment.getContentType(),
                    savedAttachment.getFileSize(),
                    "/api/v1/contracts/" + contractId
                            + "/messages/" + messageId
                            + "/attachments/" + savedAttachment.getId()));
        }
        return responses;
    }

    private List<ChatMessageResponse> toResponses(
            UUID contractId,
            List<ChatMessage> messages) {
        List<UUID> messageIds = messages.stream()
                .map(ChatMessage::getId)
                .toList();
        Map<UUID, List<ChatAttachmentResponse>> attachmentsByMessage =
                chatAttachmentRepository.findByMessageIdIn(messageIds).stream()
                        .collect(Collectors.groupingBy(
                                ChatAttachmentMeta::getMessageId,
                                Collectors.mapping(
                                        meta -> ChatAttachmentResponse.from(meta, contractId),
                                        Collectors.toList())));

        Set<UUID> senderIds = messages.stream()
                .map(ChatMessage::getSenderId)
                .collect(Collectors.toSet());
        Map<UUID, String> usernames = userRepository.findAllById(senderIds).stream()
                .collect(Collectors.toMap(User::getId, User::getUsername));

        return messages.stream()
                .map(message -> ChatMessageResponse.from(
                        message,
                        usernames.getOrDefault(message.getSenderId(), "Unknown"),
                        attachmentsByMessage.getOrDefault(message.getId(), List.of())))
                .toList();
    }

    private Contract findContract(UUID contractId) {
        return contractRepository.findById(contractId)
                .orElseThrow(() -> new ResourceNotFoundException("Contract not found"));
    }

    private String username(UUID userId) {
        return userRepository.findById(userId)
                .map(User::getUsername)
                .orElse("Unknown");
    }

    private int pageSize(Integer size) {
        if (size == null || size <= 0) {
            return DEFAULT_PAGE_SIZE;
        }
        return Math.min(size, MAX_PAGE_SIZE);
    }

    private String clean(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
