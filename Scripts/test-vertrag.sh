#!/usr/bin/env bash
# Prüfskript für #215: S0 Vertrag der Beschreibungen (ein Lieferformat für alle drei Bereiche, Epic #160).
# Spec: DOCS/specs/features/feature-215-vertrag-lieferformat.md, Abschnitt „Prüfskript Scripts/test-vertrag.sh“.
# AC-Zuordnung: AC-1 Abschnitte, AC-2 Gemeinsame Begriffe, AC-3 Bausteintabellen, AC-4 Beispieldateien,
#   AC-5 statischer Teil (Test, felder.json, server.yml), AC-6 Git-Teil (server/test nur neu), AC-7 ADR-Nachtrag,
#   AC-8 CLAUDE.md, AC-9 kein App-Code, AC-10 Gegenproben über ROOT gegen eine Kopie.
#   AC-9 war die einmalige Zusicherung von #215 (Schritt 0 ohne Code). Ab Schritt 1 (#193) ändern die Umbau-Schritte
#   App-Code, Schema, Prüfer und valid/ bewusst; AC-9 läuft deshalb nicht mehr im Standardlauf, nur noch per ONLY=AC-9.
#   AC-6 (server/test nur neue Dateien) war ebenfalls eine Zusicherung von #215; ab #211 ändern Schritte bestehende
#   Dienst-Tests bewusst (atem-abschnitte.test.ts), AC-6 läuft daher nur noch auf Abruf per ONLY=AC-6.
#
# Schalter (Umgebungsvariablen):
#   ROOT         Wurzel der Dateien (Standard Repo-Wurzel); erlaubt Läufe gegen eine Kopie
#   BASE         Vergleichsstand für die Git-Prüfungen AC-6, AC-8, AC-9 (Standard origin/main)
#   ONLY         =AC-n: nur diese eine Prüfung
#   KEEP_GOING   =1: alle Prüfungen durchlaufen, am Ende Zahl der FAILs (Standard: Exit 1 beim ersten Fehler)
# Exit 0 nur, wenn alle ausgewählten Prüfungen ok sind. JSON-Prüfungen mit node (nur lesen, kein Netz).
# Bash 3.2 (macOS), BSD-grep/awk/sed; nur grep, awk, sed, test, git, node.
set -u
ROOT="${ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
BASE="${BASE:-origin/main}"
ONLY="${ONLY:-}"
KEEP_GOING="${KEEP_GOING:-0}"
# intern: Aufruf aus der Gegenprobe 7 (ohne AC-10, sonst Endlosschleife)
VERTRAG_INNER="${VERTRAG_INNER:-0}"
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

DOC="$ROOT/DOCS/vertrag/lieferformat.md"
FELDER="$ROOT/DOCS/vertrag/felder.json"
EXDIR="$ROOT/Contracts/deliveries/vertrag"
TESTFILE="$ROOT/server/test/vertrag.test.ts"
SERVER_YML="$ROOT/.github/workflows/server.yml"
ADR2="$ROOT/DOCS/adr/0002-inhaltsmodell-drei-bereiche.md"
CLAUDE_MD="$ROOT/CLAUDE.md"
PASSED=0
FAILED=0

# Jede Prüfung läuft in einer Subshell: fail beendet nur sie.
fail() { echo "FAIL $1"; exit 1; }
ok() { echo "ok   $1"; }
rel() { echo "${1#$ROOT/}"; }
need_file() { [ -f "$1" ] || fail "$2 Datei fehlt: $(rel "$1")"; }
need_node() { command -v node >/dev/null 2>&1 || fail "$1 node nicht installiert (JSON-Prüfung nie still überspringen)"; }
need_base() {
  git -C "$ROOT" rev-parse --verify -q "$BASE^{commit}" >/dev/null 2>&1 \
    || fail "$1 Vergleichsstand BASE=$BASE nicht vorhanden (kein Git-Stand in $ROOT oder Ref fehlt; vorher git fetch origin main)"
}
# Abschnitt zwischen Überschrift (Anfang des Titels) und der nächsten Überschrift beliebiger Ebene
md_section() { # $1 Datei, $2 Titelanfang nach den #
  awk -v t="$2" '
    /^#+ / { h = $0; sub(/^#+ +/, "", h); inside = (index(h, t) == 1); next }
    inside { print }' "$1"
}
# Abschnitt ab „## <Titel>“ bis zur nächsten „## “ (Unterabschnitte ### gehören dazu)
md_h2() { # $1 Datei, $2 genauer Titel
  awk -v t="## $2" '
    /^## / { inside = ($0 == t); next }
    inside { print }' "$1"
}
# Datenzeilen einer Tabelle (ohne Kopf und Trennzeile), deren Kopf mit $1 beginnt; Eingabe auf stdin
table_rows() { # $1 erste Kopfzelle
  awk -v k="$1" '
    function cell(s, i,   a, n) { n = split(s, a, "|"); x = a[i + 1]; gsub(/^ +| +$/, "", x); return x }
    /^\|/ {
      if (!intable) { if (cell($0, 1) == k) { intable = 1; skip = 1 } ; next }
      if (skip) { skip = 0; next }
      print; next }
    { intable = 0 }'
}
# n-te Zelle einer Tabellenzeile, ohne Leerraum, Backticks und Fett
cell() { # $1 Zeile, $2 Spalte (1-basiert)
  printf '%s\n' "$1" | awk -F'|' -v i="$2" '{ x = $(i + 1); gsub(/^ +| +$/, "", x); gsub(/`|\*\*/, "", x); print x }'
}
filled_cells() { # $1 Zeile -> Zahl gefüllter Zellen
  printf '%s\n' "$1" | awk -F'|' '{ n = 0; for (i = 2; i < NF; i++) if ($i ~ /[^ ]/) n++; print n }'
}

