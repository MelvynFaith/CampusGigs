import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/bid_repository.dart';
import '../models/bid_model.dart';

abstract interface class BidRemoteDataSource {
  Future<BidModel> submitBid(SubmitBidParams params);
  Future<BidModel> updateBid(String bidId, SubmitBidParams params);
}

final class BidRemoteDataSourceImpl implements BidRemoteDataSource {
  final DioClient dioClient;

  const BidRemoteDataSourceImpl(this.dioClient);

  @override
  Future<BidModel> submitBid(SubmitBidParams params) async {
    final response = await dioClient.post<Map<String, dynamic>>(
      '${ApiConstants.tasks}/${params.taskId}/bids',
      data: params.toJson(),
    );
    return BidModel.fromJson(_payload(response.data));
  }

  @override
  Future<BidModel> updateBid(String bidId, SubmitBidParams params) async {
    final response = await dioClient.put<Map<String, dynamic>>(
      '${ApiConstants.tasks}/${params.taskId}/bids/$bidId',
      data: params.toJson(),
    );
    return BidModel.fromJson(_payload(response.data));
  }

  Map<String, dynamic> _payload(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return body ?? const {};
  }
}
