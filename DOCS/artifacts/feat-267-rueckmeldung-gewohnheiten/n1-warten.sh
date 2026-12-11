#!/bin/bash
# wartet im Sekundentakt auf freie Sperren (max 6 h), dann Kettenprobe; bei "noch belegt" erneut
ende=$((SECONDS+21600))
while [ $SECONDS -lt $ende ]; do
  if [ ! -e /tmp/heavy-build.lock ] && [ ! -e /tmp/loose-ends-testlauf.lock ] && [ ! -e /tmp/meditationstimer-uitest.lock ] && ! pgrep -x xcodebuild >/dev/null; then
    echo "Stand: $(git rev-parse HEAD) Beginn $(date)"
    out=$(KETTE_WARTEN_MIN=1 Scripts/kettenprobe.sh "$1" 2>&1); c=$?
    echo "$out" | tail -30
    if [ $c -eq 2 ] && echo "$out" | grep -q 'noch belegt'; then continue; fi
    echo "Ende $(date) EXIT=$c"; exit $c
  fi
  sleep 1
done
echo "Wartezeit abgelaufen"; exit 9
