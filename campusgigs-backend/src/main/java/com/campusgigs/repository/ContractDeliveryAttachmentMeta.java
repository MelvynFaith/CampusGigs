package com.campusgigs.repository;

import java.util.UUID;

/**
 * Projection exposing delivery-attachment metadata without loading the
 * {@code bytea} payload. The binary data is fetched only by the download
 * endpoint.
 */
public interface ContractDeliveryAttachmentMeta {

    UUID getId();

    UUID getContractId();

    String getFileName();

    String getContentType();

    long getFileSize();
}
