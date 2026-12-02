import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../theme/app_theme.dart';

/// Prevents a misconfigured production build from silently accepting local-only
/// bookings that cannot reach a restaurant.
class BackendRequiredApp extends StatelessWidget {
  const BackendRequiredApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(accentOptions.first.color),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_outlined,
                        size: 54, color: accentOptions.first.color),
                    const SizedBox(height: 18),
                    const Text('Сервис временно недоступен',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        )),
                    const SizedBox(height: 10),
                    const Text(
                      'Сервис ещё не настроен для production. Попробуйте позже.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
