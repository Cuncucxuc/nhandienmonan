import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/recipe_model.dart';

class CookingModeView extends StatefulWidget {
  final RecipeModel recipe;

  const CookingModeView({super.key, required this.recipe});

  @override
  State<CookingModeView> createState() => _CookingModeViewState();
}

class _CookingModeViewState extends State<CookingModeView> {
  int _currentStepIndex = 0;
  Timer? _countdownTimer;
  int _remainingSeconds = 0;
  bool _isTimerRunning = false;

  CookingStep get _currentStep => widget.recipe.steps[_currentStepIndex];

  @override
  void initState() {
    super.initState();
    _initTimerForCurrentStep();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _initTimerForCurrentStep() {
    _countdownTimer?.cancel();
    _isTimerRunning = false;
    final mins = _currentStep.timerMinutes;
    _remainingSeconds = (mins != null && mins > 0) ? mins * 60 : 0;
  }

  void _toggleTimer() {
    if (_remainingSeconds <= 0) return;
    if (_isTimerRunning) {
      _countdownTimer?.cancel();
      setState(() => _isTimerRunning = false);
      return;
    }

    setState(() => _isTimerRunning = true);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isTimerRunning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text(
              '⏰ Đã hết giờ cho Bước ${_currentStep.stepNumber}: ${_currentStep.title}!',
            ),
          ),
        );
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _resetTimer() => setState(_initTimerForCurrentStep);

  void _goToStep(int newIndex) {
    if (newIndex < 0 || newIndex >= widget.recipe.steps.length) return;
    setState(() {
      _currentStepIndex = newIndex;
      _initTimerForCurrentStep();
    });
  }

  String _formatTime(int totalSec) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final totalSteps = widget.recipe.steps.length;
    final progress = (_currentStepIndex + 1) / totalSteps;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recipe.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Colors.grey.shade200,
            color: AppTheme.primaryGreen,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Bước ${_currentStepIndex + 1} / $totalSteps',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                  Text(
                    'Khẩu phần: ${widget.recipe.servings} người',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentStep.title,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF14241E),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _currentStep.instruction,
                            style: const TextStyle(
                              fontSize: 17.5,
                              height: 1.6,
                              color: Color(0xFF2B3B35),
                            ),
                          ),
                          if (_currentStep.timerMinutes != null) ...[
                            const SizedBox(height: 28),
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppTheme.accentOrange.withValues(
                                  alpha: 0.09,
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppTheme.accentOrange.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.timer_outlined,
                                        color: AppTheme.accentOrange,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Đồng hồ bấm giờ bước này',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.accentOrange,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _formatTime(_remainingSeconds),
                                    style: const TextStyle(
                                      fontSize: 40,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: _isTimerRunning
                                              ? Colors.orange.shade800
                                              : AppTheme.primaryGreen,
                                        ),
                                        onPressed: _toggleTimer,
                                        icon: Icon(
                                          _isTimerRunning
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                        ),
                                        label: Text(
                                          _isTimerRunning
                                              ? 'Tạm dừng'
                                              : 'Bắt đầu đếm ngược',
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      IconButton.outlined(
                                        tooltip: 'Đặt lại đồng hồ',
                                        onPressed: _resetTimer,
                                        icon: const Icon(Icons.refresh_rounded),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _currentStepIndex > 0
                          ? () => _goToStep(_currentStepIndex - 1)
                          : null,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Bước trước'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: _currentStepIndex < totalSteps - 1
                        ? ElevatedButton.icon(
                            onPressed: () => _goToStep(_currentStepIndex + 1),
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: const Text('Bước tiếp theo'),
                          )
                        : ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentOrange,
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '🎉 Chúc mừng bạn đã hoàn thành món "${widget.recipe.title}"!',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.celebration_rounded),
                            label: const Text('Hoàn thành món ăn!'),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
