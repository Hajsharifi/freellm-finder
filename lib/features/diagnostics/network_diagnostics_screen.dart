import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';

const String _testHost = 'api.groq.com';
const String _testUrl = 'https://api.groq.com/openai/v1/models';

class _StepResult {
  const _StepResult(
      {required this.title, required this.ok, required this.detail});

  final String title;
  final bool? ok;
  final String detail;
}

/// Runs a four-step network diagnostic: system DNS, DoH, TCP, and HTTPS.
class NetworkDiagnosticsScreen extends ConsumerStatefulWidget {
  const NetworkDiagnosticsScreen({super.key});

  @override
  ConsumerState<NetworkDiagnosticsScreen> createState() =>
      _NetworkDiagnosticsScreenState();
}

class _NetworkDiagnosticsScreenState
    extends ConsumerState<NetworkDiagnosticsScreen> {
  bool _running = false;
  final List<_StepResult> _steps = <_StepResult>[];
  String? _resolvedIp;

  Future<void> _run() async {
    setState(() {
      _running = true;
      _steps.clear();
      _resolvedIp = null;
    });

    await _runStep(StringsFa.diagSystemDns, () async {
      final addresses = await InternetAddress.lookup(_testHost);
      if (addresses.isEmpty) {
        throw const SocketException('no addresses returned');
      }
      final ips = addresses.map((address) => address.address).toList();
      _resolvedIp = ips.first;
      return ips.join(', ');
    });

    await _runStep(StringsFa.diagDoh, () async {
      final resolver = ref.read(dohResolverProvider);
      final ip = await resolver.resolve(_testHost);
      if (ip == null) {
        final last = resolver.lastError;
        throw SocketException(
          last == null
              ? 'DoH returned no answer'
              : 'DoH returned no answer (last error: $last)',
        );
      }
      _resolvedIp ??= ip;
      final endpoint = resolver.lastEndpoint;
      return endpoint == null ? ip : '$ip ($endpoint)';
    });

    await _runStep(StringsFa.diagTcp, () async {
      final ip = _resolvedIp;
      if (ip == null) {
        throw const SocketException('no IP to connect to');
      }
      final socket = await Socket.connect(
        ip,
        443,
        timeout: const Duration(seconds: 6),
      );
      socket.destroy();
      return '$ip:443';
    });

    await _runStep(StringsFa.diagHttps, () async {
      final dio = Dio();
      try {
        final response = await dio.get<dynamic>(
          _testUrl,
          options: Options(
            validateStatus: (_) => true,
            receiveTimeout: const Duration(seconds: 10),
            sendTimeout: const Duration(seconds: 10),
          ),
        );
        return 'HTTP ${response.statusCode}';
      } finally {
        dio.close();
      }
    });

    if (!mounted) return;
    setState(() => _running = false);
  }

  Future<void> _runStep(String title, Future<String> Function() action) async {
    setState(() {
      _steps.add(
          _StepResult(title: title, ok: null, detail: StringsFa.diagRunning));
    });
    final index = _steps.length - 1;
    try {
      final detail = await action();
      if (!mounted) return;
      setState(() {
        _steps[index] = _StepResult(title: title, ok: true, detail: detail);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _steps[index] = _StepResult(
          title: title,
          ok: false,
          detail: _formatError(error),
        );
      });
    }
  }

  // Android's bionic uses the RFC 3493 EAI values for resolver failures
  // (2 = EAI_AGAIN, 7 = EAI_NODATA, 8 = EAI_NONAME) and errno for connect
  // failures (101 = ENETUNREACH, 111 = ECONNREFUSED).
  static const Map<int, String> _errnoHints = <int, String>{
    2: 'DNS موقتاً پاسخ نداد',
    7: 'DNS داده‌ای برای این دامنه برنگرداند (فیلتر یا DNS)',
    8: 'نام دامنه پیدا نشد (فیلتر یا DNS)',
    101: 'مسیر شبکه در دسترس نیست',
    111: 'اتصال رد شد',
  };

  static String _formatError(Object error) {
    if (error is SocketException) {
      final os = error.osError;
      if (os == null) return error.message;
      final hint = _errnoHints[os.errorCode];
      final suffix = ' (کد ${os.errorCode}: ${os.message})';
      return hint == null
          ? '${error.message}$suffix'
          : '${error.message}$suffix — $hint';
    }
    if (error is DioException) {
      final inner = error.error;
      if (inner is SocketException) return _formatError(inner);
      return '${error.type.name}: ${error.message ?? ''}';
    }
    return error.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groqHealth =
        ref.watch(providerHealthProvider).valueOrNull?.forProvider('groq');
    final region = groqHealth?.preferred;
    return Scaffold(
      appBar: AppBar(title: const Text(StringsFa.networkDiagnostics)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            StringsFa.diagIntro,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _running ? null : _run,
            icon: const Icon(Icons.network_check),
            label: Text(_running ? StringsFa.diagRunning : StringsFa.diagRun),
          ),
          const SizedBox(height: 16),
          for (final step in _steps) _StepTile(step: step),
          if (_steps.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              StringsFa.diagVpnHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (region != null) ...[
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: Icon(
                  groqHealth!.hasOutage
                      ? Icons.warning_amber_rounded
                      : Icons.speed,
                  color: groqHealth.hasOutage
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
                title: const Text(StringsFa.diagProviderHealth),
                subtitle: Text(
                  '${StringsFa.healthLatency(region.p50Ms)} · '
                  '${StringsFa.healthUptime(region.uptimePct)}'
                  '${groqHealth.hasOutage ? ' · ${StringsFa.healthOutage}' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step});

  final _StepResult step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = step.ok == null
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            step.ok! ? Icons.check_circle : Icons.cancel,
            color:
                step.ok! ? theme.colorScheme.primary : theme.colorScheme.error,
          );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: icon,
        title: Text(step.title),
        subtitle: Text(
          step.detail,
          style: theme.textTheme.bodySmall?.copyWith(
            fontFamily: 'monospace',
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
