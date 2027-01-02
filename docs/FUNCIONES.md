# Cala: funciones de los tres ciclos

- **Fecha:** 23-12-2026
- **Origen:** el dueño dio autonomía total para tres ciclos de análisis, documento y desarrollo. Las decisiones de aquí las tomó el asistente con esa autonomía y el dueño puede cambiarlas.
- **Relación con los demás documentos:** amplía `CARACTERISTICAS.md`. Lo que no esté en ninguno de los dos no entra.
- **Límites que siguen en pie:** servicios gratuitos y sin cuenta, sin anuncios, sin permisos nuevos y una sola pantalla.

Estados: ☐ pendiente, ☑ hecha y comprobada, ✗ descartada al desarrollar (con motivo).

## Ciclo 1: ¿va a llover? y arrastre continuo

### ☑ C10. La lluvia, en su hora
- **Qué pasa hoy:** Open-Meteo da en cada fila la lluvia de la hora anterior, y el código del cielo va con ella (comprobado en 142 de 144 cambios). Cala la enseña una hora tarde.
- **Comportamiento:** cielo, probabilidad, cantidad, rachas y UV salen de la fila siguiente, buscada por instante. Temperatura, sensación, humedad, nubes y viento son del momento.
- **Límites:** se piden 8 días y se enseñan 7. Sin fila siguiente, la hora no se enseña.
- **Hecha cuando:** lluvia solo en la fila de las 17 se ve a las 16, y pasan los días de 23 y 25 horas.

### ☑ C11. Frase de lluvia
- **Se ve:** una línea sobre las barras que responde a «¿va a llover?» para el día elegido; hoy, solo desde la hora actual. No cambia al arrastrar.
- **Textos:** «Lluvia de 17 a 19», «Lluvia hasta las 19», «Lluvia desde las 17», «Lluvia todo el día», «Posible lluvia…» (máximo del tramo por debajo del 50 %), «Podría llover (hasta 45 %)» (sin tramo, con 30 % o más) y «Sin lluvia prevista». Con uno o dos tramos se dicen sus horas: «Lluvia de 9 a 11 y de 17 a 19», «Posible lluvia de 9 a 10 y tormenta de 17 a 18» (petición del usuario, 24-12-2026: antes solo salía uno). Con tres o más, «Lluvia intermitente de 8 a 17» o «Lluvia intermitente todo el día». Nombra lo que más dura y añade lo distinto con sus horas: «Lluvia de 9 a 18, con tormenta de 12 a 14».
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
- Los días pasan delante de los datos y se recorta el espacio vacío. En un móvil de 411×914 dp se ven sin desplazar los días con su mínima y la primera fila de datos. Desde la 1.8.3 la fila de días se desliza y enseña cinco a la vez, más anchos (petición del usuario, 24-12-2026).

## Ciclo 2: uso diario y claridad

### ☑ C13. Hasta 5 ciudades
- **Se ve:** al abrir «Buscar» sin escribir, «Tus ciudades» con la activa marcada y «Quitar» en las demás. La pantalla principal no cambia y el widget sigue a la activa.
- **Límites:** una ciudad repetida se activa, no se duplica. La sexta pide quitar una. La activa no se quita. Una sola «Mi ubicación». Solo se piden datos de la activa. Sin conexión se abre lo guardado de esa ciudad; si no hay, se avisa y no se cambia.
- **Quitar:** sin confirmación, con «Deshacer» hasta cerrar la hoja. Al cerrarla se borra lo guardado de esa ciudad.
- **Una guardada** se abre al momento con lo que haya y se renueva después.
- **Nombres repetidos:** llevan debajo la región y el país.
- **Hecha cuando:** se conservan la ciudad y la previsión de la versión anterior, y se cambia entre dos ciudades en modo avión.

### ☑ C14. Widget honesto
- Con una previsión de más de 24 horas, dice «Datos del lunes» en vez del estado del cielo; en 2×1, «Del lunes» bajo los dígitos, y si no cabe, una marca cuadrada. TalkBack lo lee siempre.

### ☑ D4. Temperatura alineada
- La temperatura empieza donde el nombre de la ciudad.
- ✗ La «marea» (transformar los dígitos fila a fila) se descarta: apenas se notaría fuera de «Ver el día» y, al arrastrar rápido, enseñaría cifras falsas a medias.

### ☑ D5. Cubierto de verdad
- Con el cielo cubierto, o con más del 95 % de nubes, no se ve el disco del sol ni de la luna, solo un halo.

### ☑ D6. Icono más claro
- El gato con la cola a la izquierda, a contraluz, y el faro dentro de la máscara circular. **Sustituido por F5.**

### ☑ D9. Widget mejor encuadrado
- La escena se recortaba desde la linterna del faro hacia abajo. **Sustituido por E3.**
- En dos filas se ve el mar; en una, la luz del faro. Los avisos llevan el gato.

## Ciclo 3: lo que distingue a Cala

### ☑ C15. Compartir la escena
- **Se ve:** «Compartir» en el pie. Abre el menú de Android con una imagen de 1080×1350: escena elegida, ciudad, día, hora (en «Ahora», al minuto), temperatura, cielo y atribución.
- **Límites:** con «Mi ubicación» no se pone lugar, salvo con el interruptor «Compartir con ubicación», pedido por el usuario (24-12-2026). Está al lado del botón, apagado al instalar, y solo sale si se sabe la ciudad. Sin datos no hay botón. Sin permisos ni paquetes nuevos.
- La fecha va completa, porque la imagen se verá otro día. La imagen se borra a partir de una hora después.

### ☑ C16. Luna real
- La luna tiene la fase de esa noche, en la app y el widget, y se invierte en el hemisferio sur.
- Hay una sola fase por noche, la de su medianoche. Comprobada con 15 fechas del Observatorio Naval de EE. UU., con menos de una hora de error.
- Sale tras el pueblo y no a la izquierda, donde la tapaba la temperatura. Su posición no es la hora real de salida.

### ☑ D8. Primer arranque que lo demuestra
- Sin ciudad, la escena cambia cada 4 segundos de hora y cielo, sin temperatura para que no parezcan datos. Quieta con «quitar animaciones» y con la búsqueda abierta. «Fuentes y privacidad» se puede leer antes de dar la ubicación.

### ✗ D10. Vida ocasional
- De día y con buen tiempo, tres gaviotas cada 40 segundos. De noche despejada, una estrella fugaz cada 45.
- **Descartada:** en una consulta corta casi nadie la vería, y la estrella se confunde con las gotas y el haz del faro.

## Dibujo nuevo, a petición del usuario (23-12-2026)

### ☑ E1. Escena con más detalle
- **Se ve:** islote con una cara iluminada y otra en sombra, acantilado con estratos y grietas, pueblo en bancales con tejados, ventanas y ermita, faro con balcón y linterna, embarcadero, barca, gaviotas, espigas y un gato mayor. El mar refleja lo que tiene encima.
- Unos 225 píxeles de ancho en vez de 165; fueron 270 hasta que el usuario lo pidió un poco más pixelado.
- «En dibujo manda el prototipo» queda superado. Se han quitado las 30 imágenes de referencia, que comparaban con él.

### ☑ E5. Qué se mueve y qué no
- **Quietos siempre:** la tierra, las casas, el faro y las nubes. La hierba y las pitas también.
- **Se mueven** desde la 1.7.0, a petición del usuario («le falta vida»): el mar y la espuma, la barca, las gaviotas y el gato, además del velero, la luz del faro, la lluvia, la nieve y el rayo.
- Los juncos se mecen con el viento de la hora elegida: quietos por debajo de 5 km/h y más doblados y deprisa hasta 50 km/h.
- El mar se redibuja 6 veces por segundo y lo quieto, solo al cambiar la hora o el cielo.

### ☑ E6. Detalles según el tiempo
| Se ve | Cuándo |
|---|---|
| Humo en las chimeneas | Sensación de 13 °C o menos; más humo hasta 4 °C |
| Agua por el acantilado | Más de 0,3 mm por hora; al máximo con 6 mm |
| Manga de viento en el embarcadero | Rachas de más de 20 km/h; tensa con 65 |
| Sombrilla en el embarcadero | UV de 2 o más, sin lluvia a la vista ni mucho viento, y sin adornos de fiesta |
| Barcas de pesca con farol | De noche, sin lluvia y con poco viento; más barcas cuanto más oscura la luna |
| Luciérnagas | Noches templadas, húmedas y sin viento |

- Si el servicio no da el dato, el detalle no sale. En los widgets pequeños y en el reloj tampoco.
- Código en `lib/scene/painters/life_painter.dart`.

### ☑ E7. Jugar con el gato
- Se llama Cala: así lo dicen la bienvenida, los widgets y el README.
- Tocarlo es una caricia: cierra los ojos, sube un corazón y mueve más la cola.
- Tocar o arrastrar a los lados por la escena trae una mariposa (de noche, una luciérnaga: una bola de luz que late): la sigue con la cabeza y, si se acerca, le da un zarpazo.
- Se duerme si no se le toca: a los 20 s de noche y a los 90 s de día. Si se moja (E10) o al acariciarlo con lluvia, agacha las orejas, se sacude y suelta gotas; con frío lleva bufanda.
- El arrastre vertical sigue siendo de la pantalla. Sin animaciones no hay juego: solo la postura.

