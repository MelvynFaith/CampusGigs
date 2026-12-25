import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../contract/data/models/contract_model.dart';
import '../../../task/data/models/task_model.dart';
import '../../domain/entities/report_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../models/profile_model.dart';
import '../models/review_model.dart';
import '../models/wallet_model.dart';

abstract interface class ProfileRemoteDataSource {
  Future<ProfileModel> getProfile(String userId);
  Future<List<ReviewModel>> getReviews(String userId);
  Future<List<TaskModel>> getMyTasks();
  Future<List<ContractModel>> getMyContracts();
  Future<WalletModel> getMyWallet();
  Future<WalletModel> topUpWallet(TopUpWalletParams params);
  Future<ReviewModel> submitReview(SubmitReviewParams params);
  Future<ReportEntity> submitReport(
    String reportedUserId,
    String category,
    String? description,
  );
  Future<WalletModel> withdrawWallet(TopUpWalletParams params);
  Future<void> updateProfile(UpdateProfileParams params);
}

final class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final DioClient dioClient;

  const ProfileRemoteDataSourceImpl(this.dioClient);

  @override
  Future<ProfileModel> getProfile(String userId) async {
    final endpoint =
        userId.isEmpty ? '$apiVersion/users/me' : '$apiVersion/users/$userId';
    final response = await dioClient.get<Map<String, dynamic>>(
      endpoint,
    );
    return ProfileModel.fromJson(_mapPayload(response.data));
  }

  @override
  Future<List<ReviewModel>> getReviews(String userId) async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '$apiVersion/users/$userId/reviews',
    );
    return _listPayload(response.data)
        .map(ReviewModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<TaskModel>> getMyTasks() async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '$apiVersion/users/me/tasks',
    );
    return _listPayload(response.data)
        .map(TaskModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<ContractModel>> getMyContracts() async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '$apiVersion/users/me/contracts',
    );
    return _listPayload(response.data)
        .map(ContractModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<WalletModel> getMyWallet() async {
    final response = await dioClient.get<Map<String, dynamic>>(
      '${ApiConstants.wallets}/me',
    );
    return WalletModel.fromJson(_mapPayload(response.data));
  }

  @override
  Future<WalletModel> topUpWallet(TopUpWalletParams params) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      '${ApiConstants.wallets}/me/topup',
      data: params.toJson(),
    );
    return WalletModel.fromJson(_mapPayload(response.data));
  }

  @override
  Future<WalletModel> withdrawWallet(TopUpWalletParams params) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      '${ApiConstants.wallets}/me/withdraw',
      data: params.toJson(),
    );
    return WalletModel.fromJson(_mapPayload(response.data));
  }

  @override
  Future<ReviewModel> submitReview(SubmitReviewParams params) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      '$apiVersion/contracts/${params.contractId}/reviews',
      data: params.toJson(),
    );
    return ReviewModel.fromJson(_mapPayload(response.data));
  }

  @override
  Future<ReportEntity> submitReport(
    String reportedUserId,
    String category,
    String? description,
  ) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      '$apiVersion/users/$reportedUserId/report',
      data: {
        'reportedUserId': reportedUserId,
        'category': category,
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
      },
    );
    final data = _mapPayload(response.data);
    return ReportEntity(
      id: (data['id'] ?? '').toString(),
      reportedUserId: reportedUserId,
      category: (data['category'] ?? category).toString(),
      description: data['description']?.toString(),
    );
  }

  @override
  Future<void> updateProfile(UpdateProfileParams params) async {
    await dioClient.put<void>(ApiConstants.me, data: params.toJson());
  }

  Map<String, dynamic> _mapPayload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return body ?? const {};
  }

  List<Map<String, dynamic>> _listPayload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
    }
    return const [];
  }
}
