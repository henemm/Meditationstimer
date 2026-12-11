#!/usr/bin/env bash
# Prüft die Auswertung von Scripts/kettenprobe.sh mit Beispielprotokollen, ohne Simulator (#259, AC-9 und AC-24):
# Exit 0 nur bei N ≥ 1, 0 übersprungen, 0 rot, TEST SUCCEEDED und ohne stille Wiederholung nach „Code=64“.
# Dazu #260, AC-27: Belegname je Klasse, Klassenliste und Gesamturteil (die Einzelfahrt ist eine Attrappe).
# Aufruf: ./Tests/release/test-kettenprobe-auswertung.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.."
SCRIPT="Scripts/kettenprobe.sh"
PASS=0; FAIL=0
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

check() { # check <name> <bedingung-ergebnis 0/1> <detail>
  if [ "$2" -eq 0 ]; then echo "PASS: $1"; PASS=$((PASS+1))
  else echo "FAIL: $1 — $3"; FAIL=$((FAIL+1)); fi
}
[ -x "$SCRIPT" ] && bash -n "$SCRIPT"; check "Skript vorhanden, ausführbar, gültige Syntax" $? "$SCRIPT"
# shellcheck source=/dev/null
. "$SCRIPT"

# erwarte <name> <exit 0/1> <erwarteter Text> <xcuitest-log> [<ausgabe von run-uitests.sh>]
erwarte() {
  local name="$1" soll="$2" text="$3" out ist; shift 3
  out=$(auswerten "$@"); ist=$?
  [ "$ist" -eq "$soll" ] && printf '%s' "$out" | grep -qF -- "$text"
  check "$name" $? "Exit $ist statt $soll oder „${text}“ fehlt in: $out"
}
log() { printf '%b' "$2" >"$TMP/$1"; echo "$TMP/$1"; }

KLASSE="Test Suite 'KettenprobeMeditationUITests' passed at 2026-12-10 09:00:00.000.\n"
OK=$(log gruen "$KLASSE\t Executed 9 tests, with 0 failures (0 unexpected) in 900.1 (900.2) seconds\n** TEST SUCCEEDED **\n")
erwarte "voll grün" 0 "Executed 9 tests, 0 übersprungen, 0 fehlgeschlagen" "$OK"
erwarte "ein einzelner Test (Einzahl)" 0 "Executed 1 tests" \
  "$(log einzel "\t Executed 1 test, with 0 failures (0 unexpected) in 12.0 (12.1) seconds\n** TEST SUCCEEDED **\n")"
erwarte "kein einziger Test trotz TEST SUCCEEDED" 1 "kein einziger Test" \
  "$(log null "\t Executed 0 tests, with 0 failures (0 unexpected) in 0.0 (0.0) seconds\n** TEST SUCCEEDED **\n")"
erwarte "keine Ergebniszeile trotz TEST SUCCEEDED" 1 "kein einziger Test" "$(log ohne "** TEST SUCCEEDED **\n")"
erwarte "übersprungene Tests (Mehrzahl)" 1 "9 tests, 2 übersprungen" \
  "$(log skip "\t Executed 9 tests, with 2 tests skipped and 0 failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST SUCCEEDED **\n")"
erwarte "ein übersprungener Test (Einzahl)" 1 "1 tests, 1 übersprungen" \
  "$(log skip1 "\t Executed 1 test, with 1 test skipped and 0 failures (0 unexpected) in 1.0 (1.1) seconds\n** TEST SUCCEEDED **\n")"
erwarte "rote Tests" 1 "9 tests, 1 übersprungen, 12 fehlgeschlagen" \
  "$(log rot "\t Executed 9 tests, with 1 test skipped and 12 failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST FAILED **\n")"
erwarte "die letzte Ergebniszeile zählt" 1 "Executed 5 tests, 0 übersprungen, 1 fehlgeschlagen" \
  "$(log letzte "\t Executed 2 tests, with 0 failures (0 unexpected) in 1.0 (1.0) seconds\n\t Executed 5 tests, with 1 failure (0 unexpected) in 2.0 (2.0) seconds\n** TEST FAILED **\n")"
erwarte "Abbruch ohne TEST SUCCEEDED" 1 "TEST SUCCEEDED: nein" \
  "$(log abbruch "\t Executed 9 tests, with 0 failures (0 unexpected) in 9.0 (9.1) seconds\n")"
erwarte "Code=64 im Protokoll" 1 "still wiederholt" \
  "$(log code64 "Error Domain=FBSOpenApplicationServiceErrorDomain Code=64\n\t Executed 9 tests, with 0 failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST SUCCEEDED **\n")"
