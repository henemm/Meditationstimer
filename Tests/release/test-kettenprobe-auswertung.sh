#!/usr/bin/env bash
# Prüft die Auswertung von Scripts/kettenprobe.sh mit Beispielprotokollen, ohne Simulator (#259, AC-9 und AC-24):
# Exit 0 nur bei N ≥ 1, 0 übersprungen, 0 rot, TEST SUCCEEDED und ohne stille Wiederholung nach „Code=64“.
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

# Aufrufe, die 0 Tests ausführen würden, scheitern vor jeder Sperre und jedem Simulator.
for aufruf in KettenprobeMeditationUITests test_ohne_klasse A/b/c; do
  "$SCRIPT" "$aufruf" >/dev/null 2>&1; [ $? -eq 2 ]; check "falscher Aufruf „${aufruf}“ endet mit 2" $? "anderer Exit-Code"
done

echo "---"
echo "Executed $((PASS+FAIL)) checks, $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
