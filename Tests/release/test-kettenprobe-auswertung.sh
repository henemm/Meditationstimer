#!/usr/bin/env bash
# Prüft die Auswertung von Scripts/kettenprobe.sh mit Beispielprotokollen, ohne Simulator (#259, AC-9 und AC-24):
# Exit 0 nur bei N ≥ 1, 0 übersprungen, 0 rot, TEST SUCCEEDED und ohne stille Wiederholung nach „Code=64“.
# Dazu #260, AC-27: Belegname je Klasse, Klassenliste und Gesamturteil (die Einzelfahrt ist eine Attrappe).
# Aufruf: ./Tests/release/test-kettenprobe-auswertung.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.."
SCRIPT="Scripts/kettenprobe.sh"
export KETTE_LUECKE_S=0   # keine echte Wartezeit zwischen den Klassen
PASS=0; FAIL=0
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

check() { # check <name> <bedingung-ergebnis 0/1> <detail>
  if [ "$2" -eq 0 ]; then echo "PASS: $1"; PASS=$((PASS+1))
  else echo "FAIL: $1 — $3"; FAIL=$((FAIL+1)); fi
}
[ -x "$SCRIPT" ] && bash -n "$SCRIPT"; check "Skript vorhanden, ausführbar, gültige Syntax" $? "$SCRIPT"
# shellcheck source=/dev/null
. "$SCRIPT"

# erwarte <name> <exit 0/1> <erwarteter Text> <xcuitest-log> [<ausgabe von run-uitests.sh>]
erwarte() {
  local name="$1" soll="$2" text="$3" out ist; shift 3
  out=$(auswerten "$@"); ist=$?
  [ "$ist" -eq "$soll" ] && printf '%s' "$out" | grep -qF -- "$text"
  check "$name" $? "Exit $ist statt $soll oder „${text}“ fehlt in: $out"
}
log() { printf '%b' "$2" >"$TMP/$1"; echo "$TMP/$1"; }

KLASSE="Test Suite 'KettenprobeMeditationUITests' passed at 2026-12-10 09:00:00.000.\n"
OK=$(log gruen "$KLASSE\t Executed 9 tests, with 0 failures (0 unexpected) in 900.1 (900.2) seconds\n** TEST SUCCEEDED **\n")
erwarte "voll grün" 0 "Executed 9 tests, 0 übersprungen, 0 fehlgeschlagen" "$OK"
erwarte "ein einzelner Test (Einzahl)" 0 "Executed 1 tests" \
  "$(log einzel "\t Executed 1 test, with 0 failures (0 unexpected) in 12.0 (12.1) seconds\n** TEST SUCCEEDED **\n")"
erwarte "kein einziger Test trotz TEST SUCCEEDED" 1 "kein einziger Test" \
  "$(log null "\t Executed 0 tests, with 0 failures (0 unexpected) in 0.0 (0.0) seconds\n** TEST SUCCEEDED **\n")"
erwarte "keine Ergebniszeile trotz TEST SUCCEEDED" 1 "kein einziger Test" "$(log ohne "** TEST SUCCEEDED **\n")"
erwarte "übersprungene Tests (Mehrzahl)" 1 "9 tests, 2 übersprungen" \
  "$(log skip "\t Executed 9 tests, with 2 tests skipped and 0 failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST SUCCEEDED **\n")"
erwarte "ein übersprungener Test (Einzahl)" 1 "1 tests, 1 übersprungen" \
  "$(log skip1 "\t Executed 1 test, with 1 test skipped and 0 failures (0 unexpected) in 1.0 (1.1) seconds\n** TEST SUCCEEDED **\n")"
erwarte "rote Tests" 1 "9 tests, 1 übersprungen, 12 fehlgeschlagen" \
  "$(log rot "\t Executed 9 tests, with 1 test skipped and 12 failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST FAILED **\n")"
erwarte "die letzte Ergebniszeile zählt" 1 "Executed 5 tests, 0 übersprungen, 1 fehlgeschlagen" \
  "$(log letzte "\t Executed 2 tests, with 0 failures (0 unexpected) in 1.0 (1.0) seconds\n\t Executed 5 tests, with 1 failure (0 unexpected) in 2.0 (2.0) seconds\n** TEST FAILED **\n")"
