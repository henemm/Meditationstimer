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
#  4. (zweite rote Phase) AC-G-40 Kette: keine Lieferungs-Literale und keine Handbau-Helfer in den Dateien der Bereichsliste; jedes
#     Paar von S3, S6, S7, S8, S9 mit tracker_create/challenge_create trägt "delivery"; die sechs Paare der zweiten Phase sind da.
#  5. AC-G-47 keine Sprache, keine Textsuche, kein "von Claude"; AC-G-49/AC-G-48 kein XCTSkip; AC-G-51 Beleg-Logs "Executed N tests"
#     und eingecheckt; AC-G-26 je genannter UI-Klasse ein Log green-ui-<Klasse>.txt (F002); AC-G-52 kein "Grenze" ohne Testnamen in der Tabelle; AC-G-25 Oberfläche (nur Kennungen und Werte im App-Diff).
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
    if echo "$wirkung" | grep -qi 'grenze' && ! echo "$ebene" | grep -q '`[^`]*`'; then
      fail "AC-G-52 Zeile \"$angabe\": \"Grenze\" in der Wirkung ohne Testnamen in der Spalte Ebene"; bad_word=$((bad_word + 1))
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

# --- 4. Kette (AC-G-40) -------------------------------------------------------------------------------------------
UI=LeanHealthTimerUITests
# Bereichsliste: AC-G-39 plus KetteUITestCase.swift, ohne KetteGeruestUITests.swift und ChainDelivery.swift.
AREA=(
  "$UI/ChallengeHeuteKarteUITests.swift" "$UI/ChallengeBeendenUITests.swift" "$UI/ChallengeStufenUITests.swift"
  "$UI/ChallengeQuelleUITests.swift" "$UI/KarteFrageSkalaUITests.swift" "$UI/ClaudeGewohnheitUITests.swift"
  "$UI/HabitStripUITests.swift" "$UI/DayDetailHabitsUITests.swift" "$UI/KetteUITestCase.swift"
)

# scan <Kriterium> <Beschreibung> <E|F> <Muster> <Dateien...>: ein FAIL je Prüfung, mit Trefferzahl und erstem Treffer.
scan() {
  local crit="$1" what="$2" mode="$3" pat="$4" hits first n=0 f
  shift 4
  for f in "$@"; do
    [ -f "$f" ] || { fail "$crit Datei fehlt: $f"; continue; }
    if [ "$mode" = F ]; then hits="$(grep -nIiF -- "$pat" "$f" || true)"; else hits="$(grep -nIE -- "$pat" "$f" || true)"; fi
    [ -z "$hits" ] && continue
    n=$((n + $(printf '%s\n' "$hits" | wc -l)))
    [ -z "${first:-}" ] && first="$f:$(printf '%s\n' "$hits" | head -1 | cut -c1-110)"
  done
  if [ "$n" -gt 0 ]; then fail "$crit $what: $n Treffer, z. B. $first"; else ok "$crit $what: keine Treffer"; fi
}

scan AC-G-40 'Literal hhhaven.delivery' F 'hhhaven.delivery' "${AREA[@]}"
scan AC-G-40 'Literal "kind" im Wörterbuch' E '"kind"[[:space:]]*:' "${AREA[@]}"
scan AC-G-40 'Literal Contracts/deliveries/valid' F 'Contracts/deliveries/valid' "${AREA[@]}"
scan AC-G-40 'Literal Contracts/deliveries/invalid' F 'Contracts/deliveries/invalid' "${AREA[@]}"
scan AC-G-40 'Handbau-Helfer (json, withdrawalJSON, withdrawal, makeDelivery, deliveryJSON, trackerDeliveryJSON, bestandDeliveryJSON)' E \
  'func[[:space:]]+(json|withdrawalJSON|withdrawal|makeDelivery|deliveryJSON|trackerDeliveryJSON|bestandDeliveryJSON)[[:space:]]*[(<]' "${AREA[@]}"

# Jedes Paar von S3, S6, S7, S8, S9 mit tracker_create/challenge_create trägt "delivery".
PAIRS=Contracts/deliveries/vertrag
nodel=0; npairs=0
for f in "$PAIRS"/s[3-9]-*.json "$PAIRS"/zusatz-s[3-9]-*.json; do
  [ -f "$f" ] || continue
  tool="$(jq -r '.tool // ""' "$f")"
  case "$tool" in tracker_create|challenge_create) ;; *) continue ;; esac
  npairs=$((npairs + 1))
  if [ "$(jq 'has("delivery")' "$f")" != true ]; then fail "AC-G-40 Paar ohne delivery: $f"; nodel=$((nodel + 1)); fi
