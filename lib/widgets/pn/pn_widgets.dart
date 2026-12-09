import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Lokasi aset tampilan "Almanak & Grimoire" (lihat pubspec.yaml).
class PnAssets {
  PnAssets._();

  static const grainDark = 'assets/textures/grain_dark.png';
  static const grainLight = 'assets/textures/grain_light.png';
  static const horizonDark = 'assets/textures/horizon_dark.png';
  static const horizonLight = 'assets/textures/horizon_light.png';
  static const dots = 'assets/textures/dots.png';
  static const hatch = 'assets/textures/hatch.png';
  static const icon = 'assets/branding/icon-128.png';

  /// Ilustrasi garis putih per modul; diwarnai sesuai tone saat ditampilkan.
  static String illustration(String key) => 'assets/illustrations/$key.png';
}

/// Latar setiap halaman: warna dasar, butiran kertas, dan siluet kuburan/desa
/// di bawah (padanan latar ambient situs). Dipasang otomatis oleh
/// [PnPageTransitionsBuilder], jadi Scaffold cukup transparan.
class PnBackdrop extends StatelessWidget {
  const PnBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.background,
        image: DecorationImage(
          image: AssetImage(dark ? PnAssets.grainDark : PnAssets.grainLight),
          repeat: ImageRepeat.repeat,
          alignment: Alignment.topLeft,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: dark ? 0.22 : 0.14,
                  child: Image.asset(
                    dark ? PnAssets.horizonDark : PnAssets.horizonLight,
                    fit: BoxFit.fitWidth,
                    color: palette.line,
                    colorBlendMode: BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 86,
            right: 18,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 136,
                  child: CustomPaint(painter: _CelestialPainter(dark: dark, palette: palette)),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Bulan merah (Malam) atau matahari (Siang) di kanan atas, seperti
/// `pn-ambient__celestial` di situs.
class _CelestialPainter extends CustomPainter {
  _CelestialPainter({required this.dark, required this.palette});

  final bool dark;
  final PnPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 200;
    canvas.save();
    canvas.scale(scale);
    const c = Offset(100, 100);
    Paint fill(Color color, double a) => Paint()..color = color.withValues(alpha: a);
    if (dark) {
      canvas.drawCircle(c, 78, fill(palette.hex, 0.08));
      canvas.drawCircle(c, 56, fill(palette.blood, 0.14));
      final ring = Paint()
        ..color = palette.hex.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      for (var i = 0; i < 34; i++) {
        final start = i * 2 * math.pi / 34;
        canvas.drawArc(Rect.fromCircle(center: c, radius: 64), start, math.pi / 34, false, ring);
      }
      canvas.drawCircle(c, 38, fill(palette.blood, 0.25));
      canvas.drawCircle(
        c,
        38,
        Paint()
          ..color = palette.blood.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawCircle(const Offset(84, 94), 5, fill(palette.hex, 0.25));
      canvas.drawCircle(const Offset(96, 116), 7, fill(palette.hex, 0.20));
      canvas.drawCircle(const Offset(78, 112), 3.5, fill(palette.hex, 0.25));
    } else {
      canvas.drawCircle(c, 76, fill(palette.ember, 0.10));
      canvas.drawCircle(c, 56, fill(palette.ember, 0.16));
      final ray = Paint()
        ..color = palette.ember.withValues(alpha: 0.45)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        canvas.drawLine(
          c + Offset(math.cos(a), math.sin(a)) * 46,
          c + Offset(math.cos(a), math.sin(a)) * 58,
          ray,
        );
      }
      canvas.drawCircle(c, 38, fill(palette.ember, 0.32));
      canvas.drawCircle(
        c,
        38,
        Paint()
          ..color = palette.ember.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawCircle(c, 26, fill(palette.ember, 0.55));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CelestialPainter oldDelegate) => oldDelegate.dark != dark || oldDelegate.palette != palette;
}

/// Transisi halaman bawaan platform, dengan [PnBackdrop] di belakang tiap halaman.
class PnPageTransitionsBuilder extends PageTransitionsBuilder {
  const PnPageTransitionsBuilder({this.inner = const ZoomPageTransitionsBuilder()});

  final PageTransitionsBuilder inner;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return inner.buildTransitions<T>(route, context, animation, secondaryAnimation, PnBackdrop(child: child));
  }
}

/// Garis ganda horizontal (pembatas kop/footer situs).
class PnDoubleRule extends StatelessWidget {
  const PnDoubleRule({super.key});

  @override
  Widget build(BuildContext context) {
    final line = PnPalette.of(context).line;
    return Container(
      height: 4,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: line), bottom: BorderSide(color: line)),
      ),
    );
  }
}