### ☑ E8. Widget del gato
- 2×2 celdas, sin cambiar de tamaño: el gato a contraluz del sol o la luna, con la hora y el tiempo en pequeño.
- **Cala vive en el inicio** (1.17.0, petición del usuario del 26-12-2026: una mascota virtual que interactúe). De vez en cuando pide algo con un bocadillo: un pez, el ovillo o mimos. Se toca en cualquier sitio y se le concede. Recién puesto pide los tres seguidos, para presentarse; después, mimos a las 3 h, jugar a las 4 h y comer a las 6 h, con tres cuartos de hora de calma tras cada cosa. Dormido o con tormenta no pide nada.
- Nunca enferma, ni se muere, ni manda avisos: si no se le hace caso, espera.
- Sin nada que pedir, el juego depende de dónde se toque: cabeza, mimos; aire a los lados, mariposa; cuerpo, ovillo; suelo, pez. Con siete toques seguidos se echa una siesta. La franja de arriba abre la aplicación.
- Su día: saluda con la zarpa por la mañana, sestea de 14 a 16, mira a los lados y duerme de noche. La lluvia, la tormenta, el calor y el frío mandan sobre eso.
- Cada acción son doce imágenes seguidas que empiezan y acaban sentado: ni saltos ni cortes (`lib/scene/pet_strip.dart`). Hay una lámina por hora para 48 horas; después se repite la de la misma hora.
- **Reposo tranquilo** (petición del usuario, 28-12-2026): si el tiempo no manda, está unos 15 segundos sentado, moviendo la cola, y después hace un gesto: saluda, espanta la mariposa o mira a los lados. Las cuatro primeras imágenes son la calma y el widget las repite de ida y vuelta, así que no gasta más memoria.
- El lector de pantalla dice lo que viene al tocar el aire: mariposa, luciérnaga, gota o copo.
- **Regalos** (1.17.1, petición del usuario del 26-12-2026: acabarlo). Cada cosa que pide y se le da suma cariño, que nunca baja. Con 3, 10 y 25 sale un bocadillo con un paquete; al tocarlo se abre y Cala estrena, para siempre, un collar con medalla, un cojín y una caja de cartón donde duerme. Los tres primeros deseos ya dan el collar.
- El regalo se ve en cuanto se redibuja la lámina: unos segundos, con red. Jugar sin que lo pida no suma. En tormenta no hay cojín, porque se esconde tras la roca; con bufanda, el collar queda debajo.

### ☑ E2. Todo cambia poco a poco
- Hora, cielo, nubes, lluvia, nieve, niebla, tormenta y colores pasan de un estado a otro sin saltos. El sol y la luna se esconden tras el horizonte, las nubes se forman, las gaviotas se desvanecen y las ventanas se encienden una a una.
- La temperatura rueda como un contador: hacia arriba si sube y hacia abajo si baja.
- **Hecha cuando:** en todos los pares de cielos a cuatro horas, y en cada paso de una hora a la siguiente, ninguna zona de la imagen cambia de golpe.

### ☑ E3. Widget con imagen propia en cada tamaño
- El widget anota sus medidas y la app compone una imagen para ellas, una por hora: nada sale recortado ni ampliado de más. Los puntos miden lo mismo que en la app.
- **Límite:** al cambiar el tamaño, hasta abrir la app se usa el formato más parecido, ajustado.

### ☑ E4. Widget con reloj
- **Se ve:** «Cala con reloj», un segundo widget con la hora y la fecha grandes, los grados y la ciudad encima, y las próximas horas en 4×2. Sin sitio, quita primero la fecha y luego la línea del tiempo.
- La hora la mueve Android (`TextClock`), con el formato de 12 o 24 horas del móvil. La fecha va en la imagen, con la letra y el idioma de la app, y cambia con la alarma de medianoche: con el móvil dormido puede tardar unos minutos. Tras los números, la escena baja de tono en trama, sin degradados. Sin permisos, sin alarmas exactas y sin despertar a la app. Sin previsión, el reloj sigue y se pide abrir Cala.
- **Límite:** Android no deja usar la fuente de píxeles en un texto que se mueve solo. Se usa la monoespaciada del sistema, partida en puntos con una rejilla.
- Es la hora del móvil, no la de la ciudad elegida.

## Idiomas y reloj, a petición del usuario (24-12-2026)

### ☑ F1. Español e inglés
- Se usa el primero de los idiomas del móvil, por orden, que sea español o inglés. Si no hay ninguno, inglés.
- Al cambiar el idioma del móvil cambian la app y los widgets, sin reiniciar nada. El widget traduce por su cuenta, aunque la app siga cerrada.
- Textos de la app en `lib/core/strings.dart`, con las dos versiones juntas. Los del widget, en `res/values` (inglés) y `res/values-es`.
- El nombre de una ciudad se queda en el idioma en que se buscó. «Mi ubicación» sí cambia.
- En inglés, el decimal va con punto y las horas siguen en 24 h.

### ☑ F2. Firma
- «Hecho por Nestor Hernandez» al final de la pantalla principal, en la bienvenida y en «Fuentes y privacidad». El nombre está en `authorName`, en `strings.dart`.

### ☑ F3. Esfera para Wear OS
- Aplicación aparte, en `watchface/`: Google Play no admite la esfera dentro de la del móvil. Funciona sola, sin el móvil ni la app Cala.
- Formato Watch Face Format 2, el que da el tiempo: Wear OS 5 o posterior. Solo recursos, sin código ni permisos.
- Muestra la hora (12 o 24 h según el reloj), la fecha en el idioma del reloj, los grados y el paisaje según el cielo: 7 cielos en 7 momentos del día, y las 8 fases de la luna con el cielo despejado o con claros.
- **Reparto (rediseño del 26-12-2026, a petición del usuario):** el paisaje ocupa la parte de arriba, sin letras encima; la hora y los datos van debajo, sobre el color del suelo.
- **Paisaje:** en los ajustes de la esfera se elige entre cinco, los más distintos entre sí (cala, ciudad, montaña, sabana y hielo), con vista en directo, o se guardan varias copias con distinto paisaje. Hasta la 1.4.3 eran diecisiete; se redujeron para simplificarla (petición del usuario, 26-12-2026). No puede seguir al lugar: el formato no da la ubicación.
- Con el tiempo se ven el icono del cielo, los grados y la mínima y máxima. La letra de la unidad va debajo del grado; la mínima y máxima no la repiten. También se elige la unidad (la del reloj, °C o °F). La mínima y máxima se ven siempre: su ajuste se quitó en la 1.4.4 para simplificarla. El idioma es el del reloj.
- El tiempo es el que da el propio reloj, no Open-Meteo. Su aviso de «es de día» para ahora y las dos horas siguientes decide el alba y el ocaso. Sin tiempo, cielo despejado, día de 7 a 19 y «--°». Con datos viejos siguen saliendo, más apagados; con un cielo desconocido, nubes y claros.
- Al mirar el reloj se mueven unos 8 segundos el mar, el velero, la cola del gato, la lluvia y la nieve; luego se queda quieta, para no gastar batería. Son recortes: animar la pantalla entera pasaría de los 100 MB que admite Google Play.
- En reposo: fondo negro con la hora, la fecha y los grados bajo el perfil del paisaje elegido en una línea tenue, con el gato y las luces encendidas (petición del usuario, 24-12-2026). Enciende menos del 15 % de la pantalla que admite Google (un 12 % con la ciudad y cerca del 15 % en el peor caso, medido en el emulador).
- En el hemisferio sur la luna sale como en el norte.
- Todo lo genera `dart run tool/make_watchface.dart`, con el formato `round` del motor.

### ☑ F4. Dónde estoy
- Con la ubicación del móvil, el título es el pueblo o la ciudad, y debajo pone «Mi ubicación». Igual en la lista de ciudades; en los widgets, solo el nombre.
- Lo dice el servicio de mapas del propio Android (`Geocoder`): gratis y sin clave. Con la ubicación precisa recibe la posición sin redondear, que no se guarda: redondeada podía caer en la ciudad de al lado.
- Llega después del tiempo, para no retrasarlo. Si no hay respuesta, se queda «Mi ubicación» y se repite al actualizar.
- Al compartir solo se dice la ciudad si se enciende su interruptor (C15).
- Sigue al móvil: al abrir la app, volver a ella o actualizar, mira dónde está (cada cinco minutos como mucho) y, si se ha movido 2 km o más, cambia de sitio; si es menos, comprueba si la ciudad sigue siendo la misma. Solo si ya hay permiso: el permiso se pide únicamente al tocar «Usar mi ubicación».

### ☑ F5. Icono que cambia de color
- **Se ve:** siempre el faro y el gato a contraluz. Solo cambian los colores: con el cielo abierto, los de la hora (amanecer, día, atardecer y noche); cubierto, con niebla, lluvia, nieve o tormenta, los de ese tiempo, más oscuros de noche. Son 14. El de la tienda es el del atardecer.
- La 1.3.0 tenía nueve dibujos distintos con el velero; el usuario pidió volver al faro y el gato.
- **Cuándo cambia:** al salir de la app y, con ella cerrada, a la hora en que toca otro según la previsión de la ciudad elegida. No con la app a la vista.
- **Límites:** usa la previsión guardada, sin conectarse. Pasadas 24 horas sin datos nuevos, vuelve al del atardecer. Sin widgets ni avisos de lluvia no hay datos nuevos hasta abrir la app. Con los iconos con tema de Android 13 manda el color del móvil.
- **Cómo:** un alias por icono en el manifiesto y `WeatherIcon.kt`. Los alias no se pueden quitar ni cambiar de nombre en otra versión. `IconActivity` hace de puerta: sin ella, cada cambio quitaba Cala de «recientes».
- Otros lanzadores que no sean el de Pixel pueden tardar en cambiarlo o moverlo de sitio.

### ☑ F6. Unidades
- **Se ve:** en «Ajustes» (F19): temperatura (°C, °F), viento (km/h, mph, m/s, nudos) y lluvia (mm, in). La cala arriba y una tarjeta por medida, con el dato de la hora elegida, que cambia al tocar otra unidad.
- La unidad va en pequeño junto a cada valor; en los grados, la C o la F va debajo del «°»: en el número grande, los datos, los días, los widgets y la imagen de compartir.
- Al instalar se eligen solas según el país del móvil. Valen para la app, los widgets y la imagen de compartir. Los datos se guardan siempre en las unidades del servicio.

### ☑ F19. Ajustes
- **Se ve:** «Ajustes» en el pie, en lugar de «Unidades» (24-12-2026): cuatro botones en una fila quedaban estrechos. Dentro, por temas (petición del usuario, 28-12-2026): «Aspecto», «Avisos», «Unidades» y «General». Cada cosa dice en una frase qué hace; el paisaje se abre al tocarlo.

