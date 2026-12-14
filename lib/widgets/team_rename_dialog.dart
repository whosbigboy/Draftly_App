import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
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
      ignoreName: widget.team.name,
    );
    if (result.normalized == null) {
      setState(() => _error = result.error);
      return;
    }
    Navigator.pop(context, result.normalized);
  }

  String? _errorText(AppLocalizations l10n) => switch (_error) {
    'empty' => l10n.teamNameEmpty,
    'tooLong' => l10n.teamNameTooLong(TeamNameValidator.maxLength),
    'duplicate' => l10n.teamNameDuplicate,
    'invalidCharacter' => l10n.teamNameInvalidChar,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.renameTeamTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(
          errorText: _errorText(l10n),
          suffixText:
              '${_validator.normalize(_controller.text).runes.length}/${TeamNameValidator.maxLength}',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, widget.defaultName),
          child: Text(l10n.reset),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
