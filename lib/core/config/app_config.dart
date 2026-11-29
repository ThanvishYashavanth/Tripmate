import 'dart:io';

/// Central configuration for TripMate.
///
/// Secrets and environment-specific values should not be committed to source
/// control. This file reads them from environment variables with safe fallbacks
/// so the app compiles without real credentials.
///
/// For local development, define these environment variables before running:
///   export TRIPMATE_GOOGLE_SERVER_CLIENT_ID='...'
///   export TRIPMATE_WEB_VAPID_KEY='...'
class AppConfig {
  AppConfig._();

  /// Google OAuth Web client ID used for Google Sign-In on native platforms.
  ///
  /// Replace the fallback with your own client ID from the Google Cloud Console
  /// (never commit a real production value here).
  static String get googleServerClientId {
    return Platform.environment['TRIPMATE_GOOGLE_SERVER_CLIENT_ID'] ??
        '868666284113-6cuqeaf5r4vqn94evolsdalotn0t2odq.apps.googleusercontent.com';
  }

  /// Public Web Push VAPID key used for FCM web push registration.
  static String get webVapidKey {
    return Platform.environment['TRIPMATE_WEB_VAPID_KEY'] ?? '';
  }

  /// Firebase project identifier displayed in setup errors.
  static const String firebaseProjectId = 'tripmate-f7aa2';

  /// Whether the app is running with placeholder credentials.
  static bool get hasPlaceholderCredentials {
    return webVapidKey.isEmpty ||
        googleServerClientId.contains('6cuqeaf5r4vqn94evolsdalotn0t2odq');
  }
}
