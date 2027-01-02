# Cala: hoja de ruta

- **Fecha:** 23-12-2026
- **Estado:** fases 1 a 7 programadas el 23-12-2026, seguidas y a petición tuya. Después, tres ciclos de mejoras (`FUNCIONES.md`). Falta probar en un móvil real y la fase 8 (subida).
- **Qué hace la app:** `ESPECIFICACIONES.md`. Este documento dice en qué orden se construye, qué falta por decidir y qué habría que corregir en las especificaciones.

## 1. Calendario

**Meta:** app terminada y subida a la prueba cerrada antes del 7 de enero de 2027. Qué entra está en `CARACTERISTICAS.md`.

| Fase | Fechas | Qué verás al terminar |
|---|---|---|
| 0. Acuerdo | 23 dic | Características y decisiones cerradas |
| 1. Motor | 24 dic | Cielo, astros y mar animados en el móvil |
| 2. Datos | 26 dic | Temperatura real de una ciudad, en texto simple |
| 3. Escena completa | 27-28 dic | La cala igual que en el prototipo |
| 4. Pantalla principal | 29-30 dic | Barras, datos y días reales |
| 5. Ciudad y ubicación | 31 dic | La app utilizable en cualquier ciudad |
| 6. Widget | 1-2 ene | El tiempo en la pantalla de inicio, desde 2×1 |
| 7. Cierre | 3-4 ene | Versión final probada con y sin red |
| 8. Subida | 5 ene | Enviada a la prueba cerrada |
| Margen | 6 ene | Correcciones |

Las fechas dejan hueco para que pruebes y apruebes cada fase. Si vas más rápido, se adelanta.

### Tareas tuyas, en paralelo

- **Nombre e identificador:** «Cala» e `io.github.nesherben.cala`, confirmados por el usuario el 24-12-2026. Quedan fijos con la primera subida.
- **Antes del 2 ene:**
  - Correo de contacto creado para la app: lo piden MET Norway y la política de privacidad (`docs/tienda/privacidad.html`).
  - ~~Clave de subida (`DESARROLLO.md`).~~ Hecha el 25-12-2026; falta que el usuario guarde una copia.
  - Política de privacidad: ya se publica en https://nesherben.github.io/Cala/. Ya lleva el correo de contacto (25-12-2026).
  - ~~Crear la app en Play Console y rellenar ficha y declaraciones~~ Hecho el 25-12-2026: «Cala: Weather» (desde el 27-12-2026, «Cala: El tiempo en píxeles» y, en inglés, «Cala: Weather in Pixels»), gratis, 11 declaraciones, ficha en español e inglés, prueba cerrada Alpha en 178 países. Google aprobó la 1.13.3 (29) el 25-12-2026. El mismo día se cambió Alpha al grupo de probadores de KeepInventory: los 14 días cuentan desde que haya 12 apuntados.
  - Lo mismo para la esfera, que es otra aplicación (`docs/tienda/reloj/ficha.md`): hay que activar Wear OS en los formatos avanzados.
- **Antes de enviarla:** probar en un móvil y un reloj reales, sobre todo el sonido, la ubicación, la fluidez, la vibración de las barras, los widgets, compartir y el cambio de icono.
- **Antes del 5 ene:** lista de probadores; pueden ser los de KeepInventory.

### Después de la subida

Google puede tardar en revisar la primera versión. Para salir a producción pide 12 probadores durante 14 días seguidos y luego revisa la solicitud, normalmente en 7 días o menos.

### Versión 1.22.0: antes del 9 de enero

Lleva también las fechas nuevas (decisión del usuario, 28-12-2026), con el código 52. Las ciudades con fondo propio van en la 1.23.0.

El 28-12-2026 el usuario decidió enviarla antes del 9 de enero, el día en que le han dicho que sale la app, después de haber pensado dejarla para más tarde. Riesgo avisado: «Seguir mi ubicación» lleva un permiso que Google revisa aparte y puede retrasar la salida. Pasos, por orden:

1. Publicar la política de privacidad nueva (`docs/tienda/privacidad.html`): sale sola al llegar a `master`.
2. Subir la versión a Play en borrador: la declaración del permiso solo se puede rellenar con una versión que lo lleve.
3. En Play Console, rellenar la declaración con el texto de `docs/tienda/ficha.md` y el enlace al vídeo (`cala-background-location.mp4`, en el Drive del usuario): antes hay que dejar que lo abra quien tenga el enlace. Repasar también «Seguridad de los datos».
4. Cambiar en la ficha las capturas rehechas.
5. Enviarla a revisión y publicarla en GitHub.
6. Probar «Seguir mi ubicación» en un móvil de verdad, moviéndose.

