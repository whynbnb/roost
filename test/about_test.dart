import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roost/l10n/app_localizations.dart';
import 'package:roost/pages/about_page.dart';

void main() {
  testWidgets('关于页展示版本、MIT 与 GitHub', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate],
        supportedLocales: const [Locale('en'), Locale('zh')],
        home: const AboutPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Roost'), findsOneWidget);
    expect(find.text('1.0.0+1'), findsWidgets);
    expect(find.text('MIT License'), findsOneWidget);
    expect(find.text('whynbnb/roost'), findsOneWidget);

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(find.textContaining('MIT License'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