# run-uitests.sh überschreibt beim zweiten Versuch das Protokoll: dort ist „Code=64“ dann verschwunden.
erwarte "Code=64 nur noch in der Ausgabe von run-uitests.sh" 1 "still wiederholt" "$OK" \
  "$(log runner "  VERSUCH 1/2\nError Code=64\n  VERSUCH 2/2 (nach DerivedData-Cleanup)\n  ALLE TESTS BESTANDEN\n")"
erwarte "Ausgabe mit nur einem Versuch" 0 "BESTANDEN" "$OK" "$(log runner1 "  VERSUCH 1/2\n  ALLE TESTS BESTANDEN\n")"
erwarte "fehlendes Protokoll" 1 "kein Testprotokoll" "$TMP/gibt-es-nicht"

# --- #262 N2: feste Testzahl je Klasse ---
# zahl_log <n>: ein voll grünes Protokoll mit n Tests
zahl_log() { log "n$1" "\t Executed $1 tests, with 0 failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST SUCCEEDED **\n"; }
W=$(soll_tests KettenprobeWorkoutUITests 2>/dev/null); W=${W:-4}
erwarte "ganze Klasse mit genau der Sollzahl" 0 "Ergebnis: BESTANDEN" "$(zahl_log "$W")" "" KettenprobeWorkoutUITests/
erwarte "eine Prüfung weniger als Soll" 1 "Testzahl von KettenprobeWorkoutUITests: Soll $W, Ist $((W-1))" "$(zahl_log $((W-1)))" "" KettenprobeWorkoutUITests/
erwarte "eine Prüfung mehr als Soll" 1 "Testzahl von KettenprobeWorkoutUITests: Soll $W, Ist $((W+1))" "$(zahl_log $((W+1)))" "" KettenprobeWorkoutUITests/
erwarte "ganze Klasse ohne Soll" 1 "keine Testzahl hinterlegt" "$(zahl_log 4)" "" KettenprobeGibtEsNichtUITests/
erwarte "Einzeltest hat kein Soll" 0 "Ergebnis: BESTANDEN" "$(zahl_log 1)" "" KettenprobeWorkoutUITests/testEins
for k in $(testklassen); do
  ist=$(grep -cE '^[[:space:]]*func test' "LeanHealthTimerUITests/$k.swift"); soll=$(soll_tests "$k" 2>/dev/null)
  [ -n "$soll" ] && [ "$soll" = "$ist" ]; check "Soll von $k entspricht der Datei" $? "Soll „${soll}“, in der Datei $ist"
done

# --- #260 AC-27: Belegname, Pflicht zum Video ---
# name_ist <filter> <erwarteter Belegname>
name_ist() {
  local ist; ist=$(beleg_name "$1" 2>/dev/null)
  [ "$ist" = "$2" ]; check "Belegname von „${1}“ ist $2" $? "ist „${ist}“"
}
name_ist KettenprobeMeditationUITests/ kettenprobe-meditation
name_ist KettenprobeWorkoutUITests/ kettenprobe-workout
name_ist KettenprobeWorkoutUITests/testEins kettenprobe-teil
name_ist AndereUITests/testEins kettenprobe-teil
# Passt der Klassenname nicht, trägt der Beleg einen Namen, den keine Bereichsklasse und kein Teillauf schreibt.
name_ist AndereUITests/ klasse-AndereUITests
name_ist KettenprobeUITests/ klasse-KettenprobeUITests
name_ist KettenprobeTeilUITests/ klasse-KettenprobeTeilUITests

# video_ist <filter> <bisheriger Code> <erwarteter Code>
video_ist() {
  local ist; ist=$(code_ohne_video "$1" "$2" 2>/dev/null)
  [ "$ist" = "$3" ]; check "fehlendes Video bei „${1}“ macht aus Exit $2 Exit $3" $? "ist „${ist}“"
}
video_ist KettenprobeMeditationUITests/ 0 3
video_ist KettenprobeWorkoutUITests/ 0 3
video_ist KettenprobeWorkoutUITests/ 1 1
video_ist KettenprobeWorkoutUITests/testEins 0 0

# --- #260 AC-27: Klassenliste ---
echte=$(testklassen 2>/dev/null)
soll=$(cd LeanHealthTimerUITests && ls Kettenprobe*UITests.swift | sed 's/\.swift$//')
[ -n "$echte" ] && [ "$echte" = "$soll" ]; check "Klassenliste = alle Kettenprobe*UITests im Ordner" $? "ist „${echte}“ statt „${soll}“"
! printf '%s\n' "$echte" | grep -qx KettenprobeUITestCase; check "Basisklasse steht nicht in der Klassenliste" $? "$echte"
for k in KettenprobeAUITests KettenprobeBUITests KettenprobeCUITests KettenprobeUITestCase KetteWorkoutUITests; do
  mkdir -p "$TMP/klassen" "$TMP/leer"; : >"$TMP/klassen/$k.swift"
