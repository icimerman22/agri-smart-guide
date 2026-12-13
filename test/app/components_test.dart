import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agri_smart_guide/shared/widgets/app_components.dart';
import 'package:agri_smart_guide/app/theme/app_theme.dart';

void main() {
  testWidgets('Only available modules are interactive', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppCard(
            child: Column(
              children: [
                const AppMenuTile(Icons.grass, 'Plodored'),
                AppMenuTile(Icons.book, 'Bilješke', onTap: () => count++),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Plodored'));
    expect(count, 0);
    expect(find.text('Uskoro'), findsOneWidget);
    await tester.tap(find.text('Bilješke'));
    expect(count, 1);
  });
}
