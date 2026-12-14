import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/player.dart';
import '../services/player_name_validator.dart';

class PlayerRenameDialog extends StatefulWidget {
  const PlayerRenameDialog({
    super.key,
    required this.player,
    required this.existingNames,
  });

  final Player player;
  final Iterable<String> existingNames;

  static Future<String?> show({
    required BuildContext context,
    required Player player,
    required Iterable<String> existingNames,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) =>
          PlayerRenameDialog(player: player, existingNames: existingNames),
    );
  }

  @override
  State<PlayerRenameDialog> createState() => _PlayerRenameDialogState();
}

class _PlayerRenameDialogState extends State<PlayerRenameDialog> {
  final _validator = const PlayerNameValidator();
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.player.name);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final result = _validator.validate(
      value: _controller.text,
      existingNames: widget.existingNames,
      ignoreName: widget.player.name,
    );
    if (!result.isValid) {
      setState(() => _error = result.error ?? 'duplicate');
      return;
    }
    Navigator.pop(context, result.normalized);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = _validator.validate(
      value: _controller.text,
      existingNames: widget.existingNames,
      ignoreName: widget.player.name,
    );
    return AlertDialog(
      title: Text(l10n.renamePlayer),
      content: TextField(
        key: const ValueKey('rename_player_field'),
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(
          labelText: l10n.playerName,
          errorText: _error == 'empty'
              ? l10n.playerNameRequired
              : _error == 'tooLong'
              ? l10n.playerNameTooLong
              : _error == 'duplicate'
              ? l10n.playerNameDuplicate
              : null,
          helperText: _error == null && result.hasDuplicate
              ? l10n.playerNameDuplicate
              : null,
          suffixText:
              '${_validator.normalize(_controller.text).runes.length}/${PlayerNameValidator.maxLength}',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
