/// Edukkit App-wide Feature Flag Configuration
///
/// FREE_ONLY / MVP MODE
/// Set [freeOnlyMode] to `true` for the initial production launch.
/// When ready to enable payment features, set it to `false` and redeploy.
///
/// ⚠️  This is the single source of truth for all payment/commerce visibility.
///     No code needs to be deleted — just flip this flag.
class AppConfig {
  AppConfig._(); // prevent instantiation

  // ─── BACKEND API CONFIGURATION ────────────────────────────────────────────

  /// Base URL of the Edukkit REST API (without trailing slash).
  /// Override at build time with:
  ///   --dart-define=API_BASE_URL=https://api.edukkit.com/api
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://edukkit-backend-staging.onrender.com/api',
  );

  // ─── LAUNCH MODE ──────────────────────────────────────────────────────────

  /// `true`  → Free-Only MVP mode (no payments, no store, no checkout)
  /// `false` → Paid Courses + DIY Kit Cashfree Checkout enabled
  static const bool freeOnlyMode = false;

  /// Whether the AI Assistant floating mascot / chatbot is enabled.
  /// Disabled for initial launch until routed through a backend proxy.
  static const bool enableAiAssistant = false;

  // ─── CONVENIENCE GETTERS (derived from freeOnlyMode) ─────────────────────

  /// Whether the Store tab and drawer items should be visible.
  static bool get showStore => !freeOnlyMode;

  /// Whether the AI assistant mascot and chatbot entry points are visible.
  static bool get showAiAssistant => enableAiAssistant;

  /// Whether the Cart is accessible to students.
  static bool get showCart => !freeOnlyMode;

  /// Whether the Orders / Payment History sections are visible.
  static bool get showOrders => !freeOnlyMode;

  /// Whether the Checkout flow is reachable.
  static bool get showCheckout => !freeOnlyMode;

  /// Whether payment is required to enrol in a non-free course.
  /// In freeOnlyMode ALL courses are treated as free for UX purposes.
  static bool get requirePaymentForEnrol => !freeOnlyMode;

  /// Whether to show prices and discount badges on course cards.
  static bool get showPricing => !freeOnlyMode;
}
