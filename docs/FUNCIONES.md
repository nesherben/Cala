# Cala: funciones de los tres ciclos

- **Fecha:** 23-12-2026
- **Origen:** el dueño dio autonomía total para tres ciclos de análisis, documento y desarrollo. Las decisiones de aquí las tomó el asistente con esa autonomía y el dueño puede cambiarlas.
- **Relación con los demás documentos:** amplía `CARACTERISTICAS.md`. Lo que no esté en ninguno de los dos no entra.
- **Límites que siguen en pie:** servicios gratuitos y sin cuenta, sin anuncios ni propinas, sin permisos nuevos, una sola pantalla y las 30 imágenes de referencia intactas.

Estados: ☐ pendiente, ☑ hecha y comprobada, ✗ descartada al desarrollar (con motivo).

## Ciclo 1: ¿va a llover? y arrastre continuo

### ☑ C10. La lluvia, en su hora
- **Qué pasa hoy:** Open-Meteo da en cada fila la lluvia de la hora anterior, y el código del cielo va con ella (comprobado en 142 de 144 cambios). Cala la enseña una hora tarde.
- **Comportamiento:** cielo, probabilidad, cantidad, rachas y UV salen de la fila siguiente, buscada por instante. Temperatura, sensación, humedad, nubes y viento son del momento.
- **Límites:** se piden 8 días y se enseñan 7. Sin fila siguiente, la hora no se enseña.
- **Hecha cuando:** lluvia solo en la fila de las 17 se ve a las 16, y pasan los días de 23 y 25 horas.

### ☑ C11. Frase de lluvia
- **Se ve:** una línea sobre las barras que responde a «¿va a llover?» para el día elegido; hoy, solo desde la hora actual. No cambia al arrastrar.
- **Textos:** «Lluvia de 17 a 19», «Lluvia hasta las 19», «Lluvia desde las 17», «Lluvia todo el día», «Posible lluvia…» (máximo del tramo por debajo del 50 %), «Podría llover (hasta 45 %)» (sin tramo, con 30 % o más) y «Sin lluvia prevista». Con más tramos se añade «y más tarde». Nombra el cielo más severo del tramo.
- **Límites:** usa los mismos tramos que la trama de las barras. Si faltan horas, no afirma que no lloverá.
- **Hecha cuando:** hay prueba de cada caso y cabe al 200 %.

### ☑ C12. Cantidad, rachas y UV
- **Se ve:** tres datos más: «Cantidad» (mm), «Rachas» (km/h) y «UV» («6 alto»).
- **Niveles de UV:** 0-2 bajo, 3-5 moderado, 6-7 alto, 8-10 muy alto, 11 o más extremo.
- **Límites:** un dato que falta todo el día no ocupa sitio; si falta una hora, «–». Con MET Norway, «Lluvia» desaparece y queda «Cantidad».
- **Hecha cuando:** se lee una caché antigua sin fallar y cabe a 320 dp y al 200 %.

### ☑ D1. Viento continuo
- Nubes, cielo y nieve avanzan con el recorrido acumulado del viento, no con `segundos × viento`. Así no saltan al cambiar de hora. El viento se suaviza como lo demás.
- **Hecha cuando:** en el segundo 300, pasar de 3 a 19 km/h mueve cada nube menos de 2 píxeles por imagen.

### ☑ D2. Barras que miran al futuro
- Las horas posteriores a la elegida, en el color suave (contraste 4,5:1); las anteriores, en el 2. La trama de lluvia usa el color de su lado.
- Hoy, una raya marca la hora real bajo su barra.
- Cambia la regla de colores de `ESPECIFICACIONES.md` 2.1.

### ☑ D3. Arrastre con velero
- El marcador es el velero de Cala navegando sobre las barras. Cada hora cruzada con el dedo da un toque de vibración; «Ver el día» no vibra.

### ☑ D7. La semana, a la vista
- Los días pasan delante de los datos y se recorta el espacio vacío. En un móvil de 411×914 dp se ven sin desplazar los siete días con su mínima y la primera fila de datos.

## Ciclo 2: uso diario y claridad

