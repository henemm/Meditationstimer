#!/usr/bin/env bash
# Prüft die Poster-Speicher-Prüfung der UI-Läufe (#229 Runde 5, Spec DOCS/specs/features/feature-229-7-kappung-poster.md,
# AC-2 bis AC-6) und die Doku dazu (AC-1, AC-7, AC-14), ohne Simulator:
# Die Funktion poster_speicher_pruefen (Scripts/lib/poster-speicher.sh) und Scripts/run-uitests.sh laufen in einer Wegwerf-Kopie;
# HOME zeigt auf einen Wegwerf-Ordner mit nachgebauten Geräteordnern; xcrun, xcodebuild, launchctl und sleep sind Attrappen.
# Die xcrun-Attrappe schreibt jeden Aufruf als eine Zeile ins Protokoll, daran werden Ziel und Reihenfolge geprüft.
# kettenprobe.sh wird nur im Quelltext geprüft (es braucht Postgres).
# Aufruf: ./Tests/release/test-229-5-poster.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
PASS=0; FAIL=0
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

check() { # check <name> <bedingung-ergebnis 0/1> <detail>
  if [ "$2" -eq 0 ]; then echo "PASS: $1"; PASS=$((PASS+1))
  else echo "FAIL: $1 — $3"; FAIL=$((FAIL+1)); fi
}

LIB=Scripts/lib/poster-speicher.sh
POSTER_REL="data/Library/Application Support/PRBPosterExtensionDataStore"
UDID_A="AAAAAAAA-0000-0000-0000-00000000000A"   # Vorgabe-Name „iPhone 17 Pro“, darf nie erase sehen
UDID_B="BBBBBBBB-0000-0000-0000-00000000000B"   # überschriebener Name „feat229-runde5“

