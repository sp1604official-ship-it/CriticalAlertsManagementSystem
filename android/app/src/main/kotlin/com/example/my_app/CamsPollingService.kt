package com.example.my_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat

class CamsPollingService : Service() {

    companion object {
        const val CHANNEL_ID       = "cams_monitoring_channel"
        const val ALERT_CHANNEL_ID = "cams_critical_v2"
        const val WARN_CHANNEL_ID  = "cams_warning_v2"
        const val GEN_CHANNEL_ID   = "cams_general_v2"
        const val NOTIFICATION_ID  = 9999
        const val ACTION_START     = "ACTION_START_CAMS"
        const val ACTION_STOP      = "ACTION_STOP_CAMS"
        const val TAG              = "CAMS_SERVICE"
        const val POLL_INTERVAL_MS = 3000L
        const val FLUTTER_ACTIVE_THRESHOLD_MS = 6000L

        val HIGH_KEYWORDS   = listOf("CRITICAL","FATAL","ERROR","FAIL","FAILURE","DOWN","CRASH","OUTAGE")
        val MEDIUM_KEYWORDS = listOf("WARNING","WARN","ALERT","ATTENTION","CAUTION","DEGRADED","SLOW","THRESHOLD")
        val LOW_KEYWORDS    = listOf("INFO","STATUS","OK","ONLINE","RESTORED","RESOLVED","UPDATE")
    }

    private val handler   = Handler(Looper.getMainLooper())
    private var lastTs    = 0L
    private var whitelist = mutableSetOf<String>()
    private var isPolling = false

    // ── Looping alarm ─────────────────────────────────────────────────
    private var serviceMediaPlayer: MediaPlayer? = null

