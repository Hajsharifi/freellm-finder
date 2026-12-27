/// Persian (fa) UI strings.
///
/// The app is Persian-first and right-to-left, so strings live in one small
/// hand-written class instead of generated `intl` resources.
library;

import 'package:freellm_finder/data/models/capability.dart';

class StringsFa {
  const StringsFa._();

  static const appName = 'FreeLLM Finder';
  static const searchHint = 'جست‌وجوی مدل…';
  static const filter = 'فیلتر';
  static const filters = 'فیلترها';
  static const noCreditCard = 'بدون کارت اعتباری';
  static const noCreditCardShort = 'بدون کارت';
  static const verifiedOnly = 'فقط تأییدشده';
  static const verified = 'تأییدشده';
  static const provider = 'پرووایدر';
  static const providers = 'پرووایدرها';
  static const customProviderStatus = 'دستی';
  static const addCustomProvider = 'افزودن پرووایدر دستی';
  static const editCustomProvider = 'ویرایش پرووایدر دستی';
  static const customProviderName = 'نام پرووایدر';
  static const customProviderNameHint = 'مثلاً Ollama';
  static const customProviderModels = 'مدل‌ها';
  static const customProviderModelsHint =
      'هر خط یک شناسهٔ مدل؛ خالی بگذارید تا خودکار کشف شود';
  static const customProviderAutoModels = 'کشف خودکار';
  static const customProviderAuthHeader = 'نام هدر احراز هویت';
  static const customProviderAuthHeaderHint = 'مثلاً x-api-key';
  static const customProviderAuthHeaderHintEmpty =
      'خالی بگذارید تا از Authorization: Bearer استفاده شود';
  static const customProviderRequiresKey = 'این پرووایدر به کلید نیاز دارد';
  static const customProviderKeyHint =
      'برای تغییر کلید، مقدار تازه را وارد کنید؛ در غیر این صورت کلید ذخیره‌شده می‌ماند';
  static const customProviderNameRequired = 'نام پرووایدر را وارد کنید';
  static const customProviderBaseUrlRequired = 'آدرس پایه را وارد کنید';
  static const customProviderSaved = 'پرووایدر دستی ذخیره شد';
  static const customProviderSaveError = 'ذخیرهٔ پرووایدر دستی ممکن نشد';
  static const customProviderKeySaveError =
      'پرووایدر ذخیره شد، اما کلید ذخیره نشد. دوباره تلاش کن.';
  static const customProviderLoadError = 'بارگذاری پرووایدر دستی ممکن نشد';
  static const customProviderCleartextWarning =
      'کلیدی که با http:// فرستاده می‌شود در مسیر شبکه رمزنگاری نمی‌شود.';
  static const customProviderNotFound = 'پرووایدر دستی پیدا نشد';
  static const deleteCustomProvider = 'حذف پرووایدر دستی';
  static const deleteCustomProviderConfirm =
      'این پرووایدر دستی، کلید آن و نتایج تستش حذف می‌شوند. ادامه می‌دهید؟';
  static const customProviderDeleted = 'پرووایدر دستی حذف شد';
  static const customProviderDeleteError = 'حذف پرووایدر دستی ممکن نشد';
  static const customProviderDeleteKeyLostError =
      'پرووایدر حذف نشد و کلید هم ذخیره نشد — کلید را دوباره وارد کن';
  static const checkConnection = 'بررسی اتصال';
  static const checkingConnection = 'در حال بررسی…';
  static const fillModels = 'پر کردن فهرست مدل‌ها';
  static const useSuggestedUrl = 'استفاده از این آدرس';
  static const modality = 'مودالیتی';
  static const clearFilters = 'پاک کردن فیلترها';
  static const noResults = 'مدلی پیدا نشد';
  static const noResultsHint = 'عبارت جست‌وجو یا فیلترها را تغییر دهید.';
  static const staleData = 'داده‌ها ممکن است قدیمی باشند';
  static const catalogFresh = 'داده به‌روز';
  static const lastUpdated = 'آخرین به‌روزرسانی';
  static const clearSearch = 'پاک کردن جست‌وجو';
  static const close = 'بستن';
  static const apply = 'اعمال';
  static const retry = 'تلاش دوباره';
  static const loading = 'در حال بارگذاری…';
  static const loadError = 'بارگذاری کاتالوگ ممکن نشد';
  static const contextWindow = 'پنجرهٔ زمینه';
  static const score = 'امتیاز';
  static const modelDetail = 'جزئیات مدل';
  static const apiKeys = 'کلیدهای API';
  static const apiKey = 'کلید API';
  static const apiKeyHint = 'کلید را اینجا وارد کنید';
  static const save = 'ذخیره';
  static const delete = 'حذف';
  static const saved = 'ذخیره شده';
  static const keyRequired = 'کلید API را وارد کنید';
  static const keySaved = 'کلید ذخیره شد';
  static const keyDeleted = 'کلید حذف شد';
  static const keySaveError = 'ذخیرهٔ کلید ممکن نشد';
  static const keyDeleteError = 'حذف کلید ممکن نشد';
  static const keysEmpty = 'پرووایدری برای مدیریت کلید وجود ندارد';
  static const keysEmptyHint =
      'پس از بارگذاری کاتالوگ، کلید پرووایدرها را اینجا ذخیره کنید.';
  static const keysSecurityNote =
      'کلیدها به‌صورت امن روی دستگاه ذخیره می‌شوند و هرگز نمایش داده نمی‌شوند.';
  static const history = 'تاریخچه';
  static const historyEmpty = 'هنوز تستی انجام نشده است';
  static const historyEmptyHint =
      'برای شروع، یک مدل را باز کنید و دکمهٔ تست را بزنید.';
  static const comingSoon = 'این بخش در نسخه‌های بعدی ساخته می‌شود.';
  static const noModels = 'هنوز مدلی در کاتالوگ نیست';
  static const noModelsHint = 'برای دریافت کاتالوگ، صفحه را به پایین بکشید.';
  static const modelNotFound = 'مدل پیدا نشد';
  static const modelNotFoundHint = 'این مدل در کاتالوگ ذخیره‌شده نیست.';
  static const getApiKey = 'دریافت کلید';
  static const test = 'تست';
  static const freellmPage = 'صفحهٔ freellm';
  static const apiDetails = 'جزئیات API';
  static const apiDetailsUnavailable = 'جزئیات API در دسترس نیست';
  static const baseUrl = 'آدرس پایه';
  static const modelId = 'شناسهٔ مدل';
  static const apiFormat = 'قالب API';
  static const rateLimit = 'محدودیت نرخ';
  static const status = 'وضعیت';
  static const releasedAt = 'تاریخ انتشار';
  static const modalities = 'مودالیتی‌ها';
  static const testComingSoon = 'تست در نسخهٔ بعدی فعال می‌شود.';
  static const testUnavailableCloudflare =
      'تست برای Cloudflare Workers AI در دسترس نیست؛ این پرووایدر به '
      'شناسهٔ حساب نیاز دارد.';
  static const testUnavailableAion =
      'تست برای Aion Labs در دسترس نیست؛ API آن با OpenAI سازگار نیست.';
  static const openLinkError = 'باز کردن پیوند ممکن نشد';

