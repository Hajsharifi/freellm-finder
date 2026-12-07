import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:freellm_finder/data/models/api_format.dart';
import 'package:freellm_finder/data/models/provider_info.dart';
import 'package:freellm_finder/discovery/connection_check_service.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/probe/probe_auth.dart';
import 'package:freellm_finder/providers.dart';

/// Form for adding or editing a user-defined provider.
///
/// The API key is write-only: it is never read back from storage, so the
/// field always starts empty and an empty field keeps the stored key.
class CustomProviderFormScreen extends ConsumerStatefulWidget {
  const CustomProviderFormScreen({super.key, this.slug});

  /// The provider to edit, or null to create a new one.
  final String? slug;

  @override
  ConsumerState<CustomProviderFormScreen> createState() =>
      _CustomProviderFormScreenState();
}

class _CustomProviderFormScreenState
    extends ConsumerState<CustomProviderFormScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _baseUrl = TextEditingController();
  final TextEditingController _models = TextEditingController();
  final TextEditingController _apiKey = TextEditingController();
  final TextEditingController _authHeader = TextEditingController();

  ApiFormat _format = ApiFormat.openAiChat;
  bool _requiresKey = true;
  bool _loading = false;
  bool _saving = false;
  bool _checking = false;
  bool _notFound = false;
  bool _loadFailed = false;
  String? _savedSlug;
  String? _nameError;
  String? _baseUrlError;
  ConnectionCheckResult? _checkResult;

  bool get _isEditing => widget.slug != null && widget.slug!.isNotEmpty;

  /// Whether the base URL is a plain `http://` address.
  ///
  /// A key sent over such an address is not encrypted on the network.
  bool get _usesCleartext =>
      _baseUrl.text.trim().toLowerCase().startsWith('http://');

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _loading = true;
      Future.microtask(_loadExisting);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _baseUrl.dispose();
    _models.dispose();
    _apiKey.dispose();
    _authHeader.dispose();
    super.dispose();
  }

  /// Loads the provider being edited and fills the form with its values.
  Future<void> _loadExisting() async {
    List<ProviderInfo> providers;
    try {
      providers = await ref.read(customProvidersProvider.future);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
      return;
    }
    if (!mounted) return;
    final slug = widget.slug;
    ProviderInfo? provider;
    for (final candidate in providers) {
      if (candidate.slug == slug) provider = candidate;
    }
    if (provider == null) {
      setState(() {
        _loading = false;
        _notFound = true;
      });
      return;
    }
    final existing = provider;
    setState(() {
      _loading = false;
      _name.text = existing.name;
      _baseUrl.text = existing.baseUrl ?? '';
      _models.text = existing.modelIds.join('\n');
      _authHeader.text = existing.authHeader ?? '';
      _format = ApiFormat.tryParse(existing.apiFormat) ?? ApiFormat.openAiChat;
      _requiresKey = existing.requiresKey;
    });
  }

  /// The provider as described by the current form values.
  ProviderInfo _draft() {
    final header = _authHeader.text.trim();
    return ProviderInfo(
      slug: widget.slug ?? 'custom-draft',
      name: _name.text.trim(),
      baseUrl: _baseUrl.text.trim(),
      status: StringsFa.customProviderStatus,
      freeModelsCount: 0,
      verifiedProtocols: const <String>[],
      isCustom: true,
      apiFormat: _format.label,
      modelIds: _modelIds(),
      authHeader: header.isEmpty ? null : header,
      requiresKey: _requiresKey,
    );
  }

  List<String> _modelIds() {
    return _models.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  Future<void> _checkConnection() async {
    final baseUrl = _baseUrl.text.trim();
    if (baseUrl.isEmpty) {
      setState(() => _baseUrlError = StringsFa.customProviderBaseUrlRequired);
      return;
    }

    setState(() {
      _checking = true;
      _baseUrlError = null;
      _checkResult = null;
    });

    try {
      final auth = ProbeAuth.forProvider(_draft(), _apiKey.text.trim());
      final result = await ref.read(connectionCheckServiceProvider).check(
            baseUrl: baseUrl,
            apiFormat: _format.label,
            auth: auth,
          );
      if (!mounted) return;
      setState(() {
        _checking = false;
        _checkResult = result;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _checkResult = const ConnectionCheckResult(
          addressFound: false,
          message: StringsFa.connectionNetworkError,
        );
      });
    }
  }

  void _applySuggestedUrl() {
    final suggested = _checkResult?.suggestedBaseUrl;
    if (suggested == null) return;
    setState(() {
      _baseUrl.text = suggested;
      _baseUrlError = null;
    });
  }

  void _fillModels() {
    final models = _checkResult?.models ?? const <String>[];
    if (models.isEmpty) return;
    setState(() => _models.text = models.join('\n'));
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final baseUrl = _baseUrl.text.trim();
    final nameError =
        name.isEmpty ? StringsFa.customProviderNameRequired : null;
    final baseUrlError =
        baseUrl.isEmpty ? StringsFa.customProviderBaseUrlRequired : null;

    setState(() {
      _nameError = nameError;
      _baseUrlError = baseUrlError;
    });
    if (nameError != null || baseUrlError != null) return;

    setState(() => _saving = true);
    try {
      final saved = await ref.read(customProviderRepositoryProvider).save(
            // A retry after a failed key save updates the provider that was
            // already stored instead of creating a second one.
            slug: _savedSlug ?? widget.slug,
            name: name,
            baseUrl: baseUrl,
            apiFormat: _format.label,
            modelIds: _modelIds(),
            authHeader: _authHeader.text.trim(),
            requiresKey: _requiresKey,
          );
      _savedSlug = saved.slug;

      final key = _apiKey.text.trim();
      if (key.isNotEmpty) {
        try {
          await ref.read(keyStoreProvider).save(saved.slug, key);
        } catch (_) {
          if (!mounted) return;
          setState(() => _saving = false);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                  content: Text(StringsFa.customProviderKeySaveError)),
            );
          // The form stays open so the key can be entered again.
          return;
        }
        _apiKey.clear();
        ref.invalidate(savedKeysProvider);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(StringsFa.customProviderSaved)),
        );
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(StringsFa.customProviderSaveError)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? StringsFa.editCustomProvider
              : StringsFa.addCustomProvider,
        ),
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadFailed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            StringsFa.customProviderLoadError,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
    }
    if (_notFound) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            StringsFa.customProviderNotFound,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _IdentityCard(
          name: _name,
          baseUrl: _baseUrl,
          nameError: _nameError,
          baseUrlError: _baseUrlError,
          format: _format,
          requiresKey: _requiresKey,
          cleartextWarning: _usesCleartext,
          onFormatChanged: (value) {
            if (value == null) return;
            setState(() => _format = value);
          },
          onRequiresKeyChanged: (value) {
            setState(() => _requiresKey = value);
          },
          onBaseUrlChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        _CredentialsCard(
          apiKey: _apiKey,
          authHeader: _authHeader,
          requiresKey: _requiresKey,
        ),
        const SizedBox(height: 12),
        _ModelsCard(
          models: _models,
          modelCount: _modelIds().length,
          onFillModels: _fillModels,
          canFillModels: (_checkResult?.models.isNotEmpty ?? false),
        ),
        const SizedBox(height: 12),
        _ConnectionCard(
          checking: _checking,
          result: _checkResult,
          onCheck: _checkConnection,
          onUseSuggestedUrl: _applySuggestedUrl,
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined, size: 18),
          label: const Text(StringsFa.save),
        ),
      ],
    );
  }
}

