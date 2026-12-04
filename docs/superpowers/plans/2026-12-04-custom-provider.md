# پیاده‌سازی قابلیت «پرووایدر دستی» — FreeLLM Finder

تاریخ: ۲۰۲۶-۱۲-۰۴
نسخهٔ هدف: `0.6.0` (versionCode `10`)
شاخه: `feature/custom-provider` (از `master`)

---

## ۱. نتیجهٔ نهایی

کاربر بتواند یک پرووایدر LLM دلخواه (مثل Ollama روی شبکهٔ خانه، LM Studio، یا هر
سرویس سازگار با OpenAI) را داخل اپ تعریف کند، کلیدش را رمز‌شده ذخیره کند، مدل‌هایش
را کشف یا دستی وارد کند، و آن را در «تست پرووایدر»، «تست همهٔ کلیدها» و صفحهٔ
«مدل‌های زنده» ببیند — بدون آنکه منطق کاتالوگ فعلی دست بخورد.

## ۲. تصمیم‌های قطعی (تأییدشده در brainstorming)

| # | تصمیم |
|---|---|
| ۱ | رویکرد **A**: پرووایدر دستی یک ردیف در DB است که با کاتالوگ **ادغام** می‌شود (نه صفحهٔ جدا) |
| ۲ | `ProviderInfo` واحد پول کل پایپ‌لاین می‌ماند؛ پرووایدر دستی هم یک `ProviderInfo` با `isCustom: true` است |
| ۳ | مدل‌ها: **هر دو** — فیلد دستی اختیاری؛ خالی ⇒ کشف از `/models` |
| ۴ | کلید API **اختیاری** است (endpointهای محلی کلید نمی‌خواهند) |
| ۵ | هدر احراز هویت: پیش‌فرض `Authorization: Bearer` + نام هدر سفارشی اختیاری |
| ۶ | کلید داخل فرم هم ذخیره می‌شود (رمز‌شده) و در صفحهٔ کلیدها هم قابل ویرایش است |
| ۷ | پرووایدرهای دستی در **کاتالوگ اصلی** ظاهر نمی‌شوند؛ فقط در پرووایدرها / کلیدها / مدل‌های زنده |
| ۸ | `http://` برای شبکهٔ محلی **باید** کار کند ⇒ cleartext در مانیفست باز می‌شود (با ریسک‌نمایی در UI) |
| ۹ | قالب API از **سه** گزینه: OpenAI Chat Completions / Gemini generateContent / Cohere v2 |
| ۱۰ | «بررسی اتصال» با نامزدسازی آدرس (`base`، `base/v1`، حذف `/v1`) انجام می‌شود |

## ۳. جریان داده

```
CustomProviders (DB) ──watch──► customProvidersProvider
                                      │
catalogProvider (Providers) ──────────┼──► effectiveProvidersProvider ──► صفحهٔ پرووایدرها
providerOverridesProvider ───────────┘                │              ──► صفحهٔ کلیدها
                                                       │              ──► تست همهٔ کلیدها
                                                       └── apiFormat ─┴──► resolveProtocol ──► آداپتور
```

## ۴. نقشهٔ فایل‌ها

### فایل‌های جدید

| فایل | مسئولیت |
|---|---|
| `lib/probe/probe_auth.dart` | نوع مقدار `ProbeAuth` (bearer / هدر سفارشی / بدون احراز هویت) |
| `lib/data/models/api_format.dart` | enum `ApiFormat` با سه قالب |
| `lib/probe/protocol_resolver.dart` | `resolveProtocol(...)` — تنها مرجع انتخاب قالب |
| `lib/data/custom_provider_repository.dart` | CRUD پرووایدرهای دستی + slug + پاک‌سازی |
| `lib/data/provider_merge.dart` | `mergeProviders(...)` — تابع خالص ادغام |
| `lib/data/custom_provider_models.dart` | ساخت `FreeModel` و `rowId` برای مدل‌های دستی |
| `lib/discovery/connection_check_service.dart` | «بررسی اتصال» با نامزدسازی آدرس |
| `lib/probe/custom_provider_probe_service.dart` | تست مدل‌های یک پرووایدر دستی |
| `lib/features/custom_provider/custom_provider_form_screen.dart` | فرم افزودن/ویرایش |

### فایل‌های تغییرکرده

