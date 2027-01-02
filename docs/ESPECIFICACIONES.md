# Cala: especificaciones para Flutter

App del tiempo en píxeles. Un paisaje animado (cala, pueblo blanco, faro, velero y gato) cambia con la hora y el tiempo real.

- **Fecha:** 23-12-2026
- **Puesta al día:** 27-12-2026, con la versión 1.20.0
- **Estado:** aplicación programada; ver `HOJA_DE_RUTA.md`, apartado 5
- **Uso:** todo cambio de comportamiento se escribe aquí antes de programarlo. `FUNCIONES.md` guarda el detalle de cada función añadida.
- **Referencia visual y de lógica:** el origen es `docs/prototipo/cala.html`, pero en dibujo manda `lib/scene/`. En datos, errores y permisos manda este documento.
- **Inspiración:** un vídeo de X (@AadiChowdhury7, «weather app but make it pixels»). Se toma la idea, no su paisaje ni su diseño.

«Cala» es un nombre provisional. Hay que comprobar que esté libre antes de publicar.

## 1. Alcance

### Versión 1

1. Tiempo de una ciudad, con previsión por horas y 7 días.
2. Escena pixelada animada según hora, nubes, lluvia, nieve, niebla, tormenta y viento.
3. Arrastre por las horas del día elegido y reproducción automática del día.
4. Búsqueda de ciudad y ubicación del móvil.
5. Funcionamiento sin conexión con los últimos datos guardados.
6. Interfaz en español e inglés, según el idioma del móvil, y solo en vertical.
7. Widgets, esfera para Wear OS, unidades, sonido, compartir y juego con el gato (apartado 2.5).
8. App gratis, con una propina voluntaria que no da nada a cambio (sección 11).

### Fuera de la versión 1

Avisos oficiales, otros paisajes, más idiomas, tableta y horizontal.

### Plataforma

Android primero. El código no debe impedir iOS, pero no se prueba hasta la fase 6.

## 2. Pantallas y comportamiento

### 2.1 Pantalla principal

De arriba abajo, en una sola columna con desplazamiento vertical:

| Zona | Contenido |
|---|---|
| Escena | 58 % del alto de pantalla, entre 360 y 620 dp. Llega hasta debajo de la barra de estado; los textos respetan `SafeArea` |
| Sobre la escena | Ciudad, estado del cielo con su icono delante, el mismo que en los widgets (petición del usuario, 28-12-2026), altavoz, botón «Buscar» y temperatura en dígitos de píxeles, con la C o la F debajo del «°» |
| Actualizar | Fila que se abre al tirar hacia abajo (apartado 2.4) |
| Versión nueva | Solo en la versión de GitHub y si la hay: aviso en una fila fina |
| Hora | «16:00 hoy» o «16:00 viernes», botones «Ver el día» y «Ahora». En «Ahora», la hora real de la ciudad, al minuto |
| Frase | «¿Va a llover?» en una línea (C11 de `FUNCIONES.md`) |
| Barras | Una por hora real del día (23, 24 o 25); altura según temperatura. Detrás, el cielo de ese día con el sol o la luna |
| Días | Fila que se desliza: los 7 días anteriores, hoy y los 6 siguientes. Se abre con ayer y hoy enteros, y anteayer asomando (petición del usuario, 24-12-2026: no se veía que los hubiera); el día que se toca entra entero. Mientras quede algo por ver a un lado, la fila llega hasta el borde de la pantalla y ese extremo lleva una pequeña trama de puntos, de un tono más claro que el fondo, que sale y se va poco a poco al deslizar (petición del usuario, 2-1-2027: no se notaba que se desliza). Cada día, en tres líneas para que no quede alargado: día y número («Jue 24»), icono, y máxima y mínima juntas. Los pasados, más apagados. **El icono es el del día, no el de su peor hora** (petición del usuario, 27-12-2026): tormenta y nieve, siempre; lluvia fuerte con 4 mm en una hora o 15 en el día; suave si dura más de seis horas; a ratos, con seis o menos. Una o dos horas que no llegan a 1 mm no cuentan, aunque la frase y las barras las enseñan. Sin nada de eso, el cielo de en medio de las horas de sol. En una hora suelta (widgets), suave o fuerte. `lib/domain/sky_sign.dart` |
| Datos | El nombre arriba y el dato debajo. Cada fila llena el ancho con tres casillas o con dos, y nunca queda una suelta: cuatro son 2 y 2; siete, 3, 2 y 2 (petición del usuario, 27-12-2026). Con la letra muy grande, menos por fila. Por grupos con título: **Tiempo** (sensación, lluvia, cantidad, viento con flecha, rachas, humedad, nubes, visibilidad y suelo: nueve, en 3, 3 y 3). «Suelo» da los grados de la superficie y cómo está (petición del usuario, 27-12-2026): **nieve**, con cuánta, desde 1 cm; **mojado** si han caído 0,2 mm en esa hora o las dos de antes, o **hielo** si está a 0 °C o menos; **rocío** si está tan frío como el punto de rocío (con medio grado de margen), o **escarcha** a 0 °C o menos; y, si no, **seco**. Con MET Norway, que no da su temperatura, solo cómo está, según la del aire, **Sol y luna** (amanece, anochece, horas de sol y UV; debajo, a lo ancho, la luna dibujada con su fase, lo iluminado y el próximo cambio, que abre el calendario lunar: F29), **Aire** (aire, polen y presión) y **Mar** (olas y agua). Solo si importa ese día: mar, en la costa |
| Aviso | Encima de la hora, en un recuadro: qué falla, de cuándo son los datos y «Reintentar» |
| Pie | «Compartir» con su interruptor; bajo el título «Más», «Diario: ¿cómo estás hoy?» a lo ancho (con el estado de hoy, si ya se ha marcado) y, debajo, tres botones iguales con icono: «Ajustes», «Widgets» y «Fuentes y privacidad» (uno por fila con la letra muy grande); y en letra pequeña, la atribución, una fuente por línea. Al final, a la izquierda, la versión instalada y debajo la firma; a la derecha, a la misma altura, la taza de «Un café para Cala» (sección 11) |
| Fuentes y privacidad | Por este orden: privacidad (ubicación, nombre de la ciudad, lo que se envía, lo que se guarda, al compartir y actualizaciones), de dónde salen los datos, licencias, código fuente (enlace al repositorio de GitHub, diciendo que se reservan todos los derechos) y la aplicación |

**Reglas**

- Al abrir: día 0 y hora actual **de la ciudad**, no del móvil.
- Arrastrar o tocar las barras cambia la hora al momento. El arrastre horizontal no debe bloquear el desplazamiento vertical. Desde el mismo borde también mueve la hora: a esa altura de la pantalla, el gesto de «atrás» de Android no actúa (`EdgeDrag`). Igual en la hora del fondo a tu gusto.
- «Ver el día» empieza a las 00 y avanza una hora cada 650 ms. Al llegar a las 23 se para. Mientras corre, el botón dice «Parar». Cualquier otra acción lo detiene.
- Si se ha movido la hora de hoy con el dedo, a los 3 s sin tocar la pantalla vuelve sola a «Ahora». No ocurre con el dedo puesto, al mirar otro día, en «Ver el día» ni con TalkBack.
- En un día pasado, la hora dice «ayer» o «lunes 21», la frase de lluvia cuenta lo que hubo («Sin lluvia») y no sale la probabilidad. Son los datos del servicio del tiempo, no medidas de una estación. Al empezar un día nuevo solo vuelve a hoy quien estaba en hoy o más adelante.
- «Ahora» solo aparece si no se está viendo el día 0 a la hora actual.
- Al cambiar de día se conserva la hora elegida.
- Barras: anteriores a la elegida en color 2 de la paleta, posteriores en el color suave, una raya bajo la hora real, lluvia, nieve o tormenta con trama de cuadros y la elegida en color 4.
- Altura de barra: `14 + (t - min) / max(max - min, 3) * 50` dp.
- Los colores de toda la interfaz salen de la paleta de la escena y cambian con ella.

### 2.2 Buscar ciudad

Hoja inferior con campo de texto, hasta 6 resultados («Ciudad, región, país»), «Usar mi ubicación» y «Cerrar».

- «Usar mi ubicación» **siempre** está visible, aunque haya fallado el tiempo.
- Al elegir ciudad se carga el tiempo; la hoja se cierra solo si la carga funciona.
- Se guardan hasta 5 ciudades. Con el campo vacío se ven en «Tus ciudades» (C13 de `FUNCIONES.md`).

### 2.3 Primer arranque

Explicación breve con dos opciones: «Usar mi ubicación» y «Buscar ciudad». El permiso del sistema solo se pide al tocar la primera. No hay ciudad por defecto ni datos de ejemplo en la versión publicada.

Debajo de las dos opciones:

- **Copia del diario** (desde la 1.15.0), solo en la versión de Play y a la vista sin deslizar en un móvil corriente: «Conectar con Google Drive» conecta allí mismo y, si hay días guardados, ofrece «Restaurar». Es opcional: no pide la cuenta hasta que se toca, y se puede seguir sin ella.
- **«Qué hace Cala»**: cinco líneas con su dibujo: las horas y los días, los avisos del tiempo, los paisajes, el diario y los widgets.

Con la primera ciudad puesta, una tarjeta encima de la previsión lleva al diario y a los widgets. Se va al tocar cualquiera de sus botones o al cerrar la app, y no vuelve a salir. Quien ya tenía ciudad no la ve.

**Al abrir la app** (todas las veces) la pantalla empieza vacía, de un color liso y sin icono, y se construye punto a punto cuando la escena de la ciudad está dibujada. Nunca se enseña una cala de relleno antes que la ciudad. Si la escena tarda más de cinco segundos, se abre igual. Sin animaciones en el sistema, aparece de una vez.

### 2.4 Estados

