#!/usr/bin/env bash
# Prüfskript für #234 (S12 Schnitt 2, Wirkungsnachweis Workout), D9: Workout-UI-Tests ohne erzwungene Sprache und ohne
# Textsuche. Spec: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md, Abschnitt 8 ("Automatischer Nachweis für D9").
# Muster: Tests/release/test-178-umfang.sh.
#
# Scheitert, wenn in den geprüften UI-Testdateien
#   (a) `-AppleLanguages` oder `-AppleLocale` vorkommt,
#   (b) ein Element über ein Text-Prädikat gesucht wird (`label ==`, `label CONTAINS`, `label BEGINSWITH`, `label MATCHES`,
#       seit #229 Runde 6 auch `label IN`),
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
  WorkoutPauseTextUITests.swift
  WorkoutRepsUITests.swift
  WorkoutSidesUITests.swift
  WorkoutSoundUITests.swift
  WorkoutTeileUITests.swift
  ClaudeUebungsauswahlUITests.swift
  ClaudeSpeichernUITests.swift
  ClaudeKennzeichenUITests.swift
  ProgrammFreigabeUITests.swift
  KetteWorkoutUITests.swift
  KettenprobeUITestCase.swift
  KettenprobeMeditationUITests.swift
  KettenprobeWorkoutUITests.swift
  KettenprobeGewohnheitenUITests.swift
  # #262: Schnitt 4 der Kettenprobe
  KettenprobeErinnerungenUITests.swift
  KettenprobePaareUITests.swift
  KettenprobeLesenUITests.swift
  KettenprobeLoeschenUITests.swift
  # #229 Runde 3 (AC-17): die fünf dort genannten Dateien
  ChallengeQuelleUITests.swift
  MeditationSatzUITests.swift
  MeditationSperrbildschirmUITests.swift
  ReminderLieferungUITests.swift
  ReminderListUITests.swift
  # #229 Runde 3b (AC-17): S2, S3 und S4 der Meditation
  AtemLieferungUITests.swift
  LoeschenRueckfrageUITests.swift
  MeditationLieferungUITests.swift
  # #229 Runde 6 (AC-43): Knöpfe nur über Kennungen
  ClaudeFelderUITests.swift
)

# Feste Texte, die keine Sprache haben: Name des SF Symbols am Einstellungen-Knopf
NO_LANGUAGE=(gearshape)

# Atem-Fälle (Meditation, #235): Datei:Methode
EXEMPT=(
  "ClaudeSpeichernUITests.swift:testAC11_GelieferteAtemuebungErscheintImSichtbarenMeditationTab"
  "ClaudeSpeichernUITests.swift:testAC12_GelieferteAtemuebungNachTabwechselUndSpeichernEinesAnderenEintrags"
  "ClaudeSpeichernUITests.swift:testNeueAtemuebungOhneAenderungWirdAngelegt"
  "ClaudeKennzeichenUITests.swift:testBreathRowHasNoBadgeAndInfoShowsWhy"
  "ClaudeKennzeichenUITests.swift:testBreathMinimalDeliveryStillHasInfoButton"
)

# #229 Runde 6 (AC-43): Stellen mit `label IN`, die vor dieser Runde schon bestanden und erst jetzt erkannt werden; nur diese
# eine Prüfung (b) mit `label IN` ist für die Methode ausgenommen, alles andere gilt weiter. Datei:Methode:Grund.
LABEL_IN_EXEMPT=(
  "ReminderLieferungUITests.swift:deleteReminderViaUI:Löschen beim Wischen ohne Kennung; Runde 7 (#229)"
  "ReminderLieferungUITests.swift:testDeletingZazenInAppRemovesPlannedRequestWithoutRestart:Löschen im Editor über Text; Runde 7 (#229)"
  "ReminderLieferungUITests.swift:testPlayedZazenSessionCancelsTodaysNotification:Start-Knopf über Text; Runde 7 (#229)"
  "ReminderListUITests.swift:deleteReminderViaUI:Löschen beim Wischen ohne Kennung; Runde 7 (#229)"
  "ReminderListUITests.swift:testChangeKindInEditorDropsOldTarget:Auswahl Workout über Text; Runde 7 (#229)"
)

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "ok   $1"; }

for entry in "${EXEMPT[@]}"; do
  f="${entry%%:*}"; m="${entry#*:}"
  if grep -qE "^    func ${m}\(" "$DIR/$f" 2>/dev/null; then ok "Ausnahme vorhanden: $f $m"
  else fail "Ausnahme $m fehlt in $f (Liste veraltet)"; fi
done

for entry in "${LABEL_IN_EXEMPT[@]}"; do
  f="${entry%%:*}"; rest="${entry#*:}"; m="${rest%%:*}"
  if awk -v m="$m" '/^    [^ \/}]/ { cur = ""; if (match($0, /func [A-Za-z0-9_]+/)) cur = substr($0, RSTART + 5, RLENGTH - 5) }
       cur == m && $0 !~ /^[ \t]*\/\// && $0 ~ /label IN([^A-Za-z]|$)/ { found = 1 } END { exit found ? 0 : 1 }' "$DIR/$f" 2>/dev/null
  then ok "label-IN-Ausnahme vorhanden: $f $m (${rest#*:})"
  else fail "label-IN-Ausnahme $f:$m ohne Treffer (Liste veraltet)"; fi
done

