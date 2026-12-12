#!/usr/bin/env bash
#
# probe-auftraege.sh - lokaler Lauf der Probe im echten Betrieb (#241, S14, AC-2)
#
# VERWENDUNG:
#   ./Scripts/probe-auftraege.sh                         # Auftragsliste DOCS/probe/auftragsliste.md
#   PROBE_LISTE=<pfad> PROBE_PROTOKOLL=<pfad> ./Scripts/probe-auftraege.sh
#   PROBE_MODELL=sonnet PROBE_WARTEN_MIN=60 ./Scripts/probe-auftraege.sh
#
# Startet ein leeres Wegwerf-Postgres und den Prüfdienst (server/test/kettendienst.ts, nur 127.0.0.1, erfundenes Testkonto).
# Je Satz der Auftragsliste baut ein Claude-Teilagent den Werkzeugaufruf aus Werkzeugliste, INSTRUCTIONS, forms und catalog des
# Prüfdienstes; der Hilfsteil server/test/probe/auftraege.ts schickt ihn per /test/tool und schreibt je Satz Aufruf, Annahme
# oder Ablehnung und Wortlaut ins Protokoll (Vorlage DOCS/probe/protokoll-vorlage.md). Kein Gerät, kein Betrieb, keine Secrets.
# Die rechnerweiten Sperren nimmt das Skript selbst und löst sie am Ende; der Aufrufer nimmt sie NICHT.
# Freigabe bei jedem Ende außer SIGKILL (normal, Fehler, INT/TERM/HUP auch beim Warten), nur der eigenen Sperren.
# Stand (Nachtrag AC-1): Code-SHA von HEAD und Code-Stand von server/ gehen per PROBE_STAND_CODE / PROBE_STAND_SERVER an den
# Hilfsteil; weicht der Arbeitsstand ab, steht „ungesicherte Änderungen“ dahinter. Den Fingerabdruck rechnet der Hilfsteil.
# Nur für den Selbsttest der Freigabe: PROBE_SPERRE_HEAVY, PROBE_SPERRE_LOOSE (eigene Sperrpfade), PROBE_HILFSTEIL (Ersatzbefehl).
#
# Exit 0: jeder Satz mit Aufruf und erwartetem Ergebnis. 1: Abweichung (siehe Protokoll). 2: Sperren oder Aufbau gescheitert.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
ROOT="$(pwd)"