erwarte "Abbruch ohne TEST SUCCEEDED" 1 "TEST SUCCEEDED: nein" \
  "$(log abbruch "\t Executed 9 tests, with 0 failures (0 unexpected) in 9.0 (9.1) seconds\n")"
erwarte "Code=64 im Protokoll" 1 "still wiederholt" \
  "$(log code64 "Error Domain=FBSOpenApplicationServiceErrorDomain Code=64\n\t Executed 9 tests, with 0 failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST SUCCEEDED **\n")"
# run-uitests.sh überschreibt beim zweiten Versuch das Protokoll: dort ist „Code=64“ dann verschwunden.
erwarte "Code=64 nur noch in der Ausgabe von run-uitests.sh" 1 "still wiederholt" "$OK" \
  "$(log runner "  VERSUCH 1/2\nError Code=64\n  VERSUCH 2/2 (nach DerivedData-Cleanup)\n  ALLE TESTS BESTANDEN\n")"
erwarte "Ausgabe mit nur einem Versuch" 0 "BESTANDEN" "$OK" "$(log runner1 "  VERSUCH 1/2\n  ALLE TESTS BESTANDEN\n")"
erwarte "fehlendes Protokoll" 1 "kein Testprotokoll" "$TMP/gibt-es-nicht"

# --- #262 N2: feste Testzahl je Klasse ---
# zahl_log <n>: ein voll grünes Protokoll mit n Tests
zahl_log() { log "n$1" "\t Executed $1 tests, with 0 failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST SUCCEEDED **\n"; }
W=$(soll_tests KettenprobeWorkoutUITests 2>/dev/null); W=${W:-4}
erwarte "ganze Klasse mit genau der Sollzahl" 0 "Ergebnis: BESTANDEN" "$(zahl_log "$W")" "" KettenprobeWorkoutUITests/
erwarte "eine Prüfung weniger als Soll" 1 "Testzahl von KettenprobeWorkoutUITests: Soll $W, Ist $((W-1))" "$(zahl_log $((W-1)))" "" KettenprobeWorkoutUITests/
erwarte "eine Prüfung mehr als Soll" 1 "Testzahl von KettenprobeWorkoutUITests: Soll $W, Ist $((W+1))" "$(zahl_log $((W+1)))" "" KettenprobeWorkoutUITests/
erwarte "ganze Klasse ohne Soll" 1 "keine Testzahl hinterlegt" "$(zahl_log 4)" "" KettenprobeGibtEsNichtUITests/
erwarte "Einzeltest hat kein Soll" 0 "Ergebnis: BESTANDEN" "$(zahl_log 1)" "" KettenprobeWorkoutUITests/testEins
for k in $(testklassen); do
  ist=$(grep -cE '^[[:space:]]*func test' "LeanHealthTimerUITests/$k.swift"); soll=$(soll_tests "$k" 2>/dev/null)
  [ -n "$soll" ] && [ "$soll" = "$ist" ]; check "Soll von $k entspricht der Datei" $? "Soll „${soll}“, in der Datei $ist"
done

# --- #260 AC-27: Belegname, Pflicht zum Video ---
# name_ist <filter> <erwarteter Belegname>
name_ist() {
  local ist; ist=$(beleg_name "$1" 2>/dev/null)
  [ "$ist" = "$2" ]; check "Belegname von „${1}“ ist $2" $? "ist „${ist}“"
}
name_ist KettenprobeMeditationUITests/ kettenprobe-meditation
name_ist KettenprobeWorkoutUITests/ kettenprobe-workout
name_ist KettenprobeWorkoutUITests/testEins kettenprobe-teil
name_ist AndereUITests/testEins kettenprobe-teil
# Passt der Klassenname nicht, trägt der Beleg einen Namen, den keine Bereichsklasse und kein Teillauf schreibt.
name_ist AndereUITests/ klasse-AndereUITests
name_ist KettenprobeUITests/ klasse-KettenprobeUITests
name_ist KettenprobeTeilUITests/ klasse-KettenprobeTeilUITests

# video_ist <filter> <bisheriger Code> <erwarteter Code>
video_ist() {
  local ist; ist=$(code_ohne_video "$1" "$2" 2>/dev/null)
  [ "$ist" = "$3" ]; check "fehlendes Video bei „${1}“ macht aus Exit $2 Exit $3" $? "ist „${ist}“"
}
video_ist KettenprobeMeditationUITests/ 0 3
video_ist KettenprobeWorkoutUITests/ 0 3
video_ist KettenprobeWorkoutUITests/ 1 1
video_ist KettenprobeWorkoutUITests/testEins 0 0

