import 'package:dartz/dartz.dart';

import '../../../../core/attachments/attachment_upload.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contract_repository.dart';

final class MarkDeliveredUseCase {
  final ContractRepository repository;

  const MarkDeliveredUseCase(this.repository);

  Future<Either<Failure, ContractEntity>> call(
    String contractId, {
    String? notes,
    List<AttachmentUpload> files = const [],
  }) {
    return repository.markDelivered(contractId, notes: notes, files: files);
  }
}