| Estado | Qué se ve |
|---|---|
| Cargando sin datos previos | Escena despejada de la hora local y «Cargando» |
| Cargando con datos previos | Los datos guardados; se actualizan al llegar |
| Datos del servicio de respaldo | Datos y nota «Datos de MET Norway» |
| Sin conexión con datos guardados | Datos y nota «Sin conexión. Datos de las 11:40» |
| Sin conexión y sin datos | Causa del error y «Reintentar» |
| Tirar hacia abajo | Fila bajo la escena con un sol, o una luna de noche: «Tira para actualizar», «Suelta para actualizar», «Actualizando» y el resultado, que se va a los 4 s |
| Permiso denegado | «Sin permiso de ubicación. Busca tu ciudad.» |
| Permiso denegado para siempre | Lo anterior y un botón a los ajustes de la app |
| Ubicación del móvil apagada | Aviso y botón a los ajustes de ubicación |

Nunca se muestran datos de ejemplo como si fueran reales ni se oculta un fallo.

### 2.5 Funciones añadidas

Las reglas que no se pueden romper. El detalle, en el apartado de `FUNCIONES.md` que se indica.

| Función | Regla | Detalle |
|---|---|---|
| Aire y polen | Con polen moderado o alto, el gato estornuda y flotan motas verdes de un píxel. Con aire malo (más de 60), el gato lleva mascarilla y el cielo se oscurece poco a poco | F17 y E9 |
| Estados de Cala | Uno a la vez, según el tiempo de la hora elegida: tormenta, lluvia, calor, frío o buen tiempo. Tocarlo o traerle la mariposa manda sobre todos, salvo el paraguas. Sin animaciones, solo la postura. Dibujo sencillo, a petición del usuario (24-12-2026): gato en silueta lisa con un filo de luz, objetos con volumen en trama y no planos, ojos de un solo bloque sin pupila y un objeto como mucho por estado | E10 |
| Fiestas y estaciones | Adornos muy ligeros: uno o dos por fiesta, con los cinco colores de siempre. Tienen volumen: cada punto sabe hacia dónde mira y lo ilumina la misma luz que al acantilado, según dónde esté el sol o la luna, con la trama de siempre, y los que dan luz brillan desde dentro por la noche. Manda el país de la ciudad que se mira, no el del móvil: una fiesta nunca sale fuera de los suyos. El país sale de la zona horaria, sin conexión. Las fechas se calculan en el móvil con la luna y el sol y valen para cualquier año: nada de tablas que haya que actualizar; lo que no se pueda calcular bien no entra. Cada fiesta, solo en sus días (Navidad, el 24 y el 25; el Ramadán sí dura su mes). Una sola a la vez: primero la propia del país, después la de muchos países y, si no hay, la estación. En las religiosas, solo luces, velas, farolillos o algo de su mesa (la copa de Pésaj), sin disfrazar al gato. Dos fiestas parecidas no llevan lo mismo: farol de metal en Ramadán, loto en las de Buda, seda de dos tonos en Chuseok, caja de judías en Setsubun y conejo en la Fiesta de la Luna. El tiempo manda: con lluvia no hay fuego ni fuegos artificiales y con temporal se recoge lo que cuelga. En una fiesta con adornos se pliega la sombrilla del muelle, para que no compita con ellos; en las estaciones y en las lluvias de estrellas, que de día no se ven, se queda. Se quitan en «Ajustes» | E11 |
| Paisajes | «Según el lugar» (al instalar), o siempre uno de los diecisiete. **Según el lugar,** lo primero que se cumpla: 1) 100.000 habitantes o más, ciudad; 2) Países Bajos, canales; 3) media anual por debajo de −2,5 °C y latitud de 55° o más, hielo; 4) media por debajo de 6,3 °C y latitud de 55° o más (65° sin mar), norte; 5) con mar cerca, trópico si la media llega a 23 °C, atlántico con 1.100 mm o más y menos de 15,8 °C en la Europa atlántica, Nueva Zelanda y Chile y, si no, cala; 6) a 3.000 m o más, altiplano; 7) menos de 280 mm de lluvia al año y más de 12 °C, desierto; 8) más de 1.800 mm y 21 °C, arrozales en el sur y el este de Asia si viven allí 1.000 personas o más y, si no, selva; 9) más de 1.000 mm y 15 °C en esos países, arrozales; 10) media de más de 19 °C en África, sabana; 11) menos de 500 mm y de 9 °C en los países de pastos de Asia, estepa; 12) a 900 m o más, montaña; 13) menos de 1.100 mm y entre 13 y 19,5 °C en países de vino, viñedo; 14) 700 mm o más y menos de 10,2 °C, bosque; 15) campo. Las listas de países están en `landscape.dart`. Sin datos del clima se saltan las reglas que lo usan. Hasta saber cómo es el sitio, la cala. Lo elegido manda, pero las variantes son las del lugar. **Variantes:** gente, en cinco tamaños: aldea (menos de 1.000 habitantes, dos casas sueltas; en la cala, sin ermita), pueblo (hasta 20.000, todas las casas), ciudadela (hasta 100.000, las casas del pueblo y, a su derecha, una muralla que sube la colina en escalera sin tapar ninguna; 7.1 bis), urbe (hasta un millón, paisaje de ciudad con edificios medianos) y gran capital (rascacielos). Sin el dato, pueblo. Con el paisaje elegido a mano, el tamaño más parecido que tenga: la ciudad, urbe o gran capital; los demás, hasta ciudadela. El hielo y los canales no cambian con la gente, mar (la ciudad tiene puerto en vez de puente), altitud (1.100 y 1.600 m: cumbres más altas y más nevadas), estación según el hemisferio, siempre verde entre trópicos, y zona del mundo (tejados y edificio que manda). De la cala solo cambia el pueblo. Todos comparten composición: agua a la izquierda, tierra a la derecha y Cala en su sitio, para que valgan sus estados, los juegos, los adornos y los widgets. Al cambiar de paisaje o de ciudad, la escena se vacía y la nueva se construye punto a punto, de abajo arriba, en tres cuartos de segundo; dos paisajes nunca se ven a la vez, y con «Mi ubicación» moverse unos metros no cuenta como otra ciudad. Los cuatro widgets llevan el mismo paisaje que la app, con las mismas señas en todos los tamaños; el del gato, su fondo y su asiento: azotea con edificios, abetos y cumbres, espigas y cipreses, dunas, palmeras, icebergs, parras o arcos de roca. La esfera sigue con la cala. **Ciudades propias (F34):** París, Nueva York, Tokio, Londres, El Cairo, Roma, San Francisco, Río de Janeiro, Venecia, Estambul, Moscú, Atenas, Pekín, Ámsterdam, Barcelona, Berlín, Praga, Madrid, Lisboa, Hong Kong, Bangkok, Kioto, Jerusalén, Dubái y Ciudad del Cabo, por cercanía a su centro (de 6 a 30 km, en `Town`) y solo cuando toca el paisaje de ciudad. Llevan en la app, los widgets y el fondo un perfil inspirado en ellas, dibujado con la misma luz y los mismos tonos que el resto y visto desde el agua (lo redondo se arquea hacia arriba, el fondo queda más bajo que el frente y lo que trepa por un monte encoge); la app no nombra ningún monumento ni copia fotos o planos. **Orilla (F28):** en agua dulce, según la lluvia de los siete días antes de la previsión: menos de 1 mm, franja de tierra seca y piedras; 50 mm o más, cubierta, con las puntas de la hierba fuera. El nivel no se mueve. Es la misma en todos los días que se miran, y sin la semana entera de datos no se da por seca. No cambia en el mar, el desierto, el hielo, los arrozales ni los canales. **Monte de la cala (F28):** con menos de 400 mm al año y 15 °C o más, palmeras y más roca; con 900 mm o más, arboleda; si no, pinos y cipreses | F22 |
| Ajustes | Una pantalla por temas (petición del usuario, 28-12-2026): **Aspecto** (pantalla LCD, paisaje y fiestas), **Avisos** (notificación, avisos y batería), **Unidades** y **General** (sonido, compartir con ubicación y copia). Lo que se enciende es una tarjeta con dibujo, nombre, una frase y el interruptor a la derecha, y se toca entera; lo que se elige va en columnas iguales de margen a margen. El paisaje, plegado, dice cuál está elegido. Sonido y compartir son los mismos interruptores que en la pantalla principal | F19 |
| Pantalla LCD | Apagada al instalar. Toda la app, los widgets, las notificaciones y el fondo de pantalla en un solo gris verdoso, mezcla de la primera Game Boy y la Pocket (petición del usuario, 28-12-2026); con la hora y el tiempo solo cambia la claridad (apartado 7.2). Para descansar la vista, sin negro ni blanco puros. Se aplica al momento. Quedan fuera el icono de la app, la esfera del reloj y una imagen de fondo ya puesta con «Bloqueo» o «Los dos» | F32 |
| Unidades | Los datos se guardan en °C, km/h y mm; solo se convierten al enseñarlos. Al instalar se eligen por el país del móvil | F6 |
| Compartir | Imagen de 1080×1350. Con «Mi ubicación» no se dice el lugar, salvo que el usuario encienda «Compartir con ubicación», al lado del botón (debajo, con la letra muy grande): apagado al instalar, se recuerda y solo sale si se sabe la ciudad. Nunca salen las coordenadas. En «Ahora», la hora va al minuto. La escena sale con todo lo que se ve en la app: el paisaje, los adornos y Cala con lo que lleve (paraguas, bufanda, mascarilla, abanico, muñeco de nieve). Lo que aparece a ratos (rayo, fuegos artificiales, estrella fugaz, mariposa o estornudo) se dibuja en un instante en que se ve y no lo tapan los grados | C15 |
| Sonido | Empieza apagado, suena solo con la app a la vista y manda el volumen multimedia | F10 |
| Gato | Se llama Cala, como la app (24-12-2026). El toque es una caricia y el arrastre lateral, una mariposa de día y una bola de luz, la luciérnaga, de noche (25-12-2026). Llegan y se van volando; al tumbarse o levantarse, el gato no cambia de golpe. El arrastre vertical es de la pantalla | E7 |
| Widgets | Cuatro: tiempo, tiempo con reloj, gato y diario. El del diario enseña el mes en curso y las cinco caras; al tocar una, marca el día allí mismo, sin abrir la app (petición del usuario, 29-12-2026): guarda lo mismo que la app, con el tiempo de esa hora, y conserva la línea escrita. Tocar los días no hace nada; solo el paisaje de arriba abre el diario. La app lo ve al volver a ella, y entonces lo sube a la copia de Drive. Como las pantallas de la app: arriba, el paisaje de esa hora con la fecha de hoy («24 de diciembre») y, en pequeño, la hora del móvil a la derecha y el tiempo de ahora, siempre bajo la fecha (petición del usuario, 30-12-2026); debajo, el panel con los colores de la escena, y las casillas, siempre con el número del día (en las muy pequeñas, solo él y el color; en las demás, también el icono del tiempo) y de esquinas redondas, con trama en el color y en el icono del tiempo. Las caras de gato van lisas y los bordes son finos. **Tamaño del diario:** desde 2×2, a lo ancho y a lo alto, y en cada uno lo que quepa bien (petición del usuario, 30-12-2026): el mes entero; si falta alto, los últimos siete días, con hoy al final; si es estrecho, solo la casilla de hoy, en grande. Siempre con las cinco caras. Con el mes, el paisaje se queda con un cuarto del alto o más; lo que sobra a lo ancho se reparte entre las columnas; si no cabe ni una casilla, el paisaje y las caras. El tiempo bajo la fecha solo se quita si falta alto. Si la fecha no cabe, va abreviada («24 dic»). **El del reloj** lleva encima de la hora el icono del cielo de ahora, los grados y la ciudad (petición del usuario, 29-12-2026); con datos viejos, sin icono. Al cambiar uno de tamaño, su escena se rehace a los pocos segundos, sin abrir la app. Si uno falla, los demás se actualizan igual. Nunca se quedan sin paisaje (petición del usuario, 30-12-2026): si falta una imagen o está dañada, sale otra parecida y se rehacen solas, y las recientes no se borran, porque la app y la tarea de fondo pueden prepararlas a la vez. Todos dibujan la previsión guardada, que se renueva sola cada hora, más o menos, con la app cerrada (petición del usuario, 29-12-2026; antes, cada tres sin avisos). Si falla la red, se repite a los pocos minutos; si Android se salta la hora, lo piden los propios widgets. También se renueva al cambiar entre wifi y datos móviles o al volver la red (Android 9 o más; petición del usuario, 29-12-2026), con diez minutos entre una y otra como poco: suele querer decir que el móvil se ha movido. Pasadas 24 horas sin red dicen de qué día son los datos. **El del gato** juega según dónde se toque: la cabeza, mimos; el aire a los lados, una mariposa (de noche, una luciérnaga); el cuerpo, un ovillo; el suelo, un pez. Con siete toques seguidos se cansa y duerme unos segundos. La franja de arriba abre la app | C9 de `CARACTERISTICAS.md`, C14, E3, E4, E8 y E12 |
| Ciudad del widget | Los del tiempo, el reloj y el gato siguen a la ciudad de la app. Se elige otra de las guardadas y el widget se queda en ella: en «Widgets», dentro de la app, que tiene la lista de los puestos con la ciudad de cada uno («Con reloj: Altea»; al tocar uno se abre la pantalla de elegir); al ponerlos (hasta Android 11), o con su botón de ajustes al mantenerlos pulsados (desde Android 12, y solo si la pantalla de inicio lo trae: la de ColorOS no; petición del usuario, 2-1-2027). «Widgets» sale en la app si se pueden añadir desde ella o si ya hay alguno puesto. La pantalla lleva la escena y los colores de la hora. El cambio se ve enseguida, con la previsión guardada de esa ciudad: primero se prepara la imagen de ahora y luego las demás horas (petición del usuario, 2-1-2027). Si no hay nada guardado de las últimas 24 horas, dice «Cargando el tiempo» hasta que llega. Al tocar uno con ciudad propia, la app se abre en esa ciudad, que pasa a ser la que se mira. Si se quita la ciudad de la lista, vuelve a seguir a la app; si se recupera, vuelve a la suya. El diario no tiene ciudad: su dibujo sigue a la app | F23 |
| Accesos rápidos | Al mantener pulsado el icono de la app: buscar ciudad, diario, «Mis widgets» y fondo de pantalla (Android 7.1 o más; petición del usuario, 2-1-2027). Son fijos y van con todos los colores del icono. «Volver» lleva a la portada. Sin ciudad elegida, el del fondo se queda en la portada. Dónde y cuántos salen lo decide la pantalla de inicio | F35 |
| Con la app cerrada | Solo hay trabajo si se ha puesto un widget o el fondo que cambia, o se han encendido los avisos o la notificación del tiempo; si no, ninguno. Pide la previsión de la última ciudad mirada y la de las ciudades fijadas en un widget, cada hora y al cambiar de red, y rehace widgets e icono. Solo lee dónde está el móvil con «Seguir mi ubicación». Con la app a la vista no hace nada. Si la app se cierra mientras prepara los widgets, lo acaba esta tarea. Sin red o con un fallo, rehace con lo guardado las imágenes que falten y no avisa. Android decide el momento exacto | E12 |
| Avisos del tiempo | Un solo ajuste, «Avisos del tiempo», apagado al instalar; quien tuviera encendido uno de los dos de antes lo conserva (petición del usuario, 27-12-2026: «avisos de clima, no solo de lluvia»). El permiso se pide al encenderlos; si Android lo niega, se dice y se ofrece abrir sus ajustes. No avisa con datos viejos ni fuera del horario elegido, de 8 a 22 de serie (hora del móvil): desde las 6, 7, 8, 9 o 10 hasta las 20, 21, 22, 23 o 24. El horario, el resumen y el aire se eligen en la misma tarjeta, una vez encendidos. Se mira cada hora | F20, F30, F31 |
| Aviso: lluvia al caer | «Lluvia en Valencia. Empieza hacia las 17.», hasta dos horas antes. Solo si ahora no cae nada, la probabilidad es del 50 % o más y la cantidad, 0,2 mm o más. No se repite en 6 horas por la misma lluvia. Va antes que los demás | F20 |
| Diario | Un diario de cómo está quien lo usa, no del tiempo. Una vez al día se marca un estado: genial, bien, normal, flojo o mal, cada uno con su color fijo y una cara de gato lisa, siempre oscura (a petición del usuario, 24-12-2026). Al marcarlo se guarda el tiempo de ese momento (cielo, temperatura, viento y luna) y el icono del día entero, que es el de su casilla (27-12-2026; los días de antes conservan el del momento), del lugar del móvil si está en la lista y, si no, de la última ciudad. Marcar otra vez el mismo día cambia el estado, la hora y el tiempo. Una línea de texto, opcional. **Solo se apunta hoy:** empieza el primer día que se marca y los días sin marcar se quedan vacíos; no se rellena nada. Los de antes del primer apunte van solo con borde, como los que faltan por llegar: no son olvidos. Un día olvidado queda relleno y apagado. Hoy sin marcar lleva el borde y el número del color del texto. «Mes»: casillas de lunes a domingo con el color del estado y el icono del tiempo; al tocar una, arriba sale aquel tiempo en el paisaje que se use ahora (el de entonces no se guarda, porque diría dónde se estuvo) y debajo, lo apuntado. Hoy se ve la misma escena que en la portada. «Año»: una fila por mes y un píxel por día; al tocar un mes, se abre. Se comparte en imagen, con el número de cada día y sin la línea de texto y se borra con dos toques. No guarda ciudad ni coordenadas, y la hora del sol va trasladada a uno fijo, a cuartos de hora. Sin límite de días. El color nunca va solo: TalkBack dice el estado y al tocar se lee | F21 |
| Llevar el diario | En las dos versiones, en el diario, bajo la copia de Drive. «Guardar archivo» crea `cala-diario.json` donde se elija y «Traer archivo» lo lee, con las ventanas de Android: sin cuenta, sin permisos y sin ver otros archivos. Es el mismo formato que la copia de Drive. Al traerlo solo se añaden los días que falten; si un día está en los dos sitios, vale el del móvil. Lo que no sea un diario de Cala se rechaza sin tocar nada. El archivo va sin cifrar y con lo escrito, y la tarjeta lo dice. Sirve para pasar de la versión de GitHub a la de Google Play, que no pueden estar a la vez (petición del usuario, 27-12-2026) |
| Copia del diario | Solo en la versión de Google Play. Un archivo, `cala-diario.json`, en la carpeta oculta de Cala del Google Drive de cada persona, con el único permiso `drive.appdata`: Cala no ve sus otros archivos ni su correo. La misma tarjeta está en la bienvenida, en el diario, debajo del calendario, y la primera de «General» en «Ajustes»: conecta y restaura allí mismo, dice cómo va y cuándo fue la última copia, y «Ver la copia» lleva a lo demás. Con días apuntados y sin conectar, avisa de que el diario solo está en ese móvil. Viene apagada; «Conectar con Google Drive» deja elegir la cuenta y guarda la primera copia. Después: «Guardar ahora», «Restaurar», copia automática unos segundos después de cada cambio (con la app abierta; lo que falle se reintenta al volver), «Borrar la copia» y «Desconectar». **Nunca se pierden días:** al guardar se suman los de Drive y los del móvil, y al restaurar solo se añaden los que faltan; si un día está en los dos sitios, vale el del móvil. Borrar el diario no toca la copia. La copia automática nunca abre ventanas ni crea un archivo nuevo si el conocido ya no está. Solo se copian los días: ni ciudades, ni ubicación, ni ajustes |
| Aviso: lo destacado | Lo más importante de las próximas 24 horas que aún no esté pasando, por este orden: tormenta, nieve, rachas de 60 km/h o más, 35 °C o más y helada (0 °C o menos); los dos últimos, solo el primer día. Después, si no se han apagado, lo que hoy llegue a un nivel que ayer no tuvo de 8 a 20: aire muy malo (índice de más de 80), UV de 8 o más y polen alto. Desde las 17 (hora de la ciudad) también mañana: 6 °C o más de cambio en la máxima, o sol tras un día gris. Con el resumen del día encendido, lo de mañana va en él y no aparte. Uno cada 20 horas como mucho, salvo que venga algo más importante. Tormenta y nieve, con la misma seguridad que la lluvia; si toca uno de lluvia, solo ese | F30 |
| Resumen del día | Apagado de serie. «Hoy en Valencia, de 7° a 21°. Nubes y claros. Sin lluvia prevista.»: el de hoy, desde que empieza el horario hasta las 12; el de mañana, desde las 20 (o una hora antes de que acabe el horario). Una vez cada uno. Si a esa hora hay otro aviso, espera a la siguiente. La escena es la del mediodía | F31 |
| Aspecto de las notificaciones | Cada una es un solo dibujo de Cala, sin textos ni imágenes sueltas de Android (petición del usuario, 27-12-2026). **Plegada:** a la izquierda, lo que pasa, en la letra de píxeles sobre fondo liso; a la derecha, un trozo de la escena. **Desplegada:** los avisos, la escena de la ciudad a la hora de lo que viene, con el título y una línea en el cielo; la del tiempo, el dibujo del widget con las horas siguientes. Esquinas de los widgets. Desde Android 12 el sistema pone siempre su línea con el icono y el nombre, y no se puede quitar. El texto va también sin dibujar, para TalkBack, el reloj y el coche. Cada notificación va suelta: agrupadas, Android las deja en una línea sin dibujo | F30 |
| Ahorro de batería | Cala lo dice solo si estorba y lleva a los ajustes de Android: no lo cambia ella. En «Ajustes», solo con el ahorro de batería del móvil encendido (decisión del usuario, 1-1-2027): que los widgets, el fondo y los avisos pueden ir con retraso, y un botón para apagarlo. En el fondo de pantalla, con «Animado» y el ahorro del móvil encendido: que se quedará quieto, y un botón para apagarlo | F30 |
| Notificación del tiempo | Apagada al instalar; se enciende en «Ajustes» y entonces se pide el permiso. Fija y callada: el gato de Cala como icono de la barra (petición del usuario, 27-12-2026; antes, los grados), el tiempo de ahora con la máxima y la mínima y, al desplegarla, la escena de esa hora. Se rehace cada hora y con cada previsión. Si se quita, vuelve al día siguiente. Pasadas 12 horas sin datos nuevos, desaparece | F25 |
| Fondo de pantalla | Dos clases, si el móvil lo permite. **Que cambie solo:** fondo animado de Android que enseña cada hora la escena de la ciudad de la app, con su luz, su tiempo y su paisaje. Usa las imágenes que se preparan con las de los widgets (48 horas; después se repite la misma hora) y, puesto, la previsión se pide también con la app cerrada, como con un widget. Mientras se preparan las imágenes, la pantalla se oscurece un poco y, en medio, Cala juega con su ovillo en un icono pequeño, de unos 72 puntos y esquinas redondas (el dibujo de su widget, con buen tiempo y la luz de esa hora) sobre «Preparando...», con los puntos en movimiento; no deja tocar lo de debajo, y con «Quitar animaciones» se queda quieta. Su vista previa enseña un día de muestra a cámara rápida: empieza en la escena de ahora, la luz recorre las 24 horas en 24 segundos y el tiempo cambia cada tres: de madrugada, despejado y niebla (o nieve, si hace menos de 10 °C); de día, claros, cubierto, lluvia y tormenta; al ocaso, despejado, y de noche, claros, con un rótulo de la hora y el tiempo que se ven; con «Quitar animaciones» se queda en la de ahora. No se configura, salvo si va animado o quieto: es tal cual la app (decisión del usuario, 27-12-2026). **Uno a tu gusto:** todo lo que se puede cambiar va aquí. Se elige, en pestañas que se deslizan, hora, tiempo, paisaje, gente (los tamaños de población de ese paisaje), estación (solo en los paisajes que cambian con ella), luna (ocho fases; si es de día o está cubierto, se pone de noche y despejado para que se vea) y adornos (los de hoy, ninguno o los de dieciséis fiestas) (con dibujos que se deslizan; cada nombre va en una sola línea y las casillas de una fila son todas iguales, a la medida del nombre más largo); empieza como la portada y «Como ahora» vuelve a ella. Al deslizar el dibujo de lado a lado se pasa de un paisaje a otro, también a pantalla completa, y tras el último vuelve el primero; un rótulo dice cuál es. El que cambia solo no se desliza: enseña su día de muestra. Al ponerlo se pregunta dónde: inicio, bloqueo o los dos. También se guarda o envía. **Con la hora y el tiempo reales** (petición del usuario, 1-1-2027): un interruptor de «Uno a tu gusto», apagado de serie. Encendido, el fondo lleva el paisaje, la gente, la estación y los adornos elegidos, y la luz, el tiempo y la luna de cada hora en la ciudad de la app; las pestañas de hora, tiempo y luna desaparecen. Lo que no se toque sigue a la app. Se prepara y se pone como el que cambia solo, también quieto, y pide la previsión con la app cerrada igual que él. Al volver a la pantalla está como se dejó. Los widgets no cambian. Solo sale si el móvil admite fondos animados. **Animado o quieto** (petición del usuario, 27-12-2026): se elige en los dos fondos, de serie va quieto y se recuerda. Animado se mueve casi como la app, a 16 imágenes por segundo, las mismas que ella (hasta la 1.24.4, 8); un aviso dice que gasta algo más de batería. Se para tapado, con la pantalla apagada, con el ahorro de batería (y sigue al quitarlo) y con «Quitar animaciones»; tras 3 minutos tapado suelta también la memoria. El hecho a gusto y animado se pone como fondo animado de Android, que es quien pregunta dónde. Si Cala ya es el fondo de inicio, el cambio se hace en el sitio. **La pantalla:** la vista previa la ocupa entera, a tamaño real, con los controles en un panel abajo; el dibujo se sube para que el panel no tape a Cala. «Pantalla completa», o tocar el dibujo, esconde el panel y enseña un reloj y unos iconos de muestra; tocar otra vez, o atrás, lo devuelve. **Composición de ambos:** arriba, cielo para el reloj; Cala, siempre por encima de la fila de iconos fijos; y debajo, el 23 % de la pantalla, suelo oscuro con vetas y matas. Sin grados ni textos |
| Añadir widget | «Widgets» en el pie, solo si la pantalla de inicio lo admite: los cuatro con su dibujo y «Añadir». Android pide la confirmación. Si no se puede, explica cómo ponerlo a mano | F16 |
| Icono | Cambia de color con la hora y el tiempo, nunca con la app a la vista. Píxeles nítidos: sin suavizar en el móvil y todos del mismo tamaño en la tienda | F5 |
| Esfera | Aplicación aparte, sin permisos ni conexión. El tiempo es el del reloj. **Reparto:** el paisaje arriba, entero y sin letras encima, con el velero y el gato en la orilla; debajo, sobre el suelo liso, la hora grande y centrada y, en una fila, el icono del cielo con los grados y, a su derecha, la fecha y la mínima y máxima. **Ajustes, en este orden:** paisaje (cinco, los más distintos entre sí: cala, ciudad, montaña, sabana y hielo; de entrada, la cala) y unidad. **No se añade nada más** (petición del usuario, 26-12-2026): fecha, hora en 12 o 24 h según el reloj, cielo, grados y mínima y máxima, siempre a la vista. Se puede tener varias copias, cada una con su paisaje. **En reposo:** fondo negro, el perfil del paisaje elegido y los mismos datos en el mismo sitio. No sigue al lugar: el formato de esferas no da la ubicación | F3 |
| Actualizador | Solo en la variante `github`. Comprueba la huella SHA-256 y pide permiso antes de descargar. «Cancelar» borra lo bajado; sin red, espera y sigue. En móviles arm64 baja el archivo ligero, `Cala-<versión>-arm64.apk`, si está publicado; si no, el completo | F8 |
| Modo de pruebas | `@TEST` en «Buscar». No toca las ciudades guardadas. La versión de Play no lo lleva | F7 |