# --- #260 AC-27: Klassenliste ---
echte=$(testklassen 2>/dev/null)
soll=$(cd LeanHealthTimerUITests && ls Kettenprobe*UITests.swift | sed 's/\.swift$//')
[ -n "$echte" ] && [ "$echte" = "$soll" ]; check "Klassenliste = alle Kettenprobe*UITests im Ordner" $? "ist „${echte}“ statt „${soll}“"
! printf '%s\n' "$echte" | grep -qx KettenprobeUITestCase; check "Basisklasse steht nicht in der Klassenliste" $? "$echte"
for k in KettenprobeAUITests KettenprobeBUITests KettenprobeCUITests KettenprobeUITestCase KetteWorkoutUITests; do
  mkdir -p "$TMP/klassen" "$TMP/leer"; : >"$TMP/klassen/$k.swift"
done
[ "$(testklassen "$TMP/klassen" 2>/dev/null | tr '\n' ' ')" = "KettenprobeAUITests KettenprobeBUITests KettenprobeCUITests " ]
check "Klassenliste aus einem Beispielordner" $? "$(testklassen "$TMP/klassen" 2>&1)"

# --- #260 AC-27: alle Klassen nacheinander, Gesamturteil ---
# gesamt <name> <erwarteter Exit> <codes der drei Klassen> <erwartete Zeile der Übersicht>
gesamt() {
  local out ist gefahren
  CODES="$3"; : >"$TMP/gefahren"
  out=$(
    eine_fahrt() { # Attrappe: merkt sich den Filter, liefert den n-ten Code
      echo "$1" >>"$TMP/gefahren"
      return "$(echo "$CODES" | cut -d' ' -f"$(wc -l <"$TMP/gefahren" | tr -d ' ')")"
    }
    alle_fahren "$TMP/klassen" 2>&1
  ); ist=$?
  gefahren=$(tr '\n' ' ' <"$TMP/gefahren")
  [ "$ist" -eq "$2" ]; check "$1: Exit $2" $? "Exit $ist: $out"
  [ "$gefahren" = "KettenprobeAUITests/ KettenprobeBUITests/ KettenprobeCUITests/ " ]
  check "$1: jede ganze Klasse genau einmal gefahren" $? "gefahren: $gefahren"
  printf '%s\n' "$out" | grep -qF -- "$4"; check "$1: Übersicht nennt „${4}“" $? "$out"
}
gesamt "alle bestanden" 0 "0 0 0" "KettenprobeCUITests: BESTANDEN"
gesamt "erste rot, übrige laufen weiter" 1 "1 0 0" "KettenprobeAUITests: NICHT BESTANDEN (Exit 1)"
gesamt "letzte rot" 1 "0 0 1" "KettenprobeCUITests: NICHT BESTANDEN (Exit 1)"
gesamt "Aufbau einer Klasse gescheitert" 2 "0 2 0" "KettenprobeBUITests: NICHT BESTANDEN (Exit 2)"
gesamt "nur ein Video fehlt" 3 "0 3 0" "KettenprobeBUITests: NICHT BESTANDEN (Exit 3)"
gesamt "rote Tests wiegen mehr als Video und Aufbau" 1 "3 1 2" "KettenprobeBUITests: NICHT BESTANDEN (Exit 1)"
alle_fahren "$TMP/leer" >/dev/null 2>&1; [ $? -eq 2 ]; check "keine gefundene Klasse endet mit 2" $? "anderer Exit-Code"

# luecke_ist <name> <KETTE_LUECKE_S, leer = nicht gesetzt> <erwartete Pause>: sleep und eine_fahrt sind Attrappen, die ihren Aufruf notieren.
luecke_ist() {
  local ist soll="KettenprobeAUITests/ Pause $3 KettenprobeBUITests/ Pause $3 KettenprobeCUITests/"
  ist=$(
    eine_fahrt() { echo "$1" >>"$TMP/ablauf"; }; sleep() { echo "Pause $1" >>"$TMP/ablauf"; }
    if [ -n "$2" ]; then KETTE_LUECKE_S="$2"; else unset KETTE_LUECKE_S; fi
    : >"$TMP/ablauf"; alle_fahren "$TMP/klassen" >/dev/null 2>&1; paste -sd' ' "$TMP/ablauf"
  )
  [ "$ist" = "$soll" ]; check "$1" $? "Ablauf: $ist"
}
luecke_ist "Lücke genau zwischen zwei Klassen, nicht davor und nicht danach" 7 7
luecke_ist "Lücke ohne Vorgabe 60 s" "" 60

