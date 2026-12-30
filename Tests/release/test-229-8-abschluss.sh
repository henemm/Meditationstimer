#!/usr/bin/env bash
# Prüfskript für #229 Runde 8 (AC-1, AC-2, AC-14c; Spec DOCS/specs/fast/feat-229-runde8-gesamtabschluss.md; Nachtrag
# AC-2 bis AC-6, Spec DOCS/specs/fast/feat-229-runde8-nachtrag.md): Das
# Abschlussdokument DOCS/abschluss/229-gesamtabschluss.md ist vollständig, und die Protokolle der Runde tragen einen
# sauberen Stand.
#
# Format des Dokuments (maschinenlesbar; nur Tabellenzeilen zählen, Zellen werden getrimmt, Reihenfolge und
# Überschriften sind frei, weiterer Text ist erlaubt):
#   (ac)   Je AC-1 bis AC-51 genau eine Zeile          | AC-<n> | <Stand> | <Beleg> |
#          Stand = `erfüllt`, `Issue #<Nummer>`, `verworfen: <Grund>` oder `nicht belegt: <Grund>` (Grund >= 3 Zeichen);
#          Beleg nicht leer (Test, Protokoll unter docs/artifacts/…, Kommentar-Link).
#   (d)    Je Bereich und D1 bis D14 genau eine Zeile  | <Bereich> | D<n> | <Stand> | <Beleg> |
#          Bereich = Meditation, Workout, Gewohnheiten, Erinnerung; Stand und Beleg wie (ac).
#   (wirk) Je Angabe aus DOCS/vertrag/wirkungstabelle.md (erste Spalte der Tabellen mit Kopf „| Angabe |“) eine Zeile
#          | `<angabe>` | <Zelle> | <Zelle> | …  mit mindestens zwei nicht leeren Zellen nach der Angabe; die Zeilen der
#          Wirkungstabelle dürfen unverändert übernommen werden (Angabe | Wirkung | Test | Stand).
#   (skip) Je Datei unter LeanHealthTimerTests/ und LeanHealthTimerUITests/ mit `XCTSkip` (außerhalb einer
#          Kommentarzeile) genau eine Zeile
#          | XCTSkip | <Pfad ab Repo-Stamm> | <Zahl der Stellen> | <Grund> | <Verbleib> |
#          Zahl = Anzahl der Codezeilen mit XCTSkip in der Datei; Grund nicht leer; Verbleib nennt eine Issue-Nummer
#          (`#<n>`) oder beginnt mit „bleibt bedingt, weil“.
#   (ui)   Je UI-Testklasse (Klasse in LeanHealthTimerUITests/*.swift mit mindestens einer Methode `func test…`), die es am
#          Abschluss-Stand von #229 gab (ABSCHLUSS_COMMIT, gelesen aus git, nicht aus dem Arbeitsbaum), mindestens
#          eine Zeile  | <Klasse> | Executed <N> tests, with <M> failures | <Protokollpfad> | [<Verbleib>] |
#          (mit übersprungenen Tests wie xcodebuild: „Executed <N> tests, with <K> tests skipped and <M> failures“)
#          N >= 1; der Protokollpfad (ab Repo-Stamm oder absolut) existiert. Bei M > 0 nennt der Verbleib
#          `Issue #<n>` oder `behoben: <Pfad des grünen Neulaufs>`; bei „behoben“ existiert die Datei und enthält eine Zeile
#          „Executed <N> tests, with [<K> tests skipped and ]0 failures“ mit N >= 1 (ganzer Klassenlauf ohne Fehler);
#          Pfad = erstes Wort nach „behoben: “, danach darf ein Grund folgen. Neuläufe über kettenprobe.sh zählen mit
#          „Executed <N> tests, <K> übersprungen, 0 fehlgeschlagen“ (N >= 1).
#          Später entstandene Klassen können im Gesamtlauf nicht stehen: OK-Zeile, Nachweis im eigenen Ticket. Ist der
#          Commit nicht lesbar, ist die Prüfung rot.
#   (ac2)  server/test/vertrag.test.ts enthält kein `skip` und kein `todo` (AC-19 von #229).
#   (stand) Jede Protokolldatei (*.txt, *.log) DIREKT in DOCS/artifacts/feat-229-runde8-gesamtabschluss/ (nicht in
#          Unterordnern; zwischen/ hält die Rot-/Grün-Zwischenprotokolle mit geändertem Arbeitsbaum und ist ausgenommen)
#          hat als Zeile 1  `Stand: <Commit, 7 bis 40 Hex> <JJJJ-MM-TT> <HH:MM>…`  mit „sauberer Arbeitsbaum (0 Änderungen)“;
#          ältere Protokolle der Runde auch mit benannter Abweichung (BENANNT), Endprotokolle (STRENG) nicht; mindestens eine solche Datei liegt dort.
#   (gate) <Protokollordner>/qa-gate-console.txt existiert, enthält nirgends „CHECKLIST FAILED“, und die letzte Zeile
#          `--- Exit <n>` hat n = 0 (Nachtrag AC-3).
#   (zahl) N aus der letzten Zeile „Executed N tests“ in <Protokollordner>/test-run-output.txt; die Tabellenzeile, deren
#          erste Zelle mit „Unit `LeanHealthTimerTests`“ beginnt, nennt in Zelle 2 genau „<N> Tests“. Außerdem liegt
#          <Protokollordner>/build-for-testing.txt vor (Stand-Zeile prüft (stand); Nachtrag AC-2).
#   (endstand) Je Klasse aus KLASSEN_ENDSTAND (Liste der Nachtrags-Spec, Problem 3, plus jede Klasse, die per grep auf
#          `atem.session`, `atem.row.<…>.start`, `liveactivity.held` oder über KetteMeditationHilfe eine Meditationssitzung
#          öffnet) liegt <Protokollordner>/ui-<Klasse>-endstand.txt; der Commit der Stand-Zeile hat 9a24db22 (#311,
#          Startgong) als Vorfahren (git merge-base --is-ancestor; unbekannter Commit = rot); kein „WACKLIG“; eine
#          Ergebniszeile mit N >= 1 („Executed N tests, with [K tests skipped and ]M failures“ oder kettenprobe.sh
#          „Executed N tests, K übersprungen, M fehlgeschlagen“; es zählt die letzte); bei M > 0 nennt die Zeile
#          der Klasse mit genau diesem Protokollpfad den Verbleib wie (ui); Zeilen älterer Läufe zählen nicht. Der Dateiname kommt im Dokument vor (Abschnitt 5; Nachtrag AC-4/AC-5).
#   (doppel) Keine Tabellenzeile mit einer Zelle `erfüllt` enthält „Beleg fehlt“; die Zeile „**Kurzfazit:** …“ nennt
#          „<X> von 51 ACs sind erfüllt“ mit X = Zahl der AC-Zeilen mit Stand `erfüllt` (Nachtrag AC-6).
#
# Für Gegenproben überschreibbar: ABSCHLUSS_DOK (Dokument), ABSCHLUSS_PROTOKOLLE (Protokollordner),
# ABSCHLUSS_VERTRAG_TEST (Diensttest), ABSCHLUSS_COMMIT (Abschluss-Stand, Vorgabe Merge von PR #319).
# Die Sollmengen (Wirkungstabelle, XCTSkip-Stellen, UI-Klassen) kommen immer aus git am Abschluss-Stand, nicht aus dem
# Arbeitsbaum: Das Dokument beschreibt den Abschluss von #229, spätere Änderungen belegen ihre eigenen Tickets (#413).
# Aufruf: ./Scripts/release-test-lauf.sh Tests/release/test-229-8-abschluss.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
export ABSCHLUSS_DOK="${ABSCHLUSS_DOK:-DOCS/abschluss/229-gesamtabschluss.md}"
export ABSCHLUSS_PROTOKOLLE="${ABSCHLUSS_PROTOKOLLE:-DOCS/artifacts/feat-229-runde8-gesamtabschluss}"
export ABSCHLUSS_VERTRAG_TEST="${ABSCHLUSS_VERTRAG_TEST:-server/test/vertrag.test.ts}"
export ABSCHLUSS_COMMIT="${ABSCHLUSS_COMMIT:-92482eee9863f6d57708b45f225b590797b2bf6a}"

