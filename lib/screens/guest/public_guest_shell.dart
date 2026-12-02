import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../auth/login_screen.dart';
import '../auth/register_guest_screen.dart';
import '../auth/register_restaurant_screen.dart';
import 'restaurants_screen.dart';

/// Browse restaurants before creating an account; authentication is required
/// only for reservations, favorites, and personal history.
class PublicGuestShell extends StatefulWidget {
  const PublicGuestShell({super.key});

  @override
  State<PublicGuestShell> createState() => _PublicGuestShellState();
}

class _PublicGuestShellState extends State<PublicGuestShell> {
  int _tab = 0;

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final kk = Localizations.localeOf(context).languageCode == 'kk';
    return Scaffold(
      appBar:
          _tab == 0 ? null : AppBar(title: Text(kk ? 'Аккаунт' : 'Аккаунт')),
      body: IndexedStack(
        index: _tab,
        children: [
          const RestaurantsScreen(),
          _AccountLanding(
            kk: kk,
            onLogin: () => _open(const LoginScreen()),
            onGuestSignup: () => _open(const RegisterGuestScreen()),
            onRestaurantSignup: () => _open(const RegisterRestaurantScreen()),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(Icons.storefront),
            label: kk ? 'Мейрамханалар' : 'Рестораны',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: kk ? 'Аккаунт' : 'Аккаунт',
          ),
        ],
      ),
    );
  }
}

class _AccountLanding extends StatelessWidget {
  const _AccountLanding({
    required this.kk,
    required this.onLogin,
    required this.onGuestSignup,
    required this.onRestaurantSignup,
  });

  final bool kk;
  final VoidCallback onLogin;
  final VoidCallback onGuestSignup;
  final VoidCallback onRestaurantSignup;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            gradient: accentGradient(Theme.of(context).colorScheme.primary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.restaurant_menu,
                    size: 36, color: Theme.of(context).colorScheme.onPrimary),
                const SizedBox(height: 12),
                Text(
                  kk ? 'Stolik-ке қош келдіңіз!' : 'Добро пожаловать в Stolik!',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  kk
                      ? 'Мейрамханаларды қарап, үстелді онлайн брондаңыз.'
                      : 'Находите рестораны и бронируйте стол онлайн.',
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.onPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onLogin,
            icon: const Icon(Icons.login),
            label: Text(kk ? 'Кіру' : 'Войти'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onGuestSignup,
            icon: const Icon(Icons.person_add_alt_1),
            label: Text(kk ? 'Қонақ ретінде тіркелу' : 'Создать аккаунт гостя'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onRestaurantSignup,
            icon: const Icon(Icons.storefront),
            label: Text(kk ? 'Мейрамхананы қосу' : 'Подключить ресторан'),
          ),
          const SizedBox(height: 12),
          Text(
            kk
                ? 'Каталогты аккаунтсыз көруге болады. Брондау үшін телефон нөміріңізбен тіркеліңіз.'
                : 'Каталог доступен без регистрации. Для бронирования войдите или создайте аккаунт.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );
}
