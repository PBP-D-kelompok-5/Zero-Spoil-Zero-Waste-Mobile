import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/widgets/reaper_delete_dialog.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

Widget _dialogHost({
  required ValueChanged<bool> onResult,
  int itemCount = 1,
  List<String> previewNames = const [],
  Stream<double>? shakeStream,
  Duration holdDuration = const Duration(milliseconds: 1500),
}) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            key: const Key('open-reaper'),
            onPressed: () async {
              final res = await showReaperDeleteDialog(
                context,
                itemName: 'Susu UHT',
                itemCount: itemCount,
                previewNames: previewNames,
                shakeMagnitudeStream: shakeStream,
                holdDuration: holdDuration,
              );
              onResult(res);
            },
            child: const Text('Buka'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('ketukan singkat tidak menghapus dan menampilkan petunjuk tahan/goyang',
      (tester) async {
    bool? result;
    await tester.pumpWidget(_dialogHost(onResult: (v) => result = v));
    await tester.tap(find.byKey(const Key('open-reaper')));
    await tester.pumpAndSettle();

    // Tap singkat tombol Lenyapkan -> dialog tetap terbuka + muncul hint.
    await tester.tap(find.byKey(const Key('graveyard-delete-confirm')));
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(find.text('Panggil Sang Maut?'), findsOneWidget);
    expect(
      find.byKey(const Key('graveyard-delete-short-tap-hint')),
      findsOneWidget,
    );

    // Tahan sebentar (200ms < 1500ms) lalu lepas -> tetap tidak menghapus.
    final btn = find.byKey(const Key('graveyard-delete-confirm'));
    final partial = await tester.startGesture(tester.getCenter(btn));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await partial.up();
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.text('Panggil Sang Maut?'), findsOneWidget);

    // Tahan penuh selama 1,6 detik -> konfirmasi berhasil!
    final full = await tester.startGesture(tester.getCenter(btn));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await full.up();
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('goyang HP 3 kali via sensor mengisi ritual dan mengeksekusi hapus',
      (tester) async {
    final shakeController = StreamController<double>();
    addTearDown(shakeController.close);

    bool? result;
    await tester.pumpWidget(
      _dialogHost(
        onResult: (v) => result = v,
        shakeStream: shakeController.stream,
      ),
    );
    await tester.tap(find.byKey(const Key('open-reaper')));
    await tester.pumpAndSettle();

    expect(find.textContaining('(0/3)'), findsOneWidget);

    // Hentakan 1.
    shakeController.add(16.0);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('(1/3)'), findsOneWidget);
    expect(result, isNull);

    // Hentakan terlalu cepat dalam cooldown 280ms harus diabaikan.
    await tester.pump(const Duration(milliseconds: 100));
    shakeController.add(18.0);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('(1/3)'), findsOneWidget);

    // Hentakan 2 setelah cooldown.
    await tester.pump(const Duration(milliseconds: 300));
    shakeController.add(15.5);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('(2/3)'), findsOneWidget);
    expect(result, isNull);

    // Hentakan 3 setelah cooldown -> langsung konfirmasi dan tutup dialog!
    await tester.pump(const Duration(milliseconds: 300));
    shakeController.add(17.0);
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('tampilan penghapusan massal menampilkan jumlah dan pratinjau nama item',
      (tester) async {
    bool? result;
    await tester.pumpWidget(
      _dialogHost(
        onResult: (v) => result = v,
        itemCount: 4,
        previewNames: const ['Susu UHT', 'Bayam', 'Roti Tawar', 'Keju'],
      ),
    );
    await tester.tap(find.byKey(const Key('open-reaper')));
    await tester.pumpAndSettle();

    expect(find.text('RITUAL PEMUSNAHAN MASSAL'), findsOneWidget);
    expect(find.textContaining('4 catatan terpilih'), findsOneWidget);
    expect(find.text('Susu UHT, Bayam, Roti Tawar, +1 lainnya'), findsOneWidget);
    expect(find.text('Tahan untuk Lenyapkan (4)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('graveyard-delete-cancel')));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