python3 -I - <<'PY'
import os, re, sys, glob, subprocess

DOK = os.environ["ABSCHLUSS_DOK"]
PROT = os.environ["ABSCHLUSS_PROTOKOLLE"]
VERTRAG = os.environ["ABSCHLUSS_VERTRAG_TEST"]
ABSCHLUSS = os.environ["ABSCHLUSS_COMMIT"]   # Merge von PR #319, Abschluss von #229
WIRK = "DOCS/vertrag/wirkungstabelle.md"
UNIT, UI = "LeanHealthTimerTests", "LeanHealthTimerUITests"
BEREICHE = ["Meditation", "Workout", "Gewohnheiten", "Erinnerung"]
STAND = re.compile(r"^(erfüllt|Issue #[0-9]+|verworfen: \S.{2,}|nicht belegt: \S.{2,})$")
STARTGONG = "9a24db22"   # #311, Startgong in AtemView.swift
# Spec-Liste (Problem 3) plus per grep gefundene Klassen, die eine Meditationssitzung öffnen (atem.session,
# atem.row.<…>.start, liveactivity.held, Helfer start(…) aus KetteMeditationHilfe, Knopf-Beschriftung „Start“)
KLASSEN_ENDSTAND = [
    "AtemKreisUITests", "AtemLieferungUITests", "AtemSectionsUITests", "KetteMeditationAblaufUITests",
    "KetteMeditationAendernUITests", "KetteMeditationAnzeigeUITests", "KetteMeditationKlangUITests",
    "KetteMeditationNeustartUITests", "MeditationLieferungUITests", "MeditationSatzUITests",
    "MeditationSperrbildschirmUITests", "LiveActivityHeldUITests", "LiveActivityStepUITests", "IntervalBellsUITests",
    "IntroTextUITests", "ClaudeFelderUITests", "ResteZwischenTestsUITests", "ReminderLieferungUITests",
    "KettenprobeMeditationUITests", "KettenprobeErinnerungenUITests",
    "BackgroundMeditationUITests",   # startet „Box Breathing“ über die Knopf-Beschriftung, nicht über eine Kennung
    "KettenprobeGewohnheitenUITests", "RueckwegGewohnheitenUITests",   # starten je eine Meditation über start(…)
]
# Ausnahmen mit Grund; das Dokument führt je Ausnahme eine Zeile | Ausnahme Endstand | <Klasse> | <Grund> |
AUSNAHMEN_ENDSTAND = {
    "LeanHealthTimerUITests",   # nur freie Meditation (MeditationTab), kein AtemView
    "DurchgangUITests",         # #328: nach dem Abschluss entstanden, braucht einen Modell-Lauf davor
}
SITZUNGSSTART = re.compile(r"""atem\.session|atem\.row\.[^"]*\.start|liveactivity\.held|\btry start\(|XCTUnwrap\(start\(|label == 'Start'|play\.circle\.fill|startOpenMeditation|buttons\["Start"\]""")
LEER = {"", "-", "…", "..."}
# xcodebuild: „Executed N tests, with [K tests skipped and ]0 failures“; kettenprobe.sh: „Executed N tests, K übersprungen, 0 fehlgeschlagen“
NEULAUF = re.compile(r"Executed ([0-9]+) tests?, (?:with (?:[0-9]+ tests? skipped and )?0 failures?\b|[0-9]+ übersprungen, 0 fehlgeschlagen\b)")
# Ergebniszeile im Protokoll (beide Formen, beliebiges M)
ERG_PROT = re.compile(r"Executed ([0-9]+) tests?, (?:with (?:[0-9]+ tests? skipped and )?([0-9]+) failures?\b|[0-9]+ übersprungen, ([0-9]+) fehlgeschlagen\b)")

