/// Por qué no hay datos nuevos.
enum WeatherFailure implements Exception {
  offline('Sin conexión'),
  timeout('El servicio tarda demasiado'),
  limited('El servicio ha llegado a su límite de hoy'),
  service('El servicio del tiempo no responde bien');

  const WeatherFailure(this.message);
  final String message;
}
