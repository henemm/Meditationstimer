#!/usr/bin/env bash
# Prüfskript für #281: Hüllskript Scripts/mit-sperren.sh (rechnerweite Sperren nehmen, Befehl ausführen, freigeben).
# Spec: DOCS/specs/fast/feat-281-sperren-huelle.md, AC-1 bis AC-7; dazu F001-F004 aus der Gegenprüfung (Prozessbaum, stdin, Frist, Besitzer-Unterordner) sowie F006/F007 (zweite Gegenprüfung: Nachzügler im Baum, Prüfung von SPERR_FRIST/SPERR_TAKT).
# Nur Wegwerf-Sperrpfade (SPERRE_HEAVY, SPERRE_LOOSE im Temp-Ordner), kurzer Takt; kein xcodebuild, kein Simulator.
# Die echten /tmp/heavy-build.lock und /tmp/loose-ends-testlauf.lock werden nie angefasst.
#
# Aufruf: Tests/release/test-281-sperren.sh   (Zusammenfassung fürs Tor: Scripts/release-test-lauf.sh <dieses Skript>)
set -u
# Job-Kontrolle: Hintergrundjobs bekommen eine eigene Prozessgruppe und ignorieren SIGINT nicht (nötig für AC-3 INT).
set -m

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SKRIPT="$ROOT/Scripts/mit-sperren.sh"
T="$(mktemp -d "${TMPDIR:-/tmp}/test-281.XXXXXX")" || exit 2
export SPERRE_HEAVY="$T/heavy.lock" SPERRE_LOOSE="$T/loose.lock" SPERR_TAKT=0.2
unset MIT_SPERREN_AKTIV
H="$SPERRE_HEAVY"; L="$SPERRE_LOOSE"
FEHLER=0

aufraeumen() { rm -rf "$T"; }
trap aufraeumen EXIT

ok()   { echo "OK   $*"; }
fail() { echo "FAIL $*"; FEHLER=$((FEHLER + 1)); }
pruefe() { # <beschreibung> <befehl …>
  local b="$1"; shift
  if "$@"; then ok "$b"; else fail "$b"; fi
}
weg()    { [ ! -e "$H" ] && [ ! -e "$L" ]; }
laeuft() { local s; s="$(ps -o stat= -p "$1" 2>/dev/null)"; [ -n "$s" ] && [ "${s#Z}" = "$s" ]; }
einer_lebt() { local p; for p in "$@"; do laeuft "$p" && return 0; done; return 1; }
warte_bis() { # <sekunden> <befehl …>: wahr, sobald der Befehl wahr ist; falsch nach Ablauf
  local n=$(( $1 * 10 )); shift
  while [ "$n" -gt 0 ]; do "$@" && return 0; sleep 0.1; n=$((n - 1)); done
  return 1
}
ernte() { # <pid> <sekunden>: Rückgabewert des Jobs in RC, 124 bei Zeitüberschreitung (Job wird dann beendet)
  if warte_bis "$2" eval "! laeuft $1"; then wait "$1" 2>/dev/null; RC=$?
  else kill -KILL "$1" 2>/dev/null; wait "$1" 2>/dev/null; RC=124; fi
}
starte() { "$@" >"$T/out" 2>"$T/err" & PID=$!; }
gleich() { [ "$1" = "$2" ]; }

# --- AC-1: Erfolg, beide Sperren mit eigenem Besitzer-Unterordner während des Laufs ----------------------------------
SPERR_BESITZER=probe1 starte "$SKRIPT" bash -c 'ls -d "$SPERRE_HEAVY"/* "$SPERRE_LOOSE"/* > "'"$T"'/c1"'
ernte "$PID" 10
pruefe "AC-1 Rückgabewert 0 (ist $RC)" gleich "$RC" 0
pruefe "AC-1 während des Laufs: $H/probe1 vorhanden" grep -qsx "$H/probe1" "$T/c1"
pruefe "AC-1 während des Laufs: $L/probe1 vorhanden" grep -qsx "$L/probe1" "$T/c1"
pruefe "AC-1 danach beide Sperrordner weg" weg

# --- AC-2: Rückgabewert durchreichen, Befehl fehlt -> 127 -----------------------------------------------------------
starte "$SKRIPT" bash -c 'exit 3'; ernte "$PID" 10
pruefe "AC-2 exit 3 -> 3 (ist $RC)" gleich "$RC" 3
pruefe "AC-2 nach exit 3 beide Sperrordner weg" weg
starte "$SKRIPT" gibt-es-nicht-281-xyz; ernte "$PID" 10
pruefe "AC-2 Befehl fehlt -> 127 (ist $RC)" gleich "$RC" 127
pruefe "AC-2 nach fehlendem Befehl beide Sperrordner weg" weg

