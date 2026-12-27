import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/sync/sync_service.dart';

/// Settings card for secure provider/key sync with the user's own server.
class SyncCard extends ConsumerStatefulWidget {
  const SyncCard({super.key});

  @override
  ConsumerState<SyncCard> createState() => _SyncCardState();
}

class _SyncCardState extends ConsumerState<SyncCard> {
  final _url = TextEditingController(
    text: 'https://arash.hajsharifi.online/freellm-sync',
  );
  final _pass = TextEditingController();
  bool _busy = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ref.read(syncServiceProvider);
    final settings = await service.loadSettings();
    final last = await service.lastSyncAt();
    if (!mounted) return;
    setState(() {
      if (settings.serverUrl.isNotEmpty) _url.text = settings.serverUrl;
      if (settings.passphrase.isNotEmpty) _pass.text = settings.passphrase;
      _status = last == null
          ? 'هنوز همگام‌سازی نشده'
          : 'آخرین همگام‌سازی: ${last.toLocal()}';
    });
  }

  Future<void> _sync() async {
    setState(() {
      _busy = true;
      _status = 'در حال همگام‌سازی…';
    });
    try {
      final service = ref.read(syncServiceProvider);
      await service.saveSettings(
        SyncSettings(
          serverUrl: _url.text.trim(),
          passphrase: _pass.text.trim(),
        ),
      );
      final result = await service.syncNow();
      ref.invalidate(savedKeysProvider);
      if (!mounted) return;
      setState(() {
        _status =
            'انجام شد: ${result.pulledKeys} کلید از سرور آمد، '
            '${result.pushedKeys} کلید به سرور رفت، '
            '${result.addedProviders} پرووایدر تازه اضافه شد.';
      });
    } on SyncException catch (e) {
      if (!mounted) return;
      setState(() {
        _status = switch (e.kind) {
          SyncErrorKind.wrongPassphrase =>
            'رمز اشتباه است؛ سرور رمز را قبول نکرد. همان رمزی را بزن که '
                'روی سرور با set-passphrase تنظیم کرده‌ای.',
          SyncErrorKind.network =>
            'به سرور وصل نشد. اینترنت و آدرس سرور را چک کن'
                '${e.detail == null ? '' : ' (${e.detail})'}.',
          SyncErrorKind.timeout =>
            'سرور دیر جواب داد و زمان تمام شد. دوباره تلاش کن.',
          SyncErrorKind.decrypt =>
            'داده سرور رمزگشایی نشد؛ رمز با رمزی که داده با آن '
                'رمزنگاری شده یکی نیست.',
          SyncErrorKind.notConfigured =>
            'آدرس سرور و رمز (حداقل ۸ کاراکتر) را کامل وارد کن.',
          SyncErrorKind.server =>
            'سرور خطا داد${e.detail == null ? '' : ' (${e.detail})'}. '
                'کمی بعد دوباره تلاش کن.',
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = 'ناموفق بود؛ خطای پیش‌بینی‌نشده‌ای رخ داد.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _url.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.sync),
                SizedBox(width: 8),
                Text(
                  'همگام‌سازی با OpenChamber',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'پرووایدرها و کلیدها با سرور خودت همگام می‌شوند؛ فقط به صورت '
              'رمزنگاری‌شده و با رمزی که فقط خودت می‌دانی. هیچ کلیدی '
              'خودکار حذف نمی‌شود.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _url,
              decoration: const InputDecoration(
                labelText: 'آدرس سرور همگام‌سازی',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.none,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pass,
              decoration: const InputDecoration(
                labelText: 'رمز همگام‌سازی (همان رمز روی سرور)',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.none,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _sync,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
              label: const Text('ذخیره و همگام‌سازی کن'),
            ),
            if (_status != null) ...[const SizedBox(height: 8), Text(_status!)],
          ],
        ),
      ),
    );
  }
}
