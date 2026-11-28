import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _compactDecimalId = NumberFormat('#,##0.#', 'id_ID');
  static final NumberFormat _compactDecimalEn = NumberFormat('#,##0.#', 'en_US');

  static const List<String> _shortMonthsId = [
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

  static const List<String> _shortMonthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _fullMonthsId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _fullMonthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static List<String> shortMonths({bool isEn = false}) =>
      isEn ? _shortMonthsEn : _shortMonthsId;

  static String rupiah(double amount, {bool showSign = false}) {
    final formatted = _idrFormat.format(amount.abs().round());
    if (amount < 0) return '-$formatted';
    if (showSign && amount > 0) return '+$formatted';
    return formatted;
  }

  static String rupiahOrMasked(
    double amount, {
    bool hidden = false,
    bool showSign = false,
  }) {
    if (hidden) return 'Rp ••••••';
    return rupiah(amount, showSign: showSign);
  }

  static String compactOrMasked(
    double amount, {
    bool hidden = false,
    bool isEn = false,
  }) {
    if (hidden) return 'Rp ••••';
    return compactRupiah(amount, isEn: isEn);
  }

  static String formatDigits(String digits) {
    if (digits.isEmpty) return '';
    final buffer = StringBuffer();
    final len = digits.length;
    for (var i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static String plainNumber(double amount) {
    final rounded = amount.abs().round();
    if (rounded == 0) return '';
    return formatDigits(rounded.toString());
  }

  static String compactRupiah(double amount, {bool isEn = false}) {
    final abs = amount.abs();
    final prefix = amount < 0 ? '-Rp ' : 'Rp ';
    final fmt = isEn ? _compactDecimalEn : _compactDecimalId;
    if (abs >= 1e9) {
      return '$prefix${fmt.format(abs / 1e9)}${isEn ? 'B' : ' M'}';
    }
    if (abs >= 1e6) {
      return '$prefix${fmt.format(abs / 1e6)}${isEn ? 'M' : ' jt'}';
    }
    if (abs >= 1e3) {
      return '$prefix${fmt.format((abs / 1e3).round())}${isEn ? 'K' : ' rb'}';
    }
    return rupiah(amount);
  }

  static String monthKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  static String monthLabel(DateTime date, {bool isEn = false}) {
    final list = isEn ? _fullMonthsEn : _fullMonthsId;
    return '${list[date.month - 1]} ${date.year}';
  }

  static String shortMonthLabel(DateTime date, {bool isEn = false}) {
    final list = isEn ? _shortMonthsEn : _shortMonthsId;
    return '${list[date.month - 1]} ${date.year}';
  }

  static String shortDate(DateTime date, {bool isEn = false}) {
    final list = isEn ? _shortMonthsEn : _shortMonthsId;
    return '${date.day} ${list[date.month - 1]} ${date.year}';
  }

  static String dayMonth(DateTime date, {bool isEn = false}) {
    final list = isEn ? _shortMonthsEn : _shortMonthsId;
    return '${date.day} ${list[date.month - 1]}';
  }

  // --- Payday Period Helpers (startDay: 1..28, default 1 = calendar month) ---

  static int clampStartDay(int startDay) => startDay.clamp(1, 28);

  /// Returns the period anchor DateTime(year, month, 1) that contains [date].
  static DateTime periodAnchorForDate(DateTime date, int startDay) {
    final d = clampStartDay(startDay);
    if (d <= 1 || date.day >= d) {
      return DateTime(date.year, date.month, 1);
    }
    return DateTime(date.year, date.month - 1, 1);
  }

  static DateTime periodStart(DateTime anchor, int startDay) {
    final d = clampStartDay(startDay);
    return DateTime(anchor.year, anchor.month, d);
  }

  static DateTime periodEnd(DateTime anchor, int startDay) {
    final d = clampStartDay(startDay);
    if (d <= 1) {
      return DateTime(anchor.year, anchor.month + 1, 0, 23, 59, 59, 999);
    }
    return DateTime(anchor.year, anchor.month + 1, d - 1, 23, 59, 59, 999);
  }

  static bool isDateInPeriod(DateTime date, DateTime anchor, int startDay) {
    final start = periodStart(anchor, startDay);
    final end = periodEnd(anchor, startDay);
    final dayOnly = DateTime(date.year, date.month, date.day);
    final startOnly = DateTime(start.year, start.month, start.day);
    final endOnly = DateTime(end.year, end.month, end.day);
    return !dayOnly.isBefore(startOnly) && !dayOnly.isAfter(endOnly);
  }

  static String periodLabel(
    DateTime anchor,
    int startDay, {
    bool isEn = false,
  }) {
    final d = clampStartDay(startDay);
    if (d <= 1) {
      return shortMonthLabel(anchor, isEn: isEn);
    }
    final start = periodStart(anchor, d);
    final end = periodEnd(anchor, d);
    return '${dayMonth(start, isEn: isEn)} – ${dayMonth(end, isEn: isEn)}';
  }

  /// Picks today if it falls inside the period; otherwise clamps into the viewed period
  /// so transactions logged while browsing past/future periods don't vanish.
  static DateTime defaultDateForPeriod(
    DateTime anchor,
    int startDay,
    DateTime now,
  ) {
    if (isDateInPeriod(now, anchor, startDay)) {
      return now;
    }
    final start = periodStart(anchor, startDay);
    final end = periodEnd(anchor, startDay);
    if (now.isAfter(end)) {
      return DateTime(end.year, end.month, end.day, now.hour, now.minute);
    }
    return DateTime(start.year, start.month, start.day, now.hour, now.minute);
  }

  /// Remaining inclusive days in the period (0 if the period has already ended).
  static int remainingDaysInPeriod(
    DateTime anchor,
    int startDay,
    DateTime now,
  ) {
    final start = periodStart(anchor, startDay);
    final end = periodEnd(anchor, startDay);
    final startOnly = DateTime(start.year, start.month, start.day);
    final endOnly = DateTime(end.year, end.month, end.day);
    final today = DateTime(now.year, now.month, now.day);

    if (today.isAfter(endOnly)) return 0;
    if (today.isBefore(startOnly)) {
      return endOnly.difference(startOnly).inDays + 1;
    }
    return endOnly.difference(today).inDays + 1;
  }

  static String percent(double value) {
    if (value == value.roundToDouble()) {
      return '${value.round()}%';
    }
    return '${value.toStringAsFixed(1)}%';
  }

  /// Distinct, high-contrast earthy tones on Warm Cream / Oatmeal tracks
  static final List<Color> paletteColors = [
    const Color(0xFF7B9449), // Soft Olive
    const Color(0xFF1C1D1A), // Deep Charcoal Ink
    const Color(0xFF8C6239), // Warm Umber
    const Color(0xFF3E635B), // Deep Sage
    const Color(0xFFA85442), // Muted Terracotta
    const Color(0xFF5A6577), // Warm Slate
  ];

  static final List<IconData> bucketIcons = [
    Icons.restaurant_rounded,
    Icons.shopping_bag_rounded,
    Icons.directions_car_rounded,
    Icons.savings_rounded,
    Icons.auto_awesome_rounded,
    Icons.home_rounded,
    Icons.local_hospital_rounded,
    Icons.school_rounded,
    Icons.bolt_rounded,
    Icons.card_giftcard_rounded,
  ];

  static IconData iconFromCodePoint(int codePoint) {
    for (final icon in bucketIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    if (codePoint == Icons.swap_horiz_rounded.codePoint) {
      return Icons.swap_horiz_rounded;
    }
    if (codePoint == Icons.receipt_long_rounded.codePoint) {
      return Icons.receipt_long_rounded;
    }
    return Icons.category_rounded;
  }
}

/// Live Rupiah thousands-separator input formatter (e.g. 1500000 -> 1.500.000).
class ThousandsSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final cursorOffset = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBeforeCursor = newValue.text
        .substring(0, cursorOffset)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;

    final normalized = digitsOnly.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final formatted = AppFormatters.formatDigits(normalized);

    var targetOffset = formatted.length;
    if (digitsBeforeCursor <= 0) {
      targetOffset = 0;
    } else {
      var seenDigits = 0;
      for (var i = 0; i < formatted.length; i++) {
        final code = formatted.codeUnitAt(i);
        if (code >= 48 && code <= 57) {
          seenDigits++;
          if (seenDigits == digitsBeforeCursor) {
            targetOffset = i + 1;
            break;
          }
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: targetOffset.clamp(0, formatted.length),
      ),
    );
  }
}
