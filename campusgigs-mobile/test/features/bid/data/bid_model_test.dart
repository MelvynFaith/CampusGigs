import 'package:campusgigs_mobile/features/bid/data/models/bid_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the bidder rating the api sends, also from the cache', () {
    final bid = BidModel.fromJson(const {
      'id': 'b',
      'freelancerReputationScore': 4.6,
    });

    expect(bid.freelancerReputation, 4.6);
    expect(BidModel.fromJson(bid.toJson()).freelancerReputation, 4.6);
  });
}
