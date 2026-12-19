/// Small helpers that turn numbers and dates into readable text.
///
/// We write these ourselves instead of adding the `intl` package, to keep
/// dependencies to a minimum. Phase 2 can switch to `intl` if we add
/// more languages.
class Formatters {
  Formatters._();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// Indian-style rupee formatting: 125000 -> "₹1,25,000".
  static String rupees(num amount, {bool showPaise = false}) {
    final negative = amount < 0;
    final value = amount.abs();
    final whole = value.floor();
    final paise = ((value - whole) * 100).round();

    final digits = whole.toString();
    String grouped;
    if (digits.length <= 3) {
      grouped = digits;
    } else {
      // Last three digits, then groups of two (Indian numbering system).
      final last3 = digits.substring(digits.length - 3);
      var rest = digits.substring(0, digits.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      grouped = '${parts.join(',')},$last3';
    }
    final paiseText =
        showPaise ? '.${paise.toString().padLeft(2, '0')}' : '';
    return '${negative ? '-' : ''}₹$grouped$paiseText';
  }

  /// "Tue, 9 Dec 2026"
  static String date(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

  /// "9 Dec"
  static String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  /// "2:30 PM"
  static String time(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:${minute.toString().padLeft(2, '0')} $period';
  }

  static String distanceKm(double km) =>
      km < 10 ? '${km.toStringAsFixed(1)} km' : '${km.round()} km';

  /// Weight in kg, shown in tonnes above 1000 kg.
  static String weightKg(double kg) {
    if (kg >= 1000) {
      final t = kg / 1000;
      return '${t == t.roundToDouble() ? t.toStringAsFixed(0) : t.toStringAsFixed(1)} tonne';
    }
    return '${kg.toStringAsFixed(kg == kg.roundToDouble() ? 0 : 1)} kg';
  }

  /// Metres with two decimals, e.g. "2.40 m".
  static String metres(double m) => '${m.toStringAsFixed(2)} m';

  /// "+91 98765 43210"
  static String phone(String tenDigits) {
    if (tenDigits.length != 10) return tenDigits;
    return '+91 ${tenDigits.substring(0, 5)} ${tenDigits.substring(5)}';
  }
}
