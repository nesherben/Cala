import 'dart:convert';

import 'package:cala/data/place_store.dart';
import 'package:cala/domain/place.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  Future<SharedPreferencesAsync> start(Map<String, Object> data) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(data);
    return SharedPreferencesAsync();
  }

  String old(String name) => jsonEncode({
    'name': name,
    'lat': 40.42,
    'lon': -3.7,
    'timezone': 'Europe/Madrid',
  });

  test('se conserva la ciudad de la versión anterior', () async {
    final prefs = await start({'place': old('Madrid')});
    final read = (await PlaceStore().read())!;
    expect(read.all.single.name, 'Madrid');
    expect(read.all.single.isHere, isFalse);
    await PlaceStore().write(read);
    expect(await prefs.getString('place'), isNull);
    expect((await PlaceStore().read())!.all.single.name, 'Madrid');
  });

  test('la ubicación de la versión anterior sigue siéndolo', () async {
    await start({'place': old(Place.hereName)});
    expect((await PlaceStore().read())!.all.single.isHere, isTrue);
  });

  test('se salta lo dañado sin perder la que se veía', () async {
    await start({
      'places':
          '{"active":2,"all":[${old('A')},{"name":3},${old('C')},${old('D')}]}',
    });
    final read = (await PlaceStore().read())!;
    expect([for (final p in read.all) p.name], ['A', 'C', 'D']);
    expect(read.active, 1);
    await start({'places': '{mal'});
    expect(await PlaceStore().read(), isNull);
  });
}
