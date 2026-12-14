import 'package:flutter/material.dart';

import '../core/utils/color_utils.dart';
import '../l10n/app_localizations.dart';
import '../models/tier_list_document.dart';
import 'auto_fit_text.dart';

class TierListBoard extends StatelessWidget {
  const TierListBoard({
    super.key,
    required this.document,
    required this.controller,
    required this.scrollAreaKey,
    required this.onTierTap,
    required this.onItemTap,
    required this.onMoveItem,
    required this.onAddTier,
    required this.onExport,
    required this.onDragMove,
    required this.onDragEnd,
  });

  final TierListDocument document;
  final ScrollController controller;
  final GlobalKey scrollAreaKey;
  final ValueChanged<TierDefinition> onTierTap;
  final ValueChanged<String> onItemTap;
  final void Function(String itemId, {String? targetTierId, int? targetIndex})
  onMoveItem;
  final VoidCallback onAddTier;
  final VoidCallback onExport;
  final ValueChanged<Offset> onDragMove;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final columns = (document.view['columns'] as num?)?.toInt() ?? 5;
    final tileGap = _readGap(document.view['tileGap']);
    final tierGap = _readGap(document.view['tierGap']);
    const defaultBackground = Color(0xFF131518);
    final rawBackground = document.view['bg'];
    final background = rawBackground is String
        ? parseHexColor(rawBackground, fallback: defaultBackground)
        : defaultBackground;
    return Container(
      color: background,
      child: SingleChildScrollView(
        key: scrollAreaKey,
        controller: controller,
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            for (final tier in document.tiers)
              _TierRow(
                key: ValueKey('tier_row_${tier.id}'),
                tier: tier,
                document: document,
                columns: columns,
                tileGap: tileGap,
                tierGap: tierGap,
                onTap: () => onTierTap(tier),
                onItemTap: onItemTap,
                onMoveItem: onMoveItem,
                onDragMove: onDragMove,
                onDragEnd: onDragEnd,
              ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onAddTier,
                icon: const Icon(Icons.add),
                label: Text(AppLocalizations.of(context).addTier),
              ),
            ),
            const SizedBox(height: 8),
            _UnrankedPool(
              document: document,
              columns: columns,
              tileGap: tileGap,
              onItemTap: onItemTap,
              onMoveItem: onMoveItem,
              onExport: onExport,
              onDragMove: onDragMove,
              onDragEnd: onDragEnd,
            ),
          ],
        ),
      ),
    );
  }

  double _readGap(Object? value) =>
      value is num ? value.toDouble().clamp(0, 12) : 0;
}

class _TierRow extends StatelessWidget {
  const _TierRow({
    super.key,
    required this.tier,
    required this.document,
    required this.columns,
    required this.tileGap,
    required this.tierGap,
    required this.onTap,
    required this.onItemTap,
    required this.onMoveItem,
    required this.onDragMove,
    required this.onDragEnd,
  });

