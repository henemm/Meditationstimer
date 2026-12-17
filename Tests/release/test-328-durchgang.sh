#!/usr/bin/env bash
# Prüfskript für #328 (Durchgang am iPhone vorbereiten): Anleitung, Auftragsliste, Skripte, kein App-Code geändert.
# Spec: DOCS/specs/fast/docs-328-geraetelauf.md, AC-1 bis AC-3 und AC-8; Festlegungen: DOCS/context/docs-328-geraetelauf.md.
# Muster: Tests/release/test-241-probe.sh. Kein Netz, kein xcodebuild, kein Simulator, kein claude-Aufruf.
#
# Aufruf:
#   Tests/release/test-328-durchgang.sh               Selbsttest UND echte Prüfung (Standard)
#   Tests/release/test-328-durchgang.sh --selbsttest  nur Selbsttest (der Prüfer erkennt verfälschte Anleitungen)
#
# FORMAT, das die Umsetzung erfüllen muss
# 1) DOCS/probe/auftragsliste.md: „## Sätze des Durchgangs (#328)“ mit Tabelle | Art | Satz |, sieben Arten in fester Reihenfolge.
#    Den Wortlaut selbst hält server/test/modellprobe.test.ts fest, hier zählt die Gleichheit mit der Anleitung.
# 2) DOCS/probe/geraetelauf.md
#    AC-1  In „## Schritte“ sind die Blockzitate (> …, auch eingerückt) genau die sechs Liefersätze, in „## Rücknahme“ genau der
#          Satz der Rücknahme; je Satz eine Zeile, wortgleich mit der Auftragsliste. „## Rücknahme“ kommt nach „## Schritte“.
#    AC-2  Die Schritte („1. …“ am Zeilenanfang) sind fortlaufend nummeriert. Je ein Schritt trägt das fette Stichwort
#          (**Fingerabdruck…, **Fassung öffnen… usw.), in fester Reihenfolge: Fingerabdruck (Schritt 1), Fassung öffnen, Stand vorher
#          (nennt „höchstens 10 Minuten“), die sechs Sätze, Mitteilung abwarten, Meditation abspielen, Workout abspielen, Einträge,
#          Verlauf lesen.
#    AC-3  „jetzt ist ein Test möglich“ steht vor Schritt 1. Zwischen „Stand vorher“ bzw. dem vorigen Satz und jedem Liefersatz steht
#          „Bestätigung“ oder „bestätigt“. „### Vorbedingungen des Durchgangs (#328)“ in „## Vorbedingungen“ hat die Zeilen
#          „- **Testfassung 3.2.1 (6):**“, „- **Dienst erreichbar:**“, „- **Verbindung in claude.ai:**“ je genau einmal; jede
#          Vorbedingung dort trägt genau eines von „→ erledigt“ und „→ offen“.
# 3) Scripts/modellprobe.sh kennt durchgang und durchgang-app, soll_tests in Scripts/kettenprobe.sh kennt DurchgangUITests (1).
# 4) Kein App-Code, kein server/src/, kein Contracts/ gegenüber origin/main geändert (Liste STAND_PFADE aus test-241-probe.sh). Das
#    gilt nur für die Arbeit an #328: Ist dieses Skript schon auf origin/main, entfällt die Prüfung mit Hinweis, sonst wäre jede
#    spätere Änderung an der App rot. Ohne origin/main (flacher Abruf) ebenfalls nur Hinweis.
set -u
cd "$(dirname "$0")/../.." || exit 1
FAILED=0
LISTE="DOCS/probe/auftragsliste.md"
PLAN="DOCS/probe/geraetelauf.md"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-328.XXXXXX")" || exit 1
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "OK   $1"; }
fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }

