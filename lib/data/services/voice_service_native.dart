import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'voice_service.dart';

class _NativeVoiceBridge {
  static const MethodChannel channel = MethodChannel(
    'com.example.nhandienmonan/voice',
  );

  static bool _initialized = false;
  static _NativeVoiceService? _activeTtsOwner;
  static _NativeVoiceService? _activeSttOwner;

  static void ensureInitialized() {
    if (_initialized) return;
    _initialized = true;
    channel.setMethodCallHandler(_handleNativeCallback);
  }

  static Future<void> _handleNativeCallback(MethodCall call) async {
    switch (call.method) {
      case 'onTtsStart':
        _activeTtsOwner?._handleTtsStart();
      case 'onTtsComplete':
        _activeTtsOwner?._handleTtsComplete();
      case 'onTtsError':
        _activeTtsOwner?._handleTtsError(
          call.arguments?.toString() ?? 'Không thể đọc giọng nói lúc này.',
        );
      case 'onSttStart':
        _activeSttOwner?._handleSttStart();
      case 'onSttResult':
        final args = call.arguments;
        if (args is Map) {
          final transcript = args['transcript']?.toString() ?? '';
          final isFinal = args['isFinal'] == true;
          if (transcript.isNotEmpty) {
            _activeSttOwner?._handleSttResult(transcript, isFinal);
          }
        }
      case 'onSttError':
        _activeSttOwner?._handleSttError(
          call.arguments?.toString() ??
              'Không thể nhận diện giọng nói lúc này.',
        );
      case 'onSttEnd':
        _activeSttOwner?._handleSttEnd();
    }
  }
}

class _NativeVoiceService implements VoiceService {
  VoidCallback? _onTtsStart;
  VoidCallback? _onTtsComplete;
  ValueChanged<String>? _onTtsError;

  void Function(String transcript, bool isFinal)? _onSttResult;
  VoidCallback? _onSttStart;
  VoidCallback? _onSttEnd;
  ValueChanged<String>? _onSttError;

  _NativeVoiceService() {
    _NativeVoiceBridge.ensureInitialized();
  }

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  bool get isTtsSupported => _isAndroid;

  @override
  bool get isSttSupported => _isAndroid;

  String _cleanTextForSpeech(String raw) {
    var cleaned = raw
        .replaceAll(RegExp(r'[*#`_~]'), ' ')
        .replaceAll(RegExp(r'[•●▪▸►✓✔✨🔥🍲🥗💡👨‍🍳❤️⏰🎉🎙️🔊]'), ' ')
        .replaceAll(
          RegExp(
            r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
            unicode: true,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s*\n+\s*'), '. ')
        .replaceAll(RegExp(r'\.\s*\.+'), '. ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    if (cleaned.startsWith('.')) {
      cleaned = cleaned.replaceFirst(RegExp(r'^\.+\s*'), '');
    }
    return cleaned;
  }

  List<String> _splitIntoChunks(String text, {int maxChars = 320}) {
    if (text.length <= maxChars) return [text];
    final sentences = text
        .split(RegExp(r'(?<=[.!?;:])\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final chunks = <String>[];
    final buffer = StringBuffer();

    void flush() {
      final value = buffer.toString().trim();
      if (value.isNotEmpty) chunks.add(value);
      buffer.clear();
    }

    for (final sentence in sentences) {
      if (sentence.length > maxChars) {
        flush();
        for (final word in sentence.split(' ')) {
          if (buffer.isNotEmpty && buffer.length + word.length + 1 > maxChars) {
            flush();
          }
          if (buffer.isNotEmpty) buffer.write(' ');
          buffer.write(word);
        }
        flush();
      } else if (buffer.isNotEmpty &&
          buffer.length + sentence.length + 1 > maxChars) {
        flush();
        buffer.write(sentence);
      } else {
        if (buffer.isNotEmpty) buffer.write(' ');
        buffer.write(sentence);
      }
    }
    flush();
    return chunks.isEmpty ? [text] : chunks;
  }

  void _handleTtsStart() => _onTtsStart?.call();
  void _handleTtsComplete() => _onTtsComplete?.call();
  void _handleTtsError(String message) => _onTtsError?.call(message);

  void _handleSttStart() => _onSttStart?.call();
  void _handleSttResult(String transcript, bool isFinal) =>
      _onSttResult?.call(transcript, isFinal);
  void _handleSttError(String message) => _onSttError?.call(message);
  void _handleSttEnd() => _onSttEnd?.call();

  @override
  void speak(
    String text, {
    double rate = 1.0,
    VoidCallback? onStart,
    VoidCallback? onComplete,
    ValueChanged<String>? onError,
  }) {
    if (!isTtsSupported) {
      onError?.call('Thiết bị hiện tại chưa hỗ trợ đọc giọng nói.');
      return;
    }

    final cleaned = _cleanTextForSpeech(text);
    if (cleaned.isEmpty) {
      onComplete?.call();
      return;
    }

    _onTtsStart = onStart;
    _onTtsComplete = onComplete;
    _onTtsError = onError;
    _NativeVoiceBridge._activeTtsOwner = this;

    final chunks = _splitIntoChunks(cleaned);
    _NativeVoiceBridge.channel
        .invokeMethod<void>('speak', {
          'text': cleaned,
          'chunks': chunks,
          'rate': rate.clamp(0.7, 1.6),
        })
        .catchError((Object _) {
          if (_NativeVoiceBridge._activeTtsOwner == this) {
            _onTtsError?.call('Không thể bật loa đọc giọng nói trên thiết bị.');
          }
        });
  }

  @override
  void stopSpeaking() {
    if (!isTtsSupported) return;
    _onTtsStart = null;
    _onTtsComplete = null;
    _onTtsError = null;
    if (_NativeVoiceBridge._activeTtsOwner == this) {
      _NativeVoiceBridge._activeTtsOwner = null;
      _NativeVoiceBridge.channel
          .invokeMethod<void>('stopSpeaking')
          .catchError((Object _) {});
    }
  }

  @override
  void startListening({
    required void Function(String transcript, bool isFinal) onResult,
    VoidCallback? onStart,
    VoidCallback? onEnd,
    ValueChanged<String>? onError,
  }) {
    if (!isSttSupported) {
      onError?.call('Thiết bị hiện tại chưa hỗ trợ nhận diện giọng nói.');
      onEnd?.call();
      return;
    }

    stopSpeaking();
    _onSttResult = onResult;
    _onSttStart = onStart;
    _onSttEnd = onEnd;
    _onSttError = onError;
    _NativeVoiceBridge._activeSttOwner = this;

    _NativeVoiceBridge.channel.invokeMethod<void>('startListening').catchError((
      Object _,
    ) {
      if (_NativeVoiceBridge._activeSttOwner == this) {
        _onSttError?.call(
          'Không thể bật micro nhận diện giọng nói trên thiết bị.',
        );
        _onSttEnd?.call();
      }
    });
  }

  @override
  void stopListening() {
    if (!isSttSupported) return;
    _onSttResult = null;
    _onSttStart = null;
    _onSttEnd = null;
    _onSttError = null;
    if (_NativeVoiceBridge._activeSttOwner == this) {
      _NativeVoiceBridge._activeSttOwner = null;
      _NativeVoiceBridge.channel
          .invokeMethod<void>('stopListening')
          .catchError((Object _) {});
    }
  }

  @override
  void dispose() {
    stopListening();
    stopSpeaking();
  }
}

VoiceService createPlatformVoiceService() => _NativeVoiceService();