| فایل | تغییر |
|---|---|
| `lib/data/models/provider_info.dart` | فیلدهای `isCustom`, `apiFormat`, `modelIds`, `authHeader`, `requiresKey` |
| `lib/data/db/app_database.dart` | جدول `CustomProviders` + مهاجرت schema ۶ → ۷ |
| `lib/probe/probe_adapter.dart` | `probe({..., required ProbeAuth auth})` به‌جای `apiKey: String` |
| `lib/probe/openai_chat_adapter.dart` | استفاده از `auth.headers` |
| `lib/probe/cohere_v2_adapter.dart` | استفاده از `auth.headers` |
| `lib/probe/gemini_native_adapter.dart` | `?key=` فقط وقتی احراز هویت دارد |
| `lib/probe/probe_service.dart` | `adapterFor` از `resolveProtocol` استفاده می‌کند |
| `lib/discovery/model_discovery_service.dart` | `discover(provider, ProbeAuth)` + احترام به `apiFormat` + میان‌بر مدل‌های دستی |
| `lib/discovery/model_probe.dart` | `probe({..., required ProbeAuth auth})` + احترام به `apiFormat` |
| `lib/discovery/all_keys_probe_service.dart` | ساخت `ProbeAuth` برای هر پرووایدر |
| `lib/providers.dart` | `customProvidersProvider` + `effectiveProvidersProvider` + `customProviderRepositoryProvider` + `connectionCheckServiceProvider` + `customProviderProbeServiceProvider` |
| `lib/features/providers/providers_screen.dart` | دکمهٔ افزودن، بج «دستی»، ویرایش/حذف، تست پرووایدر دستی |
| `lib/features/keys/keys_screen.dart` | نمایش پرووایدرهای دستی |
| `lib/features/live/live_models_screen.dart` | استفاده از `effectiveProvidersProvider` |
| `lib/backup/backup_service.dart` | بخش `customProviders` در export/import |
| `lib/app.dart` | مسیرهای `/providers/custom` و `/providers/custom/:slug` |
| `lib/l10n/strings_fa.dart` | رشته‌های فارسی جدید |
| `android/app/src/main/AndroidManifest.xml` | `android:usesCleartextTraffic="true"` |

## ۵. تسک‌ها

> هر تسک با TDD انجام می‌شود: اول تست قرمز، بعد کمترین کد برای سبز، بعد `flutter analyze`، بعد commit.
> پیش از شروع هر تسک، متغیرهای محیطی زیر را در همان ترمینال ست کن:
>
> ```bash
> export PATH="/root/flutter/bin:$PATH"
> export FLUTTER_STORAGE_BASE_URL=https://storage.googleapis.com
> export PUB_HOSTED_URL=https://pub.flutter-io.cn
> export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
> export ANDROID_HOME=/opt/android-sdk
> ```

---

### Task 0 — آماده‌سازی

1. `git checkout -b feature/custom-provider`
2. `flutter test` ⇒ باید ۱۷۱ تست سبز باشد (خطای پایه).
3. `flutter analyze` ⇒ بدون issue.

---

### Task 1 — نوع `ProbeAuth`

**هدف:** احراز هویت به‌صورت مقدار (value type) مدل شود تا «بدون کلید» و «هدر سفارشی» ممکن باشد.

**فایل جدید:** `lib/probe/probe_auth.dart`
**تست جدید:** `test/probe/probe_auth_test.dart`

این فایل به `package:freellm_finder/data/models/provider_info.dart` import می‌شود
(برای `ProbeAuth.forProvider`).

```dart
class ProbeAuth {
  const ProbeAuth({required this.apiKey, this.headerName, this.headerValue});

  /// No authentication header is sent (local endpoints without a key).
  const ProbeAuth.none()
      : apiKey = '',
        headerName = null,
        headerValue = null;

  /// `Authorization: Bearer <apiKey>`.
  factory ProbeAuth.bearer(String apiKey) => ProbeAuth(
        apiKey: apiKey,
        headerName: 'Authorization',
        headerValue: 'Bearer $apiKey',
      );

  /// A custom header, e.g. `x-api-key: <apiKey>`.
  factory ProbeAuth.header(String name, String apiKey) => ProbeAuth(
        apiKey: apiKey,
        headerName: name,
        headerValue: apiKey,
      );

  /// Builds the auth for [provider] from its stored [apiKey].
  factory ProbeAuth.forProvider(ProviderInfo provider, String? apiKey) {
    if (!provider.requiresKey || apiKey == null || apiKey.trim().isEmpty) {
      return const ProbeAuth.none();
    }
    final header = provider.authHeader?.trim();
    if (header == null || header.isEmpty) return ProbeAuth.bearer(apiKey.trim());
    return ProbeAuth.header(header, apiKey.trim());
  }

  /// The raw key. The Gemini endpoint carries it in the query string.
  final String apiKey;

  /// The auth header name, or null when no auth is sent.
  final String? headerName;

  /// The auth header value, or null when no auth is sent.
  final String? headerValue;

  /// Whether no authentication is sent at all.
  bool get isAnonymous => headerName == null;

  /// The headers to send with the request.
  Map<String, String> get headers => headerName == null
      ? const <String, String>{}
      : <String, String>{headerName!: headerValue!};
}
```

