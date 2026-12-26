# Cala: compilar, probar y publicar

Lo que queda por hacer no va aquí: está en `HOJA_DE_RUTA.md`.

## Clave de subida
Crear la clave una sola vez y guardar una copia: sin ella hay que pedir el cambio a Google.

```
powershell -ExecutionPolicy Bypass -File tool\crear_clave.ps1
```

Pide la contraseña, crea `cala-upload.jks` en la carpeta del usuario y escribe `android/key.properties`, que git no guarda. Si ya existe alguno de los dos, no toca nada.

## Generar el paquete para Play
`flutter build appbundle --release --flavor play --dart-define=MET_CONTACT=correo`

El modo de pruebas (`@TEST`) nunca va en la versión de Play.

Sin `android/key.properties` se detiene y lo dice. Sin `MET_CONTACT` la app funciona, pero sin servicio de respaldo.

## Publicar en GitHub
1. Subir la versión en `pubspec.yaml` (nombre y número) y compilar: `flutter build apk --release --target-platform android-arm,android-arm64,android-x64`.
2. Publicar `app-github-release.apk` con el nombre `Cala-<versión>.apk` y la etiqueta `v<versión>`: así lo encuentra el actualizador.
3. Compilar también la ligera, `flutter build apk --release --target-platform android-arm64`, y publicarla en la misma versión como `Cala-<versión>-arm64.apk`. No usar `--split-per-abi`: cambia el número de versión.
4. Va firmado con la clave de pruebas de este equipo. Sin ella, los móviles no aceptarán la actualización: conviene guardar una copia de `~/.android/debug.keystore`.
5. Antes de publicar un cambio en el actualizador, probarlo entero en el emulador: compilar con `--build-name` y `--build-number` más bajos que lo publicado, pulsar «Actualizar» y llegar hasta «Aplicación instalada». Las pruebas no cubren la parte nativa; así se escaparon los dos fallos de la 1.4.0.

## Esfera del reloj
- **Antes de compilar, `dart run tool/make_watchface.dart`:** las imágenes `scene_*.png` (más de 5.000) no se guardan en git. El resto de recursos, sí.
- Compilar, desde `watchface/`: `../android/gradlew -p . assembleRelease` (APK) o `bundleRelease` (Play). Con `-Pgithub` firma con la clave de pruebas, la misma de las versiones de GitHub, para que se actualicen encima; sin ella, con la de subida a Play. Necesita `watchface/local.properties` con la ruta del SDK (`sdk.dir=...`).
- En Play es **otra aplicación**, con su propia ficha (`docs/tienda/reloj/ficha.md`) y su identificador: `io.github.nesherben.cala.watchface`. Usa la misma clave de subida.
- Instalar en un reloj con depuración por wifi: `adb install watchface-release.apk`, y elegir «Cala» entre las esferas.
- Ponerla con órdenes: `adb shell am broadcast -a com.google.android.wearable.app.DEBUG_SURFACE --es operation set-watchface --es watchFaceId io.github.nesherben.cala.watchface`.
- Emulador: `emulator -avd cala_wear`. Con una ubicación simulada recibe el tiempo real; los demás cielos se vieron forzando los valores en una copia.
- Si cambia el dibujo de la esfera, generarla otra vez y pasarle los validadores de https://github.com/google/watchface. La muestra `preview.png` es una captura del emulador.

## Cómo probar
- SDK de Android: `%LOCALAPPDATA%\Android\Sdk` (`adb` no está en el PATH).
- Emulador: `emulator -avd keepinv_phone -no-snapshot`. No tiene ubicación por red: para probarla hay que añadir un proveedor con `cmd location providers add-test-provider network`.
- `tool/make_reference.js` ya no hace falta: comparaba la escena con el prototipo.
- Regenerar los sonidos: `python tool/make_sounds.py` (necesita `numpy` y `ffmpeg`).
- Regenerar lo dibujado: `dart run tool/make_icon.dart` y `python tool/make_font.py` (necesita `fonttools`).
- Rendimiento del motor: `dart compile exe tool/bench_scene.dart`.

## Publicar una versión

Cada versión sale **a la vez en GitHub y en Google Play**, con el mismo número: `bash tool/publicar.sh <notas.md>`. Las diferencias están en los sabores:

| | `github` | `play` |
|---|---|---|
| Archivo | dos APK: para todos los móviles y solo arm64 | un AAB |
| Actualizaciones | las busca y descarga la app, con el gato corriendo | las da Play |
| Modo `@TEST` | sí | no |
| Copia del diario en Google Drive | no | sí |
| Firma | la de siempre en GitHub | clave de subida; Play firma con la suya |

## Subir a Google Play por la API

`python tool/play.py status` muestra las versiones de cada canal y `python tool/play.py upload <aab> --track alpha --name "1.14.0 (30)"` sube un paquete en borrador; con `--send`, además lo envía a revisión. Antes de subir hay que cambiar las notas de la versión en `NOTES`.

Usa la cuenta de servicio `cala-releases` del proyecto `cala-weather`, que en Play Console solo entra en Cala y solo puede publicar en canales de pruebas. Su clave está en `~/cala-play-api.json`: es un secreto y nunca va al repositorio.
