#!/usr/bin/env bash
#
# kettenprobe.sh - Kettenprobe am lokalen Dienst (#259, Teil von #230): Claudes Werkzeug → Dienst → App im Simulator → Rückmeldung
#
# VERWENDUNG:
#   ./Scripts/kettenprobe.sh                                     # alle Klassen Kettenprobe*UITests nacheinander
#   ./Scripts/kettenprobe.sh Klasse/                             # eine ganze Klasse (Schrägstrich am Ende)
#   ./Scripts/kettenprobe.sh Klasse/testMethode                  # einzelner Test
#   KETTE_ZEITGRENZE_MIN=120 KETTE_WARTEN_MIN=30 ./Scripts/kettenprobe.sh
#   KETTE_GEGENPROBE=1 ./Scripts/kettenprobe.sh Klasse/          # Gegenprobe (#262): Der Prüfdienst verfälscht jede Lieferung, jede
#                                                                # Probe muss rot sein, außer den in DOCS/vertrag/kettenprobe-tabelle.md
#                                                                # mit Grund genannten; eigene Belege mit dem Zusatz „-gegenprobe“
#   KETTE_GEGENPROBE=rueckweg ./Scripts/kettenprobe.sh Klasse/   # Gegenprobe Rückweg (#302): Der Prüfdienst verfälscht jede Abschrift der
#                                                                # App, Werkzeuge bleiben echt; Grund in der Tabelle als „grün (Rückweg): …“,
#                                                                # Belege mit dem Zusatz „-gegenprobe-rueckweg“
#   KETTE_VORLAUF="<befehl mit argumenten>" ./Scripts/kettenprobe.sh Klasse/   # Vorlauf (#324), nur mit Klasse oder Einzeltest; siehe unten
#
# Vorlauf: Der Befehl (Shell-Zeile) läuft nach dem Start des Prüfdienstes und vor dem UI-Test, unter den Sperren und in der Zeitgrenze.
# Er bekommt KETTE_URL und KETTE_VORLAUF_AUSGABE (Wegwerf-Datei) und schreibt dorthin ein JSON-Objekt; es geht einzeilig als
# TEST_RUNNER_KETTE_VORLAUF an den UI-Test. Scheitert er oder fehlt das JSON: Exit 2, kein UI-Test, alte Belege bleiben, Protokoll in
# „…-vorlauf.neu“. Aufruf dafür: Scripts/modellprobe.sh app.
#
# Startet ein leeres Wegwerf-Postgres und den Prüfdienst (server/test/kettendienst.ts, nur 127.0.0.1), ruft run-uitests.sh ohne
# Wiederholungen auf, nimmt ein Video auf und räumt am Ende alles auf. Die rechnerweiten Sperren nimmt das Skript selbst:
# der Aufrufer nimmt sie NICHT. Zeitgrenze und Wartezeit gelten je Klasse; zwischen zwei Klassen sind die Sperren frei.
# KETTE_LUECKE_S (60): so viele Sekunden bleiben sie zwischen zwei Klassen frei, damit andere Projekte drankommen.
# Belege unter DOCS/artifacts/s13-kettenprobe-230: je Klasse „kettenprobe-<bereich>“, Einzeltest „kettenprobe-teil“.
#
# Vor jedem Lauf, unter den Sperren: Ab 2 GB Hintergrundbild-Speicher leert das Skript den Simulator ganz (AC-28).
#
# Exit 0: mindestens ein Test, keiner übersprungen, keiner rot, keine Wiederholung nach „Code=64“, bei ganzer Klasse mit Video und genau
#         der Testzahl aus soll_tests. Gegenprobe: dasselbe, nur ist jede Probe ohne genannten Grund rot.
# Exit 1: Tests nicht bestanden. 2: falscher Aufruf oder Aufbau gescheitert. 3: Tests grün, aber das Video fehlt.
# Ohne Angabe: 0 nur, wenn jede Klasse besteht; sonst der schwerste Befund (1 vor 2 vor 3).
set -uo pipefail

