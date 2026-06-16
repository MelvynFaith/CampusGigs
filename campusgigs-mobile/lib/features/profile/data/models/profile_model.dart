import '../../domain/entities/profile_entity.dart';
import '../../domain/entities/review_entity.dart';

final class ProfileModel extends ProfileEntity {
  const ProfileModel({
    required super.id,
    required super.username,
    required super.email,
    required super.fullName,
    required super.bio,
    required super.profilePictureUrl,
    required super.reputationScore,
    required super.completedTasksCount,
    required super.roles,
    required super.skillTags,
    required super.createdAt,
    super.reviews,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles.map((role) => role.toString()).toList(growable: false)
        : rawRoles is Set
            ? rawRoles.map((role) => role.toString()).toList(growable: false)
            : const <String>[];
    final rawSkills = json['skillTags'] ?? json['skills'];
    final skillTags = rawSkills is List
        ? rawSkills.map((skill) => skill.toString()).toList(growable: false)
        : const <String>[];

    return ProfileModel(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      username: (json['username'] ?? 'User').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['username'] ?? 'User').toString(),
      bio: (json['bio'] ?? '').toString(),
      profilePictureUrl: json['profilePictureUrl']?.toString(),
      reputationScore: _doubleFrom(json['reputationScore'], 1),
      completedTasksCount: _intFrom(
        json['totalCompletedTasks'] ?? json['completedTasksCount'],
        0,
      ),
      roles: roles,
      skillTags: skillTags,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  ProfileModel withReviews(List<ReviewEntity> reviews) {
    return ProfileModel(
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
      reviews: reviews,
    );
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
