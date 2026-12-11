package com.example.mobile

import android.app.*
import android.content.*
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import org.json.JSONObject
import java.util.Calendar

object AlarmRuntime {
    private const val PREFS = "class_alarms"
    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < 31) return true
        val manager = context.getSystemService(AlarmManager::class.java)
        return manager.canScheduleExactAlarms()
    }
    fun openExactAlarmSettings(context: Context) {
        if (Build.VERSION.SDK_INT < 31) return
        val intent = Intent(
            Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
            Uri.parse("package:${context.packageName}")
        )
        if (context !is Activity) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }
    fun schedule(context: Context, id: Int, at: Long, body: String) {
        val manager = context.getSystemService(AlarmManager::class.java)
        if (!canScheduleExactAlarms(context)) throw SecurityException("Izin alarm presisi belum diberikan")
        val intent = Intent(context, AlarmReceiver::class.java).putExtra("id", id)
        val pending = PendingIntent.getBroadcast(context, id, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(id.toString(), JSONObject().put("at", at).put("body", body).toString()).apply()
    }
    fun cancel(context: Context, id: Int) {
        val pending = PendingIntent.getBroadcast(context, id, Intent(context, AlarmReceiver::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        context.getSystemService(AlarmManager::class.java).cancel(pending)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(id.toString()).apply()
    }
    fun fire(context: Context, body: String) {
        val intent = Intent(context, AlarmSoundService::class.java).putExtra("body", body)
        if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent) else context.startService(intent)
    }
    fun restore(context: Context, ringId: Int? = null) {
        val entries = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).all.toMap()
        for ((key, value) in entries) {
            val id = key.toIntOrNull() ?: continue
            val data = try { JSONObject(value as String) } catch (_: Exception) { continue }
            var at = data.optLong("at")
            val body = data.optString("body")
            if (id == ringId) fire(context, body)
            while (at <= System.currentTimeMillis()) {
                val calendar = Calendar.getInstance().apply { timeInMillis = at; add(Calendar.DAY_OF_YEAR, 7) }
                at = calendar.timeInMillis
            }
            try { schedule(context, id, at, body) } catch (_: SecurityException) { }
        }
    }
}

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_MY_PACKAGE_REPLACED || intent.action == Intent.ACTION_TIME_CHANGED || intent.action == Intent.ACTION_TIMEZONE_CHANGED) {
            AlarmRuntime.restore(context)
        } else {
            AlarmRuntime.restore(context, intent.getIntExtra("id", -1))
        }
    }
}

class AlarmSoundService : Service() {
    private var player: MediaPlayer? = null
    override fun onBind(intent: Intent?): IBinder? = null
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "stop") { stopSelf(); return START_NOT_STICKY }
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel("ringing_alarm", "Alarm aktif", NotificationManager.IMPORTANCE_HIGH).apply { setSound(null, null) })
        val stop = PendingIntent.getService(this, 0, Intent(this, AlarmSoundService::class.java).setAction("stop"), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "ringing_alarm") else Notification.Builder(this)
        val notification = builder.setSmallIcon(applicationInfo.icon).setContentTitle("Alarm pengingat kelas").setContentText(intent?.getStringExtra("body") ?: "Alarm aktif").setOngoing(true).setCategory(Notification.CATEGORY_ALARM).setContentIntent(open).addAction(0, "Hentikan", stop).build()
        startForeground(19001, notification)
        if (player == null) {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM) ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            player = MediaPlayer().apply {
                setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
                setDataSource(this@AlarmSoundService, uri)
                isLooping = true
                prepare()
                start()
            }
        }
        return START_NOT_STICKY
    }
    override fun onDestroy() { player?.release(); player = null; super.onDestroy() }
}
