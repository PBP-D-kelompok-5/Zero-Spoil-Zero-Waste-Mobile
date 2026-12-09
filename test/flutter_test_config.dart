import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Dijalankan sebelum setiap file tes di folder `test/`.
///
/// Halaman mengikuti tata letak situs (hero, ubin, panel filter di atas daftar),
/// jadi layar uji bawaan 800×600 terlalu pendek untuk memuat daftarnya. Lebar
/// tetap 800 agar tata letak sama seperti sebelumnya; tingginya dibuat 3000.
/// Tes yang mengatur ukuran sendiri (`tester.view.physicalSize = ...`) tetap
/// memakai ukurannya sendiri.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.implicitView!;
    view.physicalSize = Size(800 * view.devicePixelRatio, 3000 * view.devicePixelRatio);
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!.resetPhysicalSize();
  });
  await testMain();
}
