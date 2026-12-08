import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/grimoire/grimoire_detail_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/grimoire/models/guide.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_grimoire_server.dart';

/// Buka detail panduan [id] lewat halaman perantara, sebagai [username] (null = tamu).
Future<(FakeGrimoireServer, PopRecorder)> _openDetail(
  WidgetTester tester, {
  int id = 1,
  String? username = 'syarif',
  bool withInitialGuide = true,
}) async {
  useTallScreen(tester);
  final server = FakeGrimoireServer();
  if (username != null) await server.api.login(username, 'rahasia');
  final recorder = PopRecorder();
  final initial = withInitialGuide
      ? Guide.fromJson(Map<String, dynamic>.from(await server.api.get('/api/grimoire/guides/$id/') as Map))
      : null;
  await tester.pumpWidget(grimoireTestApp(
    server.api,
    recorder.host(() => GrimoireDetailScreen(guideId: id, initialGuide: initial)),
  ));
  await tester.tap(find.text('Buka'));
  await tester.pumpAndSettle();
  return (server, recorder);
}

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('menampilkan isi panduan dan ketiga indikator', (tester) async {
    await _openDetail(tester, withInitialGuide: false);

    expect(find.text('Membekukan Daging Ayam per Porsi'), findsNWidgets(2)); // app bar + judul
    expect(find.text('Daging & Protein'), findsOneWidget);
    expect(find.text('Freezing'), findsOneWidget);
    expect(find.text('Oleh @syarif'), findsOneWidget);
    expect(find.text('Upvote (2)'), findsOneWidget);
    for (final heading in [
      'Panduan Pengawetan',
      'Indikator Bau (Smell Test)',
      'Indikator Tekstur',
      'Indikator Visual',
    ]) {
      expect(find.text(heading), findsOneWidget);
    }
    expect(find.text('Layak: kenyal, tidak berlendir.'), findsOneWidget);
  });

  testWidgets('data awal tampil dulu, lalu diperbarui dari server', (tester) async {
    final (server, _) = await _openDetail(tester);

    expect(server.requestsTo('GET', '/api/grimoire/guides/1/'), hasLength(2)); // tes + layar
    expect(find.text('Upvote (2)'), findsOneWidget);
  });

  testWidgets('panduan tidak ditemukan menampilkan error dan coba lagi', (tester) async {
    await _openDetail(tester, id: 99, withInitialGuide: false);

    expect(find.text('Data tidak ditemukan.'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets('upvote menyala lalu mati lagi saat diketuk ulang', (tester) async {
    final (server, _) = await _openDetail(tester, id: 2);

    expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
    await tester.tap(find.text('Upvote (0)'));
    await tester.pumpAndSettle();

    expect(find.text('Upvote (1)'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up), findsOneWidget);
    expect(server.upvotersOf(2), {'syarif'});

    await tester.tap(find.text('Upvote (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Upvote (0)'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
    expect(server.upvotersOf(2), isEmpty);
    expect(server.requestsTo('POST', '/api/grimoire/guides/2/upvote/'), hasLength(2));
  });

  testWidgets('tamu yang menekan upvote mendapat pesan dari server', (tester) async {
    final (server, _) = await _openDetail(tester, username: null);

    await tester.tap(find.text('Upvote (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Data autentikasi tidak diberikan.'), findsOneWidget);
    expect(find.text('Upvote (2)'), findsOneWidget);
    expect(server.upvotersOf(1), {'tetangga', 'evan'});
  });

  testWidgets('kembali setelah upvote mengembalikan true', (tester) async {
    final (_, recorder) = await _openDetail(tester, id: 2);

    await tester.tap(find.text('Upvote (0)'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(recorder.popped, isTrue);
    expect(recorder.result, isTrue);
  });

  testWidgets('kembali tanpa perubahan mengembalikan false', (tester) async {
    final (_, recorder) = await _openDetail(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(recorder.popped, isTrue);
    expect(recorder.result, isFalse);
  });

  testWidgets('author menghapus panduan setelah konfirmasi', (tester) async {
    final (server, recorder) = await _openDetail(tester);

    await tester.tap(find.byTooltip('Hapus Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('Yakin ingin menghapus panduan Grimoire ini?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(server.guide(1), isNull);
    expect(server.requestsTo('DELETE', '/api/grimoire/guides/1/'), hasLength(1));
    expect(recorder.result, isTrue);
    expect(find.text('Panduan berhasil dihapus.'), findsOneWidget);
  });

  testWidgets('batal di dialog tidak menghapus apa pun', (tester) async {
    final (server, recorder) = await _openDetail(tester);

    await tester.tap(find.byTooltip('Hapus Panduan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(server.guide(1), isNotNull);
    expect(server.requestsTo('DELETE', '/api/grimoire/guides/1/'), isEmpty);
    expect(recorder.popped, isFalse);
  });

  testWidgets('bukan author: hapus ditolak server dan pesannya ditampilkan', (tester) async {
    final (server, recorder) = await _openDetail(tester, username: 'tetangga');

    await tester.tap(find.byTooltip('Hapus Panduan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(
      find.text('Anda tidak memiliki izin untuk mengubah atau menghapus panduan ini.'),
      findsOneWidget,
    );
    expect(server.guide(1), isNotNull);
    expect(recorder.popped, isFalse);
  });

  testWidgets('ubah panduan lewat form memperbarui detail', (tester) async {
    final (server, _) = await _openDetail(tester);

    await tester.tap(find.byTooltip('Edit Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Panduan Grimoire'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Judul Panduan'),
      'Ayam Beku Tahan Lama',
    );
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(server.guide(1)!['title'], 'Ayam Beku Tahan Lama');
    expect(server.requestsTo('PUT', '/api/grimoire/guides/1/'), hasLength(1));
    expect(find.text('Ayam Beku Tahan Lama'), findsNWidgets(2));
    expect(find.text('Upvote (2)'), findsOneWidget); // jumlah upvote tetap
  });
}
