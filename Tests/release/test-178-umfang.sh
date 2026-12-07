#!/usr/bin/env bash
# Prüfskript für #178 (S10 Erinnerung an jedem Inhalt), AC-9: Umfang des App-Codes.
# Spec: DOCS/specs/features/feature-178-erinnerung.md, Scope-Tabelle. Muster: Tests/release/test-213-umfang.sh.
# Zählt per `git diff --numstat` gegen BASE (Standard origin/main) die hinzugefügten Zeilen der App-Dateien (Löschen, Tests,
# Contracts, server und DOCS zählen nicht). Scheitert bei mehr als 250 Zeilen, bei Diff in den unveränderten Dateien,
# wenn die Auswahlliste (ReminderTargetPicker.swift) noch existiert oder Localizable.xcstrings neue Texte hat.
set -u
cd "$(dirname "$0")/../.."
BASE="${BASE:-origin/main}"
LIMIT=250
FAILED=0

APP_FILES=(
  "Meditationstimer iOS/Models/ClaudeDelivery.swift"
  "Meditationstimer iOS/Models/ClaudeApply.swift"
  "Meditationstimer iOS/SmartReminderEngine.swift"
  "Meditationstimer iOS/Models/SessionDiary.swift"
  "Meditationstimer iOS/Models/ReminderRoute.swift"
  "Meditationstimer iOS/Models/SmartReminder.swift"
  "Meditationstimer iOS/ContentView.swift"
  "Meditationstimer iOS/Tracker/ChallengeTodayCard.swift"
  "Meditationstimer iOS/SmartRemindersView.swift"
  "Meditationstimer iOS/Meditationstimer_iOSApp.swift"
)
UNCHANGED=(
  "Services/TrackerSchema.swift"
  "Services/TrackerModels.swift"
  "Meditationstimer iOS/Models/FlowSpec.swift"
  "Meditationstimer iOS/Localizable.xcstrings"
)

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "ok   $1"; }

# Hinzugefügte Zeilen; eine neue (noch nicht versionierte) Datei zählt mit allen Zeilen.
added_of() {
  local f="$1" a
  if git ls-files --error-unmatch -- "$f" >/dev/null 2>&1 || git cat-file -e "$BASE:$f" 2>/dev/null; then
    read -r a _ < <(git diff --numstat "$BASE" -- "$f" | head -1; echo "0 0 -")
    echo "${a:-0}"
  elif [ -f "$f" ]; then
    wc -l < "$f" | tr -d ' '
  else
    echo 0
  fi
}

total=0
for f in "${APP_FILES[@]}"; do
  n="$(added_of "$f")"
  echo "     $n  $f"
  total=$((total + n))
done
echo "     App-Code gesamt: $total hinzugefügte Zeilen (Grenze $LIMIT)"

[ "$total" -gt 0 ] && ok "App-Code geändert" || fail "kein App-Code geändert (Feature fehlt noch)"
[ "$total" -le "$LIMIT" ] && ok "Umfang höchstens $LIMIT Zeilen" || fail "Umfang $total Zeilen über der Grenze $LIMIT"
[ ! -e "Meditationstimer iOS/Views/ReminderTargetPicker.swift" ] && ok "Auswahlliste entfernt" || fail "ReminderTargetPicker.swift besteht noch"

for f in "${UNCHANGED[@]}"; do
  if [ -n "$(git diff --numstat "$BASE" -- "$f")" ]; then fail "Diff in $f (muss unverändert bleiben)"; else ok "unverändert: $f"; fi
done

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
