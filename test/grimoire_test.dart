import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/grimoire/models/guide.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/grimoire/widgets/grimoire_guide_card.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

void main() {
  test('Guide.fromJson mem-parsing data API dengan benar', () {
    final guide = Guide.fromJson({
      'id': 1,
      'title': 'Simpan Daun Bawang',
      'category': 'VEG',
      'category_label': 'Sayur & Buah',
      'preservation_method': 'Freezing',
      'content': 'Potong kecil lalu simpan di wadah kedap udara.',
      'smell_indicator': 'Segar khas bawang, tidak asam.',
      'texture_indicator': 'Renyah, tidak berlendir.',
      'visual_indicator': 'Hijau cerah.',
      'author': 'syarif',
      'total_upvotes': 5,
      'is_upvoted': true,
    });

    expect(guide.id, 1);
    expect(guide.title, 'Simpan Daun Bawang');
    expect(guide.totalUpvotes, 5);
    expect(guide.isUpvoted, true);
  });

  testWidgets('GrimoireGuideCard menampilkan judul dan jumlah upvote',
      (tester) async {
    const guide = Guide(
      id: 1,
      title: 'Pickling Timun',
      category: 'VEG',
      categoryLabel: 'Sayur & Buah',
      preservationMethod: 'Pickling',
      content: 'Rendam dalam larutan cuka.',
      smellIndicator: 'Asam segar.',
      textureIndicator: 'Garing.',
      visualIndicator: 'Hijau pucat bersih.',
      author: 'syarif',
      totalUpvotes: 12,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: GrimoireGuideCard(guide: guide, onTap: () {}),
        ),
      ),
    );

    expect(find.text('Pickling Timun'), findsOneWidget);
    expect(find.textContaining('12'), findsOneWidget);
  });
}