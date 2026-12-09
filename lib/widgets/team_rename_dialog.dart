import 'package:flutter/material.dart';

import '../models/team.dart';
import '../services/team_name_validator.dart';

class TeamRenameDialog extends StatefulWidget {
  const TeamRenameDialog({
    super.key,
    required this.team,
    required this.existingNames,
    required this.defaultName,
  });

  final Team team;
  final Iterable<String> existingNames;
  final String defaultName;

  static Future<String?> show({
    required BuildContext context,
    required Team team,
    required Iterable<String> existingNames,
    required String defaultName,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => TeamRenameDialog(
        team: team,
        existingNames: existingNames,
        defaultName: defaultName,
      ),
    );
  }

  @override
  State<TeamRenameDialog> createState() => _TeamRenameDialogState();
}

class _TeamRenameDialogState extends State<TeamRenameDialog> {
  late final TextEditingController _controller;
  String? _error;
  final _validator = const TeamNameValidator();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.team.isCustomName
          ? widget.team.name ?? widget.defaultName
          : widget.defaultName,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
      ignoreName: widget.team.name,
    );
    if (result.normalized == null) {
      setState(() => _error = result.error);
      return;
    }
    Navigator.pop(context, result.normalized);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return AlertDialog(
      title: Text(locale == 'ru' ? 'Переименовать команду' : 'Rename team'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(
          errorText: _error,
          suffixText:
              '${_validator.normalize(_controller.text).runes.length}/${TeamNameValidator.maxLength}',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(locale == 'ru' ? 'Отмена' : 'Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, widget.defaultName),
          child: Text(locale == 'ru' ? 'Сбросить' : 'Reset'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(locale == 'ru' ? 'Сохранить' : 'Save'),
        ),
      ],
    );
  }
}
