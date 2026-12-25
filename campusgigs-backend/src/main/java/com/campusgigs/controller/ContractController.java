package com.campusgigs.controller;

import com.campusgigs.domain.ContractDeliveryAttachment;
import com.campusgigs.dto.request.RevisionRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.ContractResponse;
import com.campusgigs.service.ContractService;
import com.campusgigs.service.attachment.AttachmentSupport;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/v1/contracts")
public class ContractController {

    private final ContractService contractService;

    public ContractController(ContractService contractService) {
        this.contractService = contractService;
    }

    @GetMapping("/{contractId}")
    public ResponseEntity<ApiResponse<ContractResponse>> getContract(
            @PathVariable UUID contractId) {
        ContractResponse contract = contractService.getContract(contractId);
        return ResponseEntity.ok(ApiResponse.ok(contract, "Contract retrieved"));
    }

    @PutMapping(
            value = "/{contractId}/deliver",
            consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<ContractResponse>> markDelivered(
            @PathVariable UUID contractId,
            @RequestParam(name = "notes", required = false) String notes,
            @RequestPart(name = "files", required = false) List<MultipartFile> files) {
        ContractResponse contract =
                contractService.markDelivered(contractId, notes, files);
        return ResponseEntity.ok(ApiResponse.ok(contract, "Delivery submitted"));
    }

    @GetMapping("/{contractId}/attachments/{attachmentId}")
    public ResponseEntity<Resource> downloadDeliveryAttachment(
            @PathVariable UUID contractId,
            @PathVariable UUID attachmentId) {
        ContractDeliveryAttachment attachment =
                contractService.getDeliveryAttachment(contractId, attachmentId);
        MediaType mediaType = attachment.getContentType() == null
                ? MediaType.APPLICATION_OCTET_STREAM
                : MediaType.parseMediaType(attachment.getContentType());
        return ResponseEntity.ok()
                .contentType(mediaType)
                .header(
                        HttpHeaders.CONTENT_DISPOSITION,
                        AttachmentSupport.inlineDisposition(attachment.getFileName()))
                .body(new ByteArrayResource(attachment.getData()));
    }

    @PutMapping("/{contractId}/accept")
    public ResponseEntity<ApiResponse<ContractResponse>> acceptDelivery(
            @PathVariable UUID contractId) {
        ContractResponse contract = contractService.acceptDelivery(contractId);
        return ResponseEntity.ok(ApiResponse.ok(contract, "Delivery accepted"));
    }

    @PutMapping("/{contractId}/revision")
    public ResponseEntity<ApiResponse<ContractResponse>> requestRevision(
            @PathVariable UUID contractId,
            @Valid @RequestBody RevisionRequest request) {
        ContractResponse contract = contractService.requestRevision(contractId, request);
        return ResponseEntity.ok(ApiResponse.ok(contract, "Revision requested"));
    }

    @PutMapping("/{contractId}/milestones/{milestoneId}/accept")
    public ResponseEntity<ApiResponse<ContractResponse>> acceptMilestone(
            @PathVariable UUID contractId,
            @PathVariable UUID milestoneId) {
        ContractResponse contract = contractService.acceptMilestone(
                contractId,
                milestoneId);
        return ResponseEntity.ok(ApiResponse.ok(contract, "Milestone accepted"));
    }
}
