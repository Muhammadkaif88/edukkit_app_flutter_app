/// Direct Supabase Configuration for Edukkit Flutter App.
///
/// Provide your Supabase Project URL and Anon (publishable) Key from:
/// Supabase Dashboard -> Project Settings -> API
///
/// You can either paste them below OR pass them at build time using:
/// flutter build appbundle --release \
///   --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
class SupabaseConfig {
  SupabaseConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get isConfigured =>
      supabaseUrl.trim().isNotEmpty &&
      supabaseAnonKey.trim().isNotEmpty &&
      !supabaseUrl.contains('YOUR_PROJECT');

  static String get restBaseUrl {
    final clean = supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return clean.isEmpty ? '' : '$clean/rest/v1';
  }

  static String get functionsBaseUrl {
    final clean = supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return clean.isEmpty ? '' : '$clean/functions/v1';
  }
}
