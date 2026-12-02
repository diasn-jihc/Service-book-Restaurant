import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';

import '../data/app_repository.dart';
import '../models/food_order.dart';
import '../utils/formatters.dart';

Map<PaymentMethod, int> expectedNetPaymentsToday(
  AppRepository repo,
  String restaurantId,
) {
  final now = DateTime.now();
  final expected = {for (final method in PaymentMethod.values) method: 0};
  for (final order in repo.ordersOf(restaurantId)) {
    if (order.paidAt != null &&
        isSameDay(order.paidAt!, now) &&
        order.paymentMethod != null) {
      expected.update(order.paymentMethod!, (sum) => sum + order.total);
    }
    if (order.status == OrderStatus.refunded &&
        order.refundedAt != null &&
        isSameDay(order.refundedAt!, now) &&
        order.refundMethod != null) {
      expected.update(order.refundMethod!, (sum) => sum - order.total);
    }
  }
  return expected;
}

/// Builds the daily sales report and optionally compares counted totals.
String buildDayReport(
  AppRepository repo,
  String restaurantId, {
  Map<PaymentMethod, int> actualPayments = const {},
  DateTime? reconciliationClosedAt,
  String? reconciliationClosedBy,
}) {
  final restaurant = repo.restaurantById(restaurantId);
  final now = DateTime.now();
  final orders = repo.ordersOf(restaurantId);
  final buffer = StringBuffer();
  buffer.writeln('Отчёт за ${longDateFormat.format(now)}');
  buffer.writeln(restaurant?.name ?? '');
  if (reconciliationClosedAt != null) {
    buffer.writeln(
      'Смена закрыта: ${dateTimeFormat.format(reconciliationClosedAt.toLocal())}'
      '${reconciliationClosedBy == null ? '' : ' · $reconciliationClosedBy'}',
    );
  }
  buffer.writeln('');

  final paid = orders
      .where((o) => o.paidAt != null && isSameDay(o.paidAt!, now))
      .toList();
  final refunds = orders
      .where((o) =>
          o.status == OrderStatus.refunded &&
          o.refundedAt != null &&
          isSameDay(o.refundedAt!, now))
      .toList();
  final cancelled = orders
      .where((o) =>
          o.status == OrderStatus.cancelled && isSameDay(o.createdAt, now))
      .toList();
  final gross = paid.fold<int>(0, (sum, o) => sum + o.total);
  final refundTotal = refunds.fold<int>(0, (sum, o) => sum + o.total);
  buffer.writeln('Продажи по оплатам: ${money(gross)}');
  buffer.writeln('Возвраты: ${money(refundTotal)}');
  buffer.writeln('Чистые поступления: ${money(gross - refundTotal)}');
  buffer.writeln('Оплат: ${paid.length} · Возвратов: ${refunds.length}');
  if (paid.isNotEmpty) {
    buffer.writeln('Средний чек: ${money(gross ~/ paid.length)}');
  }
  buffer.writeln('Ожидают оплаты после подачи: '
      '${money(repo.awaitingPaymentTotal(restaurantId))}');
  final cancelledTotal = cancelled.fold<int>(0, (sum, o) => sum + o.total);
  buffer.writeln(
      'Отменено заказов: ${cancelled.length} · ${money(cancelledTotal)}');

  final expected = expectedNetPaymentsToday(repo, restaurantId);
  buffer.writeln('Сверка поступлений по способам:');
  for (final method in PaymentMethod.values) {
    final expectedAmount = expected[method] ?? 0;
    final actualAmount = actualPayments[method];
    final line = '  ${method.title}: ожидалось ${money(expectedAmount)}';
    buffer.writeln(actualAmount == null
        ? line
        : '$line · факт ${money(actualAmount)} · разница ${money(actualAmount - expectedAmount)}');
  }
  final unrecorded = paid.where((o) => o.paymentMethod == null).toList();
  if (unrecorded.isNotEmpty) {
    final sum = unrecorded.fold<int>(0, (total, order) => total + order.total);
    buffer.writeln('  Способ оплаты не записан: ${money(sum)}');
  }
  buffer.writeln('Гостей в зале сейчас: ${repo.guestsNow(restaurantId)}');
  buffer.writeln('');

  buffer.writeln('Кто принимал оплату:');
  final byWorker = <String, List<FoodOrder>>{};
  for (final order in paid) {
    final staff =
        order.paidById == null ? null : repo.userById(order.paidById!);
    byWorker
        .putIfAbsent(staff?.name ?? 'Сотрудник не записан', () => [])
        .add(order);
  }
  if (byWorker.isEmpty) buffer.writeln('  оплаченных заказов пока нет');
  byWorker.forEach((name, list) {
    final sum = list.fold<int>(0, (s, order) => s + order.total);
    buffer.writeln('  $name — ${list.length} зак., ${money(sum)}');
  });

  buffer.writeln('');
  buffer.writeln('Операции:');
  for (final order in paid) {
    buffer.writeln(
      '  ОПЛАТА ${_shortId(order.id)} · ${timeFormat.format(order.paidAt!.toLocal())} · '
      '${order.createdByName} · ${money(order.total)}',
    );
  }
  for (final order in refunds) {
    buffer.writeln(
      '  ВОЗВРАТ ${_shortId(order.id)} · ${timeFormat.format(order.refundedAt!.toLocal())} · '
      '${order.refundMethod?.title ?? 'способ не записан'} · '
      '${repo.userById(order.refundedById ?? '')?.name ?? 'сотрудник не записан'} · '
      '${money(order.total)}',
    );
  }
  return buffer.toString();
}

String _shortId(String id) => id.substring(0, id.length < 8 ? id.length : 8);

/// Сохраняет отчёт в файл. Возвращает путь или null (веб-версия).
Future<String?> saveReportFile(String text) async {
  if (kIsWeb) return null;
  final dir = await getApplicationDocumentsDirectory();
  final stamp = DateTime.now().toIso8601String().substring(0, 10);
  final file = File('${dir.path}/report_$stamp.txt');
  await file.writeAsString(text);
  return file.path;
}