# check_durchgang <auftragsliste> <anleitung>: je Befund eine Zeile „AC-n: …“; Exit 0 nur ohne Befund.
check_durchgang() {
  python3 -I - "$1" "$2" <<'PY'
import re, sys

ARTEN = ["meditation", "workout", "zaehler", "skala", "stufenplan", "erinnerung", "ruecknahme"]
VORHER = ["Fingerabdruck", "Fassung öffnen", "Stand vorher"]
NACHHER = ["Mitteilung abwarten", "Meditation abspielen", "Workout abspielen", "Einträge", "Verlauf lesen"]
VORBEDINGUNGEN = ["Testfassung 3.2.1 (6)", "Dienst erreichbar", "Verbindung in claude.ai"]
befunde = []

def zeilen_von(pfad):
    try:
        with open(pfad, encoding="utf-8") as f:
            return f.read().split("\n")
    except OSError:
        befunde.append(f"AC-1: {pfad} fehlt")
        return []

def abschnitt(zeilen, kopf):
    """(Nummer, Text) der Zeilen unter der Überschrift, bis zur nächsten gleicher oder höherer Ebene; None, wenn sie fehlt."""
    ebene = len(kopf) - len(kopf.lstrip("#"))
    start = next((i for i, z in enumerate(zeilen) if z.rstrip() == kopf), None)
    if start is None:
        return None
    ende = next((i for i in range(start + 1, len(zeilen)) if re.match(r"#{1,%d} " % ebene, zeilen[i])), len(zeilen))
    return [(i, zeilen[i]) for i in range(start + 1, ende)]

def zitate(teil):
    return [(i, z.strip()[2:].strip()) for i, z in teil if z.strip().startswith("> ")]

liste, plan = zeilen_von(sys.argv[1]), zeilen_von(sys.argv[2])

# Auftragsliste
teil = abschnitt(liste, "## Sätze des Durchgangs (#328)")
saetze = {}
if teil is None:
    befunde.append("AC-1: Abschnitt „## Sätze des Durchgangs (#328)“ fehlt in der Auftragsliste")
else:
    paare = [m.groups() for _, z in teil if (m := re.match(r"\| `([^`|]+)` \| ([^|]+) \|$", z.strip()))]
    if [a for a, _ in paare] != ARTEN:
        befunde.append(f"AC-1: Arten der Auftragsliste: {[a for a, _ in paare]}, erwartet {ARTEN}")
    saetze = {a: s.strip() for a, s in paare}

schritte = abschnitt(plan, "## Schritte")
ruecknahme = abschnitt(plan, "## Rücknahme")
if schritte is None:
    befunde.append("AC-2: Abschnitt „## Schritte“ fehlt")
if ruecknahme is None:
    befunde.append("AC-1: Abschnitt „## Rücknahme“ fehlt")

# AC-1: Wortgleichheit und Reihenfolge der Sätze
stellen = []
if schritte is not None and ruecknahme is not None:
    if schritte and ruecknahme and ruecknahme[0][0] < schritte[0][0]:
        befunde.append("AC-1: „## Rücknahme“ steht vor „## Schritte“")
    for name, teil, arten in (("Schritte", schritte, ARTEN[:-1]), ("Rücknahme", ruecknahme, ARTEN[-1:])):
        da = zitate(teil)
        for art in arten:
            n = sum(1 for _, s in da if art in saetze and s == saetze[art])
            if n != 1:
                befunde.append(f"AC-1: Satz `{art}` steht {n}-mal wortgleich in „## {name}“, erwartet genau einmal")
        erwartet = [saetze.get(a) for a in arten]
        for _, s in da:
            if s not in erwartet:
                befunde.append(f"AC-1: Blockzitat in „## {name}“ weicht von der Auftragsliste ab: {s[:80]}")
        if sorted(s for _, s in da) == sorted(e or "" for e in erwartet):
            if [s for _, s in da] != erwartet:
                befunde.append(f"AC-2: Sätze in „## {name}“ nicht in der Reihenfolge der Auftragsliste")
            elif name == "Schritte":
                stellen = [i for i, _ in da]

# AC-2: Schritte, Stichworte, Reihenfolge
if schritte is not None:
    koepfe = [(i, int(m.group(1))) for i, z in schritte if (m := re.match(r"(\d+)\. ", z))]
    if not koepfe or [n for _, n in koepfe] != list(range(1, len(koepfe) + 1)):
        befunde.append(f"AC-2: Schritte nicht fortlaufend ab 1 nummeriert: {[n for _, n in koepfe]}")
    ende = schritte[-1][0] + 1 if schritte else 0
    bloecke = [(von, (koepfe[k + 1][0] if k + 1 < len(koepfe) else ende)) for k, (von, _) in enumerate(koepfe)]
    wo = {}
    for wort in VORHER + NACHHER:
        treffer = [b for b in bloecke if re.search(r"\*\*" + re.escape(wort) + r"(?!\w)", "\n".join(plan[b[0]:b[1]]))]
        if len(treffer) == 1:
            wo[wort] = treffer[0]
        else:
            befunde.append(f"AC-2: Stichwort **{wort}** in {len(treffer)} Schritten, erwartet genau einer")
    if "Fingerabdruck" in wo and wo["Fingerabdruck"] != bloecke[0]:
        befunde.append("AC-2: **Fingerabdruck** ist nicht Schritt 1")
    folge = [w for w in VORHER + NACHHER if w in wo]
    for a, b in zip(folge, folge[1:]):
        if wo[a][0] >= wo[b][0]:
            befunde.append(f"AC-2: **{a}** kommt nicht vor **{b}**")
    if "Stand vorher" in wo and "höchstens 10 Minuten" not in "\n".join(plan[slice(*wo["Stand vorher"])]):
        befunde.append("AC-2: **Stand vorher** nennt nicht „höchstens 10 Minuten“")
    if stellen and "Stand vorher" in wo and stellen[0] <= wo["Stand vorher"][0]:
        befunde.append("AC-2: der erste Satz kommt nicht nach **Stand vorher**")
    if stellen and "Mitteilung abwarten" in wo and stellen[-1] >= wo["Mitteilung abwarten"][0]:
        befunde.append("AC-2: der letzte Liefersatz kommt nicht vor **Mitteilung abwarten**")

    # AC-3: Hennings Wort und seine Bestätigungen
    erster = koepfe[0][0] if koepfe else ende
    if "jetzt ist ein Test möglich" not in "\n".join(plan[:erster]):
        befunde.append("AC-3: „jetzt ist ein Test möglich“ steht nicht vor Schritt 1")
    if stellen:
        von = wo["Stand vorher"][0] if "Stand vorher" in wo else schritte[0][0]
        for art, stelle in zip(ARTEN, stellen):
            if not re.search(r"[Bb]estätig", "\n".join(plan[von:stelle])):
                befunde.append(f"AC-3: vor dem Satz `{art}` fehlt Hennings Bestätigung")
            von = stelle + 1

# AC-3: Vorbedingungen
aussen = abschnitt(plan, "## Vorbedingungen")
kopf = "### Vorbedingungen des Durchgangs (#328)"
innen = None if aussen is None or not any(z.rstrip() == kopf for _, z in aussen) else abschnitt(plan, kopf)
if innen is None:
    befunde.append(f"AC-3: „{kopf}“ fehlt unter „## Vorbedingungen“")
else:
    punkte = []
    for _, z in innen:
        if z.startswith("- **"):
            punkte.append(z)
        elif punkte and z.startswith("  "):
            punkte[-1] += " " + z.strip()
    for name in VORBEDINGUNGEN:
        n = sum(1 for p in punkte if p.startswith(f"- **{name}:**"))
        if n != 1:
            befunde.append(f"AC-3: Vorbedingung „{name}“ {n}-mal, erwartet genau einmal")
    for p in punkte:
        if len(re.findall(r"→ (?:erledigt|offen)\b", p)) != 1:
            befunde.append(f"AC-3: Vorbedingung ohne eindeutiges „→ erledigt“ oder „→ offen“: {p[:70]}")

print("\n".join(befunde))
sys.exit(1 if befunde else 0)
PY
}

