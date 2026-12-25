/// Lo que se está haciendo con la copia del diario.
enum BackupJob { connect, save, restore, delete }

/// Por qué no ha podido ser.
enum BackupProblem {
  /// Se ha cerrado la ventana de Google sin aceptar.
  cancelled,

  /// Google ya no da permiso sin preguntar.
  denied,
  offline,

  /// No queda sitio en Drive.
  full,

  /// La escribió una versión más nueva de Cala.
  newer,
  unreadable,

  /// La copia conocida ya no está: la han borrado o es otra cuenta.
  gone,
  notSaved,
  failed,
}

/// Lo que se recuerda de la copia en Drive; si no hay nada, no está conectada.
/// [id] es el archivo de Drive, y [pending], si queda algo sin copiar.
typedef BackupNote = ({
  bool auto,
  bool pending,
  String? id,
  DateTime? saved,
  int days,
});