passed = failed = 0
def check(ok, text, why=""):
    global passed, failed
    if ok:
        passed += 1; print(f"OK   {text}")
    else:
        failed += 1; print(f"FAIL {text}" + (f" — {why}" if why else ""))

def rows(text):
    out = []
    for line in text.splitlines():
        s = line.strip()
        if not s.startswith("|") or re.match(r"^\|[\s:|-]+\|$", s):
            continue
        cells = [c.strip() for c in s.strip("|").split("|")]
        out.append(cells)
    return out

def ohne_kommentar(text):
    return [l for l in text.splitlines() if not re.match(r"^\s*//", l)]

def git(*args):
    return subprocess.run(["git", "-c", "core.quotePath=false", *args], capture_output=True, check=True).stdout.decode("utf-8")

def am_abschluss(path):
    """Inhalt einer Repo-Datei am Abschluss-Stand; None, wenn git sie nicht lesen kann."""
    try:
        return git("show", f"{ABSCHLUSS}:{path}")
    except (OSError, subprocess.CalledProcessError):
        return None

def swift_am_abschluss(ordner):
    """{Pfad: Codezeilen} aller Swift-Dateien unter ordner am Abschluss-Stand; leer, wenn nicht lesbar."""
    try:
        namen = [p for p in git("ls-tree", "-r", "--name-only", ABSCHLUSS, f"{ordner}/").splitlines() if p.endswith(".swift")]
        return {p: ohne_kommentar(git("show", f"{ABSCHLUSS}:{p}")) for p in sorted(namen)}
    except (OSError, subprocess.CalledProcessError):
        return {}

