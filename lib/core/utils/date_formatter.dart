import 'package:intl/intl.dart';

/// Consistent date and time formatting helpers.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _date = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');

  static String formatDate(DateTime date) => _date.format(date);

  static String formatDateTime(DateTime date) => _dateTime.format(date);
}
