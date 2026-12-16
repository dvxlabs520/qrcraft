/*
 * Copyright (c) 2019 the QR.Flutter authors.
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'package:material_ui/material_ui.dart';

import 'main_screen.dart';

/// Starts the qrcraft gallery.
void main() => runApp(const ExampleApp());

/// Keeps the QR surface white in both light and dark themes.
class ExampleApp extends StatelessWidget {
  /// Creates the gallery app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff006658),
        brightness: brightness,
      ),
    );

    return MaterialApp(
      title: 'qrcraft',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: const MainScreen(),
    );
  }
}
