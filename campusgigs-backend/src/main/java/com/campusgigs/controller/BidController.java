package com.campusgigs.controller;

import com.campusgigs.domain.enums.RankingStrategy;
import com.campusgigs.dto.request.BidRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.BidResponse;
import com.campusgigs.service.BidService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/tasks/{taskId}/bids")
public class BidController {

    private final BidService bidService;

    public BidController(BidService bidService) {
        this.bidService = bidService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<BidResponse>>> getBidsForTask(
            @PathVariable UUID taskId,
            @RequestParam(required = false) RankingStrategy strategy) {
        List<BidResponse> bids = bidService.getBidsForTask(taskId, strategy);
        return ResponseEntity.ok(ApiResponse.ok(bids, "Bids retrieved"));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<BidResponse>> submitBid(
            @PathVariable UUID taskId,
            @Valid @RequestBody BidRequest request) {
        BidResponse bid = bidService.submitBid(taskId, request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(bid, "Bid submitted"));
    }

    @PutMapping("/{bidId}")
    public ResponseEntity<ApiResponse<BidResponse>> updateBid(
            @PathVariable UUID taskId,
            @PathVariable UUID bidId,
            @Valid @RequestBody BidRequest request) {
        BidResponse bid = bidService.updateBid(taskId, bidId, request);
        return ResponseEntity.ok(ApiResponse.ok(bid, "Bid updated"));
    }

    @PutMapping("/{bidId}/shortlist")
    public ResponseEntity<ApiResponse<BidResponse>> shortlistBid(
            @PathVariable UUID taskId,
            @PathVariable UUID bidId) {
        BidResponse bid = bidService.shortlistBid(taskId, bidId);
        return ResponseEntity.ok(ApiResponse.ok(bid, "Bid shortlisted"));
    }
}
