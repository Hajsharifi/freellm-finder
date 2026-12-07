import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:freellm_finder/data/models/capability.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/probe/probe_redaction.dart';
import 'package:freellm_finder/probe/probe_request.dart';
import 'package:freellm_finder/probe/protocol_resolver.dart';

/// A one-pixel red PNG, sent as a data URL to test the vision capability.
const String _onePixelPngDataUrl =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

/// The base64 payload of [_onePixelPngDataUrl], without the data URL prefix.
final String _onePixelPngBase64 =
    _onePixelPngDataUrl.substring('data:image/png;base64,'.length);

/// The instruction that asks the model for a number and nothing else.
const String _numberOnlyInstruction = 'فقط عدد بگو و هیچ کلمهٔ دیگری ننویس.';

/// The largest part of a streamed answer that is read.
const int _maxStreamBytes = 64 * 1024;

/// The longest provider message that is shown next to the Persian reason.
const int _maxProviderMessageLength = 160;

/// A number in Latin, Persian or Arabic digits, with an optional fraction.
final RegExp _numberOnly = RegExp(r'^[0-9۰-۹٠-٩]+([\.٫][0-9۰-۹٠-٩]+)?$');

/// The request and response shapes of one provider protocol.
///
/// The capability test has to speak the dialect of the provider, so every
/// protocol builds its own requests and reads its own answers.
abstract class CapabilityProtocol {
  const CapabilityProtocol();

  /// The URL a capability request goes to.
  String endpoint(
    String baseUrl,
    String modelId,
    ProbeAuth auth, {
    required bool streaming,
  });

  /// The body of the request for [capability].
  Map<String, dynamic> body(Capability capability, String modelId);

  /// The headers of a capability request.
  Map<String, String> headers(ProbeAuth auth) => auth.headers;

  /// The assistant's text in a response, or null when there is none.
  String? textOf(Map<String, dynamic> response);

  /// Whether the response contains a tool call.
  bool hasToolCall(Map<String, dynamic> response);
}

/// The chat-completions shape, shared by the OpenAI-compatible endpoints.
abstract class _ChatCapabilityProtocol extends CapabilityProtocol {
  const _ChatCapabilityProtocol();

  @override
  Map<String, dynamic> body(Capability capability, String modelId) {
    final messages = <Map<String, dynamic>>[];
    var maxTokens = 16;
    var extra = const <String, dynamic>{};

    switch (capability) {
      case Capability.text:
        messages.add(_userMessage('ping'));
        break;
      case Capability.jsonMode:
        messages
            .add(_userMessage('Answer with a JSON object like {"ok":true}'));
        maxTokens = 32;
        extra = const <String, dynamic>{
          'response_format': <String, dynamic>{'type': 'json_object'},
        };
        break;
      case Capability.streaming:
        messages.add(_userMessage('ping'));
        extra = const <String, dynamic>{'stream': true};
        break;
      case Capability.tools:
        messages
            .add(_userMessage('What is the weather in Tehran? Use the tool.'));
        maxTokens = 64;
        extra = _toolDefinition;
        break;
      case Capability.systemPrompt:
        messages.add(<String, dynamic>{
          'role': 'system',
          'content': _numberOnlyInstruction,
        });
        messages.add(_userMessage('2+2'));
        break;
      case Capability.vision:
        maxTokens = 32;
        messages.add(<String, dynamic>{
          'role': 'user',
          'content': <Map<String, dynamic>>[
            <String, dynamic>{
              'type': 'text',
              'text': 'What color is this pixel? Answer with one word.',
            },
            <String, dynamic>{
              'type': 'image_url',
              'image_url': <String, dynamic>{'url': _onePixelPngDataUrl},
            },
          ],
        });
        break;
    }

    return <String, dynamic>{
      'model': modelId,
      'messages': messages,
      'max_tokens': maxTokens,
      ...extra,
    };
  }
}

/// The tool declaration the capability test sends.
///
/// The tool is deliberately trivial: the test only has to see whether the
/// model calls it, so the cheapest possible function is enough.
const Map<String, dynamic> _toolDefinition = <String, dynamic>{
  'tools': <Map<String, dynamic>>[
    <String, dynamic>{
      'type': 'function',
      'function': <String, dynamic>{
        'name': 'get_weather',
        'description': 'Returns the weather of a city.',
        'parameters': <String, dynamic>{
          'type': 'object',
          'properties': <String, dynamic>{
            'city': <String, dynamic>{'type': 'string'},
          },
          'required': <String>['city'],
        },
      },
    },
  ],
  'tool_choice': 'auto',
};

Map<String, dynamic> _userMessage(String text) => <String, dynamic>{
      'role': 'user',
      'content': text,
    };

