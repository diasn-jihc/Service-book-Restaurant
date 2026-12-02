import 'package:intl/intl.dart';

// Форматы на русском языке (локаль ru включается в main).
String get _activeLocale => Intl.defaultLocale ?? 'ru';
DateFormat get dateTimeFormat => DateFormat('dd.MM.yyyy HH:mm', _activeLocale);
DateFormat get dayKeyFormat => DateFormat('yyyy-MM-dd', _activeLocale);
DateFormat get timeFormat => DateFormat('HH:mm', _activeLocale);
DateFormat get shortDateFormat => DateFormat('d MMMM', _activeLocale);
DateFormat get longDateFormat => DateFormat('d MMMM, EEEE', _activeLocale);
DateFormat get weekdayFormat => DateFormat('E', _activeLocale);
DateFormat get dayFormat => DateFormat('d', _activeLocale);
NumberFormat get _moneyFormat => NumberFormat.decimalPattern(_activeLocale);

/// 12500 -> «12 500 ₸»
String money(int value) =>
    '${_moneyFormat.format(value).replaceAll(' ', ' ')} ₸';

/// 600 -> «10:00»
String minutesLabel(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

bool isSameDay(DateTime a, DateTime b) {
  final localA = a.toLocal();
  final localB = b.toLocal();
  return localA.year == localB.year &&
      localA.month == localB.month &&
      localA.day == localB.day;
}

/// «Сегодня», «Завтра» или «12 ноября».
String dayLabel(DateTime day) {
  final now = DateTime.now();
  if (isSameDay(day, now)) return 'Сегодня';
  if (isSameDay(day, now.add(const Duration(days: 1)))) return 'Завтра';
  return shortDateFormat.format(day);
}
