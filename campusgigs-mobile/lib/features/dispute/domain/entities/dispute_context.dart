import '../../../task/domain/entities/task_entity.dart';
import 'dispute_entity.dart';

/// What an admin needs to judge a dispute. Parts that failed to load are null.
final class DisputeContext {
  final DisputeContract? contract;
  final TaskEntity? task;
  final Map<String, DisputeParty> usersById;

  const DisputeContext({
    this.contract,
    this.task,
    this.usersById = const {},
  });

  DisputeParty? userFor(String id) => usersById[id];

  String? roleFor(String id) {
    final currentContract = contract;
    if (currentContract == null) {
      return null;
    }
    if (id == currentContract.clientId) {
      return 'client';
    }
    if (id == currentContract.freelancerId) {
      return 'freelancer';
    }
    return null;
  }

  String? againstUserId(DisputeEntity dispute) {
    final currentContract = contract;
    if (currentContract == null || dispute.raisedByUserId == systemAdminUuid) {
      return null;
    }
    if (dispute.raisedByUserId == currentContract.clientId) {
      return currentContract.freelancerId;
    }
    if (dispute.raisedByUserId == currentContract.freelancerId) {
      return currentContract.clientId;
    }
    return null;
  }
}

final class DisputeContract {
  final String id;
  final String taskId;
  final String title;
  final String clientId;
  final String freelancerId;
  final double amount;
  final String status;
  final DateTime? deadline;
  final int remainingRevisions;
  final bool isMilestoneBased;
  final List<String> milestoneStatuses;

  const DisputeContract({
    required this.id,
    required this.taskId,
    required this.title,
    required this.clientId,
    required this.freelancerId,
    required this.amount,
    required this.status,
    required this.deadline,
    required this.remainingRevisions,
    required this.isMilestoneBased,
    required this.milestoneStatuses,
  });

  factory DisputeContract.fromJson(Map<String, dynamic> json) {
    final rawMilestones = json['milestones'];
    final milestoneStatuses = rawMilestones is List
        ? rawMilestones.whereType<Map>().map((item) {
            final title = item['title']?.toString() ?? 'Milestone';
            final status = item['status']?.toString() ?? 'PENDING';
            return '$title: $status';
          }).toList(growable: false)
        : const <String>[];
    return DisputeContract(
      id: (json['id'] ?? json['contractId'] ?? '').toString(),
      taskId: (json['taskId'] ?? '').toString(),
      title: (json['taskTitle'] ?? json['title'] ?? 'Contract').toString(),
      clientId: (json['clientId'] ?? '').toString(),
      freelancerId: (json['freelancerId'] ?? '').toString(),
      amount: _doubleFrom(
        json['agreedAmount'] ?? json['escrowTotal'] ?? json['totalAmount'],
      ),
      status: (json['status'] ?? 'IN_PROGRESS').toString(),
      deadline: DateTime.tryParse((json['deadline'] ?? '').toString()),
      remainingRevisions: _intFrom(json['remainingRevisions']),
      isMilestoneBased:
          json['isMilestoneBased'] == true || json['milestoneBased'] == true,
      milestoneStatuses: milestoneStatuses,
    );
  }
}

final class DisputeParty {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final String? profilePictureUrl;
  final double reputationScore;
  final int completedTasksCount;
  final List<String> roles;

  const DisputeParty({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.profilePictureUrl,
    required this.reputationScore,
    required this.completedTasksCount,
    required this.roles,
  });

  factory DisputeParty.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles.map((role) => role.toString()).toList(growable: false)
        : rawRoles is Set
            ? rawRoles.map((role) => role.toString()).toList(growable: false)
            : const <String>[];

    return DisputeParty(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      username: (json['username'] ?? 'User').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      profilePictureUrl: json['profilePictureUrl']?.toString(),
      reputationScore: _doubleFrom(json['reputationScore']),
      completedTasksCount: _intFrom(
        json['totalCompletedTasks'] ?? json['completedTasksCount'],
      ),
      roles: roles,
    );
  }

  String get displayName => fullName.trim().isEmpty ? username : fullName;

  String get rolesLabel {
    if (roles.isEmpty) {
      return 'USER';
    }
    return roles.first.replaceFirst('ROLE_', '');
  }
}

double _doubleFrom(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _intFrom(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
