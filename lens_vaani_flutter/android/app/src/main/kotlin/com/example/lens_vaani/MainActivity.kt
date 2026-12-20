package com.example.lens_vaani

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.Debug
import android.os.PowerManager
import android.os.StatFs
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.speech.tts.TextToSpeech
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.atan2
import kotlin.math.sqrt

class MainActivity : FlutterActivity(), SensorEventListener {
    private var sensorManager: SensorManager? = null
    private var lightSensor: Sensor? = null
    private var accelSensor: Sensor? = null
    private var sensorsActive = false
    private var latestLux: Float? = null
    private var latestPitchDeg: Float? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Nobody touches the phone while doing squats, so keep the screen on.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        lightSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_LIGHT)
        accelSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    }

    private var nearby: NearbyRadio? = null

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        nearby?.onPermissions(requestCode)
    }

    override fun onDestroy() {
        nearby?.stop()
        stopVgSensors()
        super.onDestroy()
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        when (event.sensor.type) {
            Sensor.TYPE_LIGHT -> latestLux = event.values[0]
            Sensor.TYPE_ACCELEROMETER -> {
                val x = event.values[0]
                val y = event.values[1]
                val z = event.values[2]
                val norm = sqrt(x * x + y * y + z * z)
                if (norm > 0.1f) {
                    // Pitch relative to upright portrait: 0 = horizontal/looking forward, -90 = facing straight down
                    latestPitchDeg = Math.toDegrees(atan2(-z.toDouble(), y.toDouble())).toFloat()
                }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun startVgSensors() {
        if (sensorsActive) return
        sensorsActive = true
        lightSensor?.let { sensorManager?.registerListener(this, it, SensorManager.SENSOR_DELAY_UI) }
        accelSensor?.let { sensorManager?.registerListener(this, it, SensorManager.SENSOR_DELAY_UI) }
    }

    private fun stopVgSensors() {
        if (!sensorsActive) return
        sensorsActive = false
        sensorManager?.unregisterListener(this)
    }

    private fun getVibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vm.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator?
        }
    }

    private fun vibratePattern(pattern: String) {
        val vib = getVibrator() ?: return
        if (!vib.hasVibrator()) return
        if (pattern == "stop") {
            vib.cancel()
            return
        }
        val timings: LongArray = when (pattern) {
            "awareness" -> longArrayOf(0, 70)
            "approaching" -> longArrayOf(0, 80, 90, 80)
            "hazard" -> longArrayOf(0, 90, 60, 90, 60, 120)
            "unavailable" -> longArrayOf(0, 420)
            else -> longArrayOf(0, 60)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vib.vibrate(VibrationEffect.createWaveform(timings, -1))
        } else {
            @Suppress("DEPRECATION")
            vib.vibrate(timings, -1)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        nearby = NearbyRadio(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "lens_vaani/phone").setMethodCallHandler { call, result ->
            when (call.method) {
                "getFreeBytes" -> {
                    val stat = StatFs(filesDir.absolutePath)
                    result.success(stat.availableBytes)
                }
                "getDeviceMetrics" -> {
                    val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    val memInfo = ActivityManager.MemoryInfo()
                    am.getMemoryInfo(memInfo)

                    val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                    val thermal = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        pm.currentThermalStatus
                    } else {
                        0
                    }

                    val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
                    val batteryPct = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)

                    val stat = StatFs(filesDir.absolutePath)
                    val pssKb = Debug.getPss()

                    result.success(
                        mapOf(
                            "totalRamBytes" to memInfo.totalMem,
                            "availRamBytes" to memInfo.availMem,
                            "lowMemory" to memInfo.lowMemory,
                            "freeStorageBytes" to stat.availableBytes,
                            "pssKb" to pssKb,
                            "thermalStatus" to thermal,
                            "powerSaveMode" to pm.isPowerSaveMode,
                            "batteryPct" to batteryPct
                        )
                    )
                }
                "getVoices" -> {
                    // The voice page of the speech engine, or else the phone's speech settings.
                    val pages = listOf(TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA, "com.android.settings.TTS_SETTINGS")
                    val opened = pages.any { page ->
                        try {
                            startActivity(Intent(page))
                            true
                        } catch (e: Exception) {
                            false
                        }
                    }
                    if (opened) result.success(null) else result.error("none", "No voice page", null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "lens_vaani/visionguard").setMethodCallHandler { call, result ->
            when (call.method) {
                "getHardwareCapabilities" -> {
                    val hasFlash = packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_FLASH)
                    val hasVibrator = getVibrator()?.hasVibrator() == true
                    result.success(
                        mapOf(
                            "hasFlash" to hasFlash,
                            "hasVibrator" to hasVibrator,
                            "hasLightSensor" to (lightSensor != null),
                            "hasAccelerometer" to (accelSensor != null),
                            "arCoreDepthSupported" to false
                        )
                    )
                }
                "startSensors" -> {
                    startVgSensors()
                    result.success(null)
                }
                "stopSensors" -> {
                    stopVgSensors()
                    result.success(null)
                }
                "getSensorSnapshot" -> {
                    result.success(
                        mapOf(
                            "lux" to latestLux?.toDouble(),
                            "pitchDeg" to latestPitchDeg?.toDouble()
                        )
                    )
                }
                "vibratePattern" -> {
                    val pattern = call.argument<String>("pattern") ?: "awareness"
                    vibratePattern(pattern)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