  static const probeSuccess = '✓ پاسخ دریافت شد';
  static const probeInvalidKey = 'کلید نامعتبر است';
  static const probeNoAccess = 'دسترسی به این سرویس با این کلید ممکن نیست';
  static const probeModelNotFound = 'این مدل در سرویس پیدا نشد';
  static const probeEndpointOrModel =
      'آدرس پایه یا مدل درست نیست؛ مسیر endpoint و شناسهٔ مدل را بررسی کنید';
  static const probeRateLimited = 'محدودیت نرخ';
  static const probeTimeout = 'زمان پاسخ به پایان رسید';
  static const probeNetworkError = 'ارتباط با پرووایدر ممکن نشد';
  static const probeMalformed = 'پاسخ نامعتبر از پرووایدر';
  static const probeUnknownError = 'خطای نامشخص در تست مدل';
  static const probeMissingKey = 'کلید API ثبت نشده است';
  static const probeUnsupported = 'تست برای این پرووایدر پشتیبانی نمی‌شود';
  static const probeErrorPrefix = '✗ خطا';

  /// How many probed models of a provider did not answer.
  static String probeFailedCount(int count) => '$count مدل تست شد و جواب نداد';

  /// How many of the available models the batch cap selected.
  static String probeTruncated(int selected, int available) =>
      'فقط $selected مدل از $available مدل انتخاب شد';

  /// The batch was stopped by the provider's rate limit.
  static String probeStoppedByRateLimit(int tested) =>
      'به‌خاطر محدودیت نرخ (429) بعد از $tested مدل متوقف شد';

