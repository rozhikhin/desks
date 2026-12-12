import 'package:desks/core/config/app_info.dart';
import 'package:flutter/material.dart';

/// Modal "О программе" dialog displaying the application name and version.
class AboutAppDialog extends StatelessWidget {
  /// Creates the About dialog synced with [AppInfo].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('О программе'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppInfo.appName, style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Версия ${AppInfo.version}', style: textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(AppInfo.description, style: textTheme.bodyMedium),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Закрыть'),
        ),
      ],
    );
  }
}
