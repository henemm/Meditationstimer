#!/usr/bin/env bash
# Prüfskript für #363: Scripts/mit-sperren.sh vergibt die rechnerweiten Sperren der Reihe nach (wer zuerst wartet,
# kommt zuerst dran), auch gegen einen Dauerläufer; alte Nehmer (nur mkdir) bleiben unberührt.
# Nur Wegwerf-Sperrpfade (SPERRE_HEAVY, SPERRE_LOOSE im Temp-Ordner); kein xcodebuild, kein Simulator.
# Die echten /tmp/heavy-build.lock und /tmp/loose-ends-testlauf.lock werden nie angefasst.
# Umgebung: MIT_SPERREN_SKRIPT überschreibt das geprüfte Skript (z. B. für die Rotprobe mit dem alten Stand).
set -u
set -m
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SKRIPT="${MIT_SPERREN_SKRIPT:-$ROOT/Scripts/mit-sperren.sh}"
T="$(mktemp -d "${TMPDIR:-/tmp}/test-363.XXXXXX")" || exit 2
export SPERRE_HEAVY="$T/heavy.lock" SPERRE_LOOSE="$T/loose.lock" SPERR_TAKT=0.1
unset MIT_SPERREN_AKTIV
FEHLER=0
STOP="$T/stop"
trap 'touch "$STOP"; kill $(jobs -p) 2>/dev/null; rm -rf "$T"' EXIT
ok()   { echo "OK   $*"; }
fail() { echo "FAIL $*"; FEHLER=$((FEHLER + 1)); }
fertig() { local n=300; while [ $n -gt 0 ]; do kill -0 "$1" 2>/dev/null || return 0; sleep 0.1; n=$((n-1)); done; return 1; }

# Dauerläufer: viele kurze Läufe hintereinander, jeder ein eigener Aufruf
( i=0; while [ ! -e "$STOP" ] && [ $i -lt 40 ]; do
    SPERR_BESITZER="dauer.$i" "$SKRIPT" bash -c 'echo D >> "'"$T"'/log"; sleep 1.2'
    i=$((i+1)); done ) &
DAUER=$!
sleep 0.3
SPERR_BESITZER=wartetA "$SKRIPT" bash -c 'echo A >> "'"$T"'/log"; sleep 0.3' & PA=$!
sleep 0.3
SPERR_BESITZER=wartetB "$SKRIPT" bash -c 'echo B >> "'"$T"'/log"; sleep 0.3' & PB=$!

fertig "$PA" && ok "Wartender A kam trotz Dauerläufer dran" || fail "Wartender A kam nicht dran"
fertig "$PB" && ok "Wartender B kam trotz Dauerläufer dran" || fail "Wartender B kam nicht dran"
touch "$STOP"
FOLGE="$(tr -d '\n' < "$T/log")"
case "$FOLGE" in
  DAB*) ok "Reihenfolge: nach dem laufenden Lauf zuerst A, dann B ($FOLGE)";;
  *) fail "Reihenfolge falsch: $FOLGE (erwartet DAB…)";;
esac
wait "$DAUER" 2>/dev/null

# Alter Nehmer (nur mkdir): Format unverändert; neuer Nehmer wartet auf ihn und läuft danach
rm -rf "$T/heavy.lock" "$T/loose.lock" "$T/log" "$T/heavy.lock.warte" "$T/loose.lock.warte"
if mkdir "$SPERRE_HEAVY" && mkdir "$SPERRE_HEAVY/alt.1"; then ok "alter Nehmer nimmt freie Sperre (Format unverändert)"; else fail "alter Nehmer scheitert"; fi
"$SKRIPT" bash -c 'echo N > "'"$T"'/log"' & PN=$!
sleep 0.5
if [ ! -e "$T/log" ]; then ok "neuer Nehmer wartet auf die Sperre des alten"; else fail "neuer Nehmer ignorierte die Sperre"; fi
rmdir "$SPERRE_HEAVY/alt.1"; rmdir "$SPERRE_HEAVY"
if fertig "$PN" && [ -e "$T/log" ]; then ok "neuer Nehmer läuft, sobald der alte freigibt"; else fail "neuer Nehmer blieb hängen"; fi
if [ ! -e "$SPERRE_HEAVY" ] && [ ! -e "$SPERRE_LOOSE" ]; then ok "danach beide Sperrordner weg"; else fail "Sperrordner übrig"; fi
# Karte eines toten Wartenden blockiert nicht
mkdir -p "$SPERRE_HEAVY.warte/00000000000000.000000-999999"
if "$SKRIPT" true; then ok "Karte eines beendeten Wartenden blockiert nicht"; else fail "tote Karte blockiert"; fi

echo
if [ "$FEHLER" -eq 0 ]; then echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; fi
echo "$FEHLER PRÜFUNG(EN) FEHLGESCHLAGEN"; exit 1
