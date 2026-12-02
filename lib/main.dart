import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'blocs/auth_bloc.dart';
import 'blocs/city_cubit.dart';
import 'blocs/checklist_bloc.dart';
import 'blocs/language_cubit.dart';
import 'blocs/data_cubit.dart';
import 'blocs/theme_bloc.dart';
import 'constants.dart';
import 'data/app_repository.dart';
import 'models/user.dart';
import 'screens/guest/guest_shell.dart';
import 'screens/guest/public_guest_shell.dart';
import 'screens/shared/backend_required_screen.dart';
import 'screens/staff/staff_shell.dart';
import 'services/api_client.dart';
import 'services/backend_config.dart';
import 'services/photo_service.dart';
import 'services/supabase_backend.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru'); // русские даты
  await initializeDateFormatting('kk');
  SupabaseBackend? backend;
  try {
    backend = await SupabaseBackend.initialize();
  } catch (_) {
    if (kDebugMode) rethrow;
    runApp(const BackendRequiredApp());
    return;
  }
  if (!kDebugMode &&
      !BackendConfig.demoDataEnabled &&
      !BackendConfig.isProductionConfigured) {
    runApp(const BackendRequiredApp());
    return;
  }
  final prefs = await SharedPreferences.getInstance();
  final store = StorageService(prefs);
  final repo = AppRepository(store, backend: backend);
  await repo.load();

  runApp(StolikApp(store: store, repo: repo));
}

class StolikApp extends StatelessWidget {
  const StolikApp({super.key, required this.store, required this.repo});

  final StorageService store;
  final AppRepository repo;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ApiClient>(create: (_) => ApiClient()),
        RepositoryProvider<PhotoService>(create: (_) => PhotoService()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => DataCubit(repo)),
          BlocProvider(create: (_) => AuthBloc(repo)),
          BlocProvider(create: (_) => CityCubit(store)),
          BlocProvider(create: (_) => ChecklistBloc(store)),
          BlocProvider(create: (_) => ThemeBloc(store)),
          BlocProvider(create: (_) => LanguageCubit(store)),
        ],
        child: BlocBuilder<LanguageCubit, Locale>(
          builder: (context, locale) => BlocBuilder<ThemeBloc, ThemeState>(
            builder: (context, themeState) {
              final accent = accentOptions[themeState.accentIndex].color;
              return MaterialApp(
                title: appName,
                debugShowCheckedModeBanner: false,
                theme: buildTheme(accent),
                locale: locale,
                supportedLocales: const [Locale('ru'), Locale('kk')],
                localizationsDelegates: const [
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                // Не вошли — экран входа. Гость и сотрудник видят разные кабинеты.
                home: BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, auth) {
                    final user = auth.user;
                    if (user == null) return const PublicGuestShell();
                    if (user.role == UserRole.guest) {
                      return GuestShell(key: ValueKey(user.id));
                    }
                    return StaffShell(key: ValueKey(user.id));
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
