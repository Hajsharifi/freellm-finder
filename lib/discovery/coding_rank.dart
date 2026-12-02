import 'package:freellm_finder/data/models/free_model.dart';

/// A heuristic coding-capability rank for a model.
class CodingRank {
  const CodingRank({required this.score, required this.source});

  /// 0-100, higher is better at coding.
  final int score;

  /// Where the score came from: `catalog`, `family`, or `keyword`.
  final String source;
}

/// Ranks [modelId] for coding ability.
///
/// Uses the catalog score when available, then a family tier list, then name
/// keywords. The result is a heuristic, not a benchmark.
CodingRank rankModel(String modelId, {int? catalogScore}) {
  if (catalogScore != null) {
    return CodingRank(score: catalogScore.clamp(0, 100), source: 'catalog');
  }

  final id = modelId.toLowerCase();
  const families = <String, int>{
    'claude': 95,
    'gpt-5': 94,
    'o4': 92,
    'o3': 90,
    'gpt-4': 88,
    'gemini-3': 90,
    'gemini-2': 82,
    'deepseek': 85,
    'qwen-coder': 84,
    'qwen': 78,
    'llama-4': 80,
    'llama-3': 72,
    'mistral': 70,
    'command': 68,
    'glm': 75,
    'kimi': 78,
    'minimax': 74,
    'grok': 82,
    'ernie': 70,
    'phi': 65,
    'gemma': 66,
  };

  for (final entry in families.entries) {
    if (id.contains(entry.key)) {
      var score = entry.value;
      if (id.contains('coder') || id.contains('code')) score += 5;
      if (id.contains('reasoning') || id.contains('think')) score += 3;
      return CodingRank(score: score.clamp(0, 100), source: 'family');
    }
  }

  var score = 50;
  if (id.contains('coder') || id.contains('code')) score += 10;
  if (id.contains('instruct')) score += 3;
  if (id.contains('reasoning')) score += 5;
  return CodingRank(score: score.clamp(0, 100), source: 'keyword');
}

/// Normalizes a model ID for matching against the catalog.
String normalizeModelId(String value) {
  var id = value.toLowerCase();
  id = id.replaceFirst(RegExp(r'^/models/'), '');
  id = id.replaceAll(':free', '');
  id = id.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  id = id.replaceAll(RegExp(r'-+'), '-');
  return id.replaceAll(RegExp(r'^-|-$'), '');
}

/// Finds the catalog score for [modelId] by matching normalized IDs/names.
int? catalogScoreFor(String modelId, Iterable<FreeModel> catalog) {
  final target = normalizeModelId(modelId);
  if (target.isEmpty) return null;

  for (final model in catalog) {
    final rowId = normalizeModelId(model.rowId);
    final name = normalizeModelId(model.displayName);
    if (rowId == target || name == target) return model.score;

    final targetLast = target.split('-').last;
    if (targetLast.length >= 4 &&
        (rowId.endsWith(targetLast) || name.endsWith(targetLast))) {
      return model.score;
    }
  }
  return null;
}
