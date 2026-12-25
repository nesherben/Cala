"""Sube Cala a un canal de Google Play.

  python tool/play.py status
  python tool/play.py upload <aab> --track alpha --name "1.13.3 (29)" [--send]

Sin --send queda en borrador. Con --send, Google la revisa y la publica en ese canal.
La subida también pone en la ficha el icono de docs/tienda, si ha cambiado.

La clave de la cuenta de servicio va fuera del repositorio, en ~/cala-play-api.json
(o en la ruta de CALA_PLAY_KEY).
"""

import argparse
import hashlib
import os
import sys

from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

PACKAGE = "io.github.nesherben.cala"
SCOPES = ["https://www.googleapis.com/auth/androidpublisher"]
ICON = os.path.join(os.path.dirname(__file__), "..", "docs", "tienda", "icono_512.png")
NOTES = {
    "es-ES": "Nuevo: guarda una copia de tu diario en tu Google Drive y recupérala si cambias de "
    "móvil. Está en el diario y en «Ajustes». Además, el faro del icono está bien centrado.",
    "en-US": "New: back up your diary to your own Google Drive and get it back when you change "
    "phones. Find it in the diary and in Settings. The lighthouse in the icon is also properly "
    "centred.",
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


def update_icon(edits, edit):
    """Pone en la ficha el icono del repositorio, en los idiomas que ya tienen uno, si ha cambiado."""
    with open(ICON, "rb") as file:
        sha = hashlib.sha256(file.read()).hexdigest()
    for language in NOTES:
        where = dict(packageName=PACKAGE, editId=edit, language=language, imageType="icon")
        now = edits.images().list(**where).execute().get("images", [])
        if not now or now[0].get("sha256") == sha:
            print("Icono de la ficha", language, "igual" if now else "sin poner")
            continue
        edits.images().deleteall(**where).execute()
        edits.images().upload(**where, media_body=MediaFileUpload(ICON, mimetype="image/png")).execute()
        print("Icono de la ficha", language, "cambiado")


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
        edits.tracks().update(
            packageName=PACKAGE,
            editId=edit,
            track=args.track,
            body={"track": args.track, "releases": [release]},
        ).execute()
        update_icon(edits, edit)
        edits.commit(packageName=PACKAGE, editId=edit).execute()
        done = True
        print("Enviado a revisión en" if args.send else "Guardado en borrador en", args.track)
    finally:
        if not done:
            edits.delete(packageName=PACKAGE, editId=edit).execute()


if __name__ == "__main__":
    main()
