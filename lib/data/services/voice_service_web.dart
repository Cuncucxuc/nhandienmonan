import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'voice_service.dart';

class _WebVoiceService implements VoiceService {
  JSObject? _activeUtterance;
  JSObject? _recognition;
  int _speakSessionId = 0;
  int _listenSessionId = 0;
  bool _isListening = false;

  _WebVoiceService() {
    _warmUpVoices();
  }

  JSObject? _asObject(JSAny? value) =>
      (value != null && value.isA<JSObject>()) ? value as JSObject : null;

  JSFunction? _asFunction(JSAny? value) =>
      (value != null && value.isA<JSFunction>()) ? value as JSFunction : null;

  String _readString(JSObject obj, String key) {
    final raw = obj.getProperty<JSAny?>(key.toJS);
    return (raw != null && raw.isA<JSString>()) ? (raw as JSString).toDart : '';
  }

  int _readInt(JSObject obj, String key) {
    final raw = obj.getProperty<JSAny?>(key.toJS);
    return (raw != null && raw.isA<JSNumber>())
        ? (raw as JSNumber).toDartInt
        : 0;
  }

  bool _readBool(JSObject obj, String key) {
    final raw = obj.getProperty<JSAny?>(key.toJS);
    return (raw != null && raw.isA<JSBoolean>())
        ? (raw as JSBoolean).toDart
        : false;
  }

  JSObject? get _speechSynthesis =>
      _asObject(globalContext.getProperty<JSAny?>('speechSynthesis'.toJS));

  JSFunction? get _utteranceCtor => _asFunction(
    globalContext.getProperty<JSAny?>('SpeechSynthesisUtterance'.toJS),
  );

  JSFunction? get _recognitionCtor =>
      _asFunction(
        globalContext.getProperty<JSAny?>('SpeechRecognition'.toJS),
      ) ??
      _asFunction(
        globalContext.getProperty<JSAny?>('webkitSpeechRecognition'.toJS),
      );

  @override
  bool get isTtsSupported => _speechSynthesis != null && _utteranceCtor != null;

  @override
  bool get isSttSupported => _recognitionCtor != null;

  void _warmUpVoices() {
    final synth = _speechSynthesis;
    if (synth == null) return;
    try {
      synth.callMethod<JSAny?>('getVoices'.toJS);
    } catch (_) {}
  }

  JSObject? _findVietnameseVoice(JSObject synth) {
    try {
      final voicesObj = _asObject(synth.callMethod<JSAny?>('getVoices'.toJS));
      if (voicesObj == null) return null;
      final length = _readInt(voicesObj, 'length');
      JSObject? fallbackVi;
      for (var i = 0; i < length; i++) {
        final voice = _asObject(voicesObj.getProperty<JSAny?>(i.toJS));
        if (voice == null) continue;
        final lang = _readString(voice, 'lang').toLowerCase();
        if (!lang.startsWith('vi')) continue;
        final name = _readString(voice, 'name').toLowerCase();
        if (name.contains('google') ||
            name.contains('natural') ||
            name.contains('hoaimy') ||
            name.contains('namminh')) {
          return voice;
        }
        fallbackVi ??= voice;
      }
      return fallbackVi;
    } catch (_) {
      return null;
    }
  }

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

