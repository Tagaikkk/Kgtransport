/// Конфигурация окружения. Передаётся при сборке:
/// flutter run --dart-define=API_BASE_URL=https://api.example.kg/api/v1
class AppConfig {
  const AppConfig({required this.apiBaseUrl});

  /// 10.0.2.2 — localhost хоста из Android-эмулятора.
  factory AppConfig.fromEnvironment() => const AppConfig(
        apiBaseUrl: String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:3000/api/v1'),
      );

  final String apiBaseUrl;
}
