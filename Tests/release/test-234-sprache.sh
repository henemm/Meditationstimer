#!/usr/bin/env bash
# Prüfskript für #234 (S12 Schnitt 2, Wirkungsnachweis Workout), D9: Workout-UI-Tests ohne erzwungene Sprache und ohne
# Textsuche. Spec: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md, Abschnitt 8 ("Automatischer Nachweis für D9").
# Muster: Tests/release/test-178-umfang.sh.
#
# Scheitert, wenn in den geprüften UI-Testdateien
#   (a) `-AppleLanguages` oder `-AppleLocale` vorkommt,
#   (b) ein Element über ein Text-Prädikat gesucht wird (`label ==`, `label CONTAINS`, `label BEGINSWITH`, `label MATCHES`),
#   (c) ein Element über einen festen Text angesprochen wird (`buttons["…"]`, `staticTexts["…"]`, `textFields["…"]` u. a.
#       mit einem Literal, das keine Kennung mit Punkt ist, z. B. `workout.training.close`).
# Erlaubt: Werte aus der Lieferung (Variablen, Interpolation), Ziffern, Kennungen. Kommentarzeilen zählen nicht.
# Ausgenommen sind nur die namentlich gelisteten Atem-Testmethoden (Bereich Meditation, Schnitt 3 #235); Hilfsfunktionen
# sind nie ausgenommen. Jede gelistete Methode muss in ihrer Datei existieren.
set -u
cd "$(dirname "$0")/../.."
DIR="LeanHealthTimerUITests"
FAILED=0

FILES=(
  WorkoutCountdownUITests.swift
  WorkoutHintUITests.swift
  WorkoutRepsUITests.swift
  WorkoutSidesUITests.swift
  WorkoutSoundUITests.swift
  WorkoutTeileUITests.swift
  ClaudeUebungsauswahlUITests.swift
  ClaudeSpeichernUITests.swift
  ClaudeKennzeichenUITests.swift
  ProgrammFreigabeUITests.swift
  KetteWorkoutUITests.swift
)

# Atem-Fälle (Meditation, #235): Datei:Methode
EXEMPT=(
  "ClaudeSpeichernUITests.swift:testAC11_GelieferteAtemuebungErscheintImSichtbarenMeditationTab"
  "ClaudeSpeichernUITests.swift:testAC12_GelieferteAtemuebungNachTabwechselUndSpeichernEinesAnderenEintrags"
  "ClaudeSpeichernUITests.swift:testNeueAtemuebungOhneAenderungWirdAngelegt"
  "ClaudeKennzeichenUITests.swift:testBreathRowHasNoBadgeAndInfoShowsWhy"
  "ClaudeKennzeichenUITests.swift:testBreathMinimalDeliveryStillHasInfoButton"
)

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "ok   $1"; }

for entry in "${EXEMPT[@]}"; do
  f="${entry%%:*}"; m="${entry#*:}"
  if grep -qE "^    func ${m}\(" "$DIR/$f" 2>/dev/null; then ok "Ausnahme vorhanden: $f $m"
  else fail "Ausnahme $m fehlt in $f (Liste veraltet)"; fi
done

for f in "${FILES[@]}"; do
  path="$DIR/$f"
  if [ ! -f "$path" ]; then fail "$f fehlt"; continue; fi
  exempt_methods=""
  for entry in "${EXEMPT[@]}"; do
    [ "${entry%%:*}" = "$f" ] && exempt_methods="$exempt_methods ${entry#*:}"
  done
  hits="$(awk -v exempt="$exempt_methods" -v file="$f" '
    BEGIN { n = split(exempt, ex, " "); for (i = 1; i <= n; i++) skip[ex[i]] = 1; cur = "" }
    # Mitglieder auf Klassenebene (4 Leerzeichen): Methode merken, anderes Mitglied setzt zurück.
    /^    [^ \/}]/ {
      if (match($0, /func [A-Za-z0-9_]+/)) { cur = substr($0, RSTART + 5, RLENGTH - 5) } else { cur = "" }
    }
    {
      line = $0
      if (line ~ /^[ \t]*\/\//) next
      if (cur != "" && (cur in skip)) next
      if (line ~ /-Apple(Languages|Locale)/) { print file ":" NR ": (a) erzwungene Sprache: " line; next }
      if (line ~ /label (==|CONTAINS|BEGINSWITH|MATCHES|ENDSWITH|LIKE)/) { print file ":" NR ": (b) Text-Praedikat: " line; next }
      rest = line
      while (match(rest, /(buttons|staticTexts|textFields|otherElements|images|cells|switches|alerts|sheets|navigationBars|\.any\))\["[^"]*"\]/)) {
        token = substr(rest, RSTART, RLENGTH)
        rest = substr(rest, RSTART + RLENGTH)
        lit = token; sub(/^[^"]*"/, "", lit); sub(/"\]$/, "", lit)
        if (lit ~ /\\\(/) continue
        if (lit ~ /^[A-Za-z][A-Za-z0-9]*\.[A-Za-z0-9]/) continue
        print file ":" NR ": (c) fester Text \"" lit "\": " line
      }
    }' "$path")"
  if [ -n "$hits" ]; then
    count="$(printf '%s\n' "$hits" | wc -l | tr -d ' ')"
    fail "$f: $count Stelle(n) mit Sprache/Textsuche"
    printf '%s\n' "$hits" | sed 's/^/       /'
  else
    ok "$f sprachfrei"
  fi
done

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