/// Name, base URL and API format.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.name,
    required this.baseUrl,
    required this.nameError,
    required this.baseUrlError,
    required this.format,
    required this.requiresKey,
    required this.cleartextWarning,
    required this.onFormatChanged,
    required this.onRequiresKeyChanged,
    required this.onBaseUrlChanged,
  });

  final TextEditingController name;
  final TextEditingController baseUrl;
  final String? nameError;
  final String? baseUrlError;
  final ApiFormat format;
  final bool requiresKey;
  final bool cleartextWarning;
  final ValueChanged<ApiFormat?> onFormatChanged;
  final ValueChanged<bool> onRequiresKeyChanged;
  final ValueChanged<String> onBaseUrlChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: name,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: StringsFa.customProviderName,
                hintText: StringsFa.customProviderNameHint,
                errorText: nameError,
                prefixIcon: const Icon(Icons.label_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: baseUrl,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: onBaseUrlChanged,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: StringsFa.baseUrl,
                hintText: 'https://api.example.com/v1',
                errorText: baseUrlError,
                prefixIcon: const Icon(Icons.link),
              ),
            ),
            if (cleartextWarning) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_open,
                    size: 18,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      StringsFa.customProviderCleartextWarning,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.error,
                          ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<ApiFormat>(
              initialValue: format,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: StringsFa.apiFormat,
                prefixIcon: Icon(Icons.tune),
              ),
              items: [
                for (final option in ApiFormat.values)
                  DropdownMenuItem<ApiFormat>(
                    value: option,
                    child: Text(option.label),
                  ),
              ],
              onChanged: onFormatChanged,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              value: requiresKey,
              onChanged: onRequiresKeyChanged,
              title: const Text(StringsFa.customProviderRequiresKey),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
}