  List<String> _splitIntoChunks(String text, {int maxChars = 210}) {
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
        final words = sentence.split(' ');
        for (final word in words) {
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

  @override
  void speak(
    String text, {
    double rate = 1.0,
    VoidCallback? onStart,
    VoidCallback? onComplete,
    ValueChanged<String>? onError,
  }) {
    final synth = _speechSynthesis;
    final ctor = _utteranceCtor;
    if (synth == null || ctor == null) {
      onError?.call('Trình duyệt không hỗ trợ đọc giọng nói.');
      return;
    }

    final cleaned = _cleanTextForSpeech(text);
    if (cleaned.isEmpty) {
      onComplete?.call();
      return;
    }

    final sessionId = ++_speakSessionId;
    final wasBusy = _readBool(synth, 'speaking') || _readBool(synth, 'pending');
    if (wasBusy) {
      try {
        synth.callMethod<JSAny?>('cancel'.toJS);
      } catch (_) {}
    } else if (_readBool(synth, 'paused')) {
      try {
        synth.callMethod<JSAny?>('resume'.toJS);
      } catch (_) {}
    }

    final chunks = _splitIntoChunks(cleaned);
    final viVoice = _findVietnameseVoice(synth);
    var startedNotified = false;

    void speakChunkAt(int index) {
      if (sessionId != _speakSessionId) return;
      if (index >= chunks.length) {
        _activeUtterance = null;
        onComplete?.call();
        return;
      }

      try {
        final utterance = ctor.callAsConstructor<JSObject>(chunks[index].toJS);
        utterance.setProperty('lang'.toJS, 'vi-VN'.toJS);
        utterance.setProperty('rate'.toJS, rate.clamp(0.7, 1.6).toJS);
        utterance.setProperty('pitch'.toJS, 1.0.toJS);
        if (viVoice != null) {
          utterance.setProperty('voice'.toJS, viVoice);
        }

        utterance.setProperty(
          'onstart'.toJS,
          ((JSAny? _) {
            if (sessionId != _speakSessionId) return;
            if (!startedNotified) {
              startedNotified = true;
              onStart?.call();
            }
          }).toJS,
        );

        utterance.setProperty(
          'onend'.toJS,
          ((JSAny? _) {
            if (sessionId != _speakSessionId) return;
            speakChunkAt(index + 1);
          }).toJS,
        );

        utterance.setProperty(
          'onerror'.toJS,
          ((JSAny? event) {
            if (sessionId != _speakSessionId) return;
            final eventObj = _asObject(event);
            final code = eventObj != null ? _readString(eventObj, 'error') : '';
            if (code == 'canceled' || code == 'interrupted') return;
            _activeUtterance = null;
            onError?.call('Không thể đọc giọng nói lúc này.');
          }).toJS,
        );

        _activeUtterance = utterance;
        synth.callMethod<JSAny?>('speak'.toJS, utterance);
        if (!startedNotified) {
          startedNotified = true;
          onStart?.call();
        }
      } catch (_) {
        _activeUtterance = null;
        onError?.call('Trình duyệt gặp lỗi khi phát giọng nói.');
      }
    }

    if (wasBusy) {
      Future<void>.delayed(
        const Duration(milliseconds: 50),
        () => speakChunkAt(0),
      );
    } else {
      speakChunkAt(0);
    }
  }

  @override
  void stopSpeaking() {
    _speakSessionId++;
    if (_activeUtterance != null) {
      _activeUtterance = null;
    }
    final synth = _speechSynthesis;
    if (synth == null) return;
    try {
      synth.callMethod<JSAny?>('cancel'.toJS);
    } catch (_) {}
  }

  @override
  void startListening({
    required void Function(String transcript, bool isFinal) onResult,
    VoidCallback? onStart,
    VoidCallback? onEnd,
    ValueChanged<String>? onError,
  }) {
    final ctor = _recognitionCtor;
    if (ctor == null) {
      onError?.call(
        'Trình duyệt chưa hỗ trợ thu âm giọng nói. Hãy dùng Chrome hoặc Edge.',
      );
      onEnd?.call();
      return;
    }

    stopSpeaking();
    stopListening();

    final sessionId = ++_listenSessionId;
    try {
      final recognition = ctor.callAsConstructor<JSObject>();
      recognition.setProperty('lang'.toJS, 'vi-VN'.toJS);
      recognition.setProperty('interimResults'.toJS, true.toJS);
      recognition.setProperty('continuous'.toJS, false.toJS);
      recognition.setProperty('maxAlternatives'.toJS, 1.toJS);

      recognition.setProperty(
        'onstart'.toJS,
        ((JSAny? _) {
          if (sessionId != _listenSessionId) return;
          _isListening = true;
          onStart?.call();
        }).toJS,
      );

      recognition.setProperty(
        'onresult'.toJS,
        ((JSAny? event) {
          if (sessionId != _listenSessionId) return;
          final eventObj = _asObject(event);
          if (eventObj == null) return;
          final results = _asObject(
            eventObj.getProperty<JSAny?>('results'.toJS),
          );
          if (results == null) return;
          final length = _readInt(results, 'length');
          final buffer = StringBuffer();
          var allFinal = length > 0;
          for (var i = 0; i < length; i++) {
            final res = _asObject(results.getProperty<JSAny?>(i.toJS));
            if (res == null) continue;
            if (!_readBool(res, 'isFinal')) allFinal = false;
            final alt = _asObject(res.getProperty<JSAny?>(0.toJS));
            if (alt != null) {
              final text = _readString(alt, 'transcript').trim();
              if (text.isNotEmpty) {
                if (buffer.isNotEmpty) buffer.write(' ');
                buffer.write(text);
              }
            }
          }
          final transcript = buffer.toString().trim();
          if (transcript.isNotEmpty) {
            onResult(transcript, allFinal);
          }
        }).toJS,
      );

      recognition.setProperty(
        'onerror'.toJS,
        ((JSAny? event) {
          if (sessionId != _listenSessionId) return;
          final eventObj = _asObject(event);
          final code = eventObj != null ? _readString(eventObj, 'error') : '';
          if (code == 'aborted') return;
          onError?.call(_mapSttError(code));
        }).toJS,
      );

      recognition.setProperty(
        'onend'.toJS,
        ((JSAny? _) {
          if (sessionId != _listenSessionId) return;
          _isListening = false;
          _recognition = null;
          onEnd?.call();
        }).toJS,
      );

      _recognition = recognition;
      _isListening = true;
      recognition.callMethod<JSAny?>('start'.toJS);
      onStart?.call();
    } catch (_) {
      _isListening = false;
      _recognition = null;
      onError?.call('Không thể bật micro. Vui lòng kiểm tra quyền truy cập.');
      onEnd?.call();
    }
  }

  String _mapSttError(String code) {
    switch (code) {
      case 'not-allowed':
      case 'service-not-allowed':
        return 'Trình duyệt chưa cấp quyền micro. Vui lòng cho phép micro và thử lại.';
      case 'no-speech':
        return 'Chưa nghe thấy giọng nói. Hãy bấm micro và nói rõ hơn nhé.';
      case 'audio-capture':
        return 'Không tìm thấy micro trên thiết bị của bạn.';
      case 'network':
        return 'Lỗi kết nối khi nhận diện giọng nói. Vui lòng thử lại.';
      default:
        return 'Không thể nhận diện giọng nói lúc này. Hãy thử lại.';
    }
  }

  @override
  void stopListening() {
    _listenSessionId++;
    final rec = _recognition;
    _recognition = null;
    final wasListening = _isListening;
    _isListening = false;
    if (rec == null || !wasListening) return;
    try {
      rec.callMethod<JSAny?>('stop'.toJS);
    } catch (_) {}
  }

  @override
  void dispose() {
    stopListening();
    stopSpeaking();
    _activeUtterance = null;
  }
}

VoiceService createPlatformVoiceService() => _WebVoiceService();
