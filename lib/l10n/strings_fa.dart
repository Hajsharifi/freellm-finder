/// Persian (fa) UI strings.
///
/// The app is Persian-first and right-to-left, so strings live in one small
/// hand-written class instead of generated `intl` resources.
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
  static const modality = 'مودالیتی';
  static const clearFilters = 'پاک کردن فیلترها';
  static const noResults = 'مدلی پیدا نشد';
  static const noResultsHint = 'عبارت جست‌وجو یا فیلترها را تغییر دهید.';
  static const staleData = 'داده‌ها ممکن است قدیمی باشند';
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
  static const history = 'تاریخچه';
  static const comingSoon = 'این بخش در نسخه‌های بعدی ساخته می‌شود.';
  static const noModels = 'هنوز مدلی در کاتالوگ نیست';
  static const noModelsHint = 'برای دریافت کاتالوگ، صفحه را به پایین بکشید.';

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
}
