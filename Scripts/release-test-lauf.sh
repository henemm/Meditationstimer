#!/usr/bin/env bash
#
# release-test-lauf.sh - führt einen Release-Shelltest aus und hängt eine Zusammenfassung im XCTest-Format an
#
# VERWENDUNG:
#   ./Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh [args] > <ausgabe>.txt 2>&1
#
# Grund (#241): Die Release-Shelltests unter Tests/release/ melden je Prüfung „OK   …“ bzw. „FAIL …“ und am Ende
# „ALLE PRÜFUNGEN BESTANDEN“. Das Qualitätstor des Workflows (qa_gate.py, validate_test_output) erkennt dieses Format nicht
# als Testausgabe. Dieses Skript ändert weder Test noch Tor: Es reicht die Ausgabe gekennzeichnet durch (Präfix „│ “, siehe
# unten) und hängt danach eine Zeile „Executed N tests, with M failures“ an, die das Tor als XCTest-Zusammenfassung auswertet.
#
# Zählweise (wahrheitsgemäß): N = Zeilen, die mit „OK “ oder „FAIL “ beginnen (auch klein: „ok “, „fail “); M = Zeilen, die mit „FAIL “/„fail “ beginnen.
# Endet das Testskript mit Exit ≠ 0, ist M mindestens 1 (auch ohne FAIL-Zeile) und das Skript endet mit demselben Exit-Code.
# N = 0 heißt: nichts geprüft; das gilt als rot (Exit 1, falls das Testskript selbst 0 lieferte).
#
# Grenzen: Gezählt werden nur Ergebniszeilen am Zeilenanfang im Format der Release-Tests. Eingerückte Detailzeilen zählen
# nicht. Ein Test, der sein Ergebnis anders meldet, wird mit N = 0 rot. Das Skript bewertet nur das Format, nicht den
# Inhalt der Prüfungen.
set -uo pipefail

if [ $# -lt 1 ]; then
  echo "Aufruf: $0 <testskript> [args]" >&2
  exit 2
fi

ausgabe="$(mktemp "${TMPDIR:-/tmp}/release-test-lauf.XXXXXX")" || exit 2
trap 'rm -f "$ausgabe"' EXIT

# Durchreichen mit Kennzeichnung (F005): Jede Zeile des Tests bekommt das Präfix „│ “, und „Executed <Zahl>“ wird zu
# „Executed: <Zahl>“. So trifft keine Zeile aus dem Test die Muster des Tors (XCTest-Zusammenfassung, zeilengebundene
# Swift-Testing-Zeilen); nur die eigene Schlusszeile unten zählt. Gezählt wird aus der unveränderten Ausgabe.
bash "$@" 2>&1 | tee "$ausgabe" | sed -E 's/Executed ([0-9])/Executed: \1/g; s/^/│ /'
code=${PIPESTATUS[0]}

ok=$(grep -cE '^(OK|ok) ' "$ausgabe")
fail=$(grep -cE '^(FAIL|fail) ' "$ausgabe")
n=$((ok + fail))
m=$fail
if [ "$code" -ne 0 ] && [ "$m" -eq 0 ]; then m=1; fi
if [ "$n" -lt "$m" ]; then n=$m; fi

echo
echo "Zusammenfassung ($1, Exit $code): $ok OK, $fail FAIL"
echo "Executed $n tests, with $m failures"
if [ "$code" -eq 0 ] && [ "$ok" -eq 0 ] && [ "$fail" -eq 0 ]; then
  echo "Befund: keine Ergebniszeile (OK/FAIL) gefunden, nichts geprüft."
  exit 1
fi
if [ "$code" -eq 0 ] && [ "$m" -gt 0 ]; then
  exit 1
fi
exit "$code"
