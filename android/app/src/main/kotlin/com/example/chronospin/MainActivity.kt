package com.example.chronospin

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.worldcubeassociation.tnoodle.scrambles.PuzzleRegistry
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val SCRAMBLE_CHANNEL = "com.example.chronospin/scramble"
        private const val METHOD_NEXT_3X3 = "next3x3"
    }

    private val scrambleExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCRAMBLE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == METHOD_NEXT_3X3) {
                scrambleExecutor.execute {
                    try {
                        val scramble = PuzzleRegistry.THREE.scrambler
                            .generateScramble()
                            .trim()
                        mainHandler.post {
                            if (scramble.isNotEmpty()) {
                                result.success(scramble)
                            } else {
                                result.error(
                                    "EMPTY_SCRAMBLE",
                                    "TNoodle generated an empty scramble.",
                                    null,
                                )
                            }
                        }
                    } catch (t: Throwable) {
                        mainHandler.post {
                            result.error(
                                "SCRAMBLE_ERROR",
                                t.message ?: "Failed to generate 3x3 scramble.",
                                null,
                            )
                        }
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        scrambleExecutor.shutdown()
        super.onDestroy()
    }
}
