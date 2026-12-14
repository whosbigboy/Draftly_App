import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/tier_list_document.dart';
import '../services/tier_list_operations.dart';
import '../services/tier_list_repository.dart';
import '../state/tier_lists_provider.dart';
import 'tier_list_editor_screen.dart';

class TierListsScreen extends ConsumerWidget {
  const TierListsScreen({super.key, this.selecting = false});

  final bool selecting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(tierListsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tierListLibraryTitle)),
      body: snapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _LoadError(
          message: l10n.scheduleLoadError,
          onRetry: () => ref.read(tierListsProvider.notifier).refresh(),
        ),
        data: (data) => _TierListsBody(
          lists: data.lists,
          hasCorruptRecords: data.hasCorruptRecords,
          selecting: selecting,
          onCreate: () => _create(context, ref),
          onImport: () => _import(context, ref),
          onOpen: (document) => _open(context, document),
          onRename: (document) => _rename(context, ref, document),
          onDuplicate: (document) => _duplicate(context, ref, document),
          onDelete: (document) => _delete(context, ref, document),
          onSwipeDelete: (document) =>
              _confirmSwipeDelete(context, ref, document),
          onExport: (document) => _chooseExport(context, ref, document),
        ),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<_CreateTierListResult>(
      context: context,
      builder: (context) => const _CreateTierListDialog(),
    );
    if (result == null || !context.mounted) return;
    try {
      final document = await ref
          .read(tierListsProvider.notifier)
          .create(title: result.title, template: result.template);
      if (context.mounted) _open(context, document);
    } on TierListLimitException {
      if (context.mounted) _showMessage(context, l10n.tierListLimitReached);
    } on Object {
      if (context.mounted) _showMessage(context, l10n.tierListSaveError);
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    try {
      final parsed = await ref
          .read(tierListImportServiceProvider)
          .pickAndParse();
      if (!context.mounted) return;
      if (parsed == null) return;
      if (parsed.tiers.length > TierListDocument.maxTiers) {
        _showMessage(context, l10n.tierLimitReached);
        return;
      }
      if (parsed.items.length > TierListDocument.maxItems) {
        _showMessage(context, l10n.itemLimitReached);
        return;
      }
      final title = String.fromCharCodes(parsed.title.runes.take(40)).trim();
      final document = await ref
          .read(tierListsProvider.notifier)
          .save(
            parsed.copyWith(
              title: title.isEmpty ? l10n.tierListConstructorTitle : title,
            ),
          );
      if (!context.mounted) return;
      _open(context, document);
    } on TierListLimitException {
      if (context.mounted) _showMessage(context, l10n.tierListLimitReached);
    } on FormatException catch (error) {
      if (context.mounted) {
        _showMessage(context, '${l10n.tierListImportError}: ${error.message}');
      }
    } on Object {
      if (context.mounted) _showMessage(context, l10n.tierListImportError);
    }
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    TierListDocument document,
  ) async {
    final title = await _titleDialog(
      context,
      initialValue: document.title,
      title: AppLocalizations.of(context).renameTierList,
    );
    if (title == null || !context.mounted) return;
    try {
      await ref.read(tierListsProvider.notifier).rename(document.id, title);
    } on Object {
      if (context.mounted) {
        _showMessage(context, AppLocalizations.of(context).tierListSaveError);
      }
    }
  }

  Future<void> _duplicate(
    BuildContext context,
    WidgetRef ref,
    TierListDocument document,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(tierListsProvider.notifier).duplicate(document.id);
    } on TierListLimitException {
      if (context.mounted) _showMessage(context, l10n.tierListLimitReached);
    } on Object {
      if (context.mounted) _showMessage(context, l10n.tierListSaveError);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    TierListDocument document,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.confirmDeleteTierListTitle),
        content: Text(l10n.confirmDeleteTierListMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _deleteAndOfferUndo(context, ref, document);
  }

  Future<bool> _confirmSwipeDelete(
    BuildContext context,
    WidgetRef ref,
    TierListDocument document,
  ) async {
    return _deleteAndOfferUndo(context, ref, document);
  }

  Future<bool> _deleteAndOfferUndo(
    BuildContext context,
    WidgetRef ref,
    TierListDocument document,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(tierListsProvider.notifier).delete(document.id);
      if (!context.mounted) return true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.tierListDeleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () async {
              try {
                await ref.read(tierListsProvider.notifier).save(document);
              } on Object {
                if (context.mounted) {
                  _showMessage(context, l10n.tierListSaveError);
                }
              }
            },
          ),
        ),
      );
      return true;
    } on Object {
      if (context.mounted) _showMessage(context, l10n.tierListSaveError);
      return false;
    }
  }

  Future<void> _chooseExport(
    BuildContext context,
    WidgetRef ref,
    TierListDocument document,
  ) async {
    final l10n = AppLocalizations.of(context);
    final share = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.share),
              title: Text(l10n.shareFile),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.save_alt),
              title: Text(l10n.saveFile),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    if (share == null || !context.mounted) return;
    await _export(context, ref, document, share: share);
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    TierListDocument document, {
    required bool share,
  }) async {
    try {
      if (share) {
        await ref.read(tierListExportServiceProvider).share(document);
      } else {
        await ref.read(tierListExportServiceProvider).saveToFile(document);
      }
    } on Object {
      if (context.mounted) {
        _showMessage(context, AppLocalizations.of(context).tierListSaveError);
      }
    }
  }

  void _open(BuildContext context, TierListDocument document) {
    if (selecting) {
      Navigator.of(context).pop(document);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TierListEditorScreen(document: document),
      ),
    );
  }

  Future<String?> _titleDialog(
    BuildContext context, {
    required String initialValue,
    required String title,
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) =>
          _TierListTitleDialog(title: title, initialValue: initialValue),
    );
    return result;
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _TierListsBody extends StatelessWidget {
  const _TierListsBody({
    required this.lists,
    required this.hasCorruptRecords,
    required this.selecting,
    required this.onCreate,
    required this.onImport,
    required this.onOpen,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
    required this.onSwipeDelete,
    required this.onExport,
  });

  final List<TierListDocument> lists;
  final bool hasCorruptRecords;
  final bool selecting;
  final VoidCallback onCreate;
  final VoidCallback onImport;
  final ValueChanged<TierListDocument> onOpen;
  final ValueChanged<TierListDocument> onRename;
  final ValueChanged<TierListDocument> onDuplicate;
  final ValueChanged<TierListDocument> onDelete;
  final Future<bool> Function(TierListDocument) onSwipeDelete;
  final ValueChanged<TierListDocument> onExport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (lists.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.view_list,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.tierListLibraryEmptyTitle,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(l10n.tierListLibraryEmptyHint, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add),
                label: Text(l10n.createTierList),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.upload_file),
                label: Text(l10n.importTierList),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (hasCorruptRecords)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.partialSchedulesLoad,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: onImport,
              icon: const Icon(Icons.upload_file),
              label: Text(l10n.importTierList),
            ),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: Text(l10n.createTierList),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final document in lists)
          Dismissible(
            key: ValueKey(document.id),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) => onSwipeDelete(document),
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              color: Theme.of(context).colorScheme.error,
              child: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.onError,
              ),
            ),
            child: _TierListCard(
              document: document,
              selecting: selecting,
              onOpen: () => onOpen(document),
              onRename: () => onRename(document),
              onDuplicate: () => onDuplicate(document),
              onDelete: () => onDelete(document),
              onExport: () => onExport(document),
            ),
          ),
      ],
    );
  }
}

