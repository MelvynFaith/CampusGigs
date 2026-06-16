package com.campusgigs.repository;

import java.util.UUID;

/**
 * Projection that exposes attachment metadata without loading the {@code bytea}
 * payload. Used when rendering message lists so the binary data is fetched only
 * by the dedicated download endpoint.
 */
public interface ChatAttachmentMeta {

    UUID getId();

    UUID getMessageId();

    String getFileName();

    String getContentType();

    long getFileSize();
}
