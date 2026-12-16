/*
 * Copyright (c) 2019 the QR.Flutter authors.
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'package:material_ui/material_ui.dart';
import 'package:qrcraft/qrcraft.dart';

import 'samples.dart';

/// Compares six ways to display the same content.
class MainScreen extends StatefulWidget {
  /// Creates a gallery with editable text.
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  Sample _sample = Sample.gradient;
  String _text = destination;
  bool _exporting = false;
  bool _tooLong = false;

  void _update(String text) {
    // Character counts alone cannot predict the encoded size of Unicode.
    final result = QrValidator.validate(
      data: text,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
    );
    setState(() {
      _text = text;
      _tooLong = !result.isValid;
    });
  }

  Future<void> _preview(QrImageView view) async {
    setState(() => _exporting = true);
    try {
      final png = await view.toPngBytes(pixelRatio: 3);
      if (png == null) {
        throw StateError('No PNG data');
      }
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('PNG preview'),
          content: Image.memory(png, semanticLabel: view.semanticsLabel),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create the PNG.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'qrcraft',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: destination,
                    decoration: InputDecoration(
                      labelText: 'Text or URL',
                      border: const OutlineInputBorder(),
                      errorText: _tooLong ? 'Try a shorter message.' : null,
                    ),
                    maxLength: 80,
                    autocorrect: false,
                    onChanged: _update,
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      return _gallery(constraints.constrainWidth(287));
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _gallery(double side) {
    final view = _tooLong || _text.trim().isEmpty
        ? null
        : _sample.view(_text, side);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox.square(
            dimension: side,
            child: view ??
                const Center(
                  child: Text('Enter a short text or URL.'),
                ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final sample in Sample.values)
              ChoiceChip(
                label: Text(sample.label),
                selected: sample == _sample,
                showCheckmark: true,
                onSelected: (_) => setState(() => _sample = sample),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            _sample.description,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _exporting || view == null || _sample == Sample.widget
              ? null
              : () => _preview(view),
          child: const Text('Preview PNG'),
        ),
      ],
    );
  }
}