LISTE="${PROBE_LISTE:-DOCS/probe/auftragsliste.md}"
PROTOKOLL="${PROBE_PROTOKOLL:-DOCS/probe/protokoll-lokal.md}"
WARTEN_MIN="${PROBE_WARTEN_MIN:-60}"
case "$LISTE" in /*) ;; *) LISTE="$ROOT/$LISTE" ;; esac
case "$PROTOKOLL" in /*) ;; *) PROTOKOLL="$ROOT/$PROTOKOLL" ;; esac

heavy=nein; loose=nein; kind=""; spaeter=0

# Gibt nur die Sperren frei, die dieser Lauf selbst genommen hat (nie fremde). Die Pfade sind für den Selbsttest der
# Freigabe per PROBE_SPERRE_HEAVY / PROBE_SPERRE_LOOSE überschreibbar; Standard sind die beiden rechnerweiten Sperren.
freigeben() {
  if [ "$loose" = ja ]; then rmdir "${PROBE_SPERRE_LOOSE:-/tmp/loose-ends-testlauf.lock}" 2>/dev/null || true; loose=nein; fi
  if [ "$heavy" = ja ]; then rmdir "${PROBE_SPERRE_HEAVY:-/tmp/heavy-build.lock}" 2>/dev/null || true; heavy=nein; fi
}
# Jedes Ende (normal, Fehler, INT/TERM/HUP von außen): erst den laufenden Hilfsteil beenden, dann die eigenen Sperren lösen.
# SIGKILL lässt sich nicht abfangen; dann bleiben die Sperren stehen und müssen von Hand geprüft werden.
ende() {
  trap - EXIT INT TERM HUP
  if [ -n "$kind" ]; then kill -TERM "$kind" 2>/dev/null || true; wait "$kind" 2>/dev/null || true; kind=""; fi
  freigeben
}
laut() { trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP; }
# Zwischen mkdir und dem Merken als „genommen“ darf kein Signal das Skript beenden, sonst bliebe eine Sperre verwaist:
# Signale werden dort nur vermerkt und direkt danach ausgeführt.
still() { trap 'spaeter=130' INT; trap 'spaeter=143' TERM; trap 'spaeter=129' HUP; }
trap ende EXIT
laut

# Beide Sperren oder keine; warten höchstens WARTEN_MIN Minuten (nachrangig hinter anderen schweren Läufen).
sperren_nehmen() {
  local ende=$((SECONDS + WARTEN_MIN * 60))
  while :; do
    still
    if mkdir "${PROBE_SPERRE_HEAVY:-/tmp/heavy-build.lock}" 2>/dev/null; then
      heavy=ja
      if mkdir "${PROBE_SPERRE_LOOSE:-/tmp/loose-ends-testlauf.lock}" 2>/dev/null; then loose=ja; fi
    fi
    laut
    [ "$spaeter" -eq 0 ] || exit "$spaeter"
    [ "$loose" = ja ] && return 0
    freigeben
    if [ "$SECONDS" -ge "$ende" ]; then
      echo "Abbruch: Sperren nach $WARTEN_MIN Minuten noch belegt" >&2
      return 1
    fi
    sleep 10 & wait $! 2>/dev/null
  done
}

if [ ! -f "$LISTE" ]; then echo "Abbruch: Auftragsliste fehlt: $LISTE" >&2; exit 2; fi
if ! command -v claude >/dev/null 2>&1; then echo "Abbruch: claude (Claude Code) nicht gefunden" >&2; exit 2; fi
if ! PROBE_LISTE="$LISTE" bash Tests/release/test-241-probe.sh --nur-liste >/dev/null; then
  echo "Abbruch: Auftragsliste unvollständig (Tests/release/test-241-probe.sh)" >&2; exit 2
fi

# Stand des Arbeitsordners: SHA, mit Vermerk, wenn Dateien (ohne .claude/) vom Commit abweichen.
stand() {
  local sha
  sha="$1"
  if [ -n "$(git status --porcelain -- "$2" ':(exclude).claude' 2>/dev/null)" ]; then sha="$sha (ungesicherte Änderungen)"; fi
  printf '%s' "$sha"
}
STAND_CODE="$(stand "$(git rev-parse HEAD)" .)"
STAND_SERVER="$(stand "$(git log -1 --format=%H -- server/)" server/)"

sperren_nehmen || exit 2
mkdir -p "$(dirname "$PROTOKOLL")"
echo "Probe: $(basename "$LISTE") gegen den lokalen Prüfdienst, Protokoll $PROTOKOLL"
code=0
# Im Hintergrund mit wait, damit ein Signal von außen sofort greift (ende beendet den Hilfsteil und löst die Sperren).
PROBE_VERSAND=/test/tool PROBE_MODELL="${PROBE_MODELL:-sonnet}" PROBE_STAND_CODE="$STAND_CODE" PROBE_STAND_SERVER="$STAND_SERVER" \
  ${PROBE_HILFSTEIL:-server/scripts/test-local.sh node test/probe/auftraege.ts} "$LISTE" "$PROTOKOLL" &
kind=$!
wait "$kind" || code=$?
kind=""
freigeben
case "$code" in
  0) echo "Ergebnis: BESTANDEN (jeder Satz wie erwartet)" ;;
  1) echo "Ergebnis: NICHT BESTANDEN (Abweichungen im Protokoll)" ;;
  *) echo "Ergebnis: ABBRUCH (Exit $code)"; code=2 ;;
esac
exit "$code"
