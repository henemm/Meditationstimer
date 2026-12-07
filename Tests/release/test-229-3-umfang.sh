#!/usr/bin/env bash
# Prüfskript für #235 (#229 Schnitt 3, Wirkungsnachweis Meditation samt Sperrbildschirm), AC-S3-9, AC-S3-11, AC-S3-12: Umfang und Bestand.
# Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md, Scope-Tabelle und „Nicht anfassen (Tabu)“. Muster: Tests/release/test-229-0-umfang.sh.
# Zählt per `git diff --numstat` gegen BASE (Standard origin/main) die App-Dateien der Scope-Tabelle (Tests, Contracts, server,
# Scripts, DOCS zählen nicht). Scheitert bei mehr als 250 Zeilen, mehr als 5 geänderten App-Dateien (jede geänderte Swift-Datei unter
# "Meditationstimer iOS/", "MeditationstimerWidget/" oder "Services/" außerhalb der Liste zählt), Diff in Tabu-Dateien, neuer
# Berechtigung, neuem sichtbaren Text, neuer Audio-Datei, einem Rest von `liveActivityEndDate` in App-Code und Tests sowie bei
# erzwungener Sprache oder festen deutschen Texten in den Meditations-UI-Klassen.
set -u
cd "$(dirname "$0")/../.."
BASE="${BASE:-origin/main}"
LIMIT=250
MAX_FILES=5
FAILED=0

