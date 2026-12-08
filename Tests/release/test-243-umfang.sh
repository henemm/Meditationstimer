#!/usr/bin/env bash
# Prüfskript für #243 (S10c Erinnerung dauerhaft: Leiter von Einmal-Anfragen nach „erledigt“), Abschluss und Grenzen.
# Spec: DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md, Scope und Test Plan. Muster: Tests/release/test-238-umfang.sh.
# Zählt per `git diff --numstat` gegen BASE (Standard origin/main) die hinzugefügten Zeilen der zwei App-Dateien (Löschen,
# Tests, Contracts, server und DOCS zählen nicht). Scheitert bei mehr als 250 Zeilen, ohne App-Änderung, bei Diff in den
# unveränderten Dateien, bei fehlendem Beispielpaar oder fehlendem Leiter-Absatz im Vertrag.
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
  "Services/TrackerModels.swift"
  "Meditationstimer-iOS-Info.plist"
  "Meditationstimer iOS/Localizable.xcstrings"
  "DOCS/vertrag/felder.json"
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

# Sonst kein App-Code: Swift-Dateien unter „Meditationstimer iOS/“, Services/, Watch und Widget nur die zwei App-Dateien
other="$(git diff --name-only "$BASE" -- '*.swift' | grep -vE '^(LeanHealthTimerTests|LeanHealthTimerUITests)/' \
  | grep -vxF "${APP_FILES[0]}" | grep -vxF "${APP_FILES[1]}" | head -3)"
[ -z "$other" ] && ok "keine weitere App-Datei geändert" || fail "weitere App-Datei geändert: $(printf '%s' "$other" | tr '\n' ' ')"

for f in "${UNCHANGED[@]}"; do
  if [ -n "$(git diff --numstat "$BASE" -- "$f")" ]; then fail "Diff in $f (muss unverändert bleiben)"; else ok "unverändert: $f"; fi
done

# Beispielpaare (Lieferprobe zuerst): input und delivery, step S10c
for n in s10c-abendruhe-taeglich s10c-sechs-taeglich; do
  f="Contracts/deliveries/vertrag/$n.json"
  if [ -f "$f" ] && grep -q '"input"' "$f" && grep -q '"delivery"' "$f" && grep -q '"step": "S10c"' "$f"; then
    ok "Paar vorhanden: $f"
  else
    fail "Paar fehlt oder unvollständig: $f"
  fi
done

# Neue Testdatei liegt im synchronisierten Testordner
[ -f "LeanHealthTimerTests/ReminderLeiterTests.swift" ] && ok "ReminderLeiterTests.swift vorhanden" || fail "ReminderLeiterTests.swift fehlt"

# UI-Tests: keine erzwungene Sprache, keine festen Texte, kein handgeschriebener Umschlag, kein Überspringen
f="LeanHealthTimerUITests/ReminderLieferungUITests.swift"
for pat in '-AppleLanguages' 'label ==' 'staticTexts["' 'hhhaven.delivery' 'XCTSkip'; do
  hits="$(grep -nF -- "$pat" "$f" | head -1)"
  [ -z "$hits" ] || fail "$(basename "$f"): enthält „$pat“ ($(printf '%s' "$hits" | cut -c1-80))"
done
grep -qF 'vertrag/s10c-abendruhe-taeglich.json' "$f" && ok "$(basename "$f"): Lieferprobe aus vertrag/s10c" || fail "$(basename "$f"): Lieferprobe s10c fehlt"

# Vertrag: Leiter-Absatz (Entscheidung 8)
grep -qF "Leiter (S10c, #243)" DOCS/vertrag/lieferformat.md && ok "lieferformat.md: Leiter-Absatz" || fail "lieferformat.md: Leiter-Absatz fehlt"

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
