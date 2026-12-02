/// Environment configuration.
/// Change [_env] or use `--dart-define=ENV=production` to switch environments.
enum AppEnvironment { development, staging, production }

class AppConfig {
  const AppConfig._({
    required this.apiBaseUrl,
    required this.aiServiceBaseUrl,
    required this.environment,
  });

  final String apiBaseUrl;
  final String aiServiceBaseUrl;
  final AppEnvironment environment;

  static const _development = AppConfig._(
    apiBaseUrl: 'https://hotcakes.tradelink247.com',
    aiServiceBaseUrl: 'https://hotcakes.tradelink247.com/ai-service',
    environment: AppEnvironment.development,
  );

  static const _staging = AppConfig._(
    apiBaseUrl: 'https://hotcakes.tradelink247.com',
    aiServiceBaseUrl: 'https://hotcakes.tradelink247.com/ai-service',
    environment: AppEnvironment.staging,
  );

  static const _production = AppConfig._(
    apiBaseUrl: 'https://hotcakes.tradelink247.com',
    aiServiceBaseUrl: 'https://hotcakes.tradelink247.com/ai-service',
    environment: AppEnvironment.production,
  );

  static AppConfig get instance {
    const env = String.fromEnvironment('ENV', defaultValue: 'development');
    switch (env) {
      case 'production':
        return _production;
      case 'staging':
        return _staging;
      default:
        return _development;
    }
  }

  bool get isDevelopment => environment == AppEnvironment.development;
}
