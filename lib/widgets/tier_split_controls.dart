import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class TierSplitControls extends StatelessWidget {
  const TierSplitControls({
    super.key,
    required this.weightControllers,
    required this.teamCountController,
    required this.balanceCount,
    required this.onBalanceCountChanged,
    required this.onResetWeights,
    required this.onSplit,
    this.onWeightChanged,
  });

  final List<TextEditingController> weightControllers;
  final TextEditingController teamCountController;
  final bool balanceCount;
  final ValueChanged<bool> onBalanceCountChanged;
  final VoidCallback onResetWeights;
  final VoidCallback onSplit;
  final VoidCallback? onWeightChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          l10n.teamWeightsTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Wrap(
          spacing: 8,
          children: [
            for (var index = 0; index < weightControllers.length; index++)
              SizedBox(
                width: 52,
                child: TextField(
                  controller: weightControllers[index],
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: '${index + 1}'),
                  onChanged: (_) => onWeightChanged?.call(),
                ),
              ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onResetWeights,
            child: Text(l10n.resetWeights),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('tier_mode_team_count'),
          controller: teamCountController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l10n.teamCountLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.balancePlayerCountLabel),
          value: balanceCount,
          onChanged: onBalanceCountChanged,
        ),
        Center(
          child: FilledButton.icon(
            onPressed: onSplit,
            icon: const Icon(Icons.balance),
            label: Text(l10n.splitByStrength),
          ),
        ),
      ],
    );
  }
}
