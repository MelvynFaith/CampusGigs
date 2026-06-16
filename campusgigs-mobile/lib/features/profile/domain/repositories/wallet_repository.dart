import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/wallet_entity.dart';

abstract interface class WalletRepository {
  Future<Either<Failure, WalletEntity>> getMyWallet();
  Future<Either<Failure, WalletEntity>> topUpWallet(TopUpWalletParams params);
  Future<Either<Failure, WalletEntity>> withdrawWallet(
      TopUpWalletParams params);
}

final class TopUpWalletParams {
  final double amount;

  const TopUpWalletParams({required this.amount});

  Map<String, dynamic> toJson() => {'amount': amount};
}