for f in "${FILES[@]}"; do
  path="$DIR/$f"
  if [ ! -f "$path" ]; then fail "$f fehlt"; continue; fi
  exempt_methods=""
  for entry in "${EXEMPT[@]}"; do
    [ "${entry%%:*}" = "$f" ] && exempt_methods="$exempt_methods ${entry#*:}"
  done
  labelin_methods=""
  for entry in "${LABEL_IN_EXEMPT[@]}"; do
    rest="${entry#*:}"
    [ "${entry%%:*}" = "$f" ] && labelin_methods="$labelin_methods ${rest%%:*}"
  done
  hits="$(awk -v exempt="$exempt_methods" -v labelin="$labelin_methods" -v symbols="${NO_LANGUAGE[*]}" -v file="$f" '
    BEGIN { n = split(exempt, ex, " "); for (i = 1; i <= n; i++) skip[ex[i]] = 1; cur = ""
            k = split(labelin, li, " "); for (i = 1; i <= k; i++) skipin[li[i]] = 1
            m = split(symbols, sy, " "); for (i = 1; i <= m; i++) symbol[sy[i]] = 1 }
    # Mitglieder auf Klassenebene (4 Leerzeichen): Methode merken, anderes Mitglied setzt zurück.
    /^    [^ \/}]/ {
      if (match($0, /func [A-Za-z0-9_]+/)) { cur = substr($0, RSTART + 5, RLENGTH - 5) } else { cur = "" }
    }
    {
      line = $0
      if (line ~ /^[ \t]*\/\//) next
      if (cur != "" && (cur in skip)) next
      if (line ~ /-Apple(Languages|Locale)/) { print file ":" NR ": (a) erzwungene Sprache: " line; next }
      if (cur != "" && (cur in skipin) && line ~ /label IN([^A-Za-z]|$)/ && line !~ /label (==|CONTAINS|BEGINSWITH|MATCHES|ENDSWITH|LIKE)/) next
      if (line ~ /label (==|CONTAINS|BEGINSWITH|MATCHES|ENDSWITH|LIKE|IN)([^A-Za-z]|$)/) { print file ":" NR ": (b) Text-Praedikat: " line; next }
      rest = line
      while (match(rest, /(buttons|staticTexts|textFields|otherElements|images|cells|switches|alerts|sheets|navigationBars|\.any\))\["[^"]*"\]/)) {
        token = substr(rest, RSTART, RLENGTH)
        rest = substr(rest, RSTART + RLENGTH)
        lit = token; sub(/^[^"]*"/, "", lit); sub(/"\]$/, "", lit)
        if (lit ~ /\\\(/) continue
        if (lit in symbol) continue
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

# ---------- #247 AC-6: erzwungene Sprache über ALLE UI-Testdateien ----------
# Jede Datei unter $DIR, die nicht oben geprüft wird, darf `-AppleLanguages`/`-AppleLocale` nur tragen, wenn sie hier
# namentlich mit Grund steht. Neue Dateien sind automatisch erfasst (keine feste Liste der geprüften Dateien).
LANG_EXEMPT=(
  "AtemKreisUITests.swift:Meditation, Textsuche im Atem-Editor; Issue #253"
  "AtemSectionsUITests.swift:Meditation, Textsuche im Abschnitts-Editor; Issue #253"
  "SessionFeedbackUITests.swift:Meditation, Rückmeldung nach der Sitzung; Issue #253"
  "ClaudeEinstellungenUITests.swift:Einstellungen (Verbindung zu Claude); Issue #253"
  "LeanHealthTimerUITests.swift:gemeinsame Hauptklasse, nur per Issue (Tabu #247)"
)

for entry in "${LANG_EXEMPT[@]}"; do
  f="${entry%%:*}"
  [ -f "$DIR/$f" ] || fail "Sprach-Ausnahme $f: Datei fehlt (Liste veraltet)"
done

for path in "$DIR"/*.swift; do
  f="$(basename "$path")"
  case " ${FILES[*]} " in *" $f "*) continue ;; esac
  reason=""
  for entry in "${LANG_EXEMPT[@]}"; do [ "${entry%%:*}" = "$f" ] && reason="${entry#*:}"; done
  hits="$(grep -nE -- '-Apple(Languages|Locale)' "$path" | grep -vE '^[0-9]+:[[:space:]]*//')"
  if [ -z "$hits" ]; then
    [ -n "$reason" ] && fail "Sprach-Ausnahme $f ohne Treffer (Liste veraltet)"
    continue
  fi
  if [ -n "$reason" ]; then ok "$f erzwingt Sprache, Ausnahme: $reason"
  else
    fail "$f erzwingt Sprache und steht in keiner Ausnahme"
    printf '%s\n' "$hits" | sed 's/^/       /'
  fi
done

# ---------- #259 AC-18: Kettenprobe ohne Einspeiseweg ----------
# Alle Dateien Kettenprobe*.swift, auch künftige; auch Kommentare zählen.
for path in "$DIR"/Kettenprobe*.swift; do
  f="$(basename "$path")"
  if [ ! -f "$path" ]; then fail "keine Datei Kettenprobe*.swift gefunden"; continue; fi
  hits="$(grep -n -- 'uitest-claude-apply' "$path")"
  if [ -z "$hits" ]; then ok "$f ohne uitest-claude-apply"
  else fail "$f speist eine Lieferung ein (uitest-claude-apply)"; printf '%s\n' "$hits" | sed 's/^/       /'; fi
done

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
