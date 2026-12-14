#!/usr/bin/env bash
# Sammelaufruf der Release-Shelltests (#229 AC-52, Runde 8): fährt jedes Tests/release/test-*.sh einzeln (stdin aus
# /dev/null, eigener Prozess), meldet je Skript eine Zeile „ok <name> (Exit 0)“ bzw. „FAIL <name> (Exit n)“, am Ende eine
# Zusammenfassung und „Executed N tests, with M failures“ (N = Zahl der gefahrenen Skripte, M = rote Skripte).
# Exit 0 nur, wenn alle grün sind; sonst 1. Keine Skripte gefunden = rot.
#
# Ausgaben der Skripte: je Skript in $ALLE_LOGS/<name>.txt (Vorgabe: eigener Ordner unter $TMPDIR, wird genannt).
# ALLE_AUSSCHLUSS: durch Leerzeichen getrennte Skriptnamen, die nicht gefahren werden — nur für Gegenproben; jeder
# Ausschluss steht als „übersprungen <name>“ in der Ausgabe und zählt nicht in N.
# Die Skripte sind leicht: xcodebuild und simctl kommen nur als Attrappen vor, Sperren nur als eigene Prüf-Dateien
# (test-281-sperren.sh); der Sammelaufruf braucht daher Scripts/mit-sperren.sh nicht.
# Aufruf: ./Tests/release/alle.sh   (Exit 0 = alle grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
LOGS="${ALLE_LOGS:-$(mktemp -d "${TMPDIR:-/tmp}/release-alle.XXXXXX")}"
mkdir -p "$LOGS" || exit 1
AUSSCHLUSS=" ${ALLE_AUSSCHLUSS:-} "

n=0; m=0; rote=""
for skript in Tests/release/test-*.sh; do
  [ -f "$skript" ] || continue
  name="$(basename "$skript")"
  case "$AUSSCHLUSS" in *" $name "*) echo "übersprungen $name (ALLE_AUSSCHLUSS)"; continue ;; esac
  n=$((n + 1))
  bash "$skript" </dev/null >"$LOGS/${name%.sh}.txt" 2>&1
  code=$?
  if [ "$code" -eq 0 ]; then
    echo "ok   $name (Exit 0)"
  else
    echo "FAIL $name (Exit $code)"
    m=$((m + 1)); rote="$rote $name"
  fi
done

echo "---"
echo "Ausgaben je Skript: $LOGS"
if [ "$n" -eq 0 ]; then
  echo "Keine Skripte gefunden (Tests/release/test-*.sh)"
  echo "Executed 0 tests, with 1 failures"
  exit 1
fi
if [ "$m" -eq 0 ]; then echo "Alle $n Skripte grün"; else echo "$m von $n Skripten rot:$rote"; fi
echo "Executed $n tests, with $m failures"
[ "$m" -eq 0 ]
