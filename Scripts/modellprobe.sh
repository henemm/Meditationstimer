#!/usr/bin/env bash
#
# modellprobe.sh - Probe ohne PO: das Modell liefert Gewohnheiten über die echte Verbindung (#324)
#
# VERWENDUNG:
#   ./Scripts/modellprobe.sh [dienst]      # alle zehn Sätze gegen den Prüfdienst (Vorgabe)
#   ./Scripts/modellprobe.sh gegenprobe    # nur der Skala-Satz, `answer` fehlt im Eingabeschema: muss rot sein, weil `answer` als Text kommt
#   ./Scripts/modellprobe.sh app           # Modell-Lauf, danach zeigt die App im Simulator dieselben Lieferungen (ModellGewohnheitenUITests)
#   MODELLPROBE_MODELL=sonnet MODELLPROBE_PROTOKOLL=<pfad> ./Scripts/modellprobe.sh
#   SIMULATOR_NAME=<gerät> KETTE_ZEITGRENZE_MIN=120 ./Scripts/modellprobe.sh app   # gilt für kettenprobe.sh
#
# Startet ein leeres Wegwerf-Postgres und den Prüfdienst (server/test/kettendienst.ts, nur 127.0.0.1, erfundenes Prüfkonto).
# Je Satz aus DOCS/probe/auftragsliste.md, Abschnitt „Sätze der Modellprobe (#324)“, ruft ein eigener claude-Lauf ohne Vorwissen die
# Werkzeuge selbst auf; der Hilfsteil server/test/probe/modell.ts schreibt die Aufrufe mit, bewertet sie und wiederholt einen roten
# Satz höchstens einmal. Protokoll: DOCS/probe/protokoll-modell.md, je Modus ein Abschnitt, der andere bleibt stehen.
# Kein Gerät, kein Betrieb, keine Secrets; dienst und gegenprobe ohne Simulator, Bau und rechnerweite Sperren.
# app übergibt an Scripts/kettenprobe.sh mit dem Modell-Lauf als KETTE_VORLAUF (Protokollabschnitt „vorlauf“). Prüfdienst, Sperren,
# Zeitgrenze, Aufräumen und Exit-Code kommen von dort; KETTE_GEGENPROBE ist hier nicht erlaubt.
# Stand: Code-SHA von HEAD und Code-Stand von server/ gehen per MODELLPROBE_STAND_CODE / MODELLPROBE_STAND_SERVER an den Hilfsteil;
# weicht der Arbeitsstand ab (ohne .claude/ und das Protokoll selbst), steht „ungesicherte Änderungen“ dahinter.
#
# Exit 0: dienst alle Sätze grün oder grün im zweiten Lauf, gegenprobe bestanden. 1: sonst (siehe Protokoll). 2: Abbruch oder Aufbau.
#      app: Exit-Code von kettenprobe.sh.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
ROOT="$(pwd)"

MODUS="${1:-dienst}"
LISTE="$ROOT/DOCS/probe/auftragsliste.md"
PROTOKOLL="${MODELLPROBE_PROTOKOLL:-DOCS/probe/protokoll-modell.md}"
case "$PROTOKOLL" in /*) ;; *) PROTOKOLL="$ROOT/$PROTOKOLL" ;; esac

if [ $# -gt 1 ]; then echo "Aufruf: $0 [dienst|gegenprobe|app]" >&2; exit 2; fi
case "$MODUS" in
  dienst|gegenprobe) ;;
  app)
    if [ "${KETTE_GEGENPROBE:-0}" != 0 ]; then
      echo "Abbruch: KETTE_GEGENPROBE gilt nicht für den Modus app (ist „${KETTE_GEGENPROBE}“)" >&2; exit 2
    fi ;;
  *) echo "Aufruf: $0 [dienst|gegenprobe|app]" >&2; exit 2 ;;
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
  if [ -n "$(git status --porcelain -- "$2" ':(exclude).claude' ':(exclude)DOCS/probe/protokoll-modell.md' 2>/dev/null)" ]; then
    sha="$sha (ungesicherte Änderungen)"
  fi
  printf '%s' "$sha"
}
STAND_CODE="$(stand "$(git rev-parse HEAD)" .)"
STAND_SERVER="$(stand "$(git log -1 --format=%H -- server/)" server/)"

mkdir -p "$(dirname "$PROTOKOLL")"
if [ "$MODUS" = app ]; then
  printf -v KETTE_VORLAUF 'node %q vorlauf %q %q' "$ROOT/server/test/probe/modell.ts" "$LISTE" "$PROTOKOLL"
  export KETTE_VORLAUF MODELLPROBE_STAND_CODE="$STAND_CODE" MODELLPROBE_STAND_SERVER="$STAND_SERVER"
  echo "Modellprobe, Modus app, Modell-Lauf und App über Scripts/kettenprobe.sh, Protokoll $PROTOKOLL"
  # exec: Signale und Exit-Code gehören damit kettenprobe.sh, das alles selbst aufräumt.
  exec Scripts/kettenprobe.sh ModellGewohnheitenUITests/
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