### ☑ F12. Fuentes y privacidad, más visual
- La cala arriba; lo que Cala no tiene (cuentas, anuncios, estadísticas) con dibujos; y una tarjeta por asunto con icono, título y resumen. Al tocarla se abre el texto completo, que es el mismo de antes.
- Apartado propio «Código fuente», con un botón al repositorio de GitHub (petición del usuario, 24-12-2026). Sale en todas las versiones, también en la de Play.

### ☑ F13. Cielo en la línea de tiempo
- Detrás de las barras, el cielo del día elegido en trama: estrellas de noche, y clarea y oscurece a las horas reales de amanecer y anochecer.
- Sobre la hora elegida va el sol, que sale, sube y se pone; de noche, la luna, con la misma fase que en la escena.
- Encima, la hora elegida. En «Ahora» es la hora real de la ciudad, al minuto y con un relojito.

### ☑ F14. Movimiento de la interfaz
- El velero, el sol y la luna se deslizan de una hora a otra; las barras crecen al cambiar de día y el recuadro del día se desplaza. Los datos cambian con un fundido, las tarjetas se despliegan y las pantallas entran por partes.
- Todo es corto y solo al tocar algo: nada se repite. Con «Quitar animaciones» de Android no hay ninguna. En la escena sigue moviéndose solo lo acordado.

### ☑ F7. Modo de pruebas
- Escribir `@TEST` en «Buscar» abre la app de verdad con datos inventados y un panel para ver cada cielo, hora, luna, animación, fallo y aviso. No toca las ciudades guardadas ni se conecta. «Enviar al widget y al icono» sí cambia los del móvil, hasta la próxima previsión.
- **Solo en la de GitHub:** la versión de Play nunca lo lleva (25-12-2026). En otra, se quita con `--dart-define=TESTER=false`.

### ☑ F8. Actualización desde GitHub
- La versión de GitHub mira si hay otra publicada, la descarga si el usuario lo pide, comprueba su huella SHA-256 y abre el instalador de Android, que pide confirmación.
- El aviso es una fila fina. Al descargar, un gato corre por la barra de progreso.
- Si se va la conexión a la mitad, el gato se sienta, avisa, y la descarga sigue donde estaba. «Cancelar» la para y borra lo bajado: la barra se vacía y el gato se cae. Sin animaciones, vuelve al aviso sin más.
- La de Google Play no lleva nada de esto, ni el permiso para instalar: allí actualiza Play. Son dos variantes, `github` y `play`.
- Cada publicación debe llevar `Cala-<versión>.apk`, para cualquier móvil y para las versiones hasta la 1.7.2, y desde la 1.8.0 también `Cala-<versión>-arm64.apk`, más ligero. Los dos, firmados con la misma clave.

### ☑ F9. Colores de cada cielo
- La tormenta es gris plomo, también de noche; antes era morada. El cubierto tiene sus propios grises y no enseña el sol; antes salía con los colores del despejado. La lluvia es azul grisácea y la niebla, gris neutra.
- Vale para la escena, los widgets, el icono y la esfera.

### ☑ F10. Sonido de la cala
- **Se ve:** un altavoz junto a «Buscar». Empieza apagado y se recuerda. Al encenderlo aparece el volumen multimedia del móvil, que es el que manda.
- **Capas:** olas siempre; viento según su fuerza; lluvia; truenos al azar en la tormenta; sirena del faro con niebla; grillos en noches despejadas, sin viento y con 12 °C o más. Pasan de una a otra poco a poco, también al arrastrar por las horas.
- **Límites:** suena solo con Cala a la vista. Calla con una llamada, si otra aplicación empieza a sonar o al quitar los auriculares. Si ya sonaba música, la acompaña.
- **Cómo:** `lib/domain/sound_mix.dart` decide cuánto suena cada capa y `Ambience.kt` las mezcla. Los sonidos los genera `python tool/make_sounds.py`: no hay grabaciones de nadie.

### ☑ F11. Luz que sigue al sol
- **Se ve:** la roca, las casas, el faro, los árboles, las nubes y las velas se aclaran por el lado del sol o de la luna. Las formas, puertas y ventanas no se mueven nunca.
- Sustituye a la luz fija de E5, que se puso porque antes la pared en sombra cambiaba de sitio y las casas parecían girar.
- **Cómo:** un mapa de normales en píxeles (`lib/scene/relief_map.dart`), idea del usuario. La tierra se dibuja una vez y la luz se calcula aparte.
- Vale también para los widgets, compartir y la esfera, que la lleva en sus siete momentos del día.

### ☑ F15. Actualizar sin salir del dibujo
- Pedido por el usuario (24-12-2026): fuera el círculo y el recuadro de Android.
- Al tirar hacia abajo se abre una fila bajo la escena con un sol al que le salen los rayos; de noche, una luna que crece. Giran mientras se actualiza y la misma fila dice cómo ha ido. Se cierra a los 4 s.
- Al final de la pantalla, encima de «Hecho por», sale la versión instalada.

### ☑ F16. Añadir widget desde la app
- **Se ve:** «Widgets» en el pie. Una tarjeta por widget, con su dibujo y «Añadir»: Android enseña su ventana y lo coloca.
- **Límites:** el botón solo sale si la pantalla de inicio admite el encargo. Si aun así falla, se explica cómo ponerlo a mano. No se avisa ni se insiste en ningún otro sitio.

### ☑ F17. Aire y polen
- **Se ve:** «Aire» («37 aceptable») y «Polen» («alto») entre los datos, y una línea bajo la de la lluvia si el polen del día es moderado o alto: «Polen de olivo alto».
- **Límites:** el polen solo existe en Europa y en temporada. Sin dato no ocupa sitio. Servicio, umbrales y atribución, en el apartado 5.1 bis de `ESPECIFICACIONES.md`.

### ☑ F18. Más datos, por grupos
- Pedido por el usuario el 24-12-2026: «añade todo», «pero hazlo con sentido».
- **Se ve:** los datos van en cuatro grupos: Tiempo, Sol y luna, Aire y Mar. Son nuevos la flecha del viento, que apunta hacia donde sopla, las horas de sol, la luna, la presión, las olas, la temperatura del agua, la nieve en el suelo y la visibilidad.
- **Solo cuando importan:** el mar, en la costa; la nieve, si hay en el suelo. Desde la 1.18, la visibilidad sale siempre, junto a las nubes. Desde la siguiente, «Suelo» sustituye al punto de rocío y a la nieve: los grados del suelo y si está seco, mojado, con rocío, escarcha, hielo o nieve (petición del usuario, 27-12-2026).
- **Unidades:** olas en metros o pies, nieve en cm o pulgadas y presión en hPa o inHg, según la unidad de lluvia; visibilidad en km o, con el viento en mph, en millas.

### ☑ E9. El gato y el aire
- **Polen moderado o alto:** cada ocho segundos echa la cabeza atrás y estornuda. Por la escena flotan motas verdes de un píxel, más cuantas más haya, llevadas por el viento. La lluvia las quita.
- **Aire malo:** mascarilla. El cielo se oscurece y se agrisa desde un índice de 50, al máximo con 110.
- El verde es el único color fuera de la paleta: se pinta después de la trama. En los widgets no salen las motas; en el del gato, sí la mascarilla. En el reloj, nada: no tiene el dato.

### ☑ E11. Fiestas y estaciones
Pedido por el usuario el 24-12-2026: de todo el mundo, muy discretas, cada una en su país, con fechas perpetuas y sin eclipses.

| Dónde | Fiestas y su adorno |
|---|---|
| Muchos países | Navidad (luces, ciprés con estrella y gorro, solo el 24 y el 25 de diciembre, o el 6 y el 7 de enero donde toca; hasta la 1.10.0 el árbol y las luces duraban un mes, y al usuario le sobraba), Nochevieja y Año Nuevo (fuegos sobre el mar y gorro de fiesta), San Valentín (corazones de humo), Carnaval (banderines y confeti), Pascua occidental y ortodoxa (huevos), Halloween (calabaza) |
| Todo el mundo | Día del Gato, 8 de agosto (corona), Perseidas y Gemínidas, 13 y 14 de diciembre (estrellas fugaces), salvo muy al sur las primeras, y Día de los Océanos, 8 de junio (cola de ballena, solo con mar) |
| Asia oriental | Año Nuevo lunar, Fiesta de los Faroles, Setsubun, Día del Gato japonés, Hinamatsuri, Día de los Niños (carpas), Nacimiento de Buda, barcos dragón, Tanabata (bambú con deseos), Obon (farolillos en el agua), Fiesta de la Luna, Chuseok |
| India y sudeste asiático | Makar Sankranti (cometas), Holi, Ganesh Chaturthi, Diwali, Songkran, Vesak, Loy Krathong |
| Países musulmanes | Ramadán, Eid al-Fitr, Eid al-Adha (farolillos) |
| Irán y Asia Central | Nowruz |
| Israel | Pésaj, Rosh Hashaná, Janucá (una luz más cada noche) |
| Etiopía y Eritrea | Timkat, Enkutatash, Meskel (hoguera) |
| América | Reyes, Inti Raymi, Día de Canadá, 4 de Julio, Pachamama, Independencia de México, Día de Muertos, Acción de Gracias, Velitas en Colombia |
| Europa | Reyes en España, San Patricio, Día del Libro en España (libro y rosa), Walpurgis (hoguera), San Juan (hoguera), solsticio nórdico, 14 de julio en Francia, Virgen del Carmen, Bonfire Night en el Reino Unido, San Martín en Alemania, Austria y Suiza (farolillos), Santa Lucía |
| Estaciones | Primavera, rama de almendro; verano, girasoles; otoño, hojas; invierno, farol en las puertas. Al revés en el sur y ninguna en los trópicos |

