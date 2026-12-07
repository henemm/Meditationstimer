#!/usr/bin/env bash
# Prüfskript für #238 (S10b Erinnerung: Folgewoche nach „erledigt“), AC-4, AC-6, AC-7, AC-8.
# Spec: DOCS/specs/features/feature-238-s10b-erinnerung.md, Scope und Test Plan. Muster: Tests/release/test-178-umfang.sh.
# Zählt per `git diff --numstat` gegen BASE (Standard origin/main) die hinzugefügten Zeilen der zwei App-Dateien (Löschen,
# Tests, Contracts, server und DOCS zählen nicht). Scheitert bei mehr als 250 Zeilen, bei Diff in den unveränderten Dateien,
# bei XCTSkip in ReminderLieferungUITests, bei erzwungener Sprache, festen Texten oder handgeschriebenem Lieferumschlag
# in den drei Erinnerungs-UI-Testdateien.
set -u
cd "$(dirname "$0")/../.."
BASE="${BASE:-origin/main}"
LIMIT=250
FAILED=0

APP_FILES=(
  "Meditationstimer iOS/SmartReminderEngine.swift"
  "Meditationstimer iOS/SmartRemindersView.swift"
)
UNCHANGED=(
  "Services/TrackerSchema.swift"
  "Meditationstimer-iOS-Info.plist"
  "Meditationstimer iOS/Localizable.xcstrings"
)
UI_FILES=(
  "LeanHealthTimerUITests/ReminderLieferungUITests.swift"
  "LeanHealthTimerUITests/ReminderListUITests.swift"
  "LeanHealthTimerUITests/ReminderTapUITests.swift"
)

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "ok   $1"; }

git rev-parse --verify -q "$BASE" >/dev/null || { echo "FAIL Basis $BASE unbekannt"; exit 1; }

total=0
for f in "${APP_FILES[@]}"; do
  read -r n _ < <(git diff --numstat "$BASE" -- "$f" | head -1; echo "0 0 -")
  n="${n:-0}"
  echo "     $n  $f"
  total=$((total + n))
done
echo "     App-Code gesamt: $total hinzugefügte Zeilen (Grenze $LIMIT)"

[ "$total" -gt 0 ] && ok "App-Code geändert" || fail "kein App-Code geändert (Feature fehlt noch)"
[ "$total" -le "$LIMIT" ] && ok "Umfang höchstens $LIMIT Zeilen" || fail "Umfang $total Zeilen über der Grenze $LIMIT"

for f in "${UNCHANGED[@]}"; do
  if [ -n "$(git diff --numstat "$BASE" -- "$f")" ]; then fail "Diff in $f (muss unverändert bleiben)"; else ok "unverändert: $f"; fi
done

# AC-6: kein Überspringen nahe Mitternacht
if grep -n "XCTSkip" "LeanHealthTimerUITests/ReminderLieferungUITests.swift" >/dev/null; then
  fail "XCTSkip in ReminderLieferungUITests.swift"
else
  ok "kein XCTSkip in ReminderLieferungUITests.swift"
fi

# AC-8 und AC-4: keine erzwungene Sprache, keine festen Texte, kein handgeschriebener Umschlag
for f in "${UI_FILES[@]}"; do
  [ -f "$f" ] || { fail "fehlt: $f"; continue; }
  for pat in '-AppleLanguages' 'label ==' 'staticTexts["' 'hhhaven.delivery'; do
    hits="$(grep -nF -- "$pat" "$f" | head -3)"
    if [ -n "$hits" ]; then fail "$(basename "$f"): enthält „$pat“ ($(printf '%s' "$hits" | head -1 | cut -c1-80))"; fi
  done
  grep -qF 'vertrag/' "$f" && ok "$(basename "$f"): lädt Paare aus vertrag/" || fail "$(basename "$f"): lädt keine Paare aus vertrag/"
  grep -qF '"valid/' "$f" && fail "$(basename "$f"): lädt noch Kopien aus valid/" || true
done

# AC-4: die 13 Paare existieren unter vertrag/ (Paar: input und delivery)
for n in s10b-zazen-25-2000 s10b-kraft-zu-hause-folgewoche s10b-schlaf-check-taeglich \
         reminder-wirkung-uhrzeit-a reminder-wirkung-uhrzeit-b reminder-wirkung-wochentage-a reminder-wirkung-wochentage-b \
         reminder-wirkung-text-a reminder-wirkung-text-b reminder-wirkung-ziel-meditation reminder-wirkung-ziel-atem \
         reminder-wirkung-ziel-workout reminder-wirkung-ziel-karte; do
  f="Contracts/deliveries/vertrag/$n.json"
  if [ -f "$f" ] && grep -q '"input"' "$f" && grep -q '"delivery"' "$f"; then :; else fail "Paar fehlt oder unvollständig: $f"; fi
done
ok "13 Paare unter Contracts/deliveries/vertrag/ geprüft"

# Vertrag: Folgewoche-Absatz (Entscheidung 12)
grep -qF "derselbe Wochentag der Folgewoche bleibt geplant" DOCS/vertrag/lieferformat.md \
  && ok "lieferformat.md: Folgewoche-Absatz" || fail "lieferformat.md: Folgewoche-Absatz fehlt"

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
