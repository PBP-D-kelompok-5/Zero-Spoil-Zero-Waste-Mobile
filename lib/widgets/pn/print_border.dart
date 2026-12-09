import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Bentuk "cetak" dari situs (`.pn-card`, `.pn-btn`): sudut membulat, garis
/// tegas, dan bayangan offset tanpa blur di kanan bawah.
///
/// Bayangan digambar hanya di luar bentuk, jadi tidak menutupi isi. Kalau widget
/// memakai `clipBehavior` selain [Clip.none], bayangan ikut terpotong.
/// [accent] menambahkan pita warna di sisi atas (kartu fitur, aksen modul).
class PrintBorder extends OutlinedBorder {
  const PrintBorder({
    super.side = BorderSide.none,
    this.radius = 6,
    this.shadowOffset = 3,
    this.shadowColor = const Color(0x99000000),
    this.accent,
    this.accentWidth = 6,
  });

  final double radius;
  final double shadowOffset;
  final Color shadowColor;
  final Color? accent;
  final double accentWidth;

  RRect _rrect(Rect rect) => RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect).deflate(side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(_rrect(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final rrect = _rrect(rect);
    if (shadowOffset > 0 && shadowColor.a > 0) {
      final shadow = Path()..addRRect(rrect.shift(Offset(shadowOffset, shadowOffset)));
      final body = Path()..addRRect(rrect);
      canvas.drawPath(
        Path.combine(PathOperation.difference, shadow, body),
        Paint()..color = shadowColor,
      );
    }
    if (accent != null && accentWidth > 0) {
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, accentWidth),
        Paint()..color = accent!,
      );
      canvas.restore();
    }
    if (side.style != BorderStyle.none && side.width > 0) {
      canvas.drawRRect(rrect.deflate(side.width / 2), side.toPaint());
    }
  }

  @override
  PrintBorder copyWith({
    BorderSide? side,
    double? radius,
    double? shadowOffset,
    Color? shadowColor,
    Color? accent,
  }) =>
      PrintBorder(
        side: side ?? this.side,
        radius: radius ?? this.radius,
        shadowOffset: shadowOffset ?? this.shadowOffset,
        shadowColor: shadowColor ?? this.shadowColor,
        accent: accent ?? this.accent,
        accentWidth: accentWidth,
      );

  @override
  PrintBorder scale(double t) => PrintBorder(
        side: side.scale(t),
        radius: radius * t,
        shadowOffset: shadowOffset * t,
        shadowColor: shadowColor,
        accent: accent,
        accentWidth: accentWidth * t,
      );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is PrintBorder) {
      return PrintBorder(
        side: BorderSide.lerp(a.side, side, t),
        radius: lerpDouble(a.radius, radius, t)!,
        shadowOffset: lerpDouble(a.shadowOffset, shadowOffset, t)!,
        shadowColor: Color.lerp(a.shadowColor, shadowColor, t)!,
        accent: t < 0.5 ? a.accent : accent,
        accentWidth: lerpDouble(a.accentWidth, accentWidth, t)!,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is PrintBorder) return b.lerpFrom(this, t);
    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(Object other) =>
      other is PrintBorder &&
      other.side == side &&
      other.radius == radius &&
      other.shadowOffset == shadowOffset &&
      other.shadowColor == shadowColor &&
      other.accent == accent &&
      other.accentWidth == accentWidth;

  @override
  int get hashCode => Object.hash(side, radius, shadowOffset, shadowColor, accent, accentWidth);
}

/// Garis isian seperti `.pn-input`: garis 1.5px, radius 4, dan saat fokus
/// mendapat bayangan cetak berwarna ecto.
class PrintInputBorder extends OutlineInputBorder {
  const PrintInputBorder({
    super.borderSide,
    super.borderRadius = const BorderRadius.all(Radius.circular(4)),
    super.gapPadding,
    this.shadowOffset = 0,
    this.shadowColor = const Color(0x00000000),
    this.labelInset = 0,
    this.fillColor,
  });

  final double shadowOffset;
  final Color shadowColor;

  /// Jarak dari atas kontainer ke garis kotak saat label mengambang tampil.
  /// Label lalu berada di atas kotak (seperti `pn-label` di situs), bukan di
  /// celah garis. Pasangkan dengan `contentPadding.top` yang ditambah sebesar ini.
  final double labelInset;

  /// Warna isi kotak. Dipakai di sini (bukan `filled`) supaya isinya ikut
  /// bergeser bersama kotak.
  final Color? fillColor;

