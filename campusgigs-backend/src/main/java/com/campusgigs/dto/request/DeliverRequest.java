package com.campusgigs.dto.request;

import java.util.List;

public record DeliverRequest(
        String deliveryNotes,
        List<String> attachmentUrls) {
}