- **Se lee:** el nombre de la fiesta bajo la hora, en la misma línea que la lluvia, y «Empieza el invierno» el primer día de cada estación.
- **Fechas:** `lib/domain/almanac.dart` las calcula; `test/feast_test.dart` las compara con las publicadas de 2026 a 2035. Las musulmanas pueden variar un día en cada país, según se vea la luna. Loy Krathong y Holi tienen un día de margen y por eso duran dos o tres.
- **Fuera:** las Fallas, porque el adorno va por países y saldría en toda España; Matariki (Nueva Zelanda), porque la fija una ley hasta 2052 y el cálculo falla algún año; y los eclipses, por decisión del usuario.
- **Widgets:** en los pequeños quedan solo las luces, el fuego y lo que flota; el gato lleva su gorro en el suyo. En la esfera del reloj, nada: sus imágenes no dependen de la fecha.
- **Modo de pruebas:** «Fiesta o estación» deja elegir cualquiera.

### ☑ E10. Cala según el tiempo
Elegidos por el usuario el 24-12-2026.

| Cuándo | Qué hace |
|---|---|
| Lluvia | Se sienta bajo un paraguas de gajos, abombado y con luz y sombra, que asoma cerrado por detrás y se abre separando las varillas, se mece, se inclina hacia la lluvia y suelta gotas. Con rachas de unos 35 km/h o más, cada 16 s se le da la vuelta, se moja y se sacude; nunca mientras se abre |
| Tormenta | Con cada rayo da un salto con la cola ahuecada y se esconde tras la roca, con los ojos asomando. Sale antes del siguiente y se sacude. Sin paraguas |
| Sensación de 32 °C o más | Se tumba y se abanica con la cola, con un abanico de pliegues |
| Sensación de 0 °C o menos | Tirita y echa vaho. Si nieva, a su lado hay un muñeco de dos bolas, con dos puntos por ojos y la sombra en trama al lado contrario de la luz, que crece durante el día y se deshace a medianoche |
| Buen tiempo: 17 a 30 °C, sin lluvia, viento ni aire malo | Cada 30 s una mariposa se le posa en la oreja, Cala levanta la zarpa y se va; si Cala se mueve antes, huye. De noche, una luciérnaga |

- De día y con luna, un filo de luz marca el lado del gato que da a la luz. Los objetos llevan luz y sombra en trama; el gato sigue siendo una silueta lisa.
- Al acariciarlo o jugar deja lo que hacía y atiende. Al acariciarlo con lluvia sigue sacudiéndose.
- Valen también para su widget, que en reposo enseña el estado de esa hora. De noche, sin lluvia ni nieve, ahí duerme. En los demás widgets y en el reloj, el gato solo posa.

### ☑ E12. Widgets que se actualizan solos
- Petición del usuario del 24-12-2026. Antes solo pedían datos al abrir la app.
- **Cómo:** `RefreshJob` (en `Background.kt`) usa el programador de Android, sin paquetes nuevos: arranca Cala sin pantalla, `runInBackground` hace el trabajo y se cierra. Sigue tras reiniciar el móvil.
- **Límites:** Android retrasa estos trabajos si se usa poco la app o hay ahorro de batería, y algunas marcas los cortan. No hay forma honesta de prometer una hora exacta.

### ☑ F20. Avisos de lluvia
- Petición del usuario del 24-12-2026. Desde la 1.21.1, dentro de «Avisos del tiempo». Las reglas están en `rain_alert.dart` y `background_refresh.dart`.

### ☑ F21. Diario: ¿cómo estás hoy?
- **Origen:** la 1.10.0 traía «tu mes en píxeles», un paisaje por día que se rellenaba solo. Al usuario le pareció mal enfocado (24-12-2026): quiere un diario desde que se instala, sin días que no se hayan vivido, como los calendarios de estado de ánimo en píxeles, con el tiempo de cuando se apunta y con su widget.
- **Cómo:** `diary.dart` tiene los estados y el tiempo guardado, `diary_store.dart` lo escribe en `journal.json` y `JournalWidget.kt` lee ese mismo archivo. Los paisajes automáticos de la 1.10.0 (`diary.json`) se borran: no eran apuntes.
- **Límite conocido:** en la versión de GitHub no hay copia de seguridad: si se desinstala la app o se cambia de móvil, se pierde. En la de Google Play está F23.

### ☑ F23. Copia del diario en Google Drive (era P5)
- **Decisión del usuario:** un gestor de copias, solo en la versión de Google Play (24 y 25-12-2026).
- **Cómo:** `Drive.kt` (una por sabor; la de GitHub está vacía) pide el permiso con la biblioteca de Google, `drive_backup.dart` lleva el archivo por la API de Drive y `backup_controller.dart` decide cuándo. El comportamiento está en `ESPECIFICACIONES.md`, «Copia del diario».
- **Por qué no la copia automática de Android:** no se puede ver, ni restaurar cuando se quiera, ni saber si existe.
- **Por qué «Desconectar» no retira el permiso de Google:** al retirarlo, Google podría borrar la carpeta oculta con la copia. Se quita en los ajustes de la cuenta.
- **Acceso (25-12-2026):** proyecto `cala-weather` en Google Cloud, con la API de Drive activa y clientes OAuth de Android para `io.github.nesherben.cala` (clave de subida, firma de Play y firma para Android 17). La pantalla de consentimiento está en producción, abierta a cualquier cuenta de Google; pedir permisos sensibles o poner logotipo exigiría verificarla.

### ☑ E13. Viento de verdad en todos los paisajes
- **Origen:** el usuario pidió que los paisajes nuevos se vieran tan vivos como la cala y preguntó si seguían la dirección del viento (24-12-2026). Hasta entonces todo iba siempre a la izquierda, aunque la flecha del panel dijera otra cosa.
- **Se ve:** árboles, palmeras y chopos se mecen, más cuanto más viento; las rachas recorren hierba, cultivos y copas; en el desierto vuela la arena y en el hielo, la nieve; la bruma pasa entre los arrozales, y en la ciudad hay una bandera en el muelle y una luz de aviso que late de noche.
- **Dirección:** la siguen también juncos, lluvia, nieve, humo, manga, paraguas, polen y adornos de fiesta.
- **Cómo:** las plantas van en una capa aparte (`relief_map.dart`) y cada fila se corre unos píxeles (`wind_painter.dart`); debajo queda dibujada la tierra. El árbol que se adorna en las fiestas está quieto, porque lleva las luces.
- **Límites:** la cala conserva sus árboles quietos, como pidió el usuario. La esfera no tiene el dato y sigue a la izquierda.

### ☑ F22. Paisajes según el lugar
- **Origen:** el usuario vio que otras apps parecidas cambian el fondo con la ubicación y pidió un paisaje dinámico con muchas variantes, con el mismo motor y con el gato siempre presente (24-12-2026).
- **Estilo:** el de la cala, sin añadir de más (petición del usuario, 24-12-2026). Todos comparten composición, velero y Cala; cada uno tiene su seña y, como mucho, una cosa más en movimiento.
- **Ciudad:** edificios según la gente, casas en el muelle y puente de piedra o colgante, o puerto con grúas. De noche se encienden las ventanas. Cala mira desde una azotea con dos macetas. El edificio que manda cambia con la zona: catedral, torre del reloj, cúpula con torres, pagoda o rascacielos.
- **Montaña:** cumbres nevadas, bosque, prado con casas de madera, lago y una cascada que crece con la lluvia.
- **Campo:** cultivos que cambian con la estación, pueblo, chopos y un molino que gira con el viento.
- **Desierto:** dunas con cresta, pueblo de adobe con su torre y palmeras. El viento levanta arena.
- **Selva:** monte de cima llana con cascada, copas apretadas, ceiba y cabañas sobre pilotes.
- **Norte:** fiordo con cascada, casas de madera pintada, iglesia de tablas y aurora en las noches despejadas.
- **Trópico:** islas picudas, playa clara, palmeras y cabañas.
- **Sabana:** volcán con nieve, hierba seca que ondula, acacias y chozas redondas.
- **Arrozales:** montes de piedra entre la bruma, terrazas con agua que brilla y pagoda.
- **Hielo:** iceberg, costa blanca, pocas casas y una antena. Aurora y nieve en polvo.
- **Viñedo:** hileras de vid, olivar, pueblo con su torre y cipreses. Delante, parras.
- **Bosque:** lago entre pinos y casas entre los árboles, con bruma que pasa.
- **Atlántico:** acantilado verde, arcos de roca y olas que rompen contra ellos.
- **Estepa:** lomas largas de hierba, cordillera al fondo y yurtas.
- **Altiplano:** volcanes nevados, salar, casas de adobe y cardones.
- **Canales:** casas estrechas de tejado escalonado sobre el muelle, molino que gira y tulipanes.
- **Descartado** por recargar la escena: globo, avión, coches, carguero, barco de paseo, teleférico, ovejas, patos, antena y ropa tendida en la ciudad.
- **Cómo:** `landscape.dart` decide; `land_plan.dart` dice dónde van suelo y casas; cada paisaje tiene su archivo en `lib/scene/painters/`, `place_painter.dart` pinta lo que se mueve y `wind_painter.dart`, lo que mece el viento. Cada uno tiene su búfer en `scene_engine.dart`. Tierra adentro el agua se oye menos y no suena la sirena.
- **Widgets:** los cuatro siguen el paisaje de la app. El del gato tiene su propio fondo (`pet_strip.dart`), con lo alto a los lados para que Cala se distinga siempre. Desde la 1.13.0 tiene volumen: disco que se funde con el cielo y las nubes, textura y bruma en la tierra, reflejos rotos en el agua y luz en la roca. El usuario lo veía muy plano.
- **Comprobado:** la cala no ha cambiado ni un píxel, salvo por la dirección del viento (E13). Revisados los cinco formatos con cada paisaje, de día y de noche. La regla se prueba con el clima real de más de 25 sitios. En el PC cada imagen cuesta poco más de 1 ms en todos.
- **Límites:** la gente solo se sabe si el buscador conoce el sitio; si no, se toma por un pueblo. Los colores son los cinco de siempre: el otoño cambia el tono, no el color.
- En el modo de pruebas se elige paisaje, gente, altura, estación y zona.

