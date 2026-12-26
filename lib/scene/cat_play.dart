import 'dart:math' as math;

/// El juego con el gato, en celdas de la escena. Sin él, el gato solo posa.
class CatPlay {
  /// Esquina y escala del gato: las apunta quien lo dibuja.
  double left = 0, top = 0, scale = 1;

  /// La lucecita, adónde va y hacia dónde fue el último zarpazo.
  double x = 0, y = 0, _toX = 0, _toY = 0, aimX = 0, aimY = 0;
  double _rise = 0,
      _life = 0,
      _pet = 0,
      _act = 0,
      _rest = 0,
      _idle = 0,
      _time = 0;
  bool _held = false, _petting = false, _hop = false;

  /// Sin animaciones: la postura solo depende del tiempo.
  bool still = false;

  /// Con un juguete delante: no hace sitio al muñeco de nieve.
  bool busy = false;

  /// Postura elegida imagen a imagen, para el widget: la vuelta de la cola, de 0 a 1; la
  /// cabeza hacia abajo y a un lado, en celdas; hacia dónde mira; una oreja que se mueve; si
  /// está echando la siesta y hasta dónde sube el corazón.
  double? sway;
  double nod = 0, lean = 0, climb = 12;
  int? gaze;
  bool flick = false, drowsy = false;

  /// Lleva puesto el collar que le regalaron en el widget.
  bool collar = false;

  /// De cerca, en su widget: con dibujo propio y con los ojos abiertos; [blink], cerrados.
  bool near = false, blink = false;
  double? _paw;

  /// Lleva la pata, estirada [v] de 0 a 1, hacia el punto [px], [py].
  void reachFor(double v, double px, double py) {
    _paw = v;
    final dx = px - left - 4 * scale, dy = py - top - 12 * scale;
    final far = math.max(1, math.sqrt(dx * dx + dy * dy));
    aimX = dx / far;
    aimY = dy / far;
  }

  /// Sigue con la vista algo que está en [px], [py].
  void follow(double px, double py) {
    x = px;
    y = py;
    _life = 4;
  }

  /// A mitad de una caricia: [t] va de 0 a 1.
  void stroke(double t) => _pet = 1.8 * (1 - t);

  /// Desde cuándo puede volverle el viento el paraguas, y si se lo está volviendo.
  double _turnFrom = 0;
  bool _turning = false;

  /// Por dónde va la vuelta del paraguas, que el viento repite cada 16 segundos; 0 si no
  /// toca. Se abre siempre del derecho: hasta la ronda siguiente no se vuelve. Una vuelta
  /// empezada se acaba, aunque escampe.
  double umbrellaTurn(
    double seconds, {
    required double open,
    required bool gusty,
  }) {
    const every = 16.0;
    if ((open < .98 || !gusty) && !(_turning && open > .02)) {
      _turnFrom = ((seconds / every).floorToDouble() + 1) * every;
    }
    final turn = still || seconds < _turnFrom ? 0.0 : seconds % every;
    _turning = turn > 9 && turn < 14;
    return turn;
  }

  /// De 0, sentado, a 1, tumbado; y adónde va. `null` hasta que se dibuja.
  double _lie = 0;
  bool? _down;

  /// Lo tumbado que está. Cambia poco a poco, salvo la primera vez o sin animaciones.
  double lie({required bool down}) {
    if (_down == null || still) _lie = down ? 1 : 0;
    _down = down;
    return _lie;
  }

  /// Desde cuándo huye la mariposa que venía a posarse; negativo si no huye.
  double fledAt = -1;

  /// Si la mariposa de esta visita se ha asustado. [visit] son los segundos que lleva la
  /// ronda, que se repite cada 30.
  bool flee(double seconds, double visit) {
    // En una ronda nueva, o si el reloj ha vuelto atrás, no hay susto.
    if (fledAt >= 0 && (fledAt > seconds || seconds - fledAt > visit)) {
      fledAt = -1;
    }
    final moves = petted || visible || reach > 0 || _lie > 0;
    if (fledAt < 0 && moves && visit > 3 && visit < 10.6) fledAt = seconds;
    return fledAt >= 0;
  }

  bool get visible => _life > 0;

  /// Ya no la persigue: se va volando.
  bool get _leaving => !_held && _life < _exit;
  static const _exit = 1.6;
  bool get petted => _pet > 0;

  /// De 0 a 1 mientras dura la caricia.
  double get petting => 1 - _pet / 1.8;

  /// Lo estirada que está la pata, de 0 a 1.
  double get reach => _paw ?? (_act <= 0 ? 0 : math.sin(_act / .5 * math.pi));
  double get lift => _hop ? reach * 6 : 0;

  double get _dx => x - left - 6 * scale;
  double get _dy => y - top - 6 * scale;

  /// Hacia dónde mira; `null` si no hay nada que seguir.
  int? get look => gaze != null || !visible
      ? gaze
      : _dx.abs() < 4 * scale
      ? 0
      : _dx.sign.toInt();

  bool asleep({required bool night, required bool wet}) =>
      !wet && (drowsy || (still ? night : _idle > (night ? 20 : 90)));

  /// Con margen, para que el dedo acierte (unos 48 dp).
  bool _onCat(double px, double py) =>
      px > left - 4 * scale &&
      px < left + 24 * scale &&
      py > top - 3 * scale &&
      py < top + 25 * scale;

  void tap(double px, double py) {
    start(px, py);
    end();
  }

  void start(double px, double py) {
    _petting = _onCat(px, py);
    if (!visible) {
      // Llega volando desde un lado.
      x = px + (px < left ? -24 : 24);
      y = py - 20;
      _rise = 0;
    }
    move(px, py);
  }

  void move(double px, double py) {
    _idle = 0;
    if (_petting) {
      // Al repetir no vuelve a empezar: el corazón acaba de subir.
      if (_pet <= 0) _pet = 1.8;
      // Si estaba, se va.
      _held = false;
      _life = math.min(_life, _exit);
      return;
    }
    _toX = px;
    _toY = py;
    _life = 4 + _exit;
    _rise = 0;
    _held = true;
  }

  void end() => _held = _petting = false;

  void tick(double dt) {
    _time += dt;
    _idle += dt;
    _pet = math.max(0, _pet - dt);
    _act = math.max(0, _act - dt);
    _rest = math.max(0, _rest - dt);
    final step = dt / .45;
    _lie = (_down ?? false)
        ? math.min(1, _lie + step)
        : math.max(0, _lie - step);
    if (!visible) return;
    if (!_held) _life -= dt;
    if (_leaving) {
      // Cada vez más deprisa, hasta salir por arriba.
      _rise += dt * 220;
      y -= _rise * dt;
      x += math.sin(_time * 5) * 26 * dt;
      return;
    }
    final ease = math.min(1, dt * 5);
    x += (_toX + math.sin(_time * 3.1) * 4 - x) * ease;
    y += (_toY + math.sin(_time * 4.3) * 3 - y) * ease;
    final far = math.sqrt(_dx * _dx + _dy * _dy);
    if (_rest > 0 || far > 17 * scale) return;
    // Zarpazo, y salto si la tiene encima. La lucecita se escapa.
    _act = .5;
    _rest = 1.8;
    _hop = _dy < -7 * scale;
    aimX = _dx / math.max(1, far);
    aimY = _dy / math.max(1, far);
    _toX = x + (_dx < 0 ? -26 : 26) * scale;
    _toY = top - 14 * scale;
  }
}
