import 'package:equatable/equatable.dart';

enum ReportCategory {
  spam('SPAM', 'Spam'),
  fraud('FRAUD', 'Fraud'),
  harassment('HARASSMENT', 'Harassment'),
  fakeProfile('FAKE_PROFILE', 'Fake Profile'),
  other('OTHER', 'Other');

  const ReportCategory(this.apiName, this.displayLabel);

  final String apiName;
  final String displayLabel;
}

class ReportEntity extends Equatable {
  final String id;
  final String reportedUserId;
  final String category;
  final String? description;

  const ReportEntity({
    required this.id,
    required this.reportedUserId,
    required this.category,
    this.description,
  });

  @override
  List<Object> get props => [
        id,
        reportedUserId,
        category,
        description ?? '',
      ];
}
