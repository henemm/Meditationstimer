#!/usr/bin/env bash
# Prüfskript für #209: Gesamtkonzept „Die App nach dem Umbau“ (ADR 0002, Epic #160, elf Schritte).
# Spec: DOCS/specs/features/konzept-209-app-nach-umbau.md (AC-1 bis AC-17).
#
# Schalter (Umgebungsvariablen):
#   REPO         GitHub-Repo für AC-9 bis AC-14 (Standard henemm/Meditationstimer)
#   ROOT         Wurzel der Dateien (Standard Repo-Wurzel); erlaubt Läufe gegen eine Kopie
#   BASE         Vergleichsstand für AC-15 (Standard origin/main)
#   STATIC_ONLY  =1: nur AC-1 bis AC-8 und AC-15 bis AC-17 (ohne Netz)
#   STEP_TOTAL   Zahl der Schritt-Issues für AC-10 (Standard 11)
#   ONLY         =AC-n: nur diese eine Prüfung
#   KEEP_GOING   =1: alle Prüfungen durchlaufen, am Ende Zahl der FAILs (Standard: Exit 1 beim ersten Fehler)
# Bash 3.2 (macOS), BSD-grep/awk; nur grep, awk, test, git, gh (mit --jq).
set -u
ROOT="${ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
REPO="${REPO:-henemm/Meditationstimer}"
BASE="${BASE:-origin/main}"
STEP_TOTAL="${STEP_TOTAL:-11}"
STATIC_ONLY="${STATIC_ONLY:-0}"
ONLY="${ONLY:-}"
KEEP_GOING="${KEEP_GOING:-0}"

ADR2="$ROOT/DOCS/adr/0002-inhaltsmodell-drei-bereiche.md"
ADR1="$ROOT/DOCS/adr/0001-inhaltsmodell-grundformen.md"
SPEC="$ROOT/DOCS/specs/features/konzept-209-app-nach-umbau.md"
CLAUDE_MD="$ROOT/CLAUDE.md"
IOS_MD="$ROOT/Meditationstimer iOS/CLAUDE.md"
KONZEPT="$ROOT/DOCS/konzept-claude-verbindung.md"
ARBEIT="$ROOT/DOCS/arbeitsweise.md"
ENTWURF="$ROOT/DOCS/artifacts/konzept-160-app-nach-umbau/index.html"
PASSED=0
FAILED=0

# Jede Prüfung läuft in einer Subshell: fail beendet nur sie.
fail() { echo "FAIL $1"; exit 1; }
ok() { echo "ok   $1"; }
rel() { echo "${1#$ROOT/}"; }
need_file() { [ -f "$1" ] || fail "$2 Datei fehlt: $(rel "$1")"; }
# Abschnitt zwischen Überschrift (Anfang des Titels) und der nächsten Überschrift
md_section() { # $1 Datei, $2 Titelanfang nach den #
  awk -v t="$2" '
    /^#+ / { h = $0; sub(/^#+ +/, "", h); inside = (index(h, t) == 1); next }
    inside { print }' "$1"
}
# Zahl gefüllter Tabellenzellen in Zeilen, die auf das Muster passen
table_cells() { # $1 Datei, $2 Zeilenmuster
  grep -E "$2" "$1" | awk -F'|' '{ n = 0; for (i = 2; i < NF; i++) if ($i ~ /[^ ]/) n++; if (n > m) m = n }
    END { print m + 0 }'
}

