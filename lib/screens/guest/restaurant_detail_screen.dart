import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../blocs/auth_bloc.dart';
import '../../blocs/data_cubit.dart';
import '../../data/app_repository.dart';
import '../../models/dining_table.dart';
import '../../models/dish.dart';
import '../../models/restaurant.dart';
import '../../theme/app_theme.dart';
import '../../utils/cuisine_localization.dart';
import '../../utils/localized_copy.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/restaurant_image.dart';
import '../../widgets/section_title.dart';
import '../../widgets/star_rating.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/table_tile.dart';
import 'booking_screen.dart';
import '../auth/login_screen.dart';

/// Страница ресторана: фото, информация, столы «сейчас», меню, отзывы.
class RestaurantDetailScreen extends StatefulWidget {
  const RestaurantDetailScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  int _tab = 0;
  int _photoPage = 0;

  Future<void> _book() async {
    final tr = context.tr;
    if (context.read<AuthBloc>().state.user == null) {
      final shouldSignIn = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.person_outline),
          title: Text(tr('Войдите, чтобы забронировать стол', 'Үстел брондау үшін кіріңіз')),
          content: Text(tr(
            'Вы можете смотреть рестораны без аккаунта. Для бронирования войдите или зарегистрируйтесь.',
            'Мейрамханаларды аккаунтсыз көруге болады. Брондау үшін кіріңіз немесе тіркеліңіз.',
          )),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(tr('Позже', 'Кейін')),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              icon: const Icon(Icons.login),
              label: Text(tr('Войти / создать аккаунт', 'Кіру / аккаунт ашу')),
            ),
          ],
        ),
      );
      if (!mounted || shouldSignIn != true) return;
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      if (!mounted || context.read<AuthBloc>().state.user == null) return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookingScreen(restaurantId: widget.restaurantId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final repo = context.repo;
    final user = context.read<AuthBloc>().state.user;
    final r = repo.restaurantById(widget.restaurantId);
    if (r == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.storefront,
          text: tr('Ресторан не найден', 'Мейрамхана табылмады'),
        ),
      );
    }

    final open = repo.isOpenNow(r);
    final isFavorite = user != null && repo.isFavorite(user.id, r.id);
    final rating = repo.ratingOf(r.id);
    final reviews = repo.reviewsOf(r.id);
    final photoCount = r.photos.isEmpty ? 1 : r.photos.length;

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _book,
            icon: const Icon(Icons.event_seat),
            label: Text(tr('Забронировать стол', 'Үстел брондау')),
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 270,
            backgroundColor: bgColor,
            actions: [
              if (user != null)
                IconButton(
                  tooltip: isFavorite
                      ? tr('Убрать из избранного', 'Таңдаулылардан алып тастау')
                      : tr('В избранное', 'Таңдаулыларға қосу'),
                  onPressed: () => context.data.run(
                    (repository) => repository.toggleFavorite(user.id, r.id),
                  ),
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                r.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              background: Stack(
                children: [
                  Positioned.fill(
                    child: PageView.builder(
                      itemCount: photoCount,
                      onPageChanged: (i) => setState(() => _photoPage = i),
                      itemBuilder: (_, i) => RestaurantImage(
                        restaurant: r,
                        photoIndex: i,
                        height: 320,
                        radius: 0,
                      ),
                    ),
                  ),
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.transparent, bgColor],
                            begin: Alignment.center,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (photoCount > 1)
                    Positioned(
                      bottom: 54,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < photoCount; i++)
                            Container(
                              width: i == _photoPage ? 18 : 7,
                              height: 7,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: i == _photoPage
                                    ? Colors.white
                                    : Colors.black54,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusChip(
                        label: tr(open ? 'Открыто' : 'Закрыто', open ? 'Ашық' : 'Жабық'),
                        color: open ? freeColor : busyColor,
                        icon: Icons.circle,
                      ),
                      StatusChip(
                        label: localizedCuisine(context, r.cuisine),
                        color: skyColor,
                        icon: cuisineIcon(r.cuisine),
                      ),
                      if (reviews.isNotEmpty) ...[
                        StarRow(rating: rating),
                        Text(
                          '${rating.toStringAsFixed(1)} (${reviews.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  _InfoRow(Icons.place_outlined, '${r.city}, ${r.address}'),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final storedLink = Uri.tryParse(r.twoGisUrl);
                      final host = storedLink?.host.toLowerCase() ?? '';
                      final hasTrustedStoredLink = storedLink != null &&
                          storedLink.scheme == 'https' &&
                          (host == '2gis.kz' ||
                              host.endsWith('.2gis.kz') ||
                              host == '2gis.com' ||
                              host.endsWith('.2gis.com'));
                      final destination = hasTrustedStoredLink
                          ? storedLink
                          : Uri.https(
                              '2gis.kz',
                              '/search/${r.name}, ${r.city}, ${r.address}',
                            );
                      if (!await launchUrl(
                        destination,
                        mode: LaunchMode.externalApplication,
                      )) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(tr('Не удалось открыть 2ГИС', '2GIS ашылмады')),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.directions_outlined),
                    label: Text(tr('Открыть адрес в 2ГИС', 'Мекенжайды 2GIS-тен ашу')),
                  ),
                  _InfoRow(Icons.schedule, '${tr('Часы работы', 'Жұмыс уақыты')}: ${r.hoursLabel}'),
                  if (r.phone.trim().isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () async {
                        final phoneUri = Uri(scheme: 'tel', path: r.phone);
                        if (!await launchUrl(phoneUri,
                                mode: LaunchMode.externalApplication) &&
                            context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text(tr('Не удалось открыть набор номера', 'Қоңырау шалу қолданбасы ашылмады'))),
                          );
                        }
                      },
                      icon: const Icon(Icons.phone_outlined),
                      label: Text('${tr('Позвонить', 'Қоңырау шалу')} · ${r.phone}'),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (final entry in [
                        (0, tr('Столы', 'Үстелдер')),
                        (1, tr('Меню', 'Мәзір')),
                        (2, tr('Отзывы', 'Пікірлер')),
                      ]) ...[
                        ChoiceChip(
                          label: Text(entry.$2),
                          selected: _tab == entry.$1,
                          onSelected: (_) => setState(() => _tab = entry.$1),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_tab == 0) _TablesTab(restaurant: r, repo: repo),
                  if (_tab == 1) _MenuTab(dishes: repo.dishesOf(r.id)),
                  if (_tab == 2) _ReviewsTab(restaurantId: r.id, repo: repo),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.black54),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// Столы «прямо сейчас»: какие свободны, какие заняты, кабинки отдельно.
class _TablesTab extends StatelessWidget {
  const _TablesTab({required this.restaurant, required this.repo});

  final Restaurant restaurant;
  final AppRepository repo;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final locale = Localizations.localeOf(context);
    final tables = repo.tablesOf(restaurant.id);
    if (context.read<AuthBloc>().state.user == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (restaurant.description.isNotEmpty) ...[
            SectionTitle(tr('О ресторане', 'Мейрамхана туралы')),
            Text(restaurant.description,
                style: const TextStyle(color: Colors.black54, height: 1.4)),
          ],
          SectionTitle(tr('Столы и залы', 'Үстелдер мен залдар')),
          AppCard(
            child: Text(
              tr(
                'В ресторане ${tables.length} столов. Свободное время и стол можно выбрать при бронировании.',
                'Мейрамханада ${tables.length} үстел бар. Бос уақыт пен үстелді брондау кезінде таңдауға болады.',
              ),
              style: const TextStyle(height: 1.4),
            ),
          ),
        ],
      );
    }
    final free = repo.tablesCount(restaurant.id, TableStatus.free);
    final reserved = repo.tablesCount(restaurant.id, TableStatus.reserved);
    final busy = repo.tablesCount(restaurant.id, TableStatus.occupied);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (restaurant.description.isNotEmpty) ...[
          SectionTitle(tr('О ресторане', 'Мейрамхана туралы')),
          Text(restaurant.description,
              style: const TextStyle(color: Colors.black54, height: 1.4)),
        ],
        SectionTitle(tr('Столы сейчас', 'Қазір үстелдер')),
        AppCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Count('$free', tr('Свободно', 'Бос'), freeColor),
              _Count('$reserved', tr('Забронировано', 'Броньдалған'), reservedColor),
              _Count('$busy', tr('Занято', 'Бос емес'), busyColor),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const TableLegend(),
        if (tables.isEmpty)
          Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text(tr('Столы ещё не добавлены', 'Үстелдер әлі қосылмаған'))),
          ),
        for (final zone in TableZone.values) ...[
          if (tables.any((t) => t.zone == zone)) ...[
            SectionTitle(zone.localizedPlural(locale)),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final t in tables.where((t) => t.zone == zone))
                  TableTile(table: t, status: repo.statusOf(t)),
              ],
            ),
          ],
        ],
        const SizedBox(height: 8),
        Text(
          tr(
            'Нажмите «Забронировать стол», чтобы выбрать дату, время и стол.',
            'Күнді, уақытты және үстелді таңдау үшін «Үстел брондау» батырмасын басыңыз.',
          ),
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
              fontSize: 26, fontWeight: FontWeight.w800, color: color),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _MenuTab extends StatelessWidget {
  const _MenuTab({required this.dishes});

  final List<Dish> dishes;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final locale = Localizations.localeOf(context);
    if (dishes.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text(tr('Меню пока не добавлено', 'Мәзір әлі қосылмаған'))),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final category in DishCategory.values)
          if (dishes.any((d) => d.category == category)) ...[
            SectionTitle(category.localizedTitle(locale)),
            for (final dish in dishes.where((d) => d.category == category))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Opacity(
                    opacity: dish.available ? 1 : 0.45,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(dish.name,
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                              if (dish.description.isNotEmpty)
                                Text(dish.description,
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        Text(
                          dish.available
                              ? money(dish.price)
                              : tr('Нет в наличии', 'Қолда жоқ'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
      ],
    );
  }
}

class _ReviewsTab extends StatelessWidget {
  const _ReviewsTab({required this.restaurantId, required this.repo});

  final String restaurantId;
  final AppRepository repo;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final reviews = repo.reviewsOf(restaurantId);
    if (reviews.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(tr(
            'Отзывов пока нет. Оставить отзыв можно после визита.',
            'Әзірге пікір жоқ. Пікірді мейрамханаға барғаннан кейін қалдыруға болады.',
          )),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        for (final review in reviews)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                            review.userName.isEmpty
                                ? tr('Гость', 'Қонақ')
                                : review.userName,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Text(shortDateFormat.format(review.createdAt),
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  StarRow(rating: review.stars.toDouble()),
                  if (review.text.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(review.text),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
