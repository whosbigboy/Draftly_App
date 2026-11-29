import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/saved_schedule.dart';
import '../services/saved_schedule_repository.dart';

class SavedSchedulesSnapshot {
  const SavedSchedulesSnapshot({
    required this.schedules,
    required this.hasCorruptRecords,
    required this.hasNewerSchema,
  });

  final List<SavedSchedule> schedules;
  final bool hasCorruptRecords;
  final bool hasNewerSchema;
}

final savedScheduleRepositoryProvider = Provider<SavedScheduleRepository>(
  (ref) => SharedPreferencesSavedScheduleRepository(),
);

final savedSchedulesProvider =
    AsyncNotifierProvider<SavedSchedulesNotifier, SavedSchedulesSnapshot>(
      SavedSchedulesNotifier.new,
    );

class SavedSchedulesNotifier extends AsyncNotifier<SavedSchedulesSnapshot> {
  @override
  Future<SavedSchedulesSnapshot> build() async {
    return _loadSnapshot();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadSnapshot);
  }

  Future<SavedSchedule> save(SavedSchedule schedule) async {
    final saved = await ref
        .read(savedScheduleRepositoryProvider)
        .save(schedule);
    state = AsyncData(await _loadSnapshot());
    return saved;
  }

  Future<SavedSchedule> rename(String id, String name) async {
    final saved = await ref
        .read(savedScheduleRepositoryProvider)
        .rename(id, name);
    state = AsyncData(await _loadSnapshot());
    return saved;
  }

  Future<void> delete(String id) async {
    await ref.read(savedScheduleRepositoryProvider).delete(id);
    state = AsyncData(await _loadSnapshot());
  }

  Future<SavedSchedulesSnapshot> _loadSnapshot() async {
    final repository = ref.read(savedScheduleRepositoryProvider);
    final schedules = await repository.list();
    return SavedSchedulesSnapshot(
      schedules: schedules,
      hasCorruptRecords: repository.hasCorruptRecords,
      hasNewerSchema: repository.hasNewerSchema,
    );
  }
}