def lesen(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()

def datei(pfad):
    """Dokumentpfad in den Protokollordner auf PROT abbilden (Gegenproben an Kopien)."""
    vorn = "DOCS/artifacts/feat-229-runde8-gesamtabschluss/"
    return os.path.join(PROT, pfad[len(vorn):]) if pfad.startswith(vorn) else pfad

def verbleib_ok(verbleib, klasse):
    """Verbleib einer roten Klasse: `Issue #n` oder `behoben: <Pfad>` mit grünem ganzen Neulauf. → (ok, Grund)"""
    if re.search(r"Issue #[0-9]+", verbleib):
        return True, ""
    if not verbleib.startswith("behoben: "):
        return False, "rot ohne Verbleib (Issue #N oder behoben: <Pfad>)"
    neu = (verbleib[len("behoben: "):].split() or [""])[0].strip("`")   # Pfad = erstes Wort, danach freier Text
    if neu and os.path.isfile(datei(neu)):
        inhalt = lesen(datei(neu))
        if not re.search(rf"\b{klasse}\b", inhalt):
            return False, f"Neulauf {neu} gehört nicht zur Klasse {klasse}"
        for z in inhalt.splitlines():
            g = NEULAUF.search(z)
            if g and int(g.group(1)) >= 1:
                return True, ""
    return False, f"behoben ohne grünen Neulauf (Datei {neu or '(leer)'} fehlt oder ohne „Executed N tests, with … 0 failures“, N >= 1)"

def ist_nachfahre(commit, vorfahr):
    try:
        r = subprocess.run(["git", "merge-base", "--is-ancestor", vorfahr, commit], capture_output=True)
    except OSError:
        return False
    return r.returncode == 0

def finish():
    print("---")
    print(f"Executed {passed + failed} checks, {passed} passed, {failed} failed")
    sys.exit(0 if failed == 0 else 1)

# --- (ac2) Diensttest ohne skip/todo (unabhängig vom Dokument) -----------------------------------------------------------
if os.path.isfile(VERTRAG):
    hits = [f"{i}: {l.strip()}" for i, l in enumerate(open(VERTRAG, encoding="utf-8").read().splitlines(), 1)
            if re.search(r"\b(skip|todo)\b", l, re.I)]
    check(not hits, f"AC-2: {VERTRAG} ohne skip/todo", "; ".join(hits[:3]))
else:
    check(False, f"AC-2: {VERTRAG} existiert", "fehlt")

# --- (stand) Protokolle mit sauberem Stand in Zeile 1 ---------------------------------------------------------------------
STANDZEILE = re.compile(r"^Stand: [0-9a-f]{7,40} [0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}")
SAUBER = "sauberer Arbeitsbaum (0 Änderungen)"
# Endprotokolle des Nachtrags: nur SAUBER. Ältere Protokolle der Runde dürfen eine benannte Abweichung ohne Codeänderung am
# Stand tragen (überschriebene Mitschnitte; Wegwerf-Kopie der AC-11-Gegenproben).
STRENG = {"test-run-output.txt", "qa-gate-console.txt", "build-for-testing.txt", "ui-AtemLieferungUITests-neulauf.txt",
          "ui-KetteMeditationAnzeigeUITests-neulauf.txt", "ui-RueckwegGewohnheitenUITests-neulauf.txt"}
BENANNT = ("Arbeitsbaum ohne Code- oder Teständerung (", "Wegwerf-Kopie (git archive), Änderungen nur in der Kopie: ")
protokolle = sorted(p for p in glob.glob(os.path.join(PROT, "*")) if os.path.isfile(p) and p.endswith((".txt", ".log")))
check(len(protokolle) >= 1, f"AC-14c: mindestens ein Protokoll direkt in {PROT}", "keins gefunden")
for p in protokolle:
    with open(p, encoding="utf-8", errors="replace") as f:
        first = f.readline().rstrip("\n")
    name = os.path.basename(p)
    streng = name.endswith("-endstand.txt") or name in STRENG
    sauber = bool(STANDZEILE.match(first)) and (SAUBER in first or (not streng and any(f in first for f in BENANNT)))
    check(sauber, f"AC-14c: {os.path.basename(p)} Zeile 1 mit Stand (Commit, Zeit, sauber)", f"Zeile 1: „{first[:120]}“")

# --- (gate) Qualitätstor endet grün (Nachtrag AC-3) ------------------------------------------------------------------------
GATE = os.path.join(PROT, "qa-gate-console.txt")
if os.path.isfile(GATE):
    gate = lesen(GATE)
    check("CHECKLIST FAILED" not in gate, "Nachtrag AC-3: qa-gate-console.txt ohne „CHECKLIST FAILED“", "enthält „CHECKLIST FAILED“")
    exits = re.findall(r"^--- Exit (-?[0-9]+)\s*$", gate, re.M)
    check(bool(exits) and exits[-1] == "0", "Nachtrag AC-3: qa-gate-console.txt endet mit „--- Exit 0“",
          f"letzte Exit-Zeile: {exits[-1] if exits else '(keine)'}")
else:
    check(False, "Nachtrag AC-3: qa-gate-console.txt liegt vor", f"fehlt: {GATE}")

# --- (zahl) build-for-testing.txt liegt vor (Nachtrag AC-2) ----------------------------------------------------------------
BFT = os.path.join(PROT, "build-for-testing.txt")
check(os.path.isfile(BFT), "Nachtrag AC-2: build-for-testing.txt liegt vor", f"fehlt: {BFT}")

# --- Dokument --------------------------------------------------------------------------------------------------------------
if not os.path.isfile(DOK):
    check(False, f"AC-1: {DOK} existiert", "fehlt")
    finish()
check(True, f"AC-1: {DOK} existiert")
DOK_TEXT = lesen(DOK)
R = rows(DOK_TEXT)

# (zahl) Testzahl im Dokument = Zahl im Protokoll (Nachtrag AC-2)
TRO = os.path.join(PROT, "test-run-output.txt")
proto_n = re.findall(r"Executed ([0-9]+) tests?\b", lesen(TRO)) if os.path.isfile(TRO) else []
unit = [r for r in R if r and r[0].startswith("Unit `LeanHealthTimerTests`")]
dok_n = [m.group(1) for r in unit if len(r) >= 2 for m in [re.match(r"^([0-9]+) Tests\b", r[1])] if m]
check(bool(proto_n) and len(unit) == 1 and dok_n == [proto_n[-1]],
      f"Nachtrag AC-2: Unit-Testzahl im Dokument = test-run-output.txt",
      f"Protokoll: {proto_n[-1] if proto_n else '(keine Zeile Executed N tests)'}; Dokument: {dok_n or '(keine Zeile Unit `LeanHealthTimerTests` | <N> Tests)'}")

# (doppel) kein „erfüllt“ zusammen mit „Beleg fehlt“; Kurzfazit passt zur Zählung (Nachtrag AC-6)
doppel = [r[0] + (" " + r[1] if len(r) > 1 and r[0] in BEREICHE else "")
          for r in R if "erfüllt" in r and any(re.search(r"Beleg\s+fehlt", c, re.I) for c in r)]
check(not doppel, "Nachtrag AC-6: keine Zeile mit „erfüllt“ und „Beleg fehlt“ zugleich", "Zeilen: " + ", ".join(doppel))
erfuellt = sum(1 for n in range(1, 52) for r in R if len(r) >= 2 and r[0] == f"AC-{n}" and r[1] == "erfüllt")
fazit = [l for l in DOK_TEXT.splitlines() if l.startswith("**Kurzfazit:**")]
m_f = re.search(r"([0-9]+) von 51 ACs sind erfüllt", fazit[0]) if len(fazit) == 1 else None
check(bool(m_f) and int(m_f.group(1)) == erfuellt, f"Nachtrag AC-6: Kurzfazit nennt {erfuellt} von 51 ACs erfüllt",
      f"Kurzfazit: {m_f.group(0) if m_f else '(keine Zeile **Kurzfazit:** mit „X von 51 ACs sind erfüllt“)'}")

# (ac) AC-1 bis AC-51
for n in range(1, 52):
    key = f"AC-{n}"
    hit = [r for r in R if r and r[0] == key]
    if len(hit) != 1:
        check(False, f"{key}: genau eine Zeile", f"{len(hit)} Zeilen"); continue
    r = hit[0]
    ok = len(r) >= 3 and STAND.match(r[1]) and r[2] not in LEER
    check(bool(ok), f"{key}: Stand und Beleg", f"Zeile: | {' | '.join(r)} |")

# (d) D1 bis D14 je Bereich
for b in BEREICHE:
    for n in range(1, 15):
        d = f"D{n}"
        hit = [r for r in R if len(r) >= 2 and r[0] == b and r[1] == d]
        if len(hit) != 1:
            check(False, f"{b} {d}: genau eine Zeile", f"{len(hit)} Zeilen"); continue
        r = hit[0]
        ok = len(r) >= 4 and STAND.match(r[2]) and r[3] not in LEER
        check(bool(ok), f"{b} {d}: Stand und Beleg", f"Zeile: | {' | '.join(r)} |")

# (wirk) Angaben aus der Wirkungstabelle
angaben, in_tab = [], False
for line in (am_abschluss(WIRK) or "").splitlines():
    s = line.strip()
    if not s.startswith("|"):
        in_tab = False; continue
    cells = [c.strip() for c in s.strip("|").split("|")]
    if cells and cells[0] == "Angabe":
        in_tab = True; continue
    if in_tab and cells and re.match(r"^`[^`]+`$", cells[0]):
        angaben.append(cells[0])
check(len(angaben) >= 1, f"Wirkungstabelle: Angaben gelesen ({len(angaben)})", "keine gefunden (Leser kaputt)")
fehlend = []
for a in angaben:
    hit = [r for r in R if r and r[0] == a and len([c for c in r[1:] if c not in LEER]) >= 2]
    if not hit:
        fehlend.append(a)
check(not fehlend, f"Wirkungstabelle: alle {len(angaben)} Angaben stehen im Dokument", "fehlen: " + ", ".join(fehlend[:8]))

# (skip) XCTSkip je Datei
unit_alt, ui_alt = swift_am_abschluss(UNIT), swift_am_abschluss(UI)
check(bool(unit_alt) and bool(ui_alt), f"Testordner am Abschluss-Stand {ABSCHLUSS[:8]} gelesen", "Commit nicht lesbar")
for path, zeilen in {**unit_alt, **ui_alt}.items():
    zahl = sum(1 for l in zeilen if "XCTSkip" in l)
    if zahl == 0:
        continue
    hit = [r for r in R if len(r) >= 2 and r[0] == "XCTSkip" and r[1].strip("`") == path]
    if len(hit) != 1:
        check(False, f"XCTSkip {path}: genau eine Zeile in der Liste", f"{len(hit)} Zeilen"); continue
    r = hit[0]
    ok = (len(r) >= 5 and r[2] == str(zahl) and r[3] not in LEER
          and (re.search(r"#[0-9]+", r[4]) or r[4].startswith("bleibt bedingt, weil")))
    check(bool(ok), f"XCTSkip {path}: {zahl} Stelle(n) mit Grund und Verbleib", f"Zeile: | {' | '.join(r)} |")

# (ui) Ergebnis je UI-Testklasse
def klassen_mit_tests(dateien):
    """Namen der Klassen mit mindestens einer Methode func test…; dateien = Codezeilen je Datei."""
    klassen = {}
    for zeilen in dateien:
        cur = None
        for l in zeilen:
            m = re.match(r"^\s*(?:(?:final|open|public|internal|private|fileprivate|@\w+)\s+)*class\s+(\w+)\s*:", l)
            if m:
                cur = m.group(1); klassen.setdefault(cur, 0); continue
            if re.match(r"^extension\s", l):
                cur = None; continue
            if cur and re.match(r"^\s*(?:@\w+\s+)*func\s+test\w*\s*\(", l):
                klassen[cur] += 1
    return sorted(k for k, n in klassen.items() if n > 0)

# Pflicht sind die Klassen am Abschluss-Stand; spätere konnten im Gesamtlauf nicht laufen.
ui_direkt = {p: z for p, z in ui_alt.items() if os.path.dirname(p) == UI}
pflicht = klassen_mit_tests(ui_direkt.values())
check(len(pflicht) >= 1, f"UI-Testklassen am Abschluss-Stand {ABSCHLUSS[:8]} gelesen ({len(pflicht)})",
      "Commit nicht im Repo oder nicht lesbar, Pflichtklassen unbekannt" if not ui_direkt else "keine gefunden (Leser kaputt)")
ERG = re.compile(r"^Executed ([0-9]+) tests?, with (?:[0-9]+ tests? skipped and )?([0-9]+) failures?$")
for k in pflicht:
    hit = [r for r in R if len(r) >= 3 and r[0] == k and ERG.match(r[1])]
    if not hit:
        check(False, f"UI {k}: Ergebnis aus dem Gesamtlauf", "keine Zeile „| Klasse | Executed N tests, with M failures | Pfad |“"); continue
    for r in hit:
        n, m = map(int, ERG.match(r[1]).groups())
        pfad = r[2].strip("`")
        ok, why = True, []
        if n < 1: ok = False; why.append("N < 1")
        if not pfad or not os.path.isfile(datei(pfad)): ok = False; why.append(f"Protokoll fehlt: {pfad or '(leer)'}")
        if m > 0:
            v_ok, v_why = verbleib_ok(r[3] if len(r) >= 4 else "", k)
            if not v_ok: ok = False; why.append(v_why)
        check(ok, f"UI {k}: {r[1]}", "; ".join(why))

# (endstand) Meditations-UI am Stand nach #311 (Nachtrag AC-4/AC-5)
def pfad_dok(name):
    return f"DOCS/artifacts/feat-229-runde8-gesamtabschluss/{name}"
starter = set()
for zeilen in ui_direkt.values():
    cur = None
    for l in zeilen:
        m = re.match(r"^\s*(?:(?:final|open|public|internal|private|fileprivate|@\w+)\s+)*class\s+(\w+)\s*:", l)
        if m: cur = m.group(1)
        elif re.match(r"^extension\s", l): cur = None
        if cur in pflicht and SITZUNGSSTART.search(l): starter.add(cur)
fremd = sorted(starter - set(KLASSEN_ENDSTAND) - AUSNAHMEN_ENDSTAND)
check(len(starter) >= 1 and not fremd, f"Endstand: alle {len(starter)} Klassen mit Sitzungsstart gelistet oder ausgenommen", "nicht gelistet: " + ", ".join(fremd))
for k in sorted(AUSNAHMEN_ENDSTAND):
    hit = [r for r in R if len(r) >= 3 and r[0] == "Ausnahme Endstand" and r[1] == k and r[2] not in LEER]
    check(len(hit) == 1, f"Endstand: Ausnahme {k} im Dokument begründet", f"{len(hit)} Zeilen")
for k in KLASSEN_ENDSTAND:
    name = f"ui-{k}-endstand.txt"
    pfad = os.path.join(PROT, name)
    check(name in DOK_TEXT, f"Endstand {k}: {name} im Dokument genannt", "kein Verweis (Abschnitt 5)")
    if not os.path.isfile(pfad):
        check(False, f"Endstand {k}: {name} liegt vor", f"fehlt: {pfad}"); continue
    text = lesen(pfad)
    first = (text.splitlines() or [""])[0]
    m_st = STANDZEILE.match(first)
    commit = first.split()[1] if m_st else ""
    check(bool(commit) and ist_nachfahre(commit, STARTGONG), f"Endstand {k}: Stand nach #311 ({STARTGONG})",
          f"Zeile 1: „{first[:80]}“" + (f"; {commit} unbekannt oder vor {STARTGONG}" if commit else ""))
    check("WACKLIG" not in text, f"Endstand {k}: ohne „WACKLIG“", "Protokoll meldet Wiederholung/Wackeln")
    erg = [g for g in (ERG_PROT.search(z) for z in text.splitlines()) if g]
    if not erg:
        check(False, f"Endstand {k}: Ergebniszeile", "keine Zeile „Executed N tests, …“"); continue
    g = erg[-1]
    n, m = int(g.group(1)), int(g.group(2) if g.group(2) is not None else g.group(3))
    ok, why = n >= 1, ([] if n >= 1 else ["N < 1"])
    if m > 0:
        zeilen = [r for r in R if r and r[0] == k and any(c.strip("`") == pfad_dok(name) for c in r[1:])]   # nur die Zeile dieses Laufs
        if not any(verbleib_ok(c, k)[0] for r in zeilen for c in r[1:]):
            ok = False; why.append(f"{m} Fehler ohne Verbleib in der Zeile „| {k} | … | …/{name} | …“ (Issue #N oder behoben: <Pfad>)")
    check(ok, f"Endstand {k}: Executed {n} tests, {m} Fehler", "; ".join(why))

finish()
PY
