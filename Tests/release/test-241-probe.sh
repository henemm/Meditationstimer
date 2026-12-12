#!/usr/bin/env bash
# Prüfskript für #241 (S14 Probe im echten Betrieb): Auftragsliste, Protokollvorlage, Plan des Gerätelaufs, Prüfskript.
# Spec: DOCS/specs/features/feature-241-probe-im-betrieb.md, AC-1, AC-2 (statisch), AC-3/AC-5 (Plan), AC-6, AC-7, Test Plan.
# Muster: Tests/release/test-wirkungstabelle.sh. Kein Netz, kein xcodebuild, kein Simulator.
#
# Aufruf:
#   Tests/release/test-241-probe.sh               Selbsttest UND echte Prüfung (Standard)
#   Tests/release/test-241-probe.sh --selbsttest  nur Selbsttest des Listenprüfers
#   Tests/release/test-241-probe.sh --nur-liste   nur die Auftragsliste (Vorprüfung in Scripts/probe-auftraege.sh)
#   PROBE_LISTE=<pfad> Tests/release/test-241-probe.sh   prüft statt DOCS/probe/auftragsliste.md die genannte Datei
#
# ---------------------------------------------------------------------------------------------------------------------
# FORMAT, das die Implementierung erfüllen muss
# ---------------------------------------------------------------------------------------------------------------------
# 1) DOCS/probe/auftragsliste.md (AC-1, AC-7)
#    Eine Markdown-Tabelle mit genau dieser Kopfzeile (Reihenfolge fest, Groß/Klein egal, Leerraum egal):
#      | Nr | Satz | Lieferart | Erwartete Wirkung | Quellpaar |
#    gefolgt von der Trennzeile (|---|---|...). Jede weitere Tabellenzeile ist ein Satz:
#      Nr               fortlaufende Zahl (1, 2, ...), eindeutig.
#      Satz             Alltagssprache des PO, nicht leer.
#      Lieferart        genau EIN Schlüssel in Backticks, z. B. `meditation-satz`; nur Schlüssel aus PFLICHT (unten).
#      Erwartete Wirkung  was in der App passiert (bei budget-ablehnung: die erwartete Ablehnung), nicht leer.
#      Quellpaar        ein oder mehrere Pfade in Backticks, relativ zum Repo, jeweils unter
#                       Contracts/deliveries/vertrag/ oder Contracts/deliveries/valid/, Endung .json.
#                       Ein „Paar“ ist im Vertrag EINE Datei (Beschreibung, input = Werkzeugaufruf, delivery = Lieferung,
#                       ggf. variants); darum nennt ein Eintrag die volle Datei, keinen Stamm. Mehrere Dateien
#                       (z. B. -a/-b-Paare aus valid/) mit Komma trennen. Jede genannte Datei muss existieren.
#    Pflichtschlüssel (jeder mindestens einmal):
#      meditation-satz          Meditation mit Leitsätzen/gesprochenem Satz (breath_create, Abschnitte ohne Atemtakt)
#      meditation-atem          Meditation mit Atemtakt (breath_create, Atemabschnitte)
#      workout-eigene-uebung    Workout mit eigener Übung (exercise_define + program_create)
#      karte-scale              Karte mit Antwortart scale (Skala 1 bis 5)
#      karte-note               Karte mit Antwortart note (Notiz)
#      karte-auto               Karte mit Antwortart auto (füllt sich selbst, mit goal und rhythm)
#                               (lieferbare Antwortarten laut DOCS/vertrag/lieferformat.md: scale, note, auto;
#                                check, count, levels als answer.type lehnt der Dienst ab und sind darum keine Pflicht)
#      stufenplan               Challenge mit Stufen (challenge_create)
#      wochenrhythmus           Karte mit rhythm unit week (N-mal pro Woche)
#      erinnerung-meditation    Erinnerung mit Ziel Meditation
#      erinnerung-workout       Erinnerung mit Ziel Workout
#      erinnerung-gewohnheit    Erinnerung mit Ziel Karte/Gewohnheit
#      aendern                  item_update an bestehender Kennung
#      zuruecknehmen            item_withdraw
#      budget-ablehnung         siebte Claude-Erinnerung, erwartete Ablehnung (Budget 6)
#
# 2) DOCS/probe/protokoll-vorlage.md (AC-6)
#    Je Feld eine Zeile, die mit „- <Feld>:“ oder „- **<Feld>:**“ beginnt. Felder (genau diese Namen):
#      Satz, Gebauter Aufruf, Ergebnis, Zeitpunkt, Wirkung, Beleg, Befund
#    Die Zeitpunkt-Zeile nennt „Ortszeit“ und „Zone“.
#
# 3) DOCS/probe/geraetelauf.md (AC-3, AC-4, AC-5, AC-8)
#    Überschriften der Ebene 2, Zeilenanfang genau so (dahinter darf Text folgen):
#      ## Eingangsprüfung
#      ## Vorabliste
#      ## Schritte
#      ## Zusatzprüfungen
#      ## Rücknahme
#      ## Vergleich overview
#
# 4) Scripts/probe-auftraege.sh (AC-2, statisch)
#    Existiert und ist ausführbar. Die Sperrpfade stehen wörtlich in den Befehlen (keine Variable):
#      eine Zeile mit „mkdir“ und „/tmp/heavy-build.lock“, eine mit „mkdir“ und „/tmp/loose-ends-testlauf.lock“,
#      eine mit „rmdir“ und „/tmp/heavy-build.lock“, eine mit „rmdir“ und „/tmp/loose-ends-testlauf.lock“.
#    Der Text „/test/tool“ kommt vor (Versand an den lokalen Prüfdienst).
#
# 5) Nachträge 1–6 (DOCS/specs/fast/feat-241-nachtraege.md, AC-1, AC-5, AC-6, AC-7)
#    AC-1  DOCS/probe/protokoll-lokal.md: erste Zeile nach dem Titel „- Stand: Code <SHA HEAD> …, server/ <SHA>, Fingerabdruck
#          <sha256>“; server/test/probe/auftraege.ts liest PROBE_STAND_CODE/PROBE_STAND_SERVER, Scripts/probe-auftraege.sh setzt sie
#          (mit „ungesicherte Änderungen“).
#    AC-5  DOCS/probe/geraetelauf.md: „## Handgriffe“ mit 1 bis 8 nummerierten Punkten, „Gesamtdauer“ in Minuten, Kriterien
#          „± 1 Minute“, „Abschnitt und Restzeit“, „Glocke am Anfang“ und „Schlussgong hörbar“; Schritt 1 unter „## Schritte“ ist
#          der Vergleich des Fingerabdrucks mit Abbruch bei Abweichung.
#    AC-6  Scripts/probe-vorbedingungen.sh: ausführbar, nimmt und löst beide Sperren, nur GET /health, Meldung „Apple-Konto in
#          Xcode fehlt“, keine Installation, kein -allowProvisioningUpdates; Plan mit „## Vorbedingungen“ (Archiv, Apple-Konto,
#          Dienst, Anmeldung) und „## Anmeldung an der Verbindung“.
#    AC-7  „bereits bestätigt“ fehlt in auftraege.ts; Rückfrage-Pfad (BESTAETIGUNG „Ja, so liefern.“, Zug „Rückfrage“);
#          Protokoll mit „- **Rückfrage:**“ je Satz und Kopfzeile „Nachfragen laut INSTRUCTIONS“; Vorlage mit Stand und Rückfrage.
# ---------------------------------------------------------------------------------------------------------------------
set -u
cd "$(dirname "$0")/../.." || exit 1
ROOT="$(pwd)"
FAILED=0