TESTORDNER="LeanHealthTimerUITests"
SPERREN="/tmp/heavy-build.lock /tmp/loose-ends-testlauf.lock /tmp/meditationstimer-uitest.lock"
XCUITEST_LOG="/tmp/xcuitest_output.log"   # schreibt run-uitests.sh
VIDEO_MIN_BYTES=100000                    # ein abgerissenes Video hat nur ein paar Kilobyte
GEGENPROBEN="DOCS/vertrag/kettenprobe-tabelle.md"
export SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 17 Pro}"   # per Umgebung überschreibbar (#229 Runde 5), gilt auch für run-uitests.sh
# shellcheck source=lib/poster-speicher.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib/poster-speicher.sh" || exit 2

genommen=""; dienst_pid=""; lauf_pid=""; video_pid=""; vorlauf_pid=""; vorlauf_datei=""; VORLAUF_JSON=""

# --- Auswertung (ohne Simulator prüfbar: Tests/release/test-kettenprobe-auswertung.sh) ---------------------------------

# soll_tests <klasse>: feste Testzahl (#262, N2), eine Zeile je Klasse; leer und 1, wenn keine hinterlegt ist.
# Wer einen Test ergänzt oder streicht, ändert hier die Zahl (Prüfung: Tests/release/test-kettenprobe-auswertung.sh).
soll_tests() {
  case "$1" in
    DurchgangUITests) echo 1 ;;
    KettenprobeErinnerungenUITests) echo 9 ;;
    KettenprobeGewohnheitenUITests) echo 9 ;;
    KettenprobeLesenUITests) echo 3 ;;
    KettenprobeLoeschenUITests) echo 3 ;;
    KettenprobeMeditationUITests) echo 10 ;;
    KettenprobeSatzUITests) echo 1 ;;   # #396
    KettenprobePaareUITests) echo 5 ;;
    KettenprobeWorkoutUITests) echo 6 ;;
    ModellGewohnheitenUITests) echo 1 ;;
    RueckwegGewohnheitenUITests) echo 12 ;;
    *) return 1 ;;
  esac
}

# testzahl_befund <filter> <ausgeführt>: Befund bei einer ganzen Klasse („Klasse/“), deren Testzahl nicht stimmt; sonst leer.
testzahl_befund() {
  local klasse="${1%/}" soll
  case "$1" in */) ;; *) return 0 ;; esac
  if ! soll=$(soll_tests "$klasse"); then echo "Befund: Für $klasse ist keine Testzahl hinterlegt (soll_tests in kettenprobe.sh)."
  elif [ "$2" -ne "$soll" ]; then echo "Befund: Testzahl von $klasse: Soll $soll, Ist $2."; fi
}

# still_wiederholt <xcuitest-log> [<ausgabe von run-uitests.sh>]: 0, wenn run-uitests.sh nach „Code=64“ neu gestartet hat.
still_wiederholt() {
  LC_ALL=C grep -aqF 'Code=64' "$1" || { [ -f "${2:-}" ] && LC_ALL=C grep -aqE 'Code=64|VERSUCH 2/2' "$2"; }
}