/// Label Space Mono kapital (overline, label field, keterangan kecil).
class PnLabel extends StatelessWidget {
  const PnLabel(this.text, {super.key, this.color, this.size = 11});

  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTheme.mono(context).copyWith(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: size * 0.06,
        color: color ?? PnPalette.of(context).muted,
      ),
    );
  }
}

/// Meter sisa umur berarsir (`.pn-meter`).
class PnMeter extends StatelessWidget {
  const PnMeter({super.key, required this.value, required this.color, this.height = 12, this.semanticsLabel});

  /// 0..1
  final double value;
  final Color color;
  final double height;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticsLabel,
      value: '${(v * 100).round()}%',
      child: Container(
        height: height,
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          color: palette.raised,
          border: Border.all(color: palette.line, width: 1.5),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: v == 0 ? 0.0001 : v,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                image: const DecorationImage(
                  image: AssetImage(PnAssets.hatch),
                  repeat: ImageRepeat.repeat,
                  scale: 2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cap status: garis ganda, miring -2.5°, latar tone tipis (status Death Clock, dll).
class PnStamp extends StatelessWidget {
  const PnStamp({super.key, required this.label, required this.color, this.uppercase = true});

  final String label;
  final Color color;

  /// Matikan bila teks asli harus tetap sama (mis. dicari di tes).
  final bool uppercase;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -2.5 * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text(
            uppercase ? label.toUpperCase() : label,
            style: AppTheme.mono(context).copyWith(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ),
    );
  }
}

/// Label kecil bergaris (`.pn-badge`), mis. tautan "Buka fitur".
class PnBadge extends StatelessWidget {
  const PnBadge({super.key, required this.label, required this.color, this.icon, this.uppercase = true});

  final String label;
  final Color color;
  final IconData? icon;

  /// Matikan bila teks asli harus tetap sama (mis. dicari di tes).
  final bool uppercase;

  @override
  Widget build(BuildContext context) {
    final text = uppercase ? label.toUpperCase() : label;
    final style = AppTheme.mono(context).copyWith(
      color: color,
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(3),
      ),
      // Tanpa ikon cukup satu Text: di ruang sempit dipotong (…), bukan meluber.
      child: icon == null
          ? Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text, style: style),
                const SizedBox(width: 4),
                Icon(icon, size: 12, color: color),
              ],
            ),
    );
  }
}

/// Panel bertitik (halftone) berisi ilustrasi garis satu warna, seperti kartu
/// fitur di beranda situs. [illustration] = nama modul, mis. `death_clock`.
class PnHalftone extends StatelessWidget {
  const PnHalftone({super.key, required this.illustration, required this.color, this.size = 92, this.icon});

  final String illustration;
  final Color color;
  final double size;

  /// Pakai ikon alih-alih ilustrasi (panel kecil di drawer).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: palette.line.withValues(alpha: 0.6), width: 1.5),
        image: DecorationImage(
          image: const AssetImage(PnAssets.dots),
          repeat: ImageRepeat.repeat,
          scale: 2,
          colorFilter: ColorFilter.mode(color.withValues(alpha: dark ? 0.47 : 0.43), BlendMode.srcIn),
        ),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, color: color, size: size * 0.55)
          : Image.asset(
              PnAssets.illustration(illustration),
              width: size * 0.62,
              height: size * 0.62,
              color: color,
              colorBlendMode: BlendMode.srcIn,
              excludeFromSemantics: true,
            ),
    );
  }
}

