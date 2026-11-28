/// Compile-time feature flag separating Full builds (with local Android
/// NotificationListenerService for Auto-Catat) from Share builds (Rp 0 direct
/// APK sharing without BIND_NOTIFICATION_LISTENER_SERVICE so Google Play
/// Protect Enhanced Fraud Protection never blocks installation).
const bool kAutoCaptureSupported = bool.fromEnvironment(
  'ENABLE_AUTO_CAPTURE',
  defaultValue: true,
);