  /// The batch was stopped because the provider stopped answering.
  static String probeStoppedUnreachable(int tested) =>
      'به‌خاطر پاسخ ندادن پرووایدر بعد از $tested مدل متوقف شد';
  static const manageKeys = 'مدیریت کلیدها';
  static const technicalDetails = 'جزئیات فنی';
  static const probeStage = 'مرحله';
  static const probeHttpStatus = 'کد وضعیت HTTP';
  static const probeEndpoint = 'آدرس درخواست';
  static const probeTechnicalDetail = 'جزئیات فنی';
  static const probeStageDetail = 'دریافت جزئیات API';
  static const probeStageKey = 'کلید API';
  static const probeStageAdapter = 'انتخاب آداپتر';
  static const probeStageRequest = 'ارسال درخواست';
  static const probeStageResponse = 'پاسخ پرووایدر';
  static const testNeedsKey =
      'برای تست، ابتدا کلید این پرووایدر را در تنظیمات وارد کن';
  static const detailFetchFailed =
      'دریافت جزئیات API از freellm.net ناموفق بود';
  static const baseUrlMissing =
      'آدرس پایهٔ این پرووایدر در کاتالوگ نیست؛ کاتالوگ را به‌روزرسانی کن';

  static const settings = 'تنظیمات';
  static const network = 'شبکه';
  static const httpProxy = 'پروکسی HTTP';
  static const networkDiagnostics = 'تشخیص شبکه';
  static const diagIntro =
      'چهار مرحله را جدا تست می‌کند: DNS سیستم، DoH، TCP، و HTTPS.';
  static const diagRun = 'شروع تست';
  static const diagRunning = 'در حال اجرا…';
  static const diagSystemDns = 'DNS سیستم';
  static const diagDoh = 'DNS over HTTPS';
  static const diagTcp = 'اتصال TCP به 443';
  static const diagHttps = 'HTTPS /models';
  static const customDoh = 'DoH سفارشی';
  static const customDohNone = 'پیش‌فرض (Cloudflare/Google)';
  static const diagVpnHint =
      'اگر VPN روشن است ولی اینجا قرمز می‌شود، اپ را به لیست اپ‌های VPN اضافه کن (split tunneling) یا پروکسی VPN را در تنظیمات وارد کن.';
  static const dohTitle = 'DNS over HTTPS';
  static const dohSubtitle = 'برای دور زدن DNS فیلترشده (Cloudflare)';
  static const dnsHint =
      'اگر DNS فیلتر است: Private DNS را dns.google کن یا DoH را در تنظیمات روشن کن.';
  static const proxyNone = 'بدون پروکسی';
  static const proxyHint = 'host:port (مثلاً 127.0.0.1:8080)';
  static const editBaseUrl = 'ویرایش Base URL';
  static const liveModels = 'مدل‌های زنده';
  static const testAllKeys = 'تست همهٔ کلیدها';
  static const testingAllKeys = 'در حال کشف مدل‌ها…';
  static const liveModelsEmpty = 'هنوز مدل زنده‌ای کشف نشده';
  static const liveModelsEmptyHint =
      'کلیدهایت را ذخیره کن و «تست همهٔ کلیدها» را بزن.';
  static const discoveryNoBaseUrl = 'آدرس پایهٔ این پرووایدر در کاتالوگ نیست';
  static const connectionNoBaseUrl = 'آدرس پایه را وارد کنید';
  static const connectionNetworkError =
      'ارتباط با این آدرس ممکن نشد؛ شبکه، DNS یا آدرس را بررسی کنید';
  static String connectionFoundModels(int count) => '$count مدل کشف شد';
  static const discoveryInvalidKey =
      'کلید نامعتبر است یا به این پرووایدر دسترسی ندارد';
  static const discoveryNoEndpoint = 'این پرووایدر endpoint کشف مدل ندارد';
  static const discoveryRateLimited = 'محدودیت نرخ (429)';
  static const discoveryNetworkError = 'خطای شبکه/DNS در کشف مدل‌ها';
  static const discoveryMalformed = 'پاسخ نامعتبر از endpoint مدل‌ها';
  static String discoveryStatusError(int status) =>
      'خطا در کشف مدل‌ها (کد $status)';
  static const backup = 'پشتیبان‌گیری';
  static const privacy = 'حریم خصوصی';
  static const exportHistory = 'خروجی تاریخچهٔ تست';
  static const exportKeys = 'خروجی کلیدها';
  static const exportKeysWarning =
      'کلیدهای API شما به‌صورت متن ساده کپی می‌شوند. آن‌ها را در جای امن '
      'نگه دارید؛ این خروجی پشتیبان نیست و فقط کلید دارد.';
  static const importBackup = 'ورود با چسباندن متن';
  static const exportEncryptedBackup = 'پشتیبان رمزنگاری‌شده (با همهٔ کلیدها)';
  static const exportEncryptedBackupSubtitle =
      'فایل پشتیبان کامل با رمز عبور خودت؛ بدون رمز، کلیدها خوانده نمی‌شوند';
  static const importFromFile = 'بازیابی از فایل پشتیبان';
  static const exportOpenCode = 'خروجی کانفیگ OpenCode / OpenChamber';
  static const exportOpenCodeSubtitle =
      'از پرووایدرهایی که کلیدشان ذخیره است، با بهترین مدل‌ها به ترتیب '
      'fallback؛ فایل opencode.json آمادهٔ ذخیره';
  static const exportOpenCodeEnv = 'بدون کلید واقعی (خواندن از env)';
  static const exportOpenCodeWithKeys = 'با کلیدهای واقعی داخل فایل';
  static const exportOpenCodeWithKeysWarning =
      'کلیدهای واقعی داخل فایل نوشته می‌شوند؛ هر کس فایل را داشته باشد '
      'کلیدها را دارد. فقط در جای امن نگهش دار.';
  static const exportOpenCodeNone =
      'پرووایدری با کلید ذخیره‌شده و مدل قابل استفاده پیدا نشد';
  static const exportOpenCodeSaved = 'کانفیگ OpenCode ذخیره شد';
  static String keyHealthLine(String lastSuccess, int requestsToday) =>
      'آخرین پاسخ موفق: $lastSuccess · درخواست امروز: $requestsToday';
  static const keyHealthNone = 'هنوز پاسخ موفقی از این کلید ثبت نشده';
  static const backupPassphrase = 'رمز عبور پشتیبان';
  static const backupPassphraseConfirm = 'تکرار رمز عبور';
  static const backupPassphraseHint =
      'حداقل ۸ نویسه. این رمز جایی ذخیره نمی‌شود؛ اگر فراموشش کنی، پشتیبان '
      'قابل بازیابی نیست.';
  static const backupPassphraseMismatch = 'دو رمز یکسان نیستند';
  static const backupPassphraseTooShort = 'رمز عبور حداقل ۸ نویسه باشد';
  static const backupSavedToFile = 'فایل پشتیبان ذخیره شد';
  static const backupWrongPassphrase = 'رمز عبور اشتباه است یا فایل آسیب دیده';
  static const backupError = 'عملیات پشتیبان‌گیری ناموفق بود';
  static const backupCopied = 'در کلیپ‌بورد کپی شد';
  static const importHint = 'JSON پشتیبان یا خروجی کلیدها را اینجا بچسبان';
  static const cancel = 'انصراف';
  static const continueLabel = 'ادامه';
  static String backupImported(int count) => '$count تست وارد شد';
  static String backupKeysSkipped(List<String> slugs) =>
      'کلید این نام‌ها ذخیره نشد (پرووایدر ناشناخته): ${slugs.join('، ')}';
  static const about = 'درباره';
  static const version = 'نسخه';
  static const githubRepo = 'مخزن گیت‌هاب';
  static const download = 'دریافت';
  static String updateAvailable(String version) =>
      'نسخهٔ جدید $version موجود است';
  static const appearance = 'ظاهر';
  static const maskingThreshold = 'آستانهٔ پنهان‌سازی کلید';
  static const maskingThresholdSubtitle =
      'حداقل طول یک عبارت که شبیه کلید API دانسته می‌شود و در پشتیبان و '
      'تاریخچه پنهان می‌ماند';
  static String maskingThresholdValue(int length) => '$length نویسه';
  static const themeSystem = 'هم‌رنگ سیستم';
  static const themeLight = 'روشن';
  static const themeDark = 'تاریک';
  static const favoritesOnly = 'فقط موردعلاقه‌ها';
  static const addFavorite = 'افزودن به موردعلاقه‌ها';
  static const removeFavorite = 'حذف از موردعلاقه‌ها';
  static const sortBy = 'مرتب‌سازی';
  static const sortScore = 'امتیاز';
  static const sortContext = 'پنجرهٔ زمینه';
  static const sortReleased = 'تاریخ انتشار';
  static const sortRateLimit = 'سقف نرخ';
  static const sortName = 'نام';
  static const newBadge = 'جدید';
  static const markSeen = 'دیده شد';
  static String newModelsBanner(int count) => '$count مدل جدید از آخرین بازدید';
  static const lastTested = 'آخرین تست';
  static const needsRetest = 'نیاز به تست مجدد';
  static const neverTested = 'تست نشده';
  static const copy = 'کپی';
  static const copied = 'کپی شد';
  static const copyCurl = 'کپی دستور curl';

