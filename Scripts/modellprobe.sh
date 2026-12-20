#!/usr/bin/env bash
#
# modellprobe.sh - Probe ohne PO: das Modell liefert Gewohnheiten über die echte Verbindung (#324)
#
# VERWENDUNG:
#   ./Scripts/modellprobe.sh [dienst]      # alle zehn Sätze gegen den Prüfdienst (Vorgabe)
#   ./Scripts/modellprobe.sh gegenprobe    # nur der Skala-Satz, `answer` fehlt im Eingabeschema: muss rot sein, weil `answer` als Text kommt
#   ./Scripts/modellprobe.sh app           # Modell-Lauf, danach zeigt die App im Simulator dieselben Lieferungen (ModellGewohnheitenUITests)
#   ./Scripts/modellprobe.sh durchgang     # die sieben Sätze des Durchgangs am iPhone samt Rücknahme gegen den Prüfdienst (#328)
#   ./Scripts/modellprobe.sh durchgang-app # die sechs Liefersätze als Modell-Lauf, danach spielt die App sie durch (DurchgangUITests)
#   ./Scripts/modellprobe.sh seiten        # fünf Sätze zum Seitenwechsel, je zwei Läufe, höchstens drei zugleich (#341)
#   MODELLPROBE_MODELL=sonnet MODELLPROBE_PROTOKOLL=<pfad> ./Scripts/modellprobe.sh
#   SIMULATOR_NAME=<gerät> KETTE_ZEITGRENZE_MIN=120 ./Scripts/modellprobe.sh app   # gilt für kettenprobe.sh
#
# Startet ein leeres Wegwerf-Postgres und den Prüfdienst (server/test/kettendienst.ts, nur 127.0.0.1, erfundenes Prüfkonto).
# Je Satz aus DOCS/probe/auftragsliste.md, Abschnitt „Sätze der Modellprobe (#324)“ bzw. „Sätze des Durchgangs (#328)“, ruft ein eigener claude-Lauf ohne Vorwissen die
# Werkzeuge selbst auf; der Hilfsteil server/test/probe/modell.ts schreibt die Aufrufe mit, bewertet sie und wiederholt einen roten
# Satz höchstens einmal. Protokoll: DOCS/probe/protokoll-modell.md, für den Durchgang DOCS/probe/protokoll-durchgang.md; je Modus ein
# Abschnitt, die anderen bleiben stehen. Der Durchgang erinnert 55 Minuten nach Beginn und bricht ab, wenn das nach 23:30 Uhr läge.
# seiten: je Lauf ein eigenes Prüfkonto, keine Wiederholung bei Rot, Protokoll DOCS/probe/protokoll-seitenwechsel.md.
# Kein Gerät, kein Betrieb, keine Secrets; dienst, gegenprobe, durchgang und seiten ohne Simulator, Bau und rechnerweite Sperren.
# app und durchgang-app übergeben an Scripts/kettenprobe.sh mit dem Modell-Lauf als KETTE_VORLAUF (Abschnitt „vorlauf“ bzw. „durchgang-vorlauf“). Prüfdienst, Sperren,
# Zeitgrenze, Aufräumen und Exit-Code kommen von dort; KETTE_GEGENPROBE ist hier nicht erlaubt.
# Stand: Code-SHA von HEAD und Code-Stand von server/ gehen per MODELLPROBE_STAND_CODE / MODELLPROBE_STAND_SERVER an den Hilfsteil;
# weicht der Arbeitsstand ab (ohne .claude/ und die Protokolle), steht „ungesicherte Änderungen“ dahinter.
#
# Exit 0: dienst und durchgang alle Sätze grün oder grün im zweiten Lauf, gegenprobe bestanden, seiten alle zehn Läufe grün. 1: sonst (siehe Protokoll). 2: Abbruch oder Aufbau.
#      app und durchgang-app: Exit-Code von kettenprobe.sh.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
ROOT="$(pwd)"

