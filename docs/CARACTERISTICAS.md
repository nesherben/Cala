# Cala 1.0: características

- **Fecha:** 23-12-2026
- **Estado:** aprobada el 23-12-2026; el widget (C9) se añadió después y se ha hecho según la propuesta de abajo
- **Meta:** app terminada y subida a la prueba cerrada de Google Play antes del 7 de enero de 2027
- **Uso:** esta lista decide qué entra. Los detalles (medidas, colores, servicios) están en `ESPECIFICACIONES.md`. Lo que no esté aquí no entra en la 1.0.

## 1. En una frase

Abres la app y ves qué tiempo hace en tu ciudad en un paisaje de píxeles que cambia con la hora y el cielo; deslizas el dedo y ves cómo será el resto del día.

## 2. Entra en la 1.0

### C1. Escena viva
- Cala con las 15 capas del prototipo, animada a 16 imágenes por segundo.
- Refleja hora, nubes, lluvia, nieve, niebla, tormenta y viento de los datos.
- Sin amanecer o anochecer: siempre de día con sol de medianoche, siempre de noche en la noche polar.
- **Hecha cuando:** sale bien en 7 cielos × 4 horas, sin saltos entre ellos, y calcula cada imagen en menos de 12 ms en un móvil de gama media.

### C2. Tiempo por horas
- Una barra por hora real del día: 24, o 23 y 25 en los cambios de hora.
- Tocar o arrastrar cambia al momento la hora, la escena, la temperatura y los seis datos.
- Datos: sensación, lluvia, viento, humedad, amanece y anochece.
- Hora sin datos: barra baja con trama y «Sin datos» al elegirla.
- **Hecha cuando:** el arrastre no bloquea el desplazamiento vertical y pasan las pruebas de los días de 23 y 25 horas en Madrid.

### C3. Siete días, y los siete anteriores
- Los siete anteriores, a petición del usuario (24-12-2026).
- Botones con día, icono, máxima y mínima. Al cambiar de día se conserva la hora.
- **Hecha cuando:** los días son los de la ciudad, aunque el móvil esté en otra fecha.

### C4. «Ver el día» y «Ahora»
- «Ver el día» recorre las horas, una cada 650 ms, y se para al final o con cualquier otra acción.
- «Ahora» vuelve a hoy y a la hora actual de la ciudad. Solo aparece si no se está ya ahí.

### C5. Ciudad y ubicación
- Primer arranque con dos opciones: «Usar mi ubicación» y «Buscar ciudad». El permiso solo se pide al tocar la primera.
- La bienvenida cuenta qué hace la app y, en la versión de Play, ofrece conectar con Google Drive para guardar o recuperar el diario.
- Búsqueda con hasta 6 resultados. Se guardan hasta 5 ciudades (C13 de `FUNCIONES.md`).
- Ubicación precisa, o la aproximada si es lo que se da; redondeada a 2 decimales al guardarla y al pedir el tiempo (petición del usuario, 27-12-2026: con la aproximada salía otra ciudad).
- «Seguir mi ubicación», apagada al instalar: los widgets cambian solos de ciudad con la app cerrada (petición del usuario, 28-12-2026).
- Si la búsqueda falla, se avisa y se ofrece «Usar mi ubicación».
- **Hecha cuando:** funcionan permiso denegado, denegado para siempre y ubicación apagada.

### C6. Datos fiables
- Open-Meteo como principal y MET Norway de respaldo, con la fuente siempre visible.
- «Un café para Cala»: propina voluntaria por PayPal, al final de la pantalla y sin nada a cambio (petición del usuario, 26-12-2026).
- Sin conexión: últimos datos guardados con su hora. Sin datos: causa del error y «Reintentar».
- Deslizar hacia abajo actualiza. Si los datos aún valen, dice «Actualizado a las 11:40».
- Nunca se muestran datos de ejemplo.
- **Hecha cuando:** pasan las pruebas de 429, tiempo agotado y ambos servicios caídos, y la versión final funciona en modo avión.

### C7. Accesible
- Con «quitar animaciones», escena fija y sin «Ver el día».
- TalkBack lee la hora, la temperatura y el cielo, y puede mover las barras.
- Letra del sistema al 200 % sin cortes y contraste mínimo de 4,5:1.

