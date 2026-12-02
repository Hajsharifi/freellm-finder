import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import 'package:freellm_finder/data/models/free_model.dart';

/// Parser for the server-rendered models table on https://freellm.net/models/.
///
/// The page renders one `<tr class="model-row">` per model inside
/// `<table id="modelsTable">`. Most fields come from `data-*` attributes; the
/// rate limit and status are read from the sixth and last `<td>` cells.
class FreellmHtmlSource {
  /// Parses the raw HTML of the models page into a list of [FreeModel].
  static List<FreeModel> parse(String html) {
    final document = html_parser.parse(html);

    var rows = document.querySelectorAll(
      'table#modelsTable tbody tr.model-row',
    );
    if (rows.isEmpty) {
      rows = document.querySelectorAll('tr.model-row');
    }

    final idCounts = <String, int>{};
    final models = <FreeModel>[];

    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      final detailPath = _attribute(row, 'data-href');
      final baseId = detailPath.isNotEmpty ? detailPath : 'row-$index';

      final seen = (idCounts[baseId] ?? 0) + 1;
      idCounts[baseId] = seen;
      final rowId = seen == 1 ? baseId : '$baseId#$seen';

      final cells = row.querySelectorAll('td');

      models.add(
        FreeModel(
          rowId: rowId,
          providerSlug: _attribute(row, 'data-provider-slug'),
          providerName: _attribute(row, 'data-provider'),
          displayName: _attribute(row, 'data-name'),
          detailPath: detailPath,
          score: _intAttribute(row, 'data-score'),
          contextTokens: _intAttribute(row, 'data-context'),
          modalities: _parseModalities(_attribute(row, 'data-modality')),
          rateLimitText: _cellText(cells, 5),
          noCreditCard: _boolAttribute(row, 'data-nocard'),
          verified: _boolAttribute(row, 'data-verified'),
          free: _boolAttribute(row, 'data-free'),
          releasedAt: _parseReleasedAt(_intAttribute(row, 'data-released')),
          statusText: _cellText(cells, cells.length - 1) ?? '',
        ),
      );
    }

    return models;
  }

  static String _attribute(Element element, String name) =>
      element.attributes[name]?.trim() ?? '';

  static int? _intAttribute(Element element, String name) =>
      int.tryParse(_attribute(element, name));

  static bool _boolAttribute(Element element, String name) =>
      _attribute(element, name) == '1';

  static Set<String> _parseModalities(String raw) {
    if (raw.isEmpty) return <String>{};
    return raw
        .split(',')
        .map((value) => value.trim().toLowerCase())
        .where((value) => value.isNotEmpty)
        .toSet();
  }

  static DateTime? _parseReleasedAt(int? epochMillis) {
    if (epochMillis == null || epochMillis <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(epochMillis, isUtc: true);
  }

  /// Returns the normalized text of the cell at [index], or `null` when the
  /// cell is missing, empty, or only contains a placeholder dash.
  static String? _cellText(List<Element> cells, int index) {
    if (index < 0 || index >= cells.length) return null;
    final text = cells[index].text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty || text == '—' || text == '-') return null;
    return text;
  }
}
