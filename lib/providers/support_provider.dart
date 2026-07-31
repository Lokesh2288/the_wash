import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/support_settings_model.dart';
import '../services/support_service.dart';

/// ---------------------------------------------------------------------------
/// Support Service Provider
/// ---------------------------------------------------------------------------

final supportServiceProvider = Provider<SupportService>((ref) {
  return SupportService();
});

/// ---------------------------------------------------------------------------
/// Real-time Support Settings
/// Used by SupportHomeScreen
/// ---------------------------------------------------------------------------

final supportSettingsProvider =
StreamProvider<SupportSettingsModel>((ref) {
  final service = ref.watch(supportServiceProvider);

  return service.watchSupportSettings();
});

/// ---------------------------------------------------------------------------
/// One-time Support Settings
/// Useful for forms or admin screens
/// ---------------------------------------------------------------------------

final supportSettingsFutureProvider =
FutureProvider<SupportSettingsModel>((ref) {
  final service = ref.watch(supportServiceProvider);

  return service.getSupportSettings();
});

/// ---------------------------------------------------------------------------
/// Support Online Status
/// ---------------------------------------------------------------------------

final supportOnlineProvider = Provider<bool>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.isSupportOnline,
    orElse: () => false,
  );
});

/// ---------------------------------------------------------------------------
/// Working Hours
/// ---------------------------------------------------------------------------

final workingHoursProvider = Provider<String>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.workingHours,
    orElse: () => '',
  );
});

/// ---------------------------------------------------------------------------
/// Response Time
/// ---------------------------------------------------------------------------

final responseTimeProvider = Provider<String>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.responseTime,
    orElse: () => '',
  );
});

/// ---------------------------------------------------------------------------
/// Contact Information
/// ---------------------------------------------------------------------------

final supportPhoneProvider = Provider<String>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.phone,
    orElse: () => '',
  );
});

final supportWhatsappProvider = Provider<String>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.whatsapp,
    orElse: () => '',
  );
});

final supportEmailProvider = Provider<String>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.email,
    orElse: () => '',
  );
});

/// ---------------------------------------------------------------------------
/// Feature Flags
/// ---------------------------------------------------------------------------

final callEnabledProvider = Provider<bool>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.callEnabled,
    orElse: () => false,
  );
});

final whatsappEnabledProvider = Provider<bool>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.whatsappEnabled,
    orElse: () => false,
  );
});

final emailEnabledProvider = Provider<bool>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.emailEnabled,
    orElse: () => false,
  );
});

final faqEnabledProvider = Provider<bool>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.faqEnabled,
    orElse: () => false,
  );
});

final ticketEnabledProvider = Provider<bool>((ref) {
  final settings = ref.watch(supportSettingsProvider);

  return settings.maybeWhen(
    data: (value) => value.ticketEnabled,
    orElse: () => false,
  );
});