import 'dart:async';

import 'package:desks/core/config/app_info.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/settings/presentation/widgets/about_app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

enum _AppMenuAction { settings, documentation, about }

/// Application overflow menu ("Настройки", "Документация", "О программе").
class AppMenuButton extends StatelessWidget {
  /// Set [showSettings] to `false` on guest screens and on `/settings` itself.
  const new({this.showSettings = true, this.iconColor, super.key});

  /// Whether to include the "Настройки" item in the popup menu.
  final bool showSettings;

  /// Optional override for the menu icon foreground color.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_AppMenuAction>(
      key: const Key('app_menu_button'),
      tooltip: 'Меню',
      icon: const Icon(Icons.more_vert),
      iconColor: iconColor,
      onSelected: (action) => _handleAction(context, action),
      itemBuilder: (_) => <PopupMenuEntry<_AppMenuAction>>[
        if (showSettings)
          const PopupMenuItem<_AppMenuAction>(
            value: _AppMenuAction.settings,
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.settings_outlined),
              title: Text('Настройки'),
            ),
          ),
        const PopupMenuItem<_AppMenuAction>(
          value: _AppMenuAction.documentation,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.menu_book_outlined),
            title: Text('Документация'),
          ),
        ),
        const PopupMenuItem<_AppMenuAction>(
          value: _AppMenuAction.about,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.info_outline),
            title: Text('О программе'),
          ),
        ),
      ],
    );
  }

  void _handleAction(BuildContext context, _AppMenuAction action) {
    switch (action) {
      case _AppMenuAction.settings:
        unawaited(context.push('/settings'));
      case _AppMenuAction.documentation:
        unawaited(_openDocumentation(context));
      case _AppMenuAction.about:
        unawaited(
          showDialog<void>(
            context: context,
            builder: (_) => const AboutAppDialog(),
          ),
        );
    }
  }

  Future<void> _openDocumentation(BuildContext context) async {
    final launcher = context.read<IExternalUrlLauncher>();
    final opened = await launcher.openUrl(AppInfo.documentationUri);
    if (opened || !context.mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (_) => const _DocumentationOpenErrorDialog(),
    );
  }
}

class _DocumentationOpenErrorDialog extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Не удалось открыть документацию'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Не удалось открыть ссылку в системном браузере. '
              'Скопируйте адрес и откройте его вручную:',
            ),
            SizedBox(height: 12),
            SelectableText(AppInfo.documentationUrl),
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
