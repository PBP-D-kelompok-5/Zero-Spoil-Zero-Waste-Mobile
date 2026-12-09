import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/main.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

/// Server palsu: tamu belum login, dan login "evan" selalu berhasil.
ApiClient _fakeApi() => ApiClient(
      baseUrl: 'https://pws.example',
      httpClient: MockClient((request) async {
        final body = switch (request.url.path) {
          '/api/auth/me/' => {'status': true, 'is_authenticated': false, 'user': null},
          '/api/auth/login/' => {
              'status': true,
              'user': {'id': 1, 'username': 'evan'},
              'csrf_token': 't',
            },
          _ => {'status': true},
        };
        return http.Response(jsonEncode(body), 200,
            headers: {'content-type': 'application/json'});
      }),
    );

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('tamu: login, lanjut sebagai tamu, menu berisi lima fitur', (tester) async {
    await tester.pumpWidget(PantryNecromancerApp(api: _fakeApi()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-submit')), findsOneWidget);

    await tester.tap(find.byKey(const Key('login-guest')));
    await tester.pumpAndSettle();

    // Beranda seperti situs: hero, lalu ajakan daftar untuk tamu.
    expect(find.byKey(const Key('home-hero')), findsOneWidget);
    expect(find.byKey(const Key('home-guest-cta')), findsOneWidget);
    for (var number = 1; number <= 5; number++) {
      expect(find.byKey(Key('home-module-$number')), findsOneWidget);
    }

    // Menu ☰ di kop berisi kelima fitur.
    await tester.tap(find.byKey(const Key('nav-menu')));
    await tester.pumpAndSettle();
    for (var number = 1; number <= 5; number++) {
      expect(find.byKey(Key('menu-module-$number')), findsOneWidget);
    }
    expect(find.byKey(const Key('menu-login')), findsOneWidget);

    // Fitur privat meminta tamu untuk masuk.
    await tester.tap(find.byKey(const Key('menu-module-1')));
    await tester.pumpAndSettle();
    expect(find.text('Setiap bahan punya detak terakhir.'), findsOneWidget);
    expect(find.textContaining('Masuk dulu'), findsOneWidget);
  });

  testWidgets('login berhasil membuka beranda dengan nama pengguna', (tester) async {
    await tester.pumpWidget(PantryNecromancerApp(api: _fakeApi()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login-username')), 'evan');
    await tester.enterText(find.byKey(const Key('login-password')), 'rahasia');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Masuk sebagai evan.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav-menu')));
    await tester.pumpAndSettle();
    expect(find.text('evan'), findsOneWidget);
    await tester.tap(find.byKey(const Key('menu-account')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('account-logout')), findsOneWidget);

    // Biarkan SnackBar "Selamat datang" selesai supaya tidak ada timer tertinggal.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