  // --- خروجی و بینش (B4-B8) ---

  /// The label of the button that copies a tool configuration.
  static const copyConfig = 'کپی پیکربندی';

  /// The label of the button that copies the configuration again.
  static const configCopied = 'پیکربندی کپی شد';

  /// The label of the card that reports what the catalogue changed.
  static const catalogChanges = 'چه چیزی تغییر کرد';

  /// The headline of the catalog-change card when nothing changed.
  static const catalogNoChanges = 'کاتالوگ نسبت به آخرین بازخوانی تغییری نکرد';

  /// The headline of the catalog-change card when the catalogue is unknown.
  static const catalogNoPrevious =
      'برای مقایسه، یک بار کاتالوگ را بازخوانی کنید';

  /// The headline of the catalog-change card when the report could not be read.
  static const catalogDiffUnavailable = 'گزارش تغییرات خوانده نشد';

  /// The subtitle of the catalog-change card while the report is being read.
  static const catalogDiffPending = 'در حال بررسی…';

  /// The label of the models that joined the catalogue.
  static const catalogAdded = 'مدل جدید';

  /// The label of the models that left the catalogue.
  static const catalogRemoved = 'مدل حذف‌شده';

  /// The label of the entries whose offer changed.
  static const catalogChanged = 'تغییر مشخصات';

