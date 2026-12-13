package id.pidzx.pidzx

import android.app.ActivityManager
import android.content.Intent
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val channel = "pidzx/game_apps"
    private val gamePackages = listOf("com.dts.freefireth", "com.dts.freefiremax")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "detectGames" -> {
                    val found = mutableMapOf<String, Boolean>()
                    for (pkg in gamePackages) {
                        found[pkg] = try {
                            if (Build.VERSION.SDK_INT >= 33) {
                                packageManager.getApplicationInfo(pkg, android.content.pm.PackageManager.ApplicationInfoFlags.of(0))
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getApplicationInfo(pkg, 0)
                            }
                            true
                        } catch (_: Exception) { false }
                    }
                    result.success(found)
                }
                "launchGame" -> {
                    val pkg = call.argument<String>("package")
                    if (pkg == null) { result.error("BAD_ARGS", "Package kosong", null); return@setMethodCallHandler }
                    val intent = packageManager.getLaunchIntentForPackage(pkg)
                    if (intent == null) { result.success(false) }
                    else {
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                }
                "openAppSettings" -> {
                    val pkg = call.argument<String>("package")
                    if (pkg == null) { result.error("BAD_ARGS", "Package kosong", null); return@setMethodCallHandler }
                    try {
                        startActivity(Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$pkg")))
                        result.success(true)
                    } catch (e: Exception) { result.error("SETTINGS_ERROR", e.message, null) }
                }
                "openDisplaySettings" -> {
                    try {
                        startActivity(Intent(android.provider.Settings.ACTION_DISPLAY_SETTINGS))
                        result.success(true)
                    } catch (e: Exception) { result.error("DISPLAY_SETTINGS_ERROR", e.message, null) }
                }
                "openDndSettings" -> {
                    try {
                        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Intent(android.provider.Settings.ACTION_ZEN_MODE_SETTINGS)
                        } else {
                            Intent(android.provider.Settings.ACTION_SOUND_SETTINGS)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) { result.error("DND_SETTINGS_ERROR", e.message, null) }
                }
                "deviceStats" -> {
                    val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    val mi = ActivityManager.MemoryInfo()
                    am.getMemoryInfo(mi)
                    val total = mi.totalMem / (1024L * 1024L)
                    val avail = mi.availMem / (1024L * 1024L)
                    val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
                    val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
                    val temp = try {
                        val battery = registerReceiver(null, android.content.IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                        val t = battery?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, -1) ?: -1
                        if (t >= 0) String.format("%.1f °C", t / 10.0) else "Tidak tersedia"
                    } catch (_: Exception) { "Tidak tersedia" }
                    result.success(mapOf(
                        "ram" to "$avail MB tersedia / $total MB",
                        "battery" to if (level >= 0) "$level%" else "Tidak tersedia",
                        "temperature" to temp
                    ))
                }
                else -> result.notImplemented()
            }
        }
    }
}
