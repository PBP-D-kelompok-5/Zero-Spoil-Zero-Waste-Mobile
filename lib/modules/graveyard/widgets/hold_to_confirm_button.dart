import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/app_theme.dart';

/// Tombol konfirmasi tahan-untuk-aksi dengan animasi pengisian warna dari kiri
/// ke kanan (*filling up*) dan getaran haptik bertahap.
///
/// Ketukan singkat tidak mengeksekusi aksi, melainkan memanggil [onShortTap]
/// agar pengguna sadar sebelum menghapus catatan nisan secara permanen.
class HoldToConfirmButton extends StatefulWidget {
  const HoldToConfirmButton({
    super.key,
    required this.onConfirmed,
    this.onShortTap,
    this.label = 'Tahan untuk Lenyapkan',
    this.holdingLabel = 'Menjemput Arwah...',
    this.duration = const Duration(milliseconds: 1500),
    this.externalProgress = 0.0,
    this.icon = Icons.delete_outline,
    this.color,
    this.foregroundOnFill,
    this.enabled = true,
  });

  final VoidCallback onConfirmed;
  final VoidCallback? onShortTap;
  final String label;
  final String holdingLabel;
  final Duration duration;
  final double externalProgress;
  final IconData icon;
  final Color? color;
  final Color? foregroundOnFill;
  final bool enabled;

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _holding = false;
  bool _confirmed = false;
  int _hapticStep = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(_handleProgressTick)
      ..addStatusListener(_handleStatusChange);
  }

  @override
  void didUpdateWidget(covariant HoldToConfirmButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_handleProgressTick)
      ..removeStatusListener(_handleStatusChange)
      ..dispose();
    super.dispose();
  }

  void _handleProgressTick() {
    if (_confirmed) return;
    final p = _controller.value;
    final nextStep = p >= 0.75
        ? 3
        : p >= 0.50
            ? 2
            : p >= 0.25
                ? 1
                : 0;
    if (nextStep > _hapticStep) {
      _hapticStep = nextStep;
      unawaited(HapticFeedback.selectionClick());
    }
  }

  void _handleStatusChange(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_confirmed && widget.enabled) {
      _confirmed = true;
      unawaited(HapticFeedback.heavyImpact());
      widget.onConfirmed();
    }
  }

  void _onPointerDown(PointerDownEvent _) {
    if (!widget.enabled || _confirmed) return;
    _hapticStep = 0;
    setState(() => _holding = true);
    unawaited(HapticFeedback.lightImpact());
    _controller.forward();
  }

  void _onPointerEnd() {
    if (!_holding || _confirmed) return;
    final wasShortPress = _controller.value < 0.25;
    setState(() => _holding = false);
    _hapticStep = 0;
    unawaited(_controller.reverse());

    if (wasShortPress) {
      unawaited(HapticFeedback.selectionClick());
      widget.onShortTap?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final fillColor = widget.color ?? palette.blood;
    final textOnFill = widget.foregroundOnFill ?? theme.colorScheme.onError;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      hint: 'Tekan dan tahan tombol untuk konfirmasi.',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onPointerDown,
        onPointerUp: (_) => _onPointerEnd(),
        onPointerCancel: (_) => _onPointerEnd(),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress =
                math.max(_controller.value, widget.externalProgress).clamp(0.0, 1.0);
            final isFilling = _holding || progress > 0.02;
            final labelText = _holding ? widget.holdingLabel : widget.label;
            final percentText = '${(progress * 100).round()}%';

            return AnimatedScale(
              scale: _holding ? 0.98 : 1.0,
              duration: const Duration(milliseconds: 110),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fillColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: fillColor.withValues(alpha: 0.85),
                      width: 1.5,
                    ),
                  ),
                  child: SizedBox(
                    height: 46,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (progress > 0)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: progress,
                              heightFactor: 1.0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: fillColor,
                                  border: progress < 0.99
                                      ? Border(
                                          right: BorderSide(
                                            color: textOnFill.withValues(alpha: 0.65),
                                            width: 2,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  widget.icon,
                                  size: 18,
                                  color: progress >= 0.55 ? textOnFill : fillColor,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    isFilling
                                        ? '$labelText ($percentText)'
                                        : labelText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color:
                                          progress >= 0.55 ? textOnFill : fillColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
