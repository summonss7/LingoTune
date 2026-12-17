package com.lingotune.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import android.util.Log

/**
 * Результат установки обновления через PackageInstaller (lingotune-026):
 * явный интент из PendingIntent сессии, поэтому ресивер не экспортируется.
 * Канон — LeCards UpdateInstallReceiver (CARDS/020/021).
 *
 * STATUS_PENDING_USER_ACTION — система просит подтвердить замену пакета:
 * экран подтверждения приходит интентом (EXTRA_INTENT), и запустить его
 * обязано само приложение — без этого установка молча висит (поймано
 * E2E LeCards на API 36).
 *
 * STATUS_SUCCESS — старый процесс уже убит системой; ресивер поднят в
 * новом. Прямой перезапуск программы отсюда Android 12+ блокирует
 * (Background Activity Launch, поймано E2E lingotune-026: BAL_BLOCK,
 * пользователь оставался на лончере). Поэтому: пробуем запустить напрямую
 * (на младых Android и части ROM проходит) и ВСЕГДА ставим уведомление
 * «обновление установлено — открыть» — тап по уведомлению открывает
 * приложение без BAL-ограничений. Живому Dart-движку результат тоже
 * уходит по каналу; приложение гасит уведомление при старте
 * (UpdateInstallerPlugin).
 *
 * Неудача (чужая подпись, отмена, обрыв файла) — честным сообщением в
 * Dart, а если процесс мёрт — тем же уведомлением.
 */
class UpdateInstallReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_STATUS) return
        val status = intent.getIntExtra(
            PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE
        )
        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                if (confirm != null) {
                    confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    runCatching { context.startActivity(confirm) }
                }
            }

            PackageInstaller.STATUS_SUCCESS -> {
                notifyFlutter("success", null)
                relaunchAfterUpdate(context)
            }

            else -> {
                val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
                Log.e(TAG, "Install failed: status=$status message=$message")
                val text = message ?: "ошибка установки ($status)"
                notifyFlutter("failure", text)
                postNotification(context, "Update not installed", text)
            }
        }
    }

    /** Лучший перезапуск после обновления, какой позволяет система (lingotune-026). */
    private fun relaunchAfterUpdate(context: Context) {
        val launch = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
        if (launch != null) {
            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            runCatching { context.startActivity(launch) }
        }
        // Даже если прямой запуск прошёл — уведомление не помешает: приложение
        // снимет его в первом кадре. А если Android заблокировал запуск из
        // фона (стандарт на 12+), уведомление — единственный путь назад.
        postNotification(context, "Update installed", "Tap to open LingoTune")
    }

    private fun postNotification(context: Context, title: String, text: String) {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID, "LingoTune updates",
                NotificationManager.IMPORTANCE_DEFAULT
            )
            manager.createNotificationChannel(channel)
        }
        val launch = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
        val contentIntent = PendingIntent.getActivity(
            context, NOTIFICATION_ID, launch,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
        )
        val icon = context.applicationInfo.icon
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            android.app.Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            android.app.Notification.Builder(context)
        }
        builder.setSmallIcon(icon)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(contentIntent)
            .setAutoCancel(true)
        // Без POST_NOTIFICATIONS (отозвано/не выдано) уведомление молча не
        // покажется — это мягкая деградация, не ошибка.
        runCatching { manager.notify(NOTIFICATION_ID, builder.build()) }
    }

    private fun notifyFlutter(status: String, message: String?) {
        val channel = UpdateInstallerPlugin.channelForReceiver ?: return
        val args = mutableMapOf<String, Any?>("status" to status)
        if (message != null) args["message"] = message
        runCatching { channel.invokeMethod("onInstallResult", args) }
    }

    companion object {
        private const val TAG = "UpdateInstallReceiver"
        const val ACTION_STATUS = "com.lingotune.app.UPDATE_INSTALL_STATUS"

        /** Канал и id служебного уведомления обновления —
         *  UpdateInstallerPlugin гасит его при старте приложения. */
        const val CHANNEL_ID = "lingotune_updates"
        const val NOTIFICATION_ID = 2601
    }
}

