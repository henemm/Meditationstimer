#!/usr/bin/env bash
# Prüfskript für #233 (S12 Schnitt 1, Wirkungsnachweis Gewohnheiten): Umfang, "Nicht anfassen" und Tabelle "Angabe -> Wirkungstest".
# Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md (AC-G9, AC-G24, AC-G25, Annahme O7). Muster: Tests/release/test-229-0-umfang.sh.
# Aufruf: ./Tests/release/test-233-umfang.sh   (Exit 0 = alles grün; BASE=<ref> überschreibt origin/main)
#
# Prüft
#  1. App-Code (Swift unter "Meditationstimer iOS/" und "Services/") gegen BASE: höchstens 250 Zeilen (Zugaben plus Löschungen),
#     höchstens 5 Dateien; Tests, Contracts, server, Scripts, DOCS zählen nicht. Localizable.xcstrings ohne Diff (AC-G25).
#  2. Dateien aus "Nicht anfassen" (S10 #178 läuft parallel) und Contracts/deliveries/valid/ (D7) ohne Diff gegen BASE.
#  3. Tabelle "Angabe -> Wirkungstest" der Spec (je Werkzeug): keine leere Spalte, kein "fehlt" in der Spalte der Wirkung, und jeder
#     in der Spalte "Ebene und Test" in Backticks genannte Testname kommt wörtlich in den Testdateien vor
#     (server/test/, Contracts/validator/test/, LeanHealthTimerUITests/, LeanHealthTimerTests/). Namen der Form testXyz werden in
#     Swift-Dateien nur als Funktionsdefinition (func testXyz) gezählt, in TypeScript-Dateien wörtlich; Dateinamen zählen, wenn
#     die Datei existiert (Zeilen mit "Z. 852"-Verweis ohne Backtick-Namen werden nur auf nichtleere Spalten geprüft, O7).
set -u
cd "$(dirname "$0")/../.."
BASE="${BASE:-origin/main}"
LIMIT=250
MAX_FILES=5
SPEC="${SPEC:-DOCS/specs/features/feature-233-wirkung-gewohnheiten.md}"
TEST_DIRS=(server/test Contracts/validator/test LeanHealthTimerUITests LeanHealthTimerTests)
FAILED=0

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "ok   $1"; }

# --- 1. Umfang App-Code -------------------------------------------------------------------------------------------
total=0; count=0
changed="$( { git diff --name-only "$BASE" -- "Meditationstimer iOS" Services; git ls-files --others --exclude-standard -- "Meditationstimer iOS" Services; } | grep '\.swift$' | sort -u)"
while IFS= read -r f; do
  [ -z "$f" ] && continue
  count=$((count + 1))
  if git cat-file -e "$BASE:$f" 2>/dev/null; then
    n="$(git diff --numstat "$BASE" -- "$f" | awk '{s += $1 + $2} END {print s + 0}')"
  else
    n="$(wc -l < "$f" | tr -d ' ')"
  fi
  echo "     $n  $f"
  total=$((total + n))
done <<< "$changed"
echo "     App-Code gesamt: $total Zeilen in $count Dateien (Grenze $LIMIT Zeilen, $MAX_FILES Dateien)"
[ "$total" -le "$LIMIT" ] && ok "App-Code höchstens $LIMIT Zeilen" || fail "App-Code $total Zeilen über der Grenze $LIMIT"
[ "$count" -le "$MAX_FILES" ] && ok "höchstens $MAX_FILES App-Dateien" || fail "$count App-Dateien geändert (Grenze $MAX_FILES)"
if [ -n "$(git diff --numstat "$BASE" -- "Meditationstimer iOS/Localizable.xcstrings")" ]; then
  fail "Localizable.xcstrings geändert (AC-G25: kein neuer sichtbarer Text)"
else ok "Localizable.xcstrings unverändert"; fi