MODUS="${1:-dienst}"
LISTE="$ROOT/DOCS/probe/auftragsliste.md"
AUFRUF="Aufruf: $0 [dienst|gegenprobe|app|durchgang|durchgang-app|seiten]"
case "$MODUS" in durchgang*) VORGABE=DOCS/probe/protokoll-durchgang.md ;; seiten) VORGABE=DOCS/probe/protokoll-seitenwechsel.md ;; *) VORGABE=DOCS/probe/protokoll-modell.md ;; esac
PROTOKOLL="${MODELLPROBE_PROTOKOLL:-$VORGABE}"
case "$PROTOKOLL" in /*) ;; *) PROTOKOLL="$ROOT/$PROTOKOLL" ;; esac

if [ $# -gt 1 ]; then echo "$AUFRUF" >&2; exit 2; fi
case "$MODUS" in
  dienst|gegenprobe|durchgang|seiten) ;;
  app|durchgang-app)
    if [ "${KETTE_GEGENPROBE:-0}" != 0 ]; then
      echo "Abbruch: KETTE_GEGENPROBE gilt nicht für den Modus $MODUS (ist „${KETTE_GEGENPROBE}“)" >&2; exit 2
    fi ;;
  *) echo "$AUFRUF" >&2; exit 2 ;;
esac
if ! command -v claude >/dev/null 2>&1; then echo "Abbruch: claude (Claude Code) nicht gefunden" >&2; exit 2; fi

# Jedes Ende (normal, Fehler, INT/TERM/HUP von außen) beendet den laufenden Hilfsteil samt Datenbank.
kind=""
ende() {
  trap - EXIT INT TERM HUP
  if [ -n "$kind" ]; then kill -TERM "$kind" 2>/dev/null || true; wait "$kind" 2>/dev/null || true; kind=""; fi
}
trap ende EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

# Stand des Arbeitsordners: SHA, mit Vermerk, wenn Dateien vom Commit abweichen.
stand() {
  local sha
  sha="$1"
  if [ -n "$(git status --porcelain -- "$2" ':(exclude).claude' \
    ':(exclude)DOCS/probe/protokoll-modell.md' ':(exclude)DOCS/probe/protokoll-durchgang.md' \
    ':(exclude)DOCS/probe/protokoll-seitenwechsel.md' 2>/dev/null)" ]; then
    sha="$sha (ungesicherte Änderungen)"
  fi
  printf '%s' "$sha"
}
STAND_CODE="$(stand "$(git rev-parse HEAD)" .)"
STAND_SERVER="$(stand "$(git log -1 --format=%H -- server/)" server/)"

mkdir -p "$(dirname "$PROTOKOLL")"
vorlauf="" klasse=""
case "$MODUS" in
  app) vorlauf=vorlauf; klasse=ModellGewohnheitenUITests ;;
  durchgang-app) vorlauf=durchgang-vorlauf; klasse=DurchgangUITests ;;
esac
if [ -n "$klasse" ]; then
  printf -v KETTE_VORLAUF 'node %q %s %q %q' "$ROOT/server/test/probe/modell.ts" "$vorlauf" "$LISTE" "$PROTOKOLL"
  export KETTE_VORLAUF MODELLPROBE_STAND_CODE="$STAND_CODE" MODELLPROBE_STAND_SERVER="$STAND_SERVER"
  echo "Modellprobe, Modus $MODUS, Modell-Lauf und App über Scripts/kettenprobe.sh, Protokoll $PROTOKOLL"
  # exec: Signale und Exit-Code gehören damit kettenprobe.sh, das alles selbst aufräumt.
  exec Scripts/kettenprobe.sh "$klasse/"
fi
echo "Modellprobe, Modus $MODUS, gegen den lokalen Prüfdienst, Protokoll $PROTOKOLL"
code=0
# Im Hintergrund mit wait, damit ein Signal von außen sofort greift.
MODELLPROBE_STAND_CODE="$STAND_CODE" MODELLPROBE_STAND_SERVER="$STAND_SERVER" \
  server/scripts/test-local.sh node test/probe/modell.ts "$MODUS" "$LISTE" "$PROTOKOLL" &
kind=$!
wait "$kind" || code=$?
kind=""
case "$code" in
  0) echo "Ergebnis: BESTANDEN" ;;
  1) echo "Ergebnis: NICHT BESTANDEN (Befunde im Protokoll)" ;;
  *) echo "Ergebnis: ABBRUCH (Exit $code)"; code=2 ;;
esac
exit "$code"
