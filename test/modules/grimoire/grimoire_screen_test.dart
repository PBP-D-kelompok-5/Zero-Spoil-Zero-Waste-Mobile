import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/grimoire/grimoire_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/grimoire/widgets/grimoire_guide_card.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_grimoire_server.dart';

const _listPath = '/api/grimoire/guides/';

/// Kartu panduan yang memuat judul [title].
Finder _card(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(GrimoireGuideCard));

Future<FakeGrimoireServer> _openList(WidgetTester tester, {FakeGrimoireServer? server}) async {
  useTallScreen(tester);
  server ??= FakeGrimoireServer();
  await tester.pumpWidget(grimoireTestApp(server.api, const GrimoireScreen()));
  await tester.pumpAndSettle();
  return server;
}

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('menampilkan panduan dari server, terbaru dulu', (tester) async {
    final server = await _openList(tester);

    expect(server.requestsTo('GET', _listPath), hasLength(1));
    expect(find.text('Menyimpan Beras Agar Tidak Berkutu'), findsOneWidget);
    expect(find.text('Acar Timun Kilat'), findsOneWidget);
    expect(find.text('Membekukan Daging Ayam per Porsi'), findsOneWidget);
    final ayamCard = _card('Membekukan Daging Ayam per Porsi');
    expect(find.descendant(of: ayamCard, matching: find.text('DAGING & PROTEIN')), findsOneWidget);
    expect(find.descendant(of: ayamCard, matching: find.text('FREEZING')), findsOneWidget);
    expect(find.descendant(of: ayamCard, matching: find.text('👍 2')), findsOneWidget);

    final beras = tester.getTopLeft(find.text('Menyimpan Beras Agar Tidak Berkutu')).dy;
    final ayam = tester.getTopLeft(find.text('Membekukan Daging Ayam per Porsi')).dy;
    expect(beras, lessThan(ayam));
  });

  testWidgets('chip kategori memfilter lewat query category', (tester) async {
    final server = await _openList(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Daging & Protein'));
    await tester.pumpAndSettle();

    expect(server.requests.last.url.queryParameters, {'category': 'MEAT'});
    expect(find.text('Membekukan Daging Ayam per Porsi'), findsOneWidget);
    expect(find.text('Acar Timun Kilat'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pumpAndSettle();
    expect(server.requests.last.url.queryParameters, isEmpty);
    expect(find.text('Acar Timun Kilat'), findsOneWidget);
  });

  testWidgets('pencarian dikirim saat menekan cari, lalu bisa dihapus', (tester) async {
    final server = await _openList(tester);

    await tester.enterText(find.byType(TextField), 'acar');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(server.requests.last.url.queryParameters, {'q': 'acar'});
    expect(find.text('Acar Timun Kilat'), findsOneWidget);
    expect(find.text('Membekukan Daging Ayam per Porsi'), findsNothing);

    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(server.requests.last.url.queryParameters, isEmpty);
    expect(find.text('Membekukan Daging Ayam per Porsi'), findsOneWidget);
  });

  testWidgets('pencarian dan kategori digabung', (tester) async {
    final server = await _openList(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Sayur & Buah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'beras');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(server.requests.last.url.queryParameters, {'q': 'beras', 'category': 'VEG'});
    expect(find.text('Belum ada panduan Grimoire.'), findsOneWidget);
  });

  testWidgets('daftar kosong menampilkan pesan', (tester) async {
    await _openList(tester, server: FakeGrimoireServer(guides: const []));

    expect(find.text('Belum ada panduan Grimoire.'), findsOneWidget);
  });

  testWidgets('error server menampilkan pesan dan tombol coba lagi', (tester) async {
    final server = FakeGrimoireServer()..failures['GET $_listPath'] = 500;
    await _openList(tester, server: server);

    expect(find.text('Kesalahan server palsu.'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    server.failures.clear();
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Coba Lagi'), findsNothing);
    expect(find.text('Acar Timun Kilat'), findsOneWidget);
  });

  testWidgets('mengetuk kartu membuka detail panduan', (tester) async {
    final server = await _openList(tester);

    await tester.tap(find.text('Acar Timun Kilat'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('GET', '/api/grimoire/guides/2/'), hasLength(1));
    expect(find.text('Panduan Pengawetan'), findsOneWidget);
    expect(find.text('Rendam timun dalam larutan cuka, garam, dan gula.'), findsOneWidget);
  });

  testWidgets('kembali dari detail setelah upvote memuat ulang daftar', (tester) async {
    final server = FakeGrimoireServer();
    await server.api.login('evan', 'rahasia');
    await _openList(tester, server: server);

    await tester.tap(find.text('Acar Timun Kilat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upvote (0)'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(server.requestsTo('GET', _listPath), hasLength(2));
    expect(find.descendant(of: _card('Acar Timun Kilat'), matching: find.text('👍 1')), findsOneWidget);
  });

  testWidgets('kembali dari detail tanpa perubahan tidak memuat ulang daftar', (tester) async {
    final server = await _openList(tester);

    await tester.tap(find.text('Acar Timun Kilat'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(server.requestsTo('GET', _listPath), hasLength(1));
  });

  testWidgets('tombol Tulis panduan membuat panduan lalu daftar dimuat ulang', (tester) async {
    final server = FakeGrimoireServer();
    await server.api.login('syarif', 'rahasia');
    await _openList(tester, server: server);

    await tester.tap(find.text('+ Tulis panduan'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Panduan Grimoire'), findsOneWidget);

    Future<void> fill(String label, String text) =>
        tester.enterText(find.widgetWithText(TextFormField, label), text);
    await fill('Judul Panduan', 'Kaldu dari Sisa Sayur');
    await fill('Metode Pengawetan', 'Freezing');
    await fill('Langkah-Langkah Pengawetan', 'Rebus, saring, bekukan.');
    await fill('Indikator Bau (Smell Test)', 'Gurih vs asam.');
    await fill('Indikator Tekstur', 'Cair vs berlendir.');
    await fill('Indikator Visual', 'Jernih vs berjamur.');
    await tester.ensureVisible(find.text('Publikasikan Panduan'));
    await tester.tap(find.text('Publikasikan Panduan'));
    await tester.pumpAndSettle();

    expect(server.guideCount, 4);
    expect(server.requestsTo('GET', _listPath), hasLength(2));
    expect(find.text('Kaldu dari Sisa Sayur'), findsOneWidget);
  });
}