### Versión 1.18

Pedida por el usuario el 26-12-2026. Una fase cada vez; cada una se enseña antes de programarla y se aprueba al acabar. El detalle está en `FUNCIONES.md`. El color por estación (F26) queda para otro día.

| Fase | Qué | Qué verás antes |
|---|---|---|
| 1 | Cinco tamaños de población (F27) | Los cinco tamaños juntos, de día, de noche y en widget |
| 2 | Calendario lunar (F29, pedido el 27-12-2026) | La fila y el calendario en el emulador |
| 3 | Agua y cala según los datos (F28) | Antes y después |

Las fases 1 y 2 salieron en la 1.18.0. La 3 está hecha y sale en la siguiente.

## 2. Decisiones que faltan

| N.º | Pregunta | Propuesta | Hace falta en |
|---|---|---|---|
| 1 | Identificador de la app | Resuelta el 24-12-2026: `io.github.nesherben.cala` | – |
| 2 | ¿Cómo cambian los fondos según la ubicación? | Decidida el 24-12-2026: diecisiete paisajes según el lugar, o el que se elija (F22 de `FUNCIONES.md`) | – |
| 3 | ¿El widget pide datos con la app cerrada? | Cambiada por el usuario el 24-12-2026: sí, y también hay avisos de lluvia (E12 y F20 de `FUNCIONES.md`) | – |
| 4 | Correo de contacto para MET Norway | Uno creado para la app, no el personal: viaja en cada petición y se puede extraer de la app | Fase 2 |
| 5 | Nombre definitivo | Resuelta el 24-12-2026: «Cala» | – |

## 3. Correcciones a las especificaciones

Aprobadas el 23-12-2026. Si contradicen a `ESPECIFICACIONES.md`, mandan estas. Huecos o contradicciones encontrados al leerlas junto al prototipo.

| N.º | Sección | Problema | Propuesta |
|---|---|---|---|
| A | 2.1 y 4 | Se piden 24 barras, pero también días de 23 y 25 horas | Una barra por hora real del día: 23, 24 o 25 |
| B | 5.2 | Si Open-Meteo falla, MET Norway da el tiempo, pero no hay respaldo para buscar ciudades | Aceptarlo en la versión 1: avisar y ofrecer «Usar mi ubicación» |
| C | 4 y 7 | Sin amanecer o anochecer (Tromsø), la escena no sabe si pintar día o noche | Sol de medianoche: siempre de día. Noche polar: siempre de noche |
| D | 2.1 | Con MET Norway pueden faltar horas de hoy, y no se dice cómo se ven | Barra baja con trama y «Sin datos» al elegirla |
| E | 5.4 | Al deslizar para actualizar con datos aún válidos no pasa nada, y parece un fallo | Mostrar «Actualizado a las 11:40» |
| F | 1 | Android puede ignorar «solo vertical» en pantallas grandes | No diseñar para tableta, pero comprobar que no se rompe |

Añadidas al programar, el 23-12-2026:

| N.º | Sección | Problema | Solución aplicada |
|---|---|---|---|
| G | 3 | En Pixelify Sans no se distinguen 2, 5 y 8 en letra pequeña, y la C parece una O | Fuente propia derivada, con otras cifras, C, G, Z y %. Se genera con `tool/make_font.py` |
| H | 5.1 | En la noche polar, Open-Meteo no da `null`, sino amanecer igual a anochecer | Se detecta y decide el cálculo propio del sol |
| I | 5.1 | Open-Meteo usa un desfase fijo toda la semana: con cambio de hora, sus días no empiezan a medianoche | Las fechas se calculan con la zona horaria de la ciudad |
| J | 6 | Con precisión mínima, o si fallan los servicios de Google, no llega la ubicación | Precisión media y segundo intento directo a Android, de 6 s cada uno. Desde la 1.20.0 se pide también el preciso |
| K | 2.1 | Los textos sobre la escena pueden tapar la temperatura con letra grande | La temperatura baja lo que haga falta |

## 4. Forma de trabajo

1. Antes de cada fase: lista corta de lo que se hará y cómo se comprobará. La apruebas tú.
2. Durante la fase: pruebas automáticas de la lógica y comparación de la escena con el prototipo.
3. Al terminar: prueba en el móvil o en el emulador, capturas y tu visto bueno.
4. Solo servicios gratuitos de mapas y del tiempo. Lo que necesite una cuenta o un dato tuyo se deja aparte, sin simularlo, y se sigue con la interfaz y las funciones.
5. Los cambios de comportamiento se escriben primero en `ESPECIFICACIONES.md` y después en el código. Entre el 23 y el 24-12-2026 no se cumplió: se apuntaron en `FUNCIONES.md` a la vez que el código. Las especificaciones se pusieron al día el 24-12-2026.

