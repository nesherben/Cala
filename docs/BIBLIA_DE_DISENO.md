# Cala: biblia de diseño

Reglas visuales para que cada cambio siga pareciendo parte de Cala. Aquí van los principios; cómo se dibuja cada cosa (piezas comunes, suelos, casas, tamaños pequeños y lo ya descartado) está en `ESPECIFICACIONES.md`, apartado 7.1 bis.

Puesta al día: 27-12-2026, con la versión 1.20.0.

## Qué manda

1. `CARACTERISTICAS.md` decide qué entra en la versión.
2. `HOJA_DE_RUTA.md` recoge las decisiones aprobadas y el orden de trabajo.
3. `ESPECIFICACIONES.md` concreta el comportamiento.
4. Para el dibujo de la escena manda el código de `lib/scene/`; el prototipo solo es una referencia de origen.

Si una idea visual contradice una regla aprobada, no se resuelve por intuición: se aclara antes de cambiar el dibujo.

## Los cinco pasos

Todo se dibuja así y en este orden, sea un monte, una casa o un objeto:

1. **Silueta** que se reconoce en negro liso.
2. **Dos caras:** a la izquierda, la de la luz; a la derecha, la de sombra.
3. **Filo** claro en la cresta. Oscuro donde toca con lo de detrás, menos en los edificios: ahí separa la luz.
4. **Un detalle** por material, que siga su forma. Nada de ruido suelto.
5. **Apoyo:** nada flota.

## Lenguaje visual

- **Pixel art, no ilustración suavizada.** Cada forma se compone en la cuadrícula; los píxeles son cuadrados, iguales y nítidos. No interpolar, difuminar ni estirar por separado en horizontal y vertical.
- **Módulo constante.** Un píxel lógico se representa como un bloque cuadrado de 5×5 en el arte de referencia. En otros tamaños se conserva la misma cuadrícula y la proporción 1:1. Los puntos que determinan bloques visibles, sus anclajes y sus dimensiones son enteros: nunca colocar un píxel a media celda.
- **Siluetas sencillas.** Los adornos se reconocen por su contorno y unos pocos bloques de color, no por volumen realista, curvas suaves o muchos brillos. Sencillo no es plano: los objetos llevan luz y sombra en trama. Reducir el detalle antes de reducir la legibilidad.
- **Integrado, no pegado** (petición del usuario, 28-12-2026). Un adorno es decoración de la escena, no una pegatina: sin contorno negro completo, solo un borde a media tinta; sin blanco puro de día; con la luz apagándose hacia fuera, y con el pie metido en la hierba o apoyado en algo. Tiene que reconocerse, pero nunca destacar más que Cala o el tiempo.
- **La sombra se funde.** En lo redondo (tazas, cojines, ovillos, cuencos) la luz pasa a la sombra en trama a lo ancho de toda la forma, pasando por los tonos intermedios: ni dos bloques cortados, ni una franja estrecha de puntos. El corte seco es solo para las aristas de verdad: una caja, una casa, una roca.
- **Paleta compartida.** La escena usa sus cinco tonos y la luz del sol o de la luna. No se introducen colores aislados (la única excepción son las motas verdes del polen, del tono de los demás con la pantalla LCD) ni sombras que contradigan esa luz.
- **Composición estable.** Cala, los paisajes y los adornos conservan sus posiciones relativas. Un detalle nuevo no debe tapar la cara, los objetos del tiempo ni elementos importantes de la escena.
- **Movimiento sin saltos.** Los adornos respetan el estado de la escena y sus transiciones; no aparecen ni desaparecen de golpe al cambiar la hora o el tiempo.

## Paisajes

- **Todos al mismo nivel.** Ningún paisaje se queda con menos relieve que los demás: roca en bloques, hierba en lomas o el dibujo de su cultivo, y nunca trama lisa.
- **Las casas forman parte de la ladera.** En los pueblos van sin contorno, con el pie tapado a trozos por el terreno. Si parece un recorte pegado, está mal.
- **Un solo lenguaje para todo lo construido.** Una torre, una bodega o una catedral se dibujan como las casas: cara clara, costado en sombra, tejado oscuro y pocas ventanas, sin contorno.
- **Pocas y claras.** Mejor cinco casas que se entienden que siete amontonadas.
- **En pequeño se simplifica, no se encoge.** Los widgets llevan un dibujo propio cuando el de la app quedaría en manchas.

## Accesorios de Cala

- Cala es una silueta lisa y oscura, con un filo de luz y ojos de un solo bloque. La trama es para lo que lleva, no para ella. Solo en la taza del café va clara, y ahí sí lleva sombra (petición del usuario, 26-12-2026).
- Cala es siempre el mismo gato: la silueta de la app manda. La de su widget (una vez y media mayor) y la de los widgets pequeños (14×15) la copian en celdas enteras, sin estirarla ni encogerla. Nada de mejillas redondas, ojos grandes ni contornos de luz: se probó y quedaba demasiado realista (petición del usuario, 26-12-2026).
- En su widget, los ojos de la app se le ven también de día.
- Lo que lleva al cuello va rodeado de gato por todas partes; si toca el borde, parece un hueco.
- El accesorio se dibuja en la cuadrícula base de `ToneBuffer`, como el resto del gato. `details` es para elementos que deliberadamente necesitan un nivel más fino, como la luciérnaga; no para dar bordes suaves a una pieza normal. En los motivos nuevos y sus retoques no se usan puntos a media celda: todos los anclajes y bloques visibles caen en enteros.
- Tiene que leerse pequeño, sencillo y de un vistazo, dejando visible la expresión del gato.
- El gorro de Navidad es la referencia de escala: dibujo de 13×7 celdas, ribete y pompón en bloques claros, cuerpo simple y calado hasta la frente. No se modela como tela real.
- El paraguas sigue mandando sobre los gorros. Los cambios de postura del gato deben mantener el accesorio sujeto a la cabeza, sin flotación ni saltos.
- La bufanda es más estrecha que el cuello, no deja hueco y queda por delante de la pata que se levanta.

## Cambios en la escena

1. Comprobar primero si ya existe una forma o regla que resuelva el caso.
2. Dibujar sobre la cuadrícula compartida; mantener `scene` independiente de red y datos.
3. Respetar el orden de `SceneRandom`: ruido, estrellas, nubes y gotas.
4. Pasar `flutter test` y, en especial, las pruebas de composición y transición disponibles. Los cambios no deben alterar formatos ni introducir saltos.
5. Si cambia el dibujo, subir `_version` en `lib/data/widget_publisher.dart` y ejecutar `dart run tool/make_icon.dart`.
6. Comparar con la versión publicada en todas las escenas: solo puede cambiar lo previsto.
7. Revisar la escena en los tamaños donde aparece (app, widgets, esfera y fondo), de día, de noche y con nieve, antes de darla por terminada.
8. Rehacer las imágenes del README y de la ficha donde se vea el cambio.

La publicación sigue la aprobación de fase y los pasos de `DESARROLLO.md`; cambiar el dibujo no autoriza por sí solo a publicar una versión.
