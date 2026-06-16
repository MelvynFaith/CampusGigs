import '../../domain/entities/bid_entity.dart';

final class BidModel extends BidEntity {
  const BidModel({
    required super.id,
    required super.taskId,
    required super.freelancerId,
    required super.freelancerUsername,
    required super.freelancerImageUrl,
    required super.freelancerReputation,
    required super.amount,
    required super.estimatedDays,
    required super.bidScore,
    required super.proposal,
    required super.status,
  });

  factory BidModel.fromJson(Map<String, dynamic> json) {
    return BidModel(
      id: (json['id'] ?? json['bidId'] ?? '').toString(),
      taskId: (json['taskId'] ?? '').toString(),
      freelancerId: (json['freelancerId'] ?? '').toString(),
      freelancerUsername:
          (json['freelancerUsername'] ?? json['freelancerName'] ?? 'Freelancer')
              .toString(),
      freelancerImageUrl: json['freelancerImageUrl']?.toString(),
      freelancerReputation: _doubleFrom(
        json['freelancerReputation'] ?? json['reputationScore'],
        1,
      ),
      amount: _doubleFrom(json['amount'], 0),
      estimatedDays: _intFrom(json['estimatedDays'], 1),
      bidScore: _doubleFrom(json['bidScore'] ?? json['scorePreview'], 0),
      proposal: (json['proposal'] ?? json['proposalPreview'] ?? '').toString(),
      status: (json['status'] ?? 'SUBMITTED').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'taskId': taskId,
      'freelancerId': freelancerId,
      'freelancerUsername': freelancerUsername,
      'freelancerImageUrl': freelancerImageUrl,
      'freelancerReputation': freelancerReputation,
      'amount': amount,
      'estimatedDays': estimatedDays,
      'bidScore': bidScore,
      'proposal': proposal,
      'status': status,
    };
  }
}

double _doubleFrom(Object? value, double fallback) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int _intFrom(Object? value, int fallback) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
