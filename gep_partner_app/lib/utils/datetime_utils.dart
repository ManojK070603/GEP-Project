import 'package:intl/intl.dart';

class DateTimeUtils {
  static DateTime parse(String? date) {
    if (date == null || date.isEmpty) {
      return DateTime.now();
    }
    return DateTime.parse(date).toLocal();
  }

  static String format(String? date) {
    if (date == null || date.isEmpty) {
      return 'N/A';
    }
    final dt = parse(date);
    return DateFormat("dd MMM yyyy, hh:mm a").format(dt);
  }

  static String formatDateOnly(String? date) {
    if (date == null || date.isEmpty) {
      return 'N/A';
    }
    final dt = parse(date);
    return DateFormat("dd MMM yyyy").format(dt);
  }

  static String formatTimeOnly(String? date) {
    if (date == null || date.isEmpty) {
      return 'N/A';
    }
    final dt = parse(date);
    return DateFormat("hh:mm a").format(dt);
  }

  static String countdown(String? date) {
    if (date == null || date.isEmpty) return "";
    final diff = parse(date).difference(DateTime.now());
    if (diff.isNegative) return "Completed";
    return "${diff.inDays}d ${diff.inHours % 24}h ${diff.inMinutes % 60}m";
  }

  static bool isUpcoming(String? date) {
    if (date == null || date.isEmpty) return false;
    return parse(date).isAfter(DateTime.now());
  }

  static bool isToday(String? date) {
    if (date == null || date.isEmpty) return false;
    final dt = parse(date);
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}