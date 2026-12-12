#!/usr/bin/env bash
# Wächter der Kettenprobe (#262, N1, N3 und AC-24), ohne Simulator:
#   (a) Jedes Paar aus Contracts/deliveries/vertrag/*.json steht in der Tabelle, mit existierender Probe oder mit „keine: Begründung“.
#   (b) Jede Probe der Klassen Kettenprobe*UITests steht in der Gegenprobenspalte, mit „rot“ oder „grün: Grund“.
#   (c) Je Klasse liegen Video, Bildtafel und Protokoll versioniert unter DOCS/artifacts/s13-kettenprobe-230/.
# Das Soll kommt aus Verzeichnis und Testdateien, nie aus der Tabelle. Tabelle: DOCS/vertrag/kettenprobe-tabelle.md.
# Davor eine Selbstprobe an einem Beispielordner: Der Wächter muss jede Lücke melden und den Namen nennen.
# Aufruf: ./Tests/release/test-kettenprobe-vollstaendig.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.." || exit 1
exec python3 -I - <<'PY'
import os, re, subprocess, sys, tempfile

PAIRS, TESTS = "Contracts/deliveries/vertrag", "LeanHealthTimerUITests"
TABLE, PROOF = "DOCS/vertrag/kettenprobe-tabelle.md", "DOCS/artifacts/s13-kettenprobe-230"


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def size(path):
    return os.path.getsize(path) if os.path.isfile(path) else 0


def probes_of(root):
    """Klasse -> Testmethoden, aus den Testdateien."""
    folder, out = os.path.join(root, TESTS), {}
    for name in sorted(os.listdir(folder)):
        if re.fullmatch(r"Kettenprobe\w+UITests\.swift", name):
            out[name[:-6]] = re.findall(r"^\s*func (test\w+)\(", read(os.path.join(folder, name)), re.M)
    return out


def rows_of(root, errors):
    """Zeilen der zwei Tabellen: Paar -> Text, Probe -> Text. Eine doppelte Zeile ist ein Fehler."""
    pairs, probes = {}, {}
    for line in read(os.path.join(root, TABLE)).splitlines():
        m = re.fullmatch(r"\| `([^`]+)` \| (.*?) \|", line.strip())
        if not m:
            continue
        rows = pairs if m[1].endswith(".json") else probes
        if m[1] in rows:
            errors.append(f"{m[1]} steht doppelt in der Tabelle")
        rows[m[1]] = m[2].strip()
    return pairs, probes


def check(root):
    errors = []
    classes = probes_of(root)
    known = {f"{c}/{t}" for c, tests in classes.items() for t in tests}
    files = sorted(f for f in os.listdir(os.path.join(root, PAIRS)) if f.endswith(".json"))
    pairs, probes = rows_of(root, errors)
    if not files:
        errors.append(f"kein einziges Paar unter {PAIRS}")
    if not known:
        errors.append(f"keine einzige Probe Kettenprobe*UITests unter {TESTS}")
    # (a) Paar -> Probe
    for f in files:
        text = pairs.get(f)
        if text is None:
            errors.append(f"Paar {f} fehlt in der Tabelle")
        elif not re.match(r"keine: \S", text):
            named = re.findall(r"`([^`]+)`", text)
            if not named:
                errors.append(f"Paar {f} nennt weder Probe noch Begründung")
            errors += [f"Paar {f} nennt {p}, die Probe gibt es nicht" for p in named if p not in known]
    errors += [f"Tabelle nennt das Paar {f}, die Datei gibt es nicht" for f in pairs if f not in files]
    # (b) Probe -> Gegenprobe
    for p in sorted(known):
        if p not in probes:
            errors.append(f"Probe {p} fehlt in der Gegenprobenspalte")
        elif probes[p] != "rot" and not re.match(r"grün: \S", probes[p]):
            errors.append(f"Probe {p}: Gegenprobe ist „{probes[p]}“ statt „rot“ oder „grün: Grund“")
    errors += [f"Gegenprobenspalte nennt {p}, die Probe gibt es nicht" for p in probes if p not in known]
    # (c) versionierte Belege; Namen wie beleg_name in Scripts/kettenprobe.sh
    tracked = subprocess.run(["git", "-c", "core.quotepath=off", "-C", root, "ls-files"], capture_output=True, text=True, check=True)
    tracked = {t.lower() for t in tracked.stdout.splitlines()}
    for c in classes:
        stem = f"{PROOF}/kettenprobe-{c[len('Kettenprobe'):-len('UITests')].lower()}"
        errors += [f"Beleg {stem}{end} von {c} ist nicht versioniert" for end in (".mp4", "-bilder.png", "-xcuitest.log")
                   if f"{stem}{end}".lower() not in tracked or not size(os.path.join(root, stem + end))]
    return errors, f"{len(files)} Paare, {len(known)} Proben in {len(classes)} Klassen"