  final TierDefinition tier;
  final TierListDocument document;
  final int columns;
  final double tileGap;
  final double tierGap;
  final VoidCallback onTap;
  final ValueChanged<String> onItemTap;
  final void Function(String itemId, {String? targetTierId, int? targetIndex})
  onMoveItem;
  final ValueChanged<Offset> onDragMove;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final background = parseHexColor(tier.colorHex);
    final height = tier.height.clamp(48, 160).toDouble();
    return Padding(
      padding: EdgeInsets.only(bottom: tierGap),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cellWidth =
              (constraints.maxWidth - columns * tileGap) / (columns + 1);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: cellWidth,
                height: height,
                child: Material(
                  color: background,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: SizedBox(
                        width: cellWidth - 8,
                        height: height - 4,
                        child: AutoFitText(
                          text: tier.label,
                          style: TextStyle(
                            color: contrastColor(background),
                            fontWeight: FontWeight.bold,
                          ),
                          baseFontSize: 24,
                          minimumFontSize: 8,
                          maxLines: 3,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: tileGap),
              Expanded(
                child: DragTarget<String>(
                  onWillAcceptWithDetails: (details) =>
                      !tier.itemIds.contains(details.data),
                  onMove: (details) => onDragMove(details.offset),
                  onAcceptWithDetails: (details) => onMoveItem(
                    details.data,
                    targetTierId: tier.id,
                    targetIndex: tier.itemIds.length,
                  ),
                  builder: (context, candidates, rejected) => DecoratedBox(
                    decoration: BoxDecoration(
                      color: candidates.isEmpty
                          ? Colors.transparent
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: height),
                      child: Wrap(
                        spacing: tileGap,
                        runSpacing: tileGap,
                        children: [
                          for (
                            var index = 0;
                            index < tier.itemIds.length;
                            index++
                          )
                            _TierItemCell(
                              key: ValueKey('tier_item_${tier.itemIds[index]}'),
                              id: tier.itemIds[index],
                              item: document.items[tier.itemIds[index]],
                              width: cellWidth,
                              height: height,
                              onTap: onItemTap,
                              onMoveItem: onMoveItem,
                              tierId: tier.id,
                              index: index,
                              onDragMove: onDragMove,
                              onDragEnd: onDragEnd,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _UnrankedPool extends StatelessWidget {
  const _UnrankedPool({
    required this.document,
    required this.columns,
    required this.tileGap,
    required this.onItemTap,
    required this.onMoveItem,
    required this.onExport,
    required this.onDragMove,
    required this.onDragEnd,
  });

  final TierListDocument document;
  final int columns;
  final double tileGap;
  final ValueChanged<String> onItemTap;
  final void Function(String itemId, {String? targetTierId, int? targetIndex})
  onMoveItem;
  final VoidCallback onExport;
  final ValueChanged<Offset> onDragMove;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) =>
          !document.pool.contains(details.data),
      onMove: (details) => onDragMove(details.offset),
      onAcceptWithDetails: (details) =>
          onMoveItem(details.data, targetTierId: null),
      builder: (context, candidates, rejected) => DecoratedBox(
        decoration: BoxDecoration(
          color: candidates.isEmpty
              ? const Color(0xFF1C1F23)
              : Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ExpansionTile(
          key: const ValueKey('tier_list_pool_header'),
          initiallyExpanded: true,
          collapsedIconColor: Colors.white,
          iconColor: Colors.white,
          title: Text(
            '${l10n.unranked} · ${document.pool.length}',
            style: const TextStyle(color: Colors.white),
          ),
          childrenPadding: const EdgeInsets.all(8),
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final cellWidth =
                    (constraints.maxWidth - columns * tileGap) / (columns + 1);
                return Wrap(
                  spacing: tileGap,
                  runSpacing: tileGap,
                  children: [
                    for (var index = 0; index < document.pool.length; index++)
                      _PoolItemCell(
                        key: ValueKey('pool_item_${document.pool[index]}'),
                        id: document.pool[index],
                        item: document.items[document.pool[index]],
                        width: cellWidth,
                        onTap: onItemTap,
                        onMoveItem: onMoveItem,
                        index: index,
                        onDragMove: onDragMove,
                        onDragEnd: onDragEnd,
                      ),
                  ],
                );
              },
            ),
            TextButton.icon(
              onPressed: onExport,
              icon: const Icon(Icons.ios_share, color: Colors.white),
              label: Text(
                l10n.exportTierList,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TierItemCell extends StatelessWidget {
  const _TierItemCell({
    super.key,
    required this.id,
    required this.item,
    required this.width,
    required this.height,
    required this.onTap,
    required this.onMoveItem,
    required this.tierId,
    required this.index,
    required this.onDragMove,
    required this.onDragEnd,
  });

  final String id;
  final TierItem? item;
  final double width;
  final double height;
  final ValueChanged<String> onTap;
  final void Function(String itemId, {String? targetTierId, int? targetIndex})
  onMoveItem;
  final String tierId;
  final int index;
  final ValueChanged<Offset> onDragMove;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) => _DraggableItemCell(
    id: id,
    item: item,
    width: width,
    height: height,
    onTap: onTap,
    onMoveItem: onMoveItem,
    targetTierId: tierId,
    index: index,
    onDragMove: onDragMove,
    onDragEnd: onDragEnd,
  );
}

class _PoolItemCell extends StatelessWidget {
  const _PoolItemCell({
    super.key,
    required this.id,
    required this.item,
    required this.width,
    required this.onTap,
    required this.onMoveItem,
    required this.index,
    required this.onDragMove,
    required this.onDragEnd,
  });

  final String id;
  final TierItem? item;
  final double width;
  final ValueChanged<String> onTap;
  final void Function(String itemId, {String? targetTierId, int? targetIndex})
  onMoveItem;
  final int index;
  final ValueChanged<Offset> onDragMove;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) => _DraggableItemCell(
    id: id,
    item: item,
    width: width,
    height: 64,
    onTap: onTap,
    onMoveItem: onMoveItem,
    targetTierId: null,
    index: index,
    onDragMove: onDragMove,
    onDragEnd: onDragEnd,
  );
}

class _DraggableItemCell extends StatelessWidget {
  const _DraggableItemCell({
    required this.id,
    required this.item,
    required this.width,
    required this.height,
    required this.onTap,
    required this.onMoveItem,
    required this.targetTierId,
    required this.index,
    required this.onDragMove,
    required this.onDragEnd,
  });

  final String id;
  final TierItem? item;
  final double width;
  final double height;
  final ValueChanged<String> onTap;
  final void Function(String itemId, {String? targetTierId, int? targetIndex})
  onMoveItem;
  final String? targetTierId;
  final int index;
  final ValueChanged<Offset> onDragMove;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    if (item == null) return const SizedBox.shrink();
    Widget tile(double opacity) => Opacity(
      opacity: opacity,
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF24282D),
          border: Border.all(color: Colors.white24, width: 0.5),
        ),
        child: SizedBox(
          width: width - 8,
          height: height - 4,
          child: AutoFitText(
            text: item!.text,
            textKey: ValueKey('tier_item_text_$id'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
            baseFontSize: 16,
            minimumFontSize: 6,
            maxLines: 4,
          ),
        ),
      ),
    );

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != id,
      onMove: (details) => onDragMove(details.offset),
      onAcceptWithDetails: (details) => onMoveItem(
        details.data,
        targetTierId: targetTierId,
        targetIndex: index,
      ),
      builder: (context, candidates, rejected) => Tooltip(
        message: item!.text,
        triggerMode: TooltipTriggerMode.longPress,
        child: LongPressDraggable<String>(
          data: id,
          onDragEnd: (_) => onDragEnd(),
          feedback: Material(color: Colors.transparent, child: tile(0.9)),
          childWhenDragging: tile(0.28),
          child: InkWell(
            onTap: () => onTap(id),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: candidates.isEmpty
                    ? null
                    : Border.all(color: Colors.lightBlueAccent, width: 2),
              ),
              child: tile(1),
            ),
          ),
        ),
      ),
    );
  }
}
