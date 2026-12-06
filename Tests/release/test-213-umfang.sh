#!/usr/bin/env bash
# Prüfskript für #213 (S8 Karte füllt sich aus der Quelle), AC-9: Umfang des App-Codes.
# Spec: DOCS/specs/features/feature-213-karte-quelle.md, Scope-Tabelle. Muster: Tests/release/test-testflight-config.sh.
# Zählt per `git diff --numstat` gegen BASE (Standard origin/main) nur die App-Dateien der Scope-Tabelle (Tests, Contracts,
# server und DOCS zählen nicht). Scheitert bei mehr als 250 Zeilen, bei Diff in den unveränderten Dateien oder wenn eine
# Pflichtdatei der Scope-Tabelle fehlt (ChallengeSource liegt in Services/ChallengeProgress.swift).
set -u
cd "$(dirname "$0")/../.."
BASE="${BASE:-origin/main}"
LIMIT=250
FAILED=0

APP_FILES=(
  "Meditationstimer iOS/Models/ClaudeDelivery.swift"
  "Meditationstimer iOS/Models/ClaudeApply.swift"
  "Meditationstimer iOS/Models/ClaudeStore.swift"
  "Meditationstimer iOS/Models/ClaudeTrackerGateway.swift"
  "Services/ChallengeProgress.swift"
  "Meditationstimer iOS/Tracker/ChallengeTodayCard.swift"
  "Meditationstimer iOS/Tabs/TrackerTab.swift"
  "Services/TrackerModels.swift"
  "Meditationstimer iOS/Meditationstimer_iOSApp.swift"
)
UNCHANGED=(
  "Services/TrackerSchema.swift"
  "Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift"
  "Services/TrackerDayEntries.swift"
  "Services/ChallengeStages.swift"
)

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "ok   $1"; }

# Neue (noch nicht versionierte) Datei zählt mit ihren Zeilen.
lines_of() {
  local f="$1" a d
  if git ls-files --error-unmatch -- "$f" >/dev/null 2>&1 || git cat-file -e "$BASE:$f" 2>/dev/null; then
    read -r a d _ < <(git diff --numstat "$BASE" -- "$f" | head -1; echo "0 0 -")
    echo $(( ${a:-0} + ${d:-0} ))
  elif [ -f "$f" ]; then
    wc -l < "$f" | tr -d ' '
  else
    echo 0
  fi
}

total=0
for f in "${APP_FILES[@]}"; do
  n="$(lines_of "$f")"
  echo "     $n  $f"
  total=$((total + n))
done
echo "     App-Code gesamt: $total Zeilen (Grenze $LIMIT)"

grep -q "enum ChallengeSource" "Services/ChallengeProgress.swift" 2>/dev/null && ok "ChallengeSource in Services/ChallengeProgress.swift" || fail "ChallengeSource fehlt in Services/ChallengeProgress.swift"
[ "$total" -gt 0 ] && ok "App-Code geändert" || fail "kein App-Code geändert (Feature fehlt noch)"
[ "$total" -le "$LIMIT" ] && ok "Umfang höchstens $LIMIT Zeilen" || fail "Umfang $total Zeilen über der Grenze $LIMIT"

for f in "${UNCHANGED[@]}"; do
  if [ -n "$(git diff --numstat "$BASE" -- "$f")" ]; then fail "Diff in $f (muss unverändert bleiben)"; else ok "unverändert: $f"; fi
done

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