  /// The label of the usage page in the "more" screen.
  static const usageStats = 'آمار مصرف';

  // --- حریم خصوصی و امنیت (E1-E8) ---

  /// The label of the delete-everything button.
  static const deleteAllData = 'پاک‌کردن کامل داده‌ها';

  /// The explanation of the delete-everything button.
  static const deleteAllDataSubtitle =
      'کلیدها، تاریخچه، مدل‌های زنده و کاتالوگ ذخیره‌شده';

  /// The warning the confirmation shows before the delete.
  static const deleteAllDataWarning =
      'این کار همهٔ داده‌های ذخیره‌شدهٔ اپ را حذف می‌کند و برگرداندنی نیست.';

  /// The checkbox the user ticks before the delete can run.
  static const deleteAllDataConfirm = 'مطمئنم، همه را حذف کن';

  /// The message after a successful delete, with the number of rows removed.
  static String deleteAllDataDone(int rows) => '$rows ردیف حذف شد';

  /// The label of the biometric lock of the keys screen.
  static const biometricLock = 'قفل بیومتریک صفحهٔ کلیدها';

  /// The explanation of the biometric lock.
  static const biometricLockSubtitle =
      'برای دیدن و ویرایش کلیدها، اثر انگشت یا چهره لازم است';

  /// The label of the button that asks for the biometric check.
  static const biometricUnlock = 'باز کردن قفل';

  /// The label of the key-audit section in the settings.
  static const keyAudit = 'آخرین استفاده از کلیدها';

  /// The explanation of the key-audit section.
  static const keyAuditSubtitle =
      'تاریخ آخرین تست موفق با هر کلید؛ خودِ کلید ذخیره نمی‌شود';

  /// The label of the audit row for an unknown provider.
  static const keyAuditUnknownProvider = 'پرووایدر ناشناس';

  /// The label shown when no key was ever used.
  static const keyAuditEmpty = 'هنوز هیچ کلیدی استفاده نشده';

  /// The intro line of the backup preview.
  static const backupPreviewIntro = 'این فایل دارد:';

  /// The message after a key dump is copied on its way out of the clipboard.
  static const backupCopiedWithClear =
      'کلیدها کپی شد و پس از یک دقیقه از کلیپ‌بورد پاک می‌شود';

  /// The message when the device has no biometric enrolled.
  static const biometricUnavailable =
      'این دستگاه اثر‌انگشت یا چهرهٔ ثبت‌شده ندارد';

  /// The subtitle of the usage entry of the "more" screen.
  static const usageSubtitle =
      'درخواست‌ها و توکن‌های ساختن‌شده، به‌ازای هر کلید';

  /// The label of the day view of the usage page.
  static const usagePerDay = 'روزانه';

  /// The label of the month view of the usage page.
  static const usagePerMonth = 'ماهانه';

  /// The label of the requests counter of the usage page.
  static const usageRequests = 'درخواست';

