#!/bin/bash
# Prüft im fertigen Archiv die Datenschutz-Manifeste von App, Widget und (falls enthalten) Watch-App gegen den
# Quellstand (#336). Verglichen wird der Inhalt, nicht die Bytes: Xcode darf die Dateien ins Binärformat umwandeln.
# Aufruf: ./Scripts/pruefe-datenschutz-archiv.sh <pfad.xcarchive>   (Exit 0 = alle vorhanden und gleich)
set -euo pipefail
[ $# -eq 1 ] || { echo "Aufruf: $0 <pfad.xcarchive>" >&2; exit 2; }
APP="$1/Products/Applications/Lean Health Timer.app"
QUELLE="$(dirname "$0")/.."
NAME="PrivacyInfo.xcprivacy"
FEHLER=0

vergleiche() { # vergleiche <ziel> <quellordner> <bündel im archiv>
  if python3 -I - "$QUELLE/$2/$NAME" "$3/$NAME" <<'PY'
import plistlib, sys
try:
    soll, ist = (plistlib.dumps(plistlib.load(open(p, "rb"))) for p in sys.argv[1:])
except Exception as e:
    sys.exit(f"  nicht lesbar: {e}")
sys.exit(0 if soll == ist else "  Inhalt weicht vom Quellstand ab")
PY
  then echo "Datenschutz-Manifest $1: wie im Quellstand"
  else echo "FEHLER: Datenschutz-Manifest $1 fehlt oder ist anders ($3/$NAME)" >&2; FEHLER=1; fi
}

vergleiche "App" "Meditationstimer iOS" "$APP"
vergleiche "Widget" "MeditationstimerWidget" "$APP/PlugIns/MeditationstimerWidgetExtension.appex"
WATCH=nein
for w in "$APP"/Watch/*.app; do
  [ -d "$w" ] || continue
  WATCH=ja
  vergleiche "Watch-App" "Meditationstimer Watch App" "$w"
done
echo "Watch-App enthalten: $WATCH"
exit "$FEHLER"
