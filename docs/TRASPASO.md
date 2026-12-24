# Traspaso (24-12-2026)

Estado en `docs/HOJA_DE_RUTA.md`, apartado 5, y en `docs/FUNCIONES.md` (los tres ciclos, terminados). Aquí, solo lo que falta. Borrar cuando ya no haga falta.

## Depende del usuario
1. **Correo de contacto**, creado para la app. Sirve para MET Norway y para la política de privacidad (`docs/tienda/privacidad.html`, marcado como pendiente).
2. **Nombre e identificador** definitivos. Ahora «Cala» e `io.github.nesherben.cala`; quedan fijos con la primera subida.
3. **Clave de subida** a Google Play (abajo).
4. **Play Console:** crear la app, aceptar la firma de Play, rellenar ficha y declaraciones (respuestas en `docs/tienda/ficha.md`), crear la prueba cerrada y la lista de probadores.
   - Repetirlo para la esfera (`docs/tienda/reloj/ficha.md`): es otra aplicación y necesita activar Wear OS en los formatos avanzados.
   - La política de privacidad necesita una dirección pública. El repositorio es público: puede servirla GitHub Pages, cuando tenga el correo.
5. **Probar en un móvil real**, sobre todo cómo suena la cala, la ubicación, la fluidez, la vibración de las barras, el widget, compartir y que el icono cambie sin moverse del escritorio.

Para llegar al 7-1-2027: correo, clave y política publicada antes del 2-1, y envío a revisión el 5-1.

## Clave de subida
Crear la clave una sola vez y guardar una copia: sin ella hay que pedir el cambio a Google.

```
keytool -genkey -v -keystore <carpeta>/cala-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Después, `android/key.properties` (git no lo guarda):

```
storeFile=<carpeta>/cala-upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

## Generar el paquete para Play
`flutter build appbundle --release --flavor play --dart-define=MET_CONTACT=correo --dart-define=TESTER=false`

`TESTER=false` quita el modo de pruebas (`@TEST`); para la prueba cerrada se puede dejar.

Sin `android/key.properties` se detiene y lo dice. Sin `MET_CONTACT` la app funciona, pero sin servicio de respaldo.

## Publicar en GitHub
1. Subir la versión en `pubspec.yaml` (nombre y número) y compilar: `flutter build apk --release --target-platform android-arm,android-arm64,android-x64`.
2. Publicar `app-github-release.apk` con el nombre `Cala-<versión>.apk` y la etiqueta `v<versión>`: así lo encuentra el actualizador.
3. Va firmado con la clave de pruebas de este equipo. Sin ella, los móviles no aceptarán la actualización: conviene guardar una copia de `~/.android/debug.keystore`.
4. Antes de publicar un cambio en el actualizador, probarlo entero en el emulador: compilar con `--build-name` y `--build-number` más bajos que lo publicado, pulsar «Actualizar» y llegar hasta «Aplicación instalada». Las pruebas no cubren la parte nativa; así se escaparon los dos fallos de la 1.4.0.

## Esfera del reloj
- Compilar, desde `watchface/`: `../android/gradlew -p . assembleRelease` (APK) o `bundleRelease` (Play). Necesita `watchface/local.properties` con la ruta del SDK (`sdk.dir=...`).
- En Play es **otra aplicación**, con su propia ficha (`docs/tienda/reloj/ficha.md`) y su identificador: `io.github.nesherben.cala.watchface`. Usa la misma clave de subida.
- Instalar en un reloj con depuración por wifi: `adb install watchface-release.apk`, y elegir «Cala» entre las esferas.
- Ponerla con órdenes: `adb shell am broadcast -a com.google.android.wearable.app.DEBUG_SURFACE --es operation set-watchface --es watchFaceId io.github.nesherben.cala.watchface`.
- Emulador: `emulator -avd cala_wear`. Con una ubicación simulada recibe el tiempo real; los demás cielos se vieron forzando los valores en una copia.
- Si cambia el dibujo de la esfera, `dart run tool/make_watchface.dart` y pasarle los validadores de https://github.com/google/watchface. La muestra `preview.png` es una captura del emulador.

## Cómo probar
- SDK de Android: `%LOCALAPPDATA%\Android\Sdk` (`adb` no está en el PATH).
- Emulador: `emulator -avd keepinv_phone -no-snapshot`. No tiene ubicación por red: para probarla hay que añadir un proveedor con `cmd location providers add-test-provider network`.
- `tool/make_reference.js` ya no hace falta: comparaba la escena con el prototipo.
- Regenerar los sonidos: `python tool/make_sounds.py` (necesita `numpy` y `ffmpeg`).
- Regenerar lo dibujado: `dart run tool/make_icon.dart` y `python tool/make_font.py` (necesita `fonttools`).
- Rendimiento del motor: `dart compile exe tool/bench_scene.dart`.
