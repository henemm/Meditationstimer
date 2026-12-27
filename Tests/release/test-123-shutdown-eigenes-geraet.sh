#!/usr/bin/env bash
# #123: Scripts/run-uitests.sh darf nie alle Simulatoren herunterfahren (stört parallele Sitzungen auf eigenen Geräten),
# sondern nur das aufgelöste eigene Gerät ($SIMULATOR_ID). Reine Quelltextprüfung, ohne Simulator.
# Aufruf: ./Tests/release/test-123-shutdown-eigenes-geraet.sh   (Exit 0 = grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
F=Scripts/run-uitests.sh
FAIL=0
if grep -nE 'simctl[[:space:]]+shutdown[[:space:]]+all' "$F"; then
  echo "FAIL: $F enthält 'simctl shutdown all'"; FAIL=1
else echo "PASS: kein 'shutdown all'"; fi
N=$(grep -cE 'simctl[[:space:]]+shutdown[[:space:]]+"\$SIMULATOR_ID"' "$F")
if [ "$N" -ge 2 ]; then echo "PASS: $N Aufrufe fahren nur \$SIMULATOR_ID herunter"
else echo "FAIL: erwartet >= 2 Aufrufe 'simctl shutdown \"\$SIMULATOR_ID\"', gefunden $N"; FAIL=1; fi
echo "Executed 2 tests, with $FAIL failures"
exit $FAIL
