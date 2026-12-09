import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'device_platform_pigeon.dart';

abstract class DevicePlatformPlatform extends PlatformInterface {
  /// Constructs a DevicePlatformPlatform.
  DevicePlatformPlatform() : super(token: _token);

  static final Object _token = Object();

  static DevicePlatformPlatform _instance = PigeonDevicePlatform();

  /// The instance of [DevicePlatformPlatform] to use.
  ///
  /// Defaults to [PigeonDevicePlatform].
  static DevicePlatformPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [DevicePlatformPlatform] when
  /// they register themselves.
  static set instance(DevicePlatformPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