**تست‌ها (نام‌های دقیق):**
- `bearer auth sends an Authorization header`
- `custom header auth sends the named header`
- `anonymous auth sends no header`
- `forProvider returns none when the provider needs no key`
- `forProvider uses the custom header when the provider defines one`

**commit:** `feat(probe): add ProbeAuth value type`

---

### Task 2 — آداپتورها `ProbeAuth` را می‌گیرند

**هدف:** سه آداپتور بتوانند بدون کلید یا با هدر سفارشی کار کنند.

1. `lib/probe/probe_adapter.dart`: امضای متد را عوض کن:
   ```dart
   Future<ProbeResult> probe({
     required String baseUrl,
     required String modelId,
     required ProbeAuth auth,
   });
   ```
2. `lib/probe/openai_chat_adapter.dart`: `headers: auth.headers`
3. `lib/probe/cohere_v2_adapter.dart`: `headers: auth.headers`
4. `lib/probe/gemini_native_adapter.dart`: فقط وقتی `!auth.isAnonymous` پارامتر `key` به query اضافه شود:
   ```dart
   final uri = auth.isAnonymous
       ? Uri.parse(joinProbeUrl(baseUrl, '/models/$modelId:generateContent'))
       : Uri.parse(joinProbeUrl(baseUrl, '/models/$modelId:generateContent'))
           .replace(queryParameters: <String, String>{'key': auth.apiKey});
   ```
5. `test/probe/adapters_test.dart`: همهٔ `apiKey: 'sk-test-123'` را به `auth: ProbeAuth.bearer('sk-test-123')` تبدیل کن.

**تست‌های جدید (در `test/probe/adapters_test.dart`):**
- `sends no auth header when the endpoint needs no key` ⇒ هدر `authorization` وجود ندارد
- `sends a custom auth header` ⇒ هدر `x-api-key` برابر `sk-test-123`
- `omits the key query parameter for anonymous Gemini auth` ⇒ `request.options.uri.queryParameters` خالی است

**commit:** `feat(probe): let adapters authenticate flexibly`

---

### Task 3 — `ApiFormat` و حل‌کنندهٔ پروتکل

**هدف:** فقط یک مرجع برای انتخاب قالب API وجود داشته باشد.

**فایل جدید:** `lib/data/models/api_format.dart`
```dart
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
```

**فایل جدید:** `lib/probe/protocol_resolver.dart`
```dart
/// The wire protocol used to talk to a provider.
enum ProviderProtocol { openAi, gemini, cohere }

/// Resolves the protocol for a provider.
///
/// An explicit [apiFormat] always wins. Otherwise the provider slug and the
/// catalog's verified protocols decide, exactly as before this feature.
ProviderProtocol resolveProtocol({
  String? apiFormat,
  required String providerSlug,
  List<String> verifiedProtocols = const <String>[],
}) {
  final format = apiFormat?.toLowerCase() ?? '';
  if (format.contains('gemini') || format.contains('generatecontent')) {
    return ProviderProtocol.gemini;
  }
  if (format.contains('cohere')) return ProviderProtocol.cohere;
  if (format.contains('openai')) return ProviderProtocol.openAi;

  final slug = providerSlug.toLowerCase();
  final protocols = verifiedProtocols.join(' ').toLowerCase();
  if (slug == 'google-gemini' ||
      protocols.contains('gemini') ||
      protocols.contains('generatecontent')) {
    return ProviderProtocol.gemini;
  }
  if (slug == 'cohere' || protocols.contains('cohere')) {
    return ProviderProtocol.cohere;
  }
  return ProviderProtocol.openAi;
}
```

