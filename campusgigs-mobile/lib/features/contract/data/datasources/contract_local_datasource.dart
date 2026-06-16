import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/contract_model.dart';

abstract interface class ContractLocalDataSource {
  Future<ContractModel?> getContract(String contractId);
  Future<void> cacheContract(ContractModel contract);
}

final class ContractLocalDataSourceImpl implements ContractLocalDataSource {
  Future<Box<dynamic>> _box() => Hive.openBox<dynamic>(AppConstants.contractsBox);

  @override
  Future<ContractModel?> getContract(String contractId) async {
    final box = await _box();
    final raw = box.get('contract_$contractId');
    if (raw is! Map) {
      return null;
    }
    return ContractModel.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<void> cacheContract(ContractModel contract) async {
    final box = await _box();
    await box.put('contract_${contract.id}', contract.toJson());
  }
}
