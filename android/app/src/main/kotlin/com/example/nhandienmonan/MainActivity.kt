package com.example.nhandienmonan

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    companion object {
        private const val VOICE_CHANNEL = "com.example.nhandienmonan/voice"
        private const val REQ_RECORD_AUDIO = 4101
        private const val REQ_SPEECH_INTENT = 4102
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var voiceChannel: MethodChannel? = null

    private var tts: TextToSpeech? = null
    private var isTtsReady = false
    private var isTtsFailed = false
    private var triedGoogleTtsFallback = false
    private var ttsSessionId = 0
    private var activeLastUtteranceId: String? = null
    private var pendingSpeakChunks: List<String>? = null
    private var pendingSpeakRate: Float = 1.0f

    private var speechRecognizer: SpeechRecognizer? = null
    private var isListening = false
    private var pendingStartListening = false
    private var sttSessionId = 0
    private var usedFallbackIntent = false
    private var receivedAnyResult = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initTts()

        voiceChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VOICE_CHANNEL)
        voiceChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "speak" -> {
                    val chunksArg = call.argument<List<String>>("chunks")
                    val fallbackText = call.argument<String>("text") ?: ""
                    val chunks = if (!chunksArg.isNullOrEmpty()) chunksArg else listOf(fallbackText)
                    val rate = (call.argument<Double>("rate") ?: 1.0).toFloat()
                    speakChunks(chunks, rate)
                    result.success(null)
                }
                "stopSpeaking" -> {
                    stopSpeaking()
                    result.success(null)
                }
                "startListening" -> {
                    startListeningWithPermissionCheck()
                    result.success(null)
                }
                "stopListening" -> {
                    stopListening()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun initTts(enginePackage: String? = null) {
        if (tts != null) return
        isTtsReady = false
        isTtsFailed = false
        tts = if (enginePackage != null) {
            TextToSpeech(applicationContext, this, enginePackage)
        } else {
            TextToSpeech(applicationContext, this)
        }
    }

    override fun onInit(status: Int) {
        if (status != TextToSpeech.SUCCESS) {
            if (!triedGoogleTtsFallback) {
                triedGoogleTtsFallback = true
                tts?.shutdown()
                tts = null
                initTts("com.google.android.tts")
                return
            }
            isTtsReady = false
            isTtsFailed = true
            pendingSpeakChunks = null
            emitEvent("onTtsError", "Thiết bị chưa bật dịch vụ đọc giọng nói (Google Speech Services).")
            return
        }

        val engine = tts ?: return
        val viLocale = Locale.forLanguageTag("vi-VN")
        var langResult = engine.setLanguage(viLocale)
        if (langResult == TextToSpeech.LANG_MISSING_DATA || langResult == TextToSpeech.LANG_NOT_SUPPORTED) {
            langResult = engine.setLanguage(Locale.forLanguageTag("vi"))
        }

        if ((langResult == TextToSpeech.LANG_MISSING_DATA || langResult == TextToSpeech.LANG_NOT_SUPPORTED) && !triedGoogleTtsFallback) {
            val hasGoogleTts = try {
                engine.engines.any { it.name == "com.google.android.tts" }
            } catch (_: Exception) {
                false
            }
            if (hasGoogleTts) {
                triedGoogleTtsFallback = true
                engine.shutdown()
                tts = null
                initTts("com.google.android.tts")
                return
            }
        }

        isTtsReady = true
        isTtsFailed = false

        try {
            val voices = engine.voices
            if (!voices.isNullOrEmpty()) {
                val bestViVoice = voices.firstOrNull {
                    it.locale.language.equals("vi", ignoreCase = true) && !it.isNetworkConnectionRequired
                } ?: voices.firstOrNull {
                    it.locale.language.equals("vi", ignoreCase = true)
                }
                if (bestViVoice != null) {
                    engine.voice = bestViVoice
                }
            }
        } catch (_: Exception) {
        }

        try {
            engine.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
        } catch (_: Exception) {
        }

        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {
                val id = utteranceId ?: return
                if (!id.startsWith("tts_${ttsSessionId}_")) return
                emitEvent("onTtsStart", null)
            }

            override fun onDone(utteranceId: String?) {
                val id = utteranceId ?: return
                if (id == activeLastUtteranceId) {
                    activeLastUtteranceId = null
                    emitEvent("onTtsComplete", null)
                }
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                handleTtsUtteranceError(utteranceId)
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                handleTtsUtteranceError(utteranceId)
            }
        })

        val queued = pendingSpeakChunks
        if (!queued.isNullOrEmpty()) {
            val rate = pendingSpeakRate
            pendingSpeakChunks = null
            speakChunks(queued, rate)
        }
    }

    private fun handleTtsUtteranceError(utteranceId: String?) {
        val id = utteranceId ?: return
        if (!id.startsWith("tts_${ttsSessionId}_")) return
        activeLastUtteranceId = null
        emitEvent("onTtsError", "Không thể phát giọng nói trên thiết bị lúc này.")
    }

    private fun speakChunks(rawChunks: List<String>, rate: Float) {
        val chunks = rawChunks.map { it.trim() }.filter { it.isNotEmpty() }
        if (chunks.isEmpty()) {
            emitEvent("onTtsComplete", null)
            return
        }

        if (isTtsFailed) {
            tts?.shutdown()
            tts = null
            pendingSpeakChunks = chunks
            pendingSpeakRate = rate
            initTts()
            return
        }

        val engine = tts
        if (engine == null || !isTtsReady) {
            pendingSpeakChunks = chunks
            pendingSpeakRate = rate
            initTts()
            return
        }

        val sessionId = ++ttsSessionId
        engine.stop()
        engine.setSpeechRate(rate.coerceIn(0.7f, 1.6f))
        engine.setPitch(1.0f)

        val lastIndex = chunks.lastIndex
        activeLastUtteranceId = "tts_${sessionId}_$lastIndex"

        chunks.forEachIndexed { index, text ->
            val queueMode = if (index == 0) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD
            val utteranceId = "tts_${sessionId}_$index"
            val params = Bundle().apply {
                putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
            }
            val res = engine.speak(text, queueMode, params, utteranceId)
            if (res == TextToSpeech.ERROR) {
                activeLastUtteranceId = null
                emitEvent("onTtsError", "Không thể phát giọng nói. Hãy kiểm tra cài đặt Văn bản sang giọng nói (TTS) trên máy.")
                return
            }
        }
        emitEvent("onTtsStart", null)
    }

    private fun stopSpeaking() {
        ttsSessionId++
        activeLastUtteranceId = null
        pendingSpeakChunks = null
        try {
            tts?.stop()
        } catch (_: Exception) {
        }
    }

    private fun hasRecordAudioPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
    }

    private fun startListeningWithPermissionCheck() {
        stopSpeaking()
        if (!hasRecordAudioPermission()) {
            pendingStartListening = true
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQ_RECORD_AUDIO)
            }
            return
        }
        startNativeSpeechRecognition()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_RECORD_AUDIO && pendingStartListening) {
            pendingStartListening = false
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) {
                startNativeSpeechRecognition()
            } else {
                emitEvent("onSttError", "Bạn chưa cấp quyền micro. Vui lòng bật quyền Micro cho ứng dụng trong Cài đặt.")
                emitEvent("onSttEnd", null)
            }
        }
    }

    private fun buildSpeechIntent(): Intent {
        return Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "vi-VN")
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, "vi-VN")
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, packageName)
            putExtra(RecognizerIntent.EXTRA_PROMPT, "Hãy nói câu hỏi cho Đầu bếp AI...")
        }
    }

    private fun startNativeSpeechRecognition() {
        mainHandler.post {
            destroyRecognizer()
            val currentSession = ++sttSessionId
            usedFallbackIntent = false
            receivedAnyResult = false

            if (!SpeechRecognizer.isRecognitionAvailable(this)) {
                launchSystemSpeechDialog(currentSession)
                return@post
            }

            try {
                val recognizer = SpeechRecognizer.createSpeechRecognizer(this)
                speechRecognizer = recognizer
                isListening = true

                recognizer.setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {
                        if (currentSession != sttSessionId) return
                        emitEvent("onSttStart", null)
                    }

                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}

                    override fun onPartialResults(partialResults: Bundle?) {
                        if (currentSession != sttSessionId) return
                        val text = partialResults
                            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            ?.firstOrNull()
                            ?.trim()
                            ?: ""
                        if (text.isNotEmpty()) {
                            receivedAnyResult = true
                            emitEvent("onSttResult", mapOf("transcript" to text, "isFinal" to false))
                        }
                    }

                    override fun onResults(results: Bundle?) {
                        if (currentSession != sttSessionId) return
                        isListening = false
                        val text = results
                            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            ?.firstOrNull()
                            ?.trim()
                            ?: ""
                        if (text.isNotEmpty()) {
                            receivedAnyResult = true
                            emitEvent("onSttResult", mapOf("transcript" to text, "isFinal" to true))
                        }
                        emitEvent("onSttEnd", null)
                    }

                    override fun onError(error: Int) {
                        if (currentSession != sttSessionId) return
                        isListening = false
                        if (!usedFallbackIntent && !receivedAnyResult &&
                            (error == SpeechRecognizer.ERROR_CLIENT ||
                                error == SpeechRecognizer.ERROR_SERVER ||
                                error == 11 || error == 12)
                        ) {
                            destroyRecognizer()
                            launchSystemSpeechDialog(currentSession)
                            return
                        }
                        emitEvent("onSttError", mapSpeechError(error))
                        emitEvent("onSttEnd", null)
                    }

                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })

                recognizer.startListening(buildSpeechIntent())
                emitEvent("onSttStart", null)
            } catch (_: Exception) {
                destroyRecognizer()
                launchSystemSpeechDialog(currentSession)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun launchSystemSpeechDialog(session: Int) {
        if (session != sttSessionId) return
        usedFallbackIntent = true
        val intent = buildSpeechIntent()
        if (intent.resolveActivity(packageManager) == null) {
            isListening = false
            emitEvent(
                "onSttError",
                "Thiết bị chưa có dịch vụ nhận diện giọng nói. Hãy cài hoặc bật ứng dụng Google trên điện thoại."
            )
            emitEvent("onSttEnd", null)
            return
        }
        try {
            isListening = true
            emitEvent("onSttStart", null)
            startActivityForResult(intent, REQ_SPEECH_INTENT)
        } catch (_: Exception) {
            isListening = false
            emitEvent("onSttError", "Không thể mở nhận diện giọng nói trên thiết bị này.")
            emitEvent("onSttEnd", null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_SPEECH_INTENT) {
            isListening = false
            if (resultCode == Activity.RESULT_OK && data != null) {
                val text = data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                    ?.firstOrNull()
                    ?.trim()
                    ?: ""
                if (text.isNotEmpty()) {
                    emitEvent("onSttResult", mapOf("transcript" to text, "isFinal" to true))
                }
            }
            emitEvent("onSttEnd", null)
        }
    }

    private fun mapSpeechError(code: Int): String {
        return when (code) {
            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ->
                "Ứng dụng chưa có quyền Micro. Hãy cấp quyền trong Cài đặt."
            SpeechRecognizer.ERROR_NO_MATCH ->
                "Chưa nghe rõ giọng nói. Hãy bấm micro và nói rõ hơn nhé."
            SpeechRecognizer.ERROR_SPEECH_TIMEOUT ->
                "Chưa nghe thấy giọng nói. Hãy bấm micro và nói ngay sau khi bật."
            SpeechRecognizer.ERROR_AUDIO ->
                "Không thể thu âm từ micro thiết bị."
            SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
                "Lỗi mạng khi nhận diện giọng nói. Hãy kiểm tra Wi-Fi hoặc 4G."
            SpeechRecognizer.ERROR_RECOGNIZER_BUSY ->
                "Micro đang bận, hãy thử bấm lại sau 1 giây."
            else ->
                "Không thể nhận diện giọng nói lúc này. Hãy thử lại."
        }
    }

    private fun stopListening() {
        mainHandler.post {
            sttSessionId++
            isListening = false
            pendingStartListening = false
            try {
                speechRecognizer?.stopListening()
            } catch (_: Exception) {
            }
            destroyRecognizer()
        }
    }

    private fun destroyRecognizer() {
        try {
            speechRecognizer?.cancel()
            speechRecognizer?.destroy()
        } catch (_: Exception) {
        }
        speechRecognizer = null
    }

    private fun emitEvent(method: String, arguments: Any?) {
        mainHandler.post {
            try {
                voiceChannel?.invokeMethod(method, arguments)
            } catch (_: Exception) {
            }
        }
    }

    override fun onDestroy() {
        stopListening()
        stopSpeaking()
        try {
            tts?.shutdown()
        } catch (_: Exception) {
        }
        tts = null
        voiceChannel?.setMethodCallHandler(null)
        voiceChannel = null
        super.onDestroy()
    }
}