  /// The label of the tokens counter of the usage page.
  static const usageTokens = 'توکن';

  /// The label of the empty state of the usage page.
  static const usageEmpty = 'هنوز مصرفی ثبت نشده است';

  /// The explanation of the empty state of the usage page.
  static const usageEmptyHint =
      'با هر تست موفق، توکن‌هایی که پرووایدر گزارش می‌دهد اینجا ثبت می‌شود';

  /// The label of the best live model card.
  static const bestLiveModel = 'بهترین مدل زندهٔ شما';

  /// The explanation of the best live model card.
  static const bestLiveModelHint =
      'بر پایهٔ رتبهٔ خانوادهٔ مدل، امتیاز کاتالوگ و تأخیر واقعی';

  /// The label of the auto-pick badge.
  static const autoPick = 'انتخاب خودکار';

  /// The explanation of the auto-pick badge.
  static const autoPickHint = 'اولین مدلی که در این اجرا پاسخ داد';

  /// The label of the live-models card when none is live.
  static const noLiveModels = 'مدل زنده‌ای ثبت نشده است';

  /// The label of the home destination in the bottom navigation.
  static const home = 'خانه';

  // --- تجربهٔ کاتالوگ (C4-C13) ---

  /// The label of the excellent score band.
  static const scoreBandExcellent = 'عالی';

  /// The label of the good score band.
  static const scoreBandGood = 'خوب';

  /// The label of the fair score band.
  static const scoreBandFair = 'متوسط';

  /// The label of the low score band.
  static const scoreBandLow = 'ضعیف';

  /// The label of a model with no score.
  static const scoreBandUnknown = 'بدون امتیاز';

  /// The label of the first-run guide card.
  static const firstRunTitle = 'از کجا شروع کنم؟';

  /// The first step of the first-run guide.
  static const firstRunStep1 = '۱. کلید یک پرووایدر رایگان را ذخیره کن';

  /// The second step of the first-run guide.
  static const firstRunStep2 = '۲. «تست همهٔ کلیدها» را بزن';

  /// The third step of the first-run guide.
  static const firstRunStep3 = '۳. اولین مدلی که جواب داد را بردار';

  /// The privacy note of the first-run guide.
  static const privacyNote =
      'کلیدها روی همین دستگاه می‌مانند و جایی فرستاده نمی‌شوند؛ '
      'پشتیبان هیچ کلیدی ندارد.';

  /// The label of the button that runs the network diagnostics.
  static const diagnoseNetwork = 'تشخیص شبکه';

  /// The label of the compare destination in the model detail app bar.
  static const compare = 'مقایسه';

  /// The label of the compare screen.
  static const compareTitle = 'مقایسهٔ مدل‌ها';

  /// The explanation of the compare screen.
  static const compareHint = 'دو تا سه مدل را کنار هم بگذار';

  /// The label of the button that adds a model to the comparison.
  static const addToCompare = 'افزودن به مقایسه';

  /// The label of the button that removes a model from the comparison.
  static const removeFromCompare = 'حذف از مقایسه';

  /// The label shown when the comparison holds one model.
  static const compareNeedsTwo = 'برای مقایسه، حداقل دو مدل انتخاب کن';

  /// The label of the compare screen when nothing is selected.
  static const compareEmpty = 'هنوز مدلی برای مقایسه انتخاب نشده';

  /// The badge of the first key of a run.
  static const keyBadge1 = 'کلید ۱';

  /// The badge of the second key of a run.
  static const keyBadge2 = 'کلید ۲';

  /// The label of the context-window line of a comparison.
  static const compareContext = 'زنجیرهٔ زمینه';

  /// The label of the score line of a comparison.
  static const compareScore = 'امتیاز';

  /// The label of the modalities line of a comparison.
  static const compareModalities = 'مودالیتی';

  /// The label of the credit-card line of a comparison.
  static const compareCard = 'کارت اعتباری';

  /// The value of a model that needs no card.
  static const withoutCard = 'بدون کارت';

  /// The value of a model that needs a card.
  static const withCard = 'با کارت';

  /// The label of the verification line of a comparison.
  static const compareVerified = 'تأیید';

  /// The value of a model that was verified.
  static const verifiedYes = 'تأییدشده';

  /// The value of a model that was never verified.
  static const unverified = 'تأییدنشده';

  /// The label of the rate-limit line of a comparison.
  static const compareRate = 'سقف نرخ';

  /// The label of the release-date line of a comparison.
  static const compareReleased = 'انتشار';

