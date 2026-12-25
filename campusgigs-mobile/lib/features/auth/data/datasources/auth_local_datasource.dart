import 'dart:convert';

import '../../../../core/network/session_tokens.dart';
import '../models/user_model.dart';

/// Remembers who is signed in, so the app can start without a network call.
abstract interface class AuthLocalDataSource {
  Future<void> saveSession(AuthSessionModel session);
  Future<void> saveUser(UserModel user);

  /// Null when nobody is signed in.
  Future<UserModel?> getUser();

  Future<String?> getRefreshToken();

  /// Removes the session and everything cached for this user.
  Future<void> clear();
}

final class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  static const String userKey = 'current_user';

  final SessionTokens tokens;

  final Future<void> Function() clearCaches;

  const AuthLocalDataSourceImpl({
    required this.tokens,
    required this.clearCaches,
  });

  @override
  Future<void> saveSession(AuthSessionModel session) async {
    await tokens.save(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await saveUser(session.user as UserModel);
  }

  @override
  Future<void> saveUser(UserModel user) {
    return tokens.storage.write(key: userKey, value: jsonEncode(user.toJson()));
  }

  @override
  Future<UserModel?> getUser() async {
    final user = await tokens.storage.read(key: userKey);
    if (user == null || await tokens.refreshToken() == null) {
      return null;
    }
    return UserModel.fromJson(jsonDecode(user) as Map<String, dynamic>);
  }

  @override
  Future<String?> getRefreshToken() => tokens.refreshToken();

  @override
  Future<void> clear() async {
    await tokens.clear();
    await tokens.storage.delete(key: userKey);
    await clearCaches();
  }
}
