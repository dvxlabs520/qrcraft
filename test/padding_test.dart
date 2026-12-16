/*
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

@Tags(['golden'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';

void main() {
  group('QrImageView EdgeInsetsGeometry padding', () {
    testWidgets('resolves EdgeInsetsDirectional for LTR and RTL', (
      tester,
    ) async {
      const directionalPadding = EdgeInsetsDirectional.only(
        start: 32,
        end: 4,
        top: 8,
        bottom: 12,
      );

      // LTR
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: QrImageView(
              data: 'EdgeInsetsGeometry LTR test',
              size: 200,
              padding: directionalPadding,
              backgroundColor: const Color(0xFFFFFFFF),
            ),
          ),
        ),
      );

      final ltrQrRect = tester.getRect(find.byType(QrImageView));
      final ltrPaintRect = tester.getRect(find.byType(CustomPaint));
      expect(ltrPaintRect.left - ltrQrRect.left, 32);
      expect(ltrQrRect.right - ltrPaintRect.right, 4);
      expect(ltrPaintRect.top - ltrQrRect.top, 8);
      expect(ltrQrRect.bottom - ltrPaintRect.bottom, 12);

      // RTL
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: QrImageView(
              data: 'EdgeInsetsGeometry RTL test',
              size: 200,
              padding: directionalPadding,
              backgroundColor: const Color(0xFFFFFFFF),
            ),
          ),
        ),
      );

      final rtlQrRect = tester.getRect(find.byType(QrImageView));
      final rtlPaintRect = tester.getRect(find.byType(CustomPaint));
      expect(rtlPaintRect.left - rtlQrRect.left, 4);
      expect(rtlQrRect.right - rtlPaintRect.right, 32);
      expect(rtlPaintRect.top - rtlQrRect.top, 8);
      expect(rtlQrRect.bottom - rtlPaintRect.bottom, 12);
    });

    testWidgets('QrImageView.withQr supports EdgeInsetsDirectional', (
      tester,
    ) async {
      final qr = QrCode.fromData(
        data: 'withQr directional padding',
        errorCorrectLevel: QrErrorCorrectLevel.L,
      );

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: QrImageView.withQr(
              qr: qr,
              size: 180,
              padding: const EdgeInsetsDirectional.only(start: 24, end: 6),
              backgroundColor: const Color(0xFFFFFFFF),
            ),
          ),
        ),
      );

      final qrRect = tester.getRect(find.byType(QrImageView));
      final paintRect = tester.getRect(find.byType(CustomPaint));
      expect(paintRect.left - qrRect.left, 6);
      expect(qrRect.right - paintRect.right, 24);
    });

    testWidgets(
      'preserves default EdgeInsets.all(10.0) without Directionality',
      (tester) async {
        await tester.pumpWidget(
          Center(
            child: QrImageView(
              data: 'default padding',
              size: 200,
              semanticsLabel: '',
            ),
          ),
        );

        final qrRect = tester.getRect(find.byType(QrImageView));
        final paintRect = tester.getRect(find.byType(CustomPaint));
        expect(paintRect.left - qrRect.left, 10);
        expect(qrRect.right - paintRect.right, 10);
        expect(paintRect.top - qrRect.top, 10);
        expect(qrRect.bottom - paintRect.bottom, 10);
      },
    );

    testWidgets('renders golden for RTL EdgeInsetsDirectional padding', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: RepaintBoundary(
              child: QrImageView(
                data: 'RTL directional padding golden',
                size: 200,
                backgroundColor: const Color(0xFFFFFFFF),
                padding: const EdgeInsetsDirectional.only(
                  start: 32,
                  end: 8,
                  top: 12,
                  bottom: 12,
                ),
              ),
            ),
          ),
        ),
      );

      await expectLater(
        find.byType(QrImageView),
        matchesGoldenFile('./.golden/features/padding_rtl_golden.png'),
      );
    });
  });
}