# auswerten <xcuitest-log> [<ausgabe von run-uitests.sh> [<filter>]] → 0 nur bei vollem Grün, bei „Klasse/“ nur mit der Sollzahl.
# Die zweite Datei ist nötig, weil run-uitests.sh nach „Code=64“ neu startet und dabei das erste Protokoll überschreibt.
auswerten() {
  local log="$1" ausgabe="${2:-}" zeile="" n=0 s=0 f=0 gruen=nein code64=nein urteil=0 zahl_befund=""
  if [ ! -f "$log" ]; then
    echo "Ergebnis: NICHT BESTANDEN, kein Testprotokoll ($log)"
    return 1
  fi
  zeile=$(LC_ALL=C grep -aE 'Executed [0-9]+ tests?, with ' "$log" | tail -1)
  n=$(printf '%s\n' "$zeile" | sed -nE 's/.*Executed ([0-9]+) tests?,.*/\1/p'); n=${n:-0}
  s=$(printf '%s\n' "$zeile" | sed -nE 's/.*[^0-9]([0-9]+) tests? skipped.*/\1/p'); s=${s:-0}
  f=$(printf '%s\n' "$zeile" | sed -nE 's/.*[^0-9]([0-9]+) failures?.*/\1/p'); f=${f:-0}
  if LC_ALL=C grep -aqF 'TEST SUCCEEDED' "$log" && ! LC_ALL=C grep -aqF 'TEST FAILED' "$log"; then gruen=ja; fi
  if still_wiederholt "$log" "$ausgabe"; then code64=ja; fi

  [ "$n" -ge 1 ] && [ "$s" -eq 0 ] && [ "$f" -eq 0 ] && [ "$gruen" = ja ] && [ "$code64" = nein ] || urteil=1
  zahl_befund=$(testzahl_befund "${3:-}" "$n")
  [ -z "$zahl_befund" ] || urteil=1
  echo "Executed $n tests, $s übersprungen, $f fehlgeschlagen; TEST SUCCEEDED: $gruen; Code=64: $code64"
  [ "$n" -ge 1 ] || echo "Befund: Es lief kein einziger Test (Filter oder Start prüfen)."
  [ "$s" -eq 0 ] || echo "Befund: Übersprungene Tests gelten als Fehlschlag."
  [ "$code64" = nein ] || echo "Befund: „Code=64“, run-uitests.sh hat den Lauf still wiederholt; er gilt als fehlgeschlagen."
  [ -z "$zahl_befund" ] || echo "$zahl_befund"
  if [ "$urteil" -eq 0 ]; then echo "Ergebnis: BESTANDEN"; else echo "Ergebnis: NICHT BESTANDEN"; fi
  return "$urteil"
}

# --- Gegenprobe (#262, N3) ---------------------------------------------------------------------------------------------

gegenprobe() { [ "${KETTE_GEGENPROBE:-0}" = 1 ] || rueckweg; }
rueckweg() { [ "${KETTE_GEGENPROBE:-0}" = rueckweg ]; }   # #302: verfälscht die Abschrift statt der Lieferung

# gegenprobe_grund <Klasse/testMethode> <tabelle>: der Grund aus „| `Probe` | grün: Grund |“, beim Rückweg aus
# „| `Probe` | grün (Rückweg): Grund |“ (ein Grund für die Lieferung gilt dort nicht); 1, wenn keiner dasteht.
gegenprobe_grund() {
  local marke="grün"
  if rueckweg; then marke="grün \(Rückweg\)"; fi
  sed -nE "s#^\| \`$1\` \| $marke: *([^ |][^|]*[^ |]) *\|.*#\1#p" "$2" 2>/dev/null | head -1 | grep .
}

# auswerten_gegenprobe <xcuitest-log> <ausgabe von run-uitests.sh> <filter> [<tabelle>] → 0 nur, wenn jede Probe rot ist oder in der
# Tabelle mit Grund grün sein darf. Nennt beide Listen; hinter jeder roten Probe steht ihr erster Befund, denn rot soll sie wegen des
# verfälschten Inhalts sein und nicht wegen einer Störung.
auswerten_gegenprobe() {
  local log="$1" ausgabe="${2:-}" filter="${3:-}" tabelle="${4:-$GEGENPROBEN}" probe wie grund n=0 rot=0 mit_grund=0 urteil=0 befunde=""
  if [ ! -f "$log" ]; then
    echo "Ergebnis: NICHT BESTANDEN, kein Testprotokoll ($log)"
    return 1
  fi
  while read -r probe wie; do
    [ -n "$probe" ] || continue
    n=$((n + 1))
    case "$wie" in
      failed)
        rot=$((rot + 1))
        grund=$(LC_ALL=C grep -aF ': error: -[' "$log" | LC_ALL=C grep -aF " ${probe#*/}] : " | head -1 | LC_ALL=C sed 's/.*\] : //')
        echo "rot: $probe (${grund:-ohne Fehlerzeile, Protokoll ansehen})" ;;
      passed)
        if grund=$(gegenprobe_grund "$probe" "$tabelle"); then echo "grün mit Grund: $probe ($grund)"; mit_grund=$((mit_grund + 1))
        else echo "GRÜN OHNE GRUND: $probe"; urteil=1; fi ;;
      *) befunde="${befunde}Befund: $probe wurde übersprungen.
