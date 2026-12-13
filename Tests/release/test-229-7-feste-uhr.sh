#!/usr/bin/env bash
# Prüfskript für #229 Runde 7 (AC-6, Spec DOCS/specs/fast/feat-229-runde7-abdeckung-paare.md): UI-Tests, deren Erwartung vom
# Kalendertag abhängt, laufen auf fester App-Uhr (`FesteUhr`, Startargument `uitest-now`), nicht auf der echten Uhr. Anlass:
# KarteWocheUITests war um 00:01/00:03 rot, weil die Seed-Einheit eine Minute vor jetzt endet und am Vortag beginnt.
#
# Geprüft werden alle Dateien in LeanHealthTimerUITests/, die einen Start mit `uitest-seed-session` bauen oder einen
# Tagesindex (`todayIndex`) rechnen (Suche, keine feste Liste: neue Klassen fallen automatisch hinein). Scheitert, wenn
#   (seed) eine geprüfte Datei `uitest-seed-session` (außerhalb einer Kommentarzeile) nutzt, aber kein `FesteUhr.anwenden(` enthält,
#   (date) eine geprüfte Datei `Date()` (außerhalb einer Kommentarzeile) für den Tagesindex nutzt: in einer Zeile mit
#          todayIndex, weekday, firstWeekday, startOfDay oder dayIndex oder in einer Funktion, die todayIndex/dayIndex heißt;
#          `jetzt()` in `enum FesteUhr` ist die einzige Stelle mit echter Uhr (Herleitung der Konstanten) und zählt nicht,
#   (alt) eine Ausnahme veraltet ist: Datei fehlt oder die Regel trifft dort nicht mehr zu.
# Ausnahmen nur namentlich mit Grund (`Datei:Regel:Grund`, Regel = seed oder date). Die rote Phase führt keine; ob eine Klasse
# umgestellt oder mit Grund ausgenommen wird, entscheidet die grüne Phase je Datei.
# Aufruf: ./Scripts/release-test-lauf.sh Tests/release/test-229-7-feste-uhr.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
DIR="LeanHealthTimerUITests"
FAILED=0

EXEMPT=(
  # Runde 7 (grüne Phase): namentlich ausgenommen, je mit Grund.
  "KettenprobeUITestCase.swift:date:Kettenprobe gegen den echten Dienst; der Stichtag ist bei fester Uhr deren Tag und nur in echteZeit() (echte Sitzung, wartet über Mitternacht) der echte Tag"
  "KetteUITestCase.swift:date:Rückfall referenzZeit ?? Date() gilt nur für Tests ohne feste App-Uhr, deren App dann selbst mit der echten Uhr rechnet; mit fester Uhr gilt referenzZeit"
  "ReminderLieferungUITests.swift:seed:Mitteilungen plant iOS (UNCalendarNotificationTrigger) nach der echten Systemuhr; die feste App-Uhr verschiebt das Mitteilungszentrum nicht, next= in reminder.diag.pending ist echte Zeit"
  "ReminderLieferungUITests.swift:date:Erwartetes next= der geplanten Mitteilung rechnet iOS ab der echten Systemuhr (nextDate(after: Date())), nicht ab der App-Uhr"
  "RueckwegGewohnheitenUITests.swift:seed:Rückweg zum Dienst: Einheiten gehen mit der echten Uhr nach Health, der Dienst verwirft ältere Abschriften; der Leerlauf-Seed löscht nur eigene Einheiten"
  "RueckwegGewohnheitenUITests.swift:date:Stufenplan-Start am echten Tag, weil Lieferungen über das Werkzeug des Dienstes laufen (Startdatum ab dem echten Heute) und die Antworten in history am Dienst ankommen"
)

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "OK   $1"; }

code_lines() { awk '/^[ \t]*\/\// { next } { print }' "$1"; }

# Zeilen mit `Date()` für den Tagesindex: `<zeile>\t<funktion>\t<text>`.
date_hits() {
  awk '
    { if (match($0, /func [A-Za-z0-9_]+/)) cur = substr($0, RSTART + 5, RLENGTH - 5) }
    /^[ \t]*\/\// { next }
    index($0, "Date()") == 0 { next }
    cur == "jetzt" { next }
    ($0 ~ /todayIndex|weekday|firstWeekday|startOfDay|dayIndex/) || (cur ~ /^(todayIndex|dayIndex)$/) {
      line = $0; sub(/^[ \t]+/, "", line); print NR "\t" (cur == "" ? "-" : cur) "\t" line
    }
  ' "$1"
}

exempt_for() { # Datei Regel -> Grund oder leer
  local entry ef rest er
  for entry in "${EXEMPT[@]+"${EXEMPT[@]}"}"; do
    ef="${entry%%:*}"; rest="${entry#*:}"; er="${rest%%:*}"
    if [ "$ef" = "$1" ] && [ "$er" = "$2" ]; then printf '%s' "${rest#*:}"; return; fi
  done
}

