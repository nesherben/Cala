# Cala

App Flutter (Android primero) del tiempo en píxeles. Interfaz en español. Meta: terminada y subida a la prueba cerrada de Google Play antes del 7-1-2027.

## Documentos, por orden de autoridad
1. `docs/CARACTERISTICAS.md`: qué entra en la 1.0. Lo que no esté, no entra.
2. `docs/HOJA_DE_RUTA.md`: fases, decisiones y correcciones aprobadas.
3. `docs/ESPECIFICACIONES.md`: detalles. En dibujo manda el código de `lib/scene/`; `docs/prototipo/cala.html` es solo el origen.

## Reglas
- Una fase cada vez; al acabar se enseña y el usuario la aprueba.
- Solo servicios gratuitos de mapas y del tiempo. Lo que necesite cuentas o datos del usuario se deja aparte y se avisa.
- `scene` no conoce la red ni los datos; `data` no conoce la interfaz.
- Comentarios del código en español.

## Motor de la escena
- Al cambiar el dibujo: pasar `flutter test` (`composition_test` y `transition_test` vigilan los formatos y que nada salte), subir `_version` en `lib/data/widget_publisher.dart` y ejecutar `dart run tool/make_icon.dart`.
- Respetar el orden de `SceneRandom`: ruido, estrellas, nubes y gotas.

## Para continuar
Si existe `docs/TRASPASO.md`, leerlo primero: dice dónde se quedó el trabajo y qué falta por responder.