## 3. Arquitectura

```
lib/
  main.dart, app.dart
  core/       textos en los dos idiomas, unidades, errores y red
  data/       servicios del tiempo, caché, ubicación, ajustes guardados,
              archivos del widget, compartir, sonido y actualizador
  domain/     previsión, lugar, hora de la ciudad, sol, luna, frase de lluvia,
              mezcla de sonido e icono que toca
  scene/      motor: parámetros, paletas, trama, relieve, gato y painters/
  ui/         home/ search/ onboarding/ share/ sound/ units/ about/ update/
              tester/ widgets/
android/      widgets, icono, sonido e instalador nativos (Kotlin)
watchface/    esfera de Wear OS, aplicación aparte
tool/         generadores de iconos, letra, sonidos y esfera
test/
docs/prototipo/cala.html
```

- `data` no conoce la interfaz; `scene` no conoce la red. La escena recibe solo `SceneParams`.
- Los dos servicios del tiempo se convierten al mismo `Forecast`. La interfaz no distingue cuál ha respondido, salvo por la nota.
- El reloj se inyecta para poder probar cambios de hora y de día.

### Paquetes

| Uso | Paquete |
|---|---|
| Estado | `flutter_riverpod` |
| Red | `http` |
| Ubicación y permisos | `geolocator` |
| Ciudades y ajustes guardados | `shared_preferences` |
| Abrir enlaces | `url_launcher` |
| Caché del tiempo | archivo JSON con `path_provider` |
| Zonas horarias | `timezone`; la del móvil la da `CalaActivity.kt` |
| Textos y fechas en español e inglés | Propios, en `lib/core/strings.dart`; `flutter_localizations` para los de Android |
| Un café para Cala | Un enlace a PayPal con `url_launcher`; dibujo propio en `lib/support/` |