done
[ "$nodel" -eq 0 ] && ok "AC-G-40 alle $npairs Paare (S3, S6 bis S9) tragen delivery"
# Die sechs Paare der zweiten Phase (AC-G-39, AC-G-53) liegen vor und tragen delivery.
for n in zusatz-s6-bestand-zaehler zusatz-s6-bestand-ja-nein zusatz-s6-bestand-stufen zusatz-s6-bestand-bewusstsein \
         zusatz-s6-bestand-vermeiden zusatz-s8-tracker-claude; do
  f="$PAIRS/$n.json"
  if [ ! -f "$f" ]; then fail "AC-G-39 Paar fehlt: $f"
  elif [ "$(jq 'has("delivery")' "$f")" != true ]; then fail "AC-G-40 Paar ohne delivery: $f"
  else ok "Paar vorhanden mit delivery: $n"; fi
done

# --- 5. Sprache und Text (AC-G-47), XCTSkip (AC-G-49, AC-G-48) --------------------------------------------------------
scan AC-G-47 'AppleLanguages/AppleLocale' E 'AppleLanguages|AppleLocale' "${AREA[@]}"
scan AC-G-47 'staticTexts["…"] mit Literal' E 'staticTexts\["' "${AREA[@]}"
scan AC-G-47 'buttons["…"] mit Literal' E 'buttons\["' "${AREA[@]}"
scan AC-G-47 'label == / label CONTAINS mit Literal' E "label[[:space:]]*(==|CONTAINS(\\[[a-z]+\\])?)[[:space:]]*'" "${AREA[@]}"
scan AC-G-47 'Zeichenkette "von Claude" / "from Claude"' E 'von Claude|from Claude' "${AREA[@]}"

scan AC-G-49 'XCTSkip/t.skip in der Bereichsliste' E 'XCTSkip|t\.skip' "${AREA[@]}"
skips="$(awk '/func test/{name=$0; sub(/.*func /,"",name); sub(/\(.*/,"",name)}
  (name=="testEditorSheetShowsHistoryLink" || name=="testEditorSheetShowsIntegrationToggles" || name=="testEditorSheetShowsHealthKitToggleForCompatibleTracker") && /XCTSkip/ {print name": Zeile "NR}' \
  "$UI/LeanHealthTimerUITests.swift")"
if [ -n "$skips" ]; then fail "AC-G-49 XCTSkip in den drei Editor-Tests von LeanHealthTimerUITests.swift: $(echo "$skips" | tr '\n' ' ')"
else ok "AC-G-49 kein XCTSkip in den drei Editor-Tests von LeanHealthTimerUITests.swift"; fi
other="$(grep -n 'XCTSkip' LeanHealthTimerTests/TrackerSchemaMigrationTests.swift | grep -v 'TRACKER_FIXTURE_GENERATE nicht gesetzt' || true)"
if [ -n "$other" ]; then fail "AC-G-49 weiteres XCTSkip in TrackerSchemaMigrationTests.swift: $(echo "$other" | head -1 | cut -c1-100)"
else ok "AC-G-49 in TrackerSchemaMigrationTests.swift nur die erlaubte Zeile"; fi
scan AC-G-48 'XCTSkip in KarteWocheAnnahmeTests/ClaudeChallengeAnnahmeTests (muss XCTFail sein)' E 'XCTSkip' \
  LeanHealthTimerTests/KarteWocheAnnahmeTests.swift LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift

# --- 6. Beleg-Logs (AC-G-51, F005) ----------------------------------------------------------------------------------
ART=DOCS/artifacts/feat-233-wirkung-gewohnheiten
nlogs=0; badlog=0
for f in "$ART"/green-*.txt; do
  [ -e "$f" ] || continue
  nlogs=$((nlogs + 1))
  if ! grep -oE 'Executed [0-9]+ tests?' "$f" | awk '$2 >= 1 {found = 1} END {exit !found}'; then
    fail "AC-G-51 $f: keine Zeile \"Executed N tests\" mit N >= 1"; badlog=$((badlog + 1))
  fi
  if ! git ls-files --error-unmatch "$f" >/dev/null 2>&1; then
    fail "AC-G-51 $f ist nicht eingecheckt"; badlog=$((badlog + 1))
  fi
