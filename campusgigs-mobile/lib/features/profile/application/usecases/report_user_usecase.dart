import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/report_entity.dart';
import '../../domain/repositories/profile_repository.dart';

final class ReportUserUseCase {
  final ProfileRepository repository;

  const ReportUserUseCase(this.repository);

  Future<Either<Failure, ReportEntity>> call({
    required String reportedUserId,
    required String category,
    String? description,
  }) {
    return repository.submitReport(reportedUserId, category, description);
  }
}