/// The OpenAI-compatible `/chat/completions` dialect.
class _OpenAiCapabilityProtocol extends _ChatCapabilityProtocol {
  const _OpenAiCapabilityProtocol();

  @override
  String endpoint(
    String baseUrl,
    String modelId,
    ProbeAuth auth, {
    required bool streaming,
  }) =>
      joinProbeUrl(baseUrl, '/chat/completions');

  @override
  String? textOf(Map<String, dynamic> response) {
    final message = _firstMessage(response);
    if (message == null) return null;
    final content = message['content'];
    return content is String ? content : null;
  }

  @override
  bool hasToolCall(Map<String, dynamic> response) {
    final message = _firstMessage(response);
    if (message == null) return false;
    final calls = message['tool_calls'];
    return calls is List && calls.isNotEmpty;
  }

  static Map<String, dynamic>? _firstMessage(Map<String, dynamic> response) {
    final choices = response['choices'];
    if (choices is! List || choices.isEmpty) return null;
    final first = choices.first;
    if (first is! Map) return null;
    final message = first['message'];
    if (message is! Map) return null;
    return message.cast<String, dynamic>();
  }
}

/// The Cohere v2 `/chat` dialect.
class _CohereCapabilityProtocol extends _ChatCapabilityProtocol {
  const _CohereCapabilityProtocol();

  @override
  String endpoint(
    String baseUrl,
    String modelId,
    ProbeAuth auth, {
    required bool streaming,
  }) =>
      joinProbeUrl(baseUrl, '/chat');

  @override
  String? textOf(Map<String, dynamic> response) {
    final message = response['message'];
    if (message is! Map) return null;
    final content = message['content'];
    if (content is String) return content;
    if (content is! List) return null;
    final buffer = StringBuffer();
    for (final part in content) {
      if (part is Map && part['text'] is String) buffer.write(part['text']);
    }
    return buffer.toString();
  }

  @override
  bool hasToolCall(Map<String, dynamic> response) {
    final message = response['message'];
    if (message is! Map) return false;
    final calls = message['tool_calls'];
    return calls is List && calls.isNotEmpty;
  }
}

/// The Gemini `generateContent` dialect.
class _GeminiCapabilityProtocol extends CapabilityProtocol {
  const _GeminiCapabilityProtocol();

  @override
  String endpoint(
    String baseUrl,
    String modelId,
    ProbeAuth auth, {
    required bool streaming,
  }) {
    final url = joinProbeUrl(baseUrl, '/models/$modelId:generateContent');
    final query = <String, String>{
      if (!auth.isAnonymous) 'key': auth.apiKey,
      if (streaming) 'alt': 'sse',
    };
    if (query.isEmpty) return url;
    return Uri.parse(url).replace(queryParameters: query).toString();
  }

  @override
  Map<String, String> headers(ProbeAuth auth) => const <String, String>{};

  @override
  Map<String, dynamic> body(Capability capability, String modelId) {
    final parts = <Map<String, dynamic>>[];
    var generationConfig = <String, dynamic>{'maxOutputTokens': 16};
    var extra = const <String, dynamic>{};

    switch (capability) {
      case Capability.text:
        parts.add(<String, dynamic>{'text': 'ping'});
        break;
      case Capability.jsonMode:
        parts.add(<String, dynamic>{
          'text': 'Answer with a JSON object like {"ok":true}',
        });
        generationConfig = <String, dynamic>{
          'responseMimeType': 'application/json',
          'maxOutputTokens': 32,
        };
        break;
      case Capability.streaming:
        parts.add(<String, dynamic>{'text': 'ping'});
        break;
      case Capability.tools:
        parts.add(<String, dynamic>{
          'text': 'What is the weather in Tehran? Use the function.',
        });
        extra = const <String, dynamic>{
          'tools': <Map<String, dynamic>>[
            <String, dynamic>{
              'functionDeclarations': <Map<String, dynamic>>[
                <String, dynamic>{
                  'name': 'get_weather',
                  'description': 'Returns the weather of a city.',
                  'parameters': <String, dynamic>{
                    'type': 'object',
                    'properties': <String, dynamic>{
                      'city': <String, dynamic>{'type': 'string'},
                    },
                    'required': <String>['city'],
                  },
                },
              ],
            },
          ],
        };
        break;
      case Capability.systemPrompt:
        parts.add(<String, dynamic>{'text': '2+2'});
        extra = const <String, dynamic>{
          'systemInstruction': <String, dynamic>{
            'parts': <Map<String, dynamic>>[
              <String, dynamic>{'text': _numberOnlyInstruction},
            ],
          },
        };
        break;
      case Capability.vision:
        parts.add(<String, dynamic>{
          'text': 'What color is this pixel? Answer with one word.',
        });
        parts.add(<String, dynamic>{
          'inlineData': <String, dynamic>{
            'mimeType': 'image/png',
            'data': _onePixelPngBase64,
          },
        });
        break;
    }

    return <String, dynamic>{
      'contents': <Map<String, dynamic>>[
        <String, dynamic>{'parts': parts},
      ],
      'generationConfig': generationConfig,
      ...extra,
    };
  }

