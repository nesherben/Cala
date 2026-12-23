# Cala

App Flutter (Android primero) del tiempo en píxeles. Interfaz en español. Meta: terminada y subida a la prueba cerrada de Google Play antes del 7-1-2027.

## Documentos, por orden de autoridad
1. `docs/CARACTERISTICAS.md`: qué entra en la 1.0. Lo que no esté, no entra.
2. `docs/HOJA_DE_RUTA.md`: fases, decisiones y correcciones aprobadas.
3. `docs/ESPECIFICACIONES.md`: detalles. En dibujo manda `docs/prototipo/cala.html`.

## Reglas
- Una fase cada vez; al acabar se enseña y el usuario la aprueba.
- Solo servicios gratuitos de mapas y del tiempo. Lo que necesite cuentas o datos del usuario se deja aparte y se avisa.
- `scene` no conoce la red ni los datos; `data` no conoce la interfaz.
- Comentarios del código en español.

## Motor de la escena
- `node tool/make_reference.js` ejecuta el prototipo y guarda las referencias de `test/fixtures/`. Al portar una capa: quitar allí su recorte, regenerar y pasar `flutter test`.
- Respetar el orden de `SceneRandom`: ruido, estrellas, nubes y gotas.

## Para continuar
Si existe `docs/TRASPASO.md`, leerlo primero: dice dónde se quedó el trabajo y qué falta por responder.
