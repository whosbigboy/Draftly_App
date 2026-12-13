import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/tier_list_document.dart';
import '../services/tier_list_export_service.dart';
import '../services/tier_list_import_service.dart';
import '../services/tier_list_operations.dart';
import '../services/tier_list_repository.dart';

class TierListsSnapshot {
  const TierListsSnapshot({
    required this.lists,
    required this.hasCorruptRecords,
    required this.hasNewerSchema,
  });

  final List<TierListDocument> lists;
  final bool hasCorruptRecords;
  final bool hasNewerSchema;
}

final tierListRepositoryProvider = Provider<TierListRepository>(
  (ref) => SharedPreferencesTierListRepository(),
);

final tierListExportServiceProvider = Provider<TierListExportService>(
  (ref) => const PlatformTierListExportService(),
);

final tierListImportServiceProvider = Provider<TierListImportService>(
  (ref) => const PlatformTierListImportService(),
);

final tierListsProvider =
    AsyncNotifierProvider<TierListsNotifier, TierListsSnapshot>(
      TierListsNotifier.new,
    );

class TierListsNotifier extends AsyncNotifier<TierListsSnapshot> {
  @override
  Future<TierListsSnapshot> build() => _loadSnapshot();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadSnapshot);
  }

  Future<TierListDocument> save(TierListDocument document) async {
    final saved = await ref.read(tierListRepositoryProvider).save(document);
    state = AsyncData(await _loadSnapshot());
    return saved;
  }

  Future<TierListDocument> create({
    required String title,
    required TierListTemplate template,
  }) async {
    final document = TierListOperations().create(
      title: title,
      template: template,
    );
    return save(document);
  }

  Future<TierListDocument> duplicate(String id, {String? title}) async {
    final duplicate = await ref
        .read(tierListRepositoryProvider)
        .duplicate(id, title: title);
    state = AsyncData(await _loadSnapshot());
    return duplicate;
  }

  Future<TierListDocument> rename(String id, String title) async {
    final renamed = await ref
        .read(tierListRepositoryProvider)
        .rename(id, title);
    state = AsyncData(await _loadSnapshot());
    return renamed;
  }

  Future<void> delete(String id) async {
    await ref.read(tierListRepositoryProvider).delete(id);
    state = AsyncData(await _loadSnapshot());
  }

  Future<TierListsSnapshot> _loadSnapshot() async {
    final repository = ref.read(tierListRepositoryProvider);
    final lists = await repository.list();
    return TierListsSnapshot(
      lists: lists,
      hasCorruptRecords: repository.hasCorruptRecords,
      hasNewerSchema: repository.hasNewerSchema,
    );
  }
}
