import 'dart:convert';

/// Parsed provider latency, uptime and outage data from llmlatency.dev.
///
/// The data is measured from four regions (Tokyo, Frankfurt, Santiago and US
/// Central) and published under CC BY 4.0. It is bundled as an asset so the app
/// keeps working without a live request; nothing here is user-specific.
class ProviderHealthSnapshot {
  const ProviderHealthSnapshot({
    required this.updated,
    required this.regions,
    required this.providers,
  });

  static const empty = ProviderHealthSnapshot(
    updated: null,
    regions: <String, String>{},
    providers: <String, ProviderHealth>{},
  );

  /// When llmlatency.dev generated the measurements.
  final DateTime? updated;

  /// Region id → human label, e.g. `eu-hetzner` → `Europe (Germany)`.
  final Map<String, String> regions;

  /// llmlatency provider slug → measurements.
  final Map<String, ProviderHealth> providers;

  /// The region closest to the app's users, used for the compact UI badge.
  static const String preferredRegion = 'eu-hetzner';

  /// Maps the catalog's provider slugs onto llmlatency's slugs.
  static const Map<String, String> _aliases = <String, String>{
    'google-gemini': 'google',
    'mistral-ai': 'mistral',
    'z-ai-zhipu-ai': 'glm',
    'grok-(xai)': 'xai',
  };

  /// llmlatency slug for a catalog provider slug, or null when not measured.
  String? apiSlugFor(String slug) {
    if (providers.containsKey(slug)) return slug;
    final alias = _aliases[slug];
    return alias != null && providers.containsKey(alias) ? alias : null;
  }

  ProviderHealth? forProvider(String slug) {
    final apiSlug = apiSlugFor(slug);
    return apiSlug == null ? null : providers[apiSlug];
  }

  static ProviderHealthSnapshot parse(String source) {
    final data = _asMap(_decode(source));
    final regions = <String, String>{};
    final rawRegions = _asMap(data['regions']);
    for (final entry in rawRegions.entries) {
      final label = entry.value;
      if (label is String && label.isNotEmpty) regions[entry.key] = label;
    }

    final providers = <String, ProviderHealth>{};
    final rawProviders = _asMap(data['providers']);
    for (final entry in rawProviders.entries) {
      final provider = _asMap(entry.value);
      final rawMeasurements = _asMap(provider['regions']);
      final measurements = <String, RegionHealth>{};
      for (final measurement in rawMeasurements.entries) {
        final row = _asMap(measurement.value);
        final p50 = _asInt(row['p50']);
        final p95 = _asInt(row['p95']);
        final uptime = _asDouble(row['uptime']);
        if (p50 == null || p95 == null || uptime == null) continue;
        measurements[measurement.key] = RegionHealth(
          p50Ms: p50,
          p95Ms: p95,
          uptimePct: uptime,
        );
      }
      if (measurements.isEmpty) continue;

      final outages = <ProviderOutage>[];
      for (final raw in (provider['outages'] as List<dynamic>? ?? const [])) {
        final outage = _asMap(raw);
        final started = outage['started'];
        if (started is! String) continue;
        outages.add(
          ProviderOutage(
            started: DateTime.tryParse(started)?.toLocal(),
            minutes: _asDouble(outage['minutes']) ?? 0,
            errors: (outage['errors'] as List<dynamic>? ?? const [])
                .whereType<String>()
                .toList(),
          ),
        );
      }

      providers[entry.key] = ProviderHealth(
        regions: measurements,
        outages: outages,
      );
    }

    final updated = data['updated'];
    return ProviderHealthSnapshot(
      updated: updated is String ? DateTime.tryParse(updated)?.toLocal() : null,
      regions: regions,
      providers: providers,
    );
  }
}

class ProviderHealth {
  const ProviderHealth({required this.regions, this.outages = const []});

  final Map<String, RegionHealth> regions;

  /// Confirmed provider-side outages in the last 72 hours.
  final List<ProviderOutage> outages;

  RegionHealth? region(String id) => regions[id];

  RegionHealth? get preferred => region(ProviderHealthSnapshot.preferredRegion);

  bool get hasOutage => outages.isNotEmpty;
}

class RegionHealth {
  const RegionHealth({
    required this.p50Ms,
    required this.p95Ms,
    required this.uptimePct,
  });

  final int p50Ms;
  final int p95Ms;
  final double uptimePct;
}

class ProviderOutage {
  const ProviderOutage({
    required this.started,
    required this.minutes,
    required this.errors,
  });

  final DateTime? started;
  final double minutes;
  final List<String> errors;
}

Object? _decode(String source) {
  try {
    return jsonDecode(source);
  } catch (_) {
    return null;
  }
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.cast<String, dynamic>();
  return const <String, dynamic>{};
}

int? _asInt(Object? value) => value is num ? value.toInt() : null;

double? _asDouble(Object? value) => value is num ? value.toDouble() : null;
