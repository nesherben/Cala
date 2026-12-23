# Traspaso (23-12-2026)

Estado en `docs/HOJA_DE_RUTA.md`, apartado 5, y en `docs/FUNCIONES.md` (los tres ciclos, terminados). Aquí, solo lo que falta. Borrar cuando ya no haga falta.

## Depende del usuario
1. **Correo de contacto**, creado para la app. Sirve para MET Norway y para la política de privacidad (`docs/tienda/privacidad.html`, marcado como pendiente).
2. **Nombre e identificador** definitivos. Ahora «Cala» e `io.github.nesherben.cala`; quedan fijos con la primera subida.
3. **Clave de subida** a Google Play (abajo).
4. **Play Console:** crear la app, aceptar la firma de Play, rellenar ficha y declaraciones (respuestas en `docs/tienda/ficha.md`), crear la prueba cerrada y la lista de probadores.
   - La política de privacidad necesita una dirección pública. El repositorio es privado, y GitHub Pages gratis pide uno público: hará falta otro repositorio solo para esa página, u otro sitio.
5. **Probar en un móvil real**, sobre todo la ubicación, la fluidez, la vibración de las barras, el widget y compartir.

Para llegar al 7-1-2027: correo, clave y política publicada antes del 2-1, y envío a revisión el 5-1.

## Clave de subida
Crear la clave una sola vez y guardar una copia: sin ella hay que pedir el cambio a Google.

```
keytool -genkey -v -keystore C:/Users/nestor/cala-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Después, `android/key.properties` (git no lo guarda):

```
storeFile=C:/Users/nestor/cala-upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

## Generar el paquete para Play
`flutter build appbundle --release --dart-define=MET_CONTACT=correo`

Sin `android/key.properties` se detiene y lo dice. Sin `MET_CONTACT` la app funciona, pero sin servicio de respaldo.

## Cómo probar
- SDK de Android: `C:\Users\nestor\AppData\Local\Android\Sdk` (`adb` no está en el PATH).
- Emulador: `emulator -avd keepinv_phone -no-snapshot`. No tiene ubicación por red: para probarla hay que añadir un proveedor con `cmd location providers add-test-provider network`.
- `tool/make_reference.js` ya no hace falta: comparaba la escena con el prototipo.
- Regenerar lo dibujado: `dart run tool/make_icon.dart` y `python tool/make_font.py` (necesita `fonttools`).
- Rendimiento del motor: `dart compile exe tool/bench_scene.dart`.