Usar la última versión estable de cada uno al crear el proyecto y fijarla en `pubspec.lock`. Fuente: Pixelify Sans, incluida como recurso junto con su licencia, sin descargarla en marcha.

## 4. Modelo de datos

```dart
enum SkyKind { clear, partly, cloudy, fog, rain, snow, storm }
enum WeatherSource { openMeteo, metNorway }

class Place {
  final String name;
  final double lat, lon;
  final String timezone;      // IANA, p. ej. Europe/Madrid
  final String? region;       // para distinguir nombres repetidos
  final bool isHere;          // la ubicación del móvil
  final String? spot;         // pueblo o ciudad donde está
}

class HourPoint {
  final DateTime timeUtc;
  final double temp;              // °C
  final double cloud;             // 0-100
  final double? feelsLike, humidity, windKmh;  // null si no viene
  final double? rainProbability;  // 0-100; null con MET Norway
  final double? rainMm;           // en la hora que empieza
  final double? gustKmh, uv;      // null con MET Norway
  final double? aqi;              // índice europeo; null sin dato
  final int? pollen;              // nivel del día, de 0 a 3; null sin dato
  final Pollen? pollenKind;       // la planta de ese nivel
  final SkyKind sky;
}

class DaySummary {
  final DateTime date;            // día local de la ciudad
  final SkyKind sky;
  final double min, max;
  final DateTime? sunrise, sunset;  // null con sol de medianoche o noche polar
  final bool alwaysUp;            // true con sol de medianoche
}

class Forecast {
  final Place place;
  final WeatherSource source;
  final DateTime fetchedAt, expiresAt;
  final String? lastModified;     // para renovar con MET Norway
  final List<HourPoint> hours;
  final List<DaySummary> days;    // 7
  final Site? site;               // cómo es el lugar; null hasta saberlo
}

class Site {
  final double? elevation;        // metros
  final int? people;              // null si el buscador no conoce el sitio
  final bool peopleAsked;         // para no volver a preguntar
  final double? rain, warmth;     // mm al año y media en °C; null hasta saberlo
}

// Qué paisaje toca. Lo decide landscapeOf(), con las reglas de 2.5.
enum LandKind {
  cove, city, mountain, country, desert, jungle, north, tropic, savanna, rice, ice
}

class Landscape {
  final LandKind kind;
  final bool coast;               // con mar en vez de río o lago
  final int size, height;         // gente, de 0 a 3; altura, de 0 a 2
  final LandStyle style;          // zona del mundo
  final Season season;
}
```

