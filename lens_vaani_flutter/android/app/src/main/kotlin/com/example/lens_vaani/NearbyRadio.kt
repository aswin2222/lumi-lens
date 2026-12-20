package com.example.lens_vaani

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.net.wifi.WifiManager
import android.os.Build
import com.google.android.gms.nearby.Nearby
import com.google.android.gms.nearby.connection.AdvertisingOptions
import com.google.android.gms.nearby.connection.ConnectionInfo
import com.google.android.gms.nearby.connection.ConnectionLifecycleCallback
import com.google.android.gms.nearby.connection.ConnectionResolution
import com.google.android.gms.nearby.connection.ConnectionsStatusCodes
import com.google.android.gms.nearby.connection.DiscoveredEndpointInfo
import com.google.android.gms.nearby.connection.DiscoveryOptions
import com.google.android.gms.nearby.connection.EndpointDiscoveryCallback
import com.google.android.gms.nearby.connection.Payload
import com.google.android.gms.nearby.connection.PayloadCallback
import com.google.android.gms.nearby.connection.PayloadTransferUpdate
import com.google.android.gms.nearby.connection.Strategy
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** Phone to phone over Bluetooth and Wi-Fi, without any network. The Dart side is in arena/radio.dart. */
class NearbyRadio(private val activity: Activity, messenger: BinaryMessenger) {
    private val client by lazy { Nearby.getConnectionsClient(activity) }
    private val service = "com.example.lens_vaani.arena"
    private val strategy = Strategy.P2P_STAR
    private var events: EventChannel.EventSink? = null
    private var asking: MethodChannel.Result? = null
    private var lock: WifiManager.MulticastLock? = null

    init {
        EventChannel(messenger, "lumi/nearby/events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
                events = sink
            }

            override fun onCancel(arguments: Any?) {
                events = null
            }
        })
        MethodChannel(messenger, "lumi/nearby").setMethodCallHandler { call, result ->
            when (call.method) {
                "prepare" -> prepare(result)
                "host" -> host(call.arguments as String, result)
                "find" -> find(result)
                "stopFinding" -> {
                    client.stopDiscovery()
                    result.success(null)
                }
                "connect" -> client.requestConnection("Lumi", call.arguments as String, lifecycle)
                    .addOnSuccessListener { result.success(null) }
                    .addOnFailureListener { result.error("connect", it.message, null) }
                "send" -> {
                    val id = call.argument<String>("id")!!
                    client.sendPayload(id, Payload.fromBytes(call.argument<String>("text")!!.toByteArray()))
                    result.success(null)
                }
                "drop" -> {
                    client.disconnectFromEndpoint(call.arguments as String)
                    result.success(null)
                }
                "stop" -> {
                    stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private val needed: Array<String>
        get() = when {
            Build.VERSION.SDK_INT >= 33 -> arrayOf(
                Manifest.permission.BLUETOOTH_ADVERTISE, Manifest.permission.BLUETOOTH_CONNECT,
                Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.NEARBY_WIFI_DEVICES,
            )
            Build.VERSION.SDK_INT >= 31 -> arrayOf(
                Manifest.permission.BLUETOOTH_ADVERTISE, Manifest.permission.BLUETOOTH_CONNECT,
                Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.ACCESS_COARSE_LOCATION,
                Manifest.permission.ACCESS_FINE_LOCATION,
            )
            else -> arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION)
        }

    private fun missing() = needed.filter {
        activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
    }

    private fun prepare(result: MethodChannel.Result) {
        if (lock == null) {
            // Some phones drop room announcements on Wi-Fi without this.
            val wifi = activity.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            lock = try {
                wifi?.createMulticastLock("lumi")?.apply {
                    setReferenceCounted(false)
                    acquire()
                }
            } catch (e: Exception) {
                null
            }
        }
        if (missing().isEmpty()) return result.success(true)
        asking?.success(false)
        asking = result
        activity.requestPermissions(missing().toTypedArray(), CODE)
    }

    fun onPermissions(code: Int) {
        if (code != CODE) return
        asking?.success(missing().isEmpty())
        asking = null
    }

    private fun host(card: String, result: MethodChannel.Result) {
        client.stopAdvertising()
        client.startAdvertising(card, service, lifecycle, AdvertisingOptions.Builder().setStrategy(strategy).build())
            .addOnSuccessListener { result.success(null) }
            .addOnFailureListener { result.error("host", it.message, null) }
    }

    private fun find(result: MethodChannel.Result) {
        client.stopDiscovery()
        client.startDiscovery(service, object : EndpointDiscoveryCallback() {
            override fun onEndpointFound(id: String, info: DiscoveredEndpointInfo) = tell("found", id, info.endpointName)
            override fun onEndpointLost(id: String) = tell("gone", id)
        }, DiscoveryOptions.Builder().setStrategy(strategy).build())
            .addOnSuccessListener { result.success(null) }
            .addOnFailureListener { result.error("find", it.message, null) }
    }

    private val lifecycle = object : ConnectionLifecycleCallback() {
        // Anybody may knock. Who gets into the room is decided by the host's phone.
        override fun onConnectionInitiated(id: String, info: ConnectionInfo) {
            client.acceptConnection(id, payloads)
        }

        override fun onConnectionResult(id: String, r: ConnectionResolution) =
            tell(if (r.status.statusCode == ConnectionsStatusCodes.STATUS_OK) "joined" else "left", id)

        override fun onDisconnected(id: String) = tell("left", id)
    }

    private val payloads = object : PayloadCallback() {
        override fun onPayloadReceived(id: String, payload: Payload) {
            payload.asBytes()?.let { tell("heard", id, String(it)) }
        }

        override fun onPayloadTransferUpdate(id: String, update: PayloadTransferUpdate) {}
    }

    private fun tell(what: String, id: String, text: String = "") {
        activity.runOnUiThread { events?.success(mapOf("what" to what, "id" to id, "text" to text)) }
    }

    fun stop() {
        try {
            lock?.release()
        } catch (e: Exception) {
        }
        lock = null
        try {
            client.stopAdvertising()
            client.stopDiscovery()
            client.stopAllEndpoints()
        } catch (e: Exception) {
        }
    }

    private companion object {
        const val CODE = 4711
    }
}
