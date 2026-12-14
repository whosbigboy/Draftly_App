import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/color_utils.dart';
import '../l10n/app_localizations.dart';
import '../models/tier_list_document.dart';
import '../services/tier_list_operations.dart';
import '../services/tier_list_repository.dart';
import '../state/tier_lists_provider.dart';
import '../widgets/tier_list_board.dart';

class TierListEditorScreen extends ConsumerStatefulWidget {
  const TierListEditorScreen({super.key, required this.document});

  final TierListDocument document;

  @override
  ConsumerState<TierListEditorScreen> createState() =>
      _TierListEditorScreenState();
}

class _TierListEditorScreenState extends ConsumerState<TierListEditorScreen>
    with WidgetsBindingObserver {
  late TierListEditorHistory _history;
  final _operations = TierListOperations();
  final _scrollController = ScrollController();
  final _scrollAreaKey = GlobalKey();
  Timer? _saveDebounce;
  Timer? _autoScrollTimer;
  bool _saved = true;
  bool _saving = false;
  bool _saveAgain = false;
  bool _leaving = false;
  bool _allowPop = false;
  Completer<void>? _saveWaiter;

  TierListDocument get _document => _history.document;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _history = TierListEditorHistory(document: widget.document);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveDebounce?.cancel();
    _autoScrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_saveDebounce?.isActive ?? false) {
        unawaited(_saveNow());
      }
    }
  }

  void _apply(TierListDocument next) {
    if (identical(next, _document)) return;
    setState(() {
      _history = _history.record(next);
      _saved = false;
    });
    _queueSave();
  }

  void _queueSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 500), _saveNow);
  }

  Future<void> _saveNow() async {
    _saveDebounce?.cancel();
    if (_saving) {
      _saveAgain = true;
      await _saveWaiter?.future;
      return;
    }
    _saving = true;
    final waiter = Completer<void>();
    _saveWaiter = waiter;
    try {
      do {
        _saveAgain = false;
        final snapshot = _document;
        try {
          final saved = await ref
              .read(tierListsProvider.notifier)
              .save(snapshot);
          if (!mounted) break;
          if (identical(_document, snapshot)) {
            setState(() {
              _history = TierListEditorHistory(
                document: saved,
                undoStack: _history.undoStack,
                redoStack: _history.redoStack,
              );
              _saved = true;
            });
          } else {
            _saveAgain = true;
          }
        } on Object {
          if (mounted) {
            setState(() => _saved = false);
            _showMessage(AppLocalizations.of(context).tierListSaveError);
          }
        }
      } while (_saveAgain && mounted);
    } finally {
      _saving = false;
      _saveWaiter = null;
      waiter.complete();
    }
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    await _saveNow();
    if (!mounted) return;
    if (!_saved) {
      final l10n = AppLocalizations.of(context);
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.tierListSaveError),
          content: Text(l10n.leaveWithoutSavingMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.leaveWithoutSaving),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) {
        _leaving = false;
        return;
      }
    }
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.of(context).pop();
  }

  void _undo() {
    if (!_history.canUndo) return;
    setState(() {
      _history = _history.undo();
      _saved = false;
    });
    _queueSave();
  }

  void _redo() {
    if (!_history.canRedo) return;
    setState(() {
      _history = _history.redo();
      _saved = false;
    });
    _queueSave();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope<void>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: l10n.close,
            onPressed: _leave,
            icon: const Icon(Icons.arrow_back),
          ),
          title: InkWell(
            onTap: _renameTitle,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _document.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    _saved ? l10n.savedIndicator : l10n.savingIndicator,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            IconButton(
              tooltip: l10n.undo,
              onPressed: _history.canUndo ? _undo : null,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              tooltip: l10n.redoAction,
              onPressed: _history.canRedo ? _redo : null,
              icon: const Icon(Icons.redo),
            ),
            IconButton(
              tooltip: l10n.exportTierList,
              onPressed: _chooseExport,
              icon: const Icon(Icons.ios_share),
            ),
            PopupMenuButton<_EditorAction>(
              tooltip: l10n.moreOptions,
              onSelected: _handleEditorAction,
              itemBuilder: (context) => [
                _editorMenuItem(_EditorAction.rename, l10n.renameTierList),
                _editorMenuItem(
                  _EditorAction.duplicate,
                  l10n.duplicateTierList,
                ),
                _editorMenuItem(_EditorAction.columns, l10n.gridColumns),
                _editorMenuItem(_EditorAction.delete, l10n.deleteTierList),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: TierListBoard(
                document: _document,
                controller: _scrollController,
                scrollAreaKey: _scrollAreaKey,
                onTierTap: _manageTier,
                onItemTap: _manageItem,
                onMoveItem: (id, {targetTierId, targetIndex}) {
                  _apply(
                    _operations.moveItem(
                      _document,
                      id,
                      targetTierId: targetTierId,
                      targetIndex: targetIndex,
                    ),
                  );
                },
                onAddTier: () => _editTier(),
                onExport: _chooseExport,
                onDragMove: _autoScroll,
                onDragEnd: _stopAutoScroll,
              ),
            ),
            _EditorActions(
              placed: _document.rankedItemCount,
              total: _document.totalItemCount,
              onAddItems: _addItems,
              onColumns: _chooseColumns,
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<_EditorAction> _editorMenuItem(
    _EditorAction action,
    String title,
  ) => PopupMenuItem(value: action, child: Text(title));

  Future<void> _handleEditorAction(_EditorAction action) async {
    switch (action) {
      case _EditorAction.rename:
        await _renameTitle();
      case _EditorAction.duplicate:
        try {
          await ref.read(tierListsProvider.notifier).duplicate(_document.id);
          if (mounted) {
            _showMessage(AppLocalizations.of(context).tierListCopied);
          }
        } on TierListLimitException {
          if (mounted) {
            _showMessage(AppLocalizations.of(context).tierListLimitReached);
          }
        } on Object {
          if (mounted) {
            _showMessage(AppLocalizations.of(context).tierListSaveError);
          }
        }
      case _EditorAction.columns:
        await _chooseColumns();
      case _EditorAction.delete:
        await _deleteList();
    }
  }

  Future<void> _renameTitle() async {
    final l10n = AppLocalizations.of(context);
    final value = await _showTextDialog(
      title: l10n.renameTierList,
      label: l10n.tierListTitle,
      initialValue: _document.title,
      maxLength: 40,
      actionLabel: l10n.save,
    );
    if (value == null || !mounted) return;
    try {
      _apply(_operations.rename(_document, value));
    } on TierListValidationException {
      _showMessage(l10n.invalidTierData);
    }
  }

  Future<void> _deleteList() async {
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
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(tierListsProvider.notifier).delete(_document.id);
      if (mounted) {
        setState(() => _allowPop = true);
        await WidgetsBinding.instance.endOfFrame;
        if (mounted) Navigator.of(context).pop();
      }
    } on Object {
      if (mounted) _showMessage(l10n.tierListSaveError);
    }
  }

  Future<void> _chooseColumns() async {
    final l10n = AppLocalizations.of(context);
    final current = (_document.view['columns'] as num?)?.toInt() ?? 5;
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.gridColumns),
        children: [
          for (var columns = 3; columns <= 8; columns++)
            ListTile(
              title: Text('$columns'),
              trailing: current == columns ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, columns),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    try {
      _apply(_operations.setColumns(_document, selected));
    } on TierListValidationException {
      _showMessage(l10n.invalidTierData);
    }
  }

  Future<void> _editTier([TierDefinition? tier, int? insertAt]) async {
    final result = await showDialog<_TierDialogResult>(
      context: context,
      builder: (context) => _TierDialog(tier: tier),
    );
    if (result == null || !mounted) return;
    try {
      final updated = tier == null
          ? _operations.addTier(
              _document,
              label: result.label,
              colorHex: result.colorHex,
              index: insertAt,
            )
          : _operations.updateTier(
              _document,
              tier.id,
              label: result.label,
              colorHex: result.colorHex,
            );
      _apply(updated);
    } on TierListValidationException catch (error) {
      _showOperationError(error);
    }
  }

  Future<void> _manageTier(TierDefinition tier) async {
    final l10n = AppLocalizations.of(context);
    final action = await showModalBottomSheet<_TierAction>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            _actionTile(
              context: context,
              icon: Icons.edit,
              title: l10n.editTier,
              value: _TierAction.edit,
            ),
            _actionTile(
              context: context,
              icon: Icons.vertical_align_top,
              title: l10n.insertTierAbove,
              value: _TierAction.insertAbove,
            ),
            _actionTile(
              context: context,
              icon: Icons.vertical_align_bottom,
              title: l10n.insertTierBelow,
              value: _TierAction.insertBelow,
            ),
            _actionTile(
              context: context,
              icon: Icons.arrow_upward,
              title: l10n.moveTierUp,
              value: _TierAction.moveUp,
            ),
            _actionTile(
              context: context,
              icon: Icons.arrow_downward,
              title: l10n.moveTierDown,
              value: _TierAction.moveDown,
            ),
            _actionTile(
              context: context,
              icon: Icons.cleaning_services_outlined,
              title: l10n.clearTier,
              value: _TierAction.clear,
            ),
            _actionTile(
              context: context,
              icon: Icons.delete_outline,
              title: l10n.deleteTier,
              value: _TierAction.delete,
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    final index = _document.tiers.indexWhere((item) => item.id == tier.id);
    switch (action) {
      case _TierAction.edit:
        await _editTier(tier);
      case _TierAction.insertAbove:
        await _editTier(null, index);
      case _TierAction.insertBelow:
        await _editTier(null, index + 1);
      case _TierAction.moveUp:
        _moveTier(tier, index - 1);
      case _TierAction.moveDown:
        _moveTier(tier, index + 1);
      case _TierAction.clear:
        _apply(_operations.clearTier(_document, tier.id));
      case _TierAction.delete:
        await _confirmDeleteTier(tier);
    }
  }

  void _moveTier(TierDefinition tier, int index) {
    if (index < 0 || index >= _document.tiers.length) return;
    _apply(_operations.moveTier(_document, tier.id, index));
  }

  Future<void> _confirmDeleteTier(TierDefinition tier) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.confirmDeleteTierTitle),
        content: Text(l10n.confirmDeleteTierMessage),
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
    if (confirmed == true && mounted) {
      _apply(_operations.deleteTier(_document, tier.id));
    }
  }

  Future<void> _addItems() async {
    final l10n = AppLocalizations.of(context);
    final value = await _showTextDialog(
      title: l10n.addItemsTitle,
      hintText: l10n.addItemsHint,
      helperText: l10n.duplicateItemsAllowed,
      minLines: 3,
      maxLines: 8,
      actionLabel: l10n.addItems,
      inputKey: const ValueKey('tier_list_new_items'),
    );
    if (value == null || !mounted) return;
    try {
      _apply(_operations.addItems(_document, value));
    } on TierListValidationException catch (error) {
      _showOperationError(error);
    }
  }

  Future<void> _manageItem(String id) async {
    final item = _document.items[id];
    if (item == null) return;
    final l10n = AppLocalizations.of(context);
    final action = await showModalBottomSheet<_ItemAction>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                item.text,
                style: Theme.of(context).textTheme.titleMedium,
                softWrap: true,
              ),
            ),
            _actionTile(
              context: context,
              icon: Icons.edit,
              title: l10n.editItem,
              value: _ItemAction.edit,
            ),
            _actionTile(
              context: context,
              icon: Icons.drive_file_move_outline,
              title: l10n.moveItemToTier,
              value: _ItemAction.move,
            ),
            _actionTile(
              context: context,
              icon: Icons.delete_outline,
              title: l10n.deleteItem,
              value: _ItemAction.delete,
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _ItemAction.edit:
        await _editItem(id, item.text);
      case _ItemAction.move:
        await _moveItemDialog(id);
      case _ItemAction.delete:
        await _confirmDeleteItem(id, item.text);
    }
  }

  Future<void> _editItem(String id, String initialText) async {
    final l10n = AppLocalizations.of(context);
    final value = await _showTextDialog(
      title: l10n.editItem,
      initialValue: initialText,
      maxLength: 30,
      actionLabel: l10n.save,
    );
    if (value == null || !mounted) return;
    try {
      _apply(_operations.editItem(_document, id, value));
    } on TierListValidationException catch (error) {
      _showOperationError(error);
    }
  }

  Future<void> _moveItemDialog(String id) async {
    final l10n = AppLocalizations.of(context);
    final targetId = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final tier in _document.tiers)
              ListTile(
                title: Text(tier.label),
                leading: CircleAvatar(
                  backgroundColor: parseHexColor(tier.colorHex),
                ),
                onTap: () => Navigator.pop(context, tier.id),
              ),
            ListTile(
              title: Text(l10n.unranked),
              leading: const Icon(Icons.inbox_outlined),
              onTap: () => Navigator.pop(context, ''),
            ),
          ],
        ),
      ),
    );
    if (targetId == null || !mounted) return;
    _apply(
      _operations.moveItem(
        _document,
        id,
        targetTierId: targetId.isEmpty ? null : targetId,
      ),
    );
  }

  Future<void> _confirmDeleteItem(String id, String name) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.confirmDeleteItemTitle),
        content: Text(name),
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
    if (confirmed == true && mounted) {
      _apply(_operations.deleteItem(_document, id));
    }
  }

  Future<void> _chooseExport() async {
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
    if (share == null || !mounted) return;
    try {
      if (share) {
        await ref.read(tierListExportServiceProvider).share(_document);
      } else {
        await ref.read(tierListExportServiceProvider).saveToFile(_document);
      }
    } on Object {
      if (mounted) _showMessage(l10n.tierListSaveError);
    }
  }

  Future<String?> _showTextDialog({
    required String title,
    required String actionLabel,
    String? label,
    String? hintText,
    String? helperText,
    String initialValue = '',
    int? maxLength,
    int minLines = 1,
    int maxLines = 1,
    Key? inputKey,
  }) => showDialog<String>(
    context: context,
    builder: (context) => _EditorTextDialog(
      title: title,
      actionLabel: actionLabel,
      label: label,
      hintText: hintText,
      helperText: helperText,
      initialValue: initialValue,
      maxLength: maxLength,
      minLines: minLines,
      maxLines: maxLines,
      inputKey: inputKey,
    ),
  );

  Future<void> _autoScroll(Offset pointer) async {
    final renderObject = _scrollAreaKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !_scrollController.hasClients) return;
    final top = renderObject.localToGlobal(Offset.zero).dy;
    final bottom = top + renderObject.size.height;
    final delta = pointer.dy < top + 56
        ? -8.0
        : pointer.dy > bottom - 56
        ? 8.0
        : 0.0;
    if (delta == 0) {
      _autoScrollTimer?.cancel();
      _autoScrollTimer = null;
      return;
    }
    if (_autoScrollTimer?.isActive ?? false) return;
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 24), (_) {
      if (!_scrollController.hasClients) return;
      final next = (_scrollController.offset + delta).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      _scrollController.jumpTo(next);
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
  }

  void _showOperationError(TierListValidationException error) {
    final l10n = AppLocalizations.of(context);
    final message = switch (error.message) {
      'Tier limit reached.' => l10n.tierLimitReached,
      'Item limit reached.' => l10n.itemLimitReached,
      _ => l10n.invalidTierData,
    };
    _showMessage(message);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _actionTile<T>({
    required BuildContext context,
    required IconData icon,
    required String title,
    required T value,
  }) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    onTap: () => Navigator.pop(context, value),
  );
}

