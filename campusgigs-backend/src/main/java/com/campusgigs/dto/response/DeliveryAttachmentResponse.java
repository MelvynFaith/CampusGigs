package com.campusgigs.dto.response;

import com.campusgigs.repository.ContractDeliveryAttachmentMeta;
import java.util.UUID;

public record DeliveryAttachmentResponse(
        UUID id,
        String fileName,
        String contentType,
        long fileSize,
        String downloadUrl) {

    public static DeliveryAttachmentResponse from(
            ContractDeliveryAttachmentMeta meta) {
        return new DeliveryAttachmentResponse(
                meta.getId(),
                meta.getFileName(),
                meta.getContentType(),
                meta.getFileSize(),
                "/api/v1/contracts/" + meta.getContractId()
                        + "/attachments/" + meta.getId());
    }
}
