import 'package:intl/intl.dart';

/// 16.5 → "16,5"; 16.0 → "16"
String formatPoints(num? value) {
  if (value == null) return '–';
  final text = value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return text.replaceFirst('.', ',');
}

/// "16,5" or "16.5" → 16.5
double? parsePoints(String text) =>
    double.tryParse(text.trim().replaceFirst(',', '.'));

String formatPercent(double? value) =>
    value == null ? '–' : '${(value * 100).round()} %';

String formatDay(DateTime date) => DateFormat('d MMM yyyy', 'fr').format(date);

String isoDay(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

/// "1 copie", "2 copies", "0 copie"
String plural(int n, String one, [String? many]) =>
    '$n ${n > 1 ? many ?? '${one}s' : one}';
