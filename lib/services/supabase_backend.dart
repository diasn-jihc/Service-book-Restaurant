import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/checklist_item.dart';
import '../models/dining_table.dart';
import '../models/dish.dart';
import '../models/food_order.dart';
import '../models/notification_entry.dart';
import '../models/reservation.dart';
import '../models/restaurant.dart';
import '../models/review.dart';
import '../models/service_entry.dart';
import '../models/shift_reconciliation.dart';
import '../models/user.dart';
import '../utils/phone.dart';
import 'backend_config.dart';

class BackendSnapshot {
  const BackendSnapshot({
    required this.currentUser,
    required this.users,
    required this.restaurants,
    required this.tables,
    required this.dishes,
    required this.reservations,
    required this.orders,
    required this.reviews,
    required this.entries,
    required this.checklist,
    required this.notifications,
  });

  final AppUser currentUser;
  final List<AppUser> users;
  final List<Restaurant> restaurants;
  final List<DiningTable> tables;
  final List<Dish> dishes;
  final List<Reservation> reservations;
  final List<FoodOrder> orders;
  final List<Review> reviews;
  final List<ServiceEntry> entries;
  final List<ChecklistItem> checklist;
  final List<NotificationEntry> notifications;
}

class PublicCatalogSnapshot {
  const PublicCatalogSnapshot({
    required this.restaurants,
    required this.tables,
    required this.dishes,
    required this.reviews,
  });

  final List<Restaurant> restaurants;
  final List<DiningTable> tables;
  final List<Dish> dishes;
  final List<Review> reviews;
}

/// Supabase auth, typed reads, and server-validated booking actions.
class SupabaseBackend {
  SupabaseBackend(this.client);

  final SupabaseClient client;

  bool get hasAuthSession => client.auth.currentSession != null;

  static Future<SupabaseBackend?> initialize() async {
    BackendConfig.validate();
    if (!BackendConfig.isSupabaseConfigured) return null;
    await Supabase.initialize(
      url: BackendConfig.supabaseUrl,
      publishableKey: BackendConfig.supabasePublishableKey,
    );
    return SupabaseBackend(Supabase.instance.client);
  }

  Future<AppUser?> currentProfile() async {
    final authUser = client.auth.currentUser;
    if (authUser == null) return null;
    final row = await client
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .maybeSingle();
    return row == null ? null : _userFromRow(row);
  }

  Future<AppUser?> signIn(String phone, String password) async {
    await client.auth.signInWithPassword(
      phone: normalizePhone(phone),
      password: password,
    );
    return currentProfile();
  }

  Future<void> signOut() => client.auth.signOut();

  Future<void> sendPasswordRecoveryCode(String phone) async {
    await client.auth.signInWithOtp(
      phone: normalizePhone(phone),
      shouldCreateUser: false,
    );
  }

  Future<AppUser?> verifyPasswordRecoveryCode({
    required String phone,
    required String token,
    required String newPassword,
  }) async {
    await client.auth.verifyOTP(
      phone: normalizePhone(phone),
      token: token.trim(),
      type: OtpType.sms,
    );
    await client.auth.updateUser(UserAttributes(password: newPassword));
    return currentProfile();
  }

  Future<PublicCatalogSnapshot> loadPublicCatalog() async {
    final restaurantRows = await client.from('restaurants').select(
        'id, name, city, address, twogis_url, description, cuisine, phone, open_minutes, close_minutes, photos');
    final tableRows = await client
        .from('dining_tables')
        .select('id, restaurant_id, number, seats, zone');
    final dishRows = await client.from('dishes').select(
        'id, restaurant_id, name, price, category, description, available');
    final reviewRows = await client
        .from('reviews')
        .select('id, restaurant_id, stars, text, created_at');
    return PublicCatalogSnapshot(
      restaurants: restaurantRows.map(_restaurantFromRow).toList(),
      tables: tableRows.map(_tableFromRow).toList(),
      dishes: dishRows.map(_dishFromRow).toList(),
      reviews: reviewRows.map(_publicReviewFromRow).toList(),
    );
  }

  Future<void> deleteCurrentGuestAccount() async {
    await client.functions.invoke('delete-account');
    await client.auth.signOut();
  }

