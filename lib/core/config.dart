/// Dirección de la API. Se cambia al compilar, sin tocar el código:
///   flutter run --dart-define=API_URL=https://mi-servidor.com
const urlApi = String.fromEnvironment('API_URL', defaultValue: 'http://127.0.0.1:8000');
