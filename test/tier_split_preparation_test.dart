import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/models/tier_list.dart';
import 'package:draftly_app/services/tier_list_operations.dart';
import 'package:draftly_app/services/tier_split_preparation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const preparation = TierSplitPreparation();
  final operations = TierListOperations(
    idFactory: (prefix) => '$prefix-${_id++}',
  );

  test('uses numeric weights when all tier labels are numeric', () {
    final document = operations.create(
      title: 'Numeric',
      template: TierListTemplate.fiveTiers,
    );
    final settings = preparation.defaultSettings(document.tiers);
    expect(settings.map((setting) => setting.weight), [1, 2, 3, 4, 5]);
    expect(settings.every((setting) => setting.participates), isTrue);
  });

  test('legacy team-list model preserves arbitrary tier positions', () {
    final list = TierList(
      tiers: {
        1: const [Player(name: 'Top', tier: 1)],
        7: const [Player(name: 'Custom', tier: 7)],
      },
      weights: {1: 5, 7: 11, 0: 2},
    );

    expect(list.tiers.keys, [1, 7]);
    expect(list.rankedPlayers.map((player) => player.name), ['Top', 'Custom']);
    expect(list.weights, {1: 5, 7: 11, 0: 2});
  });

  test('uses position for all text labels, top tier strongest', () {
    final document = operations.create(
      title: 'Text',
      template: TierListTemplate.empty,
    );
    var changed = document;
    for (final label in ['Gold', 'Silver', 'Bronze']) {
      changed = operations.addTier(changed, label: label);
    }

    final settings = preparation.defaultSettings(changed.tiers);
    expect(settings.map((setting) => setting.weight), [3, 2, 1]);
    expect(settings.every((setting) => setting.participates), isTrue);
    expect(preparation.flipWeights(settings).map((setting) => setting.weight), [
      1,
      2,
      3,
    ]);
  });

  test('excludes text tier and pool by default for mixed tiers', () {
    final document = operations.create(
      title: 'Mixed',
      template: TierListTemplate.fiveTiers,
    );
    final withText = operations.addTier(document, label: 'Cheerleaders');
    final withItems = operations.addItems(
      withText,
      'Numeric player\nText tier player\nPool player',
      ids: ['numeric', 'text', 'pool'],
    );
    final firstTier = withItems.tiers.first;
    var assigned = operations.moveItem(
      withItems,
      'numeric',
      targetTierId: firstTier.id,
    );
    assigned = operations.moveItem(
      assigned,
      'text',
      targetTierId: assigned.tiers.last.id,
    );

    final settings = preparation.defaultSettings(assigned.tiers);
    expect(settings.last.participates, isFalse);
    expect(settings.last.weight, 1);
    final result = preparation.prepare(
      document: assigned,
      tierSettings: settings,
      presentItemIds: {'numeric', 'text', 'pool'},
    );
    expect(result.players.map((player) => player.id), ['numeric']);
    expect(result.players.single.tier, 1);
    expect(result.weights[1], 1);
    expect(result.weights[6], 1);
    expect(result.weights[0], 0);

    final withPool = preparation.prepare(
      document: assigned,
      tierSettings: settings,
      presentItemIds: {'numeric', 'text', 'pool'},
      poolParticipates: true,
      poolWeight: 3,
    );
    expect(withPool.players.map((player) => player.id), ['numeric', 'pool']);
    expect(withPool.weights[0], 3);
  });
}

int _id = 0;
