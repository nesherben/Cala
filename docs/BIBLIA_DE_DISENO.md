# Cala: biblia de diseño

Reglas visuales para que cada cambio siga pareciendo parte de Cala.

## Qué manda

1. `CARACTERISTICAS.md` decide qué entra en la versión.
2. `HOJA_DE_RUTA.md` recoge las decisiones aprobadas y el orden de trabajo.
3. `ESPECIFICACIONES.md` concreta el comportamiento.
4. Para el dibujo de la escena manda el código de `lib/scene/`; el prototipo solo es una referencia de origen.

Si una idea visual contradice una regla aprobada, no se resuelve por intuición: se aclara antes de cambiar el dibujo.

## Lenguaje visual

- **Pixel art, no ilustración suavizada.** Cada forma se compone en la cuadrícula; los píxeles son cuadrados, iguales y nítidos. No interpolar, difuminar ni estirar por separado en horizontal y vertical.
- **Módulo constante.** Un píxel lógico se representa como un bloque cuadrado de 5×5 en el arte de referencia. En otros tamaños se conserva la misma cuadrícula y la proporción 1:1. Los puntos que determinan bloques visibles, sus anclajes y sus dimensiones son enteros: nunca colocar un píxel a media celda.
- **Siluetas sencillas.** Los adornos se reconocen por su contorno y unos pocos bloques de color, no por volumen realista, curvas suaves o muchos brillos. Reducir el detalle antes de reducir la legibilidad.
- **Paleta compartida.** La escena usa sus cinco tonos y la luz del sol o de la luna. No se introducen colores aislados ni sombras que contradigan esa luz.
- **Composición estable.** Cala, los paisajes y los adornos conservan sus posiciones relativas. Un detalle nuevo no debe tapar la cara, los objetos del tiempo ni elementos importantes de la escena.
- **Movimiento sin saltos.** Los adornos respetan el estado de la escena y sus transiciones; no aparecen ni desaparecen de golpe al cambiar la hora o el tiempo.

## Accesorios de Cala

- El accesorio se dibuja en la cuadrícula base de `ToneBuffer`, como el resto del gato. `details` es para elementos que deliberadamente necesitan un nivel más fino; no para dar bordes suaves a una pieza normal. En los motivos nuevos y sus retoques no se usan puntos a media celda: todos los anclajes y bloques visibles caen en enteros.
- Tiene que leerse pequeño, plano y de un vistazo, dejando visible la expresión del gato.
- El gorro de Navidad es la referencia de escala: dibujo de 13×8 celdas, ribete y pompón en bloques claros, cuerpo simple y colocado un poco más abajo. No se modela como tela real.
- El paraguas sigue mandando sobre los gorros. Los cambios de postura del gato deben mantener el accesorio sujeto a la cabeza, sin flotación ni saltos.

## Cambios en la escena

1. Comprobar primero si ya existe una forma o regla que resuelva el caso.
2. Dibujar sobre la cuadrícula compartida; mantener `scene` independiente de red y datos.
3. Respetar el orden de `SceneRandom`: ruido, estrellas, nubes y gotas.
4. Pasar `flutter test` y, en especial, las pruebas de composición y transición disponibles. Los cambios no deben alterar formatos ni introducir saltos.
5. Si cambia el dibujo, subir `_version` en `lib/data/widget_publisher.dart` y ejecutar `dart run tool/make_icon.dart`.
6. Revisar la escena en los tamaños donde aparece antes de darla por terminada.

La publicación sigue la aprobación de fase y los pasos de `DESARROLLO.md`; cambiar el dibujo no autoriza por sí solo a publicar una versión.
