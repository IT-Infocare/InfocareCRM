import 'package:intl/intl.dart';

class AppDateUtils {
  static String formatDate(DateTime? date, {String format = 'MMM dd, yyyy'}) {
    if (date == null) return '-';
    return DateFormat(format).format(date);
  }

  /// Displays a date in `DD MM YYYY` format for form inputs (e.g. `10 12 2026`).
  static String formatFormDate(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd MM yyyy').format(date.toLocal());
  }

  /// Displays a date + time in `DD MM YYYY hh:mm a` format for form inputs.
  static String formatFormDateTime(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd MM yyyy hh:mm a').format(date.toLocal());
  }

  static String formatDateTime(
    DateTime? date, {
    String format = 'MMM dd, yyyy hh:mm a',
  }) {
    if (date == null) return '-';
    return DateFormat(format).format(date);
  }

  static String formatFollowUp(DateTime date) =>
      DateFormat('EEE, MMM dd, yyyy hh:mm a').format(date.toLocal());

  static String calculateAge(DateTime? createdAt) {
    if (createdAt == null) return '0d';
    final difference = DateTime.now().difference(createdAt);
    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    }
    return 'Just now';
  }

  static bool isOverdue(DateTime? dueDate) {
    if (dueDate == null) return false;
    return DateTime.now().isAfter(dueDate);
  }

  static String toLocalIsoString([DateTime? date]) {
    final d = (date ?? DateTime.now()).toLocal();
    final offset = d.timeZoneOffset;
    final hours = offset.inHours.abs().toString().padLeft(2, '0');
    final minutes = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    final sign = offset.isNegative ? '-' : '+';
    final year = d.year.toString().padLeft(4, '0');
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    final hour = d.hour.toString().padLeft(2, '0');
    final minute = d.minute.toString().padLeft(2, '0');
    final second = d.second.toString().padLeft(2, '0');
    return '$year-$month-${day}T$hour:$minute:$second$sign$hours:$minutes';
  }
}