# Schreibt eine gültige Auftragsliste und Anleitung mit erfundenen Sätzen nach $TMP.
muster() {
  local art
  {
    printf '# Liste\n\n## Sätze des Durchgangs (#328)\n\n| Art | Satz |\n|---|---|\n'
    for art in meditation workout zaehler skala stufenplan erinnerung ruecknahme; do printf '| `%s` | Satz für %s. |\n' "$art" "$art"; done
    printf '\n## Danach\n'
  } >"$TMP/liste.md"
  {
    printf '# Plan\n\nNur auf Hennings Wort „jetzt ist ein Test möglich“.\n\n## Vorbedingungen\n\n- **Archiv:** gebaut\n\n'
    printf '### Vorbedingungen des Durchgangs (#328)\n\n- **Testfassung 3.2.1 (6):** hochgeladen → erledigt\n'
    printf -- '- **Dienst erreichbar:** Status 200 → erledigt\n- **Verbindung in claude.ai:** ungeprüft → offen\n\n## Schritte\n\n'
    printf '1. **Fingerabdruck:** vergleichen.\n2. **Fassung öffnen:** in TestFlight.\n3. **Stand vorher:** lesen, höchstens 10 Minuten alt.\n'
    printf '4. Die Sätze:\n'
    for art in meditation workout zaehler skala stufenplan erinnerung; do printf '   - Nach Hennings Bestätigung:\n     > Satz für %s.\n' "$art"; done
    printf '5. **Mitteilung abwarten:** antippen.\n6. **Meditation abspielen:** bis zum Ende.\n7. **Workout abspielen:** bis zum Ende.\n'
    printf '8. **Einträge:** je einer.\n9. **Verlauf lesen:** alles da.\n\n## Rücknahme\n\n> Satz für ruecknahme.\n'
  } >"$TMP/plan.md"
}

