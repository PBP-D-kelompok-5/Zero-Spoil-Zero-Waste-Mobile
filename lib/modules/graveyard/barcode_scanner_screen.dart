import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/print_border.dart';
import 'openfoodfacts_service.dart';

/// Layar pemindai barcode kemasan makanan untuk Modul 4 (The Graveyard).
///
/// Mendukung pemindaian kamera real-time via `mobile_scanner`, tombol senter,
/// pergantian kamera, serta fallback input barcode manual jika kamera tidak
/// tersedia atau barcode kemasan rusak.
class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({
    super.key,
    this.service,
  });

  final OpenFoodFactsService? service;

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen>
    with SingleTickerProviderStateMixin {
  late final MobileScannerController _scannerController;
  late final OpenFoodFactsService _service;
  late final AnimationController _scanLineController;

  bool _lookingUp = false;
  String? _activeBarcode;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? OpenFoodFactsService();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upcA,
        BarcodeFormat.upcE,
        BarcodeFormat.code128,
      ],
    );
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  Future<void> _handleBarcode(String rawCode) async {
    if (_lookingUp) return;
    final normalized = OpenFoodFactsService.normalizeBarcode(rawCode);
    if (!OpenFoodFactsService.isValidBarcode(normalized)) return;

    setState(() {
      _lookingUp = true;
      _activeBarcode = normalized;
    });
    unawaited(HapticFeedback.mediumImpact());

    final result = await _service.lookupBarcode(normalized);
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  void _onDetect(BarcodeCapture capture) {
    if (_lookingUp) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        unawaited(_handleBarcode(raw));
        break;
      }
    }
  }

  Future<void> _openManualInputSheet() async {
    if (_lookingUp) return;
    final textController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final entered = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final palette = PnPalette.of(sheetContext);
        final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;

        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ketik Barcode Kemasan',
                  style: PnType.heading(sheetContext, size: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  'Masukkan 8–13 digit angka di bawah garis barcode kemasan (mis. 8998009010224).',
                  style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('barcode-manual-field'),
                  controller: textController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Barcode',
                    hintText: '8998009010224',
                    prefixIcon: Icon(Icons.qr_code_2),
                  ),
                  validator: (value) {
                    final clean =
                        OpenFoodFactsService.normalizeBarcode(value ?? '');
                    if (!OpenFoodFactsService.isValidBarcode(clean)) {
                      return 'Masukkan 6–14 digit angka barcode yang valid.';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.of(sheetContext).pop(textController.text);
                    }
                  },
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('barcode-manual-submit'),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.blood,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.of(sheetContext).pop(textController.text);
                    }
                  },
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('Cari di OpenFoodFacts'),
                ),
              ],
            ),
          ),
        );
      },
    );

    textController.dispose();
    if (entered != null && mounted) {
      await _handleBarcode(entered);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan Barcode Kemasan'),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _scannerController,
            builder: (context, state, _) {
              final torchAvailable = state.torchState != TorchState.unavailable;
              final torchOn = state.torchState == TorchState.on;
              return IconButton(
                key: const Key('barcode-torch-btn'),
                tooltip: torchOn ? 'Matikan senter' : 'Nyalakan senter',
                onPressed: (!torchAvailable || _lookingUp)
                    ? null
                    : () => unawaited(_scannerController.toggleTorch()),
                icon: Icon(
                  torchOn ? Icons.flash_on : Icons.flash_off,
                  color: torchOn ? palette.ember : null,
                ),
              );
            },
          ),
          IconButton(
            key: const Key('barcode-switch-camera-btn'),
            tooltip: 'Ganti kamera',
            onPressed: _lookingUp
                ? null
                : () => unawaited(_scannerController.switchCamera()),
            icon: const Icon(Icons.cameraswitch_outlined),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    shape: PrintBorder(
                      side: BorderSide(color: palette.line, width: 1.5),
                      radius: 8,
                      shadowOffset: 6,
                      shadowColor: palette.shadow,
                      accent: palette.ember,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.no_photography_outlined,
                            size: 40,
                            color: palette.ember,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Kamera tidak dapat diakses',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            error.errorCode ==
                                    MobileScannerErrorCode.permissionDenied
                                ? 'Izin kamera ditolak. Kamu tetap bisa mengetik angka barcode secara manual.'
                                : 'Perangkat atau emulator ini tidak menyediakan kamera aktif. Gunakan input manual di bawah.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _openManualInputSheet,
                            icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                            label: const Text('Ketik Barcode Manual'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (!_lookingUp)
            IgnorePointer(
              child: Center(
                child: _ViewfinderOverlay(
                  animation: _scanLineController,
                  accentColor: palette.ecto,
                ),
              ),
            ),
          if (_lookingUp)
            ColoredBox(
              color: Colors.black.withValues(alpha: 0.72),
              child: Center(
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 28),
                  shape: PrintBorder(
                    side: BorderSide(color: palette.line, width: 1.5),
                    radius: 8,
                    shadowOffset: 6,
                    shadowColor: palette.shadow,
                    accent: palette.ecto,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: palette.ecto),
                        const SizedBox(height: 16),
                        Text(
                          'Mencari produk ${_activeBarcode ?? ""} di OpenFoodFacts...',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Mengambil nama, kategori, dan berat kemasan.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 20 + MediaQuery.paddingOf(context).bottom,
            child: Card(
              margin: EdgeInsets.zero,
              shape: PrintBorder(
                side: BorderSide(color: palette.line, width: 1.5),
                radius: 8,
                shadowOffset: 5,
                shadowColor: palette.shadow,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Arahkan kamera ke barcode (EAN/UPC) di kemasan makanan.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const Key('barcode-manual-input-btn'),
                      onPressed: _lookingUp ? null : _openManualInputSheet,
                      icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                      label: const Text('Ketik Barcode Manual'),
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

class _ViewfinderOverlay extends StatelessWidget {
  const _ViewfinderOverlay({
    required this.animation,
    required this.accentColor,
  });

  final Animation<double> animation;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 170,
      child: Stack(
        children: [
          CustomPaint(
            size: const Size(260, 170),
            painter: _CornerBracketPainter(color: accentColor),
          ),
          AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final y = 16 + (animation.value * 138);
              return Positioned(
                left: 14,
                right: 14,
                top: y,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    color: accentColor,
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.7),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CornerBracketPainter extends CustomPainter {
  const _CornerBracketPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const corner = 24.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Kiri atas
    canvas.drawPath(
      Path()
        ..moveTo(0, corner)
        ..lineTo(0, 0)
        ..lineTo(corner, 0),
      paint,
    );
    // Kanan atas
    canvas.drawPath(
      Path()
        ..moveTo(size.width - corner, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, corner),
      paint,
    );
    // Kiri bawah
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - corner)
        ..lineTo(0, size.height)
        ..lineTo(corner, size.height),
      paint,
    );
    // Kanan bawah
    canvas.drawPath(
      Path()
        ..moveTo(size.width - corner, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - corner),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerBracketPainter oldDelegate) =>
      oldDelegate.color != color;
}
