import 'package:flutter/foundation.dart';

/// Build-time connection settings. Never put a Supabase service-role key here.
class BackendConfig {
  const BackendConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const privacyPolicyUrl = String.fromEnvironment('PRIVACY_POLICY_URL');
  static const accountDeletionUrl =
      String.fromEnvironment('ACCOUNT_DELETION_URL');

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  static bool get isProductionConfigured =>
      isSupabaseConfigured &&
      _isHttpsUrl(privacyPolicyUrl) &&
      _isHttpsUrl(accountDeletionUrl);

  static bool _isHttpsUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  static void validate() {
    final hasUrl = supabaseUrl.isNotEmpty;
    final hasKey = supabasePublishableKey.isNotEmpty;
    if (hasUrl != hasKey) {
      throw StateError(
        'Provide both SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY with '
        '--dart-define, or leave both unset for local demo mode.',
      );
    }
  }

  static const demoDataEnabled = bool.fromEnvironment(
    'SERVICE_BOOK_DEMO',
    defaultValue: kDebugMode,
  );
}
