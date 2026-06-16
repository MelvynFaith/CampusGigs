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
    final accessToken =
        (data['accessToken'] ?? data['access_token'] ?? '').toString();
    final refreshToken =
        (data['refreshToken'] ?? data['refresh_token'] ?? '').toString();

    final meResponse = await Dio().get<Map<String, dynamic>>(
      'http://202.46.28.170/api/v1/users/me',
      options: Options(headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      }),
    );
    final meData = (meResponse.data?['data'] ?? meResponse.data ?? const {})
        as Map<String, dynamic>;

    return AuthSessionModel(
      user: UserModel.fromJson(meData),
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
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
    final accessToken =
        (data['accessToken'] ?? data['access_token'] ?? '').toString();
    final refreshToken =
        (data['refreshToken'] ?? data['refresh_token'] ?? '').toString();

    final meResponse = await Dio().get<Map<String, dynamic>>(
      'http://202.46.28.170/api/v1/users/me',
      options: Options(headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      }),
    );
    final meData = (meResponse.data?['data'] ?? meResponse.data ?? const {})
        as Map<String, dynamic>;

    return AuthSessionModel(
      user: UserModel.fromJson(meData),
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }
}
