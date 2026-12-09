
import 'src/messages.g.dart';
import 'device_platform_platform_interface.dart';

class DevicePlatform {
  final DevicePlatformPluginApi _hostApi = DevicePlatformPluginApi();

  Future<String?> getPlatformVersion() {
    return DevicePlatformPlatform.instance.getPlatformVersion();
  }

  Future<List<String>> getDeviceInfo() {
    return _hostApi.getDeviceInfo();
  }

  Future<bool> hasPermission(String permission) {
    return _hostApi.hasPermission(permission);
  }
}
