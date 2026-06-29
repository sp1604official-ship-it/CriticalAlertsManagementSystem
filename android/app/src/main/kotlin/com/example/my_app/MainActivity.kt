package com.example.my_app

import android.app.Activity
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
import android.os.Looper
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val SERVICE_CHANNEL = "com.example.my_app/foreground"
    private val SOUND_CHANNEL   = "com.example.my_app/sound_picker"

    private val REQUEST_CRITICAL = 1001
    private val REQUEST_WARNING  = 1002

    private var pendingResult: MethodChannel.Result? = null
    private var mediaPlayer: MediaPlayer? = null
    private var ignoreNextResume = false

    private val stopAlarmReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            Log.d("CAMS", "Stop alarm broadcast received in MainActivity")
            stopNativeSound()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── Foreground Service Channel ─────────────────────────────
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SERVICE_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    val intent = Intent(this, CamsPollingService::class.java).apply {
                        action = CamsPollingService.ACTION_START
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }
                "stopService" -> {
                    val intent = Intent(this, CamsPollingService::class.java).apply {
                        action = CamsPollingService.ACTION_STOP
                    }
                    startService(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // ── Sound Picker + Playback Channel ───────────────────────
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SOUND_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {

                "pickCriticalSound" -> {
                    pendingResult = result
                    openSoundPicker(REQUEST_CRITICAL, call.argument("currentUri"))
                }

                "pickWarningSound" -> {
                    pendingResult = result
                    openSoundPicker(REQUEST_WARNING, call.argument("currentUri"))
                }

                "playSound" -> {
                    val uriString = call.argument<String>("uri")
                    ignoreNextResume = true
                    playNativeSound(uriString)
                    result.success(true)
                }

                "stopSound" -> {
                    stopNativeSound()
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    // ── Lifecycle ─────────────────────────────────────────────────

    override fun onStart() {
        super.onStart()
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

    override fun onResume() {
        super.onResume()

        if (ignoreNextResume) {
            ignoreNextResume = false
            Log.d("CAMS", "onResume ignored — sound just started")
            return
        }

        // User opened app — stop all alarms after short delay
        Handler(Looper.getMainLooper()).postDelayed({
            stopNativeSound()
            sendBroadcast(Intent("com.example.my_app.STOP_ALARM"))
            val nm = getSystemService(Context.NOTIFICATION_SERVICE)
                as android.app.NotificationManager
            nm.cancelAll()
            Log.d("CAMS", "App resumed — alarms stopped, notifications cleared")
        }, 300L)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // Notification tapped — app already running — stop alarms
        Log.d("CAMS", "onNewIntent — stopping alarms")
        stopNativeSound()
        sendBroadcast(Intent("com.example.my_app.STOP_ALARM"))
        val nm = getSystemService(Context.NOTIFICATION_SERVICE)
            as android.app.NotificationManager
        nm.cancelAll()
    }

    override fun onStop() {
        super.onStop()
        try {
            unregisterReceiver(stopAlarmReceiver)
        } catch (e: Exception) { }
    }

    override fun onDestroy() {
        super.onDestroy()
        stopNativeSound()
    }

    // ── Sound Picker ──────────────────────────────────────────────

    private fun openSoundPicker(requestCode: Int, currentUri: String?) {
        val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
            putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALL)
            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
            putExtra(
                RingtoneManager.EXTRA_RINGTONE_TITLE,
                if (requestCode == REQUEST_CRITICAL) "Select Critical Alert Sound"
                else "Select Warning Sound"
            )
            if (currentUri != null) {
                putExtra(
                    RingtoneManager.EXTRA_RINGTONE_EXISTING_URI,
                    Uri.parse(currentUri)
                )
            }
        }
        startActivityForResult(intent, requestCode)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (resultCode == Activity.RESULT_OK &&
            (requestCode == REQUEST_CRITICAL || requestCode == REQUEST_WARNING)
        ) {
            val uri = data?.getParcelableExtra<Uri>(
                RingtoneManager.EXTRA_RINGTONE_PICKED_URI
            )
            pendingResult?.success(uri?.toString())
        } else {
            pendingResult?.success(null)
        }
        pendingResult = null
    }

    // ── Native Sound Playback (looping) ───────────────────────────

    private fun playNativeSound(uriString: String?) {
        stopNativeSound()
        Log.d("CAMS", "playNativeSound uri=$uriString")
        if (uriString == null) return

        try {
            val uri = Uri.parse(uriString)
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(applicationContext, uri)
                isLooping = true
                prepare()
                start()
            }
            mediaPlayer = mp
            Log.d("CAMS", "Looping alarm started")
        } catch (e: Exception) {
            Log.e("CAMS", "playNativeSound error: ${e.message}")
        }
    }

    private fun stopNativeSound() {
        try {
            mediaPlayer?.let {
                if (it.isPlaying) it.stop()
                it.release()
                Log.d("CAMS", "Looping alarm stopped")
            }
        } catch (e: Exception) {
            Log.e("CAMS", "stopNativeSound error: ${e.message}")
        }
        mediaPlayer = null
    }
}