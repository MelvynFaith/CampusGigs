import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final List<String> roles;
  final double reputationScore;

  const UserEntity({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.roles,
    required this.reputationScore,
  });

  bool get isAdmin => roles.contains('ROLE_ADMIN');

  @override
  List<Object> get props => [
        id,
        username,
        email,
        fullName,
        roles,
        reputationScore,
      ];
}

class AuthSession extends Equatable {
  final UserEntity user;
  final String accessToken;
  final String refreshToken;

  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  @override
  List<Object> get props => [user, accessToken, refreshToken];
}
