package com.example.axiora

import android.os.Bundle
import androidx.work.Configuration
import androidx.work.WorkManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity: FlutterActivity(), Configuration.Provider {
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Initialize WorkManager if not already initialized
        try {
            WorkManager.getInstance(applicationContext)
        } catch (e: IllegalStateException) {
            // WorkManager not initialized, initialize it now
            WorkManager.initialize(
                applicationContext,
                Configuration.Builder()
                    .setMinimumLoggingLevel(android.util.Log.INFO)
                    .build()
            )
        }
    }
    
    override val workManagerConfiguration: Configuration
        get() = Configuration.Builder()
            .setMinimumLoggingLevel(android.util.Log.INFO)
            .build()
}
