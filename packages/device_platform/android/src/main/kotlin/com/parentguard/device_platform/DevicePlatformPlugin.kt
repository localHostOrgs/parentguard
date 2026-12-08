package com.parentguard.device_platform

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** DevicePlatformPlugin */
class DevicePlatformPlugin :
    FlutterPlugin,
    DevicePlatformPluginApi {
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        DevicePlatformPluginApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        DevicePlatformPluginApi.setUp(binding.binaryMessenger, null)
    }
}
