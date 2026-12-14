#!/usr/bin/env bash
# Prüfskript für #229 Runde 8 (AC-1, AC-2, AC-14c; Spec DOCS/specs/fast/feat-229-runde8-gesamtabschluss.md): Das
# Abschlussdokument DOCS/abschluss/229-gesamtabschluss.md ist vollständig, und die Protokolle der Runde tragen einen
# sauberen Stand.
#
# Format des Dokuments (maschinenlesbar; nur Tabellenzeilen zählen, Zellen werden getrimmt, Reihenfolge und
# Überschriften sind frei, weiterer Text ist erlaubt):
#   (ac)   Je AC-1 bis AC-51 genau eine Zeile          | AC-<n> | <Stand> | <Beleg> |
#          Stand = `erfüllt`, `Issue #<Nummer>` oder `verworfen: <Grund>`; Beleg nicht leer (Test, Protokoll unter
#          docs/artifacts/…, Kommentar-Link).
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
#   (ui)   Je UI-Testklasse (Klasse in LeanHealthTimerUITests/*.swift mit mindestens einer Methode `func test…`) mindestens
#          eine Zeile  | <Klasse> | Executed <N> tests, with <M> failures | <Protokollpfad> | [<Verbleib>] |
#          (mit übersprungenen Tests wie xcodebuild: „Executed <N> tests, with <K> tests skipped and <M> failures“)
#          N >= 1; der Protokollpfad (ab Repo-Stamm oder absolut) existiert. Bei M > 0 nennt der Verbleib
#          `Issue #<n>` oder `behoben: <Pfad des grünen Neulaufs>`; bei „behoben“ existiert die Datei und enthält eine Zeile
#          „Executed <N> tests, with [<K> tests skipped and ]0 failures“ mit N >= 1 (ganzer Klassenlauf ohne Fehler);
#          Pfad = erstes Wort nach „behoben: “, danach darf ein Grund folgen. Neuläufe über kettenprobe.sh zählen mit
#          „Executed <N> tests, <K> übersprungen, 0 fehlgeschlagen“ (N >= 1).
#   (ac2)  server/test/vertrag.test.ts enthält kein `skip` und kein `todo` (AC-19 von #229).
#   (stand) Jede Protokolldatei (*.txt, *.log) DIREKT in DOCS/artifacts/feat-229-runde8-gesamtabschluss/ (nicht in
#          Unterordnern; zwischen/ hält die Rot-/Grün-Zwischenprotokolle mit geändertem Arbeitsbaum und ist ausgenommen)
#          hat als Zeile 1  `Stand: <Commit, 7 bis 40 Hex> <JJJJ-MM-TT> <HH:MM>…`  ohne „uncommitted“ und ohne
#          „Arbeitsbaum mit Änderungen“; mindestens eine solche Datei liegt dort.
#
# Für Gegenproben überschreibbar: ABSCHLUSS_DOK (Dokument), ABSCHLUSS_PROTOKOLLE (Protokollordner),
# ABSCHLUSS_VERTRAG_TEST (Diensttest). Quellen der Sollmengen (Wirkungstabelle, Testordner) kommen immer aus dem Repo.
# Aufruf: ./Scripts/release-test-lauf.sh Tests/release/test-229-8-abschluss.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
export ABSCHLUSS_DOK="${ABSCHLUSS_DOK:-DOCS/abschluss/229-gesamtabschluss.md}"
export ABSCHLUSS_PROTOKOLLE="${ABSCHLUSS_PROTOKOLLE:-DOCS/artifacts/feat-229-runde8-gesamtabschluss}"
export ABSCHLUSS_VERTRAG_TEST="${ABSCHLUSS_VERTRAG_TEST:-server/test/vertrag.test.ts}"

python3 -I - <<'PY'
import os, re, sys, glob

DOK = os.environ["ABSCHLUSS_DOK"]
PROT = os.environ["ABSCHLUSS_PROTOKOLLE"]
VERTRAG = os.environ["ABSCHLUSS_VERTRAG_TEST"]
WIRK = "DOCS/vertrag/wirkungstabelle.md"
UNIT, UI = "LeanHealthTimerTests", "LeanHealthTimerUITests"
BEREICHE = ["Meditation", "Workout", "Gewohnheiten", "Erinnerung"]
STAND = re.compile(r"^(erfüllt|Issue #[0-9]+|verworfen: \S.{2,})$")
LEER = {"", "-", "…", "..."}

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

