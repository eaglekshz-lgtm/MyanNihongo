import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Supabase configuration.
///
/// Production builds should pass these values with --dart-define. A local .env
/// file can still be used during development when it is bundled by the runner.
class SupabaseConfig {
  SupabaseConfig._();

  static const String _supabaseUrlFromDefine = String.fromEnvironment(
    'SUPABASE_URL',
  );
  static const String _supabaseAnonKeyFromDefine = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static const String _supabaseUrlPlaceholder = 'YOUR_SUPABASE_URL';
  static const String _supabaseAnonKeyPlaceholder = 'YOUR_SUPABASE_ANON_KEY';

  /// Your Supabase project URL.
  static String get supabaseUrl => _readConfigValue(
    dartDefineValue: _supabaseUrlFromDefine,
    dotenvKey: 'SUPABASE_URL',
    placeholder: _supabaseUrlPlaceholder,
  );

  /// Your Supabase anonymous key.
  ///
  /// This is safe to use in client-side code when row-level security is set up
  /// correctly in Supabase.
  static String get supabaseAnonKey => _readConfigValue(
    dartDefineValue: _supabaseAnonKeyFromDefine,
    dotenvKey: 'SUPABASE_ANON_KEY',
    placeholder: _supabaseAnonKeyPlaceholder,
  );

  /// Check if Supabase is configured
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      supabaseUrl != _supabaseUrlPlaceholder &&
      supabaseAnonKey != _supabaseAnonKeyPlaceholder;

  static String _readConfigValue({
    required String dartDefineValue,
    required String dotenvKey,
    required String placeholder,
  }) {
    if (dartDefineValue.isNotEmpty) return dartDefineValue;
    if (!dotenv.isInitialized) return placeholder;
    return dotenv.env[dotenvKey] ?? placeholder;
  }
}
