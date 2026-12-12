#!/usr/bin/env bash
# Prüfskript für #229 Runde 6 (AC-42, Spec DOCS/specs/fast/feat-229-runde6-la-why-paare.md, AC-6): Lieferungen in den
# geprüften UI-Testdateien kommen aus den Paaren unter Contracts/deliveries/vertrag/ (`ChainDelivery`), nicht von Hand.
#
# Scheitert, wenn in einer geprüften Datei
#   (a) eine handgeschriebene Lieferung steht (Literal `"hhhaven.delivery/` oder ein Pfad aus Contracts/deliveries/valid/
#       (`deliveries/valid`, `"valid/`) außerhalb einer Kommentarzeile, wie Handtext behandelt), deren
#       umschließende Funktion nicht namentlich mit Grund in der Ausnahmeliste steht,
#   (b) eine Ausnahme veraltet ist: Datei fehlt, Funktion fehlt in der Datei oder enthält kein solches Literal mehr.
# Umschließende Funktion = die letzte Zeile mit `func <name>` vor dem Literal.
# Aufruf: ./Scripts/release-test-lauf.sh Tests/release/test-229-6-paare.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
DIR="LeanHealthTimerUITests"
FAILED=0

FILES=(
  ClaudeSpeichernUITests.swift
  KetteMeditationHilfe.swift
  # Runde 7 (AC-5, AC-48): die sieben Dateien mit Handtext-Stellen ...
  ChallengeHeuteKarteUITests.swift
  ClaudeGewohnheitUITests.swift
  ClaudeUebungsauswahlUITests.swift
  ClaudeKennzeichenUITests.swift
  MeditationSperrbildschirmUITests.swift
  WorkoutTeileUITests.swift
  ReminderLieferungUITests.swift
  # Lesen ebenfalls aus valid/ (bei der Suche in der roten Phase gefunden, nicht in der Spec genannt).
  LoeschenRueckfrageUITests.swift
  # ... und die vier Klassen, die früher Dateien aus Contracts/deliveries/valid/ lasen.
  ChallengeStufenUITests.swift
  ChallengeQuelleUITests.swift
  ChallengeBeendenUITests.swift
  KarteFrageSkalaUITests.swift
)

# Datei:Funktion:Grund. Nur Paket-Rücknahme oder Sammel-Aufräumen mehrerer itemId (inkl. Altkennungen).
# Runde 7: weitere Ausnahmen nur namentlich mit Grund; die rote Phase führt keine neuen (Entscheidung der grünen Phase).
EXEMPT=(
  "KetteMeditationHilfe.swift:withdraw:Sammel-Aufräumen mehrerer itemId aller Meditations-Paare inkl. Altkennungen aus valid/ und Bestandstests (Aufbau und Teardown)"
  # Runde 7 (grüne Phase, AC-5): Rücknahmen und Paket-Umschläge; kein Paar trägt ein Paket, und die Rücknahme gilt der Kennung
  # mit Zufallsendung des jeweiligen Laufs (Paket oder mehrere itemId im Teardown).
  "ClaudeUebungsauswahlUITests.swift:delivery:Paket aus eigener Übung und Programm mit Zufallskennung je Lauf für die Menü-Fälle; kein Paar trägt ein Paket (Kopfkommentar der Datei, #247)"
  "ClaudeUebungsauswahlUITests.swift:withdrawalJSON:Rücknahme des Pakets bzw. der Kennung mit Zufallsendung des Laufs (Aufräumen im Teardown)"
  "ClaudeKennzeichenUITests.swift:envelope:Paket-Umschlag um Einträge mit Zufallskennung je Lauf; kein Paar trägt ein Paket"
  "ClaudeKennzeichenUITests.swift:withdrawalJSON:Rücknahme von Paket oder Kennung mit Zufallsendung des Laufs (Aufräumen im Teardown)"
  "MeditationSperrbildschirmUITests.swift:withdrawalJSON:Sammel-Aufräumen mehrerer itemId des Laufs inkl. Zazen-Kurz-Kennung (Teardown)"
  "WorkoutTeileUITests.swift:withdrawalJSON:Sammel-Aufräumen mehrerer itemId des Laufs (Teardown)"
  "LoeschenRueckfrageUITests.swift:tearDown:Sammel-Aufräumen aller itemId des Laufs in einer Rücknahme (Teardown)"
  "LoeschenRueckfrageUITests.swift:withdrawalJSON:Rücknahme des Pakets mit Zufallskennung des Laufs (Aufräumen)"
  "LoeschenRueckfrageUITests.swift:sampleDelivery:Umschlag aus valid/breath.json für ein Paket mit Zufallskennungen je Lauf (Löschen-Rückfrage, Bestandstest S3); kein Paar trägt ein Paket"
  "LoeschenRueckfrageUITests.swift:testDeleteDeliveredZazenReminderRemovesItAndNotification:Bestandstest S10 (#178) auf der Lieferprobe valid/reminder-zazen-25.json (Ziel in Bestandsform breathId, Kopie unter valid/ laut lieferformat.md); Umstellung braucht eine Änderung des Tests (in dieser Phase gesperrt)"
)

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "OK   $1"; }

