import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/settings_keys.dart';
import '../l10n/app_localizations.dart';
import '../models/schedule_settings.dart';
import '../services/schedule_settings_validator.dart';

class ScheduleSettingsDialog extends StatefulWidget {
  const ScheduleSettingsDialog({
    super.key,
    required this.teamCount,
    this.initialSettings,
  });

  final int teamCount;

  /// Если задано, диалог редактирует существующие настройки вместо
  /// значений по умолчанию из настроек приложения.
  final ScheduleSettings? initialSettings;

  static Future<ScheduleSettings?> show({
    required BuildContext context,
    required int teamCount,
    ScheduleSettings? initialSettings,
  }) {
    return showDialog<ScheduleSettings>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ScheduleSettingsDialog(
        teamCount: teamCount,
        initialSettings: initialSettings,
      ),
    );
  }

  @override
  State<ScheduleSettingsDialog> createState() => _ScheduleSettingsDialogState();
}

class _ScheduleSettingsDialogState extends State<ScheduleSettingsDialog> {
  late final TextEditingController _roundsController;
  late final TextEditingController _fieldsController;
  bool _loaded = false;

  int get fieldsMaximum => widget.teamCount ~/ 2;

  @override
  void initState() {
    super.initState();
    _roundsController = TextEditingController(text: '1');
    _fieldsController = TextEditingController(text: '1');
    _load();
  }

  Future<void> _load() async {
    if (widget.initialSettings case final initial?) {
      if (!mounted) return;
      setState(() {
        _roundsController.text = '${initial.rounds}';
        _fieldsController.text =
            '${initial.fieldCount.clamp(1, fieldsMaximum)}';
        _loaded = true;
      });
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    final rounds = (preferences.getInt(scheduleRoundsKey) ?? 1).clamp(1, 10);
    final fields = (preferences.getInt(scheduleFieldsKey) ?? 1).clamp(
      1,
      fieldsMaximum,
    );
    if (!mounted) return;
    setState(() {
      _roundsController.text = '$rounds';
      _fieldsController.text = '$fields';
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _roundsController.dispose();
    _fieldsController.dispose();
    super.dispose();
  }

  int? _parse(String value) =>
      value.trim().isEmpty ? null : int.tryParse(value);

  String? _roundsError(AppLocalizations l10n) {
    final error = ScheduleSettingsValidator.roundsError(_roundsController.text);
    if (error == null) return null;
    if (error == 'required') return l10n.requiredValue;
    return l10n.roundsRange;
  }

  String? _fieldsError(AppLocalizations l10n) {
    final error = ScheduleSettingsValidator.fieldsError(
      _fieldsController.text,
      fieldsMaximum,
    );
    if (error == null) return null;
    if (error == 'required') return l10n.requiredValue;
    return '${l10n.rangePrefix} 1–$fieldsMaximum';
  }

  void _changeRounds(int delta) {
    final current = _parse(_roundsController.text) ?? 1;
    final next = (current + delta).clamp(1, 10);
    setState(() => _roundsController.text = '$next');
  }

  void _changeFields(int delta) {
    final current = _parse(_fieldsController.text) ?? 1;
    final next = (current + delta).clamp(1, fieldsMaximum);
    setState(() => _fieldsController.text = '$next');
  }

  Future<void> _create() async {
    final rounds = _parse(_roundsController.text);
    final fields = _parse(_fieldsController.text);
    if (rounds == null ||
        fields == null ||
        rounds < 1 ||
        rounds > 10 ||
        fields < 1 ||
        fields > fieldsMaximum) {
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(scheduleRoundsKey, rounds);
    await preferences.setInt(scheduleFieldsKey, fields);
    if (!mounted) return;
    Navigator.pop(
      context,
      ScheduleSettings(rounds: rounds, fieldCount: fields),
    );
  }

  Widget _numberBox({
    required String label,
    required TextEditingController controller,
    required VoidCallback minus,
    required VoidCallback plus,
    required String? error,
    required String? helper,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        Row(
          children: [
            IconButton(
              onPressed: minus,
              tooltip: '-',
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  isDense: true,
                  errorText: error,
                  helperText: helper,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            IconButton(
              onPressed: plus,
              tooltip: '+',
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final roundsError = _roundsError(l10n);
    final fieldsError = _fieldsError(l10n);
    final valid = _loaded && roundsError == null && fieldsError == null;
    return AlertDialog(
      title: Text(l10n.scheduleSettings),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _numberBox(
              label: l10n.rounds,
              controller: _roundsController,
              minus: () => _changeRounds(-1),
              plus: () => _changeRounds(1),
              error: roundsError,
              helper: null,
            ),
            const SizedBox(height: 14),
            _numberBox(
              label: l10n.fields,
              controller: _fieldsController,
              minus: () => _changeFields(-1),
              plus: () => _changeFields(1),
              error: fieldsError,
              helper: '${l10n.maxFields}: $fieldsMaximum',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: valid ? _create : null,
          child: Text(widget.initialSettings == null ? l10n.create : l10n.save),
        ),
      ],
    );
  }
}