# Nach jeder Fahrt sind Prozesse und Sperren frei: sonst hielte die nächste Klasse die eigene Sperre für eine fremde.
aufraeumen_ist() {
  (
    fahrt_ablauf() { mkdir "$TMP/sperre" || return 9; genommen="$TMP/sperre"; sleep 60 & dienst_pid=$!; echo "$dienst_pid" >"$TMP/pid"; return 1; }
    set -m
    eine_fahrt A/; a=$?
    eine_fahrt B/; b=$?
    [ "$a" -eq 1 ] && [ "$b" -eq 1 ] && [ -z "$genommen$dienst_pid$lauf_pid$video_pid" ] && [ ! -e "$TMP/sperre" ] && ! kill -0 "$(cat "$TMP/pid")"
  ) >/dev/null 2>&1
}
aufraeumen_ist; check "Sperren und Prozesse sind nach jeder Fahrt frei, der Exit-Code bleibt" $? "Reste nach der Fahrt"

# --- #262 AC-28, #229 Runde 8 AC-12: Speicherprüfung vor jeder Klasse genau einmal über poster_speicher_pruefen
# (lib/poster-speicher.sh, Grenze POSTER_GRENZE_KB, eigene Fälle in test-229-5-poster.sh); simulator_speicher ist entfallen.
type simulator_speicher >/dev/null 2>&1; [ $? -ne 0 ]; check "simulator_speicher gibt es nicht mehr (AC-12)" $? "noch definiert"

# In der Fahrt: erst die Sperren, dann der Poster-Speicher, dann der Dienst; scheitert die Prüfung, startet nichts.
# reihenfolge <Exit von poster_speicher_pruefen> <Anzahl Klassen> <erwartete Schritte>
reihenfolge() {
  local ist
  : >"$TMP/schritte"
  ( cd "$TMP" || exit 9
    simulator_id() { echo PRUEF-UDID; }
    sperren_nehmen() { echo sperren >>"$TMP/schritte"; }
    poster_speicher_pruefen() { echo "poster $1" >>"$TMP/schritte"; return "$SPEICHER"; }
    dienst_starten() { echo dienst >>"$TMP/schritte"; return 1; }
    SPEICHER="$1"; i=0; e=9; while [ "$i" -lt "$2" ]; do fahrt_ablauf A/; e=$?; i=$((i + 1)); done; exit "$e" ) >/dev/null 2>&1; ist=$?
  [ "$ist" -eq 2 ] && [ "$(tr '\n' ';' <"$TMP/schritte")" = "$3" ]
  check "Fahrt bei Poster-Exit $1, $2 Klasse(n): $3" $? "Exit $ist, Schritte: $(tr '\n' ';' <"$TMP/schritte")"
}
reihenfolge 0 1 "sperren;poster PRUEF-UDID;dienst;"
reihenfolge 1 1 "sperren;poster PRUEF-UDID;"
reihenfolge 0 2 "sperren;poster PRUEF-UDID;dienst;sperren;poster PRUEF-UDID;dienst;"