# AC-1: genau sieben ##-Abschnitte in fester Reihenfolge
ac_1() {
  need_file "$DOC" AC-1
  local got want
  got=$(grep -E '^## ' "$DOC" | sed 's/^## *//; s/ *$//')
  want="Regeln
Gemeinsame Begriffe
Meditation
Workout
Gewohnheiten
Erinnerung
Löschen und Beenden"
  [ "$got" = "$want" ] || fail "AC-1 lieferformat.md: ##-Überschriften sind nicht genau die sieben in Reihenfolge (ist: $(printf '%s' "$got" | tr '\n' ',' | cut -c1-160))"
  ok "AC-1 lieferformat.md mit den sieben Abschnitten in Reihenfolge"
}

# AC-2: Tabelle Gemeinsame Begriffe
ac_2() {
  need_file "$DOC" AC-2
  local sec rows n pair b f line cnt fields dup
  sec=$(md_section "$DOC" "Gemeinsame Begriffe")
  [ -n "$sec" ] || fail "AC-2 Abschnitt „Gemeinsame Begriffe“ fehlt oder ist leer"
  printf '%s\n' "$sec" | grep -qE '^\| *Begriff *\| *Feldname *\| *Typ *\| *Einheit *\|' \
    || fail "AC-2 Tabelle mit Kopf „Begriff | Feldname | Typ | Einheit“ fehlt"
  rows=$(printf '%s\n' "$sec" | table_rows "Begriff")
  n=$(printf '%s\n' "$rows" | grep -c '^|')
  [ "$n" -eq 8 ] || fail "AC-2 Tabelle hat $n Zeilen (erwartet genau 8)"
  for pair in Dauer:seconds Wiederholungen:reps Seitenwechsel:bothSides Name:name Kennung:itemId Text:text Erinnerung:reminder Rhythmus:rhythm; do
    b=${pair%%:*}; f=${pair##*:}
    cnt=0; line=""
    while IFS= read -r l; do
      [ "$(cell "$l" 1)" = "$b" ] && { cnt=$((cnt + 1)); line="$l"; }
    done <<EOF
$rows
EOF
    [ "$cnt" -eq 1 ] || fail "AC-2 Begriff „${b}“: $cnt Zeilen (erwartet genau 1)"
    [ "$(cell "$line" 2)" = "$f" ] || fail "AC-2 Begriff „${b}“: Feldname ist „$(cell "$line" 2)“ (erwartet $f)"
  done
  fields=$(while IFS= read -r l; do cell "$l" 2; done <<EOF
$rows
EOF
)
  dup=$(printf '%s\n' "$fields" | sort | uniq -d)
  [ -z "$dup" ] || fail "AC-2 Feldname in zwei Zeilen: $dup"
  ok "AC-2 Gemeinsame Begriffe: acht Zeilen, Feldnamen festgelegt, keiner doppelt"
}

# AC-3: Bausteintabellen der drei Bereiche
ac_3() {
  need_file "$DOC" AC-3
  local area list sec rows n b l c all cnt antwort t
  all=""
  for area in Meditation Workout Gewohnheiten; do
    case "$area" in
      Meditation) list="Abschnitt|Stille|Atem|Ende nach Zeit|Ende auf Tippen|Glocken|Satz je Abschnitt" ;;
      Workout) list="Teil|Rundenzahl|Schritt nach Zeit|Schritt nach Wiederholungen|Seitenwechsel" ;;
      Gewohnheiten) list="Antwort|Erfüllt-Regel|Rhythmus|Verlauf|Text des Tages" ;;
    esac
    sec=$(md_h2 "$DOC" "$area")
    [ -n "$sec" ] || fail "AC-3 Abschnitt „${area}“ fehlt oder ist leer"
    printf '%s\n' "$sec" | grep -qE '^\| *Baustein *\| *Felder *\| *Werkzeug *\| *Schritt *\| *heute lieferbar *\|' \
      || fail "AC-3 $area: Tabelle mit Kopf „Baustein | Felder | Werkzeug | Schritt | heute lieferbar“ fehlt"
    rows=$(printf '%s\n' "$sec" | table_rows "Baustein")
    all="$all
