package com.campusgigs.controller;

import com.campusgigs.dto.request.ReviewRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.ReviewResponse;
import com.campusgigs.service.ReviewService;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/contracts/{contractId}/reviews")
public class ReviewController {

    private final ReviewService reviewService;

    public ReviewController(ReviewService reviewService) {
        this.reviewService = reviewService;
    }

    @PostMapping
    public ResponseEntity<ApiResponse<ReviewResponse>> submitReview(
            @PathVariable UUID contractId,
            @Valid @RequestBody ReviewRequest request) {
        ReviewResponse review = reviewService.submitReview(contractId, request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(review, "Review submitted"));
    }
}
