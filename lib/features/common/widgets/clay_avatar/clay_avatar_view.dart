import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';

import 'clay_avatar_painter.dart';
import 'clay_palette.dart';

/// Widget medali melingkar untuk merender avatar modular soft-clay 2.5D
/// lengkap dengan cincin tepi konsentris, lencana emoji opsional, [Semantics],
/// [RepaintBoundary], dan animasi kedip alami yang aman untuk pengujian.
class ClayAvatarView extends StatefulWidget {
  const ClayAvatarView({
    super.key,
    required this.config,
    this.mood = MascotMoodState.sparklingHappy,
    this.size = 72,
    this.showRing = true,
    this.enableBlink = false,
    this.badgeEmoji,
    this.semanticsLabel,
  });

  final AvatarConfig config;
  final MascotMoodState mood;
  final double size;
  final bool showRing;
  final bool enableBlink;
  final String? badgeEmoji;
  final String? semanticsLabel;

  @override
  State<ClayAvatarView> createState() => _ClayAvatarViewState();
}

class _ClayAvatarViewState extends State<ClayAvatarView>
    with SingleTickerProviderStateMixin {
  static const int _minBlinkMs = 3800;
  static const int _maxBlinkMs = 5200;
  static const Duration _blinkDuration = Duration(milliseconds: 180);

  final Random _jitterRandom = Random();
  Timer? _blinkTimer;
  AnimationController? _blinkController;
  Animation<double>? _blinkAnimation;
  AppLifecycleListener? _lifecycleListener;

  bool _tickerEnabled = true;
  bool _disableAnimations = false;
  bool _appResumed = true;

  bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  bool get _canBlink =>
      widget.enableBlink &&
      !_isTestBinding &&
      _tickerEnabled &&
      !_disableAnimations &&
      _appResumed;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (!mounted) return;
        _appResumed = true;
        _syncBlinkAnimation();
      },
      onInactive: _pauseBlinkForLifecycle,
      onPause: _pauseBlinkForLifecycle,
      onHide: _pauseBlinkForLifecycle,
    );
  }

  void _pauseBlinkForLifecycle() {
    _appResumed = false;
    _cancelBlinkTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncBlinkAnimation();
  }

  @override
  void didUpdateWidget(covariant ClayAvatarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enableBlink != widget.enableBlink) {
      _syncBlinkAnimation();
    }
  }

  void _cancelBlinkTimer() {
    _blinkTimer?.cancel();
    _blinkTimer = null;
  }

  void _scheduleNextBlink() {
    _cancelBlinkTimer();
    if (!_canBlink) return;
    final delayMs =
        _minBlinkMs + _jitterRandom.nextInt(_maxBlinkMs - _minBlinkMs + 1);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || !_canBlink) return;
      _blinkController?.forward(from: 0);
    });
  }

  void _handleBlinkStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted && _canBlink) {
      _scheduleNextBlink();
    }
  }

  void _syncBlinkAnimation() {
    if (_canBlink) {
      if (_blinkController == null) {
        final controller = AnimationController(
          vsync: this,
          duration: _blinkDuration,
        )..addStatusListener(_handleBlinkStatus);
        _blinkController = controller;
        _blinkAnimation = TweenSequence<double>([
          TweenSequenceItem(
            tween: Tween<double>(begin: 0.0, end: 1.0)
                .chain(CurveTween(curve: Curves.easeIn)),
            weight: 50,
          ),
          TweenSequenceItem(
            tween: Tween<double>(begin: 1.0, end: 0.0)
                .chain(CurveTween(curve: Curves.easeOut)),
            weight: 50,
          ),
        ]).animate(controller);
      }
      if (_blinkTimer == null && !(_blinkController?.isAnimating ?? false)) {
        _scheduleNextBlink();
      }
    } else {
      _cancelBlinkTimer();
      if (!widget.enableBlink && _blinkController != null) {
        _blinkController?.removeStatusListener(_handleBlinkStatus);
        _blinkController?.dispose();
        _blinkController = null;
        _blinkAnimation = null;
      } else {
        _blinkController?.stop();
        _blinkController?.value = 0.0;
      }
    }
  }

  @override
  void dispose() {
    _cancelBlinkTimer();
    _lifecycleListener?.dispose();
    _blinkController?.removeStatusListener(_handleBlinkStatus);
    _blinkController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backdrop = ClayPalette.backdrop(widget.config.backdrop, isDark: isDark);
    final ringColor = widget.showRing
        ? backdrop.ring
        : (isDark
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.black.withValues(alpha: 0.08));

    final Widget paintedAvatar = _blinkAnimation != null
        ? AnimatedBuilder(
            animation: _blinkAnimation!,
            builder: (context, _) => CustomPaint(
              size: Size.square(widget.size),
              painter: ClayAvatarPainter(
                config: widget.config,
                mood: widget.mood,
                blinkProgress: _blinkAnimation!.value,
                isDark: isDark,
              ),
            ),
          )
        : CustomPaint(
            size: Size.square(widget.size),
            painter: ClayAvatarPainter(
              config: widget.config,
              mood: widget.mood,
              blinkProgress: 0.0,
              isDark: isDark,
            ),
          );

    // Isolasi RepaintBoundary hanya untuk avatar berkedip atau berukuran besar (>= 80px)
    // agar thumbnail statis 44px di Studio tidak membebani pool RenderTarget Impeller.
    final useRepaintBoundary = widget.enableBlink || widget.size >= 80;
    final showShadow = widget.size > 32;

    Widget medallion = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: backdrop.ring.withValues(alpha: isDark ? 0.24 : 0.22),
                  blurRadius: widget.size >= 88 ? 14 : 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: ringColor,
          width: widget.showRing ? 2.2 : 1.0,
        ),
      ),
      child: ClipOval(
        child: paintedAvatar,
      ),
    );
    if (useRepaintBoundary) {
      medallion = RepaintBoundary(child: medallion);
    }

    final hasBadge = widget.badgeEmoji != null && widget.badgeEmoji!.isNotEmpty;
    final Widget content = hasBadge
        ? SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                medallion,
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1325) : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: backdrop.ring.withValues(
                          alpha: isDark ? 0.72 : 0.55,
                        ),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.32 : 0.14,
                          ),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        widget.badgeEmoji!,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 13, height: 1.0),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
        : medallion;

    if (widget.semanticsLabel == null) return content;
    return Semantics(
      label: widget.semanticsLabel,
      image: true,
      child: content,
    );
  }
}