" ;;
    esac
  done <<<"$(LC_ALL=C sed -nE "s/.*Test Case '-\[[A-Za-z0-9_]+\.([A-Za-z0-9_]+) (test[A-Za-z0-9_]+)\]' (passed|failed|skipped) .*/\1\/\2 \3/p" "$log")"
  [ "$n" -ge 1 ] || befunde="${befunde}Befund: Es lief kein einziger Test (Filter oder Start prüfen).
"
  if still_wiederholt "$log" "$ausgabe"; then befunde="${befunde}Befund: „Code=64“, run-uitests.sh hat den Lauf still wiederholt.
"; fi
  befunde="$befunde$(testzahl_befund "$filter" "$n")"
  [ -z "$befunde" ] || { printf '%s\n' "$befunde"; urteil=1; }
  echo "Gegenprobe: $n Proben, davon $rot rot"
  echo "$((rot + mit_grund)) von $n bewertet"
  if [ "$urteil" -eq 0 ]; then echo "Ergebnis: BESTANDEN"; else echo "Ergebnis: NICHT BESTANDEN"; fi
  return "$urteil"
}

# --- Klassen und Belege (ebenfalls ohne Simulator prüfbar) -------------------------------------------------------------

# beleg_name <filter>: Name der Belege. Ein Einzeltest überschreibt nie den Beleg einer ganzen Klasse, keine Klasse den einer anderen.
# Die Gegenprobe trägt den Zusatz „-gegenprobe“ und lässt die grünen Belege stehen.
beleg_name() {
  local klasse="${1%/}" bereich
  if rueckweg; then echo "$(KETTE_GEGENPROBE=0 beleg_name "$1")-gegenprobe-rueckweg"; return; fi
  if gegenprobe; then echo "$(KETTE_GEGENPROBE=0 beleg_name "$1")-gegenprobe"; return; fi
  case "$1" in */) ;; *) echo "kettenprobe-teil"; return ;; esac
  bereich="${klasse#Kettenprobe}"; bereich="${bereich%UITests}"
  if [ "$klasse" = "Kettenprobe${bereich}UITests" ] && [ -n "$bereich" ] && [ "$bereich" != Teil ]; then
    printf 'kettenprobe-%s\n' "$bereich" | tr '[:upper:]' '[:lower:]'
  else
    echo "klasse-$klasse"
  fi
}

# belege_loeschen <pfad/name>: Video und Protokolle genau dieses Belegs, nicht die der Gegenprobe mit längerem Namen.
# stand_kennung: geprüfter Stand für jedes Protokoll (Gegenprüfung #262); „+lokal“, wenn außerhalb der Belege etwas offen ist.
stand_kennung() {
  local k; k=$(git rev-parse --short=8 HEAD 2>/dev/null) || { echo unbekannt; return 0; }
  git diff --quiet HEAD -- . ':(exclude)DOCS/artifacts' ':(exclude)docs/artifacts' 2>/dev/null || k="$k+lokal"
  echo "$k"
}
belege_loeschen() { rm -f "$1.mp4" "$1-dienst.log" "$1-lauf.log" "$1-video.log" "$1-vorlauf.log" "$1-xcuitest.log"; }

# code_ohne_video <filter> <bisheriger Code>: Nur eine ganze, sonst grüne Klasse scheitert am fehlenden Video.
code_ohne_video() {
  case "$1" in */) if [ "$2" -eq 0 ]; then echo 3; return; fi ;; esac
  echo "$2"
}

# testklassen [<ordner>]: alle Testklassen der Kettenprobe, eine je Zeile; 1, wenn es keine gibt.
testklassen() {
  local datei gefunden=1
  for datei in "${1:-$TESTORDNER}"/Kettenprobe*UITests.swift; do
    [ -f "$datei" ] || continue
    basename "$datei" .swift; gefunden=0
  done
  return "$gefunden"
}

