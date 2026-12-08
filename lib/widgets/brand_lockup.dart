import 'package:flutter/material.dart';

/// Logo + nama aplikasi ("lockup") yang mengikuti tema.
///
/// Tema Malam memakai logo bercahaya langsung di latar gelap; tema Siang memakai
/// logo di dalam kotak gelap (seperti ikon aplikasi) dengan tulisan bertinta.
/// Sumber gambar ada di `assets/branding/` (dibuat dari logo B "Tengkorak Abadi").
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.height = 72});

  /// Tinggi gambar; lebar mengikuti rasio gambar (sekitar 3,7 x tinggi).
  final double height;

  static const darkAsset = 'assets/branding/lockup-on-dark.png';
  static const lightAsset = 'assets/branding/lockup-on-light.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asset =
        theme.brightness == Brightness.dark ? darkAsset : lightAsset;
    return Semantics(
      label: 'Pantry Necromancer',
      image: true,
      child: ExcludeSemantics(
        child: Image.asset(
          asset,
          height: height,
          fit: BoxFit.contain,
          // Jika aset gagal dimuat, nama aplikasi tetap tampil.
          errorBuilder: (context, error, stackTrace) => Text(
            'Pantry Necromancer',
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