  @override
  PrintInputBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) =>
      PrintInputBorder(
        borderSide: borderSide ?? this.borderSide,
        borderRadius: borderRadius ?? this.borderRadius,
        gapPadding: gapPadding ?? this.gapPadding,
        shadowOffset: shadowOffset,
        shadowColor: shadowColor,
        labelInset: labelInset,
        fillColor: fillColor,
      );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is OutlineInputBorder) {
      final from = a is PrintInputBorder ? a : null;
      return PrintInputBorder(
        borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
        borderRadius: BorderRadius.lerp(a.borderRadius, borderRadius, t)!,
        gapPadding: lerpDouble(a.gapPadding, gapPadding, t)!,
        shadowOffset: lerpDouble(from?.shadowOffset ?? 0, shadowOffset, t)!,
        shadowColor: Color.lerp(from?.shadowColor ?? shadowColor.withValues(alpha: 0), shadowColor, t)!,
        labelInset: lerpDouble(from?.labelInset ?? labelInset, labelInset, t)!,
        fillColor: Color.lerp(from?.fillColor ?? fillColor, fillColor, t),
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is OutlineInputBorder) {
      final to = b is PrintInputBorder ? b : null;
      return PrintInputBorder(
        borderSide: BorderSide.lerp(borderSide, b.borderSide, t),
        borderRadius: BorderRadius.lerp(borderRadius, b.borderRadius, t)!,
        gapPadding: lerpDouble(gapPadding, b.gapPadding, t)!,
        shadowOffset: lerpDouble(shadowOffset, to?.shadowOffset ?? 0, t)!,
        shadowColor: Color.lerp(shadowColor, to?.shadowColor ?? shadowColor.withValues(alpha: 0), t)!,
        labelInset: lerpDouble(labelInset, to?.labelInset ?? labelInset, t)!,
        fillColor: Color.lerp(fillColor, to?.fillColor ?? fillColor, t),
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    // Ada label mengambang (celah > 0): kotak digeser ke bawah label.
    final hasLabel = gapExtent > 0 && gapPercentage > 0;
    final inset = hasLabel ? labelInset * gapPercentage : 0.0;
    final box = Rect.fromLTRB(rect.left, rect.top + inset, rect.right, rect.bottom);
    final rrect = borderRadius.toRRect(box);
    if (shadowOffset > 0 && shadowColor.a > 0) {
      final shadow = Path()..addRRect(rrect.shift(Offset(shadowOffset, shadowOffset)));
      final body = Path()..addRRect(rrect);
      canvas.drawPath(
        Path.combine(PathOperation.difference, shadow, body),
        Paint()..color = shadowColor,
      );
    }
    final fill = fillColor;
    if (fill != null) canvas.drawRRect(rrect, Paint()..color = fill);
    if (labelInset > 0) {
      // Garis utuh tanpa celah label.
      if (borderSide.style != BorderStyle.none && borderSide.width > 0) {
        canvas.drawRRect(rrect.deflate(borderSide.width / 2), borderSide.toPaint());
      }
      return;
    }
    super.paint(
      canvas,
      box,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrintInputBorder &&
      super == other &&
      other.shadowOffset == shadowOffset &&
      other.shadowColor == shadowColor &&
      other.labelInset == labelInset &&
      other.fillColor == fillColor;

  @override
  int get hashCode => Object.hash(super.hashCode, shadowOffset, shadowColor, labelInset, fillColor);
}

/// Garis ganda di bawah app bar, seperti kop almanak di navbar situs.
class DoubleRuleBorder extends ShapeBorder {
  const DoubleRuleBorder({required this.color, this.top = false});

  final Color color;

  /// Gambar di sisi atas (untuk nav bawah) alih-alih sisi bawah.
  final bool top;

  @override
  EdgeInsetsGeometry get dimensions => top ? const EdgeInsets.only(top: 4) : const EdgeInsets.only(bottom: 4);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()..addRect(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRect(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final y1 = top ? rect.top + 0.5 : rect.bottom - 0.5;
    final y2 = top ? rect.top + 3.5 : rect.bottom - 3.5;
    canvas.drawLine(Offset(rect.left, y1), Offset(rect.right, y1), paint);
    canvas.drawLine(Offset(rect.left, y2), Offset(rect.right, y2), paint);
  }

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) => other is DoubleRuleBorder && other.color == color && other.top == top;

  @override
  int get hashCode => Object.hash(color, top);
}