$rows"
    n=$(printf '%s\n' "$rows" | grep -c '^|')
    want=$(printf '%s\n' "$list" | tr '|' '\n' | grep -c .)
    [ "$n" -eq "$want" ] || fail "AC-3 $area: $n Bausteinzeilen (erwartet genau $want)"
    while IFS= read -r l; do
      [ -n "$l" ] || continue
      b=$(cell "$l" 1)
      printf '%s\n' "$list" | tr '|' '\n' | grep -qxF "$b" || fail "AC-3 $area: Baustein „${b}“ gehört nicht in diese Tabelle"
      [ "$(filled_cells "$l")" -eq 5 ] || fail "AC-3 $area: Zeile „${b}“ hat nicht fünf gefüllte Zellen"
      printf '%s\n' "$(cell "$l" 3)" | grep -qE '[a-z]+_create' || fail "AC-3 $area: Zeile „${b}“ nennt kein Werkzeug (…_create)"
      printf '%s\n' "$(cell "$l" 4)" | grep -qE 'S(1[01]|[1-9])([^0-9]|$)' || fail "AC-3 $area: Zeile „${b}“ nennt keinen Schritt S1 bis S11"
    done <<EOF
$rows
EOF
  done
  for b in "Abschnitt" "Stille" "Atem" "Ende nach Zeit" "Ende auf Tippen" "Glocken" "Satz je Abschnitt" \
           "Teil" "Rundenzahl" "Schritt nach Zeit" "Schritt nach Wiederholungen" "Seitenwechsel" \
           "Antwort" "Erfüllt-Regel" "Rhythmus" "Verlauf" "Text des Tages"; do
    cnt=0
    while IFS= read -r l; do
      [ -n "$l" ] || continue
      [ "$(cell "$l" 1)" = "$b" ] && cnt=$((cnt + 1))
    done <<EOF
$all
EOF
    [ "$cnt" -eq 1 ] || fail "AC-3 Baustein „${b}“ steht $cnt-mal als erste Zelle der Bereichstabellen (erwartet genau 1)"
  done
  antwort=$(md_h2 "$DOC" "Gewohnheiten" | table_rows "Baustein" | grep -E '^\| *(\*\*)?Antwort(\*\*)? *\|')
  for t in check count note auto; do
    printf '%s\n' "$antwort" | grep -qF "\`$t\`" || fail "AC-3 Zeile „Antwort“ nennt die Art \`$t\` nicht"
  done
  printf '%s\n' "$antwort" | grep -qE '`(levels|scale)`' || fail "AC-3 Zeile „Antwort“ nennt \`levels\`/\`scale\` nicht"
  ok "AC-3 17 Bausteine je genau einmal (7, 5, 5), Werkzeug und Schritt je Zeile, Antwort mit fünf Arten"
}

