
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'device_platform',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/com/parentguard/device_platform/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.parentguard.device_platform'),
  ),
)
@HostApi()
abstract class DevicePlatformPluginApi {
  String getPlatformVersion();

  List<String> getDeviceInfo();

  bool hasPermission(String permission);
}
