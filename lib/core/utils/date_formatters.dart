/// Locale-safe Indonesian date formatters that work reliably across Web,
/// Desktop, Mobile, and widget tests without requiring async locale loading.
class AppDateFormatters {
  const AppDateFormatters._();

  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Formats [date] as `10 Des 2026`.
  static String shortDate(DateTime? date) {
    if (date == null) return '-';
    final local = date.toLocal();
    return '${local.day} ${_monthsShort[local.month - 1]} ${local.year}';
  }

  /// Formats [date] as `10 Des 2026, 14:30`.
  static String dateTime(DateTime? date) {
    if (date == null) return '-';
    final local = date.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${shortDate(local)}, $hh:$mm';
  }

  /// Formats [date] as `Des 2026`.
  static String monthYear(DateTime? date) {
    if (date == null) return 'Sekarang';
    final local = date.toLocal();
    return '${_monthsShort[local.month - 1]} ${local.year}';
  }

  /// Formats a start/end experience range as `Jan 2023 – Des 2025` or `Jan 2023 – Sekarang`.
  static String monthYearRange(DateTime start, DateTime? end) {
    return '${monthYear(start)} – ${end != null ? monthYear(end) : 'Sekarang'}';
  }
}
