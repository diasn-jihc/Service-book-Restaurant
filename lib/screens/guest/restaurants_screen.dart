import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_bloc.dart';
import '../../blocs/city_cubit.dart';
import '../../blocs/data_cubit.dart';
import '../../data/app_repository.dart';
import '../../models/restaurant.dart';
import '../../theme/app_theme.dart';
import '../../utils/cuisine_localization.dart';
import '../../utils/localized_copy.dart';
import '../../widgets/app_card.dart';
import '../../widgets/city_picker.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/restaurant_image.dart';
import '../shared/notifications_screen.dart';
import 'restaurant_detail_screen.dart';

/// Р’РєР»Р°РґРєР° В«Р РµСЃС‚РѕСЂР°РЅС‹В»: РІС‹Р±РѕСЂ РіРѕСЂРѕРґР°, РїРѕРёСЃРє, С„РёР»СЊС‚СЂ РїРѕ РєСѓС…РЅРµ, СЃРїРёСЃРѕРє.
class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key});

  @override
  State<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen> {
  String _query = '';
  String? _cuisine;
  bool _favoritesOnly = false;
  bool _openNowOnly = false;
  Future<void> _chooseCity() async {
    final cubit = context.read<CityCubit>();
    final city = await pickCity(context, cubit.state);
    if (city == null) return;
    cubit.select(city);
    setState(() => _cuisine = null);
  }

  void _open(Restaurant restaurant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RestaurantDetailScreen(restaurantId: restaurant.id),
      ),
    );
  }

  Future<void> _retryCatalog() async {
    await context.data.run((repository) => repository.load());
    if (!mounted) return;
    final restoredUser = context.data.repo.restoreSession();
    if (restoredUser != null) {
      context.read<AuthBloc>().add(SessionStarted(restoredUser));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final city = context.watch<CityCubit>().state;
    final repo = context.repo;
    final authUser = context.read<AuthBloc>().state.user;
    final user = authUser == null ? null : repo.userById(authUser.id);
    final firstName = (user?.name ?? '').split(' ').first;

    final inCity = repo.restaurantsIn(city);
    final favoriteIds = user?.favoriteRestaurantIds ?? const <String>[];
    final cuisinesHere = inCity.map((r) => r.cuisine).toSet().toList();
    final query = _query.trim().toLowerCase();
    final shown = inCity.where((r) {
      final matchesQuery = query.isEmpty ||
          r.name.toLowerCase().contains(query) ||
          r.cuisine.toLowerCase().contains(query) ||
          r.address.toLowerCase().contains(query) ||
          r.description.toLowerCase().contains(query);
      final matchesCuisine = _cuisine == null || r.cuisine == _cuisine;
      final matchesFavorite = !_favoritesOnly || favoriteIds.contains(r.id);
      final matchesOpen = !_openNowOnly || repo.isOpenNow(r);
      return matchesQuery && matchesCuisine && matchesFavorite && matchesOpen;
    }).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      firstName.isEmpty
                          ? tr('Здравствуйте!', 'Қош келдіңіз!')
                          : tr('Здравствуйте, $firstName!', 'Қош келдіңіз, $firstName!'),
                      style: const TextStyle(color: Colors.black54),
                    ),
                    Text(
                      tr('Куда пойдём?', 'Қайда барамыз?'),
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (authUser != null)
                    IconButton(
                      tooltip: tr('Уведомления', 'Хабарландырулар'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      ),
                      icon: Badge(
                        isLabelVisible: repo.unreadNotificationsCount > 0,
                        label: Text('${repo.unreadNotificationsCount}'),
                        child: const Icon(Icons.notifications_outlined),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _chooseCity,
                    icon: const Icon(Icons.location_on, size: 20),
                    label: Text(city),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _DiscoveryHero(city: city),
          const SizedBox(height: 16),
          if (repo.loadError != null) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Не удалось загрузить каталог. Проверьте интернет и попробуйте ещё раз.',
                      'Каталог жүктелмеді. Интернетті тексеріп, қайта көріңіз.',
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _retryCatalog,
                    icon: const Icon(Icons.refresh),
                    label: Text(tr('Повторить', 'Қайталау')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: tr('Название, кухня или адрес', 'Атауы, асхана түрі немесе мекенжай'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr('Очистить поиск', 'Іздеуді тазарту'),
                      onPressed: () => setState(() => _query = ''),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                if (user != null) ...[
                  FilterChip(
                    avatar: Icon(
                      _favoritesOnly ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                    ),
                    label: Text(tr('Избранное', 'Таңдаулылар')),
                    selected: _favoritesOnly,
                    onSelected: (selected) =>
                        setState(() => _favoritesOnly = selected),
                  ),
                  const SizedBox(width: 8),
                ],
                FilterChip(
                  avatar: const Icon(Icons.schedule, size: 18),
                  label: Text(tr('Открыто сейчас', 'Қазір ашық')),
                  selected: _openNowOnly,
                  onSelected: (selected) =>
                      setState(() => _openNowOnly = selected),
                ),
              ],
            ),
          ),
          if (cuisinesHere.length > 1) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ChoiceChip(
                    label: Text(tr('Все', 'Барлығы')),
                    selected: _cuisine == null,
                    onSelected: (_) => setState(() => _cuisine = null),
                  ),
                  for (final c in cuisinesHere) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                      avatar: Icon(cuisineIcon(c), size: 18),
                      label: Text(localizedCuisine(context, c)),
                      selected: _cuisine == c,
                      onSelected: (_) => setState(() => _cuisine = c),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 18, 2, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr('Рестораны рядом', 'Жақын маңдағы мейрамханалар'),
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          if (shown.isEmpty)
            SizedBox(
              height: 260,
              child: EmptyState(
                icon: Icons.search_off,
                text: tr(
                  'В этом городе пока нет подходящих ресторанов. Попробуйте другой город или сбросьте фильтр.',
                  'Бұл қалада мейрамхана табылмады. Басқа қаланы таңдаңыз немесе сүзгіні тазалаңыз.',
                ),
              ),
            )
          else
            for (final r in shown) ...[
              _RestaurantCard(
                restaurant: r,
                repo: repo,
                isFavorite: favoriteIds.contains(r.id),
                onFavoriteTap: user == null
                    ? null
                    : () => context.data.run(
                          (repository) =>
                              repository.toggleFavorite(user.id, r.id),
                        ),
                onTap: () => _open(r),
              ),
              const SizedBox(height: 14),
            ],
        ],
      ),
    );
  }
}

