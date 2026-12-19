package com.koopa.kotonoha

import android.content.Intent
import com.koopa.kotonoha.snapshot.SnapshotSafStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var snapshotSaf: SnapshotSafStore
    private var snapshotChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        snapshotSaf = SnapshotSafStore.attach(this)
        val channel =
            MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger,
                SnapshotSafStore.CHANNEL,
            )
        channel.setMethodCallHandler(snapshotSaf)
        snapshotChannel = channel
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        snapshotChannel?.setMethodCallHandler(null)
        snapshotChannel = null
        if (::snapshotSaf.isInitialized) {
            snapshotSaf.release()
        }
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        if (::snapshotSaf.isInitialized &&
            snapshotSaf.onActivityResult(requestCode, resultCode, data)
        ) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}
