import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/city_time.dart';
import '../../scene/bitmaps.dart';
import '../dates.dart';
import '../providers.dart';
import '../widgets/sky_icon.dart';

/// La hora real de la ciudad, que cambia al cambiar el minuto.
class LiveClock extends ConsumerStatefulWidget {
  const LiveClock({
    super.key,
    required this.city,
    required this.day,
    required this.style,
  });

  final CityTime city;

  /// Detrás de la hora: «hoy».
  final String day;
  final TextStyle style;

  @override
  ConsumerState<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends ConsumerState<LiveClock> {
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => setState(_wait),
      onHide: () => _timer?.cancel(),
    );
    _wait();
  }

  /// Hasta el minuto siguiente.
  void _wait() {
    _timer?.cancel();
    final now = ref.read(clockProvider)();
    _timer = Timer(
      Duration(milliseconds: 60020 - now.second * 1000 - now.millisecond),
      () => setState(_wait),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.city.local(ref.watch(clockProvider)());
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        PixelIcon(clockBitmap, color: widget.style.color!, size: 18),
        Flexible(
          child: Text('${clock(now)} ${widget.day}', style: widget.style),
        ),
      ],
    );
  }
}
