import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/discovery/coding_rank.dart';

void main() {
  test('uses the catalog score when available', () {
    final rank = rankModel('gpt-4o', catalogScore: 88);

    expect(rank.score, 88);
    expect(rank.source, 'catalog');
  });

  test('ranks known families above weaker ones', () {
    expect(
      rankModel('claude-3-5-sonnet').score,
      greaterThan(rankModel('llama-3-8b').score),
    );
    expect(
      rankModel('deepseek-coder').score,
      greaterThan(rankModel('gemma-2b').score),
    );
  });

  test('normalizes model IDs for catalog matching', () {
    expect(
      normalizeModelId('/models/openrouter/baidu-ernie-5-5-flash-preview'),
      'openrouter-baidu-ernie-5-5-flash-preview',
    );
    expect(
      normalizeModelId('baidu/ernie-5.5-flash-preview:free'),
      'baidu-ernie-5-5-flash-preview',
    );
  });
}
