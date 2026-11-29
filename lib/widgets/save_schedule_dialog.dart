import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/schedule_name_validator.dart';

class SaveScheduleDialog extends StatefulWidget {
  const SaveScheduleDialog({
    super.key,
    required this.initialName,
    required this.existingNames,
    this.excludingName,
  });

  final String initialName;
  final List<String> existingNames;
  final String? excludingName;

  static Future<String?> show({
    required BuildContext context,
    required String initialName,
    required List<String> existingNames,
    String? excludingName,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => SaveScheduleDialog(
        initialName: initialName,
        existingNames: existingNames,
        excludingName: excludingName,
      ),
    );
  }

  @override
  State<SaveScheduleDialog> createState() => _SaveScheduleDialogState();
}

class _SaveScheduleDialogState extends State<SaveScheduleDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(AppLocalizations l10n) {
    final result = const ScheduleNameValidator().validate(
      _controller.text,
      existingNames: widget.existingNames,
      excludingName: widget.excludingName,
    );
    if (result.isValid) return null;
    return switch (result.error!) {
      ScheduleNameError.empty => l10n.nameRequired,
      ScheduleNameError.tooLong => l10n.nameTooLong,
      ScheduleNameError.duplicate => l10n.nameAlreadyExists,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.scheduleName),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: ScheduleNameValidator.maxLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: l10n.scheduleName,
          errorText: _errorText,
        ),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() => _errorText = _validate(l10n));
          }
        },
        onSubmitted: (_) => _submit(l10n),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: () => _submit(l10n), child: Text(l10n.save)),
      ],
    );
  }

  void _submit(AppLocalizations l10n) {
    final validationError = _validate(l10n);
    if (validationError != null) {
      setState(() => _errorText = validationError);
      return;
    }
    Navigator.pop(context, _controller.text.trim());
  }
}
