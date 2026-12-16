import 'package:flutter/widgets.dart';

/// The smallest app around a widget under test: a left to right text
/// direction and a [MediaQuery] (no Material library needed).
class TestApp extends StatelessWidget {
  /// Shows [home] in a test app.
  const TestApp({required this.home, super.key});

  /// The widget under test.
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: const MediaQueryData(),
      child: Directionality(textDirection: TextDirection.ltr, child: home),
    );
  }
}
