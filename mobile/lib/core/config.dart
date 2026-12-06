/// Адрес бэка. Переопределяется при запуске:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080/api/v1
/// 10.0.2.2 — это localhost компьютера из Android-эмулятора.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8080/api/v1',
);