# ---- GitHub-Hilfen ----
gh_need() {
  command -v gh >/dev/null 2>&1 || fail "$1 gh nicht installiert (Issue-Prüfung nie still überspringen)"
  gh auth status >/dev/null 2>&1 || fail "$1 gh nicht angemeldet (Issue-Prüfung nie still überspringen)"
}
OPEN_LIST=""
load_open() { # setzt OPEN_LIST: "<Nr>\t<Titel>" je offenem Issue
  OPEN_LIST=$(gh issue list -R "$REPO" --state open --limit 300 --json number,title \
    --jq '.[] | "\(.number)\t\(.title)"' 2>/dev/null) || fail "$1 gh issue list schlug fehl ($REPO)"
  [ -n "$OPEN_LIST" ] || fail "$1 gh issue list lieferte nichts (leere Antwort) für $REPO"
}
step_count() { printf '%s\n' "$OPEN_LIST" | awk -F'\t' -v n="$1" '$2 ~ ("^S" n "/11 ") { c++ } END { print c + 0 }'; }
step_issue() { # Nummer des offenen Issues mit Titel S<N>/11 ; Rückgabe 1, wenn nicht genau eines
  [ "$(step_count "$1")" -eq 1 ] || return 1
  printf '%s\n' "$OPEN_LIST" | awk -F'\t' -v n="$1" '$2 ~ ("^S" n "/11 ") { print $1 }'
}
issue_body() { # $1 Nr -> Text ohne CR
  gh issue view "$1" -R "$REPO" --json body --jq .body 2>/dev/null | tr -d '\r'
}
issue_state() { # $1 Nr -> "STATE<TAB>REASON"
  gh issue view "$1" -R "$REPO" --json state,stateReason --jq '.state + "\t" + (.stateReason // "")' 2>/dev/null
}
last_comment() { # $1 Nr
  gh issue view "$1" -R "$REPO" --json comments --jq '(.comments | length) as $n | if $n == 0 then "" else .comments[$n - 1].body end' 2>/dev/null | tr -d '\r'
}
has_ref() { printf '%s\n' "$1" | grep -qE "#$2([^0-9]|$)"; }
all_steps() { # füllt STEPNR_1..STEPNR_11 über Titel; fail bei Lücke
  local n
  for n in 1 2 3 4 5 6 7 8 9 10 11; do
    eval "STEPNR_$n=\$(step_issue $n)" || true
    eval "[ -n \"\$STEPNR_$n\" ]" || fail "$1 kein genau-eines offenes Issue mit Titel „S$n/11 “"
  done
}
stepnr() { eval "echo \"\$STEPNR_$1\""; }

# AC-1
ac_1() {
  need_file "$ADR2" AC-1
  for h in "Status" "Kontext" "Entscheidung" "Kriterien" "Betrachtete Alternativen" "PO-Entscheidungen" "Draußen" "Konsequenzen" "Gekippte frühere Entscheidungen"; do
    grep -qiE "^#+ .*$h" "$ADR2" || fail "AC-1 ADR 0002: Überschrift fehlt: $h"
  done
  ok "AC-1 ADR 0002 mit allen neun Überschriften"
}

# AC-2
ac_2() {
  need_file "$ADR2" AC-2
  for b in "Meditation" "Workout" "Gewohnheiten"; do
    grep -qE "^(#+|[0-9]+\.|[-*]) +(\*\*)?$b" "$ADR2" || fail "AC-2 ADR 0002: Bereich nicht als Überschrift/Aufzählungspunkt: $b"
  done
  grep -E "^(#+|[0-9]+\.|[-*]) +(\*\*)?Meditation" "$ADR2" | grep -q "Atem" \
    || fail "AC-2 ADR 0002: Zeile des Bereichs Meditation nennt „Atem“ nicht"
  grep "Plan" "$ADR2" | grep "Erinnerung" | grep -q "Angabe" \
    || fail "AC-2 ADR 0002: keine Zeile mit „Plan“, „Erinnerung“ und „Angabe“"
  ok "AC-2 drei Bereiche, Atem bei Meditation, Plan/Erinnerung als Angaben"
}

# AC-3
ac_3() {
  need_file "$ADR2" AC-3
  local n
  for n in 1 2 3 4 5 6 7; do
    grep -E "^ *([-*+] |[0-9]+\. |\*\*|\|)" "$ADR2" | grep -qE "K$n([^0-9]|$)" \
      || fail "AC-3 ADR 0002: K$n fehlt (Zeile mit Listen-/Fettmarkierung)"
  done
  grep -E "^ *([-*+] |[0-9]+\. |\*\*|\|)" "$ADR2" | grep -E "K4([^0-9]|$)" | grep -q "drei" \
    || fail "AC-3 ADR 0002: K4 nennt „drei“ (benannte Beispiele) nicht"
  ok "AC-3 K1 bis K7, K4 mit „drei“"
}