def code_lines(path):
    with open(path, encoding="utf-8") as f:
        return [l for l in f.read().splitlines() if not re.match(r"^\s*//", l)]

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
protokolle = sorted(p for p in glob.glob(os.path.join(PROT, "*")) if os.path.isfile(p) and p.endswith((".txt", ".log")))
check(len(protokolle) >= 1, f"AC-14c: mindestens ein Protokoll direkt in {PROT}", "keins gefunden")
for p in protokolle:
    with open(p, encoding="utf-8", errors="replace") as f:
        first = f.readline().rstrip("\n")
    sauber = bool(STANDZEILE.match(first)) and "uncommitted" not in first.lower() and "Arbeitsbaum mit Änderungen" not in first
    check(sauber, f"AC-14c: {os.path.basename(p)} Zeile 1 mit Stand (Commit, Zeit, sauber)", f"Zeile 1: „{first[:120]}“")

# --- Dokument --------------------------------------------------------------------------------------------------------------
if not os.path.isfile(DOK):
    check(False, f"AC-1: {DOK} existiert", "fehlt")
    finish()
check(True, f"AC-1: {DOK} existiert")
R = rows(open(DOK, encoding="utf-8").read())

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
for line in open(WIRK, encoding="utf-8").read().splitlines():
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
for path in sorted(glob.glob(f"{UNIT}/**/*.swift", recursive=True) + glob.glob(f"{UI}/**/*.swift", recursive=True)):
    zahl = sum(1 for l in code_lines(path) if "XCTSkip" in l)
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
klassen = {}
for path in sorted(glob.glob(f"{UI}/*.swift")):
    cur = None
    for l in code_lines(path):
        m = re.match(r"^\s*(?:(?:final|open|public|internal|private|fileprivate|@\w+)\s+)*class\s+(\w+)\s*:", l)
        if m:
            cur = m.group(1); klassen.setdefault(cur, 0); continue
        if re.match(r"^extension\s", l):
            cur = None; continue
        if cur and re.match(r"^\s*(?:@\w+\s+)*func\s+test\w*\s*\(", l):
            klassen[cur] += 1
mit_tests = sorted(k for k, n in klassen.items() if n > 0)
check(len(mit_tests) >= 1, f"UI-Testklassen gelesen ({len(mit_tests)})", "keine gefunden (Leser kaputt)")
# xcodebuild: „Executed N tests, with [K tests skipped and ]0 failures“; kettenprobe.sh: „Executed N tests, K übersprungen, 0 fehlgeschlagen“
NEULAUF = re.compile(r"Executed ([0-9]+) tests?, (?:with (?:[0-9]+ tests? skipped and )?0 failures?\b|[0-9]+ übersprungen, 0 fehlgeschlagen\b)")
ERG = re.compile(r"^Executed ([0-9]+) tests?, with (?:[0-9]+ tests? skipped and )?([0-9]+) failures?$")
for k in mit_tests:
    hit = [r for r in R if len(r) >= 3 and r[0] == k and ERG.match(r[1])]
    if not hit:
        check(False, f"UI {k}: Ergebnis aus dem Gesamtlauf", "keine Zeile „| Klasse | Executed N tests, with M failures | Pfad |“"); continue
    for r in hit:
        n, m = map(int, ERG.match(r[1]).groups())
        pfad = r[2].strip("`")
        ok, why = True, []
        if n < 1: ok = False; why.append("N < 1")
        if not pfad or not os.path.isfile(pfad): ok = False; why.append(f"Protokoll fehlt: {pfad or '(leer)'}")
        if m > 0:
            verbleib = r[3] if len(r) >= 4 else ""
            if verbleib.startswith("behoben: ") and not re.search(r"Issue #[0-9]+", verbleib):
                neu = (verbleib[len("behoben: "):].split() or [""])[0].strip("`")   # Pfad = erstes Wort, danach freier Text
                gruen_neu = False
                if neu and os.path.isfile(neu):
                    for z in open(neu, encoding="utf-8", errors="replace"):
                        g = NEULAUF.search(z)
                        if g and int(g.group(1)) >= 1:
                            gruen_neu = True; break
                if not gruen_neu:
                    ok = False; why.append(f"behoben ohne grünen Neulauf (Datei {neu or '(leer)'} fehlt oder ohne „Executed N tests, with … 0 failures“, N >= 1)")
            elif not re.search(r"Issue #[0-9]+", verbleib):
                ok = False; why.append("rot ohne Verbleib (Issue #N oder behoben: <Pfad>)")
        check(ok, f"UI {k}: {r[1]}", "; ".join(why))

finish()
PY
