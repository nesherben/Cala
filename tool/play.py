"""Sube Cala a un canal de Google Play.

  python tool/play.py status
  python tool/play.py upload <aab> --track alpha --name "1.13.3 (29)" [--send]

Sin --send queda en borrador. Con --send, Google la revisa y la publica en ese canal.

Solo versiones: la cuenta de servicio no tiene permiso para cambiar la ficha (icono y textos).

La clave de la cuenta de servicio va fuera del repositorio, en ~/cala-play-api.json
(o en la ruta de CALA_PLAY_KEY).
"""

import argparse
import os
import sys

from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

PACKAGE = "io.github.nesherben.cala"
SCOPES = ["https://www.googleapis.com/auth/androidpublisher"]
NOTES = {
    "es-ES": "Doce fechas nuevas, del Día del Libro a las Gemínidas, y adornos de fiesta mejor integrados.\n"
    "Seguir mi ubicación: si la enciendes, los widgets cambian solos de ciudad contigo. Viene apagada.\n"
    "Pantalla LCD: todo en un solo tono, para descansar la vista.\n"
    "Resumen del día y avisos de aire, sol fuerte y polen, con horario a elegir.\n"
    "Ajustes más ordenados y mariposa nueva.",
    "en-US": "Twelve new dates, from Book Day to the Geminids, and holiday decorations that blend in better.\n"
    "Follow my location: turn it on and widgets switch city with you. Off by default.\n"
    "LCD screen: everything in a single tone, to rest your eyes.\n"
    "Daily summary and alerts for air, strong sun and pollen, at the hours you choose.\n"
    "Tidier settings and a new butterfly.",
}


def service():
    key = os.environ.get("CALA_PLAY_KEY") or os.path.expanduser("~/cala-play-api.json")
    if not os.path.isfile(key):
        sys.exit(f"ERROR: no encuentro la clave de la cuenta de servicio: {key}")
    creds = service_account.Credentials.from_service_account_file(key, scopes=SCOPES)
    return build("androidpublisher", "v3", credentials=creds, cache_discovery=False)


def show(edits, edit):
    found = edits.tracks().list(packageName=PACKAGE, editId=edit).execute()
    for track in found.get("tracks", []):
        for r in track.get("releases", []):
            print(track["track"], r.get("name"), r.get("versionCodes"), r.get("status"))


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="cmd", required=True)
    sub.add_parser("status")
    up = sub.add_parser("upload")
    up.add_argument("aab")
    up.add_argument("--track", required=True)
    up.add_argument("--name", required=True)
    up.add_argument("--send", action="store_true")
    args = parser.parse_args()

    edits = service().edits()
    edit = edits.insert(packageName=PACKAGE, body={}).execute()["id"]
    done = False
    try:
        if args.cmd == "status":
            show(edits, edit)
            return
        media = MediaFileUpload(args.aab, mimetype="application/octet-stream", resumable=True)
        bundle = edits.bundles().upload(packageName=PACKAGE, editId=edit, media_body=media).execute()
        code = str(bundle["versionCode"])
        print("Subido versionCode", code)
        release = {
            "name": args.name,
            "versionCodes": [code],
            "status": "completed" if args.send else "draft",
            "releaseNotes": [{"language": k, "text": v} for k, v in NOTES.items()],
        }
        releases = [release]
        if not args.send:
            # Un borrador no quita la versión que ya tienen los probadores.
            track = edits.tracks().get(packageName=PACKAGE, editId=edit, track=args.track).execute()
            releases += [r for r in track.get("releases", []) if r["status"] == "completed"]
        edits.tracks().update(
            packageName=PACKAGE,
            editId=edit,
            track=args.track,
            body={"track": args.track, "releases": releases},
        ).execute()
        edits.commit(packageName=PACKAGE, editId=edit).execute()
        done = True
        print("Enviado a revisión en" if args.send else "Guardado en borrador en", args.track)
    finally:
        if not done:
            edits.delete(packageName=PACKAGE, editId=edit).execute()


if __name__ == "__main__":
    main()