# Gibt je Literal eine Zeile `<zeile>\t<funktion>\t<text>` aus.
literals() {
  awk '
    { if (match($0, /func [A-Za-z0-9_]+/)) cur = substr($0, RSTART + 5, RLENGTH - 5) }
    /^[ \t]*\/\// { next }
    index($0, "\"hhhaven.delivery/") > 0 || index($0, "deliveries/valid") > 0 || index($0, "\"valid/") > 0 { line = $0; sub(/^[ \t]+/, "", line); print NR "\t" (cur == "" ? "-" : cur) "\t" line }
  ' "$1"
}

for entry in "${EXEMPT[@]}"; do
  f="${entry%%:*}"; rest="${entry#*:}"; m="${rest%%:*}"; why="${rest#*:}"
  if [ ! -f "$DIR/$f" ]; then fail "Ausnahme $f:$m: Datei fehlt (Liste veraltet)"; continue; fi
  if [ -z "$why" ] || [ "$why" = "$m" ]; then fail "Ausnahme $f:$m ohne Grund"; continue; fi
  if literals "$DIR/$f" | awk -F'\t' -v m="$m" '$2 == m { found = 1 } END { exit found ? 0 : 1 }'; then
    ok "Ausnahme vorhanden: $f $m ($why)"
  else
    fail "Ausnahme $f:$m: Funktion fehlt oder enthält keine handgeschriebene Lieferung mehr (Liste veraltet)"
  fi
done

for f in "${FILES[@]}"; do
  case "$f" in "#"*) continue ;; esac
  path="$DIR/$f"
  if [ ! -f "$path" ]; then fail "$f fehlt"; continue; fi
  hits=""
  while IFS=$'\t' read -r nr fn text; do
    [ -z "$nr" ] && continue
    skip=0
    for entry in "${EXEMPT[@]}"; do
      ef="${entry%%:*}"; rest="${entry#*:}"; em="${rest%%:*}"
      [ "$ef" = "$f" ] && [ "$em" = "$fn" ] && skip=1
    done
    [ "$skip" -eq 1 ] && continue
    hits="${hits}${f}:${nr} (func ${fn}): ${text}"$'\n'
  done < <(literals "$path")
  if [ -n "$hits" ]; then
    count="$(printf '%s' "$hits" | grep -c .)"
    fail "$f: $count handgeschriebene Lieferung(en) außerhalb der Ausnahmeliste"
    printf '%s' "$hits" | sed 's/^/       /'
  else
    ok "$f: keine handgeschriebene Lieferung außerhalb der Ausnahmeliste"
  fi
done

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
