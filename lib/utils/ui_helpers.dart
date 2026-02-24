import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class UiHelpers {
  static void snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  static Future<void> copyToClipboard(
    BuildContext context,
    String text, {
    String snackMessage = 'Copied.',
  }) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) snack(context, snackMessage);
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String cancelText = 'Cancel',
    String confirmText = 'OK',
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: Text(cancelText),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return ok == true;
  }
}