# AC-4
ac_4() {
  need_file "$ADR2" AC-4
  grep -qE "^\|.*Grund" "$ADR2" || fail "AC-4 ADR 0002: Alternativen-Tabelle ohne Spalte „Grund“"
  local l pat c
  for l in A B C D E; do
    pat="^\\| *\\**$l([^[:alnum:]]|\$)"
    grep -qE "$pat" "$ADR2" || fail "AC-4 ADR 0002: Tabellenzeile $l fehlt"
    c=$(table_cells "$ADR2" "$pat")
    [ "$c" -ge 3 ] || fail "AC-4 ADR 0002: Alternative $l hat nur $c gefüllte Zellen (erwartet mindestens 3)"
  done
  grep -E "^\| *\**A([^[:alnum:]]|$)" "$ADR2" | grep -q "gewählt" || fail "AC-4 ADR 0002: Zeile A nicht als „gewählt“ markiert"
  ok "AC-4 Alternativen A bis E mit Grund, A gewählt"
}

# AC-5
ac_5() {
  need_file "$ADR2" AC-5
  local t
  for t in "einfrieren" "Meditationen" "gesprochene Anleitung" "Musik" "Messung" "Gewichte" "Strecke" "Health" "Fotos"; do
    grep -qiF "$t" "$ADR2" || fail "AC-5 ADR 0002: Begriff fehlt: $t"
  done
  ok "AC-5 PO-Entscheidungen und Draußen"
}

# AC-6
ac_6() {
  need_file "$ADR2" AC-6
  local t
  for t in "#209" "#160" "#159" "ADR 0001"; do
    grep -qF "$t" "$ADR2" || fail "AC-6 ADR 0002: Verweis fehlt: $t"
  done
  grep -E "§15" "$ADR2" | grep -qE "gültig|bleibt" || fail "AC-6 ADR 0002: §15 nicht als gültig/bleibt festgehalten"
  grep -i "Werkzeug" "$ADR2" | grep -q "je Schritt" || fail "AC-6 ADR 0002: keine Zeile mit „Werkzeug“ und „je Schritt“"
  ok "AC-6 Verweise, §15 gültig, Werkzeugzuschnitt je Schritt"
}

# AC-7
ac_7() {
  need_file "$ADR1" AC-7
  local st h
  st=$(md_section "$ADR1" "Status")
  [ -n "$st" ] || fail "AC-7 ADR 0001: Abschnitt Status leer oder fehlt"
  printf '%s\n' "$st" | grep -qi "Abgelöst durch ADR 0002" || fail "AC-7 ADR 0001: Status nennt nicht „Abgelöst durch ADR 0002“"
  printf '%s\n' "$st" | grep -qi "In Überarbeitung" && fail "AC-7 ADR 0001: Status nennt noch „In Überarbeitung“"
  for h in "Kontext" "Entscheidung" "Betrachtete Alternativen" "Konsequenzen" "Gekippte frühere Entscheidungen" "Werkzeug-Abgleich" "Umsetzung"; do
    grep -qiE "^#+ .*$h" "$ADR1" || fail "AC-7 ADR 0001: Überschrift fehlt (muss lesbar bleiben): $h"
  done
  need_file "$ADR2" AC-7
  grep -qF "0001-inhaltsmodell-grundformen" "$ADR2" || fail "AC-7 ADR 0002 verlinkt den Pfad der ADR 0001 nicht"
  ok "AC-7 ADR 0001 abgelöst und lesbar, ADR 0002 verlinkt sie"
}

