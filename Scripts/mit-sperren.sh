#!/usr/bin/env bash
#
# mit-sperren.sh - führt einen schweren Lauf unter beiden rechnerweiten Sperren aus (#281, aus #229 Runde 5)
#
# VERWENDUNG:
#   ./Scripts/mit-sperren.sh <befehl> [argumente …]
#   z. B. ./Scripts/mit-sperren.sh xcodebuild test …   oder   ./Scripts/mit-sperren.sh python3 .claude/hooks/qa_gate.py --run
#
# Schwere Läufe (xcodebuild, Simulator) dürfen auf einem Rechner nie parallel laufen, auch nicht projektübergreifend.
# Das Skript nimmt nacheinander beide Sperrordner per mkdir, legt sofort den eigenen Besitzer-Unterordner an, führt den
# Befehl als Kindprozess aus und gibt dessen Rückgabewert weiter. Auf jedem Weg (Ende, Fehler, INT, TERM, HUP) gibt es
# genau das frei, was es selbst angelegt hat: erst den Unterordner, dann den Sperrordner. Fremde Sperren bleiben
# unverändert; ist eine belegt, wartet es und meldet einmal, worauf. Bei einem Signal wird zuerst der ganze
# Prozessbaum des Befehls beendet (Nachfahren rekursiv per pgrep -P, alle mit TERM; wer nach SPERR_FRIST Sekunden noch
# lebt, mit KILL), erst dann wird freigegeben; Rückgabewert 128 + Signalnummer. stdin wird an den Befehl durchgereicht.
# Lässt sich der Besitzer-Unterordner nicht anlegen, gibt es frei und endet mit 2, ohne den Befehl auszuführen.
#
# Reihenfolge (#363): Wer wartet, stellt sich in "<sperrordner>.warte" an (Karte "<zeit>-<pid>"); nur die vorderste
# lebende Karte versucht mkdir. Auch ein Dauerläufer reiht sich bei jedem Lauf hinten ein. Der Sperrordner bleibt wie
# bisher: Nehmer, die nur mkdir kennen (Loose Ends, henemm-infra), laufen unverändert, werden weder blockiert noch
# ausgesperrt, sind aber an die Reihenfolge nicht gebunden.
#
# NICHT einhüllen: kettenprobe.sh, uitest-neuer-simulator.sh, probe-auftraege.sh - sie nehmen die Sperren selbst.
# Ein Aufruf innerhalb eines laufenden mit-sperren.sh (MIT_SPERREN_AKTIV gesetzt) bricht sofort mit 2 ab.
#
# Variablen:
#   SPERRE_HEAVY    Sperrordner 1 (Vorgabe /tmp/heavy-build.lock)
#   SPERRE_LOOSE    Sperrordner 2 (Vorgabe /tmp/loose-ends-testlauf.lock)
#   SPERR_BESITZER  Name des Besitzer-Unterordners (Vorgabe feat-229.<pid>)
#   SPERR_TAKT      Sekunden zwischen zwei Versuchen beim Warten (Vorgabe 15; positive Zahl, Dezimalpunkt erlaubt)
#   SPERR_FRIST     ganze Sekunden (>= 0), die der Prozessbaum nach TERM hat, bevor KILL folgt (Vorgabe 10); vor dem
#                   KILL wird der Baum angehalten (STOP) und neu eingesammelt, damit keine Nachzügler überleben.
#   Ungültiges SPERR_TAKT oder SPERR_FRIST: Meldung, Rückgabewert 2, keine Sperre genommen.
#   MIT_SPERREN_AKTIV  wird an den Befehl exportiert (Schutz vor Verschachtelung)
#
# Rückgabewerte: der des Befehls (127 = nicht gefunden); 2 = Aufruffehler, ungültige Variable, verschachtelt oder
# Unterordner nicht anlegbar; 128 + n bei Signal n.
set -u

if [ $# -eq 0 ]; then
  echo "Aufruf: $0 <befehl> [argumente …]" >&2
  exit 2
fi
if [ -n "${MIT_SPERREN_AKTIV:-}" ]; then
  echo "mit-sperren.sh: läuft schon innerhalb von mit-sperren.sh (MIT_SPERREN_AKTIV), Abbruch statt Selbstblockade." >&2
  exit 2
fi

HEAVY="${SPERRE_HEAVY:-/tmp/heavy-build.lock}"
LOOSE="${SPERRE_LOOSE:-/tmp/loose-ends-testlauf.lock}"
BESITZER="${SPERR_BESITZER:-feat-229.$$}"
TAKT="${SPERR_TAKT:-15}"
FRIST="${SPERR_FRIST:-10}"
case "$FRIST" in
  ""|*[!0-9]*) echo "mit-sperren.sh: SPERR_FRIST muss eine ganze Zahl >= 0 sein (ist '$FRIST')." >&2; exit 2 ;;
esac
FRIST=$((10#$FRIST))
case "$TAKT" in
  ""|*[!0-9.]*|.|*.*.*) echo "mit-sperren.sh: SPERR_TAKT muss eine positive Zahl sein (ist '$TAKT')." >&2; exit 2 ;;
  *[1-9]*) ;;
  *) echo "mit-sperren.sh: SPERR_TAKT muss eine positive Zahl sein (ist '$TAKT')." >&2; exit 2 ;;