ok()   { echo "OK   $1"; }
fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }

# Prüft eine Auftragsliste. Gibt Meldungen aus, Exit 0 nur bei vollständiger, gültiger Liste.
check_liste() {
  python3 -I - "$1" "$ROOT" <<'PY'
import os, re, sys

liste, root = sys.argv[1], sys.argv[2]
PFLICHT = [
    "meditation-satz", "meditation-atem", "workout-eigene-uebung",
    "karte-scale", "karte-note", "karte-auto",
    "stufenplan", "wochenrhythmus",
    "erinnerung-meditation", "erinnerung-workout", "erinnerung-gewohnheit",
    "aendern", "zuruecknehmen", "budget-ablehnung",
]
ORTE = ("Contracts/deliveries/vertrag/", "Contracts/deliveries/valid/")
KOPF = ["nr", "satz", "lieferart", "erwartete wirkung", "quellpaar"]
probleme = []

if not os.path.isfile(liste):
    print(f"  Auftragsliste fehlt: {liste}")
    sys.exit(1)


def zellen(zeile):
    z = zeile.strip()
    if not (z.startswith("|") and z.endswith("|")):
        return None
    return [c.strip() for c in z[1:-1].split("|")]


zeilen = open(liste, encoding="utf8").read().splitlines()
start = None
for i, z in enumerate(zeilen):
    c = zellen(z)
    if c and [x.lower() for x in c] == KOPF:
        start = i
        break
if start is None:
    print("  Kopfzeile | Nr | Satz | Lieferart | Erwartete Wirkung | Quellpaar | fehlt")
    sys.exit(1)

saetze = []
for z in zeilen[start + 2:]:
    c = zellen(z)
    if c is None:
        break
    saetze.append(c)
if not saetze:
    probleme.append("Tabelle enthält keinen Satz")

gesehen, nummern = set(), set()
for c in saetze:
    if len(c) != 5:
        probleme.append(f"Zeile mit {len(c)} statt 5 Spalten: {' | '.join(c)}")
        continue
    nr, satz, art, wirkung, quelle = c
    if not re.fullmatch(r"\d+", nr) or nr in nummern:
        probleme.append(f"Nr ungültig oder doppelt: {nr!r}")
    nummern.add(nr)
    if not satz:
        probleme.append(f"Satz {nr}: Satz leer")
    if not wirkung:
        probleme.append(f"Satz {nr}: Erwartete Wirkung leer")
    m = re.fullmatch(r"`([a-z-]+)`", art)
    if not m or m.group(1) not in PFLICHT:
        probleme.append(f"Satz {nr}: Lieferart {art!r} ist kein bekannter Schlüssel")
    else:
        gesehen.add(m.group(1))
    pfade = re.findall(r"`([^`]+)`", quelle)
    if not pfade:
        probleme.append(f"Satz {nr}: kein Quellpaar genannt")
    for p in pfade:
        if not p.startswith(ORTE) or not p.endswith(".json"):
            probleme.append(f"Satz {nr}: Quellpaar {p} liegt nicht unter {ORTE[0]} oder {ORTE[1]}")
        elif not os.path.isfile(os.path.join(root, p)):
            probleme.append(f"Satz {nr}: Quellpaar {p} existiert nicht")

for k in PFLICHT:
    if k not in gesehen:
        probleme.append(f"Pflicht-Lieferart fehlt: {k}")

for p in probleme:
    print("  " + p)
print(f"  {len(saetze)} Sätze, {len(gesehen)} von {len(PFLICHT)} Pflicht-Lieferarten")
sys.exit(1 if probleme else 0)
PY
}