No suponer que un día tiene 24 horas: al cambiar la hora oficial tiene 23 o 25. Las horas se buscan por instante UTC y se agrupan por fecha local, nunca con `dia * 24 + hora` como hace el prototipo.

## 5. Servicios

### 5.1 Principal: Open-Meteo

`GET https://api.open-meteo.com/v1/forecast`

| Parámetro | Valor |
|---|---|
| `latitude`, `longitude` | con 2 decimales |
| `hourly` | `temperature_2m,apparent_temperature,relative_humidity_2m,precipitation_probability,precipitation,weather_code,cloud_cover,wind_speed_10m,wind_gusts_10m,uv_index,wind_direction_10m,visibility,pressure_msl,snow_depth` |
| `daily` | `weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,sunshine_duration` |
| `timezone` | `auto` |
| `forecast_days` | `8`; se enseñan 7 |
| `past_days` | `7`. También en el aire y el mar |
| `timeformat` | `unixtime`, para tener instantes sin ambigüedad |

La lluvia, el código del cielo, las rachas y el UV de cada fila son de la hora **anterior**: se toman de la fila siguiente. El cielo del día es el más severo de sus horas.

Comprobar en la documentación cómo combina `unixtime` con `timezone=auto` en los datos diarios antes de escribir el lector.

| Código | Cielo |
|---|---|
| 0, 1 | `clear` |
| 2 | `partly` |
| 3 | `cloudy` |
| 45, 48 | `fog` |
| 51-67, 80-82 | `rain` |
| 71-77, 85, 86 | `snow` |
| 95-99 | `storm` |

### 5.1 quáter. Clima: archivo de Open-Meteo

`GET https://archive-api.open-meteo.com/v1/archive`, sin clave, con las coordenadas de 2 decimales, `daily=precipitation_sum,temperature_2m_mean` y los tres últimos años enteros. Da la lluvia media al año y la temperatura media del sitio, que solo sirven para elegir el paisaje. Se pide una vez por lugar, a la vez que la gente que vive allí, y se guarda con la previsión. Si tarda más de 5 segundos o falla, se sigue sin él y se prueba en la siguiente renovación.

### 5.1 ter. Mar: Open-Meteo Marine

Pedido por el usuario el 24-12-2026. `GET https://marine-api.open-meteo.com/v1/marine`, sin clave, con `hourly=wave_height,sea_surface_temperature`, `forecast_days=8`, `past_days=7`, `timezone=auto` y `timeformat=unixtime`.

- **Nunca estorba al tiempo:** igual que el aire. En el interior contesta sin datos: se apunta que ya se ha preguntado y no se repite hasta que caduque la previsión.
- **En el dibujo:** desde 0,3 m, cuanto más altas las olas, más se marca el mar y más espuma hay en la orilla; al máximo con 3 m. Sin dato, el mar de siempre.
- **Atribución:** Copernicus Marine, en el pie y en «Fuentes y privacidad», donde se avisa de que no sirve para navegar.

### 5.1 bis. Aire y polen: Open-Meteo Air Quality

Pedido por el usuario el 24-12-2026. `GET https://air-quality-api.open-meteo.com/v1/air-quality`, sin clave.

| Parámetro | Valor |
|---|---|
| `hourly` | `european_aqi,alder_pollen,birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen` |
| `forecast_days` | `7`; llegan unos 5 de aire y 4 de polen |
| `timezone`, `timeformat` | `auto`, `unixtime` |

- **Nunca estorba al tiempo:** se pide a la vez, espera 5 s como mucho y, si falla, se conservan los datos anteriores o no se enseña nada. Si la previsión guardada aún vale pero no trae el aire, se pide solo el aire.
- **Aire:** índice europeo de esa hora. Hasta 20 bueno, 40 aceptable, 60 regular, 80 malo, 100 muy malo; más, pésimo.
- **Polen:** solo Europa y en temporada. El nivel del día sale de la media de sus horas, con 12 como mínimo, y se queda con la planta de nivel más alto.

| Planta | Moderado desde | Alto desde | Umbrales de |
|---|---|---|---|
| Gramíneas, artemisa | 26 | 51 | Red Española de Aerobiología |
| Olivo | 51 | 201 | Red Española de Aerobiología |
| Abedul, aliso | 11 | 70 | MeteoSwiss |
| Ambrosía | 6 | 11 | MeteoSwiss |

En granos/m³. De 1 al moderado, bajo; menos de 1, nada. Son orientativos: no es un consejo médico.

- **Atribución:** los datos son de CAMS (Copernicus), a través de Open-Meteo. Se dice en el pie y en «Fuentes y privacidad».

Fuentes: https://open-meteo.com/en/docs/air-quality-api · https://www.zaragoza.es/sede/servicio/informacion-polen/ · https://www.meteoswiss.admin.ch/dam/jcr:43b4f361-8bc1-4af7-a232-c126de0f2f80/Belastungsklassen-der-allergenen-Pollenarten_E.pdf

### 5.2 Búsqueda: Open-Meteo Geocoding

`GET https://geocoding-api.open-meteo.com/v1/search?name=…&count=6&language=es`, o `en` con la app en inglés

También se usa, con `count=10`, para saber cuánta gente vive en una ciudad guardada: de los que están a menos de 20 km, el mayor con ese mismo nombre y, si no hay, el más cercano. Espera 5 s como mucho. Se pregunta una vez por lugar y se guarda con su previsión. Con «Mi ubicación» se busca el nombre que da el móvil; sin nombre, no se pregunta. La altitud viene en la previsión (`elevation`) y que haya mar, en el servicio marino

Campos usados: `name`, `admin1`, `country`, `latitude`, `longitude`, `timezone`. Buscar al enviar, o con 400 ms de espera si se busca al escribir.

### 5.3 Respaldo: MET Norway

`GET https://api.met.no/weatherapi/locationforecast/2.0/compact?lat=…&lon=…`

Se usa si Open-Meteo da error, supera su límite o tarda más de 9 s.

- Cabecera obligatoria: `User-Agent: Cala/1.0 correo-de-contacto`. Poner un correo real.
- Horas en UTC. Por horas durante unos 2 días y medio; después, cada 6 horas. Los números se interpolan; el símbolo se toma del tramo que contiene la hora.
- Viento en m/s: multiplicar por 3,6.
- Símbolo: `next_1_hours` y, si no existe, `next_6_hours`.
- No trae las horas ya pasadas de hoy. Completarlas con la caché; si no hay, marcarlas como no disponibles en vez de repetir la primera.
- La versión `compact` no trae probabilidad de lluvia: mostrar mm.
- Sensación térmica: `T + 0,33·e − 0,70·v − 4`, con `e = HR/100 · 6,105 · exp(17,27·T/(237,7+T))` y `v` en m/s. MET ha anunciado que añade la sensación térmica: mirar si ya se puede usar su dato.
- Amanecer y anochecer: cálculo local (función `sun` del prototipo).

| El símbolo contiene | Cielo |
|---|---|
| `thunder` | `storm` |
| `snow`, `sleet` | `snow` |
| `rain` | `rain` |
| `fog` | `fog` |
| `cloudy` (al principio) | `cloudy` |
| `partlycloudy` | `partly` |
| `clearsky`, `fair` | `clear` |

Comprobar en ese orden.

### 5.4 Caché y peticiones

- Open-Meteo: válida 30 minutos. Lo guardado por una versión sin días pasados se pide otra vez al abrir.
- MET Norway: hasta lo que diga la cabecera `Expires`, y con `If-Modified-Since` al renovar. Fuera de los países nórdicos piden un mínimo de 3 horas para esta previsión.
- Con la app abierta se piden datos al abrir, al volver a ella y al deslizar para actualizar, siempre que la caché haya caducado. Con la app cerrada, según la fila «Con la app cerrada» del apartado 2.
- Sin reintentos automáticos en bucle. Con un 429, pasar al respaldo y no volver a Open-Meteo durante una hora, aunque se cierre la aplicación.
- Un archivo por ciudad.
- Conexión siempre cifrada. La app lleva el certificado raíz «ISRG Root X1», que Android 7.0 no trae y que firma a Open-Meteo.
- La caché caducada se conserva para usarla sin conexión.

### 5.5 Condiciones de uso