done
[ "$(testklassen "$TMP/klassen" 2>/dev/null | tr '\n' ' ')" = "KettenprobeAUITests KettenprobeBUITests KettenprobeCUITests " ]
check "Klassenliste aus einem Beispielordner" $? "$(testklassen "$TMP/klassen" 2>&1)"

# --- #260 AC-27: alle Klassen nacheinander, Gesamturteil ---
# gesamt <name> <erwarteter Exit> <codes der drei Klassen> <erwartete Zeile der Übersicht>
gesamt() {
  local out ist gefahren
  CODES="$3"; : >"$TMP/gefahren"
  out=$(
    eine_fahrt() { # Attrappe: merkt sich den Filter, liefert den n-ten Code
      echo "$1" >>"$TMP/gefahren"
      return "$(echo "$CODES" | cut -d' ' -f"$(wc -l <"$TMP/gefahren" | tr -d ' ')")"
    }
    alle_fahren "$TMP/klassen" 2>&1
  ); ist=$?
  gefahren=$(tr '\n' ' ' <"$TMP/gefahren")
  [ "$ist" -eq "$2" ]; check "$1: Exit $2" $? "Exit $ist: $out"
  [ "$gefahren" = "KettenprobeAUITests/ KettenprobeBUITests/ KettenprobeCUITests/ " ]
  check "$1: jede ganze Klasse genau einmal gefahren" $? "gefahren: $gefahren"
  printf '%s\n' "$out" | grep -qF -- "$4"; check "$1: Übersicht nennt „${4}“" $? "$out"
}
gesamt "alle bestanden" 0 "0 0 0" "KettenprobeCUITests: BESTANDEN"
gesamt "erste rot, übrige laufen weiter" 1 "1 0 0" "KettenprobeAUITests: NICHT BESTANDEN (Exit 1)"
gesamt "letzte rot" 1 "0 0 1" "KettenprobeCUITests: NICHT BESTANDEN (Exit 1)"
gesamt "Aufbau einer Klasse gescheitert" 2 "0 2 0" "KettenprobeBUITests: NICHT BESTANDEN (Exit 2)"
gesamt "nur ein Video fehlt" 3 "0 3 0" "KettenprobeBUITests: NICHT BESTANDEN (Exit 3)"
gesamt "rote Tests wiegen mehr als Video und Aufbau" 1 "3 1 2" "KettenprobeBUITests: NICHT BESTANDEN (Exit 1)"
alle_fahren "$TMP/leer" >/dev/null 2>&1; [ $? -eq 2 ]; check "keine gefundene Klasse endet mit 2" $? "anderer Exit-Code"

# Nach jeder Fahrt sind Prozesse und Sperren frei: sonst hielte die nächste Klasse die eigene Sperre für eine fremde.
aufraeumen_ist() {
  (
    fahrt_ablauf() { mkdir "$TMP/sperre" || return 9; genommen="$TMP/sperre"; sleep 60 & dienst_pid=$!; echo "$dienst_pid" >"$TMP/pid"; return 1; }
    set -m
    eine_fahrt A/; a=$?
    eine_fahrt B/; b=$?
    [ "$a" -eq 1 ] && [ "$b" -eq 1 ] && [ -z "$genommen$dienst_pid$lauf_pid$video_pid" ] && [ ! -e "$TMP/sperre" ] && ! kill -0 "$(cat "$TMP/pid")"
  ) >/dev/null 2>&1
}
aufraeumen_ist; check "Sperren und Prozesse sind nach jeder Fahrt frei, der Exit-Code bleibt" $? "Reste nach der Fahrt"

# Aufrufe, die 0 Tests ausführen würden, scheitern vor jeder Sperre und jedem Simulator.
for aufruf in KettenprobeMeditationUITests test_ohne_klasse A/b/c; do
  "$SCRIPT" "$aufruf" >/dev/null 2>&1; [ $? -eq 2 ]; check "falscher Aufruf „${aufruf}“ endet mit 2" $? "anderer Exit-Code"
done

# --- #267 AC-17: auch der Rückweg der Gewohnheiten hat ein Soll (heißt nicht Kettenprobe*, fehlt darum in testklassen) ---
k=RueckwegGewohnheitenUITests
ist=$(grep -cE '^[[:space:]]*func test' "LeanHealthTimerUITests/$k.swift"); soll=$(soll_tests "$k" 2>/dev/null)
[ -n "$soll" ] && [ "$soll" = "$ist" ]; check "Soll von $k entspricht der Datei" $? "Soll „${soll}“, in der Datei $ist"
erwarte "Rückweg: eine Prüfung weniger als in der Datei" 1 "Testzahl von $k: Soll $ist, Ist $((ist-1))" "$(zahl_log $((ist-1)))" "" "$k/"

echo "---"
echo "Executed $((PASS+FAIL)) checks, $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