# AC-8
ac_8() {
  local f l
  need_file "$CLAUDE_MD" AC-8
  need_file "$IOS_MD" AC-8
  need_file "$KONZEPT" AC-8
  need_file "$ARBEIT" AC-8
  # (a) CLAUDE.md
  l=$(grep -E "Grundform|ADR 0001" "$CLAUDE_MD" | grep -vi "abgelöst")
  [ -z "$l" ] || fail "AC-8a CLAUDE.md: Zeile mit „Grundform“/„ADR 0001“ ohne „abgelöst“: $(printf '%s' "$l" | head -n 1 | cut -c1-90)"
  grep "Inhaltsmodell" "$CLAUDE_MD" | grep "ADR 0002" | grep -q "drei Bereiche" \
    || fail "AC-8a CLAUDE.md: keine Inhaltsmodell-Zeile mit „ADR 0002“ und „drei Bereiche“"
  grep "Ziel vor Ticket" "$CLAUDE_MD" | grep -q "ADR 0002" || fail "AC-8a CLAUDE.md: Regel „Ziel vor Ticket“ nennt „ADR 0002“ nicht"
  # (b) Meditationstimer iOS/CLAUDE.md
  grep -qF "ADR 0002" "$IOS_MD" || fail "AC-8b Meditationstimer iOS/CLAUDE.md: „ADR 0002“ fehlt"
  grep -qF "eingefroren" "$IOS_MD" || fail "AC-8b Meditationstimer iOS/CLAUDE.md: „eingefroren“ fehlt"
  l=$(grep -E "#183|#185" "$IOS_MD" | grep -v "geschlossen")
  [ -z "$l" ] || fail "AC-8b Meditationstimer iOS/CLAUDE.md: #183/#185 ohne „geschlossen“: $(printf '%s' "$l" | head -n 1 | cut -c1-90)"
  # (c) Konzept §6 und §10
  for f in 6 10; do
    awk -v n="$f" '
      /^## / { inside = ($0 ~ ("^## " n "\\. ")); next }
      inside && /ADR 0002 \(#209\)/ { found = 1 }
      END { exit found ? 0 : 1 }' "$KONZEPT" || fail "AC-8c DOCS/konzept-claude-verbindung.md §$f ohne „ADR 0002 (#209)“"
  done
  [ "$(grep -c '^## ' "$KONZEPT")" -eq 17 ] || fail "AC-8c DOCS/konzept-claude-verbindung.md: Zahl der ##-Überschriften ist nicht 17"
  # (d) arbeitsweise.md
  l=$(grep "Grundform" "$ARBEIT" | grep -viE "abgelöst|Bereich")
  [ -z "$l" ] || fail "AC-8d DOCS/arbeitsweise.md: Zeile mit „Grundform“ ohne „abgelöst“/„Bereich“: $(printf '%s' "$l" | head -n 1 | cut -c1-90)"
  awk '
    /^- Regel/ { inside = 1 }
    inside && /^$/ { inside = 0 }
    inside && !/^- Regel/ && /^- / { inside = 0 }
    inside && /Bereich/ { found = 1 }
    END { exit found ? 0 : 1 }' "$ARBEIT" || fail "AC-8d DOCS/arbeitsweise.md: Regelzeile („- Regel: …“) nennt „Bereich“ nicht"
  ok "AC-8 Verweise in CLAUDE.md, iOS-CLAUDE.md, Konzept, Arbeitsweise nachgezogen"
}

# AC-9
ac_9() {
  gh_need AC-9
  local body n nr c t
  body=$(issue_body 160) ; [ -n "$body" ] || fail "AC-9 Epic #160: Text leer oder nicht lesbar"
  for t in "Lieferprobe zuerst" "App und Dienst im selben Schritt" "ADR 0002" "konzept-160-app-nach-umbau"; do
    printf '%s\n' "$body" | grep -qF "$t" || fail "AC-9 Epic #160: „${t}“ fehlt im Text"
  done
  for n in 1 2 3 4 5 6 7; do
    printf '%s\n' "$body" | grep -qE "K$n([^0-9]|$)" || fail "AC-9 Epic #160: K$n fehlt im Text"
  done
  printf '%s\n' "$body" | grep -qF "G27" && fail "AC-9 Epic #160: enthält noch „G27“ (alte Tabelle)"
  printf '%s\n' "$body" | grep -qF "in #176 aufgegangen" && fail "AC-9 Epic #160: enthält noch „in #176 aufgegangen“"
  load_open AC-9
  all_steps AC-9
  for n in 1 2 3 4 5 6 7 8 9 10 11; do
    nr=$(stepnr "$n")
    printf '%s\n' "$body" | grep -qE "^\| *$n *\| *#$nr([^0-9]|\$)" || fail "AC-9 Epic #160: Tabellenzeile „| $n | #${nr}“ fehlt"
  done
  c=$(gh issue view 160 -R "$REPO" --json comments --jq '[.comments[].body | select(contains("Epic-Text bis 2026-12-05"))] | length' 2>/dev/null)
  [ -n "$c" ] && [ "$c" -ge 1 ] || fail "AC-9 Epic #160: kein Kommentar „Epic-Text bis 2026-12-05“ mit dem alten Text"
  ok "AC-9 Epic #160 mit neuem Text, Tabelle der elf Schritte, alter Text gesichert"
}

# AC-10
ac_10() {
  gh_need AC-10
  load_open AC-10
  local n c bad
  n=1
  while [ "$n" -le "$STEP_TOTAL" ]; do
    c=$(step_count "$n")
    [ "$c" -eq 1 ] || fail "AC-10 Schritt S$n/11: $c offene Issues mit Titel „S$n/11 “ (erwartet genau 1)"
    n=$((n + 1))
  done
  bad=$(printf '%s\n' "$OPEN_LIST" | awk -F'\t' '
    $2 ~ /^S[0-9]+\/11 / { s = $2; sub(/^S/, "", s); sub(/\/.*/, "", s); if (s + 0 < 1 || s + 0 > 11) print $1 }')
  [ -z "$bad" ] || fail "AC-10 offene Issues mit Schrittnummer außerhalb 1..11: #$(printf '%s' "$bad" | head -n 1)"
  ok "AC-10 je Schritt 1..$STEP_TOTAL genau ein offenes Issue"
}

# AC-11
ac_11() {
  gh_need AC-11
  load_open AC-11
  local n nr body first sec h cnt
  for n in 1 2 3 4 5 6 7 8 9 10 11; do
    nr=$(step_issue "$n") || fail "AC-11 Schritt S$n/11: kein genau-eines offenes Issue"
    body=$(issue_body "$nr")
    [ -n "$body" ] || fail "AC-11 #$nr (S$n): Text leer oder nicht lesbar"
    first=$(printf '%s\n' "$body" | awk 'NF { print; exit }')
    case "$first" in "Teil von #160"*) ;; *) fail "AC-11 #$nr (S$n): Text beginnt nicht mit „Teil von #160“" ;; esac
    printf '%s\n' "$body" | grep -qF "Schritt $n von 11" || fail "AC-11 #$nr (S$n): „Schritt $n von 11“ fehlt"
    for h in "Bereich" "Grundfähigkeit" "Beispielinhalte" "Lieferprobe (erster roter Test)" "Neue sichtbare Texte" "Abhängigkeiten" "Ort"; do
      printf '%s\n' "$body" | grep -qE "^## $(printf '%s' "$h" | sed 's/[()]/\\&/g') *$" || fail "AC-11 #$nr (S$n): Überschrift „## ${h}“ fehlt"
      sec=$(printf '%s\n' "$body" | awk -v t="## $h" '
        /^## / { inside = ($0 == t); next }
        inside && NF { print }')
      [ -n "$sec" ] || fail "AC-11 #$nr (S$n): Abschnitt „${h}“ ist leer"
    done
    sec=$(printf '%s\n' "$body" | awk '/^## / { inside = ($0 == "## Beispielinhalte"); next } inside { print }')
    cnt=$(printf '%s\n' "$sec" | grep -cE "^ *- ")
    [ "$cnt" -ge 3 ] || fail "AC-11 #$nr (S$n): Beispielinhalte hat $cnt Aufzählungspunkte (erwartet mindestens 3)"
    sec=$(printf '%s\n' "$body" | awk '/^## / { inside = ($0 == "## Ort"); next } inside { print }')
    printf '%s\n' "$sec" | grep -qF "Mac" || fail "AC-11 #$nr (S$n): Abschnitt Ort nennt „Mac“ nicht"
    case "$n" in 3|11) ;; *) printf '%s\n' "$sec" | grep -qF "Cloud" || fail "AC-11 #$nr (S$n): Abschnitt Ort nennt „Cloud“ nicht" ;; esac
  done
  ok "AC-11 alle elf Schritt-Issues mit Pflichtabschnitten"
}

