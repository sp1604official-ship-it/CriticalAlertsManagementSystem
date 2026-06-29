import 'package:intl/intl.dart';

class DateUtil {
  DateUtil._();

  static String formatFull(DateTime dt) =>
      DateFormat('dd MMM yyyy  HH:mm:ss').format(dt);

  static String formatShort(DateTime dt) =>
      DateFormat('dd MMM  HH:mm').format(dt);

  static String formatTimeOnly(DateTime dt) =>
      DateFormat('HH:mm:ss').format(dt);

  static String formatRelativeDay(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(msgDay).inDays;

    if (diff == 0) return 'Today  ${formatTimeOnly(dt)}';
    if (diff == 1) return 'Yesterday  ${formatTimeOnly(dt)}';
    return formatShort(dt);
  }
}