done
if [ "$nlogs" -eq 0 ]; then fail "AC-G-51 keine Datei $ART/green-*.txt"
elif [ "$badlog" -eq 0 ]; then ok "AC-G-51 alle $nlogs Beleg-Logs tragen Executed N (N >= 1) und sind eingecheckt"; fi

# AC-G-26 (F002): jede dort genannte UI-Klasse hat ein Beleg-Log green-ui-<Klasse>.txt, das die Klasse nennt.
AC_G_26_UI=(KarteFrageSkalaUITests ChallengeHeuteKarteUITests ChallengeStufenUITests ChallengeQuelleUITests ChallengeBeendenUITests
  ClaudeGewohnheitUITests HabitStripUITests DayDetailHabitsUITests KarteWocheUITests KetteGeruestUITests
  KetteKarteUITests KetteStufenplanUITests KetteZielStufeUITests)
nomiss=0
for c in "${AC_G_26_UI[@]}"; do
  f="$ART/green-ui-$c.txt"
  if [ ! -f "$f" ]; then fail "AC-G-26 Beleg fehlt für UI-Klasse $c ($f)"; nomiss=$((nomiss + 1))
  elif ! grep -qF -- "$c" "$f"; then fail "AC-G-26 $f nennt die Klasse $c nicht"; nomiss=$((nomiss + 1)); fi
done
[ "$nomiss" -eq 0 ] && ok "AC-G-26 alle ${#AC_G_26_UI[@]} UI-Klassen haben ein Beleg-Log"

# --- 7. Oberfläche (AC-G-25) ------------------------------------------------------------------------------------------
# Der App-Diff zeigt nur accessibilityIdentifier-/accessibilityValue-Zeilen, die kleine Hilfsvariable (dayValue, goalValue) und
# .accessibilityElement(children: .combine). Korrektur bei echtem Fehler (AC-G-25 (3)): OBERFLAECHE_KORREKTUR="<Datei>,<Datei>" nimmt
# die genannten Dateien aus (im Abschlusskommentar zu benennen).
surf="$(CHANGED="$changed" python3 - "$BASE" "${OBERFLAECHE_KORREKTUR:-}" <<'PY'
import os, re, subprocess, sys, collections
base, excused = sys.argv[1], set(sys.argv[2].split(','))
files = [f for f in os.environ.get('CHANGED', '').splitlines() if f]
acc = re.compile(r'\.accessibility(Identifier|Value)\(.*\)(\s*\})?\s*$')  # auch vor einer schliessenden Klammer derselben Zeile
elem = re.compile(r'^\.accessibilityElement\(children:\s*\.combine\)$')
helper = re.compile(r'\bvar\s+(goalValue|dayValue)\b')
def norm(line):
    line = re.sub(r'\s*//.*$', '', line.strip())
    line = acc.sub('', line).strip()
    return '' if elem.match(line) else line
added, removed = collections.Counter(), collections.Counter()
for f in files:
    if f in excused:
        continue
    known = subprocess.run(['git', 'cat-file', '-e', f'{base}:{f}'], capture_output=True).returncode == 0
    if known:
        diff = subprocess.run(['git', 'diff', '-U0', base, '--', f], capture_output=True, text=True).stdout.splitlines()
        lines = [(l[0], l[1:]) for l in diff if l[:1] in '+-' and not l.startswith(('+++', '---'))]
    else:
        lines = [('+', l) for l in open(f, encoding='utf-8').read().splitlines()]
    depth, inside = 0, False
    for sign, text in lines:
        if sign == '+':
            if helper.search(text):
                inside, depth = True, 0
            if inside:
                depth += text.count('{') - text.count('}')
                if depth <= 0 and '}' in text:
                    inside = False
                continue
            n = norm(text)
            if n:
                added[n] += 1
        else:
            n = norm(text)
            if n:
                removed[n] += 1
extra_added, extra_removed = added - removed, removed - added
bad = [f'+ {l[:110]}' for l in extra_added] + [f'- {l[:110]}' for l in extra_removed]
if bad:
    print(f'{len(bad)} Zeile(n) außer Kennungen/Werten, z. B. {bad[0]}')
PY
)"
if [ -n "$surf" ]; then fail "AC-G-25 Oberfläche: $surf"; else ok "AC-G-25 App-Diff nur Kennungen, Werte und Hilfsvariable"; fi

echo "---"
[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