# AC-12
ac_12() {
  gh_need AC-12
  load_open AC-12
  local pair nr n st t c txt tgt targets
  for pair in 193:1 180:2 173:6 175:7 177:9 178:10 202:11; do
    nr=${pair%%:*}; n=${pair##*:}
    st=$(issue_state "$nr"); [ -n "$st" ] || fail "AC-12 #$nr: Zustand nicht lesbar"
    case "$st" in OPEN*) ;; *) fail "AC-12 #$nr: nicht offen (erwartet offen als S$n/11)" ;; esac
    t=$(gh issue view "$nr" -R "$REPO" --json title --jq .title 2>/dev/null)
    case "$t" in "S$n/11 "*) ;; *) fail "AC-12 #$nr: Titel beginnt nicht mit „S$n/11 “ (ist: ${t:-leer})" ;; esac
  done
  all_steps AC-12
  for pair in 181:2 182:6 184:6 186:10 187:10 183:6,7,8,9 185:6,7,8,9; do
    nr=${pair%%:*}; targets=${pair##*:}
    st=$(issue_state "$nr"); [ -n "$st" ] || fail "AC-12 #$nr: Zustand nicht lesbar"
    case "$st" in "CLOSED	NOT_PLANNED") ;; *) fail "AC-12 #$nr: nicht geschlossen als NOT_PLANNED (ist: $(printf '%s' "$st" | tr '\t' '/'))" ;; esac
    txt=$(last_comment "$nr")
    [ -n "$txt" ] || fail "AC-12 #$nr: kein Kommentar mit Ziel"
    for n in $(printf '%s' "$targets" | tr ',' ' '); do
      tgt=$(stepnr "$n")
      has_ref "$txt" "$tgt" || fail "AC-12 #$nr: letzter Kommentar nennt Ziel #$tgt (S$n) nicht"
    done
  done
  for nr in 171 174; do
    st=$(issue_state "$nr"); [ -n "$st" ] || fail "AC-12 #$nr: Zustand nicht lesbar"
    case "$st" in CLOSED*) ;; *) fail "AC-12 #$nr: muss geschlossen bleiben" ;; esac
  done
  ok "AC-12 Zuordnung alt -> neu vollzogen (7 umformuliert, 7 geschlossen, #171/#174 zu)"
}