/// Teks biasa dengan efek stabilo di belakang [highlight] (kata miring
/// berwarna di judul situs). Tetap satu widget [Text], jadi bisa dicari di tes.
class PnHighlightedText extends StatelessWidget {
  const PnHighlightedText(this.text, {super.key, this.highlight, this.style, this.color, this.textAlign});

  final String text;
  final String? highlight;
  final TextStyle? style;

  /// Warna stabilo; bawaan hl ecto dari tema.
  final Color? color;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final textWidget = Text(text, style: style, textAlign: textAlign);
    final h = highlight;
    if (h == null || h.isEmpty || !text.contains(h)) return textWidget;
    final palette = PnPalette.of(context);
    final band = color ?? palette.highlight(PnTone.ecto);
    final start = text.lastIndexOf(h);
    return LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        painter: _HighlightPainter(
          text: text,
          style: effective,
          range: TextRange(start: start, end: start + h.length),
          color: band,
          maxWidth: constraints.maxWidth,
          textAlign: textAlign ?? TextAlign.start,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        ),
        child: textWidget,
      ),
    );
  }
}

class _HighlightPainter extends CustomPainter {
  _HighlightPainter({
    required this.text,
    required this.style,
    required this.range,
    required this.color,
    required this.maxWidth,
    required this.textAlign,
    required this.textDirection,
    required this.textScaler,
  });

  final String text;
  final TextStyle style;
  final TextRange range;
  final Color color;
  final double maxWidth;
  final TextAlign textAlign;
  final TextDirection textDirection;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: textAlign,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout(maxWidth: maxWidth.isFinite ? maxWidth : size.width);
    final boxes = painter.getBoxesForSelection(TextSelection(baseOffset: range.start, extentOffset: range.end));
    final paint = Paint()..color = color;
    for (final box in boxes) {
      final h = box.bottom - box.top;
      canvas.drawRect(
        Rect.fromLTRB(box.left - 3, box.top + h * 0.52, box.right + 3, box.top + h * 0.86),
        paint,
      );
    }
    painter.dispose();
  }

  @override
  bool shouldRepaint(_HighlightPainter old) =>
      old.text != text || old.style != style || old.range != range || old.color != color || old.maxWidth != maxWidth;
}

/// Catatan bergaris kiri tebal (`.pn-alert`): judul mono berwarna tone, isi
/// teks biasa, bayangan cetak tone. Judul dan isi ditampilkan apa adanya.
class PnNote extends StatelessWidget {
  const PnNote({super.key, required this.title, required this.color, this.child, this.content, this.icon});

  final String title;
  final Color color;
  final String? content;
  final Widget? child;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(4),
        border: Border(
          left: BorderSide(color: color, width: 6),
          top: BorderSide(color: color, width: 1.5),
          right: BorderSide(color: color, width: 1.5),
          bottom: BorderSide(color: color, width: 1.5),
        ),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.55), offset: const Offset(3, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.mono(context).copyWith(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (content != null) Text(content!, style: theme.textTheme.bodyMedium),
          ?child,
        ],
      ),
    );
  }
}


/// Nisan kecil berpuncak lengkung (kartu Graveyard).
class PnTombstone extends StatelessWidget {
  const PnTombstone({super.key, this.width = 40, this.height = 48, this.child});

  final double width;
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      padding: EdgeInsets.only(top: height * 0.18),
      decoration: BoxDecoration(
        color: palette.raised,
        border: Border.all(color: palette.line, width: 1.5),
        borderRadius: BorderRadius.vertical(top: Radius.circular(width / 2), bottom: const Radius.circular(3)),
        boxShadow: [BoxShadow(color: palette.shadow, offset: const Offset(2, 2))],
      ),
      child: child ??
          ExcludeSemantics(
            child: Text(
              'RIP',
              style: AppTheme.mono(context).copyWith(color: palette.muted, fontSize: width < 34 ? 7 : 9, fontWeight: FontWeight.w700),
            ),
          ),
    );
  }
}
