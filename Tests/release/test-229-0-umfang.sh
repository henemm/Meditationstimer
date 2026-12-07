#!/usr/bin/env bash
# Prüfskript für #229 Schnitt 0 (S12 Wirkungsnachweis: Ketten-Gerüst und Nebenbefunde), S0-14 und S0-12: Umfang und Bestand.
# Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md, Scope-Tabelle und „Nicht anfassen“. Muster: Tests/release/test-177-umfang.sh.
# Zählt per `git diff --numstat` gegen BASE (Standard origin/main) nur die fünf App-Dateien der Scope-Tabelle
# (Tests, Contracts, server, Scripts, DOCS, xcstrings zählen nicht). Scheitert bei mehr als 250 Zeilen, bei mehr als 5 geänderten
# App-Dateien (jede geänderte Swift-Datei unter "Meditationstimer iOS/" oder "Services/" außerhalb der Liste zählt),
# bei Diff in den „Nicht anfassen“-Dateien, bei deutschem Löschtext oder erzwungener Sprache in KarteWocheUITests
# und solange das Gerüst und die Datei zu „Stille bis Tippen“ fehlen.
set -u
cd "$(dirname "$0")/../.."
BASE="${BASE:-origin/main}"
LIMIT=250
MAX_FILES=5
FAILED=0

APP_FILES=(
  "Meditationstimer iOS/Models/ClaudeTrackerGateway.swift"
  "Meditationstimer iOS/Models/ClaudeStore.swift"
  "Meditationstimer iOS/Tracker/ChallengeTodayCard.swift"
  "Meditationstimer iOS/Meditationstimer_iOSApp.swift"
  "Meditationstimer iOS/Tabs/TrackerTab.swift"
)
# S10 (#178) läuft parallel und nutzt diese Dateien mit; ohne Diff gegen BASE.
UNCHANGED=(
  "server/test/vertrag.test.ts"
  "Scripts/test-vertrag.sh"
  "server/test/mcp-reminder.test.ts"
  "LeanHealthTimerUITests/LoeschenRueckfrageUITests.swift"
  "LeanHealthTimerUITests/ReminderListUITests.swift"
  "LeanHealthTimerUITests/DeleteConfirmHelper.swift"
)
UNCHANGED_GLOBS=(
  "Contracts/deliveries/vertrag/s10-*.json"
  "LeanHealthTimerUITests/ReminderTap*"
  "LeanHealthTimerTests/ReminderTap*"
  "LeanHealthTimerTests/SmartReminderEngine*"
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

[ "$total" -gt 0 ] && ok "App-Code geändert" || fail "kein App-Code geändert (Nebenbefunde fehlen noch)"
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
[ "$count" -gt 0 ] && ok "App-Dateien geändert" || fail "keine App-Datei geändert (Nebenbefunde fehlen noch)"
[ "$count" -le "$MAX_FILES" ] && ok "höchstens $MAX_FILES App-Dateien" || fail "mehr als $MAX_FILES App-Dateien geändert"
[ -z "$extra" ] && ok "nur Dateien der Scope-Tabelle" || fail "Dateien außerhalb der Scope-Tabelle:$(printf '%b' "$extra")"

for f in "${UNCHANGED[@]}"; do
  if [ -n "$(git diff --numstat "$BASE" -- "$f")" ]; then fail "Diff in $f (muss unverändert bleiben)"; else ok "unverändert: $f"; fi
done
for g in "${UNCHANGED_GLOBS[@]}"; do
  hits="$( { git diff --name-only "$BASE" -- "$g"; git ls-files --others --exclude-standard -- "$g"; } | sort -u)"
  if [ -n "$hits" ]; then fail "Diff in $g: $(echo "$hits" | tr '\n' ' ')"; else ok "unverändert: $g"; fi
done

# S0-12: KarteWocheUITests sucht keinen deutschen Löschtext und erzwingt keine Sprache.
KARTE="LeanHealthTimerUITests/KarteWocheUITests.swift"
if [ -f "$KARTE" ]; then
  grep -q 'AppleLanguages' "$KARTE" && fail "$KARTE enthält AppleLanguages (Sprache wird erzwungen)" || ok "$KARTE erzwingt keine Sprache"
  grep -q '"Löschen"' "$KARTE" && fail "$KARTE enthält \"Löschen\" (deutscher Text statt Kennung)" || ok "$KARTE sucht kein \"Löschen\""
  grep -q 'challengeMenuDelete_' "$KARTE" && ok "$KARTE nutzt challengeMenuDelete_" || fail "$KARTE nutzt challengeMenuDelete_ nicht"
  grep -q 'challengeDeleteConfirm_' "$KARTE" && ok "$KARTE nutzt challengeDeleteConfirm_" || fail "$KARTE nutzt challengeDeleteConfirm_ nicht"
else
  fail "$KARTE fehlt"
fi

# Gerüst und Beleg-Datei (Existenz; heute rot).
[ -f "server/test/kette.ts" ] && ok "server/test/kette.ts vorhanden" || fail "server/test/kette.ts fehlt"
[ -f "Contracts/deliveries/invalid/breath-untiltap-in-silence.json" ] && ok "invalid/breath-untiltap-in-silence.json vorhanden" || fail "Contracts/deliveries/invalid/breath-untiltap-in-silence.json fehlt"
grep -q 'UITEST_SEED_DAYS_AGO' CLAUDE.md && ok "CLAUDE.md nennt UITEST_SEED_DAYS_AGO" || fail "CLAUDE.md nennt UITEST_SEED_DAYS_AGO nicht"
grep -q 'UITEST_NO_RETRY' Scripts/run-uitests.sh && grep -q 'UITEST_ITERATIONS' Scripts/run-uitests.sh && ok "run-uitests.sh kennt UITEST_NO_RETRY und UITEST_ITERATIONS" || fail "run-uitests.sh kennt UITEST_NO_RETRY/UITEST_ITERATIONS nicht"

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
