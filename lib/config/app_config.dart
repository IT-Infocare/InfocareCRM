class AppConfig {
  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'InfocareCRM',
  );
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );
  static String get apiBaseUrl =>
      normalizeApiBaseUrl(const String.fromEnvironment('API_BASE_URL'));

  static String normalizeApiBaseUrl(String raw) {
    var url = raw.trim();
    if (url.isEmpty) url = 'https://infocarecrm.onrender.com/api';
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    if (!url.endsWith('/api')) url = '$url/api';
    return url;
  }

  static const int apiTimeoutSeconds = int.fromEnvironment(
    'API_TIMEOUT_SECONDS',
    defaultValue: 30,
  );

  static const String defaultCurrency = String.fromEnvironment(
    'DEFAULT_CURRENCY',
    defaultValue: 'AED',
  );
  static final double defaultVatPercent = int.fromEnvironment(
    'DEFAULT_VAT_PERCENT',
    defaultValue: 5,
  ).toDouble();
  static const String defaultBranch = String.fromEnvironment(
    'DEFAULT_BRANCH',
    defaultValue: 'Dubai',
  );

  static List<String> get supportedBranches {
    const raw = String.fromEnvironment(
      'SUPPORTED_BRANCHES',
      defaultValue: 'Dubai,RAK,Kerala',
    );
    return raw.split(',').map((e) => e.trim()).toList();
  }

  static const bool enableApiLogging = bool.fromEnvironment(
    'ENABLE_API_LOGGING',
    defaultValue: true,
  );

  /// Mock data is permanently disabled (no longer configurable at build time).
  static const bool enableMockData = false;
}
