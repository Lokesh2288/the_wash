import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/support_settings_model.dart';
import '../services/support_settings_service.dart';

final supportSettingsServiceProvider =
Provider(
      (ref) => SupportSettingsService(),
);

final supportSettingsProvider =
StreamProvider<SupportSettingsModel>(
      (ref) {
    return ref
        .read(
      supportSettingsServiceProvider,
    )
        .watchSettings();
  },
);