# alle_fahren [<ordner>]: jede Klasse, auch nach einem Fehlschlag; 0 nur, wenn jede besteht.
alle_fahren() {
  local klassen klasse code gesamt=0 uebersicht="" luecke=""
  if ! klassen=$(testklassen "${1:-$TESTORDNER}"); then
    echo "Abbruch: keine Testklasse Kettenprobe*UITests in ${1:-$TESTORDNER}" >&2
    return 2
  fi
  for klasse in $klassen; do
    [ -z "$luecke" ] || sleep "$luecke"
    luecke="${KETTE_LUECKE_S:-60}"; code=0
    eine_fahrt "$klasse/" || code=$?
    if [ "$code" -eq 0 ]; then uebersicht="$uebersicht  $klasse: BESTANDEN
"; continue; fi
    uebersicht="$uebersicht  $klasse: NICHT BESTANDEN (Exit $code)
"
    if [ "$gesamt" -eq 0 ] || [ "$code" -lt "$gesamt" ]; then gesamt=$code; fi
  done
  printf 'Übersicht:\n%s' "$uebersicht"
  if [ "$gesamt" -eq 0 ]; then echo "Gesamtergebnis: BESTANDEN"; else echo "Gesamtergebnis: NICHT BESTANDEN"; fi
  return "$gesamt"
}

# --- Prozesse und Sperren ----------------------------------------------------------------------------------------------

# beenden <pid> <signal> <sekunden> [gruppe]: erst das Signal (mit „gruppe“ an die ganze Prozessgruppe), nach der Frist SIGKILL.
beenden() {
  local pid="$1" ziel="$1" i
  [ -n "$pid" ] || return 0
  [ "${4:-}" != gruppe ] || ziel="-$pid"
  kill "-$2" -- "$ziel" 2>/dev/null || true
  for ((i = 0; i < $3 * 5; i++)); do
    kill -0 -- "$ziel" 2>/dev/null || break
    sleep 0.2
  done
  kill -KILL -- "-$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
}

freigeben() {
  local sperre
  for sperre in $genommen; do rmdir "$sperre" 2>/dev/null || true; done
  genommen=""
}

# Beendet den Vorlauf samt Kindprozessen und löscht seine Wegwerf-Datei; ohne Vorlauf geschieht nichts.
vorlauf_beenden() {
  beenden "$vorlauf_pid" TERM 20 gruppe; vorlauf_pid=""
  [ -z "$vorlauf_datei" ] || rm -f "$vorlauf_datei"
  vorlauf_datei=""
}

# Setzt alles auf den Anfang zurück, damit die nächste Klasse weder fremde Prozesse noch die eigenen Sperren antrifft.
fahrt_beenden() {
  vorlauf_beenden
  beenden "$video_pid" INT 30; video_pid=""
  beenden "$lauf_pid" TERM 20 gruppe; lauf_pid=""
  beenden "$dienst_pid" TERM 40; dienst_pid=""
  freigeben
}

aufraeumen() {
  trap - EXIT INT TERM HUP
  fahrt_beenden
}

# Alle Sperren oder keine: wer nur einen Teil hält, gibt ihn vor dem Warten frei (sonst warten zwei Sitzungen aufeinander).
# Sitzungen legen die Sperren als Verzeichnis oder Datei an; mkdir scheitert an beidem. Verwaiste Sperren löscht das Skript nie.
sperren_nehmen() {
  local ende=$((SECONDS + $1 * 60)) sperre grund
  while :; do
    grund=""
    if pgrep -x xcodebuild >/dev/null; then grund="ein laufendes xcodebuild"; fi
    for sperre in $SPERREN; do
      [ -z "$grund" ] || break
      if mkdir "$sperre" 2>/dev/null; then genommen="$genommen $sperre"; else grund="$sperre"; fi
    done
    [ -n "$grund" ] || return 0
    freigeben
    if [ "$SECONDS" -ge "$ende" ]; then
      echo "Abbruch: nach $1 Minuten noch belegt durch $grund" >&2
      return 1
    fi
    sleep 10
  done
}

# --- Aufbau ------------------------------------------------------------------------------------------------------------

simulator_id() {
  xcrun simctl list devices available "iOS ${SIMULATOR_OS:-27.2}" | grep "^    $SIMULATOR_NAME (" \
    | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' | head -1
}

