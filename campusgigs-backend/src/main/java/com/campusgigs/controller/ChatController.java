package com.campusgigs.controller;

import com.campusgigs.domain.ChatAttachment;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.ChatMessageResponse;
import com.campusgigs.dto.response.UnreadCountResponse;
import com.campusgigs.service.ChatService;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/v1/contracts")
public class ChatController {

    private final ChatService chatService;

    public ChatController(ChatService chatService) {
        this.chatService = chatService;
    }

    @PostMapping(
            value = "/{contractId}/messages",
            consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<ChatMessageResponse>> sendMessage(
            @PathVariable UUID contractId,
            @RequestParam(name = "body", required = false) String body,
            @RequestPart(name = "files", required = false) List<MultipartFile> files) {
        ChatMessageResponse message = chatService.sendMessage(contractId, body, files);
        return ResponseEntity.ok(ApiResponse.ok(message, "Message sent"));
    }

    @GetMapping("/{contractId}/messages")
    public ResponseEntity<ApiResponse<List<ChatMessageResponse>>> getMessages(
            @PathVariable UUID contractId,
            @RequestParam(name = "before", required = false) String before,
            @RequestParam(name = "size", required = false) Integer size) {
        Instant cursor = (before == null || before.isBlank()) ? null : Instant.parse(before);
        List<ChatMessageResponse> messages =
                chatService.getMessages(contractId, cursor, size);
        return ResponseEntity.ok(ApiResponse.ok(messages, "Messages retrieved"));
    }

    @PutMapping("/{contractId}/messages/read")
    public ResponseEntity<ApiResponse<Void>> markRead(
            @PathVariable UUID contractId) {
        chatService.markRead(contractId);
        return ResponseEntity.ok(ApiResponse.ok(null, "Messages marked as read"));
    }

    @GetMapping("/{contractId}/messages/unread-count")
    public ResponseEntity<ApiResponse<UnreadCountResponse>> unreadCount(
            @PathVariable UUID contractId) {
        long count = chatService.unreadCount(contractId);
        return ResponseEntity.ok(
                ApiResponse.ok(new UnreadCountResponse(count), "Unread count retrieved"));
    }

    @GetMapping("/{contractId}/messages/{messageId}/attachments/{attachmentId}")
    public ResponseEntity<Resource> downloadAttachment(
            @PathVariable UUID contractId,
            @PathVariable UUID messageId,
            @PathVariable UUID attachmentId) {
        ChatAttachment attachment =
                chatService.getAttachment(contractId, messageId, attachmentId);
        MediaType mediaType = attachment.getContentType() == null
                ? MediaType.APPLICATION_OCTET_STREAM
                : MediaType.parseMediaType(attachment.getContentType());
        return ResponseEntity.ok()
                .contentType(mediaType)
                .header(
                        HttpHeaders.CONTENT_DISPOSITION,
                        "inline; filename=\"" + attachment.getFileName() + "\"")
                .body(new ByteArrayResource(attachment.getData()));
    }
}