    private val stopAlarmReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            stopServiceAlarm()
            Log.d(TAG, "Service alarm stopped via broadcast")
        }
    }

    private val pollingRunnable = object : Runnable {
        override fun run() {
            reloadWhitelist()
            if (!isFlutterActive()) {
                pollSmsInbox()
            }
            handler.postDelayed(this, POLL_INTERVAL_MS)
        }
    }

    // ── Lifecycle ─────────────────────────────────────────────────────

    override fun onCreate() {
        super.onCreate()
        deleteAndRecreateChannels()
        reloadWhitelist()
        initLastTimestamp()

        // Register stop-alarm broadcast receiver
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(
                stopAlarmReceiver,
                IntentFilter("com.example.my_app.STOP_ALARM"),
                RECEIVER_NOT_EXPORTED
            )
        } else {
            registerReceiver(
                stopAlarmReceiver,
                IntentFilter("com.example.my_app.STOP_ALARM")
            )
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopPolling()
                stopServiceAlarm()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
                return START_NOT_STICKY
            }
            else -> {
                startForeground(NOTIFICATION_ID, buildMonitoringNotification())
                if (!isPolling) {
                    isPolling = true
                    handler.post(pollingRunnable)
                    Log.d(TAG, "Polling started.")
                }
            }
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        stopPolling()
        stopServiceAlarm()
        try {
            unregisterReceiver(stopAlarmReceiver)
        } catch (e: Exception) {
            // Receiver may not be registered
        }
    }

    // ── Flutter Active Check ──────────────────────────────────────────

    private fun isFlutterActive(): Boolean {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val flutterActiveTs = prefs.getLong("flutter.flutter_active_ts", 0L)
        val now = System.currentTimeMillis()
        val active = (now - flutterActiveTs) < FLUTTER_ACTIVE_THRESHOLD_MS
        if (active) Log.d(TAG, "Flutter is active — Kotlin skipping poll")
        return active
    }

    // ── Polling ───────────────────────────────────────────────────────

    private fun stopPolling() {
        isPolling = false
        handler.removeCallbacks(pollingRunnable)
        Log.d(TAG, "Polling stopped")
    }

    private fun pollSmsInbox() {
        if (whitelist.isEmpty()) {
            Log.d(TAG, "Whitelist empty — skipping poll")
            return
        }

        try {
            val prefs    = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val storedTs = prefs.getLong("flutter.last_sms_ts", 0L)
            if (storedTs > lastTs) lastTs = storedTs

            val cursor = contentResolver.query(
                Uri.parse("content://sms/inbox"),
                arrayOf("address", "body", "date"),
                "date > ?",
                arrayOf(lastTs.toString()),
                "date ASC"
            )

            cursor?.use {
                while (it.moveToNext()) {
                    val sender = it.getString(it.getColumnIndexOrThrow("address")) ?: "Unknown"
                    val body   = it.getString(it.getColumnIndexOrThrow("body"))    ?: ""
                    val date   = it.getLong(it.getColumnIndexOrThrow("date"))

                    if (date > lastTs) {
                        lastTs = date
                        prefs.edit().putLong("flutter.last_sms_ts", lastTs).apply()
                    }

                    processSms(sender, body)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Polling error: ${e.message}")
        }
    }

    // ── SMS Processing ────────────────────────────────────────────────

    private fun processSms(sender: String, body: String) {
        Log.d(TAG, "Kotlin SMS from=$sender")

        if (!isWhitelisted(sender)) {
            Log.d(TAG, "DISCARDED — not whitelisted: $sender")
            return
        }

        val severity = detectSeverity(body.uppercase())
        Log.d(TAG, "ACCEPTED from=$sender severity=$severity")

        when (severity) {
            "HIGH"   -> showCriticalNotification(sender, body)
            "MEDIUM" -> showWarningNotification(sender, body)
            else     -> showGeneralNotification(sender, body)
        }
    }

    // ── Keyword Detection ─────────────────────────────────────────────

    private fun detectSeverity(bodyUpper: String): String {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

        val highRaw = prefs.getString("flutter.custom_high_keywords", null)
        val medRaw  = prefs.getString("flutter.custom_medium_keywords", null)
        val lowRaw  = prefs.getString("flutter.custom_low_keywords", null)

        val highKws = if (highRaw != null) parseFlutterList(highRaw) else HIGH_KEYWORDS
        val medKws  = if (medRaw  != null) parseFlutterList(medRaw)  else MEDIUM_KEYWORDS
        val lowKws  = if (lowRaw  != null) parseFlutterList(lowRaw)  else LOW_KEYWORDS

        highKws.forEach { if (bodyUpper.contains(it)) return "HIGH"   }
        medKws.forEach  { if (bodyUpper.contains(it)) return "MEDIUM" }
        lowKws.forEach  { if (bodyUpper.contains(it)) return "LOW"    }
        return "NONE"
    }

    private fun parseFlutterList(raw: String): List<String> {
        val jsonPart = if (raw.contains("!")) raw.substringAfter("!") else raw
        return jsonPart
            .removePrefix("[")
            .removeSuffix("]")
            .split(",")
            .map { it.trim().removeSurrounding("\"") }
            .filter { it.isNotEmpty() }
    }

    // ── Whitelist ─────────────────────────────────────────────────────

    private fun isWhitelisted(sender: String): Boolean {
        if (whitelist.isEmpty()) return false

        val senderDigits = sender.replace(Regex("[^0-9]"), "")

        return whitelist.any { w ->
            val wDigits = w.replace(Regex("[^0-9]"), "")

            if (wDigits.length >= 7 && senderDigits.length >= 7) {
                senderDigits == wDigits ||
                senderDigits.endsWith(wDigits) ||
                wDigits.endsWith(senderDigits)
            } else {
                sender.uppercase().trim() == w.uppercase().trim()
            }
        }
    }

    private fun reloadWhitelist() {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val raw   = prefs.getString("flutter.sender_whitelist", null)

        if (raw == null || raw.isBlank()) {
            whitelist = mutableSetOf()
            return
        }

        val jsonPart = if (raw.contains("!")) raw.substringAfter("!") else raw

        whitelist = jsonPart
            .removePrefix("[")
            .removeSuffix("]")
            .split(",")
            .map { it.trim().removeSurrounding("\"") }
            .filter { it.isNotEmpty() }
            .toMutableSet()

        Log.d(TAG, "Whitelist: $whitelist")
    }

    // ── Timestamp ─────────────────────────────────────────────────────

    private fun initLastTimestamp() {
        val prefs    = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val storedTs = prefs.getLong("flutter.last_sms_ts", 0L)

        lastTs = if (storedTs == 0L) {
            val now = System.currentTimeMillis()
            prefs.edit().putLong("flutter.last_sms_ts", now).apply()
            Log.d(TAG, "Fresh start — ts=$now")
            now
        } else {
            Log.d(TAG, "Resumed from ts=$storedTs")
            storedTs
        }
    }

    // ── Looping Alarm ─────────────────────────────────────────────────

    private fun playServiceAlarm() {
        stopServiceAlarm()
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)

            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(applicationContext, uri)
                isLooping = true   // Loop continuously until stopped
                prepare()
                start()
            }
            serviceMediaPlayer = mp
            Log.d(TAG, "Service looping alarm started")
        } catch (e: Exception) {
            Log.e(TAG, "playServiceAlarm error: ${e.message}")
        }
    }

    private fun stopServiceAlarm() {
        try {
            serviceMediaPlayer?.let {
                if (it.isPlaying) it.stop()
                it.release()
                Log.d(TAG, "Service looping alarm stopped")
            }
        } catch (e: Exception) {
            Log.e(TAG, "stopServiceAlarm error: ${e.message}")
        }
        serviceMediaPlayer = null
    }

    // ── Notifications ─────────────────────────────────────────────────

    private fun getOpenAppIntent(notifId: Int): android.app.PendingIntent {
    val intent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
    }!!
    return android.app.PendingIntent.getActivity(
        this, notifId, intent,
        android.app.PendingIntent.FLAG_UPDATE_CURRENT or
        android.app.PendingIntent.FLAG_IMMUTABLE
    )
}

