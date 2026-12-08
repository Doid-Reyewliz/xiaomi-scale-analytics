import 'package:intl/intl.dart';

/// Utilities for calendar week/month boundaries, age calculation, and locale formatting.
abstract final class DateLocaleUtils {
  /// Returns the Monday 00:00:00.000 of the ISO week containing [date].
  static DateTime isoWeekStart(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final daysFromMonday = normalized.weekday - DateTime.monday;
    return normalized.subtract(Duration(days: daysFromMonday));
  }

  /// Returns the first day 00:00:00.000 of the calendar month containing [date].
  static DateTime monthStart(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  /// Calculates completed age in years from [birthdate] relative to [now].
  static int calculateAgeYears(DateTime birthdate, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    var age = reference.year - birthdate.year;
    final hasHadBirthdayThisYear =
        reference.month > birthdate.month ||
        (reference.month == birthdate.month && reference.day >= birthdate.day);
    if (!hasHadBirthdayThisYear) {
      age -= 1;
    }
    return age < 0 ? 0 : age;
  }

  /// Formats [date] as a localized short date string in local time.
  static String formatDateForLocale(DateTime date, String locale) {
    return DateFormat.yMd(locale).format(date.toLocal());
  }

  /// Formats [date] as a localized date and time string in local time.
  static String formatDateTimeForLocale(DateTime date, String locale) {
    return DateFormat.yMd(locale).add_Hm().format(date.toLocal());
  }
}