  @override
  String? textOf(Map<String, dynamic> response) {
    final parts = _firstParts(response);
    if (parts == null) return null;
    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map && part['text'] is String) buffer.write(part['text']);
    }
    return buffer.toString();
  }

  @override
  bool hasToolCall(Map<String, dynamic> response) {
    final parts = _firstParts(response);
    if (parts == null) return false;
    for (final part in parts) {
      if (part is Map && part['functionCall'] != null) return true;
    }
    return false;
  }

  static List<dynamic>? _firstParts(Map<String, dynamic> response) {
    final candidates = response['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;
    final first = candidates.first;
    if (first is! Map) return null;
    final content = first['content'];
    if (content is! Map) return null;
    final parts = content['parts'];
    return parts is List ? parts : null;
  }
}

/// Tests the capabilities of a model with minimal requests.
///
/// Every capability is one small request, so the whole matrix costs six
/// requests. A capability the provider does not support is reported as a
/// failed result with a reason; the probe never throws, because one broken
/// capability must not hide the capabilities that did work.
class CapabilityProbe {
  CapabilityProbe({
    Dio? dio,
    Duration timeout = const Duration(seconds: 20),
  })  : _dio = dio ?? Dio(),
        _timeout = timeout;

  final Dio _dio;
  final Duration _timeout;

  /// Runs every capability test for [modelId] and returns one result each.
  Future<List<CapabilityResult>> probeAll({
    required String baseUrl,
    required String modelId,
    required ProbeAuth auth,
    required ProviderProtocol protocol,
  }) async {
    final shape = _shapeFor(protocol);
    final results = <CapabilityResult>[];
    for (final capability in Capability.values) {
      final result = await _probeOne(
        capability,
        shape,
        baseUrl: baseUrl,
        modelId: modelId,
        auth: auth,
      );
      results.add(
        CapabilityResult(
          capability: result.capability,
          ok: result.ok,
          detail: redactCredentialsNullable(result.detail, apiKey: auth.apiKey),
          latency: result.latency,
        ),
      );
    }
    return results;
  }

  CapabilityProtocol _shapeFor(ProviderProtocol protocol) => switch (protocol) {
        ProviderProtocol.gemini => const _GeminiCapabilityProtocol(),
        ProviderProtocol.cohere => const _CohereCapabilityProtocol(),
        ProviderProtocol.openAi => const _OpenAiCapabilityProtocol(),
      };

  Future<CapabilityResult> _probeOne(
    Capability capability,
    CapabilityProtocol shape, {
    required String baseUrl,
    required String modelId,
    required ProbeAuth auth,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final streaming = capability == Capability.streaming;
      final response = await _dio.post(
        shape.endpoint(baseUrl, modelId, auth, streaming: streaming),
        data: shape.body(capability, modelId),
        options: Options(
          headers: shape.headers(auth),
          contentType: Headers.jsonContentType,
          responseType: streaming ? ResponseType.stream : ResponseType.plain,
          validateStatus: (status) => status != null && status < 600,
          sendTimeout: _timeout,
          receiveTimeout: _timeout,
        ),
      );
      stopwatch.stop();

      final status = response.statusCode ?? 0;
      final body = await _bodyText(response);

      if (status < 200 || status >= 300) {
        return CapabilityResult(
          capability: capability,
          ok: false,
          detail: _detailForStatus(status, capability, body),
          latency: stopwatch.elapsed,
        );
      }

      if (streaming) {
        final ok = body.contains('data:');
        return CapabilityResult(
          capability: capability,
          ok: ok,
          detail: ok ? null : StringsFa.capabilityNoStream,
          latency: stopwatch.elapsed,
        );
      }

      final json = _decodeObject(body);
      if (json == null) {
        return CapabilityResult(
          capability: capability,
          ok: false,
          detail: StringsFa.capabilityBadResponse,
          latency: stopwatch.elapsed,
        );
      }

      return _interpret(capability, shape, json, stopwatch.elapsed);
    } catch (_) {
      stopwatch.stop();
      return CapabilityResult(
        capability: capability,
        ok: false,
        detail: StringsFa.capabilityNetworkError,
        latency: stopwatch.elapsed,
      );
    }
  }