# --- #262 N3: Gegenprobe. Dort ist eine rote Probe das Ziel, eine grüne braucht in der Tabelle einen Grund. ---
G="KettenprobeWorkoutUITests"
TABELLE=$(log tabelle "| Probe | Gegenprobe |\n|---|---|\n| \`$G/testEins\` | rot |\n| \`$G/testZwei\` | grün: vergleicht nur Namen |\n| \`$G/testLeer\` | grün: |\n")
# gegen_log <name> <test:ergebnis>...: Protokoll mit diesen Ergebnissen (passed, failed, skipped)
gegen_log() {
  local name="$1" t n=0 f=0 text="" faelle=""; shift
  for t in "$@"; do
    text="-[LeanHealthTimerUITests.$G ${t%%:*}]"; n=$((n+1))
    if [ "${t##*:}" = failed ]; then f=$((f+1)); faelle="$faelle/x/Probe.swift:12: error: $text : XCTAssertEqual failed: 13 statt 12\n"; fi
    faelle="${faelle}Test Case '$text' ${t##*:} (1.000 seconds).\n"
  done
  log "$name" "$faelle\t Executed $n tests, with $f failures (0 unexpected) in 9.0 (9.1) seconds\n** TEST $([ "$f" -gt 0 ] && echo FAILED || echo SUCCEEDED) **\n"
}
# gegen <name> <exit> <text> <filter> <log> [<ausgabe von run-uitests.sh>]: ganze Klassen haben hier ein Soll von 2
gegen() {
  local out ist
  out=$(soll_tests() { [ "$1" != "$G" ] || echo 2; }; auswerten_gegenprobe "$5" "${6:-}" "$4" "$TABELLE" 2>&1); ist=$?
  [ "$ist" -eq "$2" ] && printf '%s' "$out" | grep -qF -- "$3"
  check "Gegenprobe, $1" $? "Exit $ist statt $2 oder „${3}“ fehlt in: $out"
}
ROT=$(gegen_log g1 testEins:failed testDrei:failed)
gegen "alle rot" 0 "Ergebnis: BESTANDEN" "$G/" "$ROT"
gegen "alle rot, die Liste nennt Probe und Befund" 0 "rot: $G/testEins (XCTAssertEqual failed: 13 statt 12)" "$G/" "$ROT"
MIT_GRUND=$(gegen_log g2 testEins:failed testZwei:passed)
gegen "grün mit Grund" 0 "grün mit Grund: $G/testZwei (vergleicht nur Namen)" "$G/" "$MIT_GRUND"
gegen "grün mit Grund, die rote Liste steht daneben" 0 "rot: $G/testEins" "$G/" "$MIT_GRUND"
gegen "grün, laut Tabelle aber rot" 1 "GRÜN OHNE GRUND: $G/testEins" "$G/" "$(gegen_log g3 testEins:passed testDrei:failed)"
gegen "grün und nicht in der Tabelle" 1 "GRÜN OHNE GRUND: $G/testDrei" "$G/" "$(gegen_log g4 testEins:failed testDrei:passed)"
gegen "grün mit leerem Grund" 1 "GRÜN OHNE GRUND: $G/testLeer" "$G/" "$(gegen_log g5 testEins:failed testLeer:passed)"
gegen "weniger Tests als Soll" 1 "Soll 2, Ist 1" "$G/" "$(gegen_log g6 testEins:failed)"
gegen "Einzeltest rot, ohne Soll" 0 "Ergebnis: BESTANDEN" "$G/testEins" "$(gegen_log g6 testEins:failed)"
gegen "übersprungener Test" 1 "übersprungen" "$G/" "$(gegen_log g7 testEins:failed testDrei:skipped)"
gegen "kein einziger Test" 1 "kein einziger Test" "$G/testEins" "$(log g8 "** TEST FAILED **\n")"
gegen "stille Wiederholung" 1 "still wiederholt" "$G/" "$ROT" "$(log g9 "VERSUCH 2/2\n")"
gegen "fehlendes Protokoll" 1 "kein Testprotokoll" "$G/" "$TMP/gibt-es-nicht"

# Eigene Belege: Eine Gegenprobe überschreibt nie einen grünen Beleg, ein grüner Lauf löscht nie den einer Gegenprobe.
for paar in "$G/:kettenprobe-workout-gegenprobe" "$G/testEins:kettenprobe-teil-gegenprobe"; do
  ist=$(KETTE_GEGENPROBE=1 beleg_name "${paar%%:*}"); [ "$ist" = "${paar##*:}" ]; check "Belegname der Gegenprobe von „${paar%%:*}“" $? "ist „${ist}“"
