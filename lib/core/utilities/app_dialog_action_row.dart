import 'package:flutter/material.dart';

class AppDialogActionRow extends StatelessWidget {
  const AppDialogActionRow({
    required this.cancelLabel,
    required this.actionLabel,
    required this.onCancel,
    required this.onAction,
    this.actionEnabled = true,
    super.key,
  });

  final String cancelLabel;
  final String actionLabel;
  final VoidCallback onCancel;
  final VoidCallback onAction;
  final bool actionEnabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: onCancel,
              child: Text(cancelLabel),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: actionEnabled ? onAction : null,
              child: Text(actionLabel, textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }
}
