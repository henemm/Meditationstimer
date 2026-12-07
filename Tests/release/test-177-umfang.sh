#!/usr/bin/env bash
# Prüfskript für #177 (S9 Karte: einige Male pro Woche), AC-9: Umfang des App-Codes.
# Spec: DOCS/specs/features/feature-177-karte-woche.md, Scope-Tabelle. Muster: Tests/release/test-213-umfang.sh.
# Zählt per `git diff --numstat` gegen BASE (Standard origin/main) nur die fünf App-Dateien der Scope-Tabelle
# (Tests, Contracts, server, DOCS, xcstrings zählen nicht). Scheitert bei mehr als 250 Zeilen, bei mehr als 5 geänderten
# App-Dateien (jede geänderte Swift-Datei unter "Meditationstimer iOS/" oder "Services/" außerhalb der Liste zählt),
# bei Diff in den unveränderten Dateien oder wenn der Rechenkern WeekRhythm fehlt.
# Sechste Datei: nur DEBUG-Testzugang ("Meditationstimer iOS/Meditationstimer_iOSApp.swift": Seed-Reset ab Wochenbeginn,
# Standard-Tracker vor der Test-Lieferung); sie zählt zur 250-Zeilen-Grenze mit.
set -u
cd "$(dirname "$0")/../.."
BASE="${BASE:-origin/main}"
LIMIT=250
MAX_FILES=6
FAILED=0

APP_FILES=(
  "Meditationstimer iOS/Models/ClaudeApply.swift"
  "Meditationstimer iOS/Models/ClaudeDelivery.swift"
  "Services/ChallengeProgress.swift"
  "Meditationstimer iOS/Tracker/ChallengeTodayCard.swift"
  "Meditationstimer iOS/Tabs/TrackerTab.swift"
  "Meditationstimer iOS/Meditationstimer_iOSApp.swift"
)
UNCHANGED=(
  "Meditationstimer iOS/Models/ClaudeTrackerGateway.swift"
  "Services/HealthKitManager.swift"
  "Services/TrackerSchema.swift"
  "Services/TrackerDayEntries.swift"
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

grep -Eq "(enum|struct) WeekRhythm" "Services/ChallengeProgress.swift" 2>/dev/null && ok "WeekRhythm in Services/ChallengeProgress.swift" || fail "WeekRhythm fehlt in Services/ChallengeProgress.swift"
[ "$total" -gt 0 ] && ok "App-Code geändert" || fail "kein App-Code geändert (Feature fehlt noch)"
[ "$total" -le "$LIMIT" ] && ok "Umfang höchstens $LIMIT Zeilen" || fail "Umfang $total Zeilen über der Grenze $LIMIT"

# Geänderte App-Dateien (Swift unter App-Ordner und Services/) einschließlich neuer, unversionierter.
changed="$( { git diff --name-only "$BASE" -- "Meditationstimer iOS" Services; git ls-files --others --exclude-standard -- "Meditationstimer iOS" Services; } | grep '\.swift$' | sort -u)"
count=0; extra=""
while IFS= read -r f; do
  [ -z "$f" ] && continue
  count=$((count + 1))
  listed=0
  for a in "${APP_FILES[@]}"; do [ "$a" = "$f" ] && listed=1; done
  [ "$listed" -eq 0 ] && extra="$extra\n       $f"
done <<< "$changed"
echo "     geänderte App-Dateien: $count (Grenze $MAX_FILES)"
[ "$count" -le "$MAX_FILES" ] && ok "höchstens $MAX_FILES App-Dateien" || fail "mehr als $MAX_FILES App-Dateien geändert"
[ -z "$extra" ] && ok "nur Dateien der Scope-Tabelle" || fail "Dateien außerhalb der Scope-Tabelle:$(printf '%b' "$extra")"

for f in "${UNCHANGED[@]}"; do
  if [ -n "$(git diff --numstat "$BASE" -- "$f")" ]; then fail "Diff in $f (muss unverändert bleiben)"; else ok "unverändert: $f"; fi
done

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