# AC-13
ac_13() {
  gh_need AC-13
  load_open AC-13
  local s8 nr st txt body
  s8=$(step_issue 8) || fail "AC-13 Schritt S8/11: kein genau-eines offenes Issue"
  for nr in 172 176; do
    st=$(issue_state "$nr"); [ -n "$st" ] || fail "AC-13 #$nr: Zustand nicht lesbar"
    case "$st" in CLOSED*) ;; *) fail "AC-13 #$nr: nicht geschlossen" ;; esac
    txt=$(gh issue view "$nr" -R "$REPO" --json comments \
      --jq '[.comments[] | select(.createdAt >= "2026-12-05") | .body] | join("\n---\n")' 2>/dev/null | tr -d '\r')
    [ -n "$txt" ] || fail "AC-13 #$nr: kein Kommentar vom 2026-12-05 oder später"
    has_ref "$txt" "$s8" || fail "AC-13 #$nr: Kommentar nennt S8 (#$s8) nicht"
  done
  body=$(issue_body "$s8"); [ -n "$body" ] || fail "AC-13 S8 (#$s8): Text leer oder nicht lesbar"
  for nr in 172 176; do
    has_ref "$body" "$nr" || fail "AC-13 S8 (#$s8): Text nennt #$nr nicht"
  done
  ok "AC-13 #172 und #176 aufgelöst, S8 nennt beide"
}

# AC-14
ac_14() {
  gh_need AC-14
  load_open AC-14
  local st txt n
  st=$(issue_state 209); [ -n "$st" ] || fail "AC-14 #209: Zustand nicht lesbar"
  case "$st" in "CLOSED	COMPLETED") ;; *) fail "AC-14 #209: nicht CLOSED/COMPLETED (ist: $(printf '%s' "$st" | tr '\t' '/'))" ;; esac
  txt=$(last_comment 209); [ -n "$txt" ] || fail "AC-14 #209: kein Abschlusskommentar"
  printf '%s\n' "$txt" | grep -qF "ADR 0002" || fail "AC-14 #209: Abschlusskommentar nennt „ADR 0002“ nicht"
  has_ref "$txt" 160 || fail "AC-14 #209: Abschlusskommentar nennt #160 nicht"
  all_steps AC-14
  for n in 1 2 3 4 5 6 7 8 9 10 11; do
    has_ref "$txt" "$(stepnr "$n")" || fail "AC-14 #209: Abschlusskommentar nennt S$n (#$(stepnr "$n")) nicht"
  done
  ok "AC-14 #209 abgeschlossen mit Verweisen auf ADR 0002, #160, alle elf Schritte"
}