# verfaelscht <was> <erwarteter Befund> <python-Ausdruck über t> [liste]: ändert eine Kopie, der Prüfer muss genau das melden.
verfaelscht() {
  local ziel="${4:-plan}" l="$TMP/liste.md" p="$TMP/plan.md" out
  if ! python3 -I - "$TMP/$ziel.md" "$TMP/falsch.md" "$3" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
neu = eval(sys.argv[3], {"t": t})
open(sys.argv[2], "w", encoding="utf-8").write(neu)
sys.exit(1 if neu == t else 0)
PY
  then fail "Selbsttest: $1: Verfälschung greift nicht"; return; fi
  if [ "$ziel" = plan ]; then p="$TMP/falsch.md"; else l="$TMP/falsch.md"; fi
  if out="$(check_durchgang "$l" "$p" 2>&1)"; then fail "Selbsttest: $1 fällt nicht auf"
  elif printf '%s\n' "$out" | grep -qF -- "$2"; then ok "Selbsttest: $1 fällt auf"
  else fail "Selbsttest: $1: anderer Befund: $out"; fi
}

selbsttest() {
  local out
  muster
  if out="$(check_durchgang "$TMP/liste.md" "$TMP/plan.md" 2>&1)"; then ok "Selbsttest: gültige Anleitung besteht"; else fail "Selbsttest: gültige Anleitung: $out"; fi
  verfaelscht "abweichender Satz" "Satz \`skala\` steht 0-mal" 't.replace("> Satz für skala.", "> Satz für Skala.")'
  verfaelscht "abweichender Satz in der Auftragsliste" "Satz \`zaehler\` steht 0-mal" 't.replace("Satz für zaehler.", "Satz für zähler.")' liste
  verfaelscht "fehlender Satz" "Satz \`workout\` steht 0-mal" 't.replace("     > Satz für workout.\n", "")'
  verfaelscht "zusätzliches Blockzitat" "weicht von der Auftragsliste ab" 't.replace("5. **Mitteilung", "   > Noch etwas.\n5. **Mitteilung")'
  verfaelscht "fehlender Satz der Rücknahme" "Satz \`ruecknahme\` steht 0-mal" 't.replace("> Satz für ruecknahme.", "Paket zurücknehmen.")'
  verfaelscht "vertauschte Sätze" "nicht in der Reihenfolge" 't.replace("für skala", "für X").replace("für zaehler", "für skala").replace("für X", "für zaehler")'
  verfaelscht "Meditation vor der Mitteilung" "**Mitteilung abwarten** kommt nicht vor **Meditation abspielen**" 't.replace("**Mitteilung abwarten", "**X").replace("**Meditation abspielen", "**Mitteilung abwarten").replace("**X", "**Meditation abspielen")'
  verfaelscht "Stand vor dem Öffnen gelesen" "**Fassung öffnen** kommt nicht vor **Stand vorher**" 't.replace("**Fassung öffnen:** in TestFlight", "**X").replace("**Stand vorher:**", "**Fassung öffnen:**").replace("**X", "**Stand vorher:** höchstens 10 Minuten")'
  verfaelscht "Sätze nach der Mitteilung" "der letzte Liefersatz kommt nicht vor **Mitteilung abwarten**" 't.replace("4. Die Sätze:\n", "4. **Mitteilung abwarten:**\n").replace("5. **Mitteilung abwarten:**", "5. Danach:")'
  verfaelscht "Fingerabdruck nicht zuerst" "**Fingerabdruck** ist nicht Schritt 1" 't.replace("1. **Fingerabdruck:** vergleichen.\n2. ", "1. Bereitlegen.\n2. **Fingerabdruck:** vergleichen. ")'
  verfaelscht "Stand ohne Altersgrenze" "nennt nicht „höchstens 10 Minuten“" 't.replace(", höchstens 10 Minuten alt", "")'
  verfaelscht "fehlendes Stichwort" "Stichwort **Verlauf lesen** in 0 Schritten" 't.replace("**Verlauf lesen:**", "Verlauf:")'
  verfaelscht "fehlendes Wort von Henning" "steht nicht vor Schritt 1" 't.replace("„jetzt ist ein Test möglich“", "")'
  verfaelscht "fehlende Bestätigung" "vor dem Satz \`stufenplan\` fehlt" 't.replace("   - Nach Hennings Bestätigung:\n     > Satz für stufenplan", "   - Dann:\n     > Satz für stufenplan")'
  verfaelscht "Vorbedingung ohne erledigt/offen" "ohne eindeutiges „→ erledigt“ oder „→ offen“" 't.replace("ungeprüft → offen", "ungeprüft")'
  verfaelscht "Vorbedingung mit beidem" "ohne eindeutiges „→ erledigt“ oder „→ offen“" 't.replace("ungeprüft → offen", "→ erledigt oder → offen")'
  verfaelscht "fehlende Vorbedingung" "Vorbedingung „Dienst erreichbar“ 0-mal" 't.replace("- **Dienst erreichbar:** Status 200 → erledigt\n", "")'
  verfaelscht "fehlender Abschnitt der Vorbedingungen" "fehlt unter „## Vorbedingungen“" 't.replace("### Vorbedingungen des Durchgangs (#328)", "### Anderes")'
}

