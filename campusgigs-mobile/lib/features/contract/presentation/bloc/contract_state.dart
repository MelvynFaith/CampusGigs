import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/contract_entity.dart';

sealed class ContractState extends Equatable {
  const ContractState();

  @override
  List<Object> get props => [];
}

final class ContractInitial extends ContractState {
  const ContractInitial();
}

final class ContractLoading extends ContractState {
  const ContractLoading();
}

final class ContractSuccess extends ContractState {
  final ContractEntity contract;

  const ContractSuccess(this.contract);

  @override
  List<Object> get props => [contract];
}

final class ContractFailure extends ContractState {
  final Failure failure;

  const ContractFailure(this.failure);

  @override
  List<Object> get props => [failure];
}
