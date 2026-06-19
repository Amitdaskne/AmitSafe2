package com.amitdas.amitsafe

import io.flutter.embedding.android.FlutterActivity
import android.os.Bundle
import android.view.WindowManager

class MainActivity: FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Block screenshot out of the box in onCreate for maximum security initialization
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
