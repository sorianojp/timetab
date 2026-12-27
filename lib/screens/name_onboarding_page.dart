import 'package:flutter/material.dart';

import '../constants.dart';
import '../widgets/buddy.dart';
import '../widgets/group.dart';
import '../widgets/line_icon.dart';
import '../widgets/page_padding.dart';
import '../widgets/row_icon.dart';

/// The first screen of a new app.
class NameOnboardingPage extends StatefulWidget {
  const NameOnboardingPage({super.key, required this.onContinue});

  final Future<bool> Function(String name) onContinue;

  @override
  State<NameOnboardingPage> createState() => _NameOnboardingPageState();
}

class _NameOnboardingPageState extends State<NameOnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);
    final saved = await widget.onContinue(_nameController.text);
    if (!mounted) {
      return;
    }
    if (!saved) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your name on this device.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final padding = pagePadding(context, top: 24);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: padding,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: Buddy(size: 112)),
                      const SizedBox(height: 12),
                      Text(
                        appTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'What should we call you?',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const ValueKey('student-name-field'),
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.name],
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          hintText: 'e.g. Alex',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Please enter your name'
                            : null,
                        onFieldSubmitted: (_) => _continue(),
                      ),
                      const SizedBox(height: 20),
                      const Group(
                        children: [
                          _Feature(
                            Glyph.clock,
                            'Know your next class',
                            'With its room and teacher',
                          ),
                          _Feature(
                            Glyph.bell,
                            'Never be late',
                            'Get a reminder before class',
                          ),
                          _Feature(
                            Glyph.week,
                            'See your whole week',
                            'And any classes that clash',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: padding.copyWith(top: 8, bottom: 12),
              child: FilledButton(
                key: const ValueKey('student-name-continue'),
                onPressed: _saving ? null : _continue,
                child: const Text('Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.title, this.about);

  final Glyph icon;
  final String title;
  final String about;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: SoftIcon(icon, size: 44),
    title: Text(title),
    subtitle: Text(about),
  );
}