**تست جدید:** `test/probe/protocol_resolver_test.dart`
- `an explicit api format wins over the provider slug`
- `the google-gemini slug still resolves to gemini`
- `the cohere slug still resolves to cohere`
- `unknown providers fall back to the OpenAI protocol`

**commit:** `feat(probe): centralize API protocol resolution`

---

### Task 4 — `ProviderInfo` برای پرووایدر دستی آماده می‌شود

**فایل:** `lib/data/models/provider_info.dart`

فیلدهای جدید (همه با مقدار پیش‌فرض تا کد موجود بشکند نخورد):
```dart
this.isCustom = false,
this.apiFormat,
this.modelIds = const <String>[],
this.authHeader,
this.requiresKey = true,
```
`copyWith`، `operator ==`، `hashCode` و `toString` هم به‌روزرسانی شوند.

**تست جدید:** `test/data/provider_info_test.dart`
- `a catalog provider keeps the custom defaults`
- `copyWith replaces the custom fields`
- `equality includes the custom fields`

**commit:** `feat(data): extend ProviderInfo for custom providers`

---

### Task 5 — جدول `CustomProviders` و مهاجرت DB

**فایل:** `lib/data/db/app_database.dart`

```dart
/// User-defined providers that are not part of the bundled catalog.
@DataClassName('CustomProviderRow')
class CustomProviders extends Table {
  TextColumn get slug => text()();
  TextColumn get name => text()();
  TextColumn get baseUrl => text()();
  TextColumn get apiFormat => text()();
  TextColumn get modelIds => text()();
  TextColumn get authHeader => text().nullable()();
  BoolColumn get requiresKey => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {slug};
}
```
- در `@DriftDatabase(tables: [...])` اضافه شود.
- `schemaVersion` از ۶ به **۷**.
- مهاجرت: `if (from < 7) { await m.createTable(customProviders); }`

سپس:
```bash
dart run build_runner build --delete-conflicting-outputs
```

**تست جدید:** `test/data/custom_providers_db_test.dart`
- `stores and reads a custom provider row`
- `deletes a custom provider row`
- `the schema version is 7`

**commit:** `feat(db): add CustomProviders table`

---

### Task 6 — `CustomProviderRepository`

**فایل جدید:** `lib/data/custom_provider_repository.dart`

```dart
/// Stores, loads and deletes the user's custom providers.
class CustomProviderRepository {
  CustomProviderRepository({required AppDatabase db, required KeyStore keys});

  /// Emits every custom provider.
  Stream<List<ProviderInfo>> watch();

  /// Inserts or updates a custom provider and returns the stored value.
  Future<ProviderInfo> save({
    required String name,
    required String baseUrl,
    required String apiFormat,
    required List<String> modelIds,
    String? authHeader,
    bool requiresKey = true,
    String? slug,
  });

  /// Deletes a custom provider with its key and probe history.
  Future<void> delete(String slug);

  /// Builds a unique slug for [name].
  ///
  /// The slug is `custom-<ascii-name>`; duplicates get a `-2`, `-3`, ... suffix.
  static String buildSlug(String name, Set<String> existingSlugs);
}
```

قواعد slug:
- حروف لاتین کوچک و ارقام نگه داشته می‌شوند، بقیه به `-` تبدیل می‌شود، `-`‌های تکراری حذف و لبه‌ها trim می‌شود.
- اگر نتیجه خالی بود ⇒ `custom-provider`.
- اگر slug تکراری بود ⇒ `custom-<base>-2`, `-3`, ...

قواعد `delete` (همه در یک عملیات):
- حذف ردیف از `CustomProviders`
- حذف ردیف‌های `LiveModels` با آن `providerSlug`
- حذف ردیف‌های `Probes` که `rowId` آن‌ها با `custom:<slug>:` شروع می‌شود
- حذف کلید از `KeyStore`

**تست جدید:** `test/data/custom_provider_repository_test.dart`
- `saving a custom provider emits it`
- `the slug is unique per name`
- `deleting removes the key, the live models and the probe history`

**commit:** `feat(data): add CustomProviderRepository`

---

### Task 7 — ادغام کاتالوگ و پرووایدرهای دستی

