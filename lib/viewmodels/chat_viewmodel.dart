import 'package:flutter/foundation.dart';

import '../data/models/chat_message_model.dart';
import '../data/models/user_model.dart';
import '../data/repositories/ai_chef_repository.dart';
import '../data/services/voice_service.dart';

class ChatViewModel extends ChangeNotifier {
  final AiChefRepository _aiChefRepository;
  final VoiceService _voiceService;

  ChatViewModel({
    required AiChefRepository aiChefRepository,
    VoiceService? voiceService,
  }) : _aiChefRepository = aiChefRepository,
       _voiceService = voiceService ?? createVoiceService() {
    _messages.add(_welcomeMessage());
  }

  final List<ChatMessageModel> _messages = [];
  bool _isSending = false;
  bool _hasUnreadHint = true;
  bool _isVoiceModeEnabled = false;
  bool _isSpeaking = false;
  String? _speakingMessageId;
  bool _isListening = false;
  bool _cancelListeningSilently = false;
  String _liveTranscript = '';
  String? _voiceError;
  double _speechRate = 1.0;

  static const List<double> speechRates = [0.9, 1.0, 1.15, 1.3];

  List<ChatMessageModel> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;
  bool get hasUnreadHint => _hasUnreadHint;
  bool get isVoiceModeEnabled => _isVoiceModeEnabled;
  bool get isSpeaking => _isSpeaking;
  String? get speakingMessageId => _speakingMessageId;
  bool get isListening => _isListening;
  String get liveTranscript => _liveTranscript;
  String? get voiceError => _voiceError;
  double get speechRate => _speechRate;
  bool get isTtsSupported => _voiceService.isTtsSupported;
  bool get isSttSupported => _voiceService.isSttSupported;

  static const List<String> quickPrompts = [
    '🍲 Hôm nay ăn gì từ tủ lạnh của tôi?',
    '🔥 Giải cứu nguyên liệu sắp hết hạn',
    '🥗 Thực đơn Eat Clean 1 ngày ít calo',
    '💡 Mẹo sơ chế & bảo quản rau thịt tươi lâu',
  ];

  ChatMessageModel _welcomeMessage() => ChatMessageModel(
    id: 'welcome_${DateTime.now().millisecondsSinceEpoch}',
    text:
        'Xin chào! Mình là Trợ lý Đầu bếp AI 👨‍🍳\nBạn muốn hỏi hôm nay ăn gì, cách thay thế nguyên liệu, tính calo hay mẹo nấu nướng nào không?',
    isUser: false,
    timestamp: DateTime.now(),
  );

  void markOpened() {
    if (!_hasUnreadHint) return;
    _hasUnreadHint = false;
    notifyListeners();
  }

  void clearVoiceError() {
    if (_voiceError == null) return;
    _voiceError = null;
    notifyListeners();
  }

  void toggleVoiceMode() {
    _isVoiceModeEnabled = !_isVoiceModeEnabled;
    _voiceError = null;
    if (!_isVoiceModeEnabled) {
      stopVoiceActivity();
      return;
    }
    notifyListeners();
  }

  void cycleSpeechRate() {
    final currentIdx = speechRates.indexOf(_speechRate);
    final nextIdx = (currentIdx + 1) % speechRates.length;
    _speechRate = speechRates[nextIdx];
    final currentId = _speakingMessageId;
    if (_isSpeaking && currentId != null) {
      final msg = _messages.where((m) => m.id == currentId).firstOrNull;
      if (msg != null) {
        _startSpeakingMessage(msg);
        return;
      }
    }
    notifyListeners();
  }

  void speakMessage(ChatMessageModel message) {
    if (message.isError || message.text.trim().isEmpty) return;
    if (_isSpeaking && _speakingMessageId == message.id) {
      stopSpeaking();
      return;
    }
    _startSpeakingMessage(message);
  }

  void speakLatestAiMessage() {
    if (_isSpeaking) {
      stopSpeaking();
      return;
    }
    final latest = _messages.reversed
        .where((m) => !m.isUser && !m.isError)
        .firstOrNull;
    if (latest != null) {
      _startSpeakingMessage(latest);
    }
  }

