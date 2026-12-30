#!/usr/bin/env bash
# Prüft gebaute App-Pakete auf das Icon „Ruhiger Ring“ (#411): Assets.car muss die Ebenen „ring“ und „punkt“ enthalten
# und darf keine der alten flachen Dateien (app-icon*.png) mehr führen.
# Aufruf: ./Scripts/pruefe-appicon.sh <Paket.app> [<Paket.app> …]   (Exit 0 = alle tragen das neue Icon)
set -u
[ "$#" -ge 1 ] || { echo "Aufruf: $0 <Paket.app> …" >&2; exit 2; }
fehler=0
for paket in "$@"; do
  inhalt="$(xcrun assetutil --info "$paket/Assets.car" 2>/dev/null)"
  grund=""
  for ebene in ring punkt; do
    grep -Eq "\"(Name|RenditionName)\" : \"([^\"]*[/_])?${ebene}([._-][^\"]*)?\"" <<<"$inhalt" || grund="$grund Ebene „$ebene“ fehlt;"
  done
  grep -q '"app-icon[^"]*\.png"' <<<"$inhalt" && grund="$grund altes Icon noch enthalten;"
  if [ -z "$grund" ]; then echo "ok   $paket"; else echo "FAIL $paket:$grund"; fehler=1; fi
done
exit "$fehler"
