import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import '../widgets/pn/pn_widgets.dart';
import '../widgets/pn/print_border.dart';

/// Warna aksen per modul/status, sama dengan token `--pn-*` di
/// `static/css/global.css` situs (tema "Almanak & Grimoire").
enum PnTone { ecto, ember, blood, hex, frost }

/// Palet tambahan yang tidak ada di [ColorScheme]. Ambil dengan
/// `Theme.of(context).extension<PnPalette>()!` atau `PnPalette.of(context)`.
@immutable
class PnPalette extends ThemeExtension<PnPalette> {
  const PnPalette({
    required this.ecto,
    required this.ember,
    required this.blood,
    required this.hex,
    required this.frost,
    required this.muted,
    required this.raised,
    this.background = const Color(0xFF15131A),
    this.card = const Color(0xFF1E1B24),
    this.line = const Color(0xFF968D7A),
    this.ink = const Color(0xFFF2EAD8),
    this.shadow = const Color(0x99000000),
    this.highlightOpacity = 0.34,
  });

  /// Malam: grimoire bertinta ungu-hitam.
  static const dark = PnPalette(
    ecto: Color(0xFF9EE267), // primer / Stable
    ember: Color(0xFFF5B74A), // Critical
    blood: Color(0xFFF57565), // Flatlining / hapus
    hex: Color(0xFFBEA6FF), // Resurrected
    frost: Color(0xFF7CD1DF), // info
    muted: Color(0xFFA59C8A),
    raised: Color(0xFF2B2733),
  );

  /// Siang: almanak dapur, kertas krem dan tinta cetak.
  static const light = PnPalette(
    ecto: Color(0xFF2C6C34),
    ember: Color(0xFFA85908),
    blood: Color(0xFFBC3225),
    hex: Color(0xFF673EA6),
    frost: Color(0xFF14657D),
    muted: Color(0xFF6C6152),
    raised: Color(0xFFE9DDC2),
    background: Color(0xFFF3EAD6),
    card: Color(0xFFFBF6EA),
    line: Color(0xFF26211C),
    ink: Color(0xFF1F1B16),
    shadow: Color(0xFF26211C),
    highlightOpacity: 0.9,
  );

  final Color ecto;
  final Color ember;
  final Color blood;
  final Color hex;
  final Color frost;
  final Color muted;
  final Color raised;

  /// Latar halaman (crypt-950).
  final Color background;

  /// Latar kartu, isian, dialog (crypt-900).
  final Color card;

  /// Garis kapur/tinta (crypt-700).
  final Color line;

  /// Teks utama (bone-50).
  final Color ink;

  /// Bayangan cetak (`--pn-ink`).
  final Color shadow;

  /// Opasitas stabilo (`--pn-hl-*`).
  final double highlightOpacity;

  static PnPalette of(BuildContext context) =>
      Theme.of(context).extension<PnPalette>() ?? dark;

  Color tone(PnTone tone) => switch (tone) {
        PnTone.ecto => ecto,
        PnTone.ember => ember,
        PnTone.blood => blood,
        PnTone.hex => hex,
        PnTone.frost => frost,
      };

  /// Warna stabilo untuk tone (Siang memakai versi lebih terang dari tinta).
  Color highlight(PnTone t) {
    if (highlightOpacity < 0.5) return tone(t).withValues(alpha: highlightOpacity);
    return switch (t) {
      PnTone.ecto => const Color(0xFFB8E26E),
      PnTone.ember => const Color(0xFFF6CE68),
      PnTone.blood => const Color(0xFFF7A894),
      PnTone.hex => const Color(0xFFD0BEF6),
      PnTone.frost => const Color(0xFF9CD6E2),
    }.withValues(alpha: highlightOpacity);
  }

  @override
  PnPalette copyWith({
    Color? ecto,
    Color? ember,
    Color? blood,
    Color? hex,
    Color? frost,
    Color? muted,
    Color? raised,
    Color? background,
    Color? card,
    Color? line,
    Color? ink,
    Color? shadow,
    double? highlightOpacity,
  }) =>
      PnPalette(
        ecto: ecto ?? this.ecto,
        ember: ember ?? this.ember,
        blood: blood ?? this.blood,
        hex: hex ?? this.hex,
        frost: frost ?? this.frost,
        muted: muted ?? this.muted,
        raised: raised ?? this.raised,
        background: background ?? this.background,
        card: card ?? this.card,
        line: line ?? this.line,
        ink: ink ?? this.ink,
        shadow: shadow ?? this.shadow,
        highlightOpacity: highlightOpacity ?? this.highlightOpacity,
      );

