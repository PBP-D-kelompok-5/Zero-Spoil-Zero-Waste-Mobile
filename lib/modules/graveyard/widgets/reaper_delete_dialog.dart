import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/print_border.dart';
import 'hold_to_confirm_button.dart';

/// Dialog konfirmasi penghapusan catatan nisan bertema *Grim Reaper* dengan
/// konfirmasi ganda anti-salah-hapus:
/// 1. Goyangkan HP sebanyak 3 kali (via accelerometer/gyroscope `sensors_plus`), ATAU
/// 2. Tekan & tahan tombol selama 1,5 detik dengan animasi pengisian & haptik.
///
/// Ketukan singkat pada tombol hapus tidak mengeksekusi penghapusan, melainkan
/// menampilkan pengingat agar pengguna benar-benar sadar sebelum melenyapkan data.
Future<bool> showReaperDeleteDialog(
  BuildContext context, {
  required String itemName,
  int itemCount = 1,
  List<String> previewNames = const [],
  Stream<double>? shakeMagnitudeStream,
  Duration holdDuration = const Duration(milliseconds: 1500),
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => _ReaperDeleteDialog(
      itemName: itemName,
      itemCount: itemCount,
      previewNames: previewNames,
      shakeMagnitudeStream: shakeMagnitudeStream,
      holdDuration: holdDuration,
    ),
  );
  return result ?? false;
}

class _ReaperDeleteDialog extends StatefulWidget {
  const _ReaperDeleteDialog({
    required this.itemName,
    required this.itemCount,
    required this.previewNames,
    required this.shakeMagnitudeStream,
    required this.holdDuration,
  });

  final String itemName;
  final int itemCount;
  final List<String> previewNames;
  final Stream<double>? shakeMagnitudeStream;
  final Duration holdDuration;

  @override
  State<_ReaperDeleteDialog> createState() => _ReaperDeleteDialogState();
}

