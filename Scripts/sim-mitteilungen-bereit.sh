#!/bin/bash
# Wartet nach `simctl bootstatus`, bis der Mitteilungsserver eines Simulators Anfragen beantwortet (#229).
# Aufruf: Scripts/sim-mitteilungen-bereit.sh <UDID>    Exit 0: bereit, Exit 1: nach 300 s nicht bereit.
# Ursache (belegt am 2026-12-10 per `sample`): Nach dem Start hängt SpringBoard in __UNSUserNotificationServerRun_block_invoke
# -> -[UNSUserNotificationServer init] -> BGSystemTaskScheduler submitTaskRequest, einer synchronen Anfrage an den
# Hintergrunddienst (dasd). Solange geht die Anfrage der ersten App verloren: kein Freigabe-Fenster, und
# `pendingNotificationRequests` kehrt nie zurück. Eine feste Wartezeit reicht nicht (1 von 4 Läufen hing trotz 45 s).
# Bereit: drei gültige Aufzeichnungen hintereinander ohne diesen Aufruf; eine leere oder fehlgeschlagene zählt neu ab null.
# Kommt 60 s lang keine gültige Aufzeichnung zustande, bricht das Skript mit Warnung ab (Exit 1).
# Die Aufzeichnung wird direkt aus der Ausgabe gelesen, es entsteht keine Temporärdatei.
set -u
ID="${1:-}"
[ -n "$ID" ] || { echo "Aufruf: $0 <UDID>"; exit 2; }
MAX=300

SECONDS=0; free=0; hits=0; invalid=0; valid_at=0
while [ "$SECONDS" -lt "$MAX" ]; do
  pid="$(xcrun simctl spawn "$ID" launchctl list 2>/dev/null | awk '/com\.apple\.SpringBoard$/ {print $1; exit}')"
  stack=""
  case "$pid" in ''|*[!0-9]*) ;; *) stack="$(sample "$pid" 1 -file /dev/stdout 2>/dev/null)" ;; esac
  if [[ "$stack" != *"Call graph:"* ]]; then
    free=0; invalid=$((invalid + 1))
    if [ $((SECONDS - valid_at)) -ge 60 ]; then
      echo "⚠️  WARNUNG: seit 60 s keine gültige Aufzeichnung von SpringBoard ($invalid ungültig); Mitteilungsdienst nicht geprüft"
      exit 1
    fi
    sleep 1
  elif [[ "$stack" == *UNSUserNotificationServerRun* ]]; then
    valid_at=$SECONDS; free=0; hits=$((hits + 1)); sleep 3
  else
    valid_at=$SECONDS; free=$((free + 1))
    if [ "$free" -ge 3 ]; then
      echo "   → Mitteilungsdienst bereit nach $SECONDS s (Aufzeichnungen: $hits hängend, $invalid ungültig)"
      exit 0
    fi
  fi
done
echo "⚠️  WARNUNG: Mitteilungsdienst nach $SECONDS s nicht bereit (Aufzeichnungen: $hits hängend, $invalid ungültig); Tests mit Mitteilungen können hängen"
exit 1
