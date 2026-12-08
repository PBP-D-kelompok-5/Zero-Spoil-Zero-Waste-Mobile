import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/grimoire/grimoire_form_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/grimoire/models/guide.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_grimoire_server.dart';

const _listPath = '/api/grimoire/guides/';

Future<(FakeGrimoireServer, PopRecorder)> _openForm(
  WidgetTester tester, {
  Guide? existing,
  String? username = 'syarif',
}) async {
  useTallScreen(tester);
  final server = FakeGrimoireServer();
  if (username != null) await server.api.login(username, 'rahasia');
  final recorder = PopRecorder();
  await tester.pumpWidget(grimoireTestApp(
    server.api,
    recorder.host(() => GrimoireFormScreen(existingGuide: existing)),
  ));
  await tester.tap(find.text('Buka'));
  await tester.pumpAndSettle();
  return (server, recorder);
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _fillAll(WidgetTester tester, {String title = 'Kaldu dari Sisa Sayur'}) async {
  await tester.enterText(_field('Judul Panduan'), title);
  await tester.enterText(_field('Metode Pengawetan'), '  Freezing  ');
  await tester.enterText(_field('Langkah-Langkah Pengawetan'), 'Rebus, saring, bekukan.');
  await tester.enterText(_field('Indikator Bau (Smell Test)'), 'Gurih vs asam.');
  await tester.enterText(_field('Indikator Tekstur'), 'Cair vs berlendir.');
  await tester.enterText(_field('Indikator Visual'), 'Jernih vs berjamur.');
}

Future<void> _submit(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('form kosong tidak dikirim dan menampilkan semua pesan wajib', (tester) async {
    final (server, recorder) = await _openForm(tester);

    await _submit(tester, 'Publikasikan Panduan');

    for (final message in [
      'Judul wajib diisi',
      'Metode pengawetan wajib diisi',
      'Langkah pengawetan wajib diisi',
      'Indikator bau wajib diisi',
      'Indikator tekstur wajib diisi',
      'Indikator visual wajib diisi',
    ]) {
      expect(find.text(message), findsOneWidget);
    }
    expect(server.requestsTo('POST', _listPath), isEmpty);
    expect(recorder.popped, isFalse);
  });

  testWidgets('isi berupa spasi saja dianggap kosong', (tester) async {
    final (server, _) = await _openForm(tester);

    await tester.enterText(_field('Judul Panduan'), '   ');
    await _submit(tester, 'Publikasikan Panduan');

    expect(find.text('Judul wajib diisi'), findsOneWidget);
    expect(server.requestsTo('POST', _listPath), isEmpty);
  });

  testWidgets('tambah panduan mengirim data yang sudah dirapikan dan mengembalikan Guide', (tester) async {
    final (server, recorder) = await _openForm(tester);
    expect(find.text('Tambah Panduan Grimoire'), findsOneWidget);

    await _fillAll(tester);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lainnya').last);
    await tester.pumpAndSettle();
    await _submit(tester, 'Publikasikan Panduan');

    final requests = server.requestsTo('POST', _listPath);
    expect(requests, hasLength(1));
    expect(requests.single.headers['X-CSRFToken'], 'token');
    expect(server.bodyOf(requests.single), {
      'title': 'Kaldu dari Sisa Sayur',
      'category': 'OTHER',
      'preservation_method': 'Freezing',
      'content': 'Rebus, saring, bekukan.',
      'smell_indicator': 'Gurih vs asam.',
      'texture_indicator': 'Cair vs berlendir.',
      'visual_indicator': 'Jernih vs berjamur.',
    });

    expect(recorder.popped, isTrue);
    final saved = recorder.result as Guide;
    expect(saved.id, 4);
    expect(saved.author, 'syarif');
    expect(saved.categoryLabel, 'Lainnya');
    expect(server.guideCount, 4);
    expect(find.text('Panduan Grimoire berhasil ditambahkan!'), findsOneWidget);
  });

  testWidgets('kategori bawaan untuk panduan baru adalah Sayur & Buah', (tester) async {
    final (server, _) = await _openForm(tester);

    await _fillAll(tester);
    await _submit(tester, 'Publikasikan Panduan');

    expect(server.bodyOf(server.requestsTo('POST', _listPath).single)['category'], 'VEG');
  });

  testWidgets('tamu yang mengirim form tetap di halaman dan melihat pesan server', (tester) async {
    final (server, recorder) = await _openForm(tester, username: null);

    await _fillAll(tester);
    await _submit(tester, 'Publikasikan Panduan');

    expect(find.text('Data autentikasi tidak diberikan.'), findsOneWidget);
    expect(find.text('Tambah Panduan Grimoire'), findsOneWidget);
    expect(recorder.popped, isFalse);
    expect(server.guideCount, 3);
  });

  testWidgets('error server membuat tombol bisa dipakai lagi', (tester) async {
    final (server, recorder) = await _openForm(tester);
    server.failures['POST $_listPath'] = 500;

    await _fillAll(tester);
    await _submit(tester, 'Publikasikan Panduan');

    expect(find.text('Kesalahan server palsu.'), findsOneWidget);
    expect(recorder.popped, isFalse);

    server.failures.clear();
    await _submit(tester, 'Publikasikan Panduan');
    expect(recorder.popped, isTrue);
    expect(server.guideCount, 4);
  });

  testWidgets('mode ubah mengisi form dan mengirim PUT ke panduan itu', (tester) async {
    final existing = Guide.fromJson({
      'id': 2,
      'title': 'Acar Timun Kilat',
      'category': 'VEG',
      'category_label': 'Sayur & Buah',
      'preservation_method': 'Pickling',
      'content': 'Rendam timun dalam larutan cuka, garam, dan gula.',
      'smell_indicator': 'Layak: asam segar.',
      'texture_indicator': 'Layak: renyah.',
      'visual_indicator': 'Layak: larutan jernih.',
      'author': 'syarif',
      'total_upvotes': 0,
    });
    final (server, recorder) = await _openForm(tester, existing: existing);

    expect(find.text('Edit Panduan Grimoire'), findsOneWidget);
    expect(find.text('Acar Timun Kilat'), findsOneWidget);
    expect(find.text('Pickling'), findsOneWidget);
    expect(find.text('Sayur & Buah'), findsOneWidget);

    await tester.enterText(_field('Judul Panduan'), 'Acar Timun dan Wortel');
    await _submit(tester, 'Simpan Perubahan');

    final put = server.requestsTo('PUT', '/api/grimoire/guides/2/');
    expect(put, hasLength(1));
    expect(server.bodyOf(put.single)['title'], 'Acar Timun dan Wortel');
    expect(server.bodyOf(put.single)['preservation_method'], 'Pickling');
    expect(server.requestsTo('POST', _listPath), isEmpty);
    expect((recorder.result as Guide).title, 'Acar Timun dan Wortel');
    expect(find.text('Panduan berhasil diperbarui!'), findsOneWidget);
  });

  testWidgets('kategori tidak dikenal dari server diganti ke Sayur & Buah', (tester) async {
    const existing = Guide(
      id: 3,
      title: 'Menyimpan Beras Agar Tidak Berkutu',
      category: 'SNACK',
      categoryLabel: '',
      preservationMethod: 'Airtight Storage',
      content: 'Simpan di wadah kedap udara dengan daun salam.',
      smellIndicator: 'Rusak: bau apek.',
      textureIndicator: 'Rusak: menggumpal.',
      visualIndicator: 'Rusak: ada kutu.',
      author: 'tetangga',
      totalUpvotes: 1,
    );
    await _openForm(tester, existing: existing, username: 'tetangga');

    expect(find.text('Sayur & Buah'), findsOneWidget);
  });
}
