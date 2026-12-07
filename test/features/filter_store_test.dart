import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/features/home/filter_store.dart';
import 'package:freellm_finder/features/home/model_filter.dart';

class _MemoryStore implements KeyValueStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}

void main() {
  test('an empty store reads as the default filter', () async {
    expect(await FilterStore(_MemoryStore()).load(), const ModelFilter());
  });

  test('a saved filter is read back exactly', () async {
    final store = FilterStore(_MemoryStore());

    const filter = ModelFilter(
      providerSlugs: <String>{'gemini', 'openrouter'},
      noCreditCardOnly: true,
      verifiedOnly: true,
      modalities: <String>{'vision', 'text'},
      sort: ModelSort.context,
    );
    await store.save(filter);

    expect(await store.load(), filter);
  });

  test('a default filter is not written at all', () async {
    final memory = _MemoryStore();
    final store = FilterStore(memory);

    await store.save(const ModelFilter());

    expect(memory.values, isEmpty);
  });

  test('saving a default filter clears what was there', () async {
    final memory = _MemoryStore();
    final store = FilterStore(memory);
    await store.save(
      const ModelFilter(noCreditCardOnly: true, sort: ModelSort.name),
    );

    await store.save(const ModelFilter());

    expect(memory.values, isEmpty);
    expect(await store.load(), const ModelFilter());
  });

  test('a stored row from a newer version is refused', () async {
    final memory = _MemoryStore();
    final store = FilterStore(memory);
    final raw = FilterStore.encodeFilter(
      const ModelFilter(noCreditCardOnly: true),
    );
    memory.values['home_filter_v1'] =
        raw.replaceFirst('"version":1', '"version":2');

    expect(await store.load(), const ModelFilter());
  });

  test('a damaged row is the default filter, not a crash', () async {
    final memory = _MemoryStore();
    memory.values['home_filter_v1'] = 'not json';
    expect(await FilterStore(memory).load(), const ModelFilter());

    memory.values['home_filter_v1'] = '[]';
    expect(await FilterStore(memory).load(), const ModelFilter());

    memory.values['home_filter_v1'] =
        '{"version":1,"sort":"nope","providers":42}';
    // Every field in the row is unusable, so the whole filter falls back to
    // the default rather than keeping a half-read one.
    expect(await FilterStore(memory).load(), const ModelFilter());
  });

  test('the search query is not stored', () async {
    final store = FilterStore(_MemoryStore());

    await store.save(const ModelFilter(query: 'gemini'));

    expect((await store.load()).query, isEmpty);
  });
}