## 5. Qué hay hecho ya

Versión 1.24.8 de la app, con los puntos de la fila de días que salen y se van poco a poco, del 2-1-2027, para GitHub y la prueba cerrada de Play. La 1.24.7, con la lista de widgets puestos para cambiarles la ciudad, widgets que cambian en un par de segundos, accesos rápidos en el icono y trama en los extremos de la fila de días, del 2-1-2027, para GitHub y la prueba cerrada de Play. La 1.24.6, con las casas bien asentadas en la ladera y la muralla de la ciudadela en escalera y por paisajes, del 2-1-2027, para GitHub y la prueba cerrada de Play. La 1.24.5, más fluida (fondo animado al doble de imágenes y vistas previas más ligeras), del 1-1-2027. La 1.24.4, con el fondo a tu gusto que puede seguir la hora y el tiempo reales, del 1-1-2027. La 1.24.3, con los fallos de una revisión completa arreglados (los widgets cambian de ciudad aunque se salga enseguida de la app), del 31-12-2026. La 1.24.2, con los widgets que ya no se quedan sin paisaje y el diario a la medida de cada tamaño, del 30-12-2026; la 1.24.1, con los widgets repasados (se renuevan cada hora con la app cerrada, el diario se marca sin abrirla), publicada en GitHub y enviada a la prueba cerrada de Play el 29-12-2026; la 1.24.0, con cincuenta ciudades y su interruptor, y la 1.23.0, con las 25 primeras, el mismo día. La 1.22.0, con la ubicación en segundo plano, figura como publicada en esa prueba desde el 28-12-2026. Esfera 1.4.4, con diseño nuevo y paisaje a elegir, solo en GitHub, en la misma publicación. Desde ahora, cada versión sale a la vez en los dos sitios. El servicio de respaldo (MET Norway) se queda apagado en lo publicado: basta con Open-Meteo (decisión del usuario, 1-1-2027).

- **Escena:** dibujo propio, con más detalle que el prototipo, y cambios sin saltos (E1 y E2 de `FUNCIONES.md`).
- **Paisajes:** diecisiete, según el lugar o el que se elija (F22), con el viento moviendo la tierra hacia donde sopla (E13). Y cincuenta ciudades con fondo propio (F34), que se pueden apagar.
- **Datos:** Open-Meteo, caché, uso sin conexión y búsqueda. MET Norway programado y apagado: falta que el usuario confirme el correo que irá en cada petición (`tool/publicar.sh` lo lee de `MET_CONTACT`).
- **Interfaz:** todo C1-C7 de `CARACTERISTICAS.md` y las funciones de `FUNCIONES.md`.
- **Widgets:** tiempo, tiempo con reloj, gato y diario. El del tiempo, con imagen propia en cada tamaño; visto en 2×1, 4×1, 2×2 y 4×2, y con cambio de hora con la app cerrada. Todos menos el diario pueden tener su propia ciudad (F23).
- **Idiomas:** español e inglés, según el móvil (F1 de `FUNCIONES.md`).
- **Reloj:** esfera para Wear OS 5 en `watchface/` (F3), vista en el emulador.
- **Tienda:** icono, gráfico, capturas, ficha y política de privacidad en `docs/tienda/`. Capturas del móvil en español y en inglés, y las de la esfera, hechas con la 1.16.2 y la 1.4.2; las de ciudad, con la 1.16.3 y la 1.4.3; la del fondo de pantalla, con la 1.16.4; Altea, Ålesund y el calendario lunar, con la 1.18.0.
- **Comprobado en el emulador el 24-12-2026:** tamaño de tableta en vertical y variante de Play sin el actualizador ni su permiso. En Android 7.0 fallaba la conexión: corregido, sin repetir la prueba allí.
- **Pruebas automáticas** en GitHub con cada subida.
- **Enlace a Google Play:** en el README desde el 27-12-2026, antes de salir al público (petición del usuario); avisa de que puede no encontrarse mientras dure la prueba cerrada. **Al salir al público:** quitar ese aviso y poner `playStoreLive` a `true` en `lib/data/updater.dart`, que enseña el enlace en la versión de GitHub. Las firmas son distintas: hay que desinstalar una para poner la otra, y en GitHub no hay copia en Drive; el diario se lleva en un archivo desde la 1.20.0.
- **Sin comprobar:** reloj real, móvil real de gama media y TalkBack con una persona.
