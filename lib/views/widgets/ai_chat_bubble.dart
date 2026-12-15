import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../chat/ai_chef_chat_sheet.dart';

class AiChatBubbleOverlay extends StatefulWidget {
  final Widget child;

  const AiChatBubbleOverlay({super.key, required this.child});

  @override
  State<AiChatBubbleOverlay> createState() => _AiChatBubbleOverlayState();
}

class _AiChatBubbleOverlayState extends State<AiChatBubbleOverlay> {
  static const double _bubbleSize = 60;
  static const double _edgeMargin = 16;
  static const double _minY = 76;

  Offset? _position;
  bool _isDragging = false;
  bool _isPressed = false;

  void _openChatSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AiChefChatSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = context.watch<ChatViewModel>().hasUnreadHint;

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        final maxX = (maxW - _bubbleSize - _edgeMargin).clamp(
          _edgeMargin,
          double.infinity,
        );
        final maxY = (maxH - _bubbleSize - 14).clamp(_minY, double.infinity);

        final current =
            _position ?? Offset(maxX, (maxY - 6).clamp(_minY, maxY));
        final clampedX = current.dx.clamp(_edgeMargin, maxX);
        final clampedY = current.dy.clamp(_minY, maxY);

        return Stack(
          children: [
            widget.child,
            AnimatedPositioned(
              duration: _isDragging
                  ? Duration.zero
                  : const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              left: clampedX,
              top: clampedY,
              child: GestureDetector(
                onTapDown: (_) => setState(() => _isPressed = true),
                onTapCancel: () => setState(() => _isPressed = false),
                onTapUp: (_) => setState(() => _isPressed = false),
                onTap: _openChatSheet,
                onPanStart: (_) => setState(() {
                  _isDragging = true;
                  _position ??= Offset(clampedX, clampedY);
                }),
                onPanUpdate: (details) => setState(() {
                  final next =
                      (_position ?? Offset(clampedX, clampedY)) + details.delta;
                  _position = Offset(
                    next.dx.clamp(_edgeMargin, maxX),
                    next.dy.clamp(_minY, maxY),
                  );
                }),
                onPanEnd: (_) => setState(() {
                  _isDragging = false;
                  final pos = _position ?? Offset(clampedX, clampedY);
                  final targetX = (pos.dx + _bubbleSize / 2) >= maxW / 2
                      ? maxX
                      : _edgeMargin;
                  _position = Offset(targetX, pos.dy);
                }),
                child: AnimatedScale(
                  scale: _isPressed ? 0.92 : 1.0,
                  duration: const Duration(milliseconds: 120),
                  child: Tooltip(
                    message: 'Hỏi Trợ lý Đầu bếp AI',
                    child: SizedBox(
                      width: _bubbleSize,
                      height: _bubbleSize,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: _bubbleSize,
                            height: _bubbleSize,
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryGreen.withValues(
                                    alpha: 0.42,
                                  ),
                                  blurRadius: 18,
                                  spreadRadius: 1,
                                  offset: const Offset(0, 7),
                                ),
                              ],
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                Text(
                                  'Hỏi AI',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    height: 1.05,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (hasUnread)
                            Positioned(
                              top: -1,
                              right: -1,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: AppTheme.accentOrange,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
