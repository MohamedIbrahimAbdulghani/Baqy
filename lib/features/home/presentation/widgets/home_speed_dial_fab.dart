import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/voice_limits.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/cairo_time_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import 'voice_recording_focused_overlay.dart';

export 'voice_recording_focused_overlay.dart';

OverlayEntry? _activeVoiceRemainingChipEntry;

/// Shows a short-lived, non-interactive remaining-recordings chip above the mic
/// position when a voice recording starts, then fades it out after ~3 seconds.
void showVoiceRemainingChipOverlay(BuildContext context, int remaining) {
  if (remaining <= 0 || !context.mounted) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  if (kDebugMode) {
    final used = (dailyVoiceLimit - remaining).clamp(0, dailyVoiceLimit);
    final dayKey = CairoTimeHelper.formatCairoDate(DateTime.now());
    debugPrint(
      '[VOICE_LIMIT] event=chip used=$used remaining=$remaining dayKey=$dayKey',
    );
  }

  _activeVoiceRemainingChipEntry?.remove();
  _activeVoiceRemainingChipEntry = null;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _VoiceRemainingChipOverlay(
      remaining: remaining,
      onDismissed: () {
        if (entry.mounted) {
          entry.remove();
        }
        if (identical(_activeVoiceRemainingChipEntry, entry)) {
          _activeVoiceRemainingChipEntry = null;
        }
      },
    ),
  );
  _activeVoiceRemainingChipEntry = entry;
  overlay.insert(entry);
}

String _formatRemainingChipLabel(int remaining) {
  if (remaining == 1) {
    return 'ده آخر تسجيل ليك النهارده';
  }
  if (remaining == 2) {
    return 'لسه ليك تسجيلين النهارده';
  }
  return 'لسه ليك ${NumberFormatter.formatDigits(remaining)} تسجيلات النهارده';
}

class _VoiceRemainingChipOverlay extends StatefulWidget {
  const _VoiceRemainingChipOverlay({
    required this.remaining,
    required this.onDismissed,
  });

  final int remaining;
  final VoidCallback onDismissed;

  @override
  State<_VoiceRemainingChipOverlay> createState() =>
      _VoiceRemainingChipOverlayState();
}

class _VoiceRemainingChipOverlayState
    extends State<_VoiceRemainingChipOverlay> {
  bool _visible = true;
  Timer? _fadeTimer;

  @override
  void initState() {
    super.initState();
    _fadeTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _visible = false);
      }
    });
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || AppColors.isDark;
    final backgroundColor =
        isDark ? AppColors.darkLightGreen : AppColors.lightLightGreen;
    final textColor =
        isDark ? AppColors.darkDarkGreen : AppColors.lightDarkGreen;
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return Positioned(
      left: 16.0,
      right: 16.0,
      bottom: bottomPadding + 148.0,
      child: IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: Center(
            child: AnimatedOpacity(
              opacity: _visible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              onEnd: () {
                if (!_visible) {
                  widget.onDismissed();
                }
              },
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 328.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 6.0,
                    ),
                    decoration: BoxDecoration(
                      color: backgroundColor,
                      borderRadius: BorderRadius.circular(16.0),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatRemainingChipLabel(widget.remaining),
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeSpeedDialFab extends ConsumerStatefulWidget {
  const HomeSpeedDialFab({super.key});

  @override
  ConsumerState<HomeSpeedDialFab> createState() => _HomeSpeedDialFabState();
}

class _HomeSpeedDialFabState extends ConsumerState<HomeSpeedDialFab>
    with SingleTickerProviderStateMixin {
  bool _isOpen = false;
  late final AnimationController _controller;
  late final Animation<double> _expandAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      value: _isOpen ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.fastOutSlowIn,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _isOpen = !_isOpen;
      if (_isOpen) {
        _controller.forward();
        ref.read(voiceRecordingProvider.notifier).preInitialize();
      } else {
        _controller.reverse();
      }
    });
  }

  void _close() {
    if (_isOpen) {
      setState(() {
        _isOpen = false;
        _controller.reverse();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRecording = ref.watch(voiceRecordingProvider);
    final isAnalyzing = ref.watch(voiceIsAnalyzingProvider);
    final pendingAudio = ref.watch(pendingVoiceAudioPathProvider);
    final isViewingPastMonth = ref.watch(isViewingPastMonthProvider);

    if (isRecording || isAnalyzing) {
      return const SizedBox.shrink();
    }

    // When viewing an archived/past month, hide the FAB to prevent adding past expenses
    if (isViewingPastMonth && pendingAudio == null) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Unsaved pending recording banner if app closed before saving
        if (pendingAudio != null)
          Container(
            margin: const EdgeInsets.only(bottom: 14.0),
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
            constraints: const BoxConstraints(maxWidth: 300),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                color: Colors.amber.shade600,
                width: 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 10.0,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.mic_external_on_rounded,
                  color: Colors.amber,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'عندك تسجيل لسه ما اتحفظش',
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: isAnalyzing
                      ? null
                      : () {
                          ref
                              .read(voiceRecordingProvider.notifier)
                              .processAudioFile(pendingAudio, context: context);
                        },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(40, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'معالجة',
                    style: TextStyle(
                      color: AppColors.mainGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.close,
                    size: 16,
                    color: AppColors.secondaryText,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    ref
                        .read(voiceRecordingProvider.notifier)
                        .discardPendingAudio();
                  },
                ),
              ],
            ),
          ),
        // Upper two buttons: expand smoothly upwards without taking space when closed
        if (!isViewingPastMonth) ...[
          SizeTransition(
            sizeFactor: _expandAnimation,
            alignment: Alignment.bottomCenter, // Expands from bottom upwards
            child: ScaleTransition(
              scale: _expandAnimation,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Button 2 (Pencil - top)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: _ActionCircleButton(
                      icon: Icons.edit_outlined,
                      onTap: () {
                        _close();
                        context.push('/add-expense');
                      },
                    ),
                  ),

                  // Button 1 (Mic - middle)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: _ActionCircleButton(
                      icon: Icons.mic_none_rounded,
                      onTap: isAnalyzing
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              _close();
                              ref
                                  .read(voiceRecordingProvider.notifier)
                                  .startRecording(context: context);
                            },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Main "+" / "x" Button
          Container(
            width: 58.0,
            height: 58.0,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.mainGreen,
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 10.0,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: _toggle,
                customBorder: const CircleBorder(),
                child: Center(
                  child: AnimatedRotation(
                    turns: _isOpen ? 0.125 : 0.0, // 45 degrees rotation turns + to x
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.add,
                      color: Colors.white,
                      size: 30.0,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

typedef VoiceRecordingStopButton = VoiceRecordingFocusedOverlay;

class _ActionCircleButton extends StatelessWidget {
  const _ActionCircleButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Container(
      width: 48.0,
      height: 48.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: enabled
            ? AppColors.mainGreen
            : AppColors.mainGreen.withValues(alpha: 0.45),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28000000),
            blurRadius: 8.0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: Icon(
              icon,
              color: Colors.white,
              size: 24.0,
            ),
          ),
        ),
      ),
    );
  }
}
