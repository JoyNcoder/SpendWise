import 'package:intl/intl.dart';

final _lakh = NumberFormat('#,##,##0', 'en_IN');

/// 100000 -> "1,00,000"
String formatTaka(int amount) => _lakh.format(amount);

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Fri, 18 Dec"
String formatDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

/// "1:05 PM"
String formatTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
}

const _monthNamesFull = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// "December 2026"
String formatMonthYear(DateTime d) => '${_monthNamesFull[d.month - 1]} ${d.year}';

/// "December"
String formatMonthName(DateTime d) => _monthNamesFull[d.month - 1];