| Servicio | Condición |
|---|---|
| Open-Meteo gratis | Solo uso no comercial: excluye suscripciones, anuncios y productos comerciales; admite donaciones voluntarias. Menos de 10.000 llamadas al día, 5.000 por hora y 600 por minuto. Atribución CC BY 4.0 |
| MET Norway | Permite uso comercial. Exige identificarse, respetar la caché y citar la fuente |

**Decidido:** Open-Meteo gratis como principal y MET Norway de respaldo. La app no puede llevar anuncios, suscripciones ni precio de compra mientras use Open-Meteo gratis. Atribución al servicio usado, visible en el pie y con enlace a su página: lo pide la licencia de Open-Meteo.

Fuentes: https://open-meteo.com/en/terms · https://docs.api.met.no/doc/TermsOfService · https://docs.api.met.no/doc/FAQ · https://api.met.no/blog

## 6. Ubicación

- Permisos: `ACCESS_FINE_LOCATION` y `ACCESS_COARSE_LOCATION`; Android deja elegir. Con la aproximada, que Android desplaza unos 2 km, todo funciona, pero puede salir la ciudad de al lado. A quien ya dio la aproximada se le ofrece la precisa al tocar «Actualizar mi ubicación», una vez por arranque como mucho. `ACCESS_BACKGROUND_LOCATION`, solo para «Seguir mi ubicación» (abajo).
- Añadir también `INTERNET` en el manifiesto principal: la plantilla puede traerlo solo en depuración, y entonces la versión final no conecta.
- Orden: última posición conocida si tiene menos de 2 minutos y un error de 300 m o menos (con la aproximada, menos de 30 minutos); si no, posición actual con precisión media y límite de 6 s; si falla, un segundo intento directo a Android y, por último, la última conocida de menos de 30 minutos.
- Con «Mi ubicación» elegida, al abrir, volver o actualizar mira si el móvil se ha movido 2 km o más, cada 5 minutos como mucho. Si se ha movido menos y la ubicación es precisa, solo vuelve a preguntar el nombre de la ciudad. Nunca pide el permiso por su cuenta.
- **«Seguir mi ubicación»** (petición del usuario, 28-12-2026): con ella encendida, los widgets, el fondo que cambia, la notificación y los avisos van a la ciudad donde esté el móvil, también con la app cerrada.
  - Apagada al instalar. Está en «Ajustes» y en «Widgets», solo si «Mi ubicación» está entre las ciudades.
  - Al encenderla, primero un aviso propio que dice qué se lee, por qué hace falta con la app cerrada, que los datos son privados (sin cuentas ni servidores; en el móvil, solo el último sitio) y qué sale del móvil y a quién (petición del usuario, 28-12-2026), con «Ahora no» y «Continuar». Solo después se pide el permiso a Android (desde Android 11, él mismo lleva a sus ajustes para elegir «Permitir siempre»). Si no se da, se dice y se abren los ajustes de la app.
  - Se mira en la actualización de cada hora y en la del cambio de red, y solo si algo enseña «Mi ubicación»: es la ciudad de la app o la fijada en un widget. Nada de seguimiento continuo ni servicio permanente.
  - Si se ha movido 2 km o más, cambia de sitio; si es menos y la ubicación es precisa, comprueba el nombre. La ciudad nueva no se guarda hasta tener su previsión: sin red, se queda la anterior. Solo se conserva el último sitio. Al volver a la app, vale el que se haya guardado con ella cerrada.
  - Con la app cerrada, Android espacia las lecturas: espera 15 s por intento y, si no llega ninguna, vale la última posición que tenga el móvil de menos de 2 horas.
  - El permiso se pide desde `CalaActivity.kt`, no con `geolocator`: en cuanto está en el manifiesto, él lo añadiría por su cuenta, sin el aviso.
- Redondear a 2 decimales antes de guardar o de pedir el tiempo. La exacta solo va al servicio de mapas del móvil, para el nombre, y no se guarda.
- Zona horaria: la del dispositivo.
- Nombre mostrado: el pueblo o la ciudad, según el servicio de mapas de Android (`Geocoder`), y debajo «Mi ubicación». Si no responde, solo «Mi ubicación».
- El prototipo web usa la IP (`geojs.io`) cuando no hay GPS. **No se lleva a la app.**
- Privacidad: las coordenadas redondeadas y la IP llegan al servicio del tiempo. MET Norway declara que guarda ambas en sus registros. Debe constar en la política de privacidad y en la ficha de Google Play.

## 7. Motor de la escena

### 7.1 Principio

1. Se dibuja en un búfer pequeño de **tonos** entre 0 y 1 (`Float32List`), no de colores.
2. Una trama Bayer 8×8 convierte cada tono en uno de los 5 colores de la paleta.
3. La imagen se amplía sin suavizar.

```
v = tono * 4
i = floor(v)
color = paleta[min(4, i + (v - i > bayer[y & 7][x & 7] ? 1 : 0))]
```

El umbral es `(valorBayer + 0,5) / 64`; la matriz está en la constante `B` del prototipo.

- **Suelos nítidos:** nada de ruido por píxel, que con la trama se ve borroso, ni trama lisa sin forma. Cómo se hace cada suelo, en 7.1 bis.
- **Desde el 23-12-2026** el dibujo no copia al prototipo: tiene más resolución y más detalle (E1 de `FUNCIONES.md`). Se conservan la trama, las paletas y el orden de las capas.
- Resolución: unos 225 píxeles de ancho. Tamaño de píxel: `max(1, round(anchoDp / 225 * dpr) / dpr)` dp, para que cada píxel ocupe un número entero de píxeles físicos.
- La sombra se funde (petición del usuario, 26-12-2026). En lo redondo (tazas, cojines, ovillos, cuencos) la luz pasa a la sombra en trama a lo ancho de toda la forma, pasando por los tonos intermedios: ni dos bloques cortados, ni una franja estrecha de puntos. El corte seco es solo para las aristas de verdad: una caja, una casa, una roca.
- Detalles finos (25-12-2026): lo pequeño, como la luciérnaga, va en una capa encima con puntos de media celda (`lib/scene/detail.dart`), en los mismos cinco colores y también en píxeles enteros. Sale en la app, al compartir, en los fondos y en el widget del gato. El paisaje sigue en celdas enteras.
- Ritmo: 16 imágenes por segundo. El paso lento es parte del estilo.
- Horizonte al 60 % del alto. Las formas se escalan con `ToneBuffer.unit`, así que la escena sale entera en cualquier formato.

### 7.1 bis. Reglas del dibujo

Los principios están en `BIBLIA_DE_DISENO.md`; aquí, cómo se dibuja cada cosa.

Salen del vídeo de referencia (apartado de cabecera). Un cambio que rompa una no entra.

**La regla: todo se dibuja en cinco pasos y en este orden.** Vale para un monte, una casa, un árbol o un objeto. Si falta uno, no está terminado; si sobra algo, se quita.

| Paso | Qué es | Cómo se comprueba |
|---|---|---|
| 1. Silueta | Se reconoce solo por el contorno, con cumbre, hombros o pico propios | En negro liso se sigue sabiendo qué es |
| 2. Dos caras | Una a la luz (izquierda) y otra en sombra (derecha), a un tono entero de distancia (0,2 o más). Dentro de una textura, como los bloques de roca, basta con 0,15 | El corte se ve también al mediodía y al atardecer |
| 3. Filo | Un píxel claro en la cresta o cumbrera. Donde toca con lo de detrás, uno oscuro; en los edificios no, que ahí separa la luz | No se funde con el cielo ni con el vecino |
| 4. Un detalle | Uno por material, y siguiendo su forma: barrancos que se abren hacia abajo, repisas en la roca, ondas que siguen la duna, hileras de viña, vetas del hielo | Nada de ruido suelto por píxel |
| 5. Apoyo | Lo grande acaba en bruma o en un pie más oscuro; lo pequeño, con una sombra debajo | Nada flota |

#### Piezas comunes

Están en `land_brush.dart`. Un paisaje nuevo empieza por ellas, y no se hace otra si una de estas sirve.

| Pieza | Para qué |
|---|---|
| `cone` | Volcanes, con barrancos en abanico, nieve y bruma al pie |
| `swell` | Lomas. Con `folds: true`, cubiertas de lomas más pequeñas (`knolls`): la ladera de las casas |
| `crag` | Pared de roca en bloques: repisa a la luz, cara clara, cara en sombra y grieta |
| `gully` | Barrancos y vaguadas |
| `gabled`, `_flat` | Casa a dos aguas, de uno o varios pisos, y casa de azotea |
| `_tinyHouse` | La casa de los formatos pequeños |
| `settle` | Asienta en el terreno lo que se apoya en él |
| `prism`, `panes`, `door` | Todo lo demás que se construye: cuerpo a dos caras, filas de ventanas y puerta |
| `gable` | Tejado ancho a dos aguas, visto de lado |

#### Suelos

Ninguna ladera se queda en trama lisa ni en ruido:

- **Roca:** en bloques (`crag`).
- **Hierba:** en lomas solapadas, cada una con su cresta clara, su cara en sombra y el pie oscuro. Alguna mata suelta.
- **Cultivo, arena y hielo:** el dibujo de lo suyo, como hileras, terrazas, ondas o vetas.
- **Con nieve:** la cara en sombra de una loma no baja de 0,33; más oscura, la nieve no cuaja y sale a rayas.

#### Casas

Las casas forman parte de la ladera; no son un recorte puesto encima.