### ☑ F23. Una ciudad para cada widget
- **Origen:** pregunta del usuario (24-12-2026): ¿elegir ciudad en el widget o solo la de la app? Las dos cosas: la de la app si no se toca nada.
- **Se ve:** como en la fila «Ciudad del widget» de `ESPECIFICACIONES.md`. «Widgets», en la app, explica cómo se cambia.
- **Cómo:** `WidgetCityActivity.kt` apunta la elección en `widget_pins.json`; `widget_cities.dart` deja la lista de ciudades en `widget_cities.json` y prepara una carpeta de imágenes por ciudad fijada, con la app abierta y con el trabajo de cada hora. Al elegir una nueva se pide un trabajo suelto, en cuanto haya red. Lo de las ciudades que ya no se usan se borra.
- **Privacidad:** no hay datos nuevos, pero con la app cerrada se pregunta por más de una ciudad: está dicho en la app y en la política.
- **Comprobado:** en el emulador, Madrid, Merzouga y Valencia a la vez, y abrir la app en la ciudad tocada.
- **Lista de los puestos** (petición del usuario, 2-1-2027): la pantalla de inicio de ColorOS 17 no trae el botón de ajustes, así que «Widgets» enseña los que hay y abre la misma pantalla de elegir. El diario no sale: no tiene ciudad.

### ☑ F24. Fondo de pantalla
- **Origen:** gente que usa la app pidió el paisaje de su ciudad como fondo; el usuario pidió además poder elegir hora, tiempo y escena en el fijo, y que ni la fila de iconos ni el reloj del móvil tapen nada (25-12-2026).
- **El que cambia solo:** `CalaWallpaper.kt` elige la imagen de la hora entre las que prepara `widget_publisher.dart`. Quieto, no gasta nada; animado, `WallpaperMotion.kt` arranca Cala sin pantalla (`lib/wallpaper.dart`) y recibe dieciséis imágenes por segundo, como en la aplicación (eran ocho hasta la 1.24.4).
- **Animado o quieto** (petición del usuario, 27-12-2026): vale para los dos fondos y de serie va quieto. Lo elegido se guarda en `wallpaper.json` (`wallpaper_look.dart`). Se para tapado, con la pantalla apagada, con el ahorro de batería y con «Quitar animaciones». Medido en el emulador: un 6,5 % de un núcleo a la vista y nada al pararse.
- **Vista previa del que cambia:** `wallpaper_tour.dart`, un día de muestra a cámara rápida para ver cómo cambian la luz y el tiempo (petición del usuario, 26-12-2026).
- **El fijo:** `wallpaper_screen.dart` y `dreamScene` (`scene_mapping.dart`), que cambia lo elegido y deja lo demás como en la portada.
- **Vista previa a pantalla completa:** pedida por el usuario el 26-12-2026, junto con una pantalla más cómoda. Un panel abajo y el fondo entero detrás.
- **Más para elegir** (petición del usuario, 27-12-2026): en el fijo, además de hora, tiempo y paisaje: gente, estación, luna y adornos. El que cambia solo no se configura: es tal cual la app (decisión del usuario, 27-12-2026). Las reglas, en `ESPECIFICACIONES.md`.
- **A tu gusto, con la hora y el tiempo reales** (petición del usuario, 1-1-2027): gente que quiere otro paisaje sin perder el tiempo de verdad. Lo elegido va en `linked`, en `wallpaper.json`; `designedScene` (`scene_mapping.dart`) lo aplica a cada hora, igual en `widget_publisher.dart` (quieto) y en `lib/wallpaper.dart` (animado).
- **Fluidez** (petición del usuario, 1-1-2027; 1.24.5): las vistas previas se dibujan en otro isolate (`paint_worker.dart`), y el motor tarda menos de la mitad por imagen sin cambiar un píxel: la hierba de delante se calcula una vez y el mar y el cielo piden el ruido por filas. El fondo animado reutiliza sus búferes: a 16 imágenes por segundo gasta lo que antes a 8 (en el emulador, un 5,4 % de un núcleo frente al 6,1 %).
- **Composición:** `wallpaperPixels` (`snapshot.dart`). La escena ocupa el 77 % de arriba y el suelo sigue por debajo de los iconos.
- **Límite:** sin comprobar en móviles de otras marcas, que pueden no ofrecer fondos animados: entonces solo sale el fijo.

### ☑ F25. El tiempo en una notificación
- **Origen:** el usuario pidió algo que despierte la app cada cierto tiempo, para que el fondo y los widgets no se queden atascados, con una notificación cuidada (25-12-2026).
- **Se ve:** el gato de Cala en la barra de estado (hasta la 1.21.0, los grados) y el tiempo de ahora; al desplegarla, la escena de esa hora con el dibujo del widget. No suena.
- **Código:** `WeatherNotice.kt` y `WidgetPainter.kt`. Se rehace con los widgets, cada hora.
- **Límite:** no obliga a Android a despertar la app a una hora exacta; con ahorro de batería puede retrasarse.

## Aprobadas, por hacer

### ☑ F30. Cambios del tiempo y ahorro de batería (1.21)
- **Origen:** petición del usuario del 27-12-2026: un aviso con los cambios o lo destacado, y avisar de que se desactive el ahorro de batería.
- **Cómo:** las reglas están en `weather_news.dart` y los textos y el orden con los de lluvia, en `background_refresh.dart`. El ahorro lo mira `battery.dart`. Desde la 1.24.4, en «Ajustes» sale solo con el ahorro del móvil encendido, haya avisos o no (decisión del usuario, 1-1-2027). No pide a Android saltarse el ahorro con una ventana: Google Play limita ese permiso; se abren los ajustes.
- **Dibujo (rehecho en la 1.21.1):** `notice_picture.dart` da la escena de lo que viene y `NoticeCard.kt` dibuja la notificación entera, también la del tiempo. Origen: el usuario la quería «completamente rediseñada» y no la de Android con cosas dentro.
- **Un solo ajuste (1.21.1):** los de lluvia y los de cambios se juntan en «Avisos del tiempo», con un solo canal de Android.
- **Sin comprobar:** cómo queda en Android 11 o anterior y en capas de fabricantes; se ha visto en Android 15.
- **Límite conocido:** el calor y la helada necesitan las horas del día anterior; con MET Norway, que no las da, no se avisa de ellos.

### ☑ F31. Resumen del día, aire y horario
- **Origen:** el usuario enseñó los avisos de la app del tiempo de su móvil y pidió lo que faltaba (28-12-2026).
- **Cómo:** el horario y lo elegido están en `alert_plan.dart`; las reglas del aire, en `weather_news.dart`, y el resumen, en `background_refresh.dart`. Se guarda en el lado nativo, en `Background.kt`.
- **Límite:** sin hora exacta, como los demás avisos: Android puede retrasarlos.
- **Fuera:** el resumen semanal, que aporta poco y suma ruido.

### ☑ F32. Pantalla LCD
- **Se ve:** en «Ajustes», en «Aspecto»: un interruptor, apagado al instalar. Toda Cala pasa a un solo gris verdoso, como en las consolas de bolsillo antiguas; con la hora y el tiempo cambia la claridad, no el color. Vale para la app, los widgets, las notificaciones y el fondo de pantalla.
- **Por qué:** para descansar la vista (petición del usuario, 28-12-2026). El tono es suyo también: gris con un poco de verde y con contraste, entre la primera Game Boy y la Pocket.
- **Por dentro:** `lib/scene/lcd.dart`; se aplica al final de la paleta, así que el dibujo es el mismo.

### ☑ F33. Seguir mi ubicación
- **Se ve:** un interruptor en «Widgets» y en «Ajustes», solo si «Mi ubicación» está entre las ciudades. Apagado al instalar. Al encenderlo, Cala explica qué lee y para qué, y luego pregunta Android.
- **Origen:** el sistema del usuario le avisa del tiempo al cambiar de ciudad; quiere que el widget se actualice solo (28-12-2026).
- **Cómo:** en la actualización que ya había (`background_refresh.dart`), cada hora. El permiso se pide en `CalaActivity.kt`.
- **Límites:** Android decide cuándo la ejecuta, así que puede tardar algo más de una hora. Google Play revisa este permiso aparte (`tienda/ficha.md`).

### ☑ F27. Cinco tamaños de población (1.18)

| Nivel | Habitantes | Qué se ve |
|---|---|---|
| Aldea | Menos de 1.000 | Dos casas sueltas; en la cala, sin ermita |
| Pueblo | De 1.000 a 20.000 | El de hoy, con su iglesia, molino o faro |
| Ciudadela | De 20.000 a 100.000 | Las casas del pueblo y, a su derecha, una muralla que sube la colina en escalera sin tapar ninguna, de piedra, troncos, barro, sillares o con tejadillo según el paisaje (petición del usuario, 2-1-2027; antes cruzaba por delante de las casas) |
| Urbe | De 100.000 a 1.000.000 | Paisaje de ciudad, con edificios medianos |
| Gran capital | Más de 1.000.000 | Paisaje de ciudad, con rascacielos |

- Los habitantes los da ya el buscador de lugares. Sin el dato, pueblo.
- Los tres primeros valen para todos los paisajes que tienen casas, también la cala; menos el hielo y los canales, que no cambian.
- **Arreglado de paso:** en San Valentín la escena no se dibujaba en los diez paisajes sin chimenea entre las primeras casas; los corazones salen ahora del tejado.
- Las casas con luces de fiesta y con humo están en todos los tamaños. Las almenas nunca asoman por detrás de una casa: parecían picos del tejado.

### ☑ F29. Calendario lunar (1.18)
- **Se ve:** al final de «Sol y luna», una fila con la luna dibujada con su fase, cuánto se ve iluminada y el día del próximo cambio. Es la luna de esa noche, la misma en la fila y en el calendario. Sale igual con nubes o lluvia. En la escena, la luna sigue tapada si está nublado.
- **Al tocarla:** la luna de cada noche del mes, con los días de cambio en un recuadro, y los cuatro próximos cambios, con su hora. Se puede pasar a cualquier mes. Tocar un día o un cambio lo enseña arriba en grande: la sombra se desliza hasta su fase y, en reposo, el halo respira y las estrellas parpadean (petición del usuario, 27-12-2026).
- **Cálculo:** en el móvil, sin conexión. `moonChanges` en `almanac.dart`, con menos de tres minutos de error frente al Observatorio Naval de EE. UU. Horas de la ciudad. Al revés en el hemisferio sur.
- Sin avisos ni widget propio.