esac
heavy_eigen=0; loose_eigen=0; hg=""; karten=""

loese() { # <sperrordner>: eigenen Unterordner, dann Sperrordner entfernen
  rmdir "$1/$BESITZER" 2>/dev/null
  rmdir "$1" 2>/dev/null
}

freigeben() {
  local k
  for k in $karten; do rmdir "$k" 2>/dev/null; done
  karten=""
  if [ "$loose_eigen" -eq 1 ]; then loese "$LOOSE"; loose_eigen=0; fi
  if [ "$heavy_eigen" -eq 1 ]; then loese "$HEAVY"; heavy_eigen=0; fi
}

nachfahren() { # <pid>: alle Nachfahren, rekursiv
  local k
  for k in $(pgrep -P "$1"); do echo "$k"; nachfahren "$k"; done
}

lebt_einer() { # <pid …>: wahr, solange einer davon lebt (Zombies zählen nicht)
  local p s
  for p in "$@"; do
    s="$(ps -o stat= -p "$p" 2>/dev/null)"
    if [ -n "$s" ] && [ "${s#Z}" = "$s" ]; then return 0; fi
  done
  return 1
}

vereinige() { # <pid …>: Liste ohne Doppelte, sortiert
  echo "$@" | tr ' ' '\n' | grep . | sort -un | tr '\n' ' '
}

beende_baum() { # <pid>: ganzen Baum mit TERM beenden, nach FRIST Sekunden Überlebende mit KILL
  local baum alt n
  baum="$(vereinige "$1" $(nachfahren "$1"))"
  kill -TERM $baum 2>/dev/null
  n=$((FRIST * 10))
  while [ "$n" -gt 0 ] && lebt_einer $baum; do sleep 0.1; n=$((n - 1)); done
  if lebt_einer $baum; then
    # Nachzügler (F006): Baum anhalten und neu einsammeln, bis nichts mehr dazukommt, dann alle mit KILL
    alt=""
    while [ "$baum" != "$alt" ]; do
      alt="$baum"; kill -STOP $baum 2>/dev/null
      baum="$(vereinige $alt $(nachfahren "$1"))"
    done
    kill -KILL $baum 2>/dev/null
  fi
  wait "$1" 2>/dev/null
}

beende() { # <signalnummer>: Prozessbaum (oder Warte-Schlaf) beenden, freigeben, 128 + n
  trap '' INT TERM HUP
  if [ -n "$hg" ]; then beende_baum "$hg"; fi
  freigeben
  exit $((128 + $1))
}

zeit() { # Zeitstempel mit Mikrosekunden, ziffernweise sortierbar
  perl -MTime::HiRes=time -e 'printf "%017.6f", time'
}

an_der_reihe() { # <wartelisteordner> <meine karte>: wahr, wenn keine lebende ältere Karte davor steht
  local t pid
  for t in $(ls -A "$1" 2>/dev/null | sort); do
    pid="${t##*-}"
    if kill -0 "$pid" 2>/dev/null; then
      [ "$t" = "$2" ]; return
    fi
    rmdir "$1/$t" 2>/dev/null   # Karte eines beendeten Wartenden
  done
  return 0
}

nimm() { # <sperrordner> <flagname>: der Reihe nach anstellen, dann mkdir; Flag setzen, Unterordner anlegen
  # Warteliste "<sperrordner>.warte" mit je einer Karte "<zeit>-<pid>": nur wer vorn steht, versucht mkdir (fair unter
  # mit-sperren.sh-Nutzern). Das Format der Sperre selbst bleibt unverändert; Fremde (nur mkdir) werden weder
  # blockiert noch ausgesperrt, drängeln aber weiter wie bisher.
  local gemeldet=0 warte="$1.warte" karte
  mkdir -p "$warte" 2>/dev/null
  karte="$(zeit)-$$"
  if mkdir "$warte/$karte" 2>/dev/null; then karten="$karten $warte/$karte"; else karte=""; fi
  until { [ -z "$karte" ] || an_der_reihe "$warte" "$karte"; } && mkdir "$1" 2>/dev/null && eval "$2=1"; do
    if [ "$gemeldet" -eq 0 ]; then
      echo "mit-sperren.sh: warte auf $1 (belegt von: $(ls -A "$1" 2>/dev/null | tr '\n' ' '))" >&2
      gemeldet=1
    fi
    sleep "$TAKT" & hg=$!
    wait "$hg"; hg=""
  done
  if [ -n "$karte" ]; then rmdir "$warte/$karte" 2>/dev/null; fi
  if ! mkdir "$1/$BESITZER" 2>/dev/null; then
    echo "mit-sperren.sh: Besitzer-Unterordner $1/$BESITZER nicht anlegbar, Abbruch." >&2
    freigeben
    exit 2
  fi
}

trap 'beende 2' INT
trap 'beende 15' TERM
trap 'beende 1' HUP
trap freigeben EXIT

nimm "$HEAVY" heavy_eigen
nimm "$LOOSE" loose_eigen

export MIT_SPERREN_AKTIV=1
"$@" <&0 & hg=$!
wait "$hg"; rc=$?
hg=""
freigeben
exit "$rc"
