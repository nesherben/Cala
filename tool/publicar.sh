#!/usr/bin/env bash
# Publica la versión de pubspec.yaml en GitHub y en Google Play a la vez.
#
#   bash tool/publicar.sh <notas.md> [Cala-reloj-<versión>.apk]
#
# Antes: subir la versión en pubspec.yaml, poner las notas de Play en NOTES (tool/play.py),
# pasar las pruebas y guardar los cambios. Las notas de GitHub van en <notas.md>.
set -euo pipefail
# Con esta variable puesta (la usa adb), gh no encuentra las rutas de /tmp.
unset MSYS_NO_PATHCONV
cd "$(dirname "$0")/.."

notes=${1:?Falta el archivo con las notas de GitHub}
watch=${2:-}
[ -z "$watch" ] || [ -s "$watch" ] || { echo "No está $watch"; exit 1; }
[ -s "$notes" ] || { echo "No hay notas en $notes"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "Hay cambios sin guardar"; exit 1; }
full=$(sed -n 's/^version: *//p' pubspec.yaml | tr -d '\r')
name=${full%+*} code=${full#*+} python=${PYTHON:-$LOCALAPPDATA/Python/bin/python.exe}
# Si falla aquí, no se ha publicado nada todavía.
"$python" tool/play.py status
! gh release view "v$name" >/dev/null 2>&1 || { echo "v$name ya está en GitHub"; exit 1; }

# El correo que pide MET Norway. Va dentro de la app: solo con el visto bueno del usuario.
contact=${MET_CONTACT:-}
[ -n "$contact" ] || echo "AVISO: sin MET_CONTACT, esta versión sale sin servicio de respaldo"

out=$(mktemp -d)
apk=build/app/outputs/flutter-apk/app-github-release.apk
aab=build/app/outputs/bundle/playRelease/app-play-release.aab

# Una detrás de otra: comparten la carpeta build.
flutter build apk --release --flavor github --dart-define=MET_CONTACT="$contact"
cp "$apk" "$out/Cala-$name.apk"
flutter build apk --release --flavor github --target-platform android-arm64 --dart-define=MET_CONTACT="$contact"
cp "$apk" "$out/Cala-$name-arm64.apk"
flutter build appbundle --release --flavor play --dart-define=MET_CONTACT="$contact"

# La esfera va aparte: la que se dé o, si no, la de la última publicación.
if [ -n "$watch" ]; then
  cp "$watch" "$out/"
else
  gh release download --pattern 'Cala-reloj-*.apk' --dir "$out"
fi

git push origin HEAD
# Primero Play: si lo rechaza, GitHub no se queda por delante.
"$python" tool/play.py upload "$aab" --track alpha --name "$name ($code)" --send
gh release create "v$name" "$out"/*.apk --title "Cala $name" --notes-file "$notes"
"$python" tool/play.py status