anleitung() {
  local out ac titel zeile
  out="$(check_durchgang "$LISTE" "$PLAN" 2>&1)" || [ -n "$out" ] || out="AC-1: der Prüfer endet ohne Befund mit Fehler"
  for ac in "AC-1|Sätze der Anleitung wortgleich mit der Auftragsliste" "AC-2|Reihenfolge der Schritte" "AC-3|Hennings Wort, Bestätigungen und Vorbedingungen"; do
    titel="${ac#*|}"; ac="${ac%%|*}"
    if printf '%s\n' "$out" | grep -q "^$ac: "; then
      while IFS= read -r zeile; do fail "$zeile"; done < <(printf '%s\n' "$out" | grep "^$ac: ")
    else ok "$ac: $titel"; fi
  done
  # Etwas anderes als Befunde (etwa ein Absturz des Prüfers) ist immer rot.
  if printf '%s\n' "$out" | grep -v '^AC-[123]: ' | grep -q .; then fail "Prüfer der Anleitung: $(printf '%s\n' "$out" | grep -v '^AC-[123]: ' | tail -n 1)"; fi
}

# modus_meldung <modus>: Ausgabe von modellprobe.sh, wenn nur dirname im PATH liegt. Ein bekannter Modus endet an der Prüfung auf
# claude, ein unbekannter am Aufruf-Hinweis; gestartet wird in keinem Fall etwas.
modus_meldung() { PATH="$TMP/bin" "$BASH" Scripts/modellprobe.sh "$1" 2>&1; }

