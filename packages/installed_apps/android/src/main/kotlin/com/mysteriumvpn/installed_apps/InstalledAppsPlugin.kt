package com.mysteriumvpn.installed_apps

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Process
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.ByteArrayOutputStream

private const val CHANNEL = "network.mysterium/installed_apps"

class InstalledAppsPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        val messenger = binding.binaryMessenger
        // Labels and icons are read from each app's own resources, too slow for the UI thread.
        channel = MethodChannel(
            messenger,
            CHANNEL,
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        )
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "launchable" -> result.success(launchable().map(::describe))
                "installed" -> result.success(installed(call.argument<List<String>>("packages")!!))
                "icon" -> result.success(
                    icon(call.argument<String>("package")!!, call.argument<Int>("size")!!),
                )
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("installed_apps", "${e.javaClass.simpleName}: ${e.message}", null)
        }
    }

    /** Launchable apps that can use the network, this one aside; [only] narrows it to one. */
    private fun launchable(only: String? = null): List<ApplicationInfo> {
        val launcher = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .setPackage(only)
        return context.packageManager.queryIntentActivities(launcher, 0)
            .map { it.activityInfo.applicationInfo }
            .distinctBy { it.packageName }
            .filter { it.packageName != context.packageName && ownsItsTraffic(it) }
    }

    // A VPN leaves out whole user IDs, so an app that shares its ID would take others along.
    private fun ownsItsTraffic(app: ApplicationInfo): Boolean {
        val packageManager = context.packageManager
        return Process.isApplicationUid(app.uid) &&
            packageManager.getPackagesForUid(app.uid)?.size == 1 &&
            packageManager.checkPermission(Manifest.permission.INTERNET, app.packageName) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun describe(app: ApplicationInfo): Map<String, String> = mapOf(
        "package" to app.packageName,
        "name" to app.loadLabel(context.packageManager).toString(),
    )

    // The picker's own rule, so that an app it cannot show is never left out of the VPN.
    private fun installed(packages: List<String>): List<String> =
        packages.filter { launchable(only = it).isNotEmpty() }

    private fun icon(packageName: String, size: Int): ByteArray? {
        val drawable = try {
            context.packageManager.getApplicationIcon(packageName)
        } catch (_: PackageManager.NameNotFoundException) {
            return null
        }
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        drawable.setBounds(0, 0, size, size)
        drawable.draw(Canvas(bitmap))
        val png = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, png)
        bitmap.recycle()
        return png.toByteArray()
    }
}