**فایل جدید:** `lib/data/provider_merge.dart`
```dart
/// Merges catalog providers, custom providers and base-URL overrides.
///
/// Catalog providers come first, custom providers last. An override replaces
/// the base URL of the provider with the same slug; overrides for unknown
/// slugs are ignored.
List<ProviderInfo> mergeProviders({
  required List<ProviderInfo> catalog,
  required List<ProviderInfo> custom,
  Map<String, String> overrides = const <String, String>{},
});
```

**فایل:** `lib/providers.dart` — سه provider جدید:
```dart
/// The user's custom providers.
final customProvidersProvider = StreamProvider<List<ProviderInfo>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.customProviders).watch().map(
        (rows) => rows.map(_customProviderFromRow).toList(),
      );
});

/// Catalog providers plus the user's custom providers, with overrides applied.
final effectiveProvidersProvider = Provider<List<ProviderInfo>>((ref) {
  final catalog =
      ref.watch(catalogProvider).valueOrNull?.providers ?? const <ProviderInfo>[];
  final custom =
      ref.watch(customProvidersProvider).valueOrNull ?? const <ProviderInfo>[];
  final overrides =
      ref.watch(providerOverridesProvider).valueOrNull ?? const <String, String>{};
  return mergeProviders(catalog: catalog, custom: custom, overrides: overrides);
});
```
`_customProviderFromRow` در `lib/data/custom_provider_repository.dart` به‌صورت `static` زندگی می‌کند تا یک منبع حقیقت داشته باشیم.

**تست جدید:** `test/data/provider_merge_test.dart`
- `custom providers are appended after the catalog providers`
- `an override replaces the base URL`
- `an override for an unknown slug is ignored`

**commit:** `feat(data): merge custom providers into the provider list`

---

### Task 8 — کشف مدل با احراز هویت قابل‌انعطاف

**فایل:** `lib/discovery/model_discovery_service.dart`

1. امضا: `Future<DiscoveryResult> discover(ProviderInfo provider, ProbeAuth auth)`
2. میان‌بر مدل‌های دستی — **بدون** هیچ درخواست شبکه:
   ```dart
   if (provider.isCustom && provider.modelIds.isNotEmpty) {
     return DiscoveryResult(
       models: provider.modelIds.map((id) => DiscoveredModel(id: id)).toList(),
     );
   }
   ```
3. `_protocolFor` جایگزین شود با:
   ```dart
   switch (resolveProtocol(
     apiFormat: provider.apiFormat,
     providerSlug: provider.slug,
     verifiedProtocols: provider.verifiedProtocols,
   )) { ... }
   ```
4. هدرها: برای OpenAI/Cohere از `auth.headers`؛ برای Gemini فقط وقتی `!auth.isAnonymous` پارامتر `key`.

**تست:** `test/discovery/model_discovery_service_test.dart` — امضای `discover` به‌روزرسانی و این تست‌ها اضافه شود:
- `manual model IDs skip the network request`
- `an explicit api format selects the endpoint`
- `anonymous discovery sends no auth header`

**commit:** `feat(discovery): support custom provider model discovery`

---

### Task 9 — `ModelProbe` و «تست همهٔ کلیدها»

**فایل:** `lib/discovery/model_probe.dart`
```dart
Future<ProbeResult> probe({
  required ProviderInfo provider,
  required String modelId,
  required ProbeAuth auth,
})
```
`_adapterFor` با `resolveProtocol` کار می‌کند (و `provider.apiFormat` را اول نگاه می‌کند).

**فایل:** `lib/discovery/all_keys_probe_service.dart`
```dart
final key = await _keys.read(provider.slug);
final auth = ProbeAuth.forProvider(provider, key);
final discovery = await _discovery.discover(provider, auth);
...
final result = await _probe.probe(provider: provider, modelId: discovered.id, auth: auth);
```
- پرووایدرهایی که کلید ندارند ولی `requiresKey == false` هستند هم **باید** تست شوند ⇒ شرط انتخاب پرووایدرها از
  «کلید دارد» به «کلید دارد یا کلید لازم نیست» تغییر کند.

**تست جدید:** `test/discovery/model_probe_test.dart`
- `uses the Gemini adapter when the provider declares the Gemini format`
- `uses the Cohere adapter when the provider declares the Cohere format`
- `uses the OpenAI adapter by default`

**تست جدید/به‌روزشده:** `test/discovery/all_keys_probe_service_test.dart`
- `providers that need no key are still tested`
- `_FakeDiscovery`/`_FakeProbe` با امضای جدید به‌روزرسانی شوند.