### C8. Lista para Google Play
- Icono pixelado, pantalla de arranque, política de privacidad y ficha con capturas.
- Desde el 24-12-2026, a petición del usuario: icono que cambia de color con la hora y el tiempo, unidades, esfera para Wear OS, sonido, modo de pruebas y actualización desde GitHub (F3 y F5 a F11 de `FUNCIONES.md`).
- También a petición suya, el mismo día: escena más viva, detalles según el tiempo, juego con el gato y widget del gato (E5 a E8 de `FUNCIONES.md`).
- Y también: añadir widgets desde la app, decir la ciudad al compartir, y aire y polen con su dibujo, y más datos por grupos (C15, F16, F17, F18 y E9 de `FUNCIONES.md`).
- Y también: adornos ligeros en las fiestas de cada país y con las estaciones, y una pantalla de ajustes generales (E11 y F19 de `FUNCIONES.md`).
- Y también: widgets que se actualizan solos, avisos de lluvia y diario del estado de ánimo, con su widget y, en la versión de Google Play, su copia en Google Drive (E12, F20, F21 y F23 de `FUNCIONES.md`).
- Y también: paisajes según el lugar, con Cala siempre presente. Son diecisiete: cala, ciudad, montaña, campo, desierto, selva, norte, trópico, sabana, arrozales, hielo, viñedo, bosque, atlántico, estepa, altiplano y canales (F22 de `FUNCIONES.md`).
- Y también: cincuenta ciudades con fondo propio, que se puede apagar en los ajustes (petición del usuario, 28 y 29-12-2026; F34 de `FUNCIONES.md`).
- Y también: los widgets del tiempo, el reloj y el gato pueden quedarse en una ciudad distinta de la de la app (F23 de `FUNCIONES.md`).
- Y también: la lista de los widgets puestos, para cambiarles la ciudad sin depender de la pantalla de inicio, y accesos rápidos al mantener pulsado el icono (F23 y F35 de `FUNCIONES.md`; petición del usuario, 2-1-2027).
- Y también: el paisaje como fondo de pantalla, el que cambia solo con la hora y el tiempo o uno a gusto de cada cual, que también puede seguir la hora y el tiempo reales, animado o quieto (F24 de `FUNCIONES.md`).
- Y también: avisos de lo destacado del tiempo, en el mismo ajuste que los de lluvia (F30 de `FUNCIONES.md`).
- Y también: resumen del día, avisos de aire, sol fuerte y polen, y horario de los avisos a elegir (F31 de `FUNCIONES.md`; petición del usuario, 28-12-2026).
- Y también: pantalla LCD, toda la app en un gris verdoso para descansar la vista, y ajustes ordenados por temas (F32 y F19 de `FUNCIONES.md`; petición del usuario, 28-12-2026).
- Y también: el tiempo en una notificación fija y callada, y más juegos en el widget del gato (F25 y E8 de `FUNCIONES.md`).

### C9. Widget de pantalla de inicio
- Desde el 23-12-2026 hay un segundo widget con reloj, a petición del usuario (E4 de `FUNCIONES.md`).
- Tamaño mínimo: 2 celdas de ancho × 1 de alto. Se puede estirar en las dos direcciones y se adapta a la cuadrícula.
- Siempre con la escena de la hora actual. El contenido depende del espacio:

| Tamaño | Contenido |
|---|---|
| 2×1 | Escena y temperatura |
| 3×1 o más ancho | Lo anterior, ciudad y estado del cielo |
| 2 filas | Lo anterior, máxima y mínima |
| 4×2 o más | Lo anterior y las próximas horas |

- La escena es una imagen fija que cambia cada hora: Android no permite animarla como en la app.
- Desde el 24-12-2026 se actualiza solo con la app cerrada, a petición del usuario (E12 de `FUNCIONES.md`). Sin red usa la previsión guardada y, si se queda sin horas, dice «Abre Cala para actualizar».
- Tocarlo abre la app. Sin ciudad elegida, dice «Elige tu ciudad».
- **Hecha cuando:** se ve bien en 2×1, 3×1, 4×1, 2×2 y 4×2, y cambia de hora con la app cerrada.

## 3. No entra en la 1.0

| Qué | Por qué | Cuándo |
|---|---|---|
| Más idiomas que español e inglés | No hacen falta para probar la idea | Sin fecha |
| Avisos oficiales, iOS, tableta | Igual | Sin fecha |
| Música lofi | Propuesta del usuario para más adelante (`FUNCIONES.md`, «Propuestas») | Después de la 1.0 |
| Icono que se estira y se hace widget | Igual; depende de cada marca de móvil | Sin fecha |

## 4. Si falta tiempo

Se recorta en este orden, sin tocar lo demás:

1. «Ver el día» (C4).
2. Tamaños grandes del widget: se quedaría con escena, temperatura, ciudad y estado.
3. Detalles de la escena: ojos y cola del gato, vaivén del velero, espuma.

No se recorta: datos reales, funcionamiento sin conexión, permisos ni accesibilidad.
