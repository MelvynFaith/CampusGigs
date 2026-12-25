package com.campusgigs.service.attachment;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Set;
import org.springframework.http.ContentDisposition;
import org.springframework.web.multipart.MultipartFile;

/**
 * Shared rules and helpers for binary attachments stored as {@code bytea}
 * (chat messages, dispute evidence). Keeps the allowed types, size limits and
 * byte-reading logic in one place so every feature validates identically.
 */
public final class AttachmentSupport {

    public static final int MAX_ATTACHMENTS = 5;
    public static final long MAX_ATTACHMENT_BYTES = 10L * 1024 * 1024;
    public static final Set<String> ALLOWED_CONTENT_TYPES = Set.of(
            "image/jpeg",
            "image/png",
            "image/webp",
            "image/gif",
            "application/pdf",
            "text/plain",
            "application/msword",
            "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            "application/vnd.ms-excel",
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            "application/zip");

    private AttachmentSupport() {
    }

    /** Drops null/empty parts so callers only persist real files. */
    public static List<MultipartFile> nonEmpty(List<MultipartFile> files) {
        if (files == null) {
            return List.of();
        }
        return files.stream()
                .filter(file -> file != null && !file.isEmpty())
                .toList();
    }

    /** Validates count, size and content type. Throws on the first problem. */
    public static void validate(List<MultipartFile> files) {
        if (files.size() > MAX_ATTACHMENTS) {
            throw new IllegalStateException(
                    "At most " + MAX_ATTACHMENTS + " attachments are allowed");
        }
        for (MultipartFile file : files) {
            if (file.getSize() > MAX_ATTACHMENT_BYTES) {
                throw new IllegalStateException(
                        "Attachment exceeds the 10 MB size limit: " + fileName(file));
            }
            String contentType = file.getContentType();
            if (contentType == null || !ALLOWED_CONTENT_TYPES.contains(contentType)) {
                throw new IllegalStateException(
                        "Unsupported attachment type: " + contentType);
            }
        }
    }

    public static byte[] bytes(MultipartFile file) {
        try {
            return file.getBytes();
        } catch (IOException exception) {
            throw new IllegalStateException("Failed to read attachment: " + fileName(file));
        }
    }

    /** Header value that stays valid when the name has quotes, accents or line breaks. */
    public static String inlineDisposition(String fileName) {
        return ContentDisposition.inline()
                .filename(fileName, StandardCharsets.UTF_8)
                .build()
                .toString();
    }

    public static String fileName(MultipartFile file) {
        String name = file.getOriginalFilename();
        return name == null || name.isBlank() ? "attachment" : name;
    }
}