**commit:** `feat(discovery): probe custom providers without a key`

---

### Task 10 — «بررسی اتصال»

**فایل جدید:** `lib/discovery/connection_check_service.dart`
```dart
/// The outcome of checking a provider's base URL.
class ConnectionCheckResult {
  const ConnectionCheckResult({
    required this.addressFound,
    this.suggestedBaseUrl,
    this.httpStatus,
    this.models = const <String>[],
    this.message,
    this.technicalDetail,
  });

  /// Whether one of the candidate URLs reached a model endpoint.
  final bool addressFound;

  /// The candidate that worked, to be written back into the form.
  final String? suggestedBaseUrl;

  /// The HTTP status of the successful (or first failing) request.
  final int? httpStatus;

  /// Model IDs found in the `/models` response.
  final List<String> models;

  /// A Persian, user-facing message. Never contains the API key.
  final String? message;

  /// Redacted technical detail.
  final String? technicalDetail;
}

/// Checks whether a base URL points at a working model endpoint.
class ConnectionCheckService {
  ConnectionCheckService({
    required Dio dio,
    Duration timeout = const Duration(seconds: 15),
  });

  /// Tries `<base>`, `<base>/v1` and `<base>` without a trailing `/v1`.
  Future<ConnectionCheckResult> check({
    required String baseUrl,
    required String apiFormat,
    required ProbeAuth auth,
  });
}
```

قواعد:
- نامزدها به‌ترتیب: base بدون `/v1` انتهایی ⇒ base ⇒ base + `/v1` ⇒ base بدون `/v1`.
  (هر base فقط یک‌بار در فهرست بیاید.)
- برای هر نامزد: `GET <candidate>/models` با `validateStatus: (_) => true`.
- `200` ⇒ `addressFound: true`، مدل‌ها از شکل پاسخ parse می‌شوند
  (OpenAI: `data[].id`، Gemini/Cohere: `models[].name`).
- `401`/`403` ⇒ `addressFound: true` (آدرس درست است، کلید غلط/نداری) + پیام «کلید نامعتبر».
- `404` ⇒ نامزد بعدی امتحان شود.
- خطای شبکه ⇒ نامزد بعدی امتحان شود؛ `technicalDetail` از `DioException` ساخته شود.
- اگر هیچ نامزدی جواب نداد ⇒ `addressFound: false` + پیام خطای شبکه/DNS.

**تست جدید:** `test/discovery/connection_check_service_test.dart` (با `FakeHttpClientAdapter`)
- `a working base URL returns the discovered models`
- `a missing v1 suffix is detected`
- `a 401 means the address is correct but the key is wrong`
- `a DNS failure is reported as a network error`

**commit:** `feat(discovery): add provider connection check`

---

### Task 11 — تست پرووایدر دستی

**فایل جدید:** `lib/data/custom_provider_models.dart`
```dart
/// The probe-history row ID for a custom provider's model.
String customProviderProbeRowId(String providerSlug, String modelId) =>
    'custom:$providerSlug:$modelId';

/// Builds the catalog-shaped row for a custom provider's model.
FreeModel customProviderModel(ProviderInfo provider, String modelId) => FreeModel(
      rowId: customProviderProbeRowId(provider.slug, modelId),
      providerSlug: provider.slug,
      providerName: provider.name,
      displayName: modelId,
      detailPath: '',
      modalities: const <String>{'text'},
      noCreditCard: true,
      verified: false,
      free: true,
      statusText: 'Custom',
    );
```

**فایل جدید:** `lib/probe/custom_provider_probe_service.dart`
```dart
/// Probes the models of a user-defined provider.
class CustomProviderProbeService {
  CustomProviderProbeService({
    required KeyStore keys,
    required ModelDiscoveryService discovery,
    required ModelProbe probe,
  });

  /// Probes up to ten models of [provider].
  Future<ProviderProbeSummary> run({
    required ProviderInfo provider,
    void Function(int done, int total)? onProgress,
  });
}
```
رفتار:
- کلید از `KeyStore` خوانده و `ProbeAuth.forProvider` ساخته می‌شود.
- مدل‌ها: `provider.modelIds` اگر خالی نبود، وگرنه `discovery.discover(provider, auth)`.
- حداکثر ۱۰ مدل؛ روی `429` متوقف می‌شود (مثل مسیر کاتالوگ).
- هر نتیجه در جدول `Probes` با `rowId = custom:<slug>:<modelId>` ثبت می‌شود.

