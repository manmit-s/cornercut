package com.manmit.cornercut

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.worldcubeassociation.tnoodle.scrambles.InvalidScrambleException
import org.worldcubeassociation.tnoodle.scrambles.PuzzleRegistry
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val SCRAMBLE_CHANNEL = "com.manmit.cornercut/scramble"
        private const val METHOD_NEXT_3X3 = "next3x3"
        private const val METHOD_NEXT_SCRAMBLE = "nextScramble"
        private const val METHOD_DRAW_SCRAMBLE = "validateAndDrawScramble"
    }

    private val scrambleExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCRAMBLE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                METHOD_NEXT_3X3 -> {
                    generateScramble("THREE", includeSvg = false, result = result)
                }

                METHOD_NEXT_SCRAMBLE -> {
                    val key = call.argument<String>("event") ?: "THREE"
                    generateScramble(key, includeSvg = true, result = result)
                }

                METHOD_DRAW_SCRAMBLE -> {
                    val key = call.argument<String>("event") ?: "THREE"
                    val scramble = call.argument<String>("scramble")?.trim().orEmpty()
                    if (scramble.isEmpty()) {
                        result.error(
                            "INVALID_SCRAMBLE",
                            "Enter a scramble to preview.",
                            null,
                        )
                        return@setMethodCallHandler
                    }
                    scrambleExecutor.execute {
                        try {
                            val puzzle = PuzzleRegistry.valueOf(key).scrambler
                            val svg = puzzle.drawScramble(scramble, null).toString()
                            mainHandler.post {
                                result.success(svg)
                            }
                        } catch (invalid: InvalidScrambleException) {
                            mainHandler.post {
                                result.error(
                                    "INVALID_SCRAMBLE",
                                    invalid.message ?: "Invalid scramble for this event.",
                                    null,
                                )
                            }
                        } catch (t: Throwable) {
                            mainHandler.post {
                                result.error(
                                    "DRAW_ERROR",
                                    t.message ?: "Could not draw scramble diagram.",
                                    null,
                                )
                            }
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun generateScramble(
        registryKey: String,
        includeSvg: Boolean,
        result: MethodChannel.Result,
    ) {
        scrambleExecutor.execute {
            try {
                val puzzle = PuzzleRegistry.valueOf(registryKey).scrambler
                val scramble = puzzle.generateScramble().trim()
                if (scramble.isEmpty()) {
                    mainHandler.post {
                        result.error(
                            "EMPTY_SCRAMBLE",
                            "TNoodle generated an empty scramble.",
                            null,
                        )
                    }
                    return@execute
                }
                if (!includeSvg) {
                    mainHandler.post { result.success(scramble) }
                    return@execute
                }
                val svg = try {
                    puzzle.drawScramble(scramble, null).toString()
                } catch (_: Throwable) {
                    null
                }
                mainHandler.post {
                    result.success(
                        hashMapOf<String, Any?>(
                            "scramble" to scramble,
                            "svg" to svg,
                        ),
                    )
                }
            } catch (t: Throwable) {
                mainHandler.post {
                    result.error(
                        "SCRAMBLE_ERROR",
                        t.message ?: "Failed to generate scramble for $registryKey.",
                        null,
                    )
                }
            }
        }
    }

    override fun onDestroy() {
        scrambleExecutor.shutdown()
        super.onDestroy()
    }
}
