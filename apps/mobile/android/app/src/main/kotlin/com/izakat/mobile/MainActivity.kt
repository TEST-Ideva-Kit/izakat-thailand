package com.izakat.mobile

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val chooseSlipFolderRequestCode = 6205
    }

    private lateinit var slipFolderBridge: SlipFolderBridge

    override fun onCreate(savedInstanceState: Bundle?) {
        // Set before the first frame: the recents (app-switcher) thumbnail,
        // screenshots and non-secure displays show no financial content.
        // Works on every supported level (API 24+), unlike
        // Activity.setRecentsScreenshotEnabled (API 33+).
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE,
        )
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        slipFolderBridge = SlipFolderBridge(applicationContext)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SlipFolderBridge.channelName,
        ).setMethodCallHandler { call, result ->
            handleSlipFolderCall(call, result)
        }
    }

    private fun handleSlipFolderCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "chooseFolder") {
            slipFolderBridge.chooseFolder(
                { intent -> startActivityForResult(intent, chooseSlipFolderRequestCode) },
                result,
            )
        } else {
            slipFolderBridge.handle(call, result)
        }
    }

    @Deprecated("Deprecated in Android API 30")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == chooseSlipFolderRequestCode && ::slipFolderBridge.isInitialized) {
            slipFolderBridge.onFolderSelection(resultCode == Activity.RESULT_OK, data)
        }
    }

    override fun onDestroy() {
        if (::slipFolderBridge.isInitialized) {
            slipFolderBridge.close()
        }
        super.onDestroy()
    }
}
