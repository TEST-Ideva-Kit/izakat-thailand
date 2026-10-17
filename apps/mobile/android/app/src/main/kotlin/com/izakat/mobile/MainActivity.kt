package com.izakat.mobile

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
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
}
