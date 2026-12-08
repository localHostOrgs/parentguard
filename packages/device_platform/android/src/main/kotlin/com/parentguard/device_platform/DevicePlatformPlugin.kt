
package com.parentguard.device_platform

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin

class DevicePlatformPlugin :
    FlutterPlugin,
    DevicePlatformPluginApi {

    private lateinit var appContext: Context

    override fun onAttachedToEngine(
        flutterPluginBinding: FlutterPlugin.FlutterPluginBinding
    ) {
        appContext = flutterPluginBinding.applicationContext

        DevicePlatformPluginApi.setUp(
            flutterPluginBinding.binaryMessenger,
            this
        )
    }

    override fun getPlatformVersion(): String {
        return "Android ${Build.VERSION.RELEASE}"
    }

    override fun getDeviceInfo(): List<String> {
        return listOf(
            Build.MANUFACTURER,
            Build.MODEL,
            Build.VERSION.RELEASE
        )
    }

    override fun hasPermission(permission: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }

        return appContext.checkSelfPermission(permission) ==
            PackageManager.PERMISSION_GRANTED
    }

    override fun onDetachedFromEngine(
        binding: FlutterPlugin.FlutterPluginBinding
    ) {
        DevicePlatformPluginApi.setUp(binding.binaryMessenger, null)
    }
}
