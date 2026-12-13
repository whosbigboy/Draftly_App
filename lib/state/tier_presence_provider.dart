import 'package:flutter_riverpod/flutter_riverpod.dart';

final tierPresenceProvider =
    NotifierProvider<TierPresenceController, Set<String>>(
      TierPresenceController.new,
    );

class TierPresenceController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void setPresentPlayers(Iterable<String> playerIds) {
    state = Set.unmodifiable(playerIds);
  }

  void toggle(String playerId) {
    final next = Set<String>.of(state);
    if (!next.add(playerId)) next.remove(playerId);
    state = Set.unmodifiable(next);
  }

  void remove(String playerId) {
    if (!state.contains(playerId)) return;
    state = Set.unmodifiable(state.where((id) => id != playerId));
  }

  void add(String playerId) {
    if (state.contains(playerId)) return;
    state = Set.unmodifiable({...state, playerId});
  }
}
