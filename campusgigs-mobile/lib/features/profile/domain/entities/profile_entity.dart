import 'package:equatable/equatable.dart';

import '../../../contract/domain/entities/contract_entity.dart';
import '../../../task/domain/entities/task_entity.dart';
import 'review_entity.dart';
import 'wallet_entity.dart';

class ProfileEntity extends Equatable {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final String bio;
  final String? profilePictureUrl;
  final double reputationScore;
  final int completedTasksCount;
  final List<String> roles;
  final List<String> skillTags;
  final DateTime createdAt;
  final List<ReviewEntity> reviews;

  const ProfileEntity({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.bio,
    required this.profilePictureUrl,
    required this.reputationScore,
    required this.completedTasksCount,
    required this.roles,
    required this.skillTags,
    required this.createdAt,
    this.reviews = const [],
  });

  ProfileEntity copyWith({
    List<ReviewEntity>? reviews,
  }) {
    return ProfileEntity(
      id: id,
      username: username,
      email: email,
      fullName: fullName,
      bio: bio,
      profilePictureUrl: profilePictureUrl,
      reputationScore: reputationScore,
      completedTasksCount: completedTasksCount,
      roles: roles,
      skillTags: skillTags,
      createdAt: createdAt,
      reviews: reviews ?? this.reviews,
    );
  }

  @override
  List<Object> get props => [
        id,
        username,
        email,
        fullName,
        bio,
        profilePictureUrl ?? '',
        reputationScore,
        completedTasksCount,
        roles,
        skillTags,
        createdAt,
        reviews,
      ];
}

class DashboardEntity extends Equatable {
  final ProfileEntity profile;
  final WalletEntity wallet;
  final List<TaskEntity> postedTasks;
  final List<ContractEntity> activeContracts;

  const DashboardEntity({
    required this.profile,
    required this.wallet,
    required this.postedTasks,
    required this.activeContracts,
  });

  @override
  List<Object> get props => [
        profile,
        wallet,
        postedTasks,
        activeContracts,
      ];
}