class _EditorActions extends StatelessWidget {
  const _EditorActions({
    required this.placed,
    required this.total,
    required this.onAddItems,
    required this.onColumns,
  });

  final int placed;
  final int total;
  final VoidCallback onAddItems;
  final VoidCallback onColumns;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Material(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onAddItems,
                  icon: const Icon(Icons.add),
                  label: Text(
                    l10n.addItems,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  l10n.tierListPlacedCount(placed, total),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              IconButton(
                tooltip: l10n.gridColumns,
                onPressed: onColumns,
                icon: const Icon(Icons.grid_view),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TierDialogResult {
  const _TierDialogResult(this.label, this.colorHex);

  final String label;
  final String colorHex;
}

class _TierDialog extends StatefulWidget {
  const _TierDialog({this.tier});

  final TierDefinition? tier;

  @override
  State<_TierDialog> createState() => _TierDialogState();
}

class _TierDialogState extends State<_TierDialog> {
  late final TextEditingController _labelController;
  late final TextEditingController _colorController;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.tier?.label ?? '');
    _colorController = TextEditingController(
      text: widget.tier?.colorHex ?? TierListOperations.defaultTierColors.first,
    );
  }

  @override
  void dispose() {
    _labelController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selectedColor = _readColor(_colorController.text);
    return AlertDialog(
      title: Text(widget.tier == null ? l10n.addTier : l10n.editTier),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _labelController,
              maxLength: 24,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.tierName),
            ),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: Text(l10n.tierColor)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final color in TierListOperations.defaultTierColors)
                  Semantics(
                    button: true,
                    label: color,
                    child: InkWell(
                      onTap: () {
                        _colorController.text = color;
                        setState(() {});
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _readColor(color),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color:
                                    color == _colorController.text.toUpperCase()
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _colorController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'HEX',
                prefixIcon: Icon(Icons.circle, color: selectedColor),
              ),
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
            final label = _labelController.text.trim();
            final color = _colorController.text.trim().toUpperCase();
            if (label.isEmpty ||
                label.runes.length > 24 ||
                !RegExp(r'^#[0-9A-F]{6}$').hasMatch(color)) {
              return;
            }
            Navigator.pop(context, _TierDialogResult(label, color));
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }

  Color _readColor(String value) {
    final hex = value.replaceFirst('#', '');
    final parsed = int.tryParse(hex, radix: 16);
    return parsed == null ? Colors.grey : Color(0xFF000000 | parsed);
  }
}

class _EditorTextDialog extends StatefulWidget {
  const _EditorTextDialog({
    required this.title,
    required this.actionLabel,
    required this.initialValue,
    required this.minLines,
    required this.maxLines,
    this.label,
    this.hintText,
    this.helperText,
    this.maxLength,
    this.inputKey,
  });

  final String title;
  final String actionLabel;
  final String initialValue;
  final String? label;
  final String? hintText;
  final String? helperText;
  final int? maxLength;
  final int minLines;
  final int maxLines;
  final Key? inputKey;

  @override
  State<_EditorTextDialog> createState() => _EditorTextDialogState();
}

class _EditorTextDialogState extends State<_EditorTextDialog> {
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
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: TextField(
            key: widget.inputKey,
            controller: _controller,
            minLines: widget.minLines,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: widget.hintText,
              helperText: widget.helperText,
              alignLabelWithHint: true,
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}

enum _EditorAction { rename, duplicate, columns, delete }

enum _TierAction {
  edit,
  insertAbove,
  insertBelow,
  moveUp,
  moveDown,
  clear,
  delete,
}

enum _ItemAction { edit, move, delete }