  /// The label of the "more" destination in the bottom navigation.
  static const more = 'بیشتر';

  /// The short label of the live-models destination.
  static const liveShort = 'زنده';

  /// The short label of the API-keys destination.
  static const keysShort = 'کلیدها';

  /// The label of the dashboard tile that counts the saved keys.
  static const savedKeysCount = 'کلید ذخیره‌شده';

  /// The label of the dashboard tile that counts the models that answered.
  static const liveModelsAnswered = 'مدل پاسخ‌داده';

  /// The subtitle of the providers entry of the "more" screen.
  static const providersSubtitle = 'پرووایدرهای کاتالوگ و پرووایدرهای دستی';

  /// The subtitle of the history entry of the "more" screen.
  static const historySubtitle = 'نتیجهٔ تست‌های قبلی';

  /// The subtitle of the settings entry of the "more" screen.
  static const settingsSubtitle = 'ظاهر، شبکه، پشتیبان‌گیری و حریم خصوصی';

  /// The subtitle of the network-diagnostics entry of the "more" screen.
  static const diagnosticsSubtitle = 'بررسی جداگانهٔ DNS، TCP و HTTPS';

  static const testProvider = 'تست پرووایدر';
  static const testingProvider = 'در حال تست';
  static const providerTestNone = '✗ هیچ مدلی پاسخ نداد';
  static const providerTestRateLimited = 'به دلیل محدودیت نرخ (429) متوقف شد';
  static const providerTestNeedsKey =
      'برای تست، ابتدا کلید این پرووایدر را در تنظیمات وارد کن';
  static const providerTestEmpty = 'مدلی برای تست این پرووایدر نیست';

  static const healthSource = 'دادهٔ تأخیر و آپ‌تایم';
  static const healthSourceSubtitle = 'llmlatency.dev — CC BY 4.0';
  static String healthLatency(int ms) => '≈${ms}ms';
  static String healthUptime(double pct) =>
      '${pct % 1 == 0 ? pct.toStringAsFixed(0) : pct.toStringAsFixed(1)}٪ آپ‌تایم';
  static String healthTooltip(int p50, int p95, double uptime) =>
      'تأخیر شبکه از اروپا: میانه ${p50}ms، صدک ۹۵: ${p95}ms، آپ‌تایم: $uptime٪ — منبع: llmlatency.dev';
  static const healthOutage = 'اختلال تأییدشده';
  static const healthOutageTooltip =
      'llmlatency.dev در ۷۲ ساعت گذشته اختلال سمت پرووایدر ثبت کرده است.';
  static const diagProviderHealth = 'وضعیت پرووایدر (llmlatency.dev)';

  static String providerTestSummary(int ok, int total) =>
      '✓ $ok از $total مدل پاسخ دادند';

  static String providerTestProgress(int done, int total) =>
      'در حال تست $done از $total…';

  static const testThisProvider = 'تست این پرووایدر';
  static const singleProviderTestTitle = 'تست تکی پرووایدر';
  static const singleProviderTestHint =
      'فقط مدل‌های همین پرووایدر با کلید ذخیره‌شدهٔ خودش تست می‌شوند؛ '
      'کلیدهای دیگر دست‌نخورده می‌مانند.';
  static const singleProviderNoKey =
      'برای این پرووایدر هنوز کلیدی ذخیره نشده است. اول کلید را وارد و '
      'ذخیره کن، بعد تست تکی را بزن.';
  static const singleProviderAddKey = 'وارد کردن کلید';
  static const singleProviderNotFound = 'این پرووایدر پیدا نشد.';
  static const singleProviderCancelled =
      'تست متوقف شد؛ نتیجه‌های قبلی این پرووایدر نگه داشته شدند.';
  static const singleProviderStop = 'توقف تست';
  static const singleProviderRetest = 'تست دوباره';
  static String singleProviderSummary(int live, int tested) =>
      '$live از $tested مدل زنده‌اند';

  static String freeModelsCount(int count) => '$count مدل رایگان';

  static String probeStatusError(int statusCode) =>
      'خطا در پاسخ پرووایدر (کد $statusCode)';

  /// The operating-system error suffix of a socket failure.
  static String osErrorSuffix(int code, String message) =>
      ' (کد $code: $message)';

  static const Map<String, String> modalityLabels = {
    'text': 'متن',
    'vision': 'بینایی',
    'audio': 'صدا',
    'reasoning': 'استدلال',
    'image': 'تصویر',
    'video': 'ویدیو',
  };

