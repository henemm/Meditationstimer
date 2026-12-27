# shellcheck shell=bash
# Auswertung der Protokolle von Scripts/run-uitests.sh (#229 Runde 4), ohne Simulator prüfbar:
# Tests/release/test-229-4-wacklig.sh. Wird eingebunden, nicht ausgeführt.

# uitest_tests <wacklig|rot|offen> <protokoll>...: ein Test je Zeile („Ziel.Klasse methode“), über alle Protokolle eines Aufrufs.
# wacklig = derselbe Test war rot und grün (Wiederholung, feste Durchläufe oder zweiter Versuch nach Code 64);
# rot = rot und nie grün; offen = im ersten genannten Protokoll begonnen und nie zu Ende gekommen (Abbruch).
uitest_tests() {
  local art="$1"; shift
  LC_ALL=C awk -v art="$art" '
    match($0, /Test Case .-\[[^]]+\]. (started|passed|failed|skipped)/) {
      treffer = substr($0, RSTART, RLENGTH)
      name = treffer; sub(/^[^[]*\[/, "", name); sub(/\].*$/, "", name)
      wort = treffer; sub(/^.* /, "", wort)
      if (!(name in gesehen)) { gesehen[name] = 1; folge[++anzahl] = name }
      zahl[name, wort]++
      if (FILENAME == ARGV[1]) laeuft[name] += (wort == "started") ? 1 : -1
    }
    END {
      for (i = 1; i <= anzahl; i++) {
        n = folge[i]; gruen = zahl[n, "passed"] + 0; rot = zahl[n, "failed"] + 0
        if (art == "wacklig" && rot && gruen) print n
        if (art == "rot" && rot && !gruen) print n
        if (art == "offen" && laeuft[n] > 0) print n
      }
    }' "$@"
}

# uitest_ausgefuehrt <protokoll>: größte Zahl aus den Zeilen „Executed N test(s)“ (xcodebuild meldet je Suite und gesamt), 0 ohne
# solche Zeile. Nur N >= 1 belegt, dass ein Test lief; „TEST SUCCEEDED“ allein tut das nicht (#33, #29).
uitest_ausgefuehrt() {
  LC_ALL=C sed -n 's/.*Executed \([0-9][0-9]*\) tests\{0,1\}.*/\1/p' "$1" 2>/dev/null | sort -n | tail -1 | grep . || echo 0
}

# uitest_abschluss <protokoll> [<protokoll des ersten Versuchs>]: druckt das Ergebnis eines Aufrufs, vermerkt wacklige Tests auch
# im Protokoll. Rückgabe: 0 alles grün (mit N >= 1 ausgeführten Tests), 1 rot oder kein Test gelaufen, 3 kein dauerhaftes Rot, aber mindestens ein wackliger Test.
uitest_abschluss() {
  local log="$1" strich="═══════════════════════════════════════════════════════════════════════" wacklig rot offen code=1
  [ -f "$log" ] || : >"$log"
  wacklig=$(uitest_tests wacklig "$@"); rot=$(uitest_tests rot "$@"); offen=$(uitest_tests offen "$@")
  if [ -z "$rot$wacklig" ]; then
    if grep -q "TEST SUCCEEDED" "$log"; then
      if [ "$(uitest_ausgefuehrt "$log")" -ge 1 ]; then code=0; else code=4; fi
    fi
  elif [ -z "$rot$offen" ] && grep -qE "TEST (SUCCEEDED|FAILED)" "$log"; then
    code=3
  fi

  echo ""
  echo "$strich"
  case "$code" in
    0) echo "  ✅ ALLE TESTS BESTANDEN" ;;
    3) echo "  ⚠️  KEIN GRÜN: wacklige Tests (im selben Aufruf rot und grün)" ;;
    4) echo "  ❌ KEIN TEST AUSGEFÜHRT (kein „Executed N tests“ mit N >= 1; Filter prüfen)" ;;
    *) echo "  ❌ TESTS FEHLGESCHLAGEN" ;;
  esac
  echo "$strich"
  if [ -n "$wacklig" ]; then
    echo ""
    printf '%s\n' "$wacklig" | sed 's/^/WACKLIG: /' | tee -a "$log"
    echo ""
  fi
  if [ "$code" -eq 1 ]; then
    echo ""
    echo "Fehlgeschlagene Tests:"
    grep -h "failed" "$@" 2>/dev/null || echo "  (keine Details verfügbar)"
    echo ""
  fi
  [ "$code" -eq 4 ] && return 1
  return "$code"
}