  Future<BackendSnapshot?> loadSnapshot() async {
    final user = await currentProfile();
    if (user == null) return null;

    final restaurantId = user.restaurantId;
    final profileRows = restaurantId == null
        ? <Map<String, dynamic>>[await _profileRow(user.id)]
        : await client
            .from('profiles')
            .select()
            .eq('restaurant_id', restaurantId);
    final restaurantRows = await client.from('restaurants').select();
    final tableRows = await client.from('dining_tables').select();
    final dishRows = await client.from('dishes').select();
    final reservationRows = await client.from('reservations').select();
    final orderRows = await client.from('orders').select();
    final reviewRows = await client.from('reviews').select();
    final entryRows = await client.from('service_entries').select();
    final checklistRows = await client.from('checklist_items').select();
    final notificationRows = await client
        .from('notifications')
        .select()
        .order('created_at', ascending: false)
        .limit(100);

    return BackendSnapshot(
      currentUser: user,
      users: profileRows.map(_userFromRow).toList(),
      restaurants: restaurantRows.map(_restaurantFromRow).toList(),
      tables: tableRows.map(_tableFromRow).toList(),
      dishes: dishRows.map(_dishFromRow).toList(),
      reservations: reservationRows.map(_reservationFromRow).toList(),
      orders: orderRows.map(_orderFromRow).toList(),
      reviews: reviewRows.map(_reviewFromRow).toList(),
      entries: entryRows.map(_entryFromRow).toList(),
      checklist: checklistRows.map(_checklistFromRow).toList(),
      notifications: notificationRows.map(_notificationFromRow).toList(),
    );
  }

