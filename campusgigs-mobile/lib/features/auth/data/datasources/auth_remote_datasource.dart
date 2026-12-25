import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/user_model.dart';
import 'package:dio/dio.dart';

abstract interface class AuthRemoteDataSource {
  Future<AuthSessionModel> login({
    required String email,
    required String password,
  });

  Future<AuthSessionModel> register({
    required String username,
    required String email,
    required String password,
    required String fullName,
    required List<String> roles,
  });
}

final class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final DioClient dioClient;

  const AuthRemoteDataSourceImpl(this.dioClient);

  @override
  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      ApiConstants.login,
      data: {'email': email, 'password': password},
    );

    final data =
        (response.data?['data'] ?? response.data) as Map<String, dynamic>;
    return _sessionFrom(data);
  }

  @override
  Future<AuthSessionModel> register({
    required String username,
    required String email,
    required String password,
    required String fullName,
    required List<String> roles,
  }) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      ApiConstants.register,
      data: {
        'username': username,
        'email': email,
        'password': password,
        'fullName': fullName,
        'roles': roles,
      },
    );

    final data =
        (response.data?['data'] ?? response.data) as Map<String, dynamic>;
    return _sessionFrom(data);
  }

  Future<AuthSessionModel> _sessionFrom(Map<String, dynamic> tokens) async {
    final accessToken = (tokens['accessToken'] ?? '').toString();
    final response = await dioClient.get<Map<String, dynamic>>(
      ApiConstants.me,
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );
    final user = (response.data?['data'] ?? const <String, dynamic>{})
        as Map<String, dynamic>;

    return AuthSessionModel(
      user: UserModel.fromJson(user),
      accessToken: accessToken,
      refreshToken: (tokens['refreshToken'] ?? '').toString(),
    );
  }
}
