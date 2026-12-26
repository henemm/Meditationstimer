#!/usr/bin/env bash
# Prüft die DerivedData-Bereinigung (#358): nur der eigene Projektordner am wirklichen Ort, auch bei Verweis am alten Ort;
# Ordner anderer Projekte bleiben; nicht ermittelbar = nichts löschen. xcodebuild ist eine Attrappe, HOME ein Wegwerf-Ordner.
# Aufruf: ./Tests/release/test-358-derived-data.sh   (Exit 0 = grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
ROOT=$(pwd)
PASS=0; FAIL=0
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
check() { if [ "$2" -eq 0 ]; then echo "PASS: $1"; PASS=$((PASS+1)); else echo "FAIL: $1"; FAIL=$((FAIL+1)); fi; }

mkdir -p "$TMP/bin"
cat >"$TMP/bin/xcodebuild" <<'A'
#!/bin/sh
[ -n "${BD:-}" ] && echo "    BUILD_DIR = $BD"
exit 0
A
chmod +x "$TMP/bin/xcodebuild"
export PATH="$TMP/bin:$PATH"
# shellcheck source=/dev/null
. "$ROOT/Scripts/lib/derived-data.sh"

HASH="abcdefghijklmnopqrstuvwxyzabcdefgh"
neu() { # neu <wurzel>: legt eigenes und fremdes Projekt an
  mkdir -p "$1/Meditationstimer-$HASH/Build/Products" "$1/Fremd-$HASH/Build/Products"
  touch "$1/Meditationstimer-$HASH/Build/Products/rest" "$1/Fremd-$HASH/Build/Products/rest"
}

# 1) echter Ordner
neu "$TMP/dd1"; export BD="$TMP/dd1/Meditationstimer-$HASH/Build/Products"
derived_data_bereinigen p s >/dev/null 2>&1
check "echter Ordner: eigener Projektordner weg" $([ ! -e "$TMP/dd1/Meditationstimer-$HASH" ]; echo $?)
check "echter Ordner: fremdes Projekt bleibt" $([ -f "$TMP/dd1/Fremd-$HASH/Build/Products/rest" ]; echo $?)

# 2) Verweis am alten Ort, Daten am neuen
neu "$TMP/neu"; ln -s "$TMP/neu" "$TMP/alt"
export BD="$TMP/alt/Meditationstimer-$HASH/Build/Products"
derived_data_bereinigen p s >/dev/null 2>&1
check "Verweis: Baureste am wirklichen Ort weg" $([ ! -e "$TMP/neu/Meditationstimer-$HASH" ]; echo $?)
check "Verweis: Verweis noch da" $([ -L "$TMP/alt" ]; echo $?)
check "Verweis: fremdes Projekt bleibt" $([ -f "$TMP/neu/Fremd-$HASH/Build/Products/rest" ]; echo $?)

# 3) Nicht ermittelbar / fremde Gestalt: nichts löschen
neu "$TMP/dd3"; export BD=""
derived_data_bereinigen p s >/dev/null 2>&1; rc=$?
check "ohne BUILD_DIR: Rückgabe 1" $([ $rc -eq 1 ]; echo $?)
check "ohne BUILD_DIR: nichts gelöscht" $([ -f "$TMP/dd3/Meditationstimer-$HASH/Build/Products/rest" ]; echo $?)
export BD="$TMP/dd3"
derived_data_bereinigen p s >/dev/null 2>&1; rc=$?
check "fremde Gestalt: nichts gelöscht" $([ $rc -eq 1 ] && [ -d "$TMP/dd3/Fremd-$HASH" ]; echo $?)

# 4) run-uitests.sh nutzt die Funktion und löscht nie mehr den ganzen Ordner
check "run-uitests.sh ruft derived_data_bereinigen" $(grep -q 'derived_data_bereinigen "\$PROJECT"' Scripts/run-uitests.sh; echo $?)
check "run-uitests.sh ohne rm -rf auf gemeinsamen Ordner" $(! grep -q 'rm -rf "\$DERIVED_DATA"' Scripts/run-uitests.sh; echo $?)

echo "Executed $((PASS+FAIL)) tests, with $FAIL failures"
[ "$FAIL" -eq 0 ]
