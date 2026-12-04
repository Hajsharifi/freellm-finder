/// The API dialect a provider speaks.
enum ApiFormat {
  openAiChat('OpenAI Chat Completions'),
  geminiNative('Gemini generateContent'),
  cohereV2('Cohere v2');

  const ApiFormat(this.label);

  /// Human-readable label. The label is also the stored value.
  final String label;

  /// The format matching [label], or null when the label is unknown.
  static ApiFormat? tryParse(String? label) {
    if (label == null) return null;
    final normalized = label.trim().toLowerCase();
    for (final format in ApiFormat.values) {
      if (format.label.toLowerCase() == normalized) return format;
    }
    return null;
  }
}