class _ReaperDeleteDialogState extends State<_ReaperDeleteDialog>
    with SingleTickerProviderStateMixin {
  static const int _requiredShakes = 3;
  static const double _accelThreshold = 13.5;
  static const double _gyroThreshold = 4.5;
  static const Duration _shakeCooldown = Duration(milliseconds: 280);
  static const Duration _shakeDecayDelay = Duration(milliseconds: 1800);

  late final AnimationController _wobbleController;
  StreamSubscription<double>? _customShakeSub;
  StreamSubscription<UserAccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  Timer? _decayTimer;
  Timer? _cooldownTimer;

  int _shakeCount = 0;
  bool _cooldownActive = false;
  bool _confirmed = false;
  bool _showShortTapHint = false;
  bool _sensorAvailable = !kIsWeb;

  @override
  void initState() {
    super.initState();
    _wobbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _initShakeListeners();
  }

  void _initShakeListeners() {
    final customStream = widget.shakeMagnitudeStream;
    if (customStream != null) {
      _sensorAvailable = true;
      _customShakeSub = customStream.listen(
        (magnitude) {
          if (magnitude >= _accelThreshold) {
            _registerShake();
          }
        },
        onError: (_) {
          if (mounted) setState(() => _sensorAvailable = false);
        },
        cancelOnError: true,
      );
      return;
    }

    if (kIsWeb) {
      _sensorAvailable = false;
      return;
    }

    try {
      _accelSub = userAccelerometerEventStream().listen(
        (event) {
          final mag = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          if (mag >= _accelThreshold) {
            _registerShake();
          }
        },
        onError: (_) {
          if (mounted) setState(() => _sensorAvailable = false);
        },
        cancelOnError: true,
      );
    } catch (_) {
      _sensorAvailable = false;
    }

    try {
      _gyroSub = gyroscopeEventStream().listen(
        (event) {
          final rot = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          if (rot >= _gyroThreshold) {
            _registerShake();
          }
        },
        onError: (_) {},
        cancelOnError: true,
      );
    } catch (_) {
      // Abaikan jika perangkat tidak memiliki giroskop.
    }
  }

  void _cancelTimersAndStreams() {
    _decayTimer?.cancel();
    _decayTimer = null;
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    unawaited(_customShakeSub?.cancel());
    unawaited(_accelSub?.cancel());
    unawaited(_gyroSub?.cancel());
    _customShakeSub = null;
    _accelSub = null;
    _gyroSub = null;
  }

  @override
  void dispose() {
    _cancelTimersAndStreams();
    _wobbleController.dispose();
    super.dispose();
  }

  void _registerShake() {
    if (!mounted || _confirmed || _cooldownActive) return;
    _cooldownActive = true;
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(_shakeCooldown, () {
      _cooldownActive = false;
    });

    final nextCount = (_shakeCount + 1).clamp(0, _requiredShakes);
    setState(() {
      _shakeCount = nextCount;
      _showShortTapHint = false;
    });
    _wobbleController.forward(from: 0);

    if (nextCount >= _requiredShakes) {
      _completeDelete();
      return;
    }

    unawaited(HapticFeedback.mediumImpact());
    _decayTimer?.cancel();
    _decayTimer = Timer(_shakeDecayDelay, () {
      if (!mounted || _confirmed) return;
      setState(() => _shakeCount = 0);
    });
  }

  void _completeDelete() {
    if (!mounted || _confirmed) return;
    _confirmed = true;
    _cancelTimersAndStreams();
    unawaited(HapticFeedback.heavyImpact());
    Navigator.of(context).pop(true);
  }

  void _handleShortTap() {
    if (!mounted || _confirmed) return;
    setState(() => _showShortTapHint = true);
    _wobbleController.forward(from: 0);
  }

  double get _shakeProgress => (_shakeCount / _requiredShakes).clamp(0.0, 1.0);

  String _formatBatchPreview() {
    final names = widget.previewNames
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (names.isEmpty) return '';
    if (names.length <= 3) return names.join(', ');
    final head = names.take(3).join(', ');
    return '$head, +${names.length - 3} lainnya';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final isBatch = widget.itemCount > 1;
    final batchPreview = isBatch ? _formatBatchPreview() : '';
    final holdSecsText = (widget.holdDuration.inMilliseconds / 1000)
        .toStringAsFixed(1)
        .replaceAll('.', ',');

    return AlertDialog(
      shape: PrintBorder(
        side: BorderSide(color: palette.line, width: 1.5),
        radius: 8,
        shadowOffset: 8,
        shadowColor: palette.shadow,
        accent: palette.blood,
      ),
      contentPadding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: AnimatedBuilder(
                animation: _wobbleController,
                builder: (context, child) {
                  final t = _wobbleController.value;
                  final decay = 1.0 - t;
                  final dx = math.sin(t * math.pi * 6) * 8 * decay;
                  final angle = math.sin(t * math.pi * 6) * 0.14 * decay;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: Transform.rotate(angle: angle, child: child),
                  );
                },
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: palette.blood.withValues(alpha: 0.14),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                      bottom: Radius.circular(4),
                    ),
                    border: Border.all(
                      color: palette.blood.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.dangerous_outlined,
                    color: palette.blood,
                    size: 30,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isBatch
                  ? 'RITUAL PEMUSNAHAN MASSAL'
                  : 'RITUAL PEMUSNAHAN NISAN',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.blood,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Panggil Sang Maut?',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            if (isBatch)
              Text.rich(
                TextSpan(
                  style: theme.textTheme.bodyMedium,
                  children: [
                    const TextSpan(
                      text: 'Apakah kamu yakin ingin melenyapkan ',
                    ),
                    TextSpan(
                      text: '${widget.itemCount} catatan terpilih',
                      style: TextStyle(
                        color: palette.blood,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(text: ' dari Graveyard?'),
                  ],
                ),
                textAlign: TextAlign.center,
              )
            else
              Text.rich(
                TextSpan(
                  style: theme.textTheme.bodyMedium,
                  children: [
                    const TextSpan(
                      text: 'Apakah kamu yakin ingin melenyapkan catatan ',
                    ),
                    TextSpan(
                      text: widget.itemName,
                      style: TextStyle(
                        color: palette.blood,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(text: ' dari Graveyard?'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            if (batchPreview.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                batchPreview,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.raised.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                '"Arwah bahan pangan ini akan dijemput Sang Maut dan sirna selamanya dari catatan batu nisan."',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.muted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              key: const Key('graveyard-delete-ritual-status'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: (_shakeCount > 0 ? palette.blood : palette.raised)
                    .withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: (_shakeCount > 0 ? palette.blood : palette.line)
                      .withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _sensorAvailable
                        ? Icons.vibration_outlined
                        : Icons.touch_app_outlined,
                    size: 16,
                    color: _shakeCount > 0 ? palette.blood : palette.muted,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _sensorAvailable
                          ? 'Goyang HP ($_shakeCount/$_requiredShakes) atau tahan tombol $holdSecsText dtk'
                          : 'Tahan tombol selama $holdSecsText dtk untuk melenyapkan',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: _shakeCount > 0 ? palette.blood : palette.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_showShortTapHint) ...[
              const SizedBox(height: 8),
              Text(
                key: const Key('graveyard-delete-short-tap-hint'),
                _sensorAvailable
                    ? 'Tahan tombol $holdSecsText detik atau goyang HP 3x agar yakin melenyapkan.'
                    : 'Tahan tombol selama $holdSecsText detik agar yakin melenyapkan.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.ember,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 16),
            HoldToConfirmButton(
              key: const Key('graveyard-delete-confirm'),
              label: isBatch
                  ? 'Tahan untuk Lenyapkan (${widget.itemCount})'
                  : 'Tahan untuk Lenyapkan',
              holdingLabel: 'Menjemput Arwah...',
              duration: widget.holdDuration,
              externalProgress: _shakeProgress,
              color: palette.blood,
              foregroundOnFill: theme.colorScheme.onError,
              onConfirmed: _completeDelete,
              onShortTap: _handleShortTap,
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('graveyard-delete-cancel'),
              onPressed: () {
                _cancelTimersAndStreams();
                Navigator.of(context).pop(false);
              },
              child: const Text('Batalkan'),
            ),
          ],
        ),
      ),
    );
  }
}
