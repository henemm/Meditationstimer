#!/bin/bash
# #229 AC-9/AC-33: listet jede echte Uhr in den betroffenen UI-Test-Dateien; Exit 1 bei einer nicht eingeordneten Stelle.
cd "$(git rev-parse --show-toplevel)/LeanHealthTimerUITests" || exit 2
F="KetteZielStufeUITests.swift ChallengeQuelleUITests.swift KarteWocheUITests.swift KetteUITestCase.swift KetteUITestCase+Tracker.swift ChainDelivery.swift"
offen=0; n=0
while IFS= read -r z; do
  n=$((n+1))
  case "$z" in
    *"func jetzt() -> Date { Date() }"*) a="Herleitung der festen Zeitpunkte" ;;
    *"referenzZeit ?? Date()"*|*"festeUhr ?? Date()"*) a="Rueckfall nur ohne feste Uhr" ;;
    *deadline*) a="Wartezeit (Zeitablauf), keine Testverzweigung" ;;
    *) a="NICHT EINGEORDNET"; offen=$((offen+1)) ;;
  esac
  echo "[$a] $z"
done < <(grep -nE 'Date\(\)|Date\.now|timeIntervalSinceNow' $F)
h=$(grep -nE 'hour *(>=|<=|<|>) *[0-9]+|component\(\.hour' $F | wc -l | tr -d ' ')
echo "STELLEN=$n NICHT_EINGEORDNET=$offen STUNDENVERZWEIGUNGEN=$h"
[ "$n" -gt 0 ] && [ "$offen" -eq 0 ] && [ "$h" -eq 0 ]
