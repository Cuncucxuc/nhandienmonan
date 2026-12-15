import 'package:flutter/foundation.dart';

import 'voice_service_native.dart'
    if (dart.library.js_interop) 'voice_service_web.dart'
    as impl;

abstract class VoiceService {
  bool get isTtsSupported;
  bool get isSttSupported;

  void speak(
    String text, {
    double rate = 1.0,
    VoidCallback? onStart,
    VoidCallback? onComplete,
    ValueChanged<String>? onError,
  });

  void stopSpeaking();

  void startListening({
    required void Function(String transcript, bool isFinal) onResult,
    VoidCallback? onStart,
    VoidCallback? onEnd,
    ValueChanged<String>? onError,
  });

  void stopListening();

  void dispose();
}

VoiceService createVoiceService() => impl.createPlatformVoiceService();
