/// One active subscription considered while looking for same-name duplicates.
class DuplicateCandidate {
  const DuplicateCandidate({
    required this.id,
    required this.name,
    required this.status,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final String status;
  final int updatedAtMs;
}

/// Subscriptions that share a name but were created separately.
class DuplicateGroup {
  const DuplicateGroup({required this.items});

  final List<DuplicateCandidate> items;
}

/// Groups active subscriptions whose names match after trimming and case-folding.
/// A group is skipped when every pair in it was previously marked "keep both".
class DuplicateSubscriptions {
  const DuplicateSubscriptions._();

  static String normalizeName(String name) {
    return name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String pairKey(String a, String b) {
    return a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';
  }

  static List<DuplicateGroup> find(
    List<DuplicateCandidate> items, {
    Set<String> ignoredPairs = const {},
  }) {
    final buckets = <String, List<DuplicateCandidate>>{};
    for (final item in items) {
      if (item.status != 'active') continue;
      final key = normalizeName(item.name);
      if (key.isEmpty) continue;
      buckets.putIfAbsent(key, () => []).add(item);
    }

    final groups = <DuplicateGroup>[];
    for (final bucket in buckets.values) {
      if (bucket.length < 2) continue;
      final sorted = [...bucket]
        ..sort((a, b) {
          final byTime = b.updatedAtMs.compareTo(a.updatedAtMs);
          if (byTime != 0) return byTime;
          return a.id.compareTo(b.id);
        });
      if (_allPairsIgnored(sorted, ignoredPairs)) continue;
      groups.add(DuplicateGroup(items: sorted));
    }
    groups.sort(
      (a, b) =>
          normalizeName(a.items.first.name)
              .compareTo(normalizeName(b.items.first.name)),
    );
    return groups;
  }

  static bool _allPairsIgnored(
    List<DuplicateCandidate> items,
    Set<String> ignoredPairs,
  ) {
    for (var i = 0; i < items.length; i++) {
      for (var j = i + 1; j < items.length; j++) {
        if (!ignoredPairs.contains(pairKey(items[i].id, items[j].id))) {
          return false;
        }
      }
    }
    return true;
  }
}
