#!/usr/bin/env bash
# poster-speicher.sh - Prüfung des Poster-Speichers eines Simulators (#229 Runde 5, AC-51).
# Spec: DOCS/specs/features/feature-229-7-kappung-poster.md, Entscheidung 4. Prüfung: Tests/release/test-229-5-poster.sh.
#
# Ursache: Der PosterBoard-Dienst des Simulators legt unter PRBPosterExtensionDataStore bei jedem Start neue
# Poster-Beschreibungen ab und räumt sie nie weg; nach Hunderten Neustarts hängt PosterBoard beim Laden in einer
# Absturzschleife. Liegt der Ordner über der Grenze, wird genau dieses Gerät heruntergefahren und geleert (erase).
#
# Einbinden: . Scripts/lib/poster-speicher.sh; Aufruf: poster_speicher_pruefen <udid>
# Grenze in KB per POSTER_GRENZE_KB überschreibbar (Vorgabe 1 GB = 1048576 KB).
# Je Aufruf genau eine Zeile „Poster-Speicher …“. Rückgabe: 0 geprüft (auch Ordner fehlt), 1 Leeren gescheitert,
# 2 keine UDID (dann kein einziger simctl-Aufruf), 3 ungültige Grenze/Größe (keine Löschung).

poster_speicher_pruefen() {
  local udid="${1:-}" grenze="${POSTER_GRENZE_KB:-1048576}" ordner kb
  # Nie ohne aufgelöste UDID leeren.
  if [ -z "$udid" ]; then
    echo "Poster-Speicher: Gerät nicht gefunden (keine UDID), nichts geprüft"
    return 2
  fi
  ordner="$HOME/Library/Developer/CoreSimulator/Devices/$udid/data/Library/Application Support/PRBPosterExtensionDataStore"
  if [ ! -d "$ordner" ]; then
    echo "Poster-Speicher $udid: Ordner fehlt, nichts zu tun"
    return 0
  fi
  kb=$(du -sk "$ordner" 2>/dev/null | cut -f1)
  kb="${kb:-0}"
  # Fail-closed: nicht numerisch, überlang (über 15 Ziffern) oder ein Vergleich, der nicht ausdrücklich „größer“
  # oder „nicht größer“ ergibt, führt nie in den Löschzweig.
  local vergleich=2
  case "$grenze$kb" in
    *[!0-9]*) ;;
    *) if [ "${#grenze}" -le 15 ] && [ "${#kb}" -le 15 ]; then
         [ "$kb" -gt "$grenze" ] 2>/dev/null; vergleich=$?
       fi ;;
  esac
  if [ "$vergleich" -eq 1 ]; then
    echo "Poster-Speicher $udid: $kb KB, unter Grenze ($grenze KB)"
    return 0
  fi
  if [ "$vergleich" -ne 0 ]; then
    echo "Poster-Speicher $udid: ungültige Grenze/Größe (Grenze „${grenze}“, Größe „${kb}“), keine Löschung"
    return 3
  fi
  xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
  if xcrun simctl erase "$udid" >/dev/null; then
    echo "Poster-Speicher $udid: $kb KB über Grenze ($grenze KB), erase ausgeführt"
    return 0
  fi
  echo "Poster-Speicher $udid: $kb KB über Grenze ($grenze KB), erase gescheitert"
  return 1
}