# AC-15
ac_15() {
  git -C "$ROOT" rev-parse --verify -q "$BASE" >/dev/null 2>&1 \
    || fail "AC-15 kein auflösbarer Vergleichsstand BASE=$BASE (Prüfung nicht möglich, nicht bestanden)"
  local diff untr changed f
  diff=$(git -C "$ROOT" -c core.quotepath=false diff --name-only "$BASE") || fail "AC-15 git diff gegen $BASE schlug fehl"
  untr=$(git -C "$ROOT" -c core.quotepath=false ls-files --others --exclude-standard) || fail "AC-15 git ls-files schlug fehl"
  changed=$(printf '%s\n%s\n' "$diff" "$untr" | sort -u)
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    case "$f" in
      *.swift|Contracts/*|LeanHealthTimer*) fail "AC-15 verbotene Datei geändert: $f" ;;
      DOCS/adr/0002-inhaltsmodell-drei-bereiche.md|DOCS/adr/0001-inhaltsmodell-grundformen.md) ;;
      CLAUDE.md|"Meditationstimer iOS/CLAUDE.md"|DOCS/konzept-claude-verbindung.md|DOCS/arbeitsweise.md) ;;
      Scripts/test-konzept-209.sh|DOCS/specs/features/konzept-209-app-nach-umbau.md) ;;
      DOCS/context/*|DOCS/specs/*|DOCS/briefings/*|DOCS/artifacts/*|.claude/*) ;;
      *) fail "AC-15 Datei außerhalb des Scopes geändert: $f" ;;
    esac
  done <<EOF
$changed
EOF
  ok "AC-15 nur Dateien aus dem Scope, kein Code (Vergleich mit $BASE)"
}

# AC-16
ac_16() {
  need_file "$SPEC" AC-16
  need_file "$ADR2" AC-16
  # Marker aus Teilstücken, damit weder dieses Skript noch die Spec sie enthält
  local m1="TO""DO" m2="T""BD" m3="FIX""ME" m4="X""XX" pat file
  pat="(^|[^A-Za-z])($m1|$m2|$m3|$m4)([^A-Za-z]|\$)"
  for file in "$SPEC" "$ADR2"; do
    grep -qiE "$pat" "$file" && fail "AC-16 Platzhalter-Marker in $(rel "$file")"
    awk '/^```/ { if (open) { if (n > 30) bad = 1; open = 0 } else { open = 1; n = 0 } ; next }
         open { n++ } END { exit bad ? 1 : 0 }' "$file" \
      || fail "AC-16 Codeblock über 30 Zeilen in $(rel "$file")"
  done
  grep -qF "Von Claude lieferbar: nein (Konzeptrunde; die elf Schritte machen es je Schritt lieferbar)" "$SPEC" \
    || fail "AC-16 Spec: Zeile „Von Claude lieferbar: nein (Konzeptrunde; …)“ fehlt"
  grep -qE '^- \[( |x)\] Approved' "$SPEC" || fail "AC-16 Spec: Approval-Checkbox fehlt oder ungültig"
  ok "AC-16 keine Platzhalter, keine langen Codeblöcke, Lieferbar-Zeile, Approval"
}

# AC-17
ac_17() {
  [ -f "$ENTWURF" ] || fail "AC-17 Entwurfsseite fehlt: $(rel "$ENTWURF")"
  ok "AC-17 Entwurfsseite vorhanden"
}

# ---- Ablauf ----
if [ -n "$ONLY" ]; then
  LIST="${ONLY#AC-}"
elif [ "$STATIC_ONLY" = "1" ]; then
  LIST="1 2 3 4 5 6 7 8 15 16 17"
else
  LIST="1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17"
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
