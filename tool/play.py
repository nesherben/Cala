"""Sube Cala a un canal de Google Play, siempre en borrador y sin enviar a revisión.

  python tool/play.py status
  python tool/play.py upload <aab> --track alpha --name "1.13.3 (29)"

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
    "es-ES": "Primera versión de Cala en Google Play: el tiempo de tu ciudad en un paisaje de "
    "píxeles, con diecisiete paisajes, cuatro widgets, diario y Cala, el gato.\n\n"
    "Gracias por probarla. Cuéntanos qué falla o qué echas en falta.",
    "en-US": "First version of Cala on Google Play: your city's weather in a pixel landscape, "
    "with seventeen landscapes, four widgets, a diary and Cala the cat.\n\n"
    "Thank you for testing. Tell us what goes wrong or what you miss.",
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
            "status": "draft",
            "releaseNotes": [{"language": k, "text": v} for k, v in NOTES.items()],
        }
        edits.tracks().update(
            packageName=PACKAGE,
            editId=edit,
            track=args.track,
            body={"track": args.track, "releases": [release]},
        ).execute()
        edits.commit(packageName=PACKAGE, editId=edit, changesNotSentForReview=True).execute()
        done = True
        print("Guardado en borrador en", args.track)
    finally:
        if not done:
            edits.delete(packageName=PACKAGE, editId=edit).execute()


if __name__ == "__main__":
    main()