# Startet Datenbank und Prüfdienst und setzt KETTE_URL. Höchstens 5 Minuten (der erste Lauf installiert die Pakete).
dienst_starten() {
  local log="$1" ende=$((SECONDS + 300))
  KETTE_GEGENPROBE="${KETTE_GEGENPROBE:-0}" PORT=0 server/scripts/test-local.sh node test/kettendienst.ts >"$log" 2>&1 &
  dienst_pid=$!
  while [ "$SECONDS" -lt "$ende" ]; do
    KETTE_URL=$(sed -nE 's#^KETTE_URL=(http://127\.0\.0\.1:[0-9]+)$#\1#p' "$log")
    [ -z "$KETTE_URL" ] || return 0
    kill -0 "$dienst_pid" 2>/dev/null || break
    sleep 0.5
  done
  echo "Abbruch: Der Prüfdienst ist nicht gestartet. Letzte Zeilen aus $log:" >&2
  tail -5 "$log" >&2
  return 1
}

# vorlauf_fahren <protokoll> [<ende in SECONDS>]: führt KETTE_VORLAUF aus und setzt VORLAUF_JSON (eine Zeile); 1, wenn der Befehl
# scheitert, die Zeitgrenze erreicht ist oder kein JSON-Objekt herauskommt (#324).
vorlauf_fahren() {
  local log="$1" ende="${2:-}" code=0
  VORLAUF_JSON=""
  vorlauf_datei=$(mktemp "${TMPDIR:-/tmp}/kette-vorlauf.XXXXXX") || return 1
  # Als Shell-Zeile, damit der Befehl Argumente haben darf, auch solche mit Leerzeichen in Anführungszeichen.
  KETTE_URL="$KETTE_URL" KETTE_VORLAUF_AUSGABE="$vorlauf_datei" bash -c "$KETTE_VORLAUF" </dev/null >"$log" 2>&1 &
  vorlauf_pid=$!
  while kill -0 "$vorlauf_pid" 2>/dev/null; do
    if [ -n "$ende" ] && [ "$SECONDS" -ge "$ende" ]; then
      echo "Abbruch: Zeitgrenze im Vorlauf überschritten" >&2
      vorlauf_beenden
      return 1
    fi
    sleep 0.5
  done
  wait "$vorlauf_pid" || code=$?
  if [ "$code" -ne 0 ]; then echo "Abbruch: Der Vorlauf ist gescheitert (Exit $code)" >&2
  elif ! VORLAUF_JSON=$(python3 -I -c 'import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit("kein Objekt") if not isinstance(d, dict) else print(json.dumps(d))' "$vorlauf_datei" 2>>"$log"); then
    echo "Abbruch: Der Vorlauf hat kein JSON-Objekt geliefert" >&2
    VORLAUF_JSON=""; code=1
  fi
  vorlauf_beenden
  [ "$code" -eq 0 ]
}

# Der erste Test läuft, sobald der Test-Runner im frisch gebooteten Simulator lebt. Die Zeile „Test Case … started“ taugt nicht als
# Auslöser: die Ausgabe von xcodebuild ist gepuffert. Vor „Simulator bereit“ wäre ein gefundener Runner ein alter.
erster_test_laeuft() {
  grep -q 'Simulator bereit' "$1" && pgrep -f 'LeanHealthTimerUITests-Runner\.app/LeanHealthTimerUITests-Runner' >/dev/null
}

# Wartet auf das Ende von run-uitests.sh und startet unterwegs das Video; 1 bei Überschreiten der Zeitgrenze.
lauf_begleiten() {
  local ausgabe="$1" video="$2" udid="$3" ende="$4"
  while kill -0 "$lauf_pid" 2>/dev/null; do
    if [ "$SECONDS" -ge "$ende" ]; then return 1; fi
    if [ -z "$video_pid" ] && erster_test_laeuft "$ausgabe"; then
      xcrun simctl io "$udid" recordVideo --codec=h264 --force "$video" >"${video%.mp4}-video.log" 2>&1 &
      video_pid=$!
    fi
    sleep 1
  done
  return 0
}

video_pruefen() {
  local groesse
  [ -f "$1" ] || return 1
  groesse=$(wc -c <"$1")
  [ "$groesse" -ge "$VIDEO_MIN_BYTES" ]
}