# AC-4: Beispieldateien
ac_4() {
  need_node AC-4
  [ -d "$EXDIR" ] || fail "AC-4 Ordner fehlt: $(rel "$EXDIR")"
  local out
  out=$(EXDIR="$EXDIR" node -e '
    const fs = require("fs"), path = require("path");
    const dir = process.env.EXDIR, p = [];
    const files = fs.readdirSync(dir).filter((f) => f.endsWith(".json")).sort();
    if (files.length < 9) p.push(`nur ${files.length} .json-Dateien (erwartet mindestens neun)`);
    const KEYS = ["area", "deliverableToday", "description", "formatVersion", "input", "newFields", "step", "tool"];
    const AREAS = ["meditation", "workout", "habits"];
    const TOOLS = ["program_create", "breath_create", "challenge_create", "tracker_create", "reminder_create", "exercise_define"];
    const STEP = /^S([1-9]|1[01]|10[bc])$/;   // S10b (#238), S10c (#243): Nachholschritte von S10
    const area = { meditation: 0, workout: 0, habits: 0 }, probe = {};
    for (const f of files) {
      let d;
      try { d = JSON.parse(fs.readFileSync(path.join(dir, f), "utf8")); } catch (e) { p.push(`${f}: kein gültiges JSON`); continue; }
      if (d === null || typeof d !== "object" || Array.isArray(d)) { p.push(`${f}: kein Objekt`); continue; }
      const k = Object.keys(d).sort();
      // Seit S9 (#177) darf eine Paar-Datei zusätzlich genau diese vier Schlüssel tragen (wie PAIR_KEYS in server/test/vertrag.test.ts).
      const base = k.filter((x) => !["delivery", "variants", "update", "withdraw"].includes(x));
      if (JSON.stringify(base) !== JSON.stringify(KEYS)) p.push(`${f}: Schlüssel ${k.join(",")} statt genau der acht (dazu nur delivery, variants, update, withdraw)`);
      if (d.formatVersion !== 2) p.push(`${f}: formatVersion ist nicht 2`);
      if (typeof d.step !== "string" || !STEP.test(d.step)) p.push(`${f}: step ist nicht S1 bis S11 (oder S10b, S10c)`);
      if (!AREAS.includes(d.area)) p.push(`${f}: area ungültig`); else area[d.area]++;
      if (!TOOLS.includes(d.tool)) p.push(`${f}: tool ungültig`);
      if (typeof d.deliverableToday !== "boolean") p.push(`${f}: deliverableToday kein Wahrheitswert`);
      if (typeof d.description !== "string" || !d.description.trim()) p.push(`${f}: description leer`);
      if (!Array.isArray(d.newFields) || !d.newFields.every((n) => typeof n === "string")) p.push(`${f}: newFields keine Namensliste`);
      const i = d.input;
      if (i === null || typeof i !== "object" || Array.isArray(i)) p.push(`${f}: input kein Objekt`);
      else {
        for (const x of ["kind", "revision", "itemId"]) if (x in i) p.push(`${f}: input hat ${x} auf oberster Ebene`);
        if (typeof i.why !== "string" || i.why.length < 1 || i.why.length > 300) p.push(`${f}: input.why fehlt oder nicht 1 bis 300 Zeichen`);
      }
      const m = /^(zusatz-)?s([0-9]+[bc]?)-.+\.json$/.exec(f);
      // S10b (#238): Angabe-Paare reminder-wirkung-<name>.json heißen wie ihre valid/-Kopie, nur als Paar mit step S10b
      if (/^reminder-wirkung-.+\.json$/.test(f)) { if (d.step !== "S10b" || !("delivery" in d)) p.push(`${f}: Angabe-Paar ohne step S10b oder ohne delivery`); }
      else if (!m) p.push(`${f}: Dateiname weder s<N>-<name>.json noch zusatz-s<N>-<name>.json`);
      else {
        if (d.step !== `S${m[2]}`) p.push(`${f}: step ${d.step} passt nicht zum Dateinamen`);
        // S10 (#178): mehrere Lieferproben nur als Paare mit delivery; sie zählen gemeinsam als eine (auch S10b #238, S10c #243).
        if (!m[1]) { if ((m[2] === "10" || m[2] === "10b" || m[2] === "10c") && "delivery" in d) probe.s10pairs = true; else probe[m[2]] = (probe[m[2]] || 0) + 1; }
      }
    }
    if (probe.s10pairs && !probe[10]) probe[10] = 1;
    for (let n = 1; n <= 11; n++) if (probe[n] !== 1) p.push(`Lieferprobe S${n}: ${probe[n] || 0} Dateien s${n}-*.json (erwartet genau eine)`);
    for (const a of AREAS) if (area[a] < 3) p.push(`Bereich ${a}: nur ${area[a]} Beispiele (erwartet mindestens drei)`);
    console.log(p.join("\n"));
  ' 2>&1) || fail "AC-4 node-Prüfung brach ab: $(printf '%s' "$out" | head -n 1)"
  [ -z "$out" ] || fail "AC-4 $(printf '%s' "$out" | head -n 1) ($(printf '%s\n' "$out" | grep -c .) Befunde)"
  need_file "$DOC" AC-4
  grep -qF "Contracts/deliveries/vertrag/" "$DOC" || fail "AC-4 lieferformat.md nennt den Ort Contracts/deliveries/vertrag/ nicht"
  # S5 (#212): Körperreise ist lieferbar, ihr Beispiel liegt in valid/ mit demselben Inhalt; die Zeile
  # „Satz je Abschnitt“ der Meditationstabelle steht auf „ja“.
  out=$(EXDIR="$EXDIR" VALID="$ROOT/Contracts/deliveries/valid" node -e '
    const fs = require("fs"), path = require("path"), p = [];
    const probe = path.join(process.env.EXDIR, "s5-koerperreise-am-abend.json");
    const valid = path.join(process.env.VALID, "breath-koerperreise-am-abend.json");
    if (!fs.existsSync(probe)) p.push("s5-koerperreise-am-abend.json fehlt");
    else if (!fs.existsSync(valid)) p.push("valid/breath-koerperreise-am-abend.json fehlt");
    else {
      const d = JSON.parse(fs.readFileSync(probe, "utf8")), v = JSON.parse(fs.readFileSync(valid, "utf8"));
      if (d.deliverableToday !== true) p.push("s5-koerperreise-am-abend.json: deliverableToday ist nicht true");
      const { why, ...fields } = d.input;
      const { kind, itemId, revision, ...item } = v.delivery.items[0];
      if (JSON.stringify(item) !== JSON.stringify(fields)) p.push("valid/breath-koerperreise-am-abend.json: Inhalt weicht vom input der Lieferprobe ab");
      if (v.delivery.why !== why) p.push("valid/breath-koerperreise-am-abend.json: why weicht vom input ab");
      if (v.delivery.format !== "hhhaven.delivery/2") p.push("valid/breath-koerperreise-am-abend.json: Fassung ist nicht hhhaven.delivery/2");
    }
    console.log(p.join("\n"));
  ' 2>&1) || fail "AC-4 S5-Prüfung brach ab: $(printf '%s' "$out" | head -n 1)"
  [ -z "$out" ] || fail "AC-4 $(printf '%s' "$out" | head -n 1)"
  local satz
  satz=$(md_h2 "$DOC" "Meditation" | table_rows "Baustein" | grep -E '^\| *Satz je Abschnitt *\|' | head -n 1)
  [ -n "$satz" ] || fail "AC-4 lieferformat.md: Zeile „Satz je Abschnitt“ in der Meditationstabelle fehlt"
  cell "$satz" 5 | grep -qE '^ja' || fail "AC-4 lieferformat.md: „Satz je Abschnitt“ ist nicht als heute lieferbar („ja“) markiert (S5, #212)"
  ok "AC-4 Beispieldateien: Form, Lieferproben S1 bis S11, je Bereich mindestens drei; Körperreise lieferbar mit Beispiel in valid/"
}

# AC-5 (statischer Teil): Test vorhanden, felder.json, Rückbezug, server.yml
ac_5() {
  need_node AC-5
  need_file "$TESTFILE" AC-5
  need_file "$FELDER" AC-5
  need_file "$DOC" AC-5
  need_file "$SERVER_YML" AC-5
  local out names n c pat
  out=$(FELDER="$FELDER" node -e '
    const fs = require("fs"), p = [];
    let d;
    try { d = JSON.parse(fs.readFileSync(process.env.FELDER, "utf8")); } catch (e) { console.log("felder.json: kein gültiges JSON"); process.exit(0); }
    if (JSON.stringify(Object.keys(d || {}).sort()) !== JSON.stringify(["fields", "formatVersion"])) p.push("felder.json: Schlüssel nicht genau formatVersion, fields");
    if (d.formatVersion !== 2) p.push("felder.json: formatVersion ist nicht 2");
    if (!Array.isArray(d.fields) || d.fields.length === 0) p.push("felder.json: fields keine nicht-leere Liste");
    const seen = new Set();
    for (const f of Array.isArray(d.fields) ? d.fields : []) {
      const k = JSON.stringify(Object.keys(f || {}).sort());
      if (k !== JSON.stringify(["area", "name", "status", "step"])) { p.push(`felder.json: Eintrag ${JSON.stringify(f)} mit falschen Schlüsseln`); continue; }
      if (typeof f.name !== "string" || !f.name) p.push(`felder.json: Eintrag ohne name`);
      if (seen.has(f.name)) p.push(`felder.json: Name doppelt: ${f.name}`); seen.add(f.name);
      if (!["common", "meditation", "workout", "habits"].includes(f.area)) p.push(`felder.json: ${f.name} area ungültig`);
      if (!["bestand", "neu"].includes(f.status)) p.push(`felder.json: ${f.name} status ungültig`);
      if (f.status === "bestand" && f.step !== null) p.push(`felder.json: ${f.name} bestand mit step`);
      if (f.status === "neu" && !(typeof f.step === "string" && /^S([1-9]|1[01])$/.test(f.step))) p.push(`felder.json: ${f.name} neu ohne step S1 bis S11`);
    }
    console.log(p.join("\n"));
  ' 2>&1) || fail "AC-5 node-Prüfung brach ab: $(printf '%s' "$out" | head -n 1)"
  [ -z "$out" ] || fail "AC-5 $(printf '%s' "$out" | head -n 1)"
  names=$(FELDER="$FELDER" node -e 'for (const f of JSON.parse(require("fs").readFileSync(process.env.FELDER, "utf8")).fields) console.log(f.name)')
  for n in $names; do
    grep -qF "\`$n\`" "$DOC" || fail "AC-5 Name „${n}“ aus felder.json steht nicht als Backtick-Wort in lieferformat.md"
  done
  for pat in 'Contracts/deliveries/**' 'DOCS/vertrag/**'; do
    c=$(grep -cF "\"$pat\"" "$SERVER_YML")
    [ "$c" -eq 2 ] || fail "AC-5 server.yml: \"$pat\" steht $c-mal (erwartet zweimal, push und pull_request)"
  done
  ok "AC-5 Test vorhanden, felder.json gültig, Rückbezug ins Dokument, Pfadfilter in server.yml"
}

# AC-6 (Git-Teil): unter server/test/ nur neue Dateien
ac_6() {
  need_base AC-6
  local diff bad
  diff=$(git -C "$ROOT" diff --name-status "$BASE"...HEAD 2>&1) || fail "AC-6 git diff gegen $BASE schlug fehl: $(printf '%s' "$diff" | head -n 1)"
  bad=$(printf '%s\n' "$diff" | awk -F'\t' '$NF ~ /^server\/test\// && $1 != "A"' | head -n 1)
  [ -z "$bad" ] || fail "AC-6 server/test/: vorhandene Datei geändert oder gelöscht: $(printf '%s' "$bad" | tr '\t' ' ')"
  ok "AC-6 unter server/test/ nur neue Dateien (Vergleich mit $BASE)"
}

# AC-7: ADR-Nachtrag
ac_7() {
  need_file "$ADR2" AC-7
  local sec n before l
  grep -qxF "## Nachtrag 2026-12: Lieferformat und Werkzeuge" "$ADR2" \
    || fail "AC-7 ADR 0002: Überschrift „## Nachtrag 2026-12: Lieferformat und Werkzeuge“ fehlt"
  sec=$(md_h2 "$ADR2" "Nachtrag 2026-12: Lieferformat und Werkzeuge")
  for n in 1 2 3 4 5 6; do
    printf '%s\n' "$sec" | grep -qE "^$n\. " || fail "AC-7 Nachtrag: nummerierte Entscheidung $n fehlt"
  done
  for n in a b c; do
    printf '%s\n' "$sec" | grep -qF "($n)" || fail "AC-7 Nachtrag: verworfene Alternative ($n) fehlt"
  done
  printf '%s\n' "$sec" | grep -qF "DOCS/vertrag/lieferformat.md" || fail "AC-7 Nachtrag: Verweis DOCS/vertrag/lieferformat.md fehlt"
  # Text vor dem Nachtrag (Konsequenzen): die zwei markierten Zeilen
  before=$(awk '$0 == "## Nachtrag 2026-12: Lieferformat und Werkzeuge" { exit } { print }' "$ADR2")
  l=$(printf '%s\n' "$before" | grep -F "Der Werkzeugzuschnitt im Dienst")
  [ -n "$l" ] || fail "AC-7 ADR 0002: Zeile mit „Der Werkzeugzuschnitt im Dienst“ fehlt"
  printf '%s\n' "$l" | grep -vqF "abgelöst" && fail "AC-7 ADR 0002: Zeile „Der Werkzeugzuschnitt im Dienst“ trägt „abgelöst“ nicht"
  l=$(printf '%s\n' "$before" | grep -F "Die festen Regeln der ADR 0001 gelten weiter")
  [ -n "$l" ] || fail "AC-7 ADR 0002: Zeile mit „Die festen Regeln der ADR 0001 gelten weiter“ (A-3) fehlt"
  printf '%s\n' "$l" | grep -vqF "entschieden" && fail "AC-7 ADR 0002: Zeile A-3 trägt „entschieden“ nicht"
  ok "AC-7 ADR-Nachtrag mit sechs Entscheidungen, (a) bis (c), Verweis; Werkzeugzuschnitt abgelöst, A-3 entschieden"
}

# AC-8: CLAUDE.md, Absatz Inhaltsmodell
ac_8() {
  need_file "$CLAUDE_MD" AC-8
  local par added
  par=$(awk '/^\*\*Inhaltsmodell/ { inside = 1 } inside && /^$/ { exit } inside { print }' "$CLAUDE_MD")
  [ -n "$par" ] || fail "AC-8 CLAUDE.md: Absatz „Inhaltsmodell“ fehlt"
  printf '%s\n' "$par" | grep -qF "DOCS/vertrag/lieferformat.md" || fail "AC-8 CLAUDE.md: Absatz „Inhaltsmodell“ nennt DOCS/vertrag/lieferformat.md nicht"
  printf '%s\n' "$par" | grep -qF "im selben Änderungssatz" || fail "AC-8 CLAUDE.md: Absatz „Inhaltsmodell“ ohne „im selben Änderungssatz“"
  need_base AC-8
  added=$(git -C "$ROOT" diff --numstat "$BASE"...HEAD -- CLAUDE.md 2>/dev/null | awk '{ s += $1 } END { print s + 0 }')
  [ "$added" -le 2 ] || fail "AC-8 CLAUDE.md: $added Zeilen hinzugekommen gegen $BASE (höchstens 2)"
  ok "AC-8 CLAUDE.md: Vertrag mit Pfad und Regel, höchstens zwei Zeilen dazu"
}

# AC-9: kein App-Code, kein Dienst-Code, Schema/Prüfer/valid/invalid unverändert
ac_9() {
  need_base AC-9
  local files bad
  files=$(git -C "$ROOT" diff --name-only "$BASE"...HEAD 2>&1) || fail "AC-9 git diff gegen $BASE schlug fehl: $(printf '%s' "$files" | head -n 1)"
  bad=$(printf '%s\n' "$files" | grep -E '\.(swift|xcstrings|plist|pbxproj)$|^server/src/|^Contracts/schema/|^Contracts/validator/|^Contracts/deliveries/valid/|^Contracts/deliveries/invalid/' | head -n 1)
  [ -z "$bad" ] || fail "AC-9 verbotene Änderung gegen $BASE: $bad"
  ok "AC-9 kein App-Code, nichts unter server/src/, Schema, Prüfer, valid/, invalid/ (Vergleich mit $BASE)"
}

# ---- AC-10: Gegenproben über ROOT gegen eine Kopie ----
copy_tree() { # $1 Ziel; kopiert die geprüften Dateien
  mkdir -p "$1/DOCS" "$1/Contracts/deliveries" "$1/server/test" "$1/.github/workflows" || return 1
  cp -R "$ROOT/DOCS/vertrag" "$1/DOCS/" && cp -R "$ROOT/DOCS/adr" "$1/DOCS/" \
    && cp -R "$EXDIR" "$1/Contracts/deliveries/" && cp "$TESTFILE" "$1/server/test/" \
    && cp "$SERVER_YML" "$1/.github/workflows/" && cp "$CLAUDE_MD" "$1/"
}
expect_fail() { # $1 Nr, $2 Beschreibung, $3 AC, dann Umgebung: Aufruf über env
  local nr="$1" what="$2" ac="$3" out rc
  shift 3
  out=$(env "$@" ONLY="$ac" KEEP_GOING=0 bash "$SELF" 2>&1); rc=$?
  printf '%s\n' "$out" | sed "s/^/    [G$nr] /"
  [ "$rc" -ne 0 ] || fail "AC-10 Gegenprobe $nr ($what): $ac endete mit Exit 0 statt FAIL"
  printf '%s\n' "$out" | grep -qF "FAIL $ac" || fail "AC-10 Gegenprobe $nr ($what): keine Zeile „FAIL ${ac}“"
  echo "    Gegenprobe $nr ($what): $ac FAIL wie erwartet"
}
ac_10() {
  need_node AC-10
  for f in "$DOC" "$FELDER" "$TESTFILE" "$SERVER_YML" "$ADR2" "$CLAUDE_MD"; do need_file "$f" AC-10; done
  [ -d "$EXDIR" ] || fail "AC-10 Ordner fehlt: $(rel "$EXDIR")"
  ls "$EXDIR"/s5-*.json >/dev/null 2>&1 || fail "AC-10 Lieferprobe s5-*.json fehlt (Gegenprobe 1 nicht ausführbar)"
  local tmp c last out rc
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/test-vertrag.XXXXXX") || fail "AC-10 mktemp schlug fehl"
  trap "rm -rf '$tmp'" EXIT

  c="$tmp/g1"; copy_tree "$c" || fail "AC-10 Kopie schlug fehl"
  rm -f "$c"/Contracts/deliveries/vertrag/s5-*.json
  expect_fail 1 "Lieferprobe s5 entfernt" AC-4 ROOT="$c"

  c="$tmp/g2"; copy_tree "$c" || fail "AC-10 Kopie schlug fehl"
  awk '/^## / { gb = ($0 == "## Gemeinsame Begriffe") } gb && /^\| *Rhythmus *\|/ { next } { print }' "$DOC" > "$c/DOCS/vertrag/lieferformat.md"
  expect_fail 2 "Zeile rhythm in Gemeinsame Begriffe entfernt" AC-2 ROOT="$c"

  c="$tmp/g3"; copy_tree "$c" || fail "AC-10 Kopie schlug fehl"
  awk '
    NR == FNR { if (/^## /) m = ($0 == "## Meditation"); if (m && /^\| *Stille *\|/) row = $0; next }
    /^## / { w = ($0 == "## Workout") }
    { print }
    w && /^\| *-/ && !done { print row; done = 1 }' "$DOC" "$DOC" > "$c/DOCS/vertrag/lieferformat.md"
  expect_fail 3 "Baustein Stille zusätzlich in Workout" AC-3 ROOT="$c"

  c="$tmp/g4"; copy_tree "$c" || fail "AC-10 Kopie schlug fehl"
  awk '/^## / { skip = ($0 == "## Nachtrag 2026-12: Lieferformat und Werkzeuge") } !skip { print }' "$ADR2" > "$c/DOCS/adr/0002-inhaltsmodell-drei-bereiche.md"
  expect_fail 4 "ADR-Nachtrag entfernt" AC-7 ROOT="$c"

  c="$tmp/g5"; copy_tree "$c" || fail "AC-10 Kopie schlug fehl"
  last=$(FELDER="$FELDER" node -e 'const f = JSON.parse(require("fs").readFileSync(process.env.FELDER, "utf8")).fields; console.log(f[f.length - 1].name)')
  [ -n "$last" ] || fail "AC-10 Gegenprobe 5: kein Name in felder.json"
  sed "s/\`$last\`/$last/g" "$DOC" > "$c/DOCS/vertrag/lieferformat.md"
  expect_fail 5 "Name $last fehlt im Dokument" AC-5 ROOT="$c"

  expect_fail 6 "BASE=gibt-es-nicht" AC-6 ROOT="$ROOT" BASE=gibt-es-nicht
  expect_fail 6 "BASE=gibt-es-nicht" AC-9 ROOT="$ROOT" BASE=gibt-es-nicht

  out=$(ROOT="$ROOT" BASE="$BASE" VERTRAG_INNER=1 KEEP_GOING=1 ONLY= bash "$SELF" 2>&1); rc=$?
  printf '%s\n' "$out" | sed 's/^/    [G7] /'
  [ "$rc" -eq 0 ] || fail "AC-10 Gegenprobe 7 (unveränderter Baum): Exit $rc statt 0"
  echo "    Gegenprobe 7 (unveränderter Baum): Exit 0"
  ok "AC-10 sieben Gegenproben wie erwartet"
}

# ---- Ablauf ----
if [ -n "$ONLY" ]; then
  LIST="${ONLY#AC-}"
elif [ "$VERTRAG_INNER" = "1" ]; then
  LIST="1 2 3 4 5 7 8"
else
  # AC-6 und AC-9 (nur #215) bewusst nicht im Standardlauf, siehe Kopfkommentar
  LIST="1 2 3 4 5 7 8 10"
fi

for n in $LIST; do
  ( "ac_$n" )
  if [ $? -eq 0 ]; then
    PASSED=$((PASSED + 1))
  else
    FAILED=$((FAILED + 1))
    if [ "$KEEP_GOING" != "1" ]; then
      echo "Checks: $PASSED passed, 1 failed"
      exit 1
    fi
  fi
done

if [ "$FAILED" -gt 0 ]; then
  echo "Checks: $PASSED passed, $FAILED failed"
  exit 1
fi
echo "Checks: $PASSED passed"
exit 0
