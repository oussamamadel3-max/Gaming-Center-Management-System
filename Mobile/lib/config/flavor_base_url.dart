import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _flavorChannel = MethodChannel('gaming_center/flavor');

/// Build-time API origin. Android flavors supply it from resources.
/// `flutter test` and non-Android targets keep the local development default
/// unless `API_BASE_URL` was passed with `--dart-define`.
Future<String> resolveApiBaseUrl() async {
  const fromDefine = String.fromEnvironment('API_BASE_URL');
  if (fromDefine.isNotEmpty) {
    return fromDefine;
  }

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      final url = await _flavorChannel.invokeMethod<String>('baseUrl');
      if (url != null && url.isNotEmpty) {
        return url;
      }
    } on MissingPluginException {
      // Widget tests and desktop runs have no flavor channel.
    }
  }

  return 'http://localhost:5012';
}
