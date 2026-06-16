import 'package:intl/intl.dart';

abstract final class AppDateUtils {
  static String formatDate(DateTime date) {
    return DateFormat.yMMMd().format(date.toLocal());
  }

  static String formatDateTime(DateTime dateTime) {
    return DateFormat.yMMMd().add_jm().format(dateTime.toLocal());
  }

  static bool isExpired(DateTime createdAt, Duration ttl) {
    return DateTime.now().difference(createdAt) > ttl;
  }

  static DateTime? tryParseIso(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }

    return DateTime.tryParse(value);
  }
}