  void _startSpeakingMessage(ChatMessageModel message) {
    if (_isListening) {
      _cancelListeningSilently = true;
      _voiceService.stopListening();
      _isListening = false;
      _liveTranscript = '';
    }
    _voiceError = null;
    _isSpeaking = true;
    _speakingMessageId = message.id;
    notifyListeners();

    _voiceService.speak(
      message.text,
      rate: _speechRate,
      onStart: () {
        if (_speakingMessageId != message.id) return;
        _isSpeaking = true;
        notifyListeners();
      },
      onComplete: () {
        if (_speakingMessageId != message.id) return;
        _isSpeaking = false;
        _speakingMessageId = null;
        notifyListeners();
      },
      onError: (err) {
        if (_speakingMessageId != message.id) return;
        _isSpeaking = false;
        _speakingMessageId = null;
        _voiceError = err;
        notifyListeners();
      },
    );
  }

  void stopSpeaking() {
    _voiceService.stopSpeaking();
    if (!_isSpeaking && _speakingMessageId == null) return;
    _isSpeaking = false;
    _speakingMessageId = null;
    notifyListeners();
  }

  void startListening({required ValueChanged<String> onFinalTranscript}) {
    if (_isSending) return;
    stopSpeaking();
    _voiceError = null;
    _liveTranscript = '';
    _cancelListeningSilently = false;
    _isListening = true;
    notifyListeners();

    var dispatched = false;
    var latestText = '';

    void dispatchIfReady(String value) {
      final cleaned = value.trim();
      if (dispatched || _cancelListeningSilently || cleaned.isEmpty) return;
      dispatched = true;
      _isListening = false;
      _liveTranscript = '';
      notifyListeners();
      onFinalTranscript(cleaned);
    }

    _voiceService.startListening(
      onStart: () {
        _isListening = true;
        notifyListeners();
      },
      onResult: (transcript, isFinal) {
        if (_cancelListeningSilently) return;
        latestText = transcript;
        _liveTranscript = transcript;
        notifyListeners();
        if (isFinal) {
          _voiceService.stopListening();
          dispatchIfReady(transcript);
        }
      },
      onError: (err) {
        _isListening = false;
        _liveTranscript = '';
        _voiceError = err;
        notifyListeners();
      },
      onEnd: () {
        final wasCancelled = _cancelListeningSilently;
        _isListening = false;
        _cancelListeningSilently = false;
        if (!wasCancelled && !dispatched && latestText.trim().isNotEmpty) {
          dispatchIfReady(latestText);
          return;
        }
        _liveTranscript = '';
        notifyListeners();
      },
    );
  }

  void stopListening({bool cancel = false}) {
    _cancelListeningSilently = cancel;
    _voiceService.stopListening();
    if (cancel) {
      _isListening = false;
      _liveTranscript = '';
      notifyListeners();
    }
  }

  void stopVoiceActivity() {
    _cancelListeningSilently = true;
    _voiceService.stopListening();
    _voiceService.stopSpeaking();
    _isListening = false;
    _isSpeaking = false;
    _speakingMessageId = null;
    _liveTranscript = '';
    notifyListeners();
  }

  void clearConversation() {
    stopVoiceActivity();
    _voiceError = null;
    _messages
      ..clear()
      ..add(_welcomeMessage());
    notifyListeners();
  }

  Future<void> sendMessage({
    required String text,
    required UserPreferences preferences,
    required List<String> pantryItems,
    required List<String> urgentItems,
    bool autoSpeakReply = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;

    stopSpeaking();
    _voiceError = null;

    final previousHistory = List<ChatMessageModel>.from(_messages);
    _messages.add(
      ChatMessageModel(
        id: 'user_${DateTime.now().microsecondsSinceEpoch}',
        text: trimmed,
        isUser: true,
        timestamp: DateTime.now(),
      ),
    );
    _isSending = true;
    notifyListeners();

    ChatMessageModel? replyMessage;
    try {
      final reply = await _aiChefRepository.sendGeneralChat(
        history: previousHistory,
        newMessage: trimmed,
        preferences: preferences,
        pantryItems: pantryItems,
        urgentItems: urgentItems,
      );
      replyMessage = ChatMessageModel(
        id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
        text: reply,
        isUser: false,
        timestamp: DateTime.now(),
      );
      _messages.add(replyMessage);
    } catch (e) {
      _messages.add(
        ChatMessageModel(
          id: 'err_${DateTime.now().microsecondsSinceEpoch}',
          text:
              'Xin lỗi, mình gặp chút sự cố khi kết nối AI: ${e.toString().replaceFirst("Exception: ", "")}',
          isUser: false,
          timestamp: DateTime.now(),
          isError: true,
        ),
      );
    } finally {
      _isSending = false;
      notifyListeners();
    }

    if (replyMessage != null && (_isVoiceModeEnabled || autoSpeakReply)) {
      _startSpeakingMessage(replyMessage);
    }
  }

  @override
  void dispose() {
    _voiceService.dispose();
    super.dispose();
  }
}
