import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/sync/duplicate_subscriptions.dart';

DuplicateCandidate item(
  String id,
  String name, {
  String status = 'active',
  int updatedAtMs = 0,
}) {
  return DuplicateCandidate(
    id: id,
    name: name,
    status: status,
    updatedAtMs: updatedAtMs,
  );
}

void main() {
  test('groups the same name ignoring case and extra spaces', () {
    final groups = DuplicateSubscriptions.find([
      item('a', 'GPT Plus', updatedAtMs: 1),
      item('b', '  gpt   plus ', updatedAtMs: 2),
      item('c', 'iCloud+', updatedAtMs: 3),
    ]);

    expect(groups, hasLength(1));
    expect(groups.single.items.map((e) => e.id), ['b', 'a']);
  });

  test('skips paused items, blank names, and pairs the user chose to keep', () {
    final kept = DuplicateSubscriptions.pairKey('a', 'b');
    final groups = DuplicateSubscriptions.find(
      [
        item('a', 'GPT Plus'),
        item('b', 'GPT Plus'),
        item('c', 'GPT Plus', status: 'paused'),
        item('d', '   '),
        item('e', 'GPT Plus', updatedAtMs: 5),
      ],
      ignoredPairs: {kept},
    );

    expect(groups, hasLength(1));
    expect(groups.single.items.map((e) => e.id), ['e', 'a', 'b']);
  });

  test('hides a group when every pair was kept', () {
    final groups = DuplicateSubscriptions.find(
      [item('a', 'GPT Plus'), item('b', 'GPT Plus')],
      ignoredPairs: {DuplicateSubscriptions.pairKey('b', 'a')},
    );
    expect(groups, isEmpty);
  });
}
