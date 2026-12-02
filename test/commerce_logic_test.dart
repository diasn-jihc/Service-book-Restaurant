import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:service_book/data/app_repository.dart';
import 'package:service_book/models/dish.dart';
import 'package:service_book/models/food_order.dart';
import 'package:service_book/models/user.dart';
import 'package:service_book/services/report_service.dart';
import 'package:service_book/services/storage_service.dart';
import 'package:service_book/utils/phone.dart';
import 'package:service_book/utils/formatters.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('ru');
  });

  late AppRepository repository;
  late StorageService store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = StorageService(await SharedPreferences.getInstance());
    repository = AppRepository(store);
  });

  FoodOrder order(
          {OrderStatus status = OrderStatus.served, int price = 2500}) =>
      FoodOrder(
        id: 'order-1',
        restaurantId: 'restaurant-1',
        tableId: 'table-1',
        reservationId: null,
        createdById: 'staff-1',
        createdByName: 'Официант',
        items: [
          OrderItem(dishId: 'dish-1', name: 'Блюдо', price: price, qty: 2),
        ],
        status: status,
        comment: '',
        createdAt: DateTime.now(),
      );

  group('Kazakhstan phone numbers', () {
    test('normalizes local 10 and 11 digit entry to +7', () {
      expect(normalizePhone('701 123 45 67'), '+77011234567');
      expect(normalizePhone('8 (701) 123-45-67'), '+77011234567');
      expect(isValidPhone('+7 701 123 45 67'), isTrue);
    });

    test('rejects numbers from non +7 country codes and malformed input', () {
      expect(isValidPhone('+1 202 555 0100'), isFalse);
      expect(isValidPhone('70123'), isFalse);
    });
  });

  group('registration and guest preorder', () {
    test('creates a guest account, rejects duplicates, and signs in', () async {
      final registered = await repository.registerGuest(
        name: '  Aigerim  ',
        phone: '701 123 45 67',
        password: 'guest123',
      );

      expect(registered.user?.name, 'Aigerim');
      expect(registered.user?.phone, '+77011234567');
      expect(registered.user?.role.name, 'guest');

      final duplicate = await repository.registerGuest(
        name: 'Another Guest',
        phone: '+7 701 123 45 67',
        password: 'guest123',
      );
      expect(duplicate.user, isNull);
      expect(duplicate.error, contains('уже зарегистрирован'));

      final signedIn = await repository.login('7011234567', 'guest123');
      expect(signedIn.user?.id, registered.user?.id);
    });

    test('creates a restaurant account and records its preorder atomically',
        () async {
      final registered = await repository.registerRestaurant(
        adminName: 'Dana Owner',
        phone: '702 234 56 78',
        password: 'owner123',
        name: 'Orange Table',
        city: 'Almaty',
        address: 'Abay 10',
        cuisine: 'Европейская',
        description: 'Family restaurant',
        openMinutes: 600,
        closeMinutes: 1380,
        tablesCount: 4,
        photos: const [],
      );
      final owner = registered.user!;
      final restaurant = repository.restaurantById(owner.restaurantId!)!;
      final table = repository.tablesOf(restaurant.id).first;
      final dish = Dish(
        id: 'dish-preorder',
        restaurantId: restaurant.id,
        name: 'Beshbarmak',
        price: 4200,
        category: DishCategory.mains,
      );
      repository.dishes.add(dish);
      final slot = repository
          .slotsFor(restaurant, DateTime.now().add(const Duration(days: 1)))
          .first;

      final error = await repository.createReservation(
        restaurant: restaurant,
        tableId: table.id,
        user: const AppUser(
          id: 'guest-1',
          name: 'Aigerim Guest',
          phone: '+77000000000',
          role: UserRole.guest,
          restaurantId: null,
          salt: '',
          passwordHash: '',
        ),
        start: slot,
        guests: 2,
        items: [
          const OrderItem(
            dishId: 'dish-preorder',
            name: 'Outdated name',
            price: 1,
            qty: 2,
          ),
        ],
      );

      expect(error, isNull);
      expect(repository.reservations.single.restaurantId, restaurant.id);
      expect(repository.orders.single.reservationId,
          repository.reservations.single.id);
      expect(repository.orders.single.total, 8400);
      expect(repository.orders.single.items.single.name, 'Beshbarmak');

      await repository.updateDish(dish.copyWith(available: false));
      final rejected = await repository.createReservation(
        restaurant: restaurant,
        tableId: table.id,
        user: const AppUser(
          id: 'guest-1',
          name: 'Aigerim Guest',
          phone: '+77000000000',
          role: UserRole.guest,
          restaurantId: null,
          salt: '',
          passwordHash: '',
        ),
        start: slot.add(const Duration(hours: 3)),
        guests: 2,
        items: [
          const OrderItem(
            dishId: 'dish-preorder',
            name: 'Beshbarmak',
            price: 4200,
            qty: 1,
          ),
        ],
      );
      expect(rejected, contains('недоступно'));
      expect(repository.reservations, hasLength(1));
    });
  });

  group('order payment and refund', () {
    test('records method and amount in local storage', () async {
      repository.orders.add(order());

      await repository.recordOrderPayment(
        'order-1',
        PaymentMethod.kaspiQr,
        staffId: 'staff-1',
      );

      final saved = store.readList('orders', FoodOrder.fromJson).single;
      expect(saved.status, OrderStatus.paid);
      expect(saved.total, 5000);
      expect(saved.paymentMethod, PaymentMethod.kaspiQr);
      expect(saved.paidAt, isNotNull);
    });

    test('rejects payment before serving and zero-value payment', () async {
      repository.orders.add(order(status: OrderStatus.ready));
      await expectLater(
        repository.recordOrderPayment(
          'order-1',
          PaymentMethod.cash,
          staffId: 'staff-1',
        ),
        throwsA(isA<StateError>()),
      );

      repository.orders
        ..clear()
        ..add(order(price: 0));
      await expectLater(
        repository.recordOrderPayment(
          'order-1',
          PaymentMethod.cash,
          staffId: 'staff-1',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('records a full refund once and removes it from net receipts',
        () async {
      repository.orders.add(order());
      await repository.recordOrderPayment(
        'order-1',
        PaymentMethod.cardTerminal,
        staffId: 'staff-1',
      );

      await repository.recordOrderRefund(
        'order-1',
        PaymentMethod.cardTerminal,
        staffId: 'staff-1',
      );

      final refunded = repository.orders.single;
      expect(refunded.status, OrderStatus.refunded);
      expect(refunded.refundMethod, PaymentMethod.cardTerminal);
      expect(repository.revenueToday('restaurant-1'), 0);
      expect(repository.refundedToday('restaurant-1'), 5000);
      expect(
        expectedNetPaymentsToday(
            repository, 'restaurant-1')[PaymentMethod.cardTerminal],
        0,
      );
      await expectLater(
        repository.recordOrderRefund(
          'order-1',
          PaymentMethod.cash,
          staffId: 'staff-1',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('saves a shift reconciliation for the restaurant and service day',
        () async {
      final amounts = {
        PaymentMethod.cash: 1000,
        PaymentMethod.cardTerminal: 2500,
        PaymentMethod.kaspiQr: 500,
      };
      final serviceDate = dayKeyFormat.format(DateTime.now());

      await repository.saveShiftReconciliation(
        restaurantId: 'restaurant-1',
        serviceDate: serviceDate,
        actualAmounts: amounts,
        staffId: 'manager-1',
      );

      final saved = await repository.shiftReconciliation(
        'restaurant-1',
        serviceDate,
      );
      expect(saved?.actualAmounts, amounts);
      expect(saved?.closedById, 'manager-1');
      expect(saved?.closedAt, isNotNull);
    });
  });
}