/// API key and custom authentication header.
class _CredentialsCard extends StatelessWidget {
  const _CredentialsCard({
    required this.apiKey,
    required this.authHeader,
    required this.requiresKey,
  });

  final TextEditingController apiKey;
  final TextEditingController authHeader;
  final bool requiresKey;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: apiKey,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: StringsFa.apiKey,
                hintText: StringsFa.apiKeyHint,
                helperText: StringsFa.customProviderKeyHint,
                helperMaxLines: 2,
                prefixIcon: Icon(Icons.key_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: authHeader,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: StringsFa.customProviderAuthHeader,
                hintText: StringsFa.customProviderAuthHeaderHint,
                helperText: StringsFa.customProviderAuthHeaderHintEmpty,
                helperMaxLines: 2,
                prefixIcon: Icon(Icons.security_outlined),
              ),
            ),
            if (!requiresKey) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      StringsFa.customProviderRequiresKey,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The hand-written model list.
class _ModelsCard extends StatelessWidget {
  const _ModelsCard({
    required this.models,
    required this.modelCount,
    required this.onFillModels,
    required this.canFillModels,
  });

  final TextEditingController models;
  final int modelCount;
  final VoidCallback onFillModels;
  final bool canFillModels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              StringsFa.customProviderModels,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: models,
              minLines: 3,
              maxLines: 6,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: InputDecoration(
                hintText: StringsFa.customProviderModelsHint,
                helperText: modelCount == 0
                    ? StringsFa.customProviderAutoModels
                    : StringsFa.freeModelsCount(modelCount),
                helperMaxLines: 2,
              ),
            ),
            if (canFillModels) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onFillModels,
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text(StringsFa.fillModels),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The connection check and its result.
class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.checking,
    required this.result,
    required this.onCheck,
    required this.onUseSuggestedUrl,
  });

  final bool checking;
  final ConnectionCheckResult? result;
  final VoidCallback onCheck;
  final VoidCallback onUseSuggestedUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final check = result;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: checking ? null : onCheck,
                  icon: checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.network_check, size: 18),
                  label: Text(
                    checking
                        ? StringsFa.checkingConnection
                        : StringsFa.checkConnection,
                  ),
                ),
                if (check?.suggestedBaseUrl != null)
                  TextButton.icon(
                    onPressed: onUseSuggestedUrl,
                    icon: const Icon(Icons.alt_route, size: 18),
                    label: const Text(StringsFa.useSuggestedUrl),
                  ),
              ],
            ),
            if (check != null) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    check.addressFound
                        ? Icons.check_circle
                        : Icons.error_outline,
                    size: 18,
                    color: check.addressFound
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (check.message != null)
                          Text(
                            check.message!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: check.addressFound
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (check.suggestedBaseUrl != null)
                          Text(
                            check.suggestedBaseUrl!,
                            key: const Key('custom-provider-suggested-url'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        if (check.technicalDetail != null &&
                            check.technicalDetail!.isNotEmpty)
                          Text(
                            check.technicalDetail!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
