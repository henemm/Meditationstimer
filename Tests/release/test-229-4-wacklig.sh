#!/usr/bin/env bash
# Prüft, dass Scripts/run-uitests.sh wacklige Tests nicht grün meldet (#229 Runde 4, AC-6, AC-7), ohne Simulator:
# Das echte Skript läuft in einer Wegwerf-Kopie; xcodebuild, xcrun, launchctl und sleep sind Attrappen, xcodebuild gibt je Versuch
# ein Beispielprotokoll aus. Geprüft werden Meldung, Abschlusszeile, Protokoll und Rückgabewert (0 grün, 1 rot, 3 wacklig).
# Aufruf: ./Tests/release/test-229-4-wacklig.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
PASS=0; FAIL=0
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

check() { # check <name> <bedingung-ergebnis 0/1> <detail>
  if [ "$2" -eq 0 ]; then echo "PASS: $1"; PASS=$((PASS+1))
  else echo "FAIL: $1 — $3"; FAIL=$((FAIL+1)); fi
}

# --- Wegwerf-Kopie: kein echtes /tmp-Protokoll, kein echter DerivedData-Ordner, kein Simulator ---------------------------
mkdir -p "$TMP/Scripts/lib" "$TMP/bin" "$TMP/home"
sed "s#/tmp/xcuitest_output#$TMP/xcuitest_output#g" Scripts/run-uitests.sh >"$TMP/Scripts/run-uitests.sh"
[ -d Scripts/lib ] && cp Scripts/lib/*.sh "$TMP/Scripts/lib/"
printf '#!/bin/sh\nexit 0\n' | tee "$TMP/Scripts/sim-mitteilungen-bereit.sh" "$TMP/bin/launchctl" "$TMP/bin/sleep" >/dev/null
cat >"$TMP/bin/xcrun" <<'ATTRAPPE'
#!/bin/sh
case "$*" in *"list devices"*) echo "    iPhone 17 Pro (00000000-0000-0000-0000-000000000000) (Booted) " ;; esac
ATTRAPPE
cat >"$TMP/bin/xcodebuild" <<'ATTRAPPE'
#!/bin/sh
case "$*" in *-showBuildSettings*) exit 0 ;; esac   # Aufräumschritt (#358): kein Testlauf, nichts löschen
n=$(($(cat "$FALL/zaehler" 2>/dev/null || echo 0) + 1)); echo "$n" >"$FALL/zaehler"
cat "$FALL/versuch$n"
ATTRAPPE
chmod +x "$TMP"/bin/* "$TMP"/Scripts/*.sh
bash -n Scripts/run-uitests.sh; check "gültige Syntax" $? "Scripts/run-uitests.sh"
if grep -v '^[[:space:]]*#' "$TMP/Scripts/run-uitests.sh" | grep -q '[" ]/tmp/'; then
  echo "FAIL: Die Kopie schriebe in das echte /tmp, Abbruch"; exit 1
fi

# --- Beispielprotokolle (Zeilen wie von xcodebuild) ---------------------------------------------------------------------
A="KarteWocheUITests testEins"; B="KarteWocheUITests testZwei"; C="AtemKreisUITests testDrei"
gestartet() { printf "Test Case '-[LeanHealthTimerUITests.%s]' started (Iteration 1 of 3).\n" "$1"; }
rot()  { gestartet "$1"; printf "Test Case '-[LeanHealthTimerUITests.%s]' failed (12.345 seconds).\n" "$1"; }
gruen() { gestartet "$1"; printf "Test Case '-[LeanHealthTimerUITests.%s]' passed (3.210 seconds).\n" "$1"; }
erfolg() { printf '\t Executed %s tests, with 0 failures (0 unexpected) in 20.0 (20.1) seconds\n** TEST SUCCEEDED **\n' "$1"; }
fehlschlag() { printf '\t Executed %s tests, with 1 failure (0 unexpected) in 20.0 (20.1) seconds\n** TEST FAILED **\n' "$1"; }
start64() { echo "Error Domain=FBSOpenApplicationServiceErrorDomain Code=64"; }

# fall <name>: legt einen leeren Fall an; versuch <n>: schreibt das Protokoll des n-ten Aufrufs von xcodebuild aus der Eingabe.
fall() { NAME="$1"; FALL=$(mktemp -d "$TMP/fall.XXXXXX"); export FALL; }
versuch() { cat >"$FALL/versuch$1"; }
fahre() { # setzt AUS und CODE
  rm -f "$TMP"/xcuitest_output*
  AUS=$(cd "$TMP" && HOME="$TMP/home" PATH="$TMP/bin:$PATH" Scripts/run-uitests.sh KarteWocheUITests/ 2>&1); CODE=$?
}
code() { [ "$CODE" -eq "$1" ]; check "$NAME: Rückgabewert $1" $? "war $CODE"; }
nennt() { printf '%s\n' "$AUS" | grep -qF -- "$1"; check "$NAME: Ausgabe nennt „$1“" $? "fehlt"; }
nennt_nicht() { ! printf '%s\n' "$AUS" | grep -qF -- "$1"; check "$NAME: Ausgabe ohne „$1“" $? "steht da: $(printf '%s\n' "$AUS" | grep -F -- "$1" | head -3)"; }
# Letzte Aussage des Laufs: die Zeile zwischen den beiden Strichen des Abschlusses.
abschluss() {
  local zeile; zeile=$(printf '%s\n' "$AUS" | grep -E 'BESTANDEN|FEHLGESCHLAGEN|KEIN GRÜN|KEIN TEST' | tail -1)
  printf '%s' "$zeile" | grep -qF -- "$1"; check "$NAME: Abschlusszeile „$1“" $? "war „${zeile}“"
}
protokoll() { grep -qF -- "$1" "$TMP/xcuitest_output.log"; check "$NAME: Protokoll nennt „$1“" $? "fehlt"; }

GRUEN="ALLE TESTS BESTANDEN"; ROT="TESTS FEHLGESCHLAGEN"; KEIN="KEIN GRÜN"

# --- AC-6 ---
fall "rot, dann grün in der Wiederholung"
{ gruen "$B"; rot "$A"; gruen "$A"; erfolg 3; } | versuch 1
fahre; code 3; nennt "WACKLIG: LeanHealthTimerUITests.$A"; protokoll "WACKLIG: LeanHealthTimerUITests.$A"
nennt_nicht "$GRUEN"; nennt_nicht "WACKLIG: LeanHealthTimerUITests.$B"; abschluss "$KEIN"

fall "zwei wacklige Tests"
{ rot "$A"; rot "$A"; gruen "$A"; rot "$C"; gruen "$C"; gruen "$B"; erfolg 6; } | versuch 1
fahre; code 3; nennt "WACKLIG: LeanHealthTimerUITests.$A"; nennt "WACKLIG: LeanHealthTimerUITests.$C"; abschluss "$KEIN"

fall "erst Code 64 mit Rot, dann grün"
{ rot "$A"; start64; fehlschlag 1; } | versuch 1
{ gruen "$A"; erfolg 1; } | versuch 2
fahre; code 3; nennt "VERSUCH 2/2"; nennt "WACKLIG: LeanHealthTimerUITests.$A"; protokoll "WACKLIG: LeanHealthTimerUITests.$A"
nennt_nicht "$GRUEN"; abschluss "$KEIN"

fall "erst Code 64 ohne Test, dann grün"
{ start64; fehlschlag 0; } | versuch 1
{ gruen "$A"; erfolg 1; } | versuch 2
fahre; code 0; nennt_nicht "WACKLIG"; abschluss "$GRUEN"

fall "im ersten Versuch rot, im zweiten kein Test"
{ rot "$A"; start64; fehlschlag 1; } | versuch 1
erfolg 0 | versuch 2
fahre; code 1; nennt_nicht "WACKLIG"; nennt "testEins]' failed"; abschluss "$ROT"

fall "im ersten Versuch abgebrochen, im zweiten grün neben einem wackligen"
{ gestartet "$A"; start64; fehlschlag 0; } | versuch 1
{ gruen "$A"; rot "$B"; gruen "$B"; erfolg 3; } | versuch 2
fahre; code 3; nennt "WACKLIG: LeanHealthTimerUITests.$B"; nennt_nicht "WACKLIG: LeanHealthTimerUITests.$A"; abschluss "$KEIN"

# --- AC-7 ---
fall "nur grün"
{ gruen "$A"; gruen "$B"; erfolg 2; } | versuch 1
fahre; code 0; nennt_nicht "WACKLIG"; abschluss "$GRUEN"

fall "nur dauerhaft rot"
{ rot "$A"; rot "$A"; rot "$A"; gruen "$B"; fehlschlag 4; } | versuch 1
fahre; code 1; nennt_nicht "WACKLIG"; nennt "Fehlgeschlagene Tests:"; abschluss "$ROT"

fall "dauerhaft rot und daneben ein wackliger"
{ rot "$A"; rot "$A"; rot "$A"; rot "$B"; gruen "$B"; fehlschlag 5; } | versuch 1
fahre; code 1; nennt "WACKLIG: LeanHealthTimerUITests.$B"; nennt_nicht "WACKLIG: LeanHealthTimerUITests.$A"; abschluss "$ROT"

fall "feste Durchläufe, einer rot"
{ gruen "$A"; gruen "$A"; rot "$A"; gruen "$A"; gruen "$A"; fehlschlag 5; } | versuch 1
UITEST_NO_RETRY=1 UITEST_ITERATIONS=5 fahre; code 3; nennt "WACKLIG: LeanHealthTimerUITests.$A"; nennt_nicht "$GRUEN"; abschluss "$KEIN"

fall "wackliger Test, danach Abbruch mitten im nächsten"
{ rot "$A"; gruen "$A"; gestartet "$B"; fehlschlag 2; } | versuch 1
fahre; code 1; nennt "WACKLIG: LeanHealthTimerUITests.$A"; abschluss "$ROT"

fall "wackliger Test, Protokoll reißt ab"
{ rot "$A"; gruen "$A"; } | versuch 1
fahre; code 1; nennt_nicht "$GRUEN"; abschluss "$ROT"

fall "übersprungener Test neben einem wackligen"
{ rot "$A"; gruen "$A"; gestartet "$B"; echo "Test Case '-[LeanHealthTimerUITests.$B]' skipped (1.0 seconds)."; erfolg 3; } | versuch 1
fahre; code 3; nennt_nicht "WACKLIG: LeanHealthTimerUITests.$B"; abschluss "$KEIN"

fall "Bau gescheitert"
printf 'Foo.swift:1:1: error: kaputt\n** TEST FAILED **\n' | versuch 1
fahre; code 1; nennt_nicht "WACKLIG"; abschluss "$ROT"

# Nulllauf (#33, #29): TEST SUCCEEDED ohne ausgeführten Test ist rot, nie grün.
KEINTEST="KEIN TEST AUSGEFÜHRT"
fall "kein einziger Test (Executed 0)"
erfolg 0 | versuch 1
fahre; code 1; nennt_nicht "$GRUEN"; abschluss "$KEINTEST"

fall "Erfolg ganz ohne Executed-Zeile"
printf '** TEST SUCCEEDED **\n' | versuch 1
fahre; code 1; nennt_nicht "$GRUEN"; abschluss "$KEINTEST"

fall "ein einziger Test (Executed 1 test)"
{ gruen "$A"; printf '\t Executed 1 test, with 0 failures (0 unexpected) in 1.0 (1.1) seconds\n** TEST SUCCEEDED **\n'; } | versuch 1
fahre; code 0; abschluss "$GRUEN"

echo "---"
echo "Executed $((PASS+FAIL)) tests, with $FAIL failures"
[ "$FAIL" -eq 0 ]
