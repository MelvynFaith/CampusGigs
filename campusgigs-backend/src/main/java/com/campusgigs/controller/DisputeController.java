package com.campusgigs.controller;

import com.campusgigs.domain.DisputeEvidenceAttachment;
import com.campusgigs.dto.request.DisputeRequest;
import com.campusgigs.dto.request.DisputeResolutionRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.DisputeResponse;
import com.campusgigs.dto.response.EvidenceResponse;
import com.campusgigs.service.DisputeService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import java.util.List;
import java.util.UUID;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/v1/disputes")
@Validated
public class DisputeController {

    private final DisputeService disputeService;

    public DisputeController(DisputeService disputeService) {
        this.disputeService = disputeService;
    }

    @PostMapping
    public ResponseEntity<ApiResponse<DisputeResponse>> raiseDispute(
            @Valid @RequestBody DisputeRequest request) {
        DisputeResponse dispute = disputeService.raiseDispute(request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(dispute, "Dispute raised"));
    }

    @GetMapping
    public ResponseEntity<ApiResponse<java.util.List<DisputeResponse>>> getDisputes(
            @RequestParam(name = "contractId", required = false) UUID contractId) {
        java.util.List<DisputeResponse> disputes = (contractId == null)
                ? disputeService.getAllDisputes()
                : disputeService.getDisputesForContract(contractId);
        return ResponseEntity.ok(ApiResponse.ok(disputes, "Disputes retrieved"));
    }

    @GetMapping("/{disputeId}")
    public ResponseEntity<ApiResponse<DisputeResponse>> getDispute(
            @PathVariable UUID disputeId) {
        DisputeResponse dispute = disputeService.getDispute(disputeId);
        return ResponseEntity.ok(ApiResponse.ok(dispute, "Dispute retrieved"));
    }

    @PostMapping(
            value = "/{disputeId}/evidence",
            consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<EvidenceResponse>> submitEvidence(
            @PathVariable UUID disputeId,
            @RequestParam(name = "description") @NotBlank String description,
            @RequestPart(name = "files", required = false) List<MultipartFile> files) {
        EvidenceResponse evidence =
                disputeService.submitEvidence(disputeId, description, files);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(evidence, "Evidence submitted"));
    }

    @GetMapping("/{disputeId}/evidence/{evidenceId}/attachments/{attachmentId}")
    public ResponseEntity<Resource> downloadEvidenceAttachment(
            @PathVariable UUID disputeId,
            @PathVariable UUID evidenceId,
            @PathVariable UUID attachmentId) {
        DisputeEvidenceAttachment attachment =
                disputeService.getAttachment(disputeId, evidenceId, attachmentId);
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

    @PutMapping("/{disputeId}/assign")
    public ResponseEntity<ApiResponse<DisputeResponse>> assignAdmin(
            @PathVariable UUID disputeId) {
        DisputeResponse dispute = disputeService.assignAdmin(disputeId);
        return ResponseEntity.ok(ApiResponse.ok(dispute, "Dispute assigned"));
    }

    @PutMapping("/{disputeId}/evidence-window")
    public ResponseEntity<ApiResponse<DisputeResponse>> openEvidenceWindow(
            @PathVariable UUID disputeId) {
        DisputeResponse dispute = disputeService.openEvidenceWindow(disputeId);
        return ResponseEntity.ok(ApiResponse.ok(dispute, "Evidence window opened"));
    }

    @PutMapping("/{disputeId}/deliberate")
    public ResponseEntity<ApiResponse<DisputeResponse>> beginDeliberation(
            @PathVariable UUID disputeId) {
        DisputeResponse dispute = disputeService.beginDeliberation(disputeId);
        return ResponseEntity.ok(ApiResponse.ok(dispute, "Deliberation started"));
    }

    @PutMapping("/{disputeId}/resolve")
    public ResponseEntity<ApiResponse<DisputeResponse>> resolveDispute(
            @PathVariable UUID disputeId,
            @Valid @RequestBody DisputeResolutionRequest request) {
        DisputeResponse dispute = disputeService.resolveDispute(disputeId, request);
        return ResponseEntity.ok(ApiResponse.ok(dispute, "Dispute resolved"));
    }

    @PutMapping("/{disputeId}/withdraw")
    public ResponseEntity<ApiResponse<DisputeResponse>> withdrawDispute(
            @PathVariable UUID disputeId) {
        DisputeResponse dispute = disputeService.withdrawDispute(disputeId);
        return ResponseEntity.ok(ApiResponse.ok(dispute, "Dispute withdrawn"));
    }
}