# --- 2. Nicht anfassen --------------------------------------------------------------------------------------------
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
  "Contracts/deliveries/valid"
  "LeanHealthTimerUITests/ReminderTap*"
  "LeanHealthTimerTests/ReminderTap*"
  "LeanHealthTimerTests/SmartReminderEngine*"
)
for f in "${UNCHANGED[@]}"; do
  if [ -n "$(git diff --numstat "$BASE" -- "$f")" ]; then fail "Diff in $f (muss unverändert bleiben)"; else ok "unverändert: $f"; fi
done
for g in "${UNCHANGED_GLOBS[@]}"; do
  hits="$( { git diff --name-only "$BASE" -- "$g"; git ls-files --others --exclude-standard -- "$g"; } | sort -u)"
  if [ -n "$hits" ]; then fail "Diff in $g: $(echo "$hits" | tr '\n' ' ')"; else ok "unverändert: $g"; fi
done

# --- 3. Tabelle "Angabe -> Wirkungstest" ---------------------------------------------------------------------------
if [ ! -f "$SPEC" ]; then
  fail "Spec $SPEC fehlt"
else
  # Zeilen zwischen der Überschrift und dem nächsten "## "; nur Tabellenzeilen, ohne Kopf und Trenner.
  rows="$(awk '/^## Angabe → Wirkungstest/{on=1; next} /^## /{on=0} on && /^\|/ && !/^\|---/ && !/^\| Angabe \|/' "$SPEC")"
  nrows=$(printf '%s\n' "$rows" | grep -c '^|')
  echo "     Tabellenzeilen: $nrows"
  [ "$nrows" -ge 40 ] && ok "Tabelle gefunden ($nrows Zeilen)" || fail "Tabelle \"Angabe → Wirkungstest\" nicht gefunden oder zu kurz ($nrows Zeilen)"

  has_name() { # has_name <name>: kommt der Name in den Testdateien vor?
    local name="$1" d
    for d in "${TEST_DIRS[@]}"; do
      [ -d "$d" ] || continue
      if [[ "$name" =~ ^test[A-Z][A-Za-z0-9_]*$ ]]; then
        grep -rqE --include='*.swift' "func ${name}\(" "$d" 2>/dev/null && return 0
        grep -rqF --include='*.ts' -- "$name" "$d" 2>/dev/null && return 0
      else
        grep -rqF -- "$name" "$d" 2>/dev/null && return 0
        [ -n "$(find "$d" -name "$(basename "$name")" 2>/dev/null | head -1)" ] && return 0
      fi
    done
    return 1
  }

  bad_cols=0; bad_word=0; missing=0; checked=0
  while IFS= read -r row; do
    [ -z "$row" ] && continue
    angabe="$(echo "$row" | awk -F'|' '{gsub(/^ +| +$/,"",$2); print $2}')"
    wirkung="$(echo "$row" | awk -F'|' '{gsub(/^ +| +$/,"",$3); print $3}')"
    ebene="$(echo "$row" | awk -F'|' '{gsub(/^ +| +$/,"",$4); print $4}')"
    if [ -z "$angabe" ] || [ -z "$wirkung" ] || [ -z "$ebene" ]; then
      fail "Tabellenzeile mit leerer Spalte: $row"; bad_cols=$((bad_cols + 1)); continue
    fi
    if echo "$wirkung" | grep -qiw 'fehlt'; then
      fail "Zeile \"$angabe\": Wirkung enthält \"fehlt\""; bad_word=$((bad_word + 1))
    fi
    while IFS= read -r token; do
      [ -z "$token" ] && continue
      checked=$((checked + 1))
      if ! has_name "$token"; then
        fail "Zeile \"$angabe\": Testname \"$token\" kommt in keiner Testdatei vor"; missing=$((missing + 1))
      fi
    done < <(echo "$ebene" | grep -o '`[^`]*`' | sed 's/^`//; s/`$//')
  done <<< "$rows"
  echo "     geprüfte Namen: $checked, fehlend: $missing"
  [ "$bad_cols" -eq 0 ] && ok "keine Zeile mit leerer Spalte" || true
  [ "$bad_word" -eq 0 ] && ok "keine Zeile mit \"fehlt\" in der Wirkung" || true
  [ "$missing" -eq 0 ] && ok "jeder genannte Testname kommt in den Testdateien vor" || true
fi

echo "---"
[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
