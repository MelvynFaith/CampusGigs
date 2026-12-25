import 'package:hive_flutter/hive_flutter.dart';

import '../constants/app_constants.dart';

/// Deletes everything cached for the signed-in user.
Future<void> clearLocalCaches() async {
  for (final name in const [
    AppConstants.taskFeedBox,
    AppConstants.contractsBox,
    AppConstants.chatBox,
  ]) {
    final box = await Hive.openBox<dynamic>(name);
    await box.clear();
  }
}