APP_FILES=(
  "Meditationstimer iOS/Tabs/AtemView.swift"
  "Meditationstimer iOS/LiveActivityController.swift"
  "Meditationstimer iOS/MeditationActivityAttributes.swift"
  "MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift"
)
# Tabu laut Spec: ohne Diff gegen BASE (auch nicht neu angelegt).
UNCHANGED=(
  "server/test/kette.ts"
  "server/test/kette-geruest.test.ts"
  "LeanHealthTimerUITests/ChainDelivery.swift"
  "LeanHealthTimerUITests/KetteUITestCase.swift"
  "Meditationstimer iOS/Tabs/WorkoutProgramsView.swift"
  "server/test/vertrag.test.ts"
  "Scripts/test-vertrag.sh"
  "LeanHealthTimerUITests/LoeschenRueckfrageUITests.swift"
  "LeanHealthTimerUITests/ReminderListUITests.swift"
  "LeanHealthTimerUITests/ReminderLieferungUITests.swift"
  "LeanHealthTimerUITests/DeleteConfirmHelper.swift"
  "LeanHealthTimerUITests/HealthSheetHelper.swift"
  "server/src"
)
UNCHANGED_GLOBS=(
  "Contracts/deliveries/vertrag/s1-*.json"
  "Contracts/deliveries/vertrag/zusatz-s1-*.json"
  "Contracts/deliveries/vertrag/s10-*.json"
  "Contracts/deliveries/valid/*"
  "Contracts/deliveries/invalid/*"
  "LeanHealthTimerUITests/Reminder*"
  "LeanHealthTimerTests/Reminder*"
  "LeanHealthTimerTests/ClaudeReminder*"
  "LeanHealthTimerTests/SmartReminderEngine*"
)
# Seiteneffekte (AC-S3-12): keine Berechtigung, kein sichtbarer Text.
NO_SIDE_EFFECT=(
  "Meditationstimer-iOS-Info.plist"
  "MeditationstimerWidget/Info.plist"
  "Meditationstimer iOS/Localizable.xcstrings"
)
# AC-S3-11: Sprache und feste Texte in den Meditations-UI-Klassen.
LANG_FILES=(
  "LeanHealthTimerUITests/MeditationSatzUITests.swift"
  "LeanHealthTimerUITests/MeditationSperrbildschirmUITests.swift"
  "LeanHealthTimerUITests/KetteMeditationAnzeigeUITests.swift"
  "LeanHealthTimerUITests/KetteMeditationAblaufUITests.swift"
  "LeanHealthTimerUITests/KetteMeditationKlangUITests.swift"
  "LeanHealthTimerUITests/KetteMeditationNeustartUITests.swift"
  "LeanHealthTimerUITests/KetteMeditationAendernUITests.swift"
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
changed_or_new() { { git diff --name-only "$BASE" -- "$@"; git ls-files --others --exclude-standard -- "$@"; } | sort -u; }

# ---------- Umfang App-Code ----------
total=0
for f in "${APP_FILES[@]}"; do
  n="$(lines_of "$f")"
  echo "     $n  $f"
  total=$((total + n))
done
echo "     App-Code gesamt: $total Zeilen (Grenze $LIMIT)"
[ "$total" -gt 0 ] && ok "App-Code geändert" || fail "kein App-Code geändert (Kennungen, Klang, contentState, Zeit-Text fehlen noch)"
[ "$total" -le "$LIMIT" ] && ok "Umfang höchstens $LIMIT Zeilen" || fail "Umfang $total Zeilen über der Grenze $LIMIT"

changed="$(changed_or_new "Meditationstimer iOS" MeditationstimerWidget Services | grep '\.swift$')"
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

# ---------- Tabu ----------
for f in "${UNCHANGED[@]}"; do
  hits="$(changed_or_new "$f")"
  if [ -n "$hits" ]; then fail "Diff in $f (Tabu): $(echo "$hits" | tr '\n' ' ')"; else ok "unverändert: $f"; fi
done
for g in "${UNCHANGED_GLOBS[@]}"; do
  hits="$(changed_or_new "$g")"
  if [ -n "$hits" ]; then fail "Diff in $g (Tabu): $(echo "$hits" | tr '\n' ' ')"; else ok "unverändert: $g"; fi
done

# ---------- Seiteneffekte ----------
for f in "${NO_SIDE_EFFECT[@]}"; do
  if [ -n "$(git diff --numstat "$BASE" -- "$f")" ]; then fail "Diff in $f (keine Berechtigung, kein sichtbarer Text)"; else ok "unverändert: $f"; fi
done
audio="$(changed_or_new . | grep -Ei '\.(caf|mp3|wav|m4a|aiff?)$')"
[ -z "$audio" ] && ok "keine neue oder geänderte Audio-Datei" || fail "Audio-Datei geändert: $(echo "$audio" | tr '\n' ' ')"
if [ -n "$(git diff --numstat "$BASE" -- server/package.json server/package-lock.json)" ]; then fail "Abhängigkeiten des Dienstes geändert"; else ok "keine neue Abhängigkeit"; fi

# ---------- AC-S3-9: toter Rest liveActivityEndDate ----------
rest="$(grep -rln 'liveActivityEndDate' "Meditationstimer iOS" MeditationstimerWidget Services LeanHealthTimerTests LeanHealthTimerUITests Tests 2>/dev/null | grep -v '^Tests/release/test-229-3-umfang.sh$')"
[ -z "$rest" ] && ok "liveActivityEndDate in App-Code und Tests: 0 Funde" || fail "liveActivityEndDate noch vorhanden in: $(echo "$rest" | tr '\n' ' ')"

# ---------- AC-S3-11: keine erzwungene Sprache, keine festen deutschen Texte ----------
for f in "${LANG_FILES[@]}"; do
  if [ ! -f "$f" ]; then fail "$f fehlt"; continue; fi
  grep -qE 'AppleLanguages|AppleLocale' "$f" && fail "$f erzwingt die Sprache (AppleLanguages/AppleLocale)" || ok "$f erzwingt keine Sprache"
  # Kommentarzeilen zählen nicht; „Abschnitt n von m“ in jeder Schreibweise (auch mit Interpolation).
  found="$(grep -nE '"(Start|Beenden|Löschen)"|"Abschnitt [^"]* von' "$f" | grep -vE '^[0-9]+:[[:space:]]*//' | head -5)"
  [ -z "$found" ] && ok "$f ohne feste Texte Start/Beenden/Löschen/Abschnitt" || fail "$f sucht feste deutsche Texte: $(echo "$found" | tr '\n' ' ')"
done

# ---------- Dienst-Kette (Existenz) ----------
[ -f "server/test/kette-meditation.test.ts" ] && ok "server/test/kette-meditation.test.ts vorhanden" || fail "server/test/kette-meditation.test.ts fehlt"
n_pairs="$(ls Contracts/deliveries/vertrag/s2-*.json Contracts/deliveries/vertrag/s4-*.json Contracts/deliveries/vertrag/s5-*.json Contracts/deliveries/vertrag/s11-*.json Contracts/deliveries/vertrag/zusatz-s2-*.json Contracts/deliveries/vertrag/zusatz-s4-*.json Contracts/deliveries/vertrag/zusatz-s5-*.json 2>/dev/null | wc -l | tr -d ' ')"
[ "$n_pairs" -eq 14 ] && ok "14 Meditations-Paare unter Contracts/deliveries/vertrag/" || fail "$n_pairs statt 14 Meditations-Paare"

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
