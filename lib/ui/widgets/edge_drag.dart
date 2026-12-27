import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/back_gesture.dart';
import '../providers.dart';

/// Lo que se arrastra de lado y llega cerca del borde: empezar ahí mueve
/// [child] en vez de volver atrás. Solo mientras su pantalla es la de delante.
class EdgeDrag extends ConsumerStatefulWidget {
  const EdgeDrag({super.key, required this.onDrag, required this.child});

  /// Un arrastre que ha empezado en el margen, al lado de [child]. Dentro ya lo
  /// atiende él. Va de 0, su lado izquierdo, a 1, el derecho.
  final ValueChanged<double> onDrag;
  final Widget child;

  @override
  ConsumerState<EdgeDrag> createState() => _EdgeDragState();
}

class _EdgeDragState extends ConsumerState<EdgeDrag> {
  /// Holgura arriba y abajo: el dedo no es exacto, y lo recién aparecido aún se
  /// está colocando.
  static const _spare = 12.0;

  late final BackGesture _back;
  ScrollPosition? _scroll;
  bool _front = true, _waiting = false;

  @override
  void initState() {
    super.initState();
    _back = ref.read(backGestureProvider);
    // El margen no es de nadie: sus toques solo se pueden oír desde aquí.
    GestureBinding.instance.pointerRouter.addGlobalRoute(_listen);
  }

  late final _drag = HorizontalDragGestureRecognizer(debugOwner: this)
    ..onStart = ((d) => _move(d.globalPosition))
    ..onUpdate = ((d) => _move(d.globalPosition));

  RenderBox? get _box => switch (context.findRenderObject()) {
    final RenderBox box when box.hasSize => box,
    _ => null,
  };

  void _move(Offset at) {
    if (_box case final box?) {
      widget.onDrag((box.globalToLocal(at).dx / box.size.width).clamp(0, 1));
    }
  }

  void _listen(PointerEvent event) {
    if (event is! PointerDownEvent || !_front) return;
    final box = _box;
    if (box == null) return;
    final at = box.globalToLocal(event.position);
    final beside = at.dx < 0 || at.dx >= box.size.width;
    // Compite con el desplazamiento de la página, como cualquier otro gesto.
    if (beside && at.dy >= 0 && at.dy < box.size.height) {
      _drag.addPointer(event);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Al girar el móvil también cambia de sitio.
    MediaQuery.sizeOf(context);
    _front = ModalRoute.of(context)?.isCurrent ?? true;
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll != _scroll) {
      _scroll?.removeListener(_measure);
      _scroll = scroll?..addListener(_measure);
    }
    _measure();
  }

  @override
  void didUpdateWidget(EdgeDrag old) {
    super.didUpdateWidget(old);
    // Lo de encima puede ocupar más o menos que antes.
    _measure();
  }

  /// Cuando ya esté colocado, y una vez por fotograma como mucho.
  void _measure() {
    if (_waiting) return;
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      if (!mounted) return;
      final box = _box;
      if (!_front || box == null) {
        _back.keepOut(this, null);
        return;
      }
      final size = MediaQuery.sizeOf(context);
      final spot = box.localToGlobal(Offset.zero) & box.size;
      // De lado a lado: el margen también cuenta como borde.
      final zone = Rect.fromLTRB(
        0,
        spot.top - _spare,
        size.width,
        spot.bottom + _spare,
      ).intersect(Offset.zero & size);
      final dots = MediaQuery.devicePixelRatioOf(context);
      _back.keepOut(
        this,
        zone.height <= 0
            ? null
            : Rect.fromLTRB(
                0,
                zone.top * dots,
                zone.right * dots,
                zone.bottom * dots,
              ),
      );
    });
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_listen);
    _drag.dispose();
    _scroll?.removeListener(_measure);
    _back.keepOut(this, null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
