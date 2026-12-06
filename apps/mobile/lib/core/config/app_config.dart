/// Конфигурация окружения. Передаётся при сборке:
/// flutter run --dart-define=API_BASE_URL=https://api.example.kg/api/v1 --dart-define=MAP_TILES_URL=https://…/{z}/{x}/{y}.png
class AppConfig {
  const AppConfig({required this.apiBaseUrl, this.mapTilesUrl = defaultTiles});

  /// Тайлы OpenStreetMap годятся для разработки; в продакшене — свой ключ (MapTiler, 2ГИС и т. п.):
  /// политика tile.openstreetmap.org не допускает нагрузку от приложений.
  static const defaultTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// 10.0.2.2 — localhost хоста из Android-эмулятора.
  factory AppConfig.fromEnvironment() => const AppConfig(
        apiBaseUrl: String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:3000/api/v1'),
        mapTilesUrl: String.fromEnvironment('MAP_TILES_URL', defaultValue: defaultTiles),
      );

  final String apiBaseUrl;

  /// Пустая строка — карта без подложки (схема): так работает веб-демо без внешних запросов.
  final String mapTilesUrl;
}