done
ist=$(KETTE_GEGENPROBE=0 beleg_name "$G/"); [ "$ist" = kettenprobe-workout ]; check "Belegname ohne Gegenprobe bleibt" $? "ist „${ist}“"
mkdir -p "$TMP/belege"
for b in kettenprobe-workout kettenprobe-workout-gegenprobe; do for e in -dienst.log -lauf.log -xcuitest.log -video.log .mp4 -bilder.png; do : >"$TMP/belege/$b$e"; done; done
belege_loeschen "$TMP/belege/kettenprobe-workout"
ist=$(cd "$TMP/belege" && ls | tr '\n' ' ')
[ "$ist" = "kettenprobe-workout-bilder.png kettenprobe-workout-gegenprobe-bilder.png kettenprobe-workout-gegenprobe-dienst.log kettenprobe-workout-gegenprobe-lauf.log kettenprobe-workout-gegenprobe-video.log kettenprobe-workout-gegenprobe-xcuitest.log kettenprobe-workout-gegenprobe.mp4 " ]
check "ein neuer Lauf löscht nur die eigenen Protokolle" $? "übrig: $ist"
# KETTE_WARTEN_MIN=0 ist selbst ungültig: So startet hier nie ein echter Lauf, auch wenn die Prüfung des Schalters fehlt.
out=$(KETTE_WARTEN_MIN=0 KETTE_GEGENPROBE=ja "$SCRIPT" "$G/" 2>&1); [ $? -eq 2 ] && printf '%s' "$out" | grep -qF "KETTE_GEGENPROBE muss"
check "unbekannter Wert von KETTE_GEGENPROBE endet mit 2" $? "$out"

# Aufrufe, die 0 Tests ausführen würden, scheitern vor jeder Sperre und jedem Simulator.
for aufruf in KettenprobeMeditationUITests test_ohne_klasse A/b/c; do
  "$SCRIPT" "$aufruf" >/dev/null 2>&1; [ $? -eq 2 ]; check "falscher Aufruf „${aufruf}“ endet mit 2" $? "anderer Exit-Code"
done

# --- #267 AC-17: auch der Rückweg der Gewohnheiten hat ein Soll (heißt nicht Kettenprobe*, fehlt darum in testklassen) ---
k=RueckwegGewohnheitenUITests
ist=$(grep -cE '^[[:space:]]*func test' "LeanHealthTimerUITests/$k.swift"); soll=$(soll_tests "$k" 2>/dev/null)
[ -n "$soll" ] && [ "$soll" = "$ist" ]; check "Soll von $k entspricht der Datei" $? "Soll „${soll}“, in der Datei $ist"
erwarte "Rückweg: eine Prüfung weniger als in der Datei" 1 "Testzahl von $k: Soll $ist, Ist $((ist-1))" "$(zahl_log $((ist-1)))" "" "$k/"

# --- #324: Modellprobe. Die Klasse braucht einen Modell-Lauf davor, der Gesamtlauf fährt sie darum nie. ---
k=ModellGewohnheitenUITests
ist=$(grep -cE '^[[:space:]]*func test' "LeanHealthTimerUITests/$k.swift"); soll=$(soll_tests "$k" 2>/dev/null)
[ "$ist" = 1 ] && [ "$soll" = 1 ]; check "Soll von $k ist 1 und entspricht der Datei" $? "Soll „${soll}“, in der Datei $ist"
! printf '%s\n' "$echte" | grep -qx "$k"; check "$k steht nicht in der Klassenliste" $? "$echte"

# vorlauf_fahren <protokoll>: führt KETTE_VORLAUF aus, setzt bei Erfolg VORLAUF_JSON (eine Zeile); die Wegwerf-Datei legt sie an und löscht sie.
GUT='{"konto":"pruef-1","lieferungen":[{"art":"zaehler","name":"Süßes & \"Treppe\"","itemId":"claude.x"}]}'
export VORLAUF_SPUR="$TMP/vorlauf-spur" VORLAUF_GUT="$GUT"
# befehl <name> <zeilen>: ein Vorlauf-Befehl als Skript; schreibt auf, was er bekommt
befehl() {
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "vorlauf" "$KETTE_URL" "$KETTE_VORLAUF_AUSGABE" >"$VORLAUF_SPUR"\n%s\n' "$2" >"$TMP/$1"
  chmod +x "$TMP/$1"; echo "$TMP/$1"
}
V_GUT=$(befehl v-gut 'printf "%s" "$VORLAUF_GUT" >"$KETTE_VORLAUF_AUSGABE"')
V_MEHRZEILIG=$(befehl v-mehrzeilig 'printf "%s" "$VORLAUF_GUT" | python3 -c "import json,sys; print(json.dumps(json.load(sys.stdin), indent=2))" >"$KETTE_VORLAUF_AUSGABE"')
V_SCHEITERT=$(befehl v-scheitert 'printf "%s" "$VORLAUF_GUT" >"$KETTE_VORLAUF_AUSGABE"; exit 1')
V_LEER=$(befehl v-leer ':')
V_KEIN_JSON=$(befehl v-kein-json 'echo "kein JSON" >"$KETTE_VORLAUF_AUSGABE"')

