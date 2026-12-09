import 'package:flutter/foundation.dart';

import 'device_platform_platform_interface.dart';
import 'src/messages.g.dart';

/// An implementation of [DevicePlatformPlatform] that uses Pigeon, for
/// non-web platforms.
class PigeonDevicePlatform extends DevicePlatformPlatform {
  /// Creates a new plugin implementation instance.
  PigeonDevicePlatform({@visibleForTesting DevicePlatformPluginApi? api})
    : _hostApi = api ?? DevicePlatformPluginApi();

  final DevicePlatformPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }
}