class _DiscoveryHero extends StatelessWidget {
  const _DiscoveryHero({required this.city});

  final String city;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final tr = context.tr;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE2C4), Color(0xFFFFF8F0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: .22)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STOLIK · KZ',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Забронируйте стол\nи выберите блюда',
                    'Үстел брондап,\nтағамдарды таңдаңыз',
                  ),
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800, height: 1.12),
                ),
                const SizedBox(height: 9),
                Text(city,
                    style:
                        const TextStyle(color: Colors.black54, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.restaurant_menu_rounded, color: accent, size: 28),
          ),
        ],
      ),
    );
  }
}

class _RestaurantCard extends StatelessWidget {
  const _RestaurantCard({
    required this.restaurant,
    required this.repo,
    required this.isFavorite,
    required this.onFavoriteTap,
    required this.onTap,
  });

  final Restaurant restaurant;
  final AppRepository repo;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;
  final VoidCallback onTap;

  Widget _badge(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(150),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(text,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final r = restaurant;
    final rating = repo.ratingOf(r.id);
    final reviewsCount = repo.reviewsOf(r.id).length;
    final open = repo.isOpenNow(r);

    return AppCard(
      padding: const EdgeInsets.all(10),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              RestaurantImage(restaurant: r, height: 160, radius: 14),
              Positioned(
                top: 10,
                left: 10,
                child: _badge(
                  tr(open ? 'Открыто' : 'Закрыто', open ? 'Ашық' : 'Жабық'),
                  open ? freeColor : busyColor,
                  Icons.circle,
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: IconButton.filledTonal(
                  tooltip: isFavorite
                      ? tr('Убрать из избранного', 'Таңдаулылардан алып тастау')
                      : tr('В избранное', 'Таңдаулыларға қосу'),
                  onPressed: onFavoriteTap,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withAlpha(160),
                    foregroundColor: isFavorite
                        ? Theme.of(context).colorScheme.primary
                        : Colors.white,
                  ),
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (reviewsCount > 0) ...[
                      const Icon(Icons.star_rounded,
                          size: 20, color: Color(0xFFFFC53D)),
                      const SizedBox(width: 2),
                      Text(
                        '${rating.toStringAsFixed(1)} ($reviewsCount)',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ] else
                      Text(tr('Нет оценок', 'Бағасы жоқ'),
                          style: const TextStyle(color: Colors.black54)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(cuisineIcon(r.cuisine), size: 16),
                    const SizedBox(width: 6),
                    Text(localizedCuisine(context, r.cuisine)),
                    const SizedBox(width: 14),
                    const Icon(Icons.schedule, size: 16),
                    const SizedBox(width: 6),
                    Text(r.hoursLabel),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.place_outlined, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        r.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
