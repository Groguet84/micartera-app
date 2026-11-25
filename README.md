# MiCartera

App de finanzas personales hecha con Flutter (web y Android). Usa [MiCartera API](https://github.com/Groguet84/micartera-api).

## Probarla en local

Con la API en marcha en el puerto 8000:

```bash
flutter pub get
flutter run -d chrome
```

Otra dirección: `flutter run -d chrome --dart-define=API_URL=https://mi-servidor.com`

En un móvil Android conectado por USB, `adb reverse tcp:8000 tcp:8000` le da acceso a la API del ordenador.

## Tests

```bash
flutter analyze
flutter test
```
