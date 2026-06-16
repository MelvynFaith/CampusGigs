import 'package:equatable/equatable.dart';

class WalletEntity extends Equatable {
  final String id;
  final String userId;
  final double balance;
  final double lockedBalance;
  final double availableBalance;
  final double pendingRelease;

  const WalletEntity({
    required this.id,
    required this.userId,
    required this.balance,
    required this.lockedBalance,
    required this.availableBalance,
    this.pendingRelease = 0,
  });

  @override
  List<Object> get props => [
        id,
        userId,
        balance,
        lockedBalance,
        availableBalance,
        pendingRelease,
      ];
}