  @override
  PnPalette lerp(ThemeExtension<PnPalette>? other, double t) {
    if (other is! PnPalette) return this;
    return PnPalette(
      ecto: Color.lerp(ecto, other.ecto, t)!,
      ember: Color.lerp(ember, other.ember, t)!,
      blood: Color.lerp(blood, other.blood, t)!,
      hex: Color.lerp(hex, other.hex, t)!,
      frost: Color.lerp(frost, other.frost, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      line: Color.lerp(line, other.line, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      highlightOpacity: highlightOpacity + (other.highlightOpacity - highlightOpacity) * t,
    );
  }
}

/// Tema aplikasi, diturunkan dari design system situs v3 "Almanak & Grimoire"
/// (Figma: halaman "📱 Mobile"). Garis tegas + bayangan cetak tanpa blur,
/// judul Grenze Gotisch, isi Atkinson Hyperlegible Next, label Space Mono.
class AppTheme {
  AppTheme._();

  /// Nama keluarga font yang dibundel di `assets/fonts` (lihat pubspec.yaml).
  static const fontDisplay = 'GrenzeGotisch';
  static const fontBody = 'Atkinson';
  static const fontMono = 'SpaceMono';

  static ThemeData dark() => _build(Brightness.dark, PnPalette.dark, const Color(0xFFD4CBB7));

  static ThemeData light() => _build(Brightness.light, PnPalette.light, const Color(0xFF463D32));

  static ThemeData _build(Brightness brightness, PnPalette p, Color inkSoft) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.ecto,
      onPrimary: p.background,
      secondary: p.hex,
      onSecondary: p.background,
      tertiary: p.frost,
      onTertiary: p.background,
      error: p.blood,
      onError: p.background,
      surface: p.card,
      onSurface: p.ink,
      onSurfaceVariant: inkSoft,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.card,
      surfaceContainer: p.card,
      surfaceContainerHigh: p.card,
      surfaceContainerHighest: p.raised,
      outline: p.line,
      outlineVariant: p.muted,
      shadow: p.shadow,
      surfaceTint: Colors.transparent,
    );

    final text = _textTheme(p.ink, inkSoft);
    final mono = TextStyle(fontFamily: googleFontsEnabled ? fontMono : null, color: p.ink);
    final label = mono.copyWith(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.66);
    final line15 = BorderSide(color: p.line, width: 1.5);
    final line2 = BorderSide(color: p.line, width: 2);
    PrintBorder printed(double radius, double offset, {BorderSide side = BorderSide.none}) =>
        PrintBorder(side: side, radius: radius, shadowOffset: offset, shadowColor: p.shadow);
    // Label di atas kotak (seperti situs): kotak digeser 20 px ke bawah.
    const labelInset = 20.0;
    PrintInputBorder input(Color color, {double shadow = 0}) => PrintInputBorder(
          borderSide: BorderSide(color: color, width: 1.5),
          shadowOffset: shadow,
          shadowColor: color == p.blood ? p.blood : p.ecto,
          labelInset: labelInset,
          fillColor: p.card,
          gapPadding: 0,
        );

    const allPlatforms = PnPageTransitionsBuilder();
    final pageTransitions = PageTransitionsTheme(builders: {
      for (final platform in TargetPlatform.values)
        platform: platform == TargetPlatform.iOS || platform == TargetPlatform.macOS
            ? const PnPageTransitionsBuilder(inner: CupertinoPageTransitionsBuilder())
            : allPlatforms,
    });

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: googleFontsEnabled ? fontBody : null,
      textTheme: text,
      // Latar (warna, butiran, siluet) digambar PnBackdrop di tiap halaman.
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: p.card,
      dividerColor: p.line.withValues(alpha: 0.4),
      pageTransitionsTheme: pageTransitions,
      extensions: [p],
      appBarTheme: AppBarThemeData(
        backgroundColor: p.background.withValues(alpha: 0.94),
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 60,
        titleSpacing: 4,
        titleTextStyle: text.titleLarge,
        shape: DoubleRuleBorder(color: p.line),
      ),
      cardTheme: CardThemeData(
        color: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: printed(8, 4, side: line15),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          backgroundColor: p.ecto,
          foregroundColor: p.background,
          disabledBackgroundColor: p.raised,
          disabledForegroundColor: p.muted,
          elevation: 0,
          textStyle: text.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: printed(6, 3, side: line2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, 48),
          backgroundColor: p.card,
          foregroundColor: p.ink,
          elevation: 0,
          textStyle: text.labelLarge,
          shape: printed(6, 3, side: line2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          backgroundColor: p.card,
          foregroundColor: p.ink,
          side: line2,
          textStyle: text.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: printed(6, 3, side: line2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.ecto,
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.ecto,
        foregroundColor: p.background,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        extendedTextStyle: text.labelLarge,
        shape: printed(6, 3, side: line2),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        // Isi kotak digambar PrintInputBorder (ikut bergeser di bawah label).
        filled: false,
        isDense: false,
        contentPadding: const EdgeInsets.fromLTRB(14, 14 + labelInset, 14, 14),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: label.copyWith(color: inkSoft),
        floatingLabelStyle: label.copyWith(color: inkSoft),
        hintStyle: text.bodyMedium?.copyWith(color: p.muted),
        helperStyle: text.bodySmall?.copyWith(color: p.muted),
        errorStyle: text.bodySmall?.copyWith(color: p.blood),
        prefixIconColor: p.muted,
        suffixIconColor: p.muted,
        border: input(p.line),
        enabledBorder: input(p.line),
        disabledBorder: input(p.line.withValues(alpha: 0.4)),
        focusedBorder: input(p.ecto, shadow: 3),
        errorBorder: input(p.blood),
        focusedErrorBorder: input(p.blood, shadow: 3),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.card,
        selectedColor: p.highlight(PnTone.ecto),
        disabledColor: p.raised,
        side: line15,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
        labelStyle: label.copyWith(color: p.ink),
        secondaryLabelStyle: label.copyWith(color: p.ink),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        showCheckmark: false,
        checkmarkColor: p.ink,
        iconTheme: IconThemeData(color: p.ink, size: 16),
        elevation: 0,
        pressElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: p.highlight(PnTone.ecto),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(3),
          side: BorderSide(color: p.line.withValues(alpha: 0.5)),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => label.copyWith(color: states.contains(WidgetState.selected) ? p.ink : p.muted),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: states.contains(WidgetState.selected) ? p.ink : p.muted, size: 22),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        width: 304,
        shape: Border(right: line15),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyMedium?.copyWith(color: inkSoft),
        shape: printed(8, 8, side: line15),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          side: line15,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        textStyle: text.bodyMedium,
        shape: printed(6, 3, side: line15),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(p.card),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(printed(6, 3, side: line15)),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        headerHeadlineStyle: text.headlineMedium,
        shape: printed(8, 8, side: line15),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.raised,
        contentTextStyle: text.bodyMedium,
        actionTextColor: p.ecto,
        // Fixed (bawaan): snackbar mengambang menutupi tombol di dasar form.
        behavior: SnackBarBehavior.fixed,
        elevation: 0,
        shape: Border(top: line2),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.muted,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodySmall,
      ),
      dividerTheme: DividerThemeData(color: p.line.withValues(alpha: 0.4), thickness: 1, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.ecto,
        linearTrackColor: p.raised,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 8,
      ),
      tabBarTheme: TabBarThemeData(
        indicator: BoxDecoration(
          color: p.highlight(PnTone.ecto),
          borderRadius: BorderRadius.circular(3),
          border: Border(bottom: BorderSide(color: p.line, width: 2)),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: p.ink,
        unselectedLabelColor: p.muted,
        labelStyle: label.copyWith(fontSize: 12),
        unselectedLabelStyle: label.copyWith(fontSize: 12),
        dividerColor: p.line.withValues(alpha: 0.5),
        splashBorderRadius: BorderRadius.circular(3),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.background : p.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.ecto : p.raised,
        ),
        trackOutlineColor: WidgetStatePropertyAll(p.line),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
        side: line15,
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.ecto : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(p.background),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStatePropertyAll(p.ecto)),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? p.highlight(PnTone.ecto) : p.card,
          ),
          foregroundColor: WidgetStatePropertyAll(p.ink),
          side: WidgetStatePropertyAll(line15),
          textStyle: WidgetStatePropertyAll(label),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.ecto,
        selectionColor: p.highlight(PnTone.ecto),
        selectionHandleColor: p.ecto,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: p.raised, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(3)),
        textStyle: label.copyWith(color: p.ink),
      ),
    );
  }

  static TextTheme _textTheme(Color ink, Color soft) {
    final display = googleFontsEnabled ? fontDisplay : null;
    final body = googleFontsEnabled ? fontBody : null;
    final mono = googleFontsEnabled ? fontMono : null;
    TextStyle d(double size, double height) =>
        TextStyle(fontFamily: display, fontWeight: FontWeight.w700, fontSize: size, height: height, color: ink);
    TextStyle b(double size, {FontWeight weight = FontWeight.w400, double height = 1.45, Color? color}) =>
        TextStyle(fontFamily: body, fontSize: size, fontWeight: weight, height: height, color: color ?? ink);
    TextStyle m(double size) =>
        TextStyle(fontFamily: mono, fontSize: size, fontWeight: FontWeight.w700, letterSpacing: size * 0.06, color: ink);
    return TextTheme(
      displayLarge: d(52, 0.95),
      displayMedium: d(44, 0.95),
      displaySmall: d(36, 0.98),
      headlineLarge: d(32, 1.0),
      headlineMedium: d(28, 1.02),
      headlineSmall: d(24, 1.05),
      titleLarge: d(22, 1.08),
      titleMedium: b(16, weight: FontWeight.w700, height: 1.3),
      titleSmall: b(14, weight: FontWeight.w700, height: 1.3),
      bodyLarge: b(16),
      bodyMedium: b(15),
      bodySmall: b(13, color: soft),
      labelLarge: b(15, weight: FontWeight.w700, height: 1.2),
      labelMedium: m(11),
      labelSmall: m(10),
    );
  }

  /// Dulu mematikan unduhan Google Fonts di widget test. Font sekarang
  /// dibundel di `assets/fonts`; bila `false`, tema memakai font bawaan
  /// (dipakai tes supaya metrik teks tetap stabil).
  static bool googleFontsEnabled = true;

  /// Gaya teks monospace untuk data (endpoint, angka), seperti `--pn-font-mono`.
  static TextStyle mono(BuildContext context) {
    final base = Theme.of(context).textTheme.bodySmall ?? const TextStyle();
    return base.copyWith(fontFamily: googleFontsEnabled ? fontMono : 'monospace');
  }
}
