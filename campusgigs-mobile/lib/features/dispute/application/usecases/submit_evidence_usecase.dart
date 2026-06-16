import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/dispute_entity.dart';
import '../../domain/repositories/dispute_repository.dart';

final class SubmitEvidenceUseCase {
  final DisputeRepository repository;

  const SubmitEvidenceUseCase(this.repository);

  Future<Either<Failure, DisputeEntity>> call(SubmitEvidenceParams params) {
    return repository.submitEvidence(params);
  }
}
