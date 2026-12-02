import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum OrderStatus { fresh, cooking, ready, served, paid, refunded, cancelled }

enum PaymentMethod { cash, cardTerminal, kaspiQr }

extension PaymentMethodInfo on PaymentMethod {
  String get title => switch (this) {
        PaymentMethod.cash => 'Наличные',
        PaymentMethod.cardTerminal => 'Банковская карта · POS-терминал',
        PaymentMethod.kaspiQr => 'Kaspi QR · получение проверено',
      };

  String get databaseValue => switch (this) {
        PaymentMethod.cash => 'cash',
        PaymentMethod.cardTerminal => 'card_terminal',
        PaymentMethod.kaspiQr => 'kaspi_qr',
      };

  static PaymentMethod? fromDatabase(String? value) => switch (value) {
        'cash' => PaymentMethod.cash,
        'card_terminal' => PaymentMethod.cardTerminal,
        'kaspi_qr' => PaymentMethod.kaspiQr,
        _ => null,
      };
}

extension OrderStatusInfo on OrderStatus {
  String get title {
    switch (this) {
      case OrderStatus.fresh:
        return 'Новый';
      case OrderStatus.cooking:
        return 'Готовится';
      case OrderStatus.ready:
        return 'Готов';
      case OrderStatus.served:
        return 'Подан';
      case OrderStatus.paid:
        return 'Оплачен';
      case OrderStatus.refunded:
        return 'Возвращён';
      case OrderStatus.cancelled:
        return 'Отменён';
    }
  }

  Color get color {
    switch (this) {
      case OrderStatus.fresh:
        return skyColor;
      case OrderStatus.cooking:
        return reservedColor;
      case OrderStatus.ready:
        return freeColor;
      case OrderStatus.served:
        return const Color(0xFF8A5B32);
      case OrderStatus.paid:
        return Colors.black54;
      case OrderStatus.refunded:
        return reservedColor;
      case OrderStatus.cancelled:
        return busyColor;
    }
  }

  /// Заказ ещё в работе.
  bool get isOpen =>
      this != OrderStatus.paid &&
      this != OrderStatus.refunded &&
      this != OrderStatus.cancelled;

  /// Следующий статус, null если дальше некуда.
  OrderStatus? get next {
    switch (this) {
      case OrderStatus.fresh:
        return OrderStatus.cooking;
      case OrderStatus.cooking:
        return OrderStatus.ready;
      case OrderStatus.ready:
        return OrderStatus.served;
      case OrderStatus.served:
        return OrderStatus.paid;
      case OrderStatus.paid:
      case OrderStatus.refunded:
      case OrderStatus.cancelled:
        return null;
    }
  }

  /// Подпись кнопки, которая переводит заказ дальше.
  String get nextLabel {
    switch (this) {
      case OrderStatus.fresh:
        return 'Взять в работу';
      case OrderStatus.cooking:
        return 'Готово';
      case OrderStatus.ready:
        return 'Подано';
      case OrderStatus.served:
        return 'Выбрать способ оплаты';
      case OrderStatus.paid:
      case OrderStatus.refunded:
      case OrderStatus.cancelled:
        return '';
    }
  }
}

class OrderItem {
  final String dishId;
  final String name;
  final int price;
  final int qty;

  const OrderItem({
    required this.dishId,
    required this.name,
    required this.price,
    required this.qty,
  });

  int get sum => price * qty;

  Map<String, dynamic> toJson() =>
      {'dishId': dishId, 'name': name, 'price': price, 'qty': qty};

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        dishId: json['dishId'] as String,
        name: json['name'] as String,
        price: json['price'] as int,
        qty: json['qty'] as int,
      );
}

/// Заказ: из зала (официант) или предзаказ гостя к брони.
class FoodOrder {
  final String id;
  final String restaurantId;
  final String? tableId;
  final String? reservationId; // не null — это предзаказ
  final String createdById;
  final String createdByName;
  final List<OrderItem> items;
  final OrderStatus status;
  final String comment;
  final DateTime createdAt;
  final DateTime? forTime; // к какому времени готовить предзаказ
  final DateTime? paidAt;
  final PaymentMethod? paymentMethod;
  final String? paidById;
  final DateTime? refundedAt;
  final PaymentMethod? refundMethod;
  final String? refundedById;

  const FoodOrder({
    required this.id,
    required this.restaurantId,
    required this.tableId,
    required this.reservationId,
    required this.createdById,
    required this.createdByName,
    required this.items,
    required this.status,
    required this.comment,
    required this.createdAt,
    this.forTime,
    this.paidAt,
    this.paymentMethod,
    this.paidById,
    this.refundedAt,
    this.refundMethod,
    this.refundedById,
  });

  int get total => items.fold(0, (sum, item) => sum + item.sum);
  int get itemsCount => items.fold(0, (sum, item) => sum + item.qty);
  bool get isPreorder => reservationId != null;

  FoodOrder copyWith({
    OrderStatus? status,
    DateTime? paidAt,
    PaymentMethod? paymentMethod,
    String? paidById,
    DateTime? refundedAt,
    PaymentMethod? refundMethod,
    String? refundedById,
  }) {
    return FoodOrder(
      id: id,
      restaurantId: restaurantId,
      tableId: tableId,
      reservationId: reservationId,
      createdById: createdById,
      createdByName: createdByName,
      items: items,
      status: status ?? this.status,
      comment: comment,
      createdAt: createdAt,
      forTime: forTime,
      paidAt: paidAt ?? this.paidAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paidById: paidById ?? this.paidById,
      refundedAt: refundedAt ?? this.refundedAt,
      refundMethod: refundMethod ?? this.refundMethod,
      refundedById: refundedById ?? this.refundedById,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'restaurantId': restaurantId,
        'tableId': tableId,
        'reservationId': reservationId,
        'createdById': createdById,
        'createdByName': createdByName,
        'items': items.map((i) => i.toJson()).toList(),
        'status': status.name,
        'comment': comment,
        'createdAt': createdAt.toIso8601String(),
        'forTime': forTime?.toIso8601String(),
        'paidAt': paidAt?.toIso8601String(),
        'paymentMethod': paymentMethod?.databaseValue,
        'paidById': paidById,
        'refundedAt': refundedAt?.toIso8601String(),
        'refundMethod': refundMethod?.databaseValue,
        'refundedById': refundedById,
      };

  factory FoodOrder.fromJson(Map<String, dynamic> json) {
    final forText = json['forTime'] as String?;
    final paidText = json['paidAt'] as String?;
    final refundedText = json['refundedAt'] as String?;
    return FoodOrder(
      id: json['id'] as String,
      restaurantId: json['restaurantId'] as String,
      tableId: json['tableId'] as String?,
      reservationId: json['reservationId'] as String?,
      createdById: json['createdById'] as String,
      createdByName: (json['createdByName'] as String?) ?? '',
      items: ((json['items'] as List<dynamic>?) ?? [])
          .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      status: OrderStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => OrderStatus.fresh,
      ),
      comment: (json['comment'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      forTime: forText == null ? null : DateTime.tryParse(forText)?.toLocal(),
      paidAt: paidText == null ? null : DateTime.tryParse(paidText)?.toLocal(),
      paymentMethod:
          PaymentMethodInfo.fromDatabase(json['paymentMethod'] as String?),
      paidById: json['paidById'] as String?,
      refundedAt: refundedText == null
          ? null
          : DateTime.tryParse(refundedText)?.toLocal(),
      refundMethod:
          PaymentMethodInfo.fromDatabase(json['refundMethod'] as String?),
      refundedById: json['refundedById'] as String?,
    );
  }
}
