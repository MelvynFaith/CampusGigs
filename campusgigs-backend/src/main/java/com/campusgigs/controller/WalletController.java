package com.campusgigs.controller;

import com.campusgigs.dto.request.TopUpRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.WalletResponse;
import com.campusgigs.service.WalletService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/wallets")
public class WalletController {

    private final WalletService walletService;

    public WalletController(WalletService walletService) {
        this.walletService = walletService;
    }

    @GetMapping("/me")
    public ResponseEntity<ApiResponse<WalletResponse>> getMyWallet() {
        WalletResponse wallet = walletService.getMyWallet();
        return ResponseEntity.ok(ApiResponse.ok(wallet, "Wallet retrieved"));
    }

    @PostMapping("/me/topup")
    public ResponseEntity<ApiResponse<WalletResponse>> topUp(
            @Valid @RequestBody TopUpRequest request) {
        WalletResponse wallet = walletService.topUp(request);
        return ResponseEntity.ok(ApiResponse.ok(wallet, "Wallet topped up"));
    }

    @PostMapping("/me/withdraw")
    public ResponseEntity<ApiResponse<WalletResponse>> withdraw(
            @Valid @RequestBody TopUpRequest request) {
        WalletResponse wallet = walletService.withdraw(request);
        return ResponseEntity.ok(ApiResponse.ok(wallet, "Withdrawal successful"));
    }
}
