import 'package:flutter_test/flutter_test.dart';
import 'package:device_platform/device_platform.dart';
import 'package:device_platform/device_platform_pigeon.dart';
import 'package:device_platform/device_platform_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockDevicePlatformPlatform
    with MockPlatformInterfaceMixin
    implements DevicePlatformPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final initialPlatform = DevicePlatformPlatform.instance;

  test('PigeonDevicePlatform is the default instance', () {
    expect(initialPlatform, isInstanceOf<PigeonDevicePlatform>());
  });

  test('getPlatformVersion', () async {
    DevicePlatform devicePlatformPlugin = DevicePlatform();
    MockDevicePlatformPlatform fakePlatform = MockDevicePlatformPlatform();
    DevicePlatformPlatform.instance = fakePlatform;

    expect(await devicePlatformPlugin.getPlatformVersion(), '42');
  });
}
