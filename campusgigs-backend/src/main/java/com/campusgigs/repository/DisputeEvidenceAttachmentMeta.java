package com.campusgigs.repository;

import java.util.UUID;

/**
 * Projection exposing evidence-attachment metadata without loading the
 * {@code bytea} payload. The binary data is fetched only by the download
 * endpoint.
 */
public interface DisputeEvidenceAttachmentMeta {

    UUID getId();

    UUID getEvidenceId();

    String getFileName();

    String getContentType();

    long getFileSize();
}
