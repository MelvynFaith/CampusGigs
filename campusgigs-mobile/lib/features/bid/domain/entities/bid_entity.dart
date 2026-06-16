import 'package:equatable/equatable.dart';

class BidEntity extends Equatable {
  final String id;
  final String taskId;
  final String freelancerId;
  final String freelancerUsername;
  final String? freelancerImageUrl;
  final double freelancerReputation;
  final double amount;
  final int estimatedDays;
  final double bidScore;
  final String proposal;
  final String status;

  const BidEntity({
    required this.id,
    required this.taskId,
    required this.freelancerId,
    required this.freelancerUsername,
    required this.freelancerImageUrl,
    required this.freelancerReputation,
    required this.amount,
    required this.estimatedDays,
    required this.bidScore,
    required this.proposal,
    required this.status,
  });

  String get freelancerName => freelancerUsername;

  double get score => bidScore;

  @override
  List<Object> get props => [
        id,
        taskId,
        freelancerId,
        freelancerUsername,
        freelancerImageUrl ?? '',
        freelancerReputation,
        amount,
        estimatedDays,
        bidScore,
        proposal,
        status,
      ];
}