skripte() {
  local modus soll
  mkdir -p "$TMP/bin" && ln -s "$(command -v dirname)" "$TMP/bin/dirname"
  for modus in durchgang durchgang-app; do
    if modus_meldung "$modus" | grep -qF "claude (Claude Code) nicht gefunden"; then ok "AC-8: modellprobe.sh kennt den Modus $modus"; else fail "AC-8: modellprobe.sh kennt den Modus $modus nicht"; fi
  done
  if modus_meldung erfunden | grep -q '^Aufruf:'; then ok "AC-8: modellprobe.sh lehnt einen unbekannten Modus ab"; else fail "AC-8: modellprobe.sh lehnt einen unbekannten Modus nicht ab"; fi
  if grep -v '^[[:space:]]*#' Scripts/modellprobe.sh | grep -q 'DurchgangUITests'; then ok "AC-8: durchgang-app fährt DurchgangUITests"; else fail "AC-8: modellprobe.sh nennt DurchgangUITests nicht"; fi
  soll="$(eval "$(sed -n '/^soll_tests() {/,/^}/p' Scripts/kettenprobe.sh)" && soll_tests DurchgangUITests)"
  if [ "$soll" = 1 ]; then ok "AC-8: soll_tests kennt DurchgangUITests (1)"; else fail "AC-8: soll_tests für DurchgangUITests: ${soll:-unbekannt}, erwartet 1"; fi
}

# probe-vorbedingungen.sh schreibt „## Vorbedingungen“ neu; die von Hand gepflegten Vorbedingungen des Durchgangs müssen das überstehen.
vorbedingungen_bleiben() {
  muster
  printf '## Vorbedingungen\n\n- **Archiv:** neu gebaut\n' >"$TMP/neu.md"
  eval "$(sed -n '/^abschnitt_schreiben() {/,/^}/p' Scripts/probe-vorbedingungen.sh)"
  PLAN="$TMP/plan.md" abschnitt_schreiben "$TMP/neu.md"
  if grep -q 'neu gebaut' "$TMP/plan.md" && ! grep -q 'Archiv:\*\* gebaut' "$TMP/plan.md" && check_durchgang "$TMP/liste.md" "$TMP/plan.md" >/dev/null; then
    ok "AC-3: probe-vorbedingungen.sh lässt die Vorbedingungen des Durchgangs stehen"
  else fail "AC-3: probe-vorbedingungen.sh löscht die Vorbedingungen des Durchgangs"; fi
}

kein_app_code() {
  local basis fremd STAND_PFADE
  STAND_PFADE=()
  eval "$(sed -n '/^STAND_PFADE=(/,/^)/p' Tests/release/test-241-probe.sh)"
  if [ "${#STAND_PFADE[@]}" -eq 0 ]; then fail "AC-8: STAND_PFADE nicht in test-241-probe.sh gefunden"; return; fi
  if ! basis="$(git merge-base origin/main HEAD 2>/dev/null)"; then echo "HINWEIS AC-8: origin/main fehlt, Prüfung auf geänderten App-Code entfällt"; return; fi
  if git cat-file -e "origin/main:Tests/release/test-328-durchgang.sh" 2>/dev/null; then echo "HINWEIS AC-8: #328 ist schon auf origin/main, Prüfung auf geänderten App-Code entfällt"; return; fi
  # Arbeitsstand gegen den Abzweig, dazu neue, noch nicht erfasste Dateien.
  fremd="$(git -c core.quotePath=false diff --name-only --no-renames "$basis" -- "${STAND_PFADE[@]}" && git -c core.quotePath=false ls-files --others --exclude-standard -- "${STAND_PFADE[@]}")" \
    || { fail "AC-8: git kann den Vergleich mit origin/main nicht rechnen"; return; }
  if [ -z "$fremd" ]; then ok "AC-8: App-Code, server/src/ und Contracts/ gegenüber origin/main unverändert"; else fail "AC-8: geändert: $(printf '%s\n' "$fremd" | head -n 5 | tr '\n' ' ')"; fi
}

case "${1:-}" in
  --selbsttest) selbsttest ;;
  "") selbsttest; anleitung; skripte; vorbedingungen_bleiben; kein_app_code ;;
  *) echo "Unbekannte Option: $1 (erlaubt: --selbsttest)"; exit 2 ;;
esac

if [ "$FAILED" -eq 0 ]; then
  echo "ALLE PRÜFUNGEN BESTANDEN"
  exit 0
fi
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