class _TierListCard extends StatelessWidget {
  const _TierListCard({
    required this.document,
    required this.selecting,
    required this.onOpen,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
    required this.onExport,
  });

  final TierListDocument document;
  final bool selecting;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      document.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (!selecting)
                    PopupMenuButton<_TierListAction>(
                      tooltip: l10n.moreOptions,
                      onSelected: (action) {
                        switch (action) {
                          case _TierListAction.open:
                            onOpen();
                          case _TierListAction.rename:
                            onRename();
                          case _TierListAction.duplicate:
                            onDuplicate();
                          case _TierListAction.export:
                            onExport();
                          case _TierListAction.delete:
                            onDelete();
                        }
                      },
                      itemBuilder: (context) => [
                        _menuItem(_TierListAction.open, l10n.openTierList),
                        _menuItem(_TierListAction.rename, l10n.renameTierList),
                        _menuItem(
                          _TierListAction.duplicate,
                          l10n.duplicateTierList,
                        ),
                        _menuItem(_TierListAction.export, l10n.exportTierList),
                        _menuItem(_TierListAction.delete, l10n.deleteTierList),
                      ],
                    ),
                ],
              ),
              Text(
                l10n.tierListStats(
                  document.totalItemCount,
                  document.tiers.length,
                ),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '${l10n.saved}: ${document.updatedAt.toLocal().toString().substring(0, 10)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      for (final tier in document.tiers)
                        Expanded(
                          child: ColoredBox(color: _parseColor(tier.colorHex)),
                        ),
                      if (document.tiers.isEmpty)
                        Expanded(
                          child: ColoredBox(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<_TierListAction> _menuItem(
    _TierListAction value,
    String title,
  ) => PopupMenuItem(value: value, child: Text(title));

  Color _parseColor(String hex) {
    final normalized = hex.replaceFirst('#', '');
    final value = int.tryParse(normalized, radix: 16) ?? 0x808080;
    return Color(0xFF000000 | value);
  }
}

enum _TierListAction { open, rename, duplicate, export, delete }

class _CreateTierListResult {
  const _CreateTierListResult(this.title, this.template);

  final String title;
  final TierListTemplate template;
}

class _CreateTierListDialog extends StatefulWidget {
  const _CreateTierListDialog();

  @override
  State<_CreateTierListDialog> createState() => _CreateTierListDialogState();
}

class _CreateTierListDialogState extends State<_CreateTierListDialog> {
  final _controller = TextEditingController();
  TierListTemplate _template = TierListTemplate.fiveTiers;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.createTierList),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('new_tier_list_title'),
              controller: _controller,
              autofocus: true,
              maxLength: 40,
              decoration: InputDecoration(labelText: l10n.tierListName),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(l10n.tierListTemplate),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                _template == TierListTemplate.fiveTiers
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: Text(l10n.fiveTierTemplate),
              onTap: () =>
                  setState(() => _template = TierListTemplate.fiveTiers),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                _template == TierListTemplate.empty
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: Text(l10n.emptyTierTemplate),
              onTap: () => setState(() => _template = TierListTemplate.empty),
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
          onPressed: () {
            final title = _controller.text.trim();
            if (title.isNotEmpty && title.runes.length <= 40) {
              Navigator.pop(context, _CreateTierListResult(title, _template));
            }
          },
          child: Text(l10n.create),
        ),
      ],
    );
  }
}

class _TierListTitleDialog extends StatefulWidget {
  const _TierListTitleDialog({required this.title, required this.initialValue});

  final String title;
  final String initialValue;

  @override
  State<_TierListTitleDialog> createState() => _TierListTitleDialogState();
}

class _TierListTitleDialogState extends State<_TierListTitleDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        maxLength: 40,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.tierListName),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.isNotEmpty && value.runes.length <= 40) {
              Navigator.pop(context, value);
            }
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: onRetry,
          child: Text(AppLocalizations.of(context).retry),
        ),
      ],
    ),
  );
}