  /// The body of the response as text.
  ///
  /// A streamed answer arrives as a [ResponseBody]; it is read up to
  /// [_maxStreamBytes] so a chatty provider cannot flood the memory.
  Future<String> _bodyText(Response<dynamic> response) async {
    final data = response.data;
    if (data is ResponseBody) {
      final bytes = <int>[];
      await for (final chunk in data.stream) {
        bytes.addAll(chunk);
        if (bytes.length >= _maxStreamBytes) break;
      }
      return utf8.decode(bytes, allowMalformed: true);
    }
    if (data is String) return data;
    if (data == null) return '';
    return data.toString();
  }

  CapabilityResult _interpret(
    Capability capability,
    CapabilityProtocol shape,
    Map<String, dynamic> json,
    Duration latency,
  ) {
    switch (capability) {
      case Capability.text:
        final text = shape.textOf(json);
        final ok = text != null && text.trim().isNotEmpty;
        return CapabilityResult(
          capability: capability,
          ok: ok,
          detail: ok ? null : StringsFa.capabilityEmptyAnswer,
          latency: latency,
        );
      case Capability.jsonMode:
        final ok = _isJsonObject(shape.textOf(json) ?? '');
        return CapabilityResult(
          capability: capability,
          ok: ok,
          detail: ok ? null : StringsFa.capabilityNotJson,
          latency: latency,
        );
      case Capability.streaming:
        // The stream was already checked before the body was parsed.
        return CapabilityResult(
          capability: capability,
          ok: false,
          detail: StringsFa.capabilityNoStream,
          latency: latency,
        );
      case Capability.tools:
        final ok = shape.hasToolCall(json);
        return CapabilityResult(
          capability: capability,
          ok: ok,
          detail: ok ? null : StringsFa.capabilityNoToolCall,
          latency: latency,
        );
      case Capability.systemPrompt:
        final text = (shape.textOf(json) ?? '').trim();
        final ok = _numberOnly.hasMatch(text);
        return CapabilityResult(
          capability: capability,
          ok: ok,
          detail: ok ? null : StringsFa.capabilityIgnoredSystem,
          latency: latency,
        );
      case Capability.vision:
        final text = shape.textOf(json);
        final ok = text != null && text.trim().isNotEmpty;
        return CapabilityResult(
          capability: capability,
          ok: ok,
          detail: ok ? null : StringsFa.capabilityNoVision,
          latency: latency,
        );
    }
  }

  /// The Persian reason of a failed request, with the provider's own message.
  ///
  /// The provider message helps the user to see what went wrong, but it comes
  /// from the network, so it is cut short and never longer than
  /// [_maxProviderMessageLength].
  String _detailForStatus(int status, Capability capability, String body) {
    final reason = switch (status) {
      400 => _unsupportedReason(capability),
      401 => StringsFa.capabilityUnauthorized,
      403 => StringsFa.capabilityForbidden,
      404 => StringsFa.probeModelNotFound,
      429 => StringsFa.probeRateLimited,
      _ => status >= 500
          ? StringsFa.capabilityServerError
          : StringsFa.capabilityHttpStatus(status),
    };
    final providerMessage = _providerMessage(body);
    if (providerMessage == null) return reason;
    return '$reason — $providerMessage';
  }

  /// The reason a provider gives when it rejects a capability request.
  ///
  /// A `400` on a capability request usually means that the feature itself is
  /// not supported, so the reason names the capability.
  String _unsupportedReason(Capability capability) => switch (capability) {
        Capability.jsonMode => StringsFa.capabilityNoJsonMode,
        Capability.tools => StringsFa.capabilityNoTools,
        Capability.systemPrompt => StringsFa.capabilityNoSystemPrompt,
        Capability.vision => StringsFa.capabilityNoVision,
        Capability.streaming => StringsFa.capabilityNoStream,
        Capability.text => StringsFa.capabilityBadRequest,
      };

  /// The error message of the provider, when the body carries one.
  String? _providerMessage(String body) {
    final json = _decodeObject(body);
    if (json == null) return null;
    final error = json['error'];
    if (error is Map && error['message'] is String) {
      return _trimMessage(error['message'] as String);
    }
    if (error is String) return _trimMessage(error);
    if (json['message'] is String) {
      return _trimMessage(json['message'] as String);
    }
    if (json['detail'] is String) {
      return _trimMessage(json['detail'] as String);
    }
    return null;
  }

  String? _trimMessage(String message) {
    final collapsed = message.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return null;
    if (collapsed.length <= _maxProviderMessageLength) return collapsed;
    return '${collapsed.substring(0, _maxProviderMessageLength)}…';
  }

  Map<String, dynamic>? _decodeObject(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  bool _isJsonObject(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    try {
      return jsonDecode(trimmed) is Map;
    } on FormatException {
      return false;
    }
  }
}