failed = 0


def report(ok, name, detail=""):
    global failed
    failed += not ok
    print(f"{'PASS' if ok else 'FAIL'}: {name}{'' if ok else ' — ' + detail}")


# --- Selbstprobe am Beispielordner ---
EXAMPLE_TABLE = """| Paar | Probe |
|---|---|
| `a.json` | `KettenprobeAUITests/testEins` |
| `b.json` | keine: fährt erst mit der nächsten Fassung |

| Probe | Gegenprobe |
|---|---|
| `KettenprobeAUITests/testEins` | rot |
| `KettenprobeAUITests/testZwei` | grün: vergleicht nur Namen |
"""


def example(change=None, unversioned=()):
    """Vollständiger Beispielordner mit einer Änderung: (Datei, alt, neu), neu None löscht die Datei."""
    with tempfile.TemporaryDirectory() as root:
        content = {
            f"{PAIRS}/a.json": "{}", f"{PAIRS}/b.json": "{}", TABLE: EXAMPLE_TABLE,
            f"{TESTS}/KettenprobeAUITests.swift": "class A {\n    func testEins() throws {}\n    func testZwei() throws {}\n    func hilfe() {}\n}\n",
            f"{TESTS}/KettenprobeUITestCase.swift": "class B {\n    func testKeineProbe() {}\n}\n",
            f"{PROOF}/kettenprobe-a.mp4": "v", f"{PROOF}/kettenprobe-a-bilder.png": "b", f"{PROOF}/kettenprobe-a-xcuitest.log": "l",
        }
        if change:
            path, old, new = change
            if new is None:
                del content[path]
            else:
                assert old in content.get(path, ""), f"Selbstprobe: „{old}“ fehlt in {path}"
                content[path] = content.get(path, "").replace(old, new) if old else new
        for path, text in content.items():
            os.makedirs(os.path.dirname(os.path.join(root, path)), exist_ok=True)
            with open(os.path.join(root, path), "w", encoding="utf-8") as f:
                f.write(text)
        subprocess.run(["git", "init", "-q", root], check=True)
        subprocess.run(["git", "-C", root, "add", "-f", "--", *[p for p in content if p not in unversioned]], check=True)
        return check(root)[0]


def expect(name, wanted, **kw):
    errors = example(**kw)
    ok = errors == [] if wanted is None else len(errors) == 1 and wanted in errors[0]
    report(ok, f"Selbstprobe, {name}", f"erwartet {wanted or 'kein Befund'}, gemeldet: {errors}")


A = "KettenprobeAUITests"
expect("vollständiger Ordner", None)
expect("Paar ohne Probe", "Paar c.json fehlt", change=(f"{PAIRS}/c.json", "", "{}"))
expect("Paar mit erfundener Probe", "Paar a.json nennt KettenprobeAUITests/testDrei", change=(TABLE, f"| `a.json` | `{A}/testEins`", f"| `a.json` | `{A}/testDrei`"))
expect("Paar mit leerer Begründung", "Paar b.json nennt weder", change=(TABLE, "keine: fährt erst mit der nächsten Fassung", "keine:"))
expect("Paar ohne Datei", "Paar b.json, die Datei", change=(f"{PAIRS}/b.json", "", None))
expect("Probe ohne Gegenprobe", f"Probe {A}/testDrei fehlt", change=(f"{TESTS}/{A}.swift", "func hilfe()", "func testDrei()"))
expect("grüne Gegenprobe ohne Grund", f"Probe {A}/testZwei: Gegenprobe", change=(TABLE, "grün: vergleicht nur Namen", "grün:"))
expect("Gegenprobe ohne Probe", f"nennt {A}/testZwei", change=(f"{TESTS}/{A}.swift", "func testZwei", "func zwei"))
expect("doppelte Zeile", "steht doppelt", change=(TABLE, f"| `{A}/testEins` | rot |", f"| `{A}/testEins` | rot |\n| `{A}/testEins` | rot |"))
expect("fehlendes Bild", "kettenprobe-a-bilder.png", change=(f"{PROOF}/kettenprobe-a-bilder.png", "", None))
expect("Video nicht versioniert", "kettenprobe-a.mp4", unversioned=(f"{PROOF}/kettenprobe-a.mp4",))
expect("leeres Protokoll", "kettenprobe-a-xcuitest.log", change=(f"{PROOF}/kettenprobe-a-xcuitest.log", "l", ""))

# --- Echter Stand ---
errors, summary = check(".")
for e in errors:
    report(False, "echter Stand", e)
if not errors:
    report(True, f"echter Stand: {summary}")
print("---")
print(f"{summary}; {failed} Befunde")
sys.exit(1 if failed else 0)
PY