- **Sin contorno.** La forma sale de una pared a la luz, otra en sombra y un tejado liso, más oscuro que las dos y con la cumbrera clara.
- **A dos aguas:** a la izquierda, la pared larga bajo el faldón entero; a la derecha, el hastial en sombra. **De azotea:** un cubo a dos caras y otro menor encima.
- **Asentadas** (`settle`): el terreno les tapa el pie a trozos, echan sombra a la derecha y les crece alguna mata en las esquinas, salvo en el desierto y en el hielo. Los palafitos van sobre pilotes, sin asentar.
- **Nada flota:** cada casa baja hasta pisar el punto más bajo de su trozo de ladera (`houseBase`). El humo, las bombillas y los faroles usan esa misma altura. Lo vigila `town_test`.
- **Muralla de la ciudadela** (`_rampart`, petición del usuario, 2-1-2027): a la derecha del pueblo, por debajo de las casas y sin tapar ninguna. Tramos llanos y desiguales, cortados donde la ladera sube, y torreones que se apagan en trama hacia la derecha. **Se funde con la ladera** (`_rootOf`): la roca, la hierba o la arena le tapan el pie a trozos, nunca en línea recta, con una sombra de apoyo y matas junto a los torreones, salvo en lo seco. El material va con el paisaje: piedra almenada (cala, montaña, campo, viñedo, trópico y atlántico), empalizada de troncos (norte, bosque y selva), barro (desierto, sabana y estepa), sillares grandes (altiplano) y muro con tejadillo (arrozales).
- **Pocas:** cinco como mucho por pueblo. Por bancal, una delante y, como mucho, otra más pequeña detrás.
- **Con sentido:** en la montaña, el campo y el viñedo no hay azoteas.
- **Los edificios grandes, igual que las casas:** ciudad, canales, bodega y torre del desierto. Sin contorno, cara clara a la izquierda, costado en sombra y las mismas ventanas y puertas. Entre dos seguidos, el costado oscuro de uno separa la cara clara del otro.
- **El costado no puede tener el tono de lo que hay detrás:** contra el cielo o la arena clara, hacia 0,46.
- **Ciudad:** delante, las encaladas con tejado; detrás, las altas de color; al fondo, torres casi del tono del cielo y con pocas ventanas. Las cúpulas son del tono de los tejados.
- **Canales:** frontón escalonado con el remate claro y el tejado asomando por detrás. Se alternan encaladas y de color.

#### Cala y sus cosas

- El gato es una silueta lisa y oscura, con un filo de luz del lado del sol o de la luna. Ojos de un solo bloque, sin pupila. Nunca claro ni con trama por dentro.
- Lo que lleva o tiene al lado sí tiene volumen en trama, y va con borde oscuro. Un objeto como mucho por estado.
- **Gorros:** en celdas enteras de la escena, sin puntos finos. El de Navidad, pequeño, sencillo y calado hasta la frente.
- **Bufanda:** más estrecha que el cuello, sin dejar hueco, y siempre por delante de la pata que se levanta.
- **Muñeco de nieve:** nace con su forma, a dos tercios de su tamaño, y asoma de la roca. Más pequeño no se reconoce.
- **Mariposa** (28-12-2026): en celdas enteras, 7×4 más el borde: un ala clara, otra un tono más oscura y el cuerpo oscuro, sin manchas ni antenas. Se posa en la punta de la oreja derecha, porque entre las dos se confunde con ellas; con el gorro de Navidad, en el pompón. Donde Cala mide menos lleva un dibujo más simple, de 5×3.
- **Luciérnaga:** en puntos de media celda. Las dos se van cuando el gato se mueve o levanta la zarpa.

**El borde contra el cielo se ve entero** (26-12-2026). Lo lejano va liso y a medio tono (0,5); la nieve, a 0,9. Con el mismo tono que el cielo, la forma se deshace en puntos. Y nada de lindes rectas que lleguen al agua: con su reflejo cierran una figura rara.

#### Formatos pequeños

Con una escala (`ToneBuffer.unit`) por debajo de 0,6, como en los widgets pequeños, no se encoge el dibujo: se simplifica.

- Casas: tejado, dos caras y un hueco (`_tinyHouse`), sin matas ni sombra. En la cala, una por bancal.
- Roca: bloques casi el doble de grandes.
- Cala: dibujo propio de 14×15 celdas (`_tinyCat`), con las patas metidas en la roca y la cola unida al cuerpo; encogido, parecía flotar. De noche, un filo de luna y los dos ojos.
- Trama solo en mitad de cada cambio de tono (`settle`): el resto queda liso. De noche no se aplica, porque los tonos están muy juntos y los edificios se fundían con el cielo; y las torres de la ciudad van entonces más oscuras que él. También en el fondo del widget de Cala, para que todos tengan el mismo acabado.
- En lo pequeño, tonos cercanos a los puros (0,25, 0,5, 0,75 y 1): la trama se come una pared de siete píxeles.

#### Reglas para todo

1. **Cinco tonos y trama ordenada.** Todo el volumen sale de la trama; ningún color fuera de la paleta. La única excepción son las motas verdes del polen. A los iconos no se les añade trama por ahora.
2. **El primer plano es una silueta oscura y lisa** que se funde con el panel: hierba, roca y gato, también cuando nieva. Solo llevan luz sus complementos (gorro, bufanda, paraguas), los adornos de las fiestas y un filo fino en el gato.
3. **Lo más claro se reserva** para el sol o la luna, su reflejo, las casas, el barco y la nieve de los montes.
4. **Tres planos que se separan por el tono:** lejos, casi el del cielo; en medio, con detalle; cerca, oscuro.
5. **Con mal tiempo baja el contraste** y lo lejano se intuye, pero no desaparece ni resalta.
6. **Sin rectas de regla ni formas sueltas.** Las aristas son irregulares y todo se apoya en algo.
7. **Cada retoque se compara con la versión publicada en todas las escenas,** y solo puede cambiar lo previsto. Se mira también en los widgets, en la esfera y con nieve, noche y mal tiempo.

#### Probado y descartado

Para no volver a ello sin que lo pida el usuario:

| Qué | Por qué no |
|---|---|
| Casas o edificios con contorno negro, o más grandes para que se vean | Parecían un pegote con bordes duros |
| Casas tan fundidas con el terreno que pierden la forma | No se reconocían |
| Fachadas con ventanas en rejilla apretada | No se leía el edificio y no iba con las casas |
| Laderas en surcos paralelos | Parecían rayas de cebra |
| Ruido por píxel en suelos y roca | Se ve borroso |
| Gorro de Navidad en cono con ala, o en puntos finos | Parecía un tejado, y no encajaba con el gato |
| Gatos claros para los días flojo y mal del diario | Al usuario no le gustaron: siempre oscuros |
| Reflejo ancho y blanco del sol en el agua | Demasiado: son unos pocos destellos |
| Mariposa en puntos finos, con manchas y antenas | Parecía de otro dibujo |
| Muchos detalles en las animaciones del gato | Se pidió simplificar |

### 7.2 Paletas

De oscuro a claro. El color 0 es también el fondo de la app; el 4, el texto principal.

| Paleta | 0 | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| Noche | `#0b1026` | `#1b2350` | `#33427d` | `#7d90c0` | `#f6f0cf` |
| Amanecer | `#2a1f3d` | `#7a3556` | `#cf5d5a` | `#f4a26b` | `#ffe8bd` |
| Día | `#12324a` | `#1f6f9c` | `#4fa9c4` | `#a9dcd6` | `#fff7dd` |
| Atardecer | `#231942` | `#5e3370` | `#b8476f` | `#f08a5d` | `#ffe2a8` |
| Cubierto | `#1e2a34` | `#455868` | `#758995` | `#b5c1c7` | `#f5f2e8` |
| Lluvia | `#101d2a` | `#263f58` | `#496a87` | `#8ea8b8` | `#e9f0ee` |
| Nieve | `#26324a` | `#4c6084` | `#869fbb` | `#c6d6e2` | `#ffffff` |
| Niebla | `#30383e` | `#5b656b` | `#8c9599` | `#bfc4c4` | `#f3f1ea` |
| Tormenta | `#101317` | `#2a2f36` | `#4c535c` | `#868e97` | `#fff1b8` |

**Mezcla**, con `h` hora, `sr` amanecer, `ss` anochecer y `S` = smoothstep:

```
noche   = 1 - S(sr-1, sr+0.6, h) * (1 - S(ss-0.6, ss+1, h))
sale    = exp(-(h-sr-0.3)² / 1.3)
pone    = exp(-(h-ss+0.3)² / 1.3)
dorada  = max(sale, pone)
paleta  = mezcla(Día, Noche, noche)
paleta  = mezcla(paleta, mezcla(Amanecer, Atardecer, pone / (sale+pone)), dorada * 0.95)
por cada tiempo activo:
  paleta = mezcla(paleta, mezcla(PaletaTiempo, Noche, noche * azul), intensidad * peso)
```

Las diferencias de hora van por el camino corto, también a medianoche.

**Pantalla LCD** (`lib/scene/lcd.dart`): al final, cada color pasa al tono que le toca por su claridad (`0,299·R + 0,587·G + 0,114·B`): `#10150f`, `#3f4834`, `#737d5d`, `#a7b18a` y `#d8e0bc`, con los intermedios. Para que no quede lavada, cada paleta se estira antes casi de punta a punta. También las motas de polen. Las caras del diario llevan cinco tonos propios, para que se distingan.

| Tiempo | Peso | Azul de noche |
|---|---|---|
| Cubierto | 0,75 | 0,7 |
| Lluvia | 0,88 | 0,6 |
| Nieve | 0,80 | 0,6 |
| Niebla | 0,85 | 0,5 |
| Tormenta | 0,96 | 0,25: sigue gris |

### 7.3 Suavizado

Nada salta. En cada imagen, la hora, el amanecer y el anochecer avanzan un 16 % hacia su valor nuevo; nubes, lluvia, nieve, niebla, tormenta y viento, un 7 %. De las 23 a las 0 la hora va por el camino corto. Lo comprueba `test/transition_test.dart`.

| Cielo | Nubes mínimas | Lluvia | Nieve | Niebla | Tormenta |
|---|---|---|---|---|---|
| `rain` | 0,85 | 0,75 | 0 | 0 | 0 |
| `storm` | 0,85 | 1 | 0 | 0 | 1 |
| `snow` | 0,85 | 0 | 1 | 0 | 0 |
| `fog` | dato real | 0 | 0 | 1 | 0 |
| resto | dato real | 0 | 0 | 0 | 0 |

### 7.4 Capas, en orden de dibujo

**Desde el 24-12-2026, a petición del usuario**, la tierra, las casas y las nubes de la cala están quietas y se mueven el mar, las gaviotas, el gato, el velero, la luz del faro, los juncos con viento y lo que cae del cielo. El detalle está en E5 a E7 de `FUNCIONES.md`, que prevalecen sobre la lista de abajo.