**تست جدید:** `test/probe/custom_provider_probe_service_test.dart`
- `manual model IDs are probed without discovery`
- `a missing key is not an error when the provider needs no key`
- `the batch stops on a 429`

**commit:** `feat(probe): add custom provider probe service`

---

### Task 12 — فرم «افزودن پرووایدر دستی»

**فایل جدید:** `lib/features/custom_provider/custom_provider_form_screen.dart`
```dart
/// Form for adding or editing a user-defined provider.
class CustomProviderFormScreen extends ConsumerStatefulWidget {
  const CustomProviderFormScreen({super.key, this.slug});

  /// The provider to edit, or null to create a new one.
  final String? slug;
}
```

فیلدها:
| فیلد | کنترل | اجباری |
|---|---|---|
| نام پرووایدر | `TextField` | ✅ |
| آدرس پایه | `TextField` (monospace) | ✅ |
| قالب API | `DropdownButtonFormField<ApiFormat>` | ✅ |
| مدل‌ها (هر خط یکی) | `TextField` چندخطی | ⭕ خالی ⇒ کشف خودکار |
| کلید API | `TextField` با `obscureText: true` | ⭕ |
| نام هدر سفارشی | `TextField` | ⭕ |
| نیاز به کلید | `SwitchListTile` | ✅ (پیش‌فرض روشن) |

دکمه‌ها:
- **«بررسی اتصال»** ⇒ `connectionCheckServiceProvider.check(...)`؛ نتیجه نمایش داده می‌شود
  (آدرس پیشنهادی، تعداد مدل‌ها، یا خطای دقیق). اگر مدل‌ها کشف شدند، دکمهٔ
  «پر کردن فهرست مدل‌ها» مدل‌ها را در فیلد مدل‌ها می‌نشاند.
- **«ذخیره»** ⇒ `customProviderRepositoryProvider.save(...)`؛ اگر کلیدی وارد شده بود
  `keyStoreProvider.save(slug, key)`؛ سپس `context.pop()`.

مسیرها در `lib/app.dart`:
```dart
GoRoute(
  path: '/providers/custom',
  builder: (context, state) => const CustomProviderFormScreen(),
),
GoRoute(
  path: '/providers/custom/:slug',
  builder: (context, state) => CustomProviderFormScreen(
    slug: Uri.decodeComponent(state.pathParameters['slug'] ?? ''),
  ),
),
```

**رشته‌های فارسی:** همهٔ متن‌ها در `lib/l10n/strings_fa.dart` اضافه شوند (هیچ متن فارسی داخل ویجت‌ها نوشته نشود).

**تست جدید:** `test/widget/custom_provider_form_test.dart`
- `the form saves a custom provider`
- `the connection check suggests a working base URL`
- `a blank name blocks saving`

**commit:** `feat(ui): add the custom provider form`

---

### Task 13 — صفحهٔ پرووایدرها

**فایل:** `lib/features/providers/providers_screen.dart`

1. لیست از `effectiveProvidersProvider` خوانده شود (به‌جای `snapshot.providers`).
2. دکمهٔ **＋** در `AppBar` ⇒ `context.push('/providers/custom')`.
3. برای پرووایدرهای دستی:
   - بج **«دستی»** کنار نام
   - نمایش تعداد مدل‌ها (`modelIds.length` یا «کشف خودکار»)
   - دکمهٔ «ویرایش» ⇒ `context.push('/providers/custom/<slug>')`
   - دکمهٔ «حذف» ⇒ دیالوگ تأیید ⇒ `customProviderRepositoryProvider.delete(slug)`
   - دکمهٔ «تست پرووایدر» ⇒ `customProviderProbeServiceProvider.run(provider: provider)`
     (به‌جای `providerProbeServiceProvider` برای پرووایدرهای دستی)
4. برای پرووایدرهای دستی «دریافت کلید» نمایش داده نشود.

**تست:** `test/widget/providers_screen_test.dart` — گسترش:
- `custom providers show a manual badge`
- `the add button opens the custom provider form`
- `deleting a custom provider asks for confirmation`

**commit:** `feat(ui): show custom providers on the providers screen`

---

### Task 14 — صفحهٔ کلیدها