checked=0
for path in "$DIR"/*.swift; do
  f="$(basename "$path")"
  seed=0; index=0
  code_lines "$path" | grep -q 'uitest-seed-session' && seed=1
  code_lines "$path" | grep -q 'func todayIndex' && index=1
  [ "$seed" -eq 0 ] && [ "$index" -eq 0 ] && continue
  checked=$((checked + 1))

  if [ "$seed" -eq 1 ]; then
    if code_lines "$path" | grep -q 'FesteUhr.anwenden('; then
      ok "$f: Start mit uitest-seed-session wendet die feste Uhr an"
    else
      why="$(exempt_for "$f" seed)"
      if [ -n "$why" ]; then ok "$f: Ausnahme seed ($why)"
      else fail "$f: Start mit uitest-seed-session ohne FesteUhr.anwenden (feste App-Uhr fehlt, Erwartung hängt am echten Kalendertag)"; fi
    fi
  fi

  hits="$(date_hits "$path")"
  if [ -n "$hits" ]; then
    why="$(exempt_for "$f" date)"
    if [ -n "$why" ]; then ok "$f: Ausnahme date ($why)"
    else
      fail "$f: Date() für den Tagesindex außerhalb von FesteUhr"
      printf '%s\n' "$hits" | awk -F'\t' -v f="$f" '{ print "       " f ":" $1 " (func " $2 "): " $3 }'
    fi
  elif [ "$seed" -eq 1 ] || [ "$index" -eq 1 ]; then
    ok "$f: kein Date() für den Tagesindex"
  fi
done

# Veraltete Ausnahmen.
for entry in "${EXEMPT[@]+"${EXEMPT[@]}"}"; do
  ef="${entry%%:*}"; rest="${entry#*:}"; er="${rest%%:*}"; why="${rest#*:}"
  if [ ! -f "$DIR/$ef" ]; then fail "Ausnahme $ef:$er: Datei fehlt (Liste veraltet)"; continue; fi
  if [ -z "$why" ] || [ "$why" = "$er" ] || [ "${#why}" -lt 20 ]; then fail "Ausnahme $ef:$er ohne Grund (mindestens 20 Zeichen)"; continue; fi
  case "$er" in
    seed) code_lines "$DIR/$ef" | grep -q 'uitest-seed-session' && ! code_lines "$DIR/$ef" | grep -q 'FesteUhr.anwenden(' || fail "Ausnahme $ef:seed: trifft nicht mehr zu (Liste veraltet)" ;;
    date) [ -n "$(date_hits "$DIR/$ef")" ] || fail "Ausnahme $ef:date: trifft nicht mehr zu (Liste veraltet)" ;;
    *) fail "Ausnahme $ef:$er: Regel unbekannt (seed oder date)" ;;
  esac
done

# KarteWocheUITests ist verpflichtend geprüft (AC-6), auch wenn die Suche sie einmal nicht findet.
if [ -f "$DIR/KarteWocheUITests.swift" ]; then
  if code_lines "$DIR/KarteWocheUITests.swift" | grep -q 'producibleDays'; then
    fail "KarteWocheUITests.swift: producibleDays ist noch da (hängt am echten Wochentag, AC-6 verlangt Entfernung)"
  else
    ok "KarteWocheUITests.swift: kein producibleDays"
  fi
else
  fail "KarteWocheUITests.swift fehlt"
fi
if [ -f "$DIR/KarteWocheUITests.swift" ]; then
  if code_lines "$DIR/KarteWocheUITests.swift" | grep -Eq 'festeUhr *= *nil|var festeUhr: *Date\?'; then
    fail "KarteWocheUITests.swift: festeUhr darf nie nil sein (jeder Test startet auf fester App-Uhr, Standard FesteUhr.wochenmitte2000)"
  else
    ok "KarteWocheUITests.swift: festeUhr nie nil"
  fi
fi
# #229 Runde 8 (AC-8, F002 Runde 2): Klassen mit `otherDayOffset` (rechnet ab `FesteUhr.tagImMonat`) starten auf fester
# App-Uhr am Tag mitten im Monat, sonst zeigt "gestern" am Monatsersten ins Vormonatsraster. Verlangt wird
# `festeUhr = FesteUhr.<Konstante>` außerhalb einer Kommentarzeile.
for f in DayDetailHabitsUITests.swift HabitStripUITests.swift; do
  if [ ! -f "$DIR/$f" ]; then fail "$f fehlt"; continue; fi
  if code_lines "$DIR/$f" | grep -Eq 'festeUhr *= *FesteUhr\.monatsmitte'; then
    ok "$f: startet mit fester App-Uhr (FesteUhr.monatsmitte…)"
  else
    fail "$f: startet ohne FesteUhr (festeUhr = FesteUhr.monatsmitte… fehlt; otherDayOffset setzt den 15. voraus)"
  fi
done
[ "$checked" -ge 1 ] || fail "keine Datei mit uitest-seed-session oder todayIndex gefunden (Suche kaputt)"

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