  /// Canonical display order for modality chips.
  static const List<String> modalityOrder = [
    'text',
    'vision',
    'audio',
    'reasoning',
    'image',
    'video',
  ];

  static String modalityLabel(String key) => modalityLabels[key] ?? key;

  // --- ماتریس توانایی ---

  static const capabilityMatrix = 'توانایی‌های مدل';
  static const capabilityTest = 'تست توانایی‌ها';
  static const capabilityTesting = 'در حال تست توانایی‌ها…';
  static const capabilityText = 'پاسخ متنی';
  static const capabilityJsonMode = 'حالت JSON';
  static const capabilityStreaming = 'پاسخ جریانی';
  static const capabilityTools = 'فراخوانی ابزار';
  static const capabilitySystemPrompt = 'دستور سیستمی';
  static const capabilityVision = 'تصویر';
  static const capabilityUnknown = 'نامشخص';
  static const capabilityEmptyAnswer = 'پاسخ خالی بود';
  static const capabilityBadResponse = 'پاسخ نامعتبر از پرووایدر';
  static const capabilityNetworkError = 'ارتباط با پرووایدر ممکن نشد';
  static const capabilityNotJson = 'پاسخ، JSON معتبر نبود';
  static const capabilityNoToolCall = 'مدل ابزار را صدا نزد';
  static const capabilityIgnoredSystem = 'دستور سیستمی رعایت نشد';
  static const capabilityNoVision = 'مدل به تصویر پاسخ نداد';
  static const capabilityNoStream = 'پاسخ جریانی دریافت نشد';
  static const capabilityNoJsonMode = 'حالت JSON پشتیبانی نمی‌شود';
  static const capabilityNoTools = 'فراخوانی ابزار پشتیبانی نمی‌شود';
  static const capabilityNoSystemPrompt = 'دستور سیستمی پشتیبانی نمی‌شود';
  static const capabilityBadRequest = 'درخواست پشتیبانی نمی‌شود';
  static const capabilityUnauthorized = 'کلید API نامعتبر است';
  static const capabilityForbidden = 'دسترسی به این مدل ندارید';
  static const capabilityServerError = 'خطای سرور پرووایدر';

  /// The HTTP status of a failed capability test.
  static String capabilityHttpStatus(int status) => 'خطای HTTP $status';

  /// The Persian name of a capability.
  static String capabilityLabel(Capability capability) => switch (capability) {
    Capability.text => capabilityText,
    Capability.jsonMode => capabilityJsonMode,
    Capability.streaming => capabilityStreaming,
    Capability.tools => capabilityTools,
    Capability.systemPrompt => capabilitySystemPrompt,
    Capability.vision => capabilityVision,
  };

  // --- Best model now / stability / quality eval / death notices (0.8.5) ---
  static const bestModelNow = 'بهترین مدل الان';
  static const bestModelLatency = 'تأخیر';
  static const stability7Days = 'پایداری ۷ روز';
  static const persianQuality = 'کیفیت فارسی';
  static const notMeasuredYet = 'سنجیده نشده';
  static const runQualityEval = 'سنجش کیفیت';
  static String qualityEvalRunning(int done) =>
      'در حال سنجش… ${done.toString()}/۱۲';
  static String qualityEvalDone(int passed, int total, bool withJudge) =>
      'سنجش کیفیت تمام شد: ${passed.toString()} از ${total.toString()} تست کامل'
      '${withJudge ? ' (با داور پرووایدر دیگر)' : ' (فقط چک‌های محلی؛ داور دیگری نبود)'}';
  static const modelDeathTitle = 'مدل‌هایی که دیگر جواب نمی‌دهند';
  static String modelDeathLine(
    String providerName,
    String modelId,
    String? errorKind,
  ) =>
      '$providerName / $modelId'
      '${errorKind == null ? '' : ' — ${deathErrorLabel(errorKind)}'}';
  static String deathErrorLabel(String errorKind) {
    if (errorKind == 'timeout') return 'تایم‌اوت';
    if (errorKind == 'network') return 'قطع ارتباط';
    if (errorKind.startsWith('http-')) {
      return 'خطای HTTP ${(int.tryParse(errorKind.substring(5)) ?? 0).toString()}';
    }
    return errorKind;
  }
  static String stabilityLine(int percent, int? avgLatencyMs) =>
      'پایداری ۷ روز: ${percent.toString()}٪'
      '${avgLatencyMs == null ? '' : ' · میانگین تأخیر ${avgLatencyMs.toString()} ms'}';
}
