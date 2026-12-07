/// A capability a model can have, tested with a minimal request.
///
/// The list is deliberately small: every capability costs one request to the
/// provider, so the matrix has to stay cheap enough to run on demand.
enum Capability {
  /// The model answers a plain text prompt.
  text,

  /// The model answers with a JSON object.
  jsonMode,

  /// The model streams its answer instead of sending it in one piece.
  streaming,

  /// The model calls a function that the request declares.
  tools,

  /// The model follows a system instruction.
  systemPrompt,

  /// The model understands an image.
  vision;

  /// The capability stored under [name], or null when the name is unknown.
  ///
  /// The name comes from the database, so a row written by a newer version of
  /// the app must not crash an older one.
  static Capability? tryParse(String name) {
    for (final capability in Capability.values) {
      if (capability.name == name) return capability;
    }
    return null;
  }
}

/// The outcome of testing one capability of one model.
class CapabilityResult {
  const CapabilityResult({
    required this.capability,
    required this.ok,
    this.detail,
    this.latency = Duration.zero,
  });

  /// The capability that was tested.
  final Capability capability;

  /// Whether the model has the capability.
  final bool ok;

  /// A short Persian reason. It is set when [ok] is false.
  final String? detail;

  /// How long the test took.
  final Duration latency;
}