# gleiches_json <a> <b>: gleicher Inhalt, und a steht auf einer Zeile
gleiches_json() {
  python3 -I -c 'import json,sys; a,b=sys.argv[1:]; sys.exit(0 if "\n" not in a and json.loads(a)==json.loads(b) else 1)' "$1" "$2" 2>/dev/null
}
# wegwerf_weg: Der Befehl lief und bekam einen Dateinamen, und diese Datei gibt es nicht mehr.
wegwerf_weg() { local d; d=$(sed -n 3p "$VORLAUF_SPUR" 2>/dev/null); [ -n "$d" ] && [ ! -e "$d" ]; }

# naht <name> <befehl> <0 = gelingt>
naht() {
  local ist json
  : >"$VORLAUF_SPUR"
  json=$(KETTE_URL="http://127.0.0.1:4711"; KETTE_VORLAUF="$2"; VORLAUF_JSON=""; vorlauf_fahren "$TMP/vorlauf.log" >/dev/null 2>&1; e=$?; printf '%s' "$VORLAUF_JSON"; exit "$e"); ist=$?
  if [ "$3" -eq 0 ]; then
    [ "$ist" -eq 0 ] && gleiches_json "$json" "$GUT"; check "Vorlauf, $1: VORLAUF_JSON steht einzeilig" $? "Exit $ist, „${json}“"
  else
    [ "$ist" -ne 0 ] && [ "$ist" -ne 127 ]; check "Vorlauf, $1: scheitert" $? "Exit $ist (127 = vorlauf_fahren fehlt)"
  fi
  [ "$(sed -n 2p "$VORLAUF_SPUR")" = "http://127.0.0.1:4711" ] && wegwerf_weg
  check "Vorlauf, $1: Befehl bekommt KETTE_URL und eine Wegwerf-Datei, die danach weg ist" $? "Spur: $(tr '\n' ';' <"$VORLAUF_SPUR")"
}
naht "gültiges JSON" "$V_GUT" 0
naht "mehrzeiliges JSON" "$V_MEHRZEILIG" 0
naht "Befehl scheitert" "$V_SCHEITERT" 1
naht "leere Ausgabe" "$V_LEER" 1
naht "kein JSON" "$V_KEIN_JSON" 1

# In der Fahrt: Dienst, Vorlauf, UI-Test. Alles, was Simulator, Sperren oder fremde Dateien berührt, ist eine Attrappe.
mkdir -p "$TMP/fahrt/Scripts"
cat >"$TMP/fahrt/Scripts/run-uitests.sh" <<'ATTRAPPE'
#!/usr/bin/env bash
echo "uitest $1" >>"$SCHRITTE"
printf '%s' "${TEST_RUNNER_KETTE_VORLAUF-(nicht gesetzt)}" >"$SCHRITTE.vorlauf"
printf '%s' "${TEST_RUNNER_KETTE_URL-}" >"$SCHRITTE.url"
ATTRAPPE
chmod +x "$TMP/fahrt/Scripts/run-uitests.sh"
# fahrt <befehl, leer = KETTE_VORLAUF nicht gesetzt>: setzt FAHRT_EXIT, FAHRT_SCHRITTE, FAHRT_VORLAUF, FAHRT_URL
fahrt() {
  local s="$TMP/fahrt/schritte"
  rm -f "$s" "$s.vorlauf" "$s.url"; : >"$s"; : >"$VORLAUF_SPUR"
  ( cd "$TMP/fahrt" || exit 9
    export SCHRITTE="$s"
    XCUITEST_LOG="$TMP/fahrt/xcuitest.log"
    simulator_id() { echo PRUEF-UDID; }
    sperren_nehmen() { echo sperren >>"$s"; }
    poster_speicher_pruefen() { return 0; }
    stand_kennung() { echo pruefstand; }
    erster_test_laeuft() { return 1; }
    dienst_starten() { echo dienst >>"$s"; : >"$1"; KETTE_URL="http://127.0.0.1:4711"; dienst_pid=""; }
    if [ -n "$1" ]; then export KETTE_VORLAUF="$1"; else unset KETTE_VORLAUF; fi
    fahrt_ablauf ModellGewohnheitenUITests/ ) >"$TMP/fahrt/ausgabe" 2>&1; FAHRT_EXIT=$?
  FAHRT_SCHRITTE=$(tr '\n' ';' <"$s"); FAHRT_VORLAUF=$(cat "$s.vorlauf" 2>/dev/null); FAHRT_URL=$(cat "$s.url" 2>/dev/null)
}
# Trägt sich selbst in die Schritte ein; der Aufruf mit „bash …“ prüft, dass KETTE_VORLAUF auch Argumente haben darf.
V_REIHE=$(befehl v-reihe 'echo vorlauf >>"$SCHRITTE"; printf "%s" "$VORLAUF_GUT" >"$KETTE_VORLAUF_AUSGABE"')

