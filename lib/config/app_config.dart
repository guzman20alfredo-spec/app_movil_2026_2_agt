class AppConfig {
  /// URL base de la API. Se puede cambiar al compilar:
  /// flutter run --dart-define-from-file=env.json
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://dummyjson.com',
  );

  /// Duración del token de acceso (en minutos) que se solicita a la API.
  /// Para probar la renovación automática, cámbialo temporalmente a 1.
  static const int accessTokenMinutes = 30;
}