# --- AC-3: Signal an das Hüllskript beendet das Kind, gibt frei, 128 + Signal -----------------------------------------
for paar in TERM:143 INT:130 HUP:129; do
  sig="${paar%%:*}"; soll="${paar#*:}"; rm -f "$T/kind"
  starte "$SKRIPT" bash -c 'echo $$ > "'"$T"'/kind"; exec sleep 30'
  if warte_bis 10 test -s "$T/kind"; then
    kind="$(cat "$T/kind")"; kill -s "$sig" "$PID"; ernte "$PID" 10
    pruefe "AC-3 $sig -> $soll (ist $RC)" gleich "$RC" "$soll"
    pruefe "AC-3 $sig: Kindprozess beendet" warte_bis 3 eval "! laeuft $kind"
    pruefe "AC-3 $sig: beide Sperrordner weg" weg
    laeuft "$kind" && kill -KILL "$kind" 2>/dev/null
  else
    fail "AC-3 $sig: Kind startete nicht"; kill -KILL "$PID" 2>/dev/null; wait "$PID" 2>/dev/null
  fi
  rm -rf "$H" "$L"
done

# --- AC-4: fremde Sperre -> warten, fremde unverändert, danach laufen und freigeben --------------------------------
mkdir -p "$H/fremd4"
SPERR_BESITZER=probe4 starte "$SKRIPT" touch "$T/lief4"
sleep 1.5
pruefe "AC-4 Befehl lief nicht, solange die fremde Sperre liegt" test ! -e "$T/lief4"
pruefe "AC-4 fremde Sperre samt Unterordner unverändert" gleich "$(ls -A "$H")" fremd4
pruefe "AC-4 Wartemeldung genau einmal" gleich "$(grep -c . "$T/err")" 1
rmdir "$H/fremd4" "$H"
ernte "$PID" 10
pruefe "AC-4 nach Freigabe: Befehl lief, Rückgabewert 0 (ist $RC)" test "$RC" = 0 -a -e "$T/lief4"
pruefe "AC-4 danach beide Sperrordner weg" weg

# --- AC-5: TERM während des Wartens --------------------------------------------------------------------------------
mkdir -p "$L/fremd5"
SPERR_BESITZER=probe5 starte "$SKRIPT" touch "$T/lief5"
if warte_bis 10 test -d "$H/probe5"; then
  sleep 0.5; kill -TERM "$PID"; ernte "$PID" 10
  pruefe "AC-5 TERM beim Warten -> 143 (ist $RC)" gleich "$RC" 143
  pruefe "AC-5 fremde Sperre samt Unterordner unverändert" gleich "$(ls -A "$L")" fremd5
  pruefe "AC-5 eigene schon genommene Sperre weg" test ! -e "$H"
  pruefe "AC-5 Befehl lief nie" test ! -e "$T/lief5"
else
  fail "AC-5 eigene Sperre $H/probe5 wurde nicht genommen"; kill -KILL "$PID" 2>/dev/null; wait "$PID" 2>/dev/null
fi
rm -rf "$H" "$L"

# --- AC-6: verschachtelter Aufruf -> sofort 2, äußere Sperren unverändert -----------------------------------------
SPERR_BESITZER=aussen6 starte "$SKRIPT" bash -c '
  "$0" touch "$1/lief6"; echo $? > "$1/rc6"
  ls -A "$SPERRE_HEAVY" "$SPERRE_LOOSE" > "$1/ls6"' "$SKRIPT" "$T"
ernte "$PID" 10
pruefe "AC-6 äußerer Lauf endet ohne Hängen, Rückgabewert 0 (ist $RC)" gleich "$RC" 0
pruefe "AC-6 innerer Aufruf -> 2" gleich "$(cat "$T/rc6" 2>/dev/null)" 2
pruefe "AC-6 innerer Befehl lief nicht" test ! -e "$T/lief6"
pruefe "AC-6 äußere Sperren nach innerem Aufruf unverändert" \
  gleich "$(grep -c '^aussen6$' "$T/ls6" 2>/dev/null)" 2
pruefe "AC-6 danach beide Sperrordner weg" weg
rm -rf "$H" "$L"

# --- AC-7: ohne Befehl -> Meldung, 2, keine Sperre -----------------------------------------------------------------
starte "$SKRIPT"; ernte "$PID" 10
pruefe "AC-7 ohne Befehl -> 2 (ist $RC)" gleich "$RC" 2
pruefe "AC-7 Aufrufmeldung ausgegeben" test -s "$T/err"
pruefe "AC-7 keine Sperre genommen" weg

# --- F001 (Gegenprüfung): Signal beendet den ganzen Prozessbaum, auch Enkel -------------------------------------
rm -f "$T/enkel"
starte "$SKRIPT" bash -c 'bash -c "echo \$\$ > \"$0/enkel\"; exec sleep 30"; echo x' "$T"
if warte_bis 10 test -s "$T/enkel"; then
  enkel="$(cat "$T/enkel")"; kill -TERM "$PID"; ernte "$PID" 15
  pruefe "F001 TERM -> 143 (ist $RC)" gleich "$RC" 143
  pruefe "F001 Enkelprozess beendet" warte_bis 3 eval "! laeuft $enkel"
  pruefe "F001 beide Sperrordner weg" weg
  laeuft "$enkel" && kill -KILL "$enkel" 2>/dev/null
else
  fail "F001 Enkel startete nicht"; kill -KILL "$PID" 2>/dev/null; wait "$PID" 2>/dev/null
fi
rm -rf "$H" "$L"

# --- F002: stdin wird an den Befehl durchgereicht ------------------------------------------------------------------
pruefe "F002 echo hallo | mit-sperren.sh cat -> hallo" gleich "$(echo hallo | "$SKRIPT" cat 2>/dev/null)" hallo
pruefe "F002 danach beide Sperrordner weg" weg
rm -rf "$H" "$L"

# --- F003: Baum ignoriert TERM -> nach SPERR_FRIST mit KILL beenden, dann freigeben ------------------------------
rm -f "$T/kind3"
SPERR_FRIST=1 starte "$SKRIPT" bash -c 'trap "" TERM; echo $$ > "$0/kind3"; exec sleep 30' "$T"
if warte_bis 10 test -s "$T/kind3"; then
  kind="$(cat "$T/kind3")"; kill -TERM "$PID"; ernte "$PID" 8
  pruefe "F003 TERM trotz TERM-taubem Kind -> 143 (ist $RC)" gleich "$RC" 143
  pruefe "F003 TERM-taubes Kind beendet" warte_bis 3 eval "! laeuft $kind"
  pruefe "F003 beide Sperrordner weg" weg
  laeuft "$kind" && kill -KILL "$kind" 2>/dev/null
else
  fail "F003 Kind startete nicht"; kill -KILL "$PID" 2>/dev/null; wait "$PID" 2>/dev/null
fi
rm -rf "$H" "$L"

# --- F004: Besitzer-Unterordner lässt sich nicht anlegen -> 2, Befehl läuft nicht, freigegeben -------------------
SPERR_BESITZER=a/b starte "$SKRIPT" touch "$T/lief4b"; ernte "$PID" 10
pruefe "F004 Unterordner scheitert -> 2 (ist $RC)" gleich "$RC" 2
pruefe "F004 Befehl lief nicht" test ! -e "$T/lief4b"
pruefe "F004 Meldung ausgegeben" test -s "$T/err"
pruefe "F004 beide Sperrordner weg" weg
rm -rf "$H" "$L"

# --- F007: SPERR_FRIST / SPERR_TAKT ungültig -> 2, Befehl läuft nicht, keine Sperre -----------------------------
for paar in SPERR_FRIST=abc SPERR_FRIST=1.5 SPERR_TAKT=abc; do
  rm -f "$T/lief7"
  env "$paar" "$SKRIPT" touch "$T/lief7" >"$T/out" 2>"$T/err" & PID=$!; ernte "$PID" 10
  pruefe "F007 $paar -> 2 (ist $RC)" gleich "$RC" 2
  pruefe "F007 $paar: Befehl lief nicht" test ! -e "$T/lief7"
  pruefe "F007 $paar: keine Sperre genommen" weg
  rm -rf "$H" "$L"
done

# --- F006: TERM-taubes Kind startet laufend neue Prozesse -> nach Ende der Hülle lebt keiner davon ---------------
rm -f "$T/kind6" "$T/pids6"
SPERR_FRIST=1 starte "$SKRIPT" bash -c 'trap "" TERM; echo $$ > "$0/kind6"
  while :; do sleep 30 & echo $! >> "$0/pids6"; sleep 0.1; done' "$T"
if warte_bis 10 test -s "$T/pids6"; then
  kill -TERM "$PID"; ernte "$PID" 8
  pruefe "F006 TERM -> 143 (ist $RC)" gleich "$RC" 143
  alle6="$(cat "$T/kind6" "$T/pids6" | tr '\n' ' ')"
  pruefe "F006 kein Prozess des Baums überlebt ($(echo $alle6 | wc -w | tr -d ' ') PIDs)" \
    warte_bis 3 eval "! einer_lebt $alle6"
  pruefe "F006 beide Sperrordner weg" weg
  kill -KILL $(cat "$T/kind6" "$T/pids6") 2>/dev/null
else
  fail "F006 Kind startete nicht"; kill -KILL "$PID" 2>/dev/null; wait "$PID" 2>/dev/null
fi
rm -rf "$H" "$L"

echo
if [ "$FEHLER" -eq 0 ]; then echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; fi
echo "$FEHLER PRÜFUNG(EN) FEHLGESCHLAGEN"; exit 1