### ☑ F28. Variantes solo con datos medibles
- Regla para cualquier variante nueva: sale de un dato que la app ya tiene, no de la región ni del nombre del sitio. Datos: habitantes, altitud, distancia al mar, lluvia y temperatura medias, lluvia de los últimos siete días, latitud y fecha.
- **Agua:** con una semana seca asoman piedras y orilla seca; con mucha lluvia, la orilla queda cubierta. El nivel no se mueve: en él se apoyan el velero, el muelle, los reflejos y la pesca. En el mar, nada.
- **Cada dato cambia una sola cosa:** los habitantes, las casas; la lluvia, la orilla.
- **La cala:** la temperatura y la lluvia medias deciden su vegetación; los habitantes, su pueblo. Límites comprobados con 26 ciudades de costa (media de 2015 a 2024): secas, Almería, Alicante, Los Ángeles y Las Palmas; como siempre, Málaga, Barcelona, Lisboa o Atenas; de arboleda, Nápoles, Sídney o Santander. La app usa los tres últimos años enteros, así que una costa cerca del límite, como Altea, puede cambiar tras varios años secos.
- No se añaden paisajes ni monumentos (decisión del usuario, 26-12-2026; los fondos propios de ciudad los pidió el 28-12-2026: F34).

### ☑ F34. Ciudades con fondo propio
Pedido por el usuario el 28-12-2026. Las 25 primeras, aprobadas el 29-12-2026 y publicadas en la 1.23.0.
- **Interruptor:** «Ciudades con fondo propio», en «Ajustes», encendido al instalar. Apagado, sale el paisaje calculado, también en los widgets y en el fondo que cambia solo (petición del usuario, 29-12-2026).
- **Segunda tanda (1.24.0), aprobada el 29-12-2026:** Sevilla, Granada, Florencia, Budapest, Edimburgo, Copenhague, Lucerna, Agra, Marrakech, Ciudad de México, Sídney y Washington. En Sídney, las velas asoman a medias tras las casas (decisión del usuario).
- **Tercera tanda (1.24.0), aprobada el 29-12-2026, hasta 50 y de países nuevos:** Viena, Cracovia, Bergen, Quebec, La Habana, Cartagena de Indias, Cuzco, Buenos Aires, Katmandú, Samarcanda, Hanói, Seúl y Zanzíbar.
- **Desde 100.000 habitantes**, como cualquier ciudad, salvo las pequeñas de la lista: Lucerna y Venecia (el buscador le da 51.298; en la 1.23.0 no salía su fondo).
- **Rehechas el 29-12-2026 a petición del usuario:** Pekín y Washington, enteras; el fuerte de Agra y la muralla de Marrakech.
- **De noche** (29-12-2026): los edificios llevan los mismos tonos lisos que de día: la fachada principal, iluminada; las casas, un tono por debajo, y los tejados, en silueta. Cambia también las 25 publicadas.
- **Reinterpretadas:** inspiradas en cada ciudad, con dibujo propio y sin nombrar monumentos en la app ni en la ficha.
- **Integradas, no pegadas:** al fondo o entre los edificios, con su misma luz, su bruma, su nieve y su reflejo.
- **París:** torre de hierro tras un puente de piedra y manzanas de tejado gris. **Nueva York:** figura con antorcha en su islote, puente colgante de piedra, rascacielos escalonados con remates distintos y casas de ladrillo en vez de las encaladas. **Tokio:** volcán nevado, pagoda y rótulos.
- **Londres:** puente de dos torres con pasarela, palacio de agujas con su torre del reloj, una cúpula a lo lejos y casas de ladrillo. **El Cairo:** tres pirámides sobre la arena, casas de adobe, mezquita y palmeras. **Roma:** anfiteatro roto por un lado, pinos de copa plana y gran cúpula tras el puente. **San Francisco:** puente colgante de torres altas y casas de madera por la cuesta. **Río:** peñón con su cable, montes redondos y bloques blancos en la playa. **Venecia:** iglesia de cúpula, góndola, palacios y campanario. **Estambul:** mezquita de cúpulas en cascada con cuatro alminares y colina con torre redonda.
- **Casas del muelle:** bajas donde tapaban lo de detrás.
- **Moscú:** iglesia de bulbos y muralla con torres. **Atenas:** templo de columnas sobre una peña. **Pekín:** templo redondo de tres tejados y muralla por los montes. **Ámsterdam:** casas de frontón escalonado y molino. **Barcelona:** torres en aguja, monte y mástiles. **Berlín:** puerta de columnas con su carro y cúpulas. **Praga:** castillo en lo alto y puente con estatuas. **Madrid:** puerta de cinco vanos, edificio de cúpula y sierra nevada. **Lisboa:** colina de tejados con castillo y torre en el río. **Hong Kong:** junco, monte y torres finas. **Bangkok:** aguja por escalones, templo y barca larga. **Kioto:** pagoda en la ladera y puerta en el agua. **Jerusalén:** cúpula sobre la muralla y colina de olivos. **Dubái:** torres de viento y barca de vela. **Ciudad del Cabo:** montaña llana con su mantel de nubes.
- **Perspectiva:** todo se mira desde el agua. Lo redondo por encima del horizonte se arquea hacia arriba en el centro, la pared del fondo queda más baja que la de delante y las casas de una cuesta encogen al alejarse (corrección del usuario, 28-12-2026, por el anfiteatro de Roma).
- **Mismos tonos que las casas:** todo lo construido usa los cinco tonos limpios de una casa (hueco, tejado, sombra, costado y pared a la luz). Los intermedios salen punteados y parecen de otro dibujo, pero el paso de luz a sombra lleva un degradado corto, nunca un corte seco, y los vanos de puertas y arcos tienen jamba y penumbra (corrección del usuario, 29-12-2026); el grano queda para montes y lejanías. Los cristales, tan oscuros como los de las casas, y lo que llega al muelle se asienta con mata y sombra (corrección del usuario, 28-12-2026).
- **Primer plano propio:** las ciudades no reutilizan las casas ni los árboles de los demás paisajes; cada una lleva sus fachadas, tejados y árboles, en `towns_front.dart` (idea del usuario, 28-12-2026).
- **Se evitan por derechos:** la Ópera de Sídney, el Burj Khalifa, la Skytree, el Cristo de Río y las luces nocturnas de la Torre Eiffel; de noche, solo unas pocas luces nuestras.

## Propuestas

### ☑ F35. Accesos rápidos en el icono
- **Origen:** petición del usuario, 2-1-2027.
- **Se ve:** como en la fila «Accesos rápidos» de `ESPECIFICACIONES.md`.
- **Por dentro:** `res/xml/shortcuts.xml`, puesto en cada alias del icono: al cambiar de color, Android lo lee del nuevo. Los dibujos los hace `tool/make_icon.dart`. Pasan por `IconActivity.kt`, como el icono, y la app pregunta qué pantalla abrir (`app_link.dart`).

### ☐ F26. Color por estación (aplazado por el usuario el 27-12-2026)
- Se programó y se quitó entera antes de publicarla: los colores no convencieron. La app sigue como en la 1.17.1.
- **Probado:** cambios suaves, apenas se notaban; otoño ámbar, demasiado amarillo; otoño de teja, no gustó; invierno, mejor blanquecino que azul.
- **Al retomarla:** enseñar antes los colores, sin tocar el código. Los árboles cambian hoy el día 1 del mes y los adornos con la estación astronómica: convendría una sola fecha.

### ☐ P1. Música lofi
- **Idea del usuario (24-12-2026), para después de la 1.0:** una base lofi en bucle bajo las capas de sonido de F10, más apagada con niebla y nieve.
- **Por decidir:** música de licencia libre o propia, si va aparte del sonido de la cala, peso y batería.

### ☐ P2. Icono que al estirarlo se convierte en widget
- **Idea del usuario (24-12-2026), para más adelante:** como hacen algunas aplicaciones en ColorOS.
- **Lo que se sabe:** lo decide la pantalla de inicio de cada marca. No se ha encontrado ninguna forma común de Android de pedirlo. OxygenOS 16 agranda cualquier icono a 2×1 o 2×2, pero solo el icono, según un análisis de prensa. OPPO tiene «tarjetas» propias, con su guía en su portal de desarrolladores (`open.oppomobile.com`, página 11719).
- **Sin confirmar:** si OPPO deja que una aplicación de fuera una su icono a su widget, y qué pide a cambio (alta, revisión, código propio). Su guía no se ha podido leer.
- **Siguiente paso:** leer esa guía en un navegador y probar en un móvil con ColorOS a estirar el icono de Cala.
- **Mientras tanto:** se puede estudiar un botón «Añadir widget» dentro de la aplicación, que es de Android. Hay un aviso de que ColorOS 16 lo bloquea.

### ☐ P3. Más vida para Cala
- **Pedido por el usuario (24-12-2026):** detalles y estados simpáticos. Los cinco primeros que eligió están en E10; estos quedan propuestos.

| Cuándo | Qué hace |
|---|---|
| Mucho viento | Se agarra a la roca con las orejas hacia atrás; pasa volando una hoja y la persigue |
| UV alto | Gafas de sol |
| Niebla | Lleva un farolillo |
| Noche despejada | Mira una estrella fugaz |
| Luna llena | Se sienta erguido y maúlla a la luna |
| Al amanecer | Se despereza |
| Caricias seguidas | Se tumba y enseña la barriga; si insistes, un mordisquito |
| Muchos días sin abrir la app | Te recibe con un pez |

### ☐ P4. Paisajes solo a mano
- Volcán, gran cañón y otros sitios que no se deducen del clima. Los seis que sí se distinguen solos ya están en F22.

## Fallos corregidos

### Dibujo nuevo
- En los widgets de una fila, el pueblo tapaba parte de la luna y el velero asomaba bajo el nombre del cielo.
- De las 23 a las 0, la escena pasaba en un segundo por todo el día anterior.
- Con el sol poniéndose casi a medianoche, el cielo cambiaba de golpe a las 0.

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