  Future<void> markNotificationRead(String id) async {
    await client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id)
        .eq('recipient_id', client.auth.currentUser!.id);
  }

  Future<void> markAllNotificationsRead() async {
    await client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('recipient_id', client.auth.currentUser!.id)
        .isFilter('read_at', null);
  }

  Future<void> saveDish(Dish dish) async {
    await client.from('dishes').upsert({
      'id': dish.id,
      'restaurant_id': dish.restaurantId,
      'name': dish.name,
      'price': dish.price,
      'category': dish.category.name,
      'description': dish.description,
      'available': dish.available,
    });
  }

  Future<void> deleteDish(String id) async {
    await client.from('dishes').delete().eq('id', id);
  }

  Future<void> saveRestaurant(Restaurant restaurant) async {
    final photoUrls =
        await _uploadRestaurantPhotos(restaurant.id, restaurant.photos);
    await client.from('restaurants').update({
      'name': restaurant.name,
      'city': restaurant.city,
      'address': restaurant.address,
      'twogis_url': restaurant.twoGisUrl,
      'description': restaurant.description,
      'cuisine': restaurant.cuisine,
      'phone': normalizePhone(restaurant.phone),
      'open_minutes': restaurant.openMinutes,
      'close_minutes': restaurant.closeMinutes,
      'photos': photoUrls,
    }).eq('id', restaurant.id);

    final bucket = client.storage.from('restaurant-photos');
    final keepPaths =
        photoUrls.map(_photoObjectPath).whereType<String>().toSet();
    final storedFiles = await bucket.list(path: restaurant.id);
    final obsoletePaths = storedFiles
        .map((file) => '${restaurant.id}/${file.name}')
        .where((path) => !keepPaths.contains(path))
        .toList();
    if (obsoletePaths.isNotEmpty) await bucket.remove(obsoletePaths);
  }

  String? _photoObjectPath(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final segments = uri.pathSegments;
    final bucketIndex = segments.indexOf('restaurant-photos');
    if (bucketIndex == -1 || bucketIndex + 1 >= segments.length) return null;
    return segments.skip(bucketIndex + 1).join('/');
  }

  Future<List<String>> _uploadRestaurantPhotos(
    String restaurantId,
    List<String> photos,
  ) async {
    final urls = <String>[];
    for (var index = 0; index < photos.length; index++) {
      final photo = photos[index];
      if (photo.startsWith('https://') || photo.startsWith('http://')) {
        urls.add(photo);
        continue;
      }
      final file = File(photo);
      if (!await file.exists()) {
        throw FileSystemException('Restaurant photo file is missing', photo);
      }
      final path =
          '$restaurantId/${DateTime.now().microsecondsSinceEpoch}_$index.jpg';
      await client.storage.from('restaurant-photos').uploadBinary(
            path,
            await file.readAsBytes(),
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
      urls.add(client.storage.from('restaurant-photos').getPublicUrl(path));
    }
    return urls;
  }

  Future<void> saveTable(DiningTable table) async {
    await client.from('dining_tables').upsert({
      'id': table.id,
      'restaurant_id': table.restaurantId,
      'number': table.number,
      'seats': table.seats,
      'zone': table.zone.name,
      'occupied': table.occupied,
      'guests': table.guests,
      'since': table.since?.toUtc().toIso8601String(),
    });
  }

  Future<void> deleteTable(String id) async {
    await client.from('dining_tables').delete().eq('id', id);
  }

  Future<void> seatTable(String id, int guests) async {
    await client.rpc('seat_table', params: {'p_id': id, 'p_guests': guests});
  }

  Future<void> freeTable(String id) async {
    await client.rpc('free_table', params: {'p_id': id});
  }

  Future<void> createOrder({
    required String id,
    required String restaurantId,
    required String tableId,
    required List<OrderItem> items,
    required String comment,
  }) async {
    await client.rpc('create_order', params: {
      'p_id': id,
      'p_restaurant_id': restaurantId,
      'p_table_id': tableId,
      'p_items': items.map((item) => item.toJson()).toList(),
      'p_comment': comment,
    });
  }

  Future<void> advanceOrder(String id) async {
    await client.rpc('advance_order', params: {'p_id': id});
  }

  Future<void> recordOrderPayment(String id, PaymentMethod method) async {
    await client.rpc('record_order_payment', params: {
      'p_id': id,
      'p_method': method.databaseValue,
    });
  }

  Future<void> recordOrderRefund(String id, PaymentMethod method) async {
    await client.rpc('record_order_refund', params: {
      'p_id': id,
      'p_method': method.databaseValue,
    });
  }

  Future<ShiftReconciliation?> loadShiftReconciliation(
    String restaurantId,
    String serviceDate,
  ) async {
    final row = await client
        .from('shift_reconciliations')
        .select()
        .eq('restaurant_id', restaurantId)
        .eq('service_date', serviceDate)
        .maybeSingle();
    if (row == null) return null;
    final raw = Map<String, dynamic>.from(row['actual_amounts'] as Map);
    final amounts = <PaymentMethod, int>{};
    for (final method in PaymentMethod.values) {
      final value = raw[method.databaseValue];
      if (value is num && value >= 0) amounts[method] = value.toInt();
    }
    return ShiftReconciliation(
      restaurantId: row['restaurant_id'] as String,
      serviceDate: row['service_date'] as String,
      actualAmounts: amounts,
      closedAt: DateTime.parse(row['closed_at'] as String).toLocal(),
      closedById: row['closed_by'].toString(),
    );
  }

  Future<void> saveShiftReconciliation({
    required String restaurantId,
    required String serviceDate,
    required Map<PaymentMethod, int> actualAmounts,
  }) async {
    await client.rpc('save_shift_reconciliation', params: {
      'p_restaurant_id': restaurantId,
      'p_service_date': serviceDate,
      'p_actual_amounts': {
        for (final entry in actualAmounts.entries)
          entry.key.databaseValue: entry.value,
      },
    });
  }

  Future<void> cancelOrder(String id) async {
    await client.rpc('cancel_order', params: {'p_id': id});
  }

  Future<void> saveReview(Review review) async {
    await client.from('reviews').insert({
      'id': review.id,
      'restaurant_id': review.restaurantId,
      'reservation_id': review.reservationId,
      'user_id': review.userId,
      'user_name': review.userName,
      'stars': review.stars,
      'text': review.text,
      'created_at': review.createdAt.toUtc().toIso8601String(),
    });
  }

  Future<void> saveServiceEntry(ServiceEntry entry) async {
    await client.from('service_entries').upsert({
      'id': entry.id,
      'restaurant_id': entry.restaurantId,
      'title': entry.title,
      'description': entry.description,
      'worker_name': entry.workerName,
      'worker_role': entry.workerRole.name,
      'category': entry.category.name,
      'entry_date': entry.date.toUtc().toIso8601String(),
      'resolved': entry.resolved,
    });
  }

  Future<void> deleteServiceEntry(String id) async {
    await client.from('service_entries').delete().eq('id', id);
  }

  Future<void> saveChecklistItem(ChecklistItem item) async {
    await client.from('checklist_items').upsert({
      'id': item.id,
      'restaurant_id': item.restaurantId,
      'title': item.title,
      'type': item.type.name,
      'done_by': item.doneBy,
      'done_at': item.doneAt?.toUtc().toIso8601String(),
    });
  }

  Future<void> createStaffAccount({
    required String restaurantId,
    required String name,
    required String phone,
    required String password,
    required UserRole role,
  }) async {
    await client.functions.invoke('manage-staff', body: {
      'action': 'create',
      'restaurantId': restaurantId,
      'name': name.trim(),
      'phone': normalizePhone(phone),
      'password': password,
      'role': role.name,
    });
  }

  Future<void> removeStaffAccount(String userId) async {
    await client.functions.invoke('manage-staff', body: {
      'action': 'remove',
      'userId': userId,
    });
  }

  Future<Map<String, dynamic>> _profileRow(String id) async =>
      (await client.from('profiles').select().eq('id', id).single());

  Future<AppUser?> signUpGuest({
    required String name,
    required String phone,
    required String password,
  }) async {
    final response = await client.auth.signUp(
      phone: normalizePhone(phone),
      password: password,
      data: {'display_name': name.trim()},
    );
    if (response.session == null) return null;
    return currentProfile();
  }

  Future<AppUser?> verifyPhone(String phone, String token) async {
    await client.auth.verifyOTP(
      phone: normalizePhone(phone),
      token: token,
      type: OtpType.sms,
    );
    return currentProfile();
  }

  Future<void> resendPhoneSignupCode(String phone) => client.auth.resend(
        type: OtpType.sms,
        phone: normalizePhone(phone),
      );

  Future<String> registerRestaurant({
    required String id,
    required String name,
    required String city,
    required String address,
    required String description,
    required String cuisine,
    required String phone,
    required int openMinutes,
    required int closeMinutes,
    required int tablesCount,
    required List<String> photos,
  }) async {
    final result = await client.rpc('register_restaurant', params: {
      'p_restaurant_id': id,
      'p_name': name,
      'p_city': city,
      'p_address': address,
      'p_description': description,
      'p_cuisine': cuisine,
      'p_phone': normalizePhone(phone),
      'p_open_minutes': openMinutes,
      'p_close_minutes': closeMinutes,
      'p_tables_count': tablesCount,
    });
    if (photos.isNotEmpty) {
      try {
        final photoUrls = await _uploadRestaurantPhotos(id, photos);
        await client
            .from('restaurants')
            .update({'photos': photoUrls}).eq('id', id);
      } catch (_) {
        // Account and restaurant creation are already committed; photos can be
        // uploaded again later from the restaurant profile editor.
      }
    }
    return result as String;
  }

  Future<Reservation> createReservation({
    required String id,
    required String restaurantId,
    required String tableId,
    required DateTime start,
    required int guests,
    required String comment,
    required List<OrderItem> items,
  }) async {
    final result = await client.rpc('create_reservation', params: {
      'p_id': id,
      'p_restaurant_id': restaurantId,
      'p_table_id': tableId,
      'p_starts_at': start.toUtc().toIso8601String(),
      'p_guests': guests,
      'p_comment': comment,
      'p_items': items.map((item) => item.toJson()).toList(),
    });
    return _reservationFromRow(Map<String, dynamic>.from(result as Map));
  }

  Future<void> cancelReservation(String id) async {
    await client.rpc('cancel_reservation', params: {'p_id': id});
  }

  Future<void> confirmReservation(String id) async {
    await client.rpc('confirm_reservation', params: {'p_id': id});
  }

  Future<void> seatReservation(String id) async {
    await client.rpc('seat_reservation', params: {'p_id': id});
  }

  Future<List<String>> toggleFavorite(String restaurantId) async {
    final result = await client.rpc('toggle_favorite', params: {
      'p_restaurant_id': restaurantId,
    });
    return (result as List<dynamic>).whereType<String>().toList();
  }

  AppUser _userFromRow(Map<String, dynamic> row) => AppUser(
        id: row['id'] as String,
        name: (row['display_name'] as String?) ?? '',
        phone: (row['phone'] as String?) ?? '',
        role: UserRole.values.firstWhere(
          (role) => role.name == row['role'],
          orElse: () => UserRole.guest,
        ),
        restaurantId: row['restaurant_id'] as String?,
        salt: '',
        passwordHash: '',
        favoriteRestaurantIds:
            ((row['favorite_restaurant_ids'] as List<dynamic>?) ?? const [])
                .whereType<String>()
                .toList(),
      );

  Restaurant _restaurantFromRow(Map<String, dynamic> row) =>
      Restaurant.fromJson({
        'id': row['id'],
        'ownerId': row['owner_id'] ?? '',
        'name': row['name'],
        'city': row['city'],
        'address': row['address'],
        'twoGisUrl': row['twogis_url'],
        'description': row['description'],
        'cuisine': row['cuisine'],
        'phone': row['phone'],
        'openMinutes': row['open_minutes'],
        'closeMinutes': row['close_minutes'],
        'photos': row['photos'],
      });

  DiningTable _tableFromRow(Map<String, dynamic> row) => DiningTable.fromJson({
        'id': row['id'],
        'restaurantId': row['restaurant_id'],
        'number': row['number'],
        'seats': row['seats'],
        'zone': row['zone'],
        'occupied': row['occupied'],
        'guests': row['guests'],
        'since': row['since']?.toString(),
      });

  Dish _dishFromRow(Map<String, dynamic> row) => Dish.fromJson({
        'id': row['id'],
        'restaurantId': row['restaurant_id'],
        'name': row['name'],
        'price': row['price'],
        'category': row['category'],
        'description': row['description'],
        'available': row['available'],
      });

  Reservation _reservationFromRow(Map<String, dynamic> row) =>
      Reservation.fromJson({
        'id': row['id'],
        'restaurantId': row['restaurant_id'],
        'tableId': row['table_id'],
        'userId': row['user_id'],
        'guestName': row['guest_name'],
        'phone': row['phone'],
        'start': row['starts_at'],
        'guests': row['guests'],
        'status': row['status'],
        'comment': row['comment'],
        'createdAt': row['created_at'],
      });

  FoodOrder _orderFromRow(Map<String, dynamic> row) => FoodOrder.fromJson({
        'id': row['id'],
        'restaurantId': row['restaurant_id'],
        'tableId': row['table_id'],
        'reservationId': row['reservation_id'],
        'createdById': row['created_by_id'],
        'createdByName': row['created_by_name'],
        'items': row['items'],
        'status': row['status'],
        'comment': row['comment'],
        'createdAt': row['created_at'],
        'forTime': row['for_time'],
        'paidAt': row['paid_at'],
        'paymentMethod': row['payment_method'],
        'paidById': row['paid_by']?.toString(),
        'refundedAt': row['refunded_at'],
        'refundMethod': row['refund_method'],
        'refundedById': row['refunded_by']?.toString(),
      });

  Review _reviewFromRow(Map<String, dynamic> row) => Review.fromJson({
        'id': row['id'],
        'restaurantId': row['restaurant_id'],
        'reservationId': row['reservation_id'],
        'userId': row['user_id'],
        'userName': row['user_name'],
        'stars': row['stars'],
        'text': row['text'],
        'createdAt': row['created_at'],
      });

  Review _publicReviewFromRow(Map<String, dynamic> row) => Review.fromJson({
        'id': row['id'],
        'restaurantId': row['restaurant_id'],
        'reservationId': null,
        'userId': '',
        'userName': '',
        'stars': row['stars'],
        'text': row['text'],
        'createdAt': row['created_at'],
      });

  ServiceEntry _entryFromRow(Map<String, dynamic> row) =>
      ServiceEntry.fromJson({
        'id': row['id'],
        'restaurantId': row['restaurant_id'],
        'title': row['title'],
        'description': row['description'],
        'workerName': row['worker_name'],
        'workerRole': row['worker_role'],
        'category': row['category'],
        'date': row['entry_date'],
        'resolved': row['resolved'],
      });

  ChecklistItem _checklistFromRow(Map<String, dynamic> row) =>
      ChecklistItem.fromJson({
        'id': row['id'],
        'restaurantId': row['restaurant_id'],
        'title': row['title'],
        'type': row['type'],
        'doneBy': row['done_by'],
        'doneAt': row['done_at'],
      });

  NotificationEntry _notificationFromRow(Map<String, dynamic> row) =>
      NotificationEntry(
        id: row['id'] as String,
        title: row['title'] as String,
        body: row['body'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
        readAt: row['read_at'] == null
            ? null
            : DateTime.tryParse(row['read_at'] as String),
        data: Map<String, dynamic>.from(row['data'] as Map? ?? const {}),
      );
}
