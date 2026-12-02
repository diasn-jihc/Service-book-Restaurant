import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../blocs/data_cubit.dart';
import '../../models/notification_entry.dart';
import '../../utils/localized_copy.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _refresh(BuildContext context) =>
      context.data.run((repository) => repository.load());

  Future<void> _markAll(BuildContext context) =>
      context.data.run((repository) => repository.markAllNotificationsRead());

  @override
  Widget build(BuildContext context) {
    final repository = context.repo;
    final notifications = repository.notifications;
    return Scaffold(
      appBar: AppBar(
        title: Text(localizedCopy(
          context,
          ru: 'Уведомления',
          kk: 'Хабарландырулар',
        )),
        actions: [
          if (repository.unreadNotificationsCount > 0)
            TextButton(
              onPressed: () => _markAll(context),
              child: Text(localizedCopy(
                context,
                ru: 'Прочитать все',
                kk: 'Барлығын оқылды деп белгілеу',
              )),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: notifications.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 120),
                  Icon(Icons.notifications_none, size: 52),
                  SizedBox(height: 12),
                  Center(
                    child:
                        Text('Уведомлений пока нет / Әзірге хабарландыру жоқ'),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: notifications.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = notifications[index];
                  return _NotificationCard(
                    item: item,
                    onTap: item.isRead
                        ? null
                        : () => context.data.run(
                              (repository) =>
                                  repository.markNotificationRead(item.id),
                            ),
                  );
                },
              ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final NotificationEntry item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final timestamp =
        DateFormat('dd.MM.yyyy HH:mm', locale).format(item.createdAt.toLocal());
    final event = item.data['event'] as String? ?? '';
    final localizedTitle = switch (event) {
      'reservation_created' => localizedCopy(
          context,
          ru: 'Новая заявка на бронь',
          kk: 'Жаңа бронь сұранысы',
        ),
      'reservation_confirmed' => localizedCopy(
          context,
          ru: 'Бронь подтверждена',
          kk: 'Бронь расталды',
        ),
      'reservation_cancelled' => localizedCopy(
          context,
          ru: 'Бронь отменена',
          kk: 'Бронь тоқтатылды',
        ),
      'order_created' => localizedCopy(
          context,
          ru: 'Новый заказ на кухню',
          kk: 'Асүйге жаңа тапсырыс',
        ),
      'order_updated' => localizedCopy(
          context,
          ru: 'Статус заказа изменён',
          kk: 'Тапсырыс күйі өзгерді',
        ),
      _ => item.title,
    };
    final localizedBody = event == 'reservation_created'
        ? localizedCopy(
            context,
            ru: 'Гость запросил столик',
            kk: 'Қонақ үстелге тапсырыс сұрады',
          )
        : item.body;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          item.isRead ? Icons.notifications_none : Icons.notifications_active,
          color: item.isRead ? null : Theme.of(context).colorScheme.primary,
        ),
        title: Text(localizedTitle),
        subtitle: Text('$localizedBody\n$timestamp'),
        isThreeLine: true,
        trailing: item.isRead ? null : const Icon(Icons.circle, size: 10),
      ),
    );
  }
}