selbsttest() {
  local tmp
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/test-241.XXXXXX")" || { fail "Selbsttest: kein Temp-Verzeichnis"; return; }
  # Vollständige Liste aus vorhandenen Paaren (Gegenkontrolle: der Prüfer muss sie annehmen).
  local V="Contracts/deliveries/vertrag" W="Contracts/deliveries/valid"
  cat >"$tmp/voll.md" <<EOF
| Nr | Satz | Lieferart | Erwartete Wirkung | Quellpaar |
|---|---|---|---|---|
| 1 | Leitsatz für den Tag | \`meditation-satz\` | Meditation erscheint | \`$V/zusatz-s5-leitsatz-tag.json\` |
| 2 | Wim Hof in Runden | \`meditation-atem\` | Atemübung erscheint | \`$V/s2-wim-hof-runden.json\` |
| 3 | Programm mit eigener Übung | \`workout-eigene-uebung\` | Workout erscheint | \`$V/zusatz-s1-programm-eigene-uebung.json\` |
| 4 | Schlaf bewerten | \`karte-scale\` | Karte mit Skala | \`$V/s6-schlaf-check.json\` |
| 5 | Dankbarkeit notieren | \`karte-note\` | Karte mit Notiz | \`$V/zusatz-s6-dankbarkeit.json\` |
| 6 | Kraft dreimal die Woche | \`karte-auto\` | Karte füllt sich | \`$V/s9-kraft-dreimal-die-woche.json\` |
| 7 | Meditation einüben | \`stufenplan\` | Stufenplan erscheint | \`$V/s8-meditation-einueben.json\` |
| 8 | Dehnen zweimal die Woche | \`wochenrhythmus\` | Wochenstand | \`$V/zusatz-s9-dehnen-zweimal-die-woche.json\` |
| 9 | Erinnere an Zazen | \`erinnerung-meditation\` | Mitteilung | \`$V/s10-zazen-25-erinnerung.json\` |
| 10 | Erinnere an Kraft | \`erinnerung-workout\` | Mitteilung | \`$V/s10-kraft-zu-hause-erinnerung.json\` |
| 11 | Erinnere an Schlaf-Check | \`erinnerung-gewohnheit\` | Mitteilung | \`$V/s10-schlaf-check-erinnerung.json\` |
| 12 | Ändere die Uhrzeit | \`aendern\` | neue Uhrzeit | \`$W/reminder-wirkung-uhrzeit-a.json\`, \`$W/reminder-wirkung-uhrzeit-b.json\` |
| 13 | Nimm es zurück | \`zuruecknehmen\` | verschwindet | \`$W/package-with-withdrawal.json\` |
| 14 | Siebte Erinnerung | \`budget-ablehnung\` | erwartete Ablehnung | \`$W/reminder-six.json\` |
EOF
  if check_liste "$tmp/voll.md" >"$tmp/voll.out" 2>&1; then
    ok "Selbsttest: vollständige Liste wird angenommen"
  else
    fail "Selbsttest: vollständige Liste abgelehnt"; sed 's/^/     /' "$tmp/voll.out"
  fi
  # Eine Pflichtart fehlt (Zeile karte-note gestrichen).
  grep -v '`karte-note`' "$tmp/voll.md" >"$tmp/ohne-art.md"
  if check_liste "$tmp/ohne-art.md" >"$tmp/ohne-art.out" 2>&1; then
    fail "Selbsttest: fehlende Pflichtart karte-note nicht bemerkt"
  elif grep -q 'Pflicht-Lieferart fehlt: karte-note' "$tmp/ohne-art.out"; then
    ok "Selbsttest: fehlende Pflichtart wird abgelehnt (karte-note genannt)"
  else
    fail "Selbsttest: fehlende Pflichtart abgelehnt, aber ohne Namen"
  fi
  # Quellpaar verweist ins Leere.
  sed 's#s2-wim-hof-runden.json#gibt-es-nicht-241.json#' "$tmp/voll.md" >"$tmp/leeres-paar.md"
  if check_liste "$tmp/leeres-paar.md" >"$tmp/leeres-paar.out" 2>&1; then
    fail "Selbsttest: nicht existierendes Quellpaar nicht bemerkt"
  elif grep -q 'gibt-es-nicht-241.json existiert nicht' "$tmp/leeres-paar.out"; then
    ok "Selbsttest: nicht existierendes Quellpaar wird abgelehnt"
  else
    fail "Selbsttest: nicht existierendes Quellpaar abgelehnt, aber ohne Pfad"
  fi
  # Keine Liste.
  if check_liste "$tmp/fehlt.md" >/dev/null 2>&1; then
    fail "Selbsttest: fehlende Liste nicht bemerkt"
  else
    ok "Selbsttest: fehlende Liste wird abgelehnt"
  fi
  rm -rf "$tmp"
}

echte_pruefung() {
  local liste="${PROBE_LISTE:-DOCS/probe/auftragsliste.md}"
  local out
  # AC-1, AC-7
  if out="$(check_liste "$liste" 2>&1)"; then
    ok "Auftragsliste $liste vollständig, alle Quellpaare vorhanden"
    echo "$out"
  else
    fail "Auftragsliste $liste"
    echo "$out"
  fi

  # AC-6
  local vorlage="DOCS/probe/protokoll-vorlage.md" feld
  if [ ! -f "$vorlage" ]; then
    fail "Protokollvorlage $vorlage fehlt"
  else
    for feld in "Satz" "Gebauter Aufruf" "Ergebnis" "Zeitpunkt" "Wirkung" "Beleg" "Befund"; do
      if grep -Eq "^- (\*\*)?${feld}:" "$vorlage"; then
        ok "Protokollvorlage: Feld $feld"
      else
        fail "Protokollvorlage: Feld $feld fehlt"
      fi
    done
    if grep -E "^- (\*\*)?Zeitpunkt:" "$vorlage" | grep -q "Ortszeit" \
       && grep -E "^- (\*\*)?Zeitpunkt:" "$vorlage" | grep -q "Zone"; then
      ok "Protokollvorlage: Zeitpunkt in Ortszeit mit Zone"
    else
      fail "Protokollvorlage: Zeitpunkt nennt nicht Ortszeit und Zone"
    fi
  fi

  # AC-3/AC-5 Plan
  local plan="DOCS/probe/geraetelauf.md" kopf
  if [ ! -f "$plan" ]; then
    fail "Plan des Gerätelaufs $plan fehlt"
  else
    for kopf in "Eingangsprüfung" "Vorabliste" "Schritte" "Zusatzprüfungen" "Rücknahme" "Vergleich overview"; do
      if grep -q "^## ${kopf}" "$plan"; then
        ok "Gerätelauf: Abschnitt ## $kopf"
      else
        fail "Gerätelauf: Abschnitt ## $kopf fehlt"
      fi
    done
  fi

  # AC-2 statisch
  local skript="Scripts/probe-auftraege.sh" lock befehl
  if [ ! -f "$skript" ]; then
    fail "Prüfskript $skript fehlt"
  else
    if [ -x "$skript" ]; then ok "Prüfskript ausführbar"; else fail "Prüfskript nicht ausführbar"; fi
    for lock in /tmp/heavy-build.lock /tmp/loose-ends-testlauf.lock; do
      for befehl in mkdir rmdir; do
        if grep "$befehl" "$skript" | grep -qF "$lock"; then
          ok "Prüfskript: $befehl $lock"
        else
          fail "Prüfskript: $befehl $lock fehlt"
        fi
      done
    done
    if grep -qF "/test/tool" "$skript"; then
      ok "Prüfskript: Versand per /test/tool"
    else
      fail "Prüfskript: Aufruf /test/tool fehlt"
    fi
  fi
}

# Nur die Auftragsliste (für die Vorprüfung in Scripts/probe-auftraege.sh; Protokoll und Plan entstehen erst im Lauf).
nur_liste() {
  local liste="${PROBE_LISTE:-DOCS/probe/auftragsliste.md}" out
  if out="$(check_liste "$liste" 2>&1)"; then ok "Auftragsliste $liste vollständig"; else fail "Auftragsliste $liste"; fi
  echo "$out"
}

# Text eines Abschnitts „## <Titel>…“ bis zum nächsten „## “.
abschnitt() { awk -v k="## $1" 'index($0, k) == 1 { f = 1; next } /^## / { f = 0 } f' "$2"; }
# Prüft, ob ein fester Text (grep -F) in einer Datei bzw. Eingabe vorkommt.
hat() { if grep -qF -- "$2" "$3"; then ok "$1"; else fail "$1"; fi; }
hat_nicht() { if grep -qF -- "$2" "$3"; then fail "$1"; else ok "$1"; fi; }

nachtrag_stand() {
  local protokoll="DOCS/probe/protokoll-lokal.md" zeile
  zeile="$(grep -v '^#' "$protokoll" 2>/dev/null | grep -v '^[[:space:]]*$' | head -n 1)"
  if printf '%s\n' "$zeile" | grep -Eq '^- Stand: Code [0-9a-f]{40}( \(ungesicherte Änderungen\))?, server/ [0-9a-f]{40}( \(ungesicherte Änderungen\))?, Fingerabdruck [0-9a-f]{64}$'; then
    ok "AC-1: Protokoll beginnt mit der Stand-Zeile (Code, server/, Fingerabdruck)"
  else
    fail "AC-1: Protokoll beginnt nicht mit der Stand-Zeile: ${zeile:-leer}"
  fi
  hat "AC-1: auftraege.ts liest PROBE_STAND_CODE" "PROBE_STAND_CODE" server/test/probe/auftraege.ts
  hat "AC-1: auftraege.ts liest PROBE_STAND_SERVER" "PROBE_STAND_SERVER" server/test/probe/auftraege.ts
  hat "AC-1: auftraege.ts rechnet den Fingerabdruck" "fingerabdruck(" server/test/probe/auftraege.ts
  hat "AC-1: probe-auftraege.sh übergibt den Stand" "PROBE_STAND_SERVER=" Scripts/probe-auftraege.sh
  hat "AC-1: probe-auftraege.sh vermerkt ungesicherte Änderungen" "ungesicherte Änderungen" Scripts/probe-auftraege.sh
  hat "AC-1: Code-Stand von server/ per git log" "git log -1 --format=%H -- server/" Scripts/probe-auftraege.sh
}

nachtrag_plan() {
  local plan="DOCS/probe/geraetelauf.md" griffe n erster
  griffe="$(abschnitt Handgriffe "$plan")"
  n="$(printf '%s\n' "$griffe" | grep -cE '^[0-9]+\. ')"
  if [ "$n" -ge 1 ] && [ "$n" -le 8 ]; then ok "AC-5: Handgriffe als nummerierte Liste ($n, höchstens 8)"; else fail "AC-5: Handgriffe: $n nummerierte Punkte (erwartet 1 bis 8)"; fi
  if printf '%s\n' "$griffe" | grep -Eq 'Gesamtdauer[^0-9]*[0-9]+ Minuten'; then ok "AC-5: Gesamtdauer in Minuten"; else fail "AC-5: Gesamtdauer in Minuten fehlt"; fi
  for k in "± 1 Minute" "Abschnitt und Restzeit" "Glocke am Anfang" "Schlussgong hörbar"; do
    if abschnitt Kriterien "$plan" | grep -qF -- "$k"; then ok "AC-5: Kriterium „${k}“"; else fail "AC-5: Kriterium „${k}“ fehlt unter ## Kriterien"; fi
  done
  erster="$(abschnitt Schritte "$plan" | grep -E '^[0-9]+\. ' | head -n 1)"
  if printf '%s\n' "$erster" | grep -q '^1\. ' && printf '%s\n' "$erster" | grep -q 'Fingerabdruck' && printf '%s\n' "$erster" | grep -q 'Abbruch'; then
    ok "AC-5: erster Schritt vergleicht den Fingerabdruck, Abbruch bei Abweichung"
  else
    fail "AC-5: erster Schritt ist nicht der Fingerabdruck-Vergleich: ${erster:-leer}"
  fi
}

nachtrag_vorbedingungen() {
  local s="Scripts/probe-vorbedingungen.sh" plan="DOCS/probe/geraetelauf.md" lock befehl k
  if [ ! -f "$s" ]; then fail "AC-6: $s fehlt"; return; fi
  if [ -x "$s" ]; then ok "AC-6: $s ausführbar"; else fail "AC-6: $s nicht ausführbar"; fi
  for lock in /tmp/heavy-build.lock /tmp/loose-ends-testlauf.lock; do
    for befehl in mkdir rmdir; do
      if grep "$befehl" "$s" | grep -qF "$lock"; then ok "AC-6: $befehl $lock"; else fail "AC-6: $befehl $lock fehlt"; fi
    done
  done
  hat "AC-6: Dienst nur per GET /health" "/health" "$s"
  hat "AC-6: Meldung „Apple-Konto in Xcode fehlt“" "Apple-Konto in Xcode fehlt" "$s"
  hat "AC-6: Archiv per xcodebuild archive" "archive" "$s"
  hat "AC-6: wartet auf laufende xcodebuild (genau der Prozessname)" "pgrep -x xcodebuild" "$s"
  hat_nicht "AC-6: kein pgrep -f xcodebuild (träfe fremde Befehlszeilen)" "pgrep -f xcodebuild" "$s"
  hat "AC-6: Stand mit Vermerk „ungesicherte Änderungen“" "ungesicherte Änderungen" "$s"
  # Nur Befehle zählen, nicht Kommentare (der Kopf erklärt, warum die Option fehlt).
  grep -v '^[[:space:]]*#' "$s" >"${TMPDIR:-/tmp}/test-241-befehle.$$"
  hat_nicht "AC-6: kein -allowProvisioningUpdates (nichts gegen Hennings Konto)" "allowProvisioningUpdates" "${TMPDIR:-/tmp}/test-241-befehle.$$"
  hat_nicht "AC-6: keine Installation auf Geräten (devicectl)" "devicectl" "${TMPDIR:-/tmp}/test-241-befehle.$$"
  hat_nicht "AC-6: am Betrieb nur GET (kein POST/PUT/DELETE)" "-X " "${TMPDIR:-/tmp}/test-241-befehle.$$"
  rm -f "${TMPDIR:-/tmp}/test-241-befehle.$$"
  if grep -q '^## Anmeldung an der Verbindung' "$plan"; then ok "AC-6: Plan beschreibt die Anmeldung"; else fail "AC-6: ## Anmeldung an der Verbindung fehlt"; fi
  if grep -q '^## Vorbedingungen' "$plan"; then ok "AC-6: Abschnitt ## Vorbedingungen"; else fail "AC-6: Abschnitt ## Vorbedingungen fehlt"; fi
  for k in "Apple-Konto" "Archiv" "Dienst" "Anmeldung"; do
    if abschnitt Vorbedingungen "$plan" | grep -q "^- \*\*$k"; then ok "AC-6: Vorbedingung $k mit Ergebnis"; else fail "AC-6: Vorbedingung $k fehlt"; fi
  done
}

nachtrag_rueckfrage() {
  local a="server/test/probe/auftraege.ts" i="server/test/probe/inhalt.ts" p="DOCS/probe/protokoll-lokal.md" saetze fragen
  hat_nicht "AC-7: Aufforderung ohne „bereits bestätigt“" "bereits bestätigt" "$a"
  hat "AC-7: Rückfrage-Pfad in inhalt.ts" '"rueckfrage"' "$i"
  hat "AC-7: Bestätigung „Ja, so liefern.“" 'BESTAETIGUNG = "Ja, so liefern."' "$i"
  hat "AC-7: auftraege.ts antwortet mit der Bestätigung" "BESTAETIGUNG" "$a"
  hat "AC-7: auftraege.ts zählt den Zug „Rückfrage“" "Rückfrage" "$a"
  hat "AC-7: Protokollkopf nennt Nachfragen laut INSTRUCTIONS" "- Nachfragen laut INSTRUCTIONS:" "$p"
  saetze="$(grep -c '^### Satz ' "$p")"
  fragen="$(grep -c '^- \*\*Rückfrage:\*\* ' "$p")"
  if [ "$saetze" -ge 1 ] && [ "$saetze" -eq "$fragen" ]; then ok "AC-7: Rückfrage-Vermerk je Satz ($fragen von $saetze)"; else fail "AC-7: Rückfrage-Vermerk je Satz ($fragen von $saetze)"; fi
  for k in "- Stand:" "- **Rückfrage:**"; do hat "AC-1/AC-7: Vorlage nennt „${k}“" "$k" DOCS/probe/protokoll-vorlage.md; done
}

nachtraege() {
  nachtrag_stand
  nachtrag_plan
  nachtrag_vorbedingungen
  nachtrag_rueckfrage
}

case "${1:-}" in
  --selbsttest) selbsttest ;;
  --nur-liste) nur_liste ;;
  "") selbsttest; echte_pruefung; nachtraege ;;
  *) echo "Unbekannte Option: $1 (erlaubt: --selbsttest, --nur-liste)"; exit 2 ;;
esac

if [ "$FAILED" -eq 0 ]; then
  echo "ALLE PRÜFUNGEN BESTANDEN"
  exit 0
fi
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