# Verkleinert das Video an Ort und Stelle (roh gut 15 MB je Minute; die Ablage nimmt höchstens 100 MB). Misslingt es, bleibt das
# Original und es gibt einen Befund; am Ergebnis des Laufs ändert das nichts.
video_verkleinern() {
  local video="$1" klein="${1%.mp4}-klein.mp4" log="${1%.mp4}-video.log" vorher nachher
  vorher=$(wc -c <"$video")
  if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -nostdin -loglevel error -y -i "$video" -vf "fps=15,scale=-2:1280" -c:v libx264 -preset veryfast -crf 30 -pix_fmt yuv420p \
      -an -movflags +faststart "$klein" >>"$log" 2>&1
  elif command -v avconvert >/dev/null 2>&1; then
    avconvert --source "$video" --output "$klein" --preset Preset960x540 --replace >>"$log" 2>&1
  else
    echo "Befund: Video nicht verkleinert, weder ffmpeg noch avconvert vorhanden ($((vorher / 1000000)) MB)."
    return 0
  fi
  if [ $? -ne 0 ] || ! video_pruefen "$klein"; then
    rm -f "$klein"
    echo "Befund: Video nicht verkleinert, Umwandlung gescheitert ($((vorher / 1000000)) MB, Grund in $log)."
    return 0
  fi
  nachher=$(wc -c <"$klein")
  if [ "$nachher" -lt "$vorher" ]; then mv -f "$klein" "$video"; else rm -f "$klein"; nachher=$vorher; fi
  echo "Video verkleinert: $((vorher / 1000000)) MB → $((nachher / 1000000)) MB"
  [ "$nachher" -lt 100000000 ] || echo "Befund: Das Video ist mit $((nachher / 1000000)) MB zu groß für die Ablage (Grenze 100 MB)."
}

zahl() { case "$1" in '' | *[!0-9]* | 0) echo "Abbruch: $2 muss eine Zahl ab 1 sein (ist „${1}“)" >&2; return 1 ;; esac; }

# fahrt_ablauf <filter>: ein Lauf mit eigenem Dienst, Video und Belegen; räumt nicht auf (das macht eine_fahrt).
fahrt_ablauf() {
  local filter="$1" grenze="${KETTE_ZEITGRENZE_MIN:-90}" warten="${KETTE_WARTEN_MIN:-60}"
  local name ziel="DOCS/artifacts/s13-kettenprobe-230" udid video ende zeit=ok code=0 stand
  name=$(beleg_name "$filter")
  mkdir -p "$ziel"
  video="$ziel/$name.mp4"

  udid=$(simulator_id)
  if [ -z "$udid" ]; then echo "Abbruch: kein Simulator „${SIMULATOR_NAME}“ mit iOS ${SIMULATOR_OS:-27.2}" >&2; return 2; fi
  sperren_nehmen "$warten" || return 2
  # Poster-Speicher vor jeder Klasse genau einmal (Grenze POSTER_GRENZE_KB, 1 GB; #229 Runde 8 AC-12 ersetzt die 2-GB-Prüfung #262).
  poster_speicher_pruefen "$udid" || return 2
  ende=$((SECONDS + grenze * 60))
  # Scheitert der Aufbau, bleiben die Belege des letzten Laufs unberührt; das Protokoll dazu steht dann in „…-dienst.neu“.
  dienst_starten "$ziel/$name-dienst.neu" || return 2
  if [ -n "${KETTE_VORLAUF:-}" ]; then
    echo "Vorlauf gegen $KETTE_URL, Protokoll $ziel/$name-vorlauf.neu (nach Erfolg …-vorlauf.log)"
    if ! vorlauf_fahren "$ziel/$name-vorlauf.neu" "$ende"; then tail -5 "$ziel/$name-vorlauf.neu" >&2; return 2; fi
    export TEST_RUNNER_KETTE_VORLAUF="$VORLAUF_JSON"
  fi
  # Nie alte Belege auswerten.
  rm -f "$XCUITEST_LOG"; belege_loeschen "$ziel/$name"
  if [ -e "$XCUITEST_LOG" ]; then echo "Abbruch: altes Protokoll $XCUITEST_LOG lässt sich nicht löschen" >&2; return 2; fi
  mv -f "$ziel/$name-dienst.neu" "$ziel/$name-dienst.log"   # der Dienst schreibt in dieselbe Datei weiter
  if [ -n "${KETTE_VORLAUF:-}" ]; then mv -f "$ziel/$name-vorlauf.neu" "$ziel/$name-vorlauf.log"; fi

  if rueckweg; then echo "Gegenprobe Rückweg: Der Prüfdienst verfälscht jede Abschrift der App, rote Proben sind das Ziel."
  elif gegenprobe; then echo "Gegenprobe: Der Prüfdienst verfälscht jede Lieferung, rote Proben sind das Ziel."; fi
  stand=$(stand_kennung)
  echo "Kettenprobe: $filter gegen $KETTE_URL, höchstens $grenze Minuten, Stand: $stand"
  echo "Stand: $stand" >"$ziel/$name-lauf.log"
  UITEST_NO_RETRY=1 UITEST_ITERATIONS=1 TEST_RUNNER_KETTE_URL="$KETTE_URL" \
    Scripts/run-uitests.sh "$filter" >>"$ziel/$name-lauf.log" 2>&1 &
  lauf_pid=$!
  lauf_begleiten "$ziel/$name-lauf.log" "$video" "$udid" "$ende" || zeit=abgelaufen
  beenden "$video_pid" INT 30; video_pid=""
  beenden "$lauf_pid" TERM 20 gruppe; lauf_pid=""
  [ -f "$XCUITEST_LOG" ] && { echo "Stand: $stand"; cat "$XCUITEST_LOG"; } >"$ziel/$name-xcuitest.log" 2>/dev/null

  LC_ALL=C grep -aE ': error: ' "$XCUITEST_LOG" 2>/dev/null | cut -c1-300 | head -20
  if gegenprobe; then auswerten_gegenprobe "$XCUITEST_LOG" "$ziel/$name-lauf.log" "$filter" || code=1
  else auswerten "$XCUITEST_LOG" "$ziel/$name-lauf.log" "$filter" || code=1; fi
  if [ "$zeit" != ok ]; then echo "Befund: Zeitgrenze von $grenze Minuten überschritten, Lauf abgebrochen."; code=1; fi
  if ! kill -0 "$dienst_pid" 2>/dev/null; then echo "Befund: Der Prüfdienst ist während des Laufs ausgestiegen."; code=1; fi
  if video_pruefen "$video"; then video_verkleinern "$video"; echo "Video: $video"
  else
    echo "Befund: Das Video fehlt oder ist leer ($video)."
    code=$(code_ohne_video "$filter" "$code")
  fi
  echo "Protokolle: $ziel/$name-*.log"
  return "$code"
}