**Paisajes (1.12.0):** la lista describe la cala. En los demás cambian los montes (4), la tierra (9 a 11) y el primer plano (13); el resto es común, salvo la luz del faro, que solo está en la cala. Detalle en F22 de `FUNCIONES.md`.

**Viento (1.12.0):** todo lo que mueve va hacia donde sopla de verdad, como en un mapa con el norte arriba: del oeste, a la derecha; del este, a la izquierda; del norte o del sur, sin inclinarse apenas. Sin dato, a la izquierda. En los demás paisajes también mueve árboles e hierba; en la cala, los árboles siguen quietos. Detalle en E13 de `FUNCIONES.md`.

1. Cielo: degradado con ruido, más marcado con nubes.
2. Estrellas: solo de noche y con menos del 80 % de nubes.
3. Sol o luna: recorre un arco entre amanecer y anochecer, o al revés de noche.
4. Montes lejanos.
5. Nubes: hasta 9, quietas.
6. Rayo: solo en tormenta, uno cada 7 s aproximadamente, sin destello de pantalla.
7. Mar con ruido en movimiento. El reflejo del astro son unos pocos destellos horizontales bajo él, más claros que el agua sin llegar a blanco, que se pierden a media agua. Los de la luna brillan más, según su fase, y llegan más cerca (a petición del usuario, 24-12-2026).
8. Velero que se mece.
9. Acantilado con espuma en la base.
10. Pueblo en tres bancales con roca a la vista entre ellos, ermita y cipreses. En los formatos pequeños hay una casa por bancal y la luna sale a la izquierda del pueblo, sin taparse. Las casas miran al mar, no a la roca, y llevan puerta y ventana; cómo se dibujan, en 7.1 bis. La nieve es fina a lo lejos y no cuaja al nivel del mar. Ventanas encendidas de noche y con tormenta.
11. Faro. Luz y haz giratorio de noche, con niebla o con lluvia.
12. Niebla.
13. Primer plano en tres planos: el agua se oscurece en trama al llegar a la orilla, detrás hay una mata de hierba a media luz y delante el suelo en tono 0, con hierba, juncos y el gato que mueve la cola. De noche se le ven los ojos.
14. Lluvia con salpicaduras, o nieve que cuaja en el acantilado. El viento inclina ambas.
15. Temperatura: números de trazo redondo de hasta el 19 % del ancho, con contorno en tono 0. Al cambiar, ruedan como un contador.

Medidas y formas: `lib/scene/painters/`. Iconos de 9×9: constante `BM` del prototipo. El ruido usa semilla fija para que el paisaje sea siempre igual.

### 7.5 En Flutter

**Empezar así:** búferes `Float32List` y `Uint32List` reutilizados, `ui.decodeImageFromPixels` y un `CustomPainter` que pinta con `drawImageRect` y `FilterQuality.none`.

- Vigilar el orden de bytes entre `PixelFormat.rgba8888` y `Uint32List`.
- Llamar a `dispose()` en cada `ui.Image` sustituida; si no, la memoria crece sin parar.
- No pedir otra imagen hasta que termine la anterior.
- `RepaintBoundary` alrededor de la escena.
- Guardar en caché lo que no se mueve (perfil del acantilado, montes, primer plano).
- Parar el `Ticker` con la app en segundo plano o la escena fuera de la vista.

**Solo si no se cumple el rendimiento:** pasar la trama y la paleta a un `FragmentProgram`, con los tonos como textura. Si aún no basta, calcular en un isolate.

### 7.6 Rendimiento exigido

Medido en modo profile y en un móvil Android de gama media:

- Cálculo de una imagen: menos de 12 ms en el peor caso (tormenta de noche).
- Sin tirones al arrastrar las horas ni al desplazar la pantalla.
- Memoria estable tras 10 minutos abierta.

## 8. Accesibilidad

- Con «quitar animaciones» del sistema: escena fija que solo se redibuja al cambiar hora, día o datos, y sin «Ver el día».
- Barras como control deslizante para TalkBack: «16 horas, 18 grados, lluvia».
- La temperatura pixelada lleva texto equivalente; la escena tiene una descripción breve, distinta en cada paisaje.
- Zonas táctiles de al menos 48 dp.
- Textos legibles con letra del sistema al 200 %, sin cortes ni palabras partidas entre dos líneas. Las filas de botones del fondo de pantalla van de margen a margen.
- Contraste mínimo 4,5:1 en todas las paletas mezcladas. Revisar el color 3 sobre el 0 de noche y con tormenta.

## 9. Pruebas

**Unitarias**
- Lectura de respuestas reales guardadas de los dos servicios, con campos nulos.
- Tablas de códigos y símbolos.
- Interpolación de MET Norway y límite entre 1 y 6 horas.
- Días de 23 y 25 horas (Madrid, marzo y octubre) y ciudad con otra fecha que el móvil.
- Amanecer y anochecer: Madrid en diciembre con error menor de 5 minutos, y Tromsø sin fallar.
- Repositorio: principal correcto, 429, tiempo agotado, ambos caídos con caché y sin ella.

**De interfaz**
- Todos los estados de 2.4.
- Arrastre, «Ver el día», «Ahora» y cambio de día.
- Escena: formatos, transiciones sin saltos y qué se mueve (`composition_test` y `transition_test`).

**Manuales en móvil**
- Modo avión, permiso denegado, denegado para siempre y ubicación apagada.
- Versión **release** con conexión real.

## 10. Fases

**Superado:** el calendario y el estado están en `HOJA_DE_RUTA.md`. Se conserva como origen.

| Fase | Resultado | Terminada cuando |
|---|---|---|
| 1. Base | Proyecto, modelos, servicios, caché y repositorio | Pasan las pruebas de datos y se ve la temperatura real en texto simple |
| 2. Escena | Motor, paletas y las 15 capas | Coincide a la vista con el prototipo y cumple 7.6 |
| 3. Pantalla | Barras, datos, días y colores vivos | Todo 2.1 funciona con datos reales |
| 4. Ciudad y ubicación | Primer arranque, búsqueda y permisos | Funcionan todos los casos de la sección 6 |
| 5. Cierre Android | Errores, accesibilidad, icono y arranque | Versión release instalada y probada con y sin red |
| 5b. Publicación | Ficha, privacidad y prueba cerrada | Acceso a producción concedido |
| 6. Después | iOS | Se define aparte |

Hacer una prueba corta del motor (cielo, mar y trama) antes de completar la fase 1: es el mayor riesgo técnico.

## 11. Ingresos y publicación

Consultado el 23-12-2026. Volver a comprobarlo antes de publicar.

**Decidido el 23-12-2026:** app gratis con propinas voluntarias y Open-Meteo como servicio principal.

- Una app publicada como gratis no puede pasar después a ser de pago; habría que crear otra con otro identificador.
- Descartado cobrar 0,99 €: es uso comercial y obligaría a pagar Open-Meteo o a usar MET Norway, además de cambiar el buscador de ciudades.
- Descartado AccuWeather: sin plan gratuito permanente y con una clave que exigiría servidor propio.
- El usuario confirma el 26-12-2026 que el servicio del tiempo le ha dado permiso para recibir propinas voluntarias.

### Un café para Cala

Pedido por el usuario el 26-12-2026. Sustituye al plan de cobrar con Google Play Billing (tres productos de 0,99 a 4,99 €).

- Una taza pequeña y animada, con Cala dentro, y «Un café para Cala». Solo está al final de la pantalla principal, a la derecha de la versión y la firma: ni menú, ni aviso, ni ventana.
- Abre la página de PayPal del autor en el navegador, y cada cual da lo que quiera. La app no cobra, ni sabe si se ha dado algo.
- No desbloquea nada: Cala es igual para todos. Texto sin la palabra «donación», que en Google Play se asocia a entidades con exención fiscal.
- En las dos versiones. Google trata como pago entre particulares la propina que va entera al autor y no da contenido a cambio, y no exige su sistema de cobro. **Límite:** esa norma no nombra PayPal y la última palabra es de Google; si la rechazara, se quita de la versión de Play. En la ficha de la tienda no se menciona.
- En GitHub, el README lo explica en los dos idiomas.
- El código queda aislado en `lib/support/`, para poder quitarlo.

### Google Play

- Una cuenta personal creada después del 13-11-2023 necesita una prueba cerrada con 12 personas durante 14 días seguidos antes de publicar.
- Consultar con una gestoría cómo declarar los ingresos.

Fuentes: https://support.google.com/googleplay/android-developer/answer/9858738 · https://support.google.com/googleplay/android-developer/answer/112622 · https://support.google.com/googleplay/android-developer/answer/6334373 · https://support.google.com/googleplay/android-developer/answer/14151465

### Decisiones pendientes

Están en `HOJA_DE_RUTA.md`, apartado 2.

## 12. Qué está comprobado en el prototipo

- **Comprobado:** la escena en sus 7 cielos; el cambio de servicio, la búsqueda y la ubicación con respuestas simuladas; y que MET Norway y la búsqueda de ciudades responden de verdad al abrir sus direcciones.
- **Sin comprobar:** el prototipo completo con datos reales en un móvil. La previsión de Open-Meteo devolvió «límite diario agotado» durante las pruebas.

## 13. Primeros pasos en VS Code

**Superado:** el proyecto ya existe. Compilar, probar y publicar está en `DESARROLLO.md`.

```bash
flutter create --org com.tudominio --platforms android,ios cala
cd cala
mkdir -p docs/prototipo
# copiar aquí ESPECIFICACIONES.md (en docs/) y cala.html (en docs/prototipo/)
flutter pub add flutter_riverpod http geolocator shared_preferences path_provider timezone flutter_timezone intl in_app_purchase
flutter run
```

Texto para empezar con un asistente de código:

> Lee `docs/ESPECIFICACIONES.md` y `docs/prototipo/cala.html`. Haz primero la prueba corta del motor de la escena (sección 7: cielo, mar y trama) y enséñame el resultado antes de seguir con la fase 1.