### ☐ C13. Hasta 5 ciudades
- **Se ve:** al abrir «Buscar» sin escribir, «Tus ciudades» con la activa marcada y «Quitar» en las demás. La pantalla principal no cambia y el widget sigue a la activa.
- **Límites:** una ciudad repetida se activa, no se duplica. La sexta pide quitar una. La activa no se quita. Una sola «Mi ubicación». Solo se piden datos de la activa. Sin conexión se abre lo guardado de esa ciudad; si no hay, se avisa y no se cambia.
- **Hecha cuando:** se conservan la ciudad y la previsión de la versión anterior, y se cambia entre dos ciudades en modo avión.

### ☐ C14. Widget honesto
- Con una previsión de más de 24 horas, dice «Datos del lunes» en vez del estado del cielo; en 2×1, un punto y el aviso en la descripción para TalkBack.

### ☐ D4. Temperatura con marea
- Al cambiar, los dígitos se transforman fila a fila en unos 250 ms: de abajo arriba si sube, de arriba abajo si baja. Si cambia el número de cifras o el signo, cambio directo. La temperatura se alinea con el nombre de la ciudad.

### ☐ D5. Cubierto de verdad
- Con más del 95 % de nubes no se ve el disco del sol ni de la luna, solo un halo.

### ☐ D6. Icono más claro
- El gato con la cola a la izquierda, a contraluz, y el faro dentro de la máscara circular.

### ☐ D9. Widget mejor encuadrado
- En dos filas se ve el mar; en una, la luz del faro. Los avisos llevan el gato.

## Ciclo 3: lo que distingue a Cala

### ☐ C15. Compartir la escena
- **Se ve:** «Compartir» en el pie. Abre el menú de Android con una imagen de 1080×1350: escena elegida, ciudad, día, hora, temperatura, cielo y atribución.
- **Límites:** con «Mi ubicación» no se pone lugar. Sin datos no hay botón. Sin permisos ni paquetes nuevos.

### ☐ C16. Luna real
- La luna tiene la fase de esa noche, en la app y el widget, y se invierte en el hemisferio sur. En las referencias se dibuja como en el prototipo.

### ☐ D8. Primer arranque que lo demuestra
- Sin ciudad, la escena cambia cada 4 segundos de hora y cielo, sin temperatura para que no parezcan datos. Quieta con «quitar animaciones» y con la búsqueda abierta.

### ☐ D10. Vida ocasional
- De día y con buen tiempo, tres gaviotas cada 40 segundos. De noche despejada, una estrella fugaz cada 45.

## Fallos corregidos

### Ciclo 1
- La lluvia y el cielo se veían una hora tarde (C10).
- Una respuesta mal formada del servicio dejaba la pantalla cargando para siempre; ahora es un fallo con «Reintentar».
- Cerrar la búsqueda mientras cargaba podía dejar la pantalla vacía.
- Una respuesta lenta de una ciudad podía mezclarse con la siguiente; cada ciudad tiene ahora su archivo.
- La pausa de una hora por exceso de peticiones se olvidaba al cerrar la aplicación.
- Con el reloj del móvil atrasado a medianoche no aparecía la previsión.
- La escena pedía fotogramas a la velocidad de la pantalla; ahora solo 16 por segundo, y ninguno cuando no se ve.
- «Ver el día» seguía corriendo al abrir otra pantalla.
- El widget podía superar la memoria permitida en tamaños grandes y dibujaba en el hilo principal.
- La copia de seguridad de Android ya no incluye las previsiones guardadas.

Lo que no tiene prueba automática (widget nativo y copia de seguridad) se ha revisado leyendo el código; del widget se ha visto en el emulador el tamaño 2×2.

## Descartado

| Qué | Por qué |
|---|---|
| Avisos de lluvia | Piden permiso y trabajo con la app cerrada; con datos viejos avisarían mal |
| Widget que se conecta solo | Contradice la decisión 3 de la hoja de ruta; C14 evita el engaño |
| Radar, avisos oficiales | Otro servicio, otra pantalla o una clave |
| Calidad del aire y polen | Otro servicio; polen solo en Europa y en temporada. Primer candidato para la 1.1 |
| Más de 7 días, presión, rocío, visibilidad | Poco fiable o ruido para la mayoría |
| °F, otros idiomas, paisajes, tableta, iOS | Siguen fuera, como en `CARACTERISTICAS.md` |