### Ciclo 2
- Al desplazar la pantalla no se leía la barra de estado; ahora la protege una franja.
- Cada «Usar mi ubicación» dejaba un archivo con las coordenadas de ese sitio; ahora solo se conserva lo de las ciudades de la lista.
- Sin conexión se podía pasar a una ciudad cuya previsión ya no llegaba a hoy, y la pantalla quedaba vacía.
- Una respuesta con caracteres dañados se saltaba el servicio de respaldo y lo guardado.
- Con el servicio de respaldo salían datos con «–» durante todo el día.
- La frase de lluvia decía «de 2 a 2» al atrasar el reloj, daba por terminada la lluvia si faltaban horas y una llovizna dudosa tapaba la tormenta de la tarde.
- Con la escena fuera de la vista, los colores no cambiaban al elegir otro día.
- Quedarse sin memoria al dibujar el widget podía cerrar la aplicación.

### Ciclo 3
- Quitar una ciudad no siempre borraba su previsión: al abrir otra después, al quitar dos seguidas o si llegaba una respuesta tardía.
- Si fallaba la ciudad nueva, ya no se podía deshacer la que se había quitado.
- Quitar una ciudad mientras se buscaba la ubicación la cancelaba sin avisar, y se podía llegar a seis ciudades.
- El widget no seguía a la ciudad elegida hasta que respondía la red.
- En el widget 4×2, el velero se colaba entre la máxima y la mínima.
- El paquete para Play se podía generar firmado con la clave de pruebas; ahora se detiene y dice qué falta.

### Versión 1.8.0
- En Android 7.0 no se podía conectar con Open-Meteo: le falta el certificado raíz que usa. Ahora lo lleva la app.
- La atribución de los datos no llevaba enlace, y la licencia lo pide.

### Versión 1.8.1
- El aire y el polen no salían hasta que caducaba la previsión guardada, si ésta venía sin ellos: al actualizar la app o si su servicio tardaba.

### Versión 1.13.1
- Al abrir la app se veía un momento una cala que no era la de la ciudad, y Android fundía el icono encima. Ahora la pantalla empieza vacía y se construye punto a punto.
- Al cambiar de ciudad, los dos paisajes se mezclaban medio transparentes, con dos cielos a la vez. Ahora la escena se vacía y se construye la nueva.
- En el icono, el faro asomaba un punto fuera de la roca y parecía flotar. Se apoya entero en los catorce colores, y el de una tinta lleva el mismo faro.

### Versión 1.13.2
- La imagen de «Compartir» salía sin lo que lleva Cala según el tiempo (paraguas, bufanda, mascarilla, abanico, muñeco de nieve, mariposa) y casi nunca con el rayo, los fuegos o la estrella fugaz.
- El paraguas aparecía en miniatura y se inflaba. Ahora asoma cerrado y se abre.

### Versión 1.13.3
- Con rachas, si empezaba a llover o se cambiaba de ciudad justo cuando tocaba que el viento volviera el paraguas, se abría del revés y luego se enderezaba. Ahora se abre siempre del derecho y el viento espera a la ronda siguiente.

Lo que no tiene prueba automática (widget nativo y copia de seguridad) se ha revisado leyendo el código; del widget se han visto en el emulador los tamaños 2×1, 4×1, 2×2 y 4×2, con datos viejos y sin datos.

### Versión 1.13.4
- El diario enseñaba siempre la cala, aunque el paisaje fuera otro, en cuanto había un día marcado.
- En el móvil, Android suavizaba el icono al encogerlo y los bordes de los píxeles salían borrosos. En la tienda, unos píxeles eran más anchos que otros.
- En campo, canales, estepa, bosque, montaña, selva, desierto, costa atlántica y sabana, el suelo era una trama sin contorno y se veía borroso. Ahora tiene la cresta marcada, el cuerpo liso y matas sueltas.

### Versión 1.14.0 (no se publicó: salió dentro de la 1.14.1)
- Nueva: la copia del diario en Google Drive (F23).
- El faro del icono se veía descentrado: su lado en sombra se confundía con el cielo. Ahora es simétrico.
- Repasadas las catorce variantes del icono: de noche el tejado del faro y la roca se distinguen del cielo, y ya no hay puntos sueltos junto al sol y la cola.

### Versión 1.14.1
- La bienvenida cuenta qué hace la app: horas y días, aviso de lluvia, paisajes, diario y widgets.
- En la versión de Play, «Recuperar mi diario» desde la bienvenida, para quien cambia de móvil.
- Con la primera ciudad, una tarjeta lleva una sola vez al diario y a los widgets.

### Versión 1.15.0
- Nuevas: fondos de pantalla (F24) y el tiempo en una notificación (F25).
- El widget del gato tiene cuatro juegos, según dónde se toque, y una siesta (E8).
- La copia en Google Drive estaba escondida: ahora se ofrece en la primera pantalla, junto al calendario del diario y en «Ajustes», y se conecta sin cambiar de pantalla.
- El mar tenía rayas diagonales y una mancha clara detrás del velero. Las olas vuelven a ir tumbadas.
- Cosas que no se reconocían en primer plano, dibujadas de nuevo: tulipanes, vides con racimos, bambú, palmas, macetas, espigas, embarcadero, calabaza, camellos y velas. También la mariposa, y el gorro de Navidad, que ahora encaja en la cabeza.
- El viñedo, revisado con Zarza de Granadilla: parras en espaldera, sin hojas ni uvas en invierno; olivos con tronco e hileras nítidas. La bufanda de Cala se confundía con el mar y parecía un hueco: ahora es clara.
- La Z parecía un 2 («2arza») y la G, un 6: rehechas en la fuente propia (`tool/make_font.py`).

### Sin publicar
- Repaso de los adornos de las fiestas (E11; petición del usuario, 28-12-2026): la corona y el gorro de fiesta, centrados en la cabeza; Reyes, bambú, carpas, banderines y farolillos del agua, más grandes y claros; faroles en el barco dragón, que de noche no se veía, y un detalle propio para las fiestas que salían iguales.
- Doce fechas nuevas (E11; petición del usuario, 28-12-2026): Makar Sankranti, Fiesta de los Faroles, Día del Libro, Walpurgis, Día de los Océanos, Día de Canadá, 14 de julio, Independencia de México, Bonfire Night, San Martín, Velitas y Gemínidas.
- Con adornos de fiesta, el muelle ya no lleva sombrilla (petición del usuario, 28-12-2026).

### Versión 1.22.0
- Repaso de los adornos de las fiestas (E11; petición del usuario, 28-12-2026): la corona y el gorro de fiesta, centrados en la cabeza; Reyes, bambú, carpas, banderines y farolillos del agua, más grandes y claros; faroles en el barco dragón, que de noche no se veía, y un detalle propio para las fiestas que salían iguales.
- Doce fechas nuevas (E11; petición del usuario, 28-12-2026): Makar Sankranti, Fiesta de los Faroles, Día del Libro, Walpurgis, Día de los Océanos, Día de Canadá, 14 de julio, Independencia de México, Bonfire Night, San Martín, Velitas y Gemínidas.
- Con adornos de fiesta, el muelle ya no lleva sombrilla (petición del usuario, 28-12-2026).
- «Seguir mi ubicación»: los widgets cambian solos de ciudad con la app cerrada (F33; petición del usuario, 28-12-2026).
- Pantalla LCD: todo en un gris verdoso, para descansar la vista (F32; petición del usuario, 28-12-2026).
- Ajustes ordenados por temas, con los interruptores a la derecha, botones del mismo ancho y textos más cortos (F19; petición del usuario, 28-12-2026).
- En la pantalla principal, el icono del tiempo delante de su nombre (petición del usuario, 28-12-2026).
- Mariposa nueva, porque no seguía las normas de estilo (petición del usuario, 28-12-2026): más sencilla, en las celdas de la escena, con un ala a la luz y otra en sombra, y posada en la oreja.
- Resumen del día por la mañana y por la noche, avisos de aire muy malo, sol muy fuerte y polen alto, y horario de los avisos a elegir (F31; petición del usuario, 28-12-2026).
- En su widget, Cala repetía el mismo gesto cada cuatro segundos. Ahora está tranquilo y lo hace de vez en cuando (petición del usuario, 28-12-2026).
- El lector de pantalla decía «Soltar una mariposa» también cuando venía una luciérnaga, una gota o un copo.

### Versión 1.21.1
- Notificaciones dibujadas enteras por Cala, también la del tiempo, que lleva el gato como icono (F25 y F30; peticiones del usuario, 27-12-2026).
- Los avisos de lluvia y los de cambios, en un solo ajuste: «Avisos del tiempo».

### Versión 1.21.0
- El fondo de pantalla puede ir animado o quieto, tanto el que cambia solo como el hecho a gusto (F24; petición del usuario, 27-12-2026).
- Con la letra al 200 %, «Temperatura» se partía en los ajustes: el dibujo de la tarjeta le deja el sitio.
- Avisos de cambios del tiempo y qué hacer con el ahorro de batería (F30; petición del usuario, 27-12-2026).
- Si Cala ya es el fondo de la pantalla de inicio, los cambios se ponen en el sitio, sin pasar otra vez por la vista previa de Android.

### Versión 1.20.1
- Mientras se prepara el fondo que cambia solo, la pantalla se oscurece un poco y Cala, en un icono pequeño en el centro, juega con su ovillo sobre «Preparando...», con los puntos en movimiento (petición del usuario, 27-12-2026).
- Arrastrar las horas desde el borde de la pantalla ya no cierra la app: Android lo tomaba como «atrás» (petición del usuario, 27-12-2026). También en la hora del fondo a tu gusto.

### Versión 1.20.0
- **Llevar el diario** en un archivo, en las dos versiones: se guarda donde se elija y se trae en otro móvil o al pasar de la versión de GitHub a la de Google Play. Solo añade los días que falten.
- Al tirar para actualizar otra vez mientras aún actualizaba, «Suelta para actualizar» se quedaba puesto.
- La ciudad de «Mi ubicación» ya no se confunde con la de al lado: se puede dar la ubicación precisa (petición del usuario, 27-12-2026).
- Preparado y apagado (`playStoreLive`): el enlace a Google Play dentro de la versión de GitHub, para el día que salga al público.

