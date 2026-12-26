#!/usr/bin/env bash
# derived-data.sh - eigener DerivedData-Ordner des Projekts am wirklichen Ort (#358, henemm-infra#976).
# Einbinden: . Scripts/lib/derived-data.sh
#   derived_data_projektordner <projekt> <schema>  -> druckt den echten Pfad (Verweise aufgelöst), Rückgabe 0;
#                                                     sonst nichts auf stdout, Meldung auf stderr, Rückgabe 1.
#   derived_data_bereinigen <projekt> <schema>     -> leert nur diesen Ordner; Rückgabe 0 geleert, 1 nichts gelöscht.
# BUILD_DIR aus xcodebuild -showBuildSettings endet auf <DerivedData>/<Name-Hash>/Build/Products; zwei Ebenen darüber
# liegt der Projektordner. Andere Gestalt = nichts löschen (fail-closed).

derived_data_projektordner() {
  local projekt="$1" schema="$2" bd ordner echt
  bd=$(xcodebuild -project "$projekt" -scheme "$schema" -showBuildSettings 2>/dev/null \
        | sed -n 's/^[[:space:]]*BUILD_DIR = //p' | head -1)
  if [ -z "$bd" ]; then
    echo "DerivedData: BUILD_DIR nicht ermittelbar, nichts gelöscht" >&2; return 1
  fi
  case "$bd" in
    */Build/Products) ordner="${bd%/Build/Products}" ;;
    *) echo "DerivedData: unerwarteter BUILD_DIR '$bd', nichts gelöscht" >&2; return 1 ;;
  esac
  if [ ! -d "$ordner" ]; then
    echo "DerivedData: Projektordner '$ordner' fehlt, nichts zu löschen" >&2; return 1
  fi
  echo "$ordner" | grep -q -- '-[a-z]\{20,\}$' || { echo "DerivedData: '$ordner' hat nicht die Gestalt <Name>-<Hash>, nichts gelöscht" >&2; return 1; }
  echt=$(cd -P "$ordner" 2>/dev/null && pwd -P) || { echo "DerivedData: '$ordner' nicht auflösbar, nichts gelöscht" >&2; return 1; }
  [ -n "$echt" ] && [ "$echt" != "/" ] || return 1
  echo "$echt"
}

derived_data_bereinigen() {
  local echt
  echt=$(derived_data_projektordner "$1" "$2") || return 1
  rm -rf "$echt"
  echo "DerivedData: eigener Projektordner geleert ($echt)"
}