eine_fahrt() {
  local code=0
  fahrt_ablauf "$1" || code=$?
  fahrt_beenden
  return "$code"
}

main() {
  local filter="${1:-}"
  # Ohne Schrägstrich liefe kein einziger Test (#33).
  case "$filter" in
    '') ;;
    */*/* | /* | -*) echo "Aufruf: $0 [Klasse/[testMethode]]" >&2; return 2 ;;
    */*) ;;
    *) echo "Aufruf: $0 [Klasse/[testMethode]] (Schrägstrich fehlt in „${filter}“)" >&2; return 2 ;;
  esac
  # Ohne Filter liefe der Vorlauf vor jeder Klasse, und keine davon wertet ihn aus (#324).
  if [ -z "$filter" ] && [ -n "${KETTE_VORLAUF:-}" ]; then echo "Abbruch: KETTE_VORLAUF gilt nur mit Klasse/ oder Klasse/testMethode" >&2; return 2; fi
  case "${KETTE_GEGENPROBE:-0}" in 0 | 1 | rueckweg) ;; *) echo "Abbruch: KETTE_GEGENPROBE muss 0, 1 oder rueckweg sein (ist „${KETTE_GEGENPROBE}“)" >&2; return 2 ;; esac
  zahl "${KETTE_ZEITGRENZE_MIN:-90}" KETTE_ZEITGRENZE_MIN && zahl "${KETTE_WARTEN_MIN:-60}" KETTE_WARTEN_MIN || return 2
  cd "$(dirname "${BASH_SOURCE[0]}")/.." || return 2

  set -m   # jeder Hintergrundprozess bekommt seine Gruppe (zum Beenden) und nimmt SIGINT an (braucht recordVideo)
  trap aufraeumen EXIT
  trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM
  if [ -z "$filter" ]; then alle_fahren; else eine_fahrt "$filter"; fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
  exit $?
fi