### Versión 1.19.1
- El icono del día sale de cuánta lluvia cae y cuántas horas, no de la peor hora: fuerte, suave o a ratos (petición del usuario, 27-12-2026). Vale también para las nubes y la niebla: manda el cielo de en medio de las horas de sol.
- El diario guarda el icono del día entero, además del tiempo del momento.

### Versión 1.19.0
- La orilla según la lluvia de la semana y el monte de la cala según el clima (F28).
- La casilla «Suelo» sustituye a la del rocío: temperatura y estado (seco, mojado, rocío, escarcha, hielo o nieve) (petición del usuario, 27-12-2026).
- En el fondo a tu gusto se eligen también gente, estación, luna y adornos. El que cambia solo no se configura.

### Versión 1.18.1
- La muralla de la ciudadela va abajo, junto al agua y por delante de las casas, que vuelven a su tamaño (petición del usuario, 27-12-2026).
- Widgets repasados: la fecha del reloj, con la letra y el idioma de la app y cambio a medianoche; la sombra de los números, en trama; el título del diario, legible sobre las nubes, y las cuatro vistas previas, sacadas de los widgets reales en español e inglés.
- La nieve posada se apaga de noche: antes dejaba una raya blanca dura.
- Al comer con bufanda, a Cala se le ven los ojos.

### Versión 1.18.0
- Cinco tamaños de población (F27) y calendario lunar (F29).
- Los datos llenan el ancho y nunca queda una casilla suelta. Nuevos: nubes, visibilidad siempre y rocío, que pasa a escarcha bajo cero o a la nieve del suelo.
- Arreglado: en San Valentín la escena no se dibujaba en diez paisajes, porque buscaba una casa con chimenea y no la había.

### Versión 1.17.1
- Regalos para la mascota del inicio: collar, cojín y caja (E8).
- Cala, en su widget, con la silueta de la app en píxeles enteros y los ojos abiertos también de día. La roca, con la luz fundida hacia abajo (petición del usuario, 26-12-2026).
- Widgets pequeños rehechos: Cala ya no parece flotar, y el paisaje va en tonos lisos con la trama solo en los cambios (petición del usuario, 26-12-2026).
- En la ciudad ya no asoma el mar entre Cala y la chimenea (petición del usuario, 26-12-2026).
- Paisajes repasados (petición del usuario, 26-12-2026): los cultivos del campo van en lomas, sin el parche que parecía una piedra; la mesa de la selva se recorta entera contra el cielo; la loma lejana del bosque es lisa, y la nieve de los montes del fondo se distingue del cielo.
- La taza del café, con volumen: la luz pasa a la sombra en trama fina. El plato se apoya en la línea del texto (petición del usuario, 26-12-2026).
- De noche, en los widgets y en la esfera, la silueta de la ciudad se distingue del cielo.
- Esfera 1.4.4, más sencilla (petición del usuario, 26-12-2026): cinco paisajes, retocados como los de la app, y dos ajustes, paisaje y unidad. La mínima y máxima se ven siempre.

### Versión 1.17.0
- Cala vive en el inicio: su widget es una mascota que pide comer, jugar o mimos, con rutina propia y movimientos seguidos en vez de cuatro imágenes sueltas (E8).
- «Un café para Cala»: una taza con Cala dentro, al final de la pantalla, que lleva al PayPal del autor (`ESPECIFICACIONES.md`, sección 11).
- El pie lleva la versión y, debajo, la firma, a la izquierda; el café, a la derecha.
- Fondo «Uno a tu gusto»: las casillas de una misma fila miden todas lo mismo.

### Versión 1.16.4
- Fondo de pantalla: «Despejado» se partía y «Nubes y claros» iba en dos líneas. Cada casilla mide ahora lo que pide su nombre, y los botones y la barra de la hora llegan a los dos márgenes (petición del usuario, 26-12-2026).
- Fondo «Uno a tu gusto»: se cambia de paisaje deslizando el dibujo, también a pantalla completa. En «Que cambie solo» no, que ahí se ve la animación (petición del usuario, 26-12-2026).
- Con letra muy grande, el aviso de versión nueva partía las palabras: el botón baja a su propia fila. Las pruebas vigilan ya las palabras partidas.

### Versión 1.16.3
- Los edificios del desierto, el viñedo, los canales y la ciudad no seguían el diseño de las casas (petición del usuario, 26-12-2026): llevaban contorno y ventanas en rejilla. Ahora todo lo construido usa las mismas piezas: cara clara, costado en sombra, tejado oscuro y pocas ventanas.
- La torre del desierto se montaba sobre una casa, y la bodega del viñedo parecía un bloque de pisos.
- En la ciudad, el reloj, las cúpulas y el rascacielos escalonado, dibujados de nuevo.
- Los mismos edificios en la esfera del reloj (1.4.3).

### Versión 1.16.2
- Con nieve, una parcela del campo se quedaba sin cubrir y la primera fila de abetos del bosque salía a rayas. Se vio al rehacer las capturas de la ficha.
- Al levantar la zarpa, la pata tapaba un trozo de la bufanda de Cala: ahora sale por debajo.
- El suelo de las casas no tenía textura definida (petición del usuario, 26-12-2026): la roca de la cala y del norte va en bloques con repisas, y los prados de la montaña, el campo, el bosque, la costa atlántica, el altiplano y la estepa, en lomas con cresta y sombra.
- Casas nuevas en todos los pueblos, porque no gustaban (petición del usuario, 26-12-2026): menos, sin contorno y asentadas en el terreno, que les tapa el pie, con el tejado entero a la vista. Los pueblos de montaña ya no llevan azoteas.
- En los widgets pequeños las casas llevan un dibujo propio más simple, y la roca, bloques mayores: con el detalle de la app quedaban en manchas.
- Las mismas casas y terrenos en la esfera del reloj (1.4.2).
- El muñeco de nieve no se reconocía al empezar a crecer: ahora nace ya con su forma y asoma de la roca.

### Versión 1.16.1
- El fondo que cambia solo enseña antes un día de muestra a cámara rápida (F24).
- Terrenos que no se entendían, a petición del usuario (26-12-2026): parcelas del campo, abetos y bruma del bosque, cordillera lejana de la estepa, el altiplano, el norte y la montaña, ladera del altiplano, franjas de los canales y el pico de detrás de la iglesia, que parecía su tejado.
- La bufanda de Cala dejaba un hueco entre la cabeza y el cuerpo: ahora es más estrecha que el cuello, con borde y rayas oscuras.
- Los mismos terrenos en la esfera del reloj (1.4.1).

### Versión 1.16.0
- A petición del usuario (26-12-2026), una regla de dibujo única para todo, en cinco pasos: silueta, dos caras, filo, un detalle por material y apoyo (`ESPECIFICACIONES.md` 7.1 bis).
- Con ella, casas nuevas en los pueblos y más relieve en los paisajes; los que más cambian son hielo, desierto, sabana, altiplano y trópico.
- Pantalla del fondo (F24) rehecha: vista previa a tamaño real, a pantalla completa al tocar el dibujo, pestañas y miniaturas.

### Versión 1.15.2

- Gorro de Navidad, a petición del usuario (26-12-2026): más pequeño, calado hasta la frente y sencillo, en celdas de la escena, sin puntos finos. En la 1.15.1 era un cono con ala y parecía un tejado.

### Versión 1.15.1
- El widget del gato salía roto al actualizar desde la 1.14.1 o anterior, hasta abrir la app: leía la tira de imágenes vieja como si fuera la nueva. Ahora entiende las dos y, al actualizar, las imágenes se rehacen solas.
- La mariposa era tan grande como la cabeza de Cala: ahora mide la mitad, con puntos más finos y alas con luz y sombra. De noche viene una luciérnaga, una bola de luz. El corazón, el ovillo y el pez del widget también tienen volumen, y la bufanda lleva rayas y borde: con nieve parecía que la cabeza flotaba. El gorro de Navidad tapaba media cabeza y su pompón parecía un ojo: ahora es pequeño y sencillo, va calado hasta la frente, centrado, y usa los mismos píxeles que la escena.
- Animaciones sin tirones: Cala se tumba y se levanta poco a poco, la mariposa llega y se va volando en vez de aparecer y desaparecer (se va cuando Cala levanta la zarpa o se mueve), y el mar se mueve a un ritmo regular.
- El calendario enseña siempre el número de cada día: faltaba en el widget del diario con su tamaño normal y en la imagen del mes que se comparte.
- Segundo repaso, con las 226 escenas frente a la 1.15.0: la aurora pasa por detrás de la luna, la nieve de la cala no tapa puertas ni ventanas, la estepa nevada conserva sus lomas, los árboles altos tienen el tronco oscuro y la cuerda de los farolillos se ve de noche. En el widget, la zarpa va hacia el ovillo y el pez, y las palmeras no salen cortadas.
- Repaso del dibujo con el vídeo de referencia delante; las reglas quedan en el apartado 7.1 bis de `ESPECIFICACIONES.md`. Los camellos de Reyes pisan la hierba, los farolillos cuelgan de una cuerda que se ve, las cabañas se distinguen del fondo, y los volcanes ya no parecen papel doblado. En invierno no hay espigas, amapolas ni tulipanes. El sol tapado por una casa o un monte no deja reflejo. Con cielo gris, el islote no se confunde con las nubes, y la niebla las deshace. Cala duerme con el gorro y la bufanda puestos, y con lluvia o nieve persigue una gota o un copo en vez de una mariposa. El gorro, la bufanda, las colinas del campo, el monte de la sabana y el cielo nublado de noche tenían manchas de un solo color: ahora un tono pasa al siguiente en trama.

## Descartado

| Qué | Por qué |
|---|---|
| Radar, avisos oficiales | Otro servicio, otra pantalla o una clave |
| Más de 7 días, punto de rocío | Poco fiable o ruido para la mayoría |
| Más idiomas, paisajes, tableta, iOS | Siguen fuera, como en `CARACTERISTICAS.md` |
