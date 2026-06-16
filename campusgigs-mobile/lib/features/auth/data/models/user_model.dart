import '../../domain/entities/user_entity.dart';

final class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.username,
    required super.email,
    required super.fullName,
    required super.roles,
    required super.reputationScore,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles.map((role) => role.toString()).toList(growable: false)
        : const <String>[];

    return UserModel(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['name'] ?? '').toString(),
      roles: roles,
      reputationScore: _doubleFrom(json['reputationScore'], fallback: 1),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'fullName': fullName,
      'roles': roles,
      'reputationScore': reputationScore,
    };
  }

  static double _doubleFrom(Object? value, {required double fallback}) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

final class AuthSessionModel extends AuthSession {
  const AuthSessionModel({
    required UserModel super.user,
    required super.accessToken,
    required super.refreshToken,
  });

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final envelopeData = json['data'];
    final data = envelopeData is Map<String, dynamic> ? envelopeData : json;
    final rawUser = data['user'];
    final userJson = rawUser is Map<String, dynamic> ? rawUser : data;

    return AuthSessionModel(
      user: UserModel.fromJson(userJson),
      accessToken: (data['accessToken'] ?? data['access_token'] ?? '')
          .toString(),
      refreshToken: (data['refreshToken'] ?? data['refresh_token'] ?? '')
          .toString(),
    );
  }
}
