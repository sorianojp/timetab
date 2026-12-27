import 'package:flutter/material.dart';

import 'ask_sheet.dart';

/// Asks before the student leaves a form with changes that are not saved.
class LeaveGuard extends StatelessWidget {
  const LeaveGuard({super.key, required this.changed, required this.child});

  final bool changed;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !changed,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final leave = await askSheet(
        context,
        title: 'Leave without saving?',
        body: 'Your changes will be lost.',
        answer: ('Keep editing', false),
        others: [('Leave', true)],
        danger: true,
      );
      if (leave == true && context.mounted) Navigator.of(context).pop();
    },
    child: child,
  );
}
