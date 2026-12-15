import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/chat_message_model.dart';
import '../../data/models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../viewmodels/pantry_viewmodel.dart';

class AiChefChatSheet extends StatefulWidget {
  const AiChefChatSheet({super.key});

  @override
  State<AiChefChatSheet> createState() => _AiChefChatSheetState();
}

class _AiChefChatSheetState extends State<AiChefChatSheet> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  ChatViewModel? _chatVM;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _chatVM = context.read<ChatViewModel>();
      _chatVM!.markOpened();
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    _chatVM?.stopVoiceActivity();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 140,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String rawText, {bool fromVoice = false}) async {
    final text = rawText.trim();
    if (text.isEmpty) return;

    _inputCtrl.clear();
    final authVM = context.read<AuthViewModel>();
    final pantryVM = context.read<PantryViewModel>();
    final chatVM = context.read<ChatViewModel>();

    _scrollToBottom();
    await chatVM.sendMessage(
      text: text,
      preferences: authVM.currentUser?.preferences ?? const UserPreferences(),
      pantryItems: pantryVM.pantryIngredientNames,
      urgentItems: pantryVM.urgentIngredientNames,
      autoSpeakReply: fromVoice,
    );
    if (mounted) _scrollToBottom();
  }

  void _toggleVoiceInput() {
    final chatVM = context.read<ChatViewModel>();
    if (chatVM.isListening) {
      final captured = chatVM.liveTranscript.trim();
      chatVM.stopListening(cancel: true);
      if (captured.isNotEmpty) {
        _send(captured, fromVoice: true);
      }
      return;
    }

    chatVM.startListening(
      onFinalTranscript: (spokenText) {
        if (!mounted) return;
        _send(spokenText, fromVoice: true);
      },
    );
  }

  String _formatRate(double rate) {
    if (rate == rate.roundToDouble()) return '${rate.toStringAsFixed(1)}x';
    return '${rate}x';
  }

  OutlineInputBorder _inputBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final chatVM = context.watch<ChatViewModel>();
    final isCompactScreen = MediaQuery.of(context).size.width < 430;
    const borderColor = Color(0xFFD2E5D7);

    final statusText = chatVM.isListening
        ? 'Đang nghe bạn nói...'
        : chatVM.isSpeaking
        ? 'Đang đọc câu trả lời...'
        : chatVM.isVoiceModeEnabled
        ? (isCompactScreen
              ? 'Tự động đọc trả lời'
              : 'Chế độ nói đang bật • Tự động đọc trả lời')
        : (authVM.hasGeminiApiKey
              ? (isCompactScreen
                    ? 'Sẵn sàng hỗ trợ'
                    : 'Gemini 2.5 Flash • Sẵn sàng hỗ trợ')
              : 'Trợ lý Bếp thông minh • Sẵn sàng');

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Color(0xFFF4FBF6),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 10, 14),
            decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Image.asset(
                        'assets/images/salad_bowl_logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text('👨‍🍳', style: TextStyle(fontSize: 22)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Trợ lý Đầu bếp AI',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isCompactScreen ? 15.5 : 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: chatVM.isListening
                                      ? const Color(0xFFFF6B6B)
                                      : const Color(0xFF9BF97D),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  statusText,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.94),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: chatVM.isVoiceModeEnabled
                          ? 'Tắt chế độ nói tự động'
                          : 'Bật chế độ nói (AI tự đọc trả lời)',
                      child: Material(
                        color: chatVM.isVoiceModeEnabled
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: chatVM.toggleVoiceMode,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompactScreen ? 8 : 10,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  chatVM.isVoiceModeEnabled
                                      ? Icons.record_voice_over_rounded
                                      : Icons.volume_up_rounded,
                                  size: 16,
                                  color: chatVM.isVoiceModeEnabled
                                      ? AppTheme.primaryGreen
                                      : Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isCompactScreen ? 'Nói' : 'Chế độ nói',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: chatVM.isVoiceModeEnabled
                                        ? AppTheme.primaryGreen
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tạo hội thoại mới',
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: chatVM.isSending
                          ? null
                          : chatVM.clearConversation,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (chatVM.isVoiceModeEnabled || chatVM.isSpeaking)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFFE6F6EC),
                border: Border(bottom: BorderSide(color: Color(0xFFC8E7D2))),
              ),
              child: Row(
                children: [
                  Icon(
                    chatVM.isSpeaking
                        ? Icons.graphic_eq_rounded
                        : Icons.record_voice_over_rounded,
                    size: 18,
                    color: AppTheme.primaryGreen,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      chatVM.isSpeaking
                          ? 'Đang đọc hướng dẫn...'
                          : (isCompactScreen
                                ? 'Tự động đọc trả lời'
                                : 'Chế độ nói đang bật • Bấm micro để hỏi hoặc nghe AI đọc'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A4B2E),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: chatVM.cycleSpeechRate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBCE0C8)),
                      ),
                      child: Text(
                        _formatRate(chatVM.speechRate),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: chatVM.isSpeaking
                          ? const Color(0xFFFFEBEE)
                          : Colors.white,
                      foregroundColor: chatVM.isSpeaking
                          ? Colors.red.shade700
                          : AppTheme.primaryGreen,
                    ),
                    onPressed: chatVM.isSpeaking
                        ? chatVM.stopSpeaking
                        : chatVM.speakLatestAiMessage,
                    icon: Icon(
                      chatVM.isSpeaking
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                      size: 16,
                    ),
                    label: Text(
                      chatVM.isSpeaking ? 'Dừng' : 'Đọc lại',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (chatVM.voiceError != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: Colors.orange.shade50,
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 17,
                    color: Colors.orange.shade800,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      chatVM.voiceError!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: chatVM.clearVoiceError,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: Colors.orange.shade800,
                    ),
                  ),
                ],
              ),
            ),
          if (chatVM.messages.length <= 2)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ChatViewModel.quickPrompts.map((prompt) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFCDE6D3)),
                        label: Text(
                          prompt,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A432B),
                          ),
                        ),
                        onPressed: chatVM.isSending
                            ? null
                            : () => _send(prompt),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              itemCount: chatVM.messages.length + (chatVM.isSending ? 1 : 0),
              itemBuilder: (ctx, idx) {
                if (idx == chatVM.messages.length) {
                  return const _TypingIndicatorBubble();
                }
                final msg = chatVM.messages[idx];
                final isSpeakingThis =
                    chatVM.isSpeaking && chatVM.speakingMessageId == msg.id;
                return _ChatMessageBubble(
                  message: msg,
                  isSpeaking: isSpeakingThis,
                  onToggleSpeak: (!msg.isUser && !msg.isError)
                      ? () => chatVM.speakMessage(msg)
                      : null,
                );
              },
            ),
          ),
          if (chatVM.isListening)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3F3),
                border: Border(top: BorderSide(color: Colors.red.shade100)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.red.shade600,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mic_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Đang nghe bạn nói (Tiếng Việt)...',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.red.shade700,
                          ),
                        ),
                        if (chatVM.liveTranscript.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              chatVM.liveTranscript,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: Color(0xFF1F2B24),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => chatVM.stopListening(cancel: true),
                    child: Text(
                      'Hủy',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ),
                  if (chatVM.liveTranscript.trim().isNotEmpty)
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                      ),
                      onPressed: _toggleVoiceInput,
                      child: const Text(
                        'Gửi ngay',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: chatVM.isListening
                            ? Colors.red.shade600
                            : const Color(0xFFEAF6EE),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: chatVM.isListening
                              ? Colors.red.shade600
                              : const Color(0xFFBCE0C8),
                        ),
                      ),
                      child: IconButton(
                        tooltip: chatVM.isListening
                            ? 'Dừng nghe'
                            : 'Nói câu hỏi bằng giọng nói',
                        onPressed: chatVM.isSending ? null : _toggleVoiceInput,
                        icon: Icon(
                          chatVM.isListening
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                          color: chatVM.isListening
                              ? Colors.white
                              : AppTheme.primaryGreen,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        textInputAction: TextInputAction.send,
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: chatVM.isListening
                              ? 'Hãy nói câu hỏi của bạn...'
                              : 'Hỏi Đầu bếp AI hoặc bấm micro để nói...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF3F9F4),
                          border: _inputBorder(borderColor),
                          enabledBorder: _inputBorder(borderColor),
                          focusedBorder: _inputBorder(
                            AppTheme.primaryGreen,
                            1.6,
                          ),
                        ),
                        onSubmitted: chatVM.isSending ? null : _send,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryGreen.withValues(
                              alpha: 0.35,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: IconButton(
                        tooltip: 'Gửi câu hỏi',
                        onPressed: chatVM.isSending
                            ? null
                            : () => _send(_inputCtrl.text),
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiAvatar extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const _AiAvatar({required this.margin});

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    margin: margin,
    decoration: const BoxDecoration(
      gradient: AppTheme.primaryGradient,
      shape: BoxShape.circle,
    ),
    child: const Icon(
      Icons.auto_awesome_rounded,
      color: Colors.white,
      size: 16,
    ),
  );
}

class _ChatMessageBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isSpeaking;
  final VoidCallback? onToggleSpeak;

  const _ChatMessageBubble({
    required this.message,
    this.isSpeaking = false,
    this.onToggleSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser)
            const _AiAvatar(margin: EdgeInsets.only(right: 8, bottom: 2)),
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                gradient: isUser ? AppTheme.primaryGradient : null,
                color: isUser
                    ? null
                    : (message.isError ? Colors.red.shade50 : Colors.white),
                border: isUser
                    ? null
                    : Border.all(
                        color: isSpeaking
                            ? AppTheme.primaryGreen
                            : (message.isError
                                  ? Colors.red.shade200
                                  : const Color(0xFFD8ECDD)),
                        width: isSpeaking ? 1.5 : 1,
                      ),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isUser ? 20 : 6),
                  bottomRight: Radius.circular(isUser ? 6 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: isUser
                          ? Colors.white
                          : (message.isError
                                ? Colors.red.shade800
                                : const Color(0xFF192B21)),
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  if (onToggleSpeak != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: onToggleSpeak,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSpeaking
                                ? AppTheme.primaryGreen.withValues(alpha: 0.14)
                                : const Color(0xFFF1F8F3),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSpeaking
                                  ? AppTheme.primaryGreen
                                  : const Color(0xFFD4E9DA),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isSpeaking
                                    ? Icons.stop_circle_rounded
                                    : Icons.volume_up_rounded,
                                size: 15,
                                color: AppTheme.primaryGreen,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isSpeaking ? 'Đang đọc • Dừng' : 'Nghe',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatelessWidget {
  const _TypingIndicatorBubble();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        const _AiAvatar(margin: EdgeInsets.only(right: 8)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFD8ECDD)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 10),
              Text(
                'Đầu bếp AI đang trả lời...',
                style: TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFF4B6355),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
