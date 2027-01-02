package com.menza.siklus

import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val SECURITY_CHANNEL = "com.menza.siklus/security"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SECURITY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "cleanupOtaApks" -> {
                    try {
                        val removedCount = cleanupStaleOtaApks()
                        result.success(removedCount)
                    } catch (e: Exception) {
                        result.error("CLEANUP_FAILED", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun cleanupStaleOtaApks(): Int {
        var deleted = 0
        val otaDirs = listOf(
            File(filesDir, "ota_update"),
            File(cacheDir, "ota_update"),
        )
        for (dir in otaDirs) {
            if (!dir.exists() || !dir.isDirectory) continue
            dir.listFiles()?.forEach { file ->
                if (file.isFile && file.name.endsWith(".apk", ignoreCase = true)) {
                    if (file.delete()) deleted++
                }
            }
        }
        return deleted
    }
}
