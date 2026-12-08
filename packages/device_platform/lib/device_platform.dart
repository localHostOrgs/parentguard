
import 'device_platform_platform_interface.dart';

class DevicePlatform {
  Future<String?> getPlatformVersion() {
    return DevicePlatformPlatform.instance.getPlatformVersion();
  }
}