fahrt ""
[ "$FAHRT_SCHRITTE" = "sperren;dienst;uitest ModellGewohnheitenUITests/;" ] && [ "$FAHRT_VORLAUF" = "(nicht gesetzt)" ] && [ "$FAHRT_URL" = "http://127.0.0.1:4711" ]
check "Fahrt ohne KETTE_VORLAUF: kein Vorlauf, keine zusätzliche Variable" $? "Schritte: $FAHRT_SCHRITTE Vorlauf: $FAHRT_VORLAUF"
fahrt "bash $V_REIHE"
[ "$FAHRT_SCHRITTE" = "sperren;dienst;vorlauf;uitest ModellGewohnheitenUITests/;" ]; check "Fahrt mit Vorlauf: Dienst, Vorlauf, UI-Test" $? "Schritte: $FAHRT_SCHRITTE"
[ "$(sed -n 2p "$VORLAUF_SPUR")" = "http://127.0.0.1:4711" ] && [ "$FAHRT_URL" = "http://127.0.0.1:4711" ]
check "Fahrt mit Vorlauf: Vorlauf und UI-Test bekommen denselben Dienst" $? "Spur: $(tr '\n' ';' <"$VORLAUF_SPUR")"
gleiches_json "$FAHRT_VORLAUF" "$GUT"; check "Fahrt mit Vorlauf: JSON kommt einzeilig als TEST_RUNNER_KETTE_VORLAUF an" $? "„${FAHRT_VORLAUF}“"
wegwerf_weg; check "Fahrt mit Vorlauf: Wegwerf-Datei ist danach weg" $? "$(sed -n 3p "$VORLAUF_SPUR")"
for fall in "Befehl scheitert:$V_SCHEITERT" "leere Ausgabe:$V_LEER" "kein JSON:$V_KEIN_JSON"; do
  fahrt "${fall#*:}"
  [ "$FAHRT_EXIT" -eq 2 ] && [ "$FAHRT_SCHRITTE" = "sperren;dienst;" ]; check "Fahrt, ${fall%%:*}: Exit 2, kein UI-Lauf" $? "Exit $FAHRT_EXIT, Schritte: $FAHRT_SCHRITTE"
  wegwerf_weg; check "Fahrt, ${fall%%:*}: Wegwerf-Datei ist danach weg" $? "Spur: $(tr '\n' ';' <"$VORLAUF_SPUR")"
done
# Ohne Filter liefe der Vorlauf vor jeder Klasse. KETTE_WARTEN_MIN=0 ist selbst ungültig, so startet hier nie ein echter Lauf.
: >"$VORLAUF_SPUR"
out=$(KETTE_WARTEN_MIN=0 KETTE_VORLAUF="$V_GUT" "$SCRIPT" 2>&1); ist=$?
[ "$ist" -eq 2 ] && printf '%s' "$out" | grep -qF "KETTE_VORLAUF" && [ ! -s "$VORLAUF_SPUR" ]
check "KETTE_VORLAUF ohne Filter endet mit 2 und nennt den Grund" $? "Exit $ist: $out"

# --- Gegenprüfung #262, Punkt 1: jedes Protokoll trägt den geprüften Stand (Commit) ---
st=$(stand_kennung 2>/dev/null); kurz=$(git rev-parse --short=8 HEAD)
[ "${st%%+*}" = "$kurz" ]; check "stand_kennung nennt den Commit ($kurz)" $? "Ausgabe „${st}“"
n=$(grep -cE 'Stand: \$\(stand_kennung\)|Stand: \$stand' "$SCRIPT"); [ "$n" -ge 3 ]
check "Stand steht in Konsole, Lauf- und xcuitest-Protokoll" $? "nur $n Stellen schreiben den Stand"

echo "---"
echo "Executed $((PASS+FAIL)) checks, $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
