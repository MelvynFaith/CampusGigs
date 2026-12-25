final class AdminUserItem {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final double reputationScore;
  final int completedTasksCount;
  final double? walletBalance;
  final bool active;

  const AdminUserItem({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.reputationScore,
    required this.completedTasksCount,
    required this.walletBalance,
    required this.active,
  });

  factory AdminUserItem.fromJson(Map<String, dynamic> json) {
    return AdminUserItem(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      username: (json['username'] ?? 'User').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      reputationScore: _doubleFrom(json['reputationScore'], 0),
      completedTasksCount: _intFrom(
        json['completedTasksCount'] ?? json['totalCompletedTasks'],
        0,
      ),
      walletBalance: _doubleOrNull(
        json['walletBalance'] ?? json['availableBalance'],
      ),
      active: (json['active'] ?? json['isActive']) != false,
    );
  }

  String get displayName => fullName.trim().isEmpty ? username : fullName;
}

final class AdminContractItem {
  final String id;
  final String title;
  final String clientUsername;
  final String freelancerUsername;
  final String status;
  final double amount;
  final DateTime? deadline;
  final bool overdue;
  final double escrowTotal;
  final double escrowReleased;

  const AdminContractItem({
    required this.id,
    required this.title,
    required this.clientUsername,
    required this.freelancerUsername,
    required this.status,
    required this.amount,
    required this.deadline,
    required this.overdue,
    required this.escrowTotal,
    required this.escrowReleased,
  });

  factory AdminContractItem.fromJson(Map<String, dynamic> json) {
    return AdminContractItem(
      id: (json['id'] ?? json['contractId'] ?? '').toString(),
      title: (json['taskTitle'] ?? json['title'] ?? 'Contract').toString(),
      clientUsername: (json['clientUsername'] ?? 'Client').toString(),
      freelancerUsername:
          (json['freelancerUsername'] ?? 'Freelancer').toString(),
      status: (json['status'] ?? 'IN_PROGRESS').toString(),
      amount: _doubleFrom(
        json['agreedAmount'] ?? json['escrowTotal'] ?? json['totalAmount'],
        0,
      ),
      deadline: DateTime.tryParse((json['deadline'] ?? '').toString()),
      overdue: json['overdue'] == true,
      escrowTotal: _doubleFrom(json['escrowTotal'], 0),
      escrowReleased: _doubleFrom(json['escrowReleased'], 0),
    );
  }

  bool get isOverdue =>
      overdue ||
      (deadline != null &&
          deadline!.isBefore(DateTime.now()) &&
          (status == 'IN_PROGRESS' || status == 'ACTIVE'));
}

final class AdminAuditLogItem {
  final String actor;
  final String action;
  final String entity;
  final String details;
  final DateTime createdAt;

  const AdminAuditLogItem({
    required this.actor,
    required this.action,
    required this.entity,
    required this.details,
    required this.createdAt,
  });

  factory AdminAuditLogItem.fromJson(Map<String, dynamic> json) {
    return AdminAuditLogItem(
      actor: (json['actor'] ?? json['actorUsername'] ?? 'System').toString(),
      action: (json['action'] ?? 'AUDIT').toString(),
      entity: (json['entity'] ?? json['entityType'] ?? '').toString(),
      details: (json['details'] ?? json['message'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

final class AdminReportItem {
  final String id;
  final String reporterUsername;
  final String reportedUsername;
  final String category;
  final String description;
  final String status;
  final DateTime createdAt;
  final String? adminNote;

  const AdminReportItem({
    required this.id,
    required this.reporterUsername,
    required this.reportedUsername,
    required this.category,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.adminNote,
  });

  factory AdminReportItem.fromJson(Map<String, dynamic> json) {
    return AdminReportItem(
      id: (json['id'] ?? '').toString(),
      reporterUsername: (json['reporterUsername'] ?? 'Reporter').toString(),
      reportedUsername: (json['reportedUsername'] ?? 'Reported').toString(),
      category: (json['category'] ?? 'OTHER').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      adminNote: json['adminNote']?.toString(),
    );
  }

  String get categoryLabel {
    return switch (category) {
      'SPAM' => 'Spam',
      'FRAUD' => 'Fraud',
      'HARASSMENT' => 'Harassment',
      'FAKE_PROFILE' => 'Fake Profile',
      _ => 'Other',
    };
  }
}

final class AdminOverview {
  final double totalEscrowLocked;
  final int totalUsers;
  final int totalActiveContracts;

  const AdminOverview({
    required this.totalEscrowLocked,
    required this.totalUsers,
    required this.totalActiveContracts,
  });

  factory AdminOverview.fromJson(Map<String, dynamic> json) {
    return AdminOverview(
      totalEscrowLocked: _doubleFrom(json['totalEscrowLocked'], 0),
      totalUsers: _intFrom(json['totalUsers'], 0),
      totalActiveContracts: _intFrom(json['totalActiveContracts'], 0),
    );
  }
}

double _doubleFrom(Object? value, double fallback) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

double? _doubleOrNull(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '');
}

int _intFrom(Object? value, int fallback) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
