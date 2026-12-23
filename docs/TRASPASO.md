# Traspaso a otro chat (23-12-2026)

Punto exacto en el que se quedó el trabajo. Leer antes `CLAUDE.md`, `docs/CARACTERISTICAS.md` y `docs/HOJA_DE_RUTA.md`. Borrar este archivo cuando ya no haga falta.

## Estado
- **Fase 1 (motor):** hecha y vista en el emulador. El usuario aún no ha dado su visto bueno expreso.
- **Siguiente:** fase 2 (datos) y fase 3 (escena completa).
- **Git:** repositorio creado, sin ningún commit. El usuario no ha pedido confirmar nada.
- `lib/ui/home/engine_trial_screen.dart` es provisional: se borra en la fase 4.

## Pendiente de respuesta del usuario
1. Visto bueno a la fase 1.
2. Widget: ¿usa solo la previsión guardada (propuesta) o se actualiza cada pocas horas con la app cerrada?
3. Correo de contacto para MET Norway. Hasta tenerlo, el respaldo se programa pero queda apagado.
4. Nombre definitivo e identificador, antes del 28-12. Ahora es `io.github.nesherben.cala`; queda fijo con la primera subida a Play.
5. Fondos según la ubicación: los definirá más adelante.

## Lo que ha pedido el usuario
- Terminar y subir a la prueba cerrada antes del 7-1-2027. «Publicar» significa eso, no producción.
- Definir bien antes de programar.
- Servicios de mapas y tiempo gratuitos. Lo que necesite cuentas o datos suyos se deja aparte y se avanza con la interfaz y las funciones.
- Widget de inicio: mínimo 2 celdas de ancho × 1 de alto, adaptable a la cuadrícula.

## Sin comprobar
- Rendimiento en un móvil real de gama media.
- Memoria tras 10 minutos abierta. En un minuto pasó de 86 a 93 MB, sin señales claras de fuga.
- Lectura de datos reales: todavía no hay código de red, ni permiso `INTERNET` en el manifiesto principal.

## Idea para el widget, sin probar
Al recibir datos, la app dibuja con `SceneEngine` una imagen por hora y la guarda. El widget nativo solo elige la de la hora actual y pone los textos, sin arrancar Flutter. Hay que probar antes cómo adaptar la imagen a cada tamaño.

## Cómo probar
- SDK de Android: `C:\Users\nestor\AppData\Local\Android\Sdk` (`adb` no está en el PATH).
- Emulador: `emulator -avd keepinv_phone -no-snapshot`. Para tableta, `keepinv_tablet`. Usar emuladores y no el móvil físico.
- Medir el motor: `flutter build apk --profile --target-platform android-x64,android-arm64`, instalar y buscar `[motor]` en `adb logcat`.
- `uiautomator dump` falla mientras la escena se anima: usar capturas y toques por coordenadas.
