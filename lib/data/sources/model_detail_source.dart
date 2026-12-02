import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

/// Connection details extracted from a freellm.net model detail page.
class ModelDetail {
  const ModelDetail({
    required this.modelId,
    required this.baseUrl,
    required this.apiFormat,
  });

  /// Model identifier to send to the provider, e.g.
  /// `baidu/ernie-5.5-flash-preview:free`.
  final String modelId;

  /// Base URL of the provider's OpenAI-compatible endpoint.
  final String baseUrl;

  /// Human-readable API format, e.g.
  /// `OpenAI Chat Completions + OpenAI Responses`.
  final String apiFormat;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModelDetail &&
          runtimeType == other.runtimeType &&
          modelId == other.modelId &&
          baseUrl == other.baseUrl &&
          apiFormat == other.apiFormat;

  @override
  int get hashCode => modelId.hashCode ^ baseUrl.hashCode ^ apiFormat.hashCode;

  @override
  String toString() => 'ModelDetail(modelId: $modelId, baseUrl: $baseUrl, '
      'apiFormat: $apiFormat)';
}

/// Parser for the "API Details" section of a freellm.net model detail page.
///
/// The section renders one `<div class="api-detail">` per value. Each item has
/// a `<span>` label (`Base URL`, `Model ID`, `API format`) followed by either a
/// `<code>` value with a copy button or a `<strong>` value.
class ModelDetailSource {
  /// Parses the raw HTML of a model detail page into a [ModelDetail].
  ///
  /// Throws a [FormatException] when the API details section is missing or
  /// does not contain both a base URL and a model ID.
  static ModelDetail parse(String html) {
    final document = html_parser.parse(html);
    final section = document.querySelector('section.api-details') ??
        document.querySelector('.api-details');
    if (section == null) {
      throw const FormatException('API details section not found');
    }

    final values = <String, String>{};
    for (final item in section.querySelectorAll('.api-detail')) {
      final label = _normalize(item.querySelector('span')?.text ?? '');
      final value = _normalize(_valueText(item));
      if (label.isEmpty || value.isEmpty) continue;
      values[label.toLowerCase()] = value;
    }

    final baseUrl = values['base url'] ?? '';
    final modelId = values['model id'] ?? '';
    final apiFormat = values['api format'] ?? '';

    if (baseUrl.isEmpty || modelId.isEmpty) {
      throw const FormatException('API details are incomplete');
    }

    return ModelDetail(
      modelId: modelId,
      baseUrl: baseUrl,
      apiFormat: apiFormat,
    );
  }

  static String _valueText(Element item) {
    final valueElement = item.querySelector('.api-detail-value code') ??
        item.querySelector('code') ??
        item.querySelector('.api-detail-value strong') ??
        item.querySelector('strong');
    return valueElement?.text ?? '';
  }

  static String _normalize(String value) =>
      value.replaceAll(RegExp(r'\s+'), ' ').trim();
}