**فایل:** `lib/features/keys/keys_screen.dart`
- لیست از `effectiveProvidersProvider` خوانده شود.
- پرووایدرهای دستی با بج «دستی» مشخص شوند.
- رفتار ذخیره/حذف کلید یکسان بماند (کلید هرگز نمایش داده نشود).

**تست:** `test/widget/keys_screen_test.dart` — `custom providers appear in the keys list`.

**commit:** `feat(ui): manage keys for custom providers`

---

### Task 15 — «تست همهٔ کلیدها» و «مدل‌های زنده»

**فایل:** `lib/features/live/live_models_screen.dart`
- در `_run` به‌جای `snapshot.providers` از `effectiveProvidersProvider` استفاده شود.
- نگاشت نام پرووایدر برای نمایش، از `effectiveProvidersProvider` بیاید (تا نام پرووایدرهای دستی هم دیده شود).

**commit:** `feat(discovery): include custom providers in the all-keys run`

---

### Task 16 — پشتیبان‌گیری

**فایل:** `lib/backup/backup_service.dart`
- `export` بخش `customProviders` را اضافه کند: نام، آدرس، قالب، مدل‌ها، هدر، `requiresKey`
  (**بدون** کلید).
- `import` آن‌ها را برگرداند (upsert بر اساس slug).

**تست:** `test/backup/backup_service_test.dart`
- `export/import round-trips custom providers`
- `the exported custom providers never contain the API key`

**commit:** `feat(backup): back up custom providers`

---

### Task 17 — شبکهٔ محلی (`http://`)

**فایل:** `android/app/src/main/AndroidManifest.xml`
```xml
<application
    android:label="FreeLLM Finder"
    android:name="${applicationName}"
    android:icon="@mipmap/ic_launcher"
    android:usesCleartextTraffic="true">
```
با کامنت توضیحی: endpointهای محلی (Ollama / LM Studio) روی `http://` هستند و
اندروید به‌صورت پیش‌فرض ترافیک cleartext را در `targetSdk 36` مسدود می‌کند.

در فرم هم یک راهنمای کوتاه نمایش داده شود: کلیدی که با `http://` فرستاده می‌شود
در مسیر شبکه رمزنگاری نمی‌شود.

**تست:** `test/android_manifest_test.dart`
- `the main Android manifest permits cleartext traffic for local endpoints`

**commit:** `feat(android): allow cleartext traffic for local endpoints`

---

### Task 18 — تست نهایی، نسخه و انتشار

1. `flutter analyze` ⇒ بدون issue
2. `flutter test` ⇒ همهٔ تست‌ها سبز
3. `flutter build apk --release` ⇒ موفق (در صورت شکست Gradle، یک‌بار دیگر اجرا کن)
4. نسخه در `pubspec.yaml` ⇒ `version: 0.6.0+10` و در `lib/app_version.dart` ⇒ `const String appVersion = '0.6.0';`
5. `cp build/app/outputs/flutter-apk/app-release.apk /root/FreeLLM-Finder-v0.6.0.apk`
6. بررسی مجوزها و نسخه با `aapt`:
   - `uses-permission: name='android.permission.INTERNET'`
   - `versionName='0.6.0'`, `versionCode='10'`
7. `git add -A && git commit -m "feat: custom providers"`، `git push origin feature/custom-provider`
8. `git checkout master && git merge --no-ff feature/custom-provider && git push origin master`
9. `git tag v0.6.0 && git push origin v0.6.0`
10. `gh release create v0.6.0 /root/FreeLLM-Finder-v0.6.0.apk --title "v0.6.0 — پرووایدر دستی" --notes-file <file>`

---

## ۶. چک‌لیست پایانی

- [ ] کلید API هیچ‌جا نمایش داده نمی‌شود (فرم هم بعد از ذخیره پاک می‌شود)
- [ ] هیچ متن فارسی خارج از `StringsFa` نوشته نشده
- [ ] `flutter analyze` بدون issue و همهٔ تست‌ها سبز
- [ ] APK ریلیز مجوز `INTERNET` و `usesCleartextTraffic` را دارد
- [ ] پرووایدرهای دستی در کاتالوگ اصلی ظاهر نمی‌شوند
- [ ] حذف پرووایدر دستی: رکورد + کلید + مدل‌های زنده + تاریخچه پاک می‌شود
- [ ] پشتیبان‌گیری کلید پرووایدرهای دستی را **بدون** کلید ذخیره می‌کند
