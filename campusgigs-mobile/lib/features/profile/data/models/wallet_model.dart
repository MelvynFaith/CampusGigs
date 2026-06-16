import '../../domain/entities/wallet_entity.dart';

final class WalletModel extends WalletEntity {
  const WalletModel({
    required super.id,
    required super.userId,
    required super.balance,
    required super.lockedBalance,
    required super.availableBalance,
    super.pendingRelease,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: (json['id'] ?? json['walletId'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      balance: _doubleFrom(json['balance'], 0),
      lockedBalance: _doubleFrom(json['lockedBalance'], 0),
      availableBalance: _doubleFrom(json['availableBalance'], 0),
      pendingRelease: _doubleFrom(json['pendingRelease'], 0),
    );
  }
}

double _doubleFrom(Object? value, double fallback) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