# --- Wegwerf-Kopie: kein echtes /tmp, kein echter Simulator, kein echtes HOME ----------------------------------------------
mkdir -p "$TMP/Scripts/lib" "$TMP/bin"
sed "s#/tmp/xcuitest_output#$TMP/xcuitest_output#g" Scripts/run-uitests.sh >"$TMP/Scripts/run-uitests.sh"
cp Scripts/lib/*.sh "$TMP/Scripts/lib/" 2>/dev/null
printf '#!/bin/sh\nexit 0\n' | tee "$TMP/Scripts/sim-mitteilungen-bereit.sh" "$TMP/bin/launchctl" "$TMP/bin/sleep" >/dev/null
cat >"$TMP/bin/xcrun" <<'ATTRAPPE'
#!/bin/sh
echo "$*" >>"$XCRUN_LOG"
case "$*" in *"list devices"*) [ -f "$XCRUN_GERAETE" ] && cat "$XCRUN_GERAETE" ;; esac
exit 0
ATTRAPPE
cat >"$TMP/bin/xcodebuild" <<'ATTRAPPE'
#!/bin/sh
echo "Test Case '-[LeanHealthTimerUITests.ReminderListUITests testEins]' started."
echo "Test Case '-[LeanHealthTimerUITests.ReminderListUITests testEins]' passed (1.000 seconds)."
printf '\t Executed 1 tests, with 0 failures (0 unexpected) in 1.0 (1.1) seconds\n** TEST SUCCEEDED **\n'
ATTRAPPE
chmod +x "$TMP"/bin/* "$TMP"/Scripts/*.sh
if grep -v '^[[:space:]]*#' "$TMP/Scripts/run-uitests.sh" | grep -q '[" ]/tmp/'; then
  echo "FAIL: Die Kopie schriebe in das echte /tmp, Abbruch"; exit 1
fi

[ -f "$LIB" ]; check "Datei $LIB vorhanden" $? "fehlt"
if [ -f "$LIB" ]; then bash -n "$LIB"; check "gültige Syntax $LIB" $? "Syntaxfehler"; fi
bash -n Scripts/run-uitests.sh; check "gültige Syntax Scripts/run-uitests.sh" $? "Syntaxfehler"

# --- Hilfen -----------------------------------------------------------------------------------------------------------------
# fall <name>: frisches HOME, leeres xcrun-Protokoll, keine Geräteliste.
fall() {
  NAME="$1"; FALL=$(mktemp -d "$TMP/fall.XXXXXX")
  mkdir -p "$FALL/home"; : >"$FALL/xcrun.log"
  export XCRUN_LOG="$FALL/xcrun.log" XCRUN_GERAETE="$FALL/geraete.txt"
}
# poster <udid> <kb>: legt den Poster-Ordner des Geräts mit einer Datei von etwa <kb> KB an.
poster() {
  local dir="$FALL/home/Library/Developer/CoreSimulator/Devices/$1/$POSTER_REL"
  mkdir -p "$dir" && dd if=/dev/zero of="$dir/poster.bin" bs=1024 count="$2" 2>/dev/null
}
# geraet_ohne_poster <udid>: Geräteordner ohne Poster-Ordner.
geraet_ohne_poster() { mkdir -p "$FALL/home/Library/Developer/CoreSimulator/Devices/$1/data/Library"; }
# funktion <udid>: ruft poster_speicher_pruefen in einer Unterschale; setzt AUS und CODE. Ohne Datei: CODE=127.
funktion() {
  if [ ! -f "$TMP/$LIB" ]; then AUS="(Scripts/lib/poster-speicher.sh fehlt)"; CODE=127; return; fi
  AUS=$(HOME="$FALL/home" PATH="$TMP/bin:$PATH" POSTER_GRENZE_KB=100 bash -c '
    . "$1" || exit 126
    command -v poster_speicher_pruefen >/dev/null || { echo "(Funktion poster_speicher_pruefen fehlt)"; exit 127; }
    poster_speicher_pruefen "$2"' _ "$TMP/$LIB" "$1" 2>&1); CODE=$?
}
code() { [ "$CODE" -eq "$1" ]; check "$NAME: Rückgabewert $1" $? "war $CODE; Ausgabe: $AUS"; }
code_nicht_null() { [ "$CODE" -ne 0 ] && [ "$CODE" -ne 127 ] && [ "$CODE" -ne 126 ]; check "$NAME: Rückgabewert ungleich 0" $? "war $CODE; Ausgabe: $AUS"; }
# poster_zeilen <wort>: genau eine Ausgabezeile mit „Poster-Speicher“, und sie enthält <wort>.
poster_zeile() {
  local n zeile; n=$(printf '%s\n' "$AUS" | grep -c 'Poster-Speicher'); zeile=$(printf '%s\n' "$AUS" | grep 'Poster-Speicher' | head -1)
  [ "$n" -eq 1 ]; check "$NAME: genau eine Zeile „Poster-Speicher“" $? "$n Zeilen; Ausgabe: $AUS"
  printf '%s' "$zeile" | grep -qF -- "$1"; check "$NAME: Poster-Zeile nennt „$1“" $? "Zeile: „${zeile}“"
}
protokoll_hat() { grep -qF -- "$1" "$XCRUN_LOG"; check "$NAME: xcrun-Aufruf „$1“" $? "Protokoll: $(tr '\n' ';' <"$XCRUN_LOG")"; }
protokoll_ohne() { ! grep -qF -- "$1" "$XCRUN_LOG"; check "$NAME: kein xcrun-Aufruf „$1“" $? "steht da: $(grep -F -- "$1" "$XCRUN_LOG" | head -3)"; }
erste_zeile() { grep -nF -- "$1" "$XCRUN_LOG" | head -1 | cut -d: -f1; }
# vorher <a> <b>: der erste Aufruf mit <a> steht vor dem ersten mit <b>.
vorher() {
  local a b; a=$(erste_zeile "$1"); b=$(erste_zeile "$2")
  [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]; check "$NAME: „$1“ vor „$2“" $? "Zeilen ${a:-fehlt} / ${b:-fehlt}"
}

# --- Fall 1 (AC-2): Poster-Ordner über der Grenze -----------------------------------------------------------------------------
fall "groß"
poster "$UDID_B" 300
funktion "$UDID_B"
protokoll_hat "simctl shutdown $UDID_B"; protokoll_hat "simctl erase $UDID_B"
vorher "simctl shutdown $UDID_B" "simctl erase $UDID_B"
n=$(grep -c 'simctl erase' "$XCRUN_LOG"); m=$(grep -c "simctl erase $UDID_B" "$XCRUN_LOG")
[ "$n" -eq 1 ] && [ "$m" -eq 1 ]; check "$NAME: genau ein erase, nur für dieses Gerät" $? "$n erase, davon $m für $UDID_B"
poster_zeile "erase"
zeile=$(printf '%s\n' "$AUS" | grep 'Poster-Speicher' | head -1)
printf '%s' "$zeile" | grep -q '[0-9]'; check "$NAME: Poster-Zeile nennt die Größe" $? "Zeile: „${zeile}“"
n=$(printf '%s\n' "$AUS" | grep -c 'erase'); [ "$n" -eq 1 ]; check "$NAME: genau eine Ausgabezeile mit „erase“" $? "$n Zeilen"

# --- Fall 2 (AC-3): unter der Grenze ------------------------------------------------------------------------------------------
fall "klein"
poster "$UDID_B" 10
funktion "$UDID_B"
[ "$CODE" -ne 127 ]; check "$NAME: Funktion vorhanden" $? "$AUS"
protokoll_ohne "simctl shutdown"; protokoll_ohne "simctl erase"
poster_zeile "unter Grenze"

# --- Fall 3 (AC-4): Poster-Ordner fehlt ---------------------------------------------------------------------------------------
fall "fehlend"
geraet_ohne_poster "$UDID_B"
funktion "$UDID_B"
code 0
protokoll_ohne "simctl shutdown"; protokoll_ohne "simctl erase"
poster_zeile "Ordner fehlt"

# --- Fall 5 (AC-6): Gerät nicht gefunden (leere UDID) -------------------------------------------------------------------------
fall "Gerät nicht gefunden"
poster "$UDID_B" 300
funktion ""
code_nicht_null
[ ! -s "$XCRUN_LOG" ]; check "$NAME: kein einziger xcrun-Aufruf" $? "Protokoll: $(tr '\n' ';' <"$XCRUN_LOG")"
poster_zeile "Gerät nicht gefunden"
if [ -f "$LIB" ]; then
  code_lib=$(grep -v '^[[:space:]]*#' "$LIB")
  leer=$(printf '%s\n' "$code_lib" | grep -nE '(-z|-n) +"?\$' | head -1 | cut -d: -f1)
  erase=$(printf '%s\n' "$code_lib" | grep -n 'simctl erase' | head -1 | cut -d: -f1)
  [ -n "$leer" ] && [ -n "$erase" ] && [ "$leer" -lt "$erase" ]
  check "Quelltext: $LIB prüft die UDID auf leer vor dem erase" $? "Prüfung Zeile ${leer:-fehlt}, erase Zeile ${erase:-fehlt}"
else
  check "Quelltext: $LIB prüft die UDID auf leer vor dem erase" 1 "Datei fehlt"
fi

# --- Fall 4 (AC-5): run-uitests.sh mit überschriebenem Namen ------------------------------------------------------------------
fall "überschriebener Name"
printf '    iPhone 17 Pro (%s) (Shutdown) \n    feat229-runde5 (%s) (Shutdown) \n' "$UDID_A" "$UDID_B" >"$XCRUN_GERAETE"
poster "$UDID_A" 300; poster "$UDID_B" 300
rm -f "$TMP"/xcuitest_output*
AUS=$(cd "$TMP" && HOME="$FALL/home" PATH="$TMP/bin:$PATH" SIMULATOR_NAME=feat229-runde5 POSTER_GRENZE_KB=100 \
  Scripts/run-uitests.sh ReminderListUITests/ 2>&1); CODE=$?
protokoll_hat "simctl erase $UDID_B"
protokoll_ohne "simctl erase $UDID_A"
protokoll_ohne "simctl shutdown $UDID_A"
protokoll_hat "simctl boot $UDID_B"
vorher "simctl erase $UDID_B" "simctl boot $UDID_B"
printf '%s\n' "$AUS" | grep -q 'Poster-Speicher'; check "$NAME: Ausgabe hat die Poster-Zeile" $? "fehlt"

# --- Fall 6 (AC-5, AC-6): Quelltext von run-uitests.sh und kettenprobe.sh ---------------------------------------------------
ohne_kommentar() { grep -nv '^[[:space:]]*#' "$1"; }   # Zeilen mit Nummer, ohne reine Kommentarzeilen
R=Scripts/run-uitests.sh
grep -qF 'SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 17 Pro}"' "$R"; check "Quelltext: $R Name per SIMULATOR_NAME überschreibbar" $? "fehlt"
! grep -qF 'SIMULATOR_NAME="iPhone 17 Pro"' "$R"; check "Quelltext: $R ohne festen SIMULATOR_NAME" $? "steht noch da"
ohne_kommentar "$R" | grep -qE '(\.|source) .*lib/poster-speicher\.sh'; check "Quelltext: $R bindet lib/poster-speicher.sh ein" $? "fehlt"
ohne_kommentar "$R" | grep -qF 'poster_speicher_pruefen "$SIMULATOR_ID"'; check "Quelltext: $R ruft poster_speicher_pruefen \"\$SIMULATOR_ID\"" $? "fehlt"

K=Scripts/kettenprobe.sh
ohne_kommentar "$K" | grep -q 'SIMULATOR_NAME'; check "Quelltext: $K nutzt SIMULATOR_NAME" $? "fehlt"
! ohne_kommentar "$K" | grep -qF 'iPhone 17 Pro ('; check "Quelltext: $K ohne fest verdrahtetes „iPhone 17 Pro (“" $? \
  "steht da: $(ohne_kommentar "$K" | grep -F 'iPhone 17 Pro (' | head -2)"
ohne_kommentar "$K" | grep -qE '(\.|source) .*lib/poster-speicher\.sh'; check "Quelltext: $K bindet lib/poster-speicher.sh ein" $? "fehlt"
aufrufe=$(ohne_kommentar "$K" | grep -c 'poster_speicher_pruefen')
[ "$aufrufe" -eq 1 ]; check "Quelltext: $K ruft poster_speicher_pruefen genau einmal" $? "$aufrufe Aufrufe"
# #229 Runde 8 (AC-12): eine Speicherprüfung je Klasse, nur poster_speicher_pruefen; die alte 2-GB-Prüfung kommt nie zurück.
! ohne_kommentar "$K" | grep -q 'simulator_speicher'; check "Quelltext: $K ohne simulator_speicher (zusammengelegt, AC-12)" $? \
  "steht da: $(ohne_kommentar "$K" | grep 'simulator_speicher' | head -2)"
! ohne_kommentar "$K" | grep -q 'SPEICHER_GRENZE_KB'; check "Quelltext: $K ohne SPEICHER_GRENZE_KB (Grenze nur POSTER_GRENZE_KB)" $? "steht noch da"
! ohne_kommentar "$K" | grep -q 'poster_geprueft'; check "Quelltext: $K prüft vor jeder Klasse, nicht nur vor der ersten" $? "poster_geprueft steht noch da"
aufruf=$(ohne_kommentar "$K" | grep 'poster_speicher_pruefen' | head -1 | cut -d: -f1)
lauf=$(ohne_kommentar "$K" | grep -F 'Scripts/run-uitests.sh "' | head -1 | cut -d: -f1)
[ -n "$aufruf" ] && [ -n "$lauf" ] && [ "$aufruf" -lt "$lauf" ]
check "Quelltext: $K prüft vor der ersten Zeile, die run-uitests.sh startet" $? "Aufruf Zeile ${aufruf:-fehlt}, Start Zeile ${lauf:-fehlt}"

# --- Fall 7 (AC-1, AC-7, AC-14): Doku --------------------------------------------------------------------------------------
hat() { grep -qF -- "$2" "$1"; check "Doku: $1 enthält „$2“" $? "fehlt"; }
hat_nicht() { ! grep -qF -- "$2" "$1"; check "Doku: $1 ohne „$2“" $? "steht da: $(grep -nF -- "$2" "$1" | head -2)"; }
S243=DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md
hat "$S243" "höchstens 60 (Sicherheitsabstand zur Grenze 64)"
hat_nicht "$S243" "4 Reserve"
hat_nicht "$S243" "höchstens 64 mit Reserve"
for f in DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md DOCS/vertrag/lieferformat.md; do
  hat "$f" "Abweichung vom Wortlaut"; hat "$f" "wiederholende vor Leiter-Stufen"; hat "$f" "Alternative"
done
for f in CLAUDE.md DOCS/specs/features/feature-229-7-kappung-poster.md; do
  hat "$f" "PRBPosterExtensionDataStore"; hat "$f" "räumt sie nie weg"; hat "$f" "POSTER_GRENZE_KB"; hat "$f" "SIMULATOR_NAME"
done

echo "---"
echo "Executed $((PASS+FAIL)) checks, $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
