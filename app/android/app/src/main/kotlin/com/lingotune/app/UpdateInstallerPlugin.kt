package com.lingotune.app

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Нативная установка скачанного APK-обновления через системный
 * PackageInstaller — MethodChannel `lingotune/update_installer`
 * (lingotune-026). Канон — LeCards UpdateManager (CARDS/020).
 *
 * Зачем вместо open_filex/ACTION_VIEW: на ряде ROM (ColorOS/Realme UI,
 * MIUI) интент «открыть APK» без системного разрешения «установка из этого
 * источника» молча не взлетал — установка не начиналась, у пользователя
 * не было ни подсказки, ни пути выдать разрешение (жалоба Артёма на
 * v5.12.6: «Instalarea nu a putut fi pornită»). Сессия PackageInstaller
 * честно различает «нет разрешения» (Dart отправляет в настройки и
 * продолжает сам после возврата) и живой результат установки.
 */
class UpdateInstallerPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var appContext: Context? = null
    private var methodChannel: MethodChannel? = null

    companion object {
        private const val TAG = "UpdateInstallerPlugin"
        private const val CHANNEL = "lingotune/update_installer"

        // Канал для приёмника установки: при удачной замене пакета процесс
        // убивается, и Dart-стороне результат уже не доставить — приёмник
        // тогда сам перезапускает программу. Пока движок жив (отложенная
        // установка, ошибка) — результат уходит в Dart.
        @Volatile
        var channelForReceiver: MethodChannel? = null
            private set
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        methodChannel = MethodChannel(binding.binaryMessenger, CHANNEL)
        methodChannel!!.setMethodCallHandler(this)
        channelForReceiver = methodChannel
        // Приложение запустилось (в т.ч. после обновления) — служебное
        // уведомление «обновление установлено» больше не нужно (lingotune-026).
        runCatching {
            val manager = binding.applicationContext
                .getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
            manager.cancel(UpdateInstallReceiver.NOTIFICATION_ID)
        }
        Log.d(TAG, "Attached to engine")
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel?.setMethodCallHandler(null)
        if (channelForReceiver === methodChannel) channelForReceiver = null
        methodChannel = null
        appContext = null
        Log.d(TAG, "Detached from engine")
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val ctx = appContext
        if (ctx == null) {
            result.error("NO_CONTEXT", "Application context is null", null)
            return
        }
        when (call.method) {
            "canRequestPackageInstalls" -> result.success(canRequestPackageInstalls(ctx))

            "openInstallPermissionSettings" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                    // До Android 8 разрешения «из этого источника» нет вовсе.
                    result.success(true)
                    return
                }
                try {
                    ctx.startActivity(
                        Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:${ctx.packageName}")
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    result.success(true)
                } catch (e: Exception) {
                    Log.e(TAG, "openInstallPermissionSettings failed", e)
                    result.success(false)
                }
            }

            "installApk" -> {
                val path = call.arguments as? String
                if (path.isNullOrEmpty()) {
                    result.error("BAD_ARGS", "installApk needs a file path", null)
                    return
                }
                try {
                    installApk(ctx, path)
                    result.success(true)
                } catch (e: Exception) {
                    Log.e(TAG, "installApk failed", e)
                    result.success(false)
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun canRequestPackageInstalls(ctx: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            ctx.packageManager.canRequestPackageInstalls()

    private fun installApk(ctx: Context, path: String) {
        val file = File(path)
        if (!file.exists()) throw IllegalArgumentException("APK не найден: $path")

        val installer = ctx.packageManager.packageInstaller
        val params =
            PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        // Самообновление на виду у пользователя: просим систему не спрашивать
        // лишний экран подтверждения (Android 12+). Флаг — просьба: система
        // вправе показать подтверждение и без него.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }
        val session = installer.openSession(installer.createSession(params))
        try {
            session.openWrite("lingotune", 0, file.length()).use { out ->
                file.inputStream().use { it.copyTo(out) }
                session.fsync(out)
            }
            val statusIntent = Intent(ctx, UpdateInstallReceiver::class.java)
                .setAction(UpdateInstallReceiver.ACTION_STATUS)
            // Статус-приёмник обязан быть mutable: Android 14+ отвергает
            // commit() с immutable PendingIntent (LeCards, CARDS/021).
            val pending = PendingIntent.getBroadcast(
                ctx, 0, statusIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            )
            session.commit(pending.intentSender)
            Log.d(TAG, "Install session committed (${file.length()} bytes)")
        } finally {
            session.close()
        }
    }
}