private fun showCriticalNotification(sender: String, body: String) {
    val notifId = System.currentTimeMillis().toInt()
    val n = NotificationCompat.Builder(this, ALERT_CHANNEL_ID)
        .setContentTitle("🔴 CRITICAL ALERT from $sender")
        .setContentText(if (body.length > 100) body.substring(0, 100) + "..." else body)
        .setSmallIcon(android.R.drawable.ic_dialog_alert)
        .setPriority(NotificationCompat.PRIORITY_MAX)
        .setCategory(NotificationCompat.CATEGORY_ALARM)
        .setAutoCancel(true)
        .setContentIntent(getOpenAppIntent(notifId))
        .setStyle(NotificationCompat.BigTextStyle().bigText(body))
        .build()
    getSystemService(NotificationManager::class.java).notify(notifId, n)
    playServiceAlarm()
}

private fun showWarningNotification(sender: String, body: String) {
    val notifId = System.currentTimeMillis().toInt()
    val n = NotificationCompat.Builder(this, WARN_CHANNEL_ID)
        .setContentTitle("🟡 WARNING from $sender")
        .setContentText(if (body.length > 100) body.substring(0, 100) + "..." else body)
        .setSmallIcon(android.R.drawable.ic_dialog_info)
        .setPriority(NotificationCompat.PRIORITY_HIGH)
        .setCategory(NotificationCompat.CATEGORY_ALARM)
        .setAutoCancel(true)
        .setContentIntent(getOpenAppIntent(notifId))
        .setStyle(NotificationCompat.BigTextStyle().bigText(body))
        .build()
    getSystemService(NotificationManager::class.java).notify(notifId, n)
    playServiceAlarm()
}

    private fun showGeneralNotification(sender: String, body: String) {
        val notifId = System.currentTimeMillis().toInt()
        val n = NotificationCompat.Builder(this, GEN_CHANNEL_ID)
            .setContentTitle("📩 Message from $sender")
            .setContentText(if (body.length > 80) body.substring(0, 80) + "..." else body)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setVibrate(longArrayOf(0, 250))
            .setAutoCancel(true)
            .build()
        getSystemService(NotificationManager::class.java).notify(notifId, n)
        // No alarm for general messages
    }

    private fun buildMonitoringNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("CAMS Active")
            .setContentText("Monitoring SMS alerts from authorized senders")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    // ── Channels ──────────────────────────────────────────────────────

    private fun deleteAndRecreateChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)

            manager.deleteNotificationChannel(CHANNEL_ID)
            manager.deleteNotificationChannel(ALERT_CHANNEL_ID)
            manager.deleteNotificationChannel(WARN_CHANNEL_ID)
            manager.deleteNotificationChannel(GEN_CHANNEL_ID)

            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "CAMS Monitoring Service",
                    NotificationManager.IMPORTANCE_LOW).apply {
                    description = "Shows while CAMS is actively monitoring"
                })
            manager.createNotificationChannel(
                NotificationChannel(ALERT_CHANNEL_ID, "Critical Alerts",
                    NotificationManager.IMPORTANCE_HIGH).apply {
                    description = "High priority alerts"
                    enableVibration(true)
                    enableLights(true)
                })
            manager.createNotificationChannel(
                NotificationChannel(WARN_CHANNEL_ID, "Warning Alerts",
                    NotificationManager.IMPORTANCE_HIGH).apply {
                    description = "Warning alerts"
                    enableVibration(true)
                })
            manager.createNotificationChannel(
                NotificationChannel(GEN_CHANNEL_ID, "General Messages",
                    NotificationManager.IMPORTANCE_HIGH).apply {
                    description = "General messages"
                    enableVibration(true)
                })
            Log.d(TAG, "Channels recreated")
        }
    }
}