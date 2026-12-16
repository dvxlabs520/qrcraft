/*
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'package:example/main.dart';
import 'package:example/samples.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qrcraft/qrcraft.dart';

void main() {
  testWidgets('compares styles and preserves the payload', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    final field = find.byType(TextFormField);
    final preview = find.widgetWithText(FilledButton, 'Preview PNG');
    await tester.enterText(field, 'Ticket 123');
    await tester.pumpAndSettle();
    for (final sample in Sample.values) {
      final chip = find.text(sample.label);
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      final view = tester.widget<QrImageView>(find.byType(QrImageView));
      expect(view.semanticsLabel, 'QR code for Ticket 123');
      expect(find.text(sample.description), findsOneWidget);
      expect(
        tester.widget<FilledButton>(preview).enabled,
        sample != Sample.widget,
      );
    }
    await tester.enterText(field, '   ');
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);
    expect(tester.widget<FilledButton>(preview).enabled, isFalse);
  });

  testWidgets('fits narrow screens with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
    final preview = find.text('Preview PNG');
    await tester.ensureVisible(preview);
    await tester.pumpAndSettle();
    expect(preview.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
