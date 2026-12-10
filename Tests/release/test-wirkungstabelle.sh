#!/usr/bin/env bash
# Prüfskript der Tabelle „Angabe → Wirkungstest“ für alle Bereiche und die Erinnerung (#229, AC-32).
# Spec: DOCS/specs/features/feature-229-6-wirkung-sprache.md, Entscheidung 3 (AC-6, AC-7).
#
# Das Soll kommt aus dem Vertrag, nie aus der Tabelle:
#   (a) jeder Name aus DOCS/vertrag/felder.json (im passenden Bereich),
#   (b) jeder Pfad je Lieferart, der in `input` oder einer Variante eines Paars vorkommt (z. B. tracker.levels[].effect).
# Tabelle: DOCS/vertrag/wirkungstabelle.md, Spalten | Angabe | Wirkung | Test | Stand |.
#   Angabe: `<lieferart>.<pfad>`; `alle.<name>` nur für gemeinsame Angaben ohne eigenen Pfad in einem Paar.
#   Test:   Testnamen in Backticks; jeder muss als Funktion (Swift) bzw. Testtitel (Dienst, Prüfer) existieren.
#   Stand:  `belegt` oder `offen, Runde 7`; offen dürfen nur die in AC-47 des Issues genannten Angaben sein.
# Am Ende vier Gegenproben an Wegwerf-Kopien: Das Skript muss jeweils scheitern und die Angabe nennen.
set -u
cd "$(dirname "$0")/../.." || exit 1
exec python3 -I - <<'PY'
import glob, json, os, re, sys

TABLE, FIELDS, PAIRS = "DOCS/vertrag/wirkungstabelle.md", "DOCS/vertrag/felder.json", "Contracts/deliveries/vertrag"
KIND = {"program_create": "program", "breath_create": "breath", "challenge_create": "challenge",
        "tracker_create": "tracker", "reminder_create": "reminder", "exercise_define": "exercise"}
AREA = {"workout": {"program", "exercise"}, "meditation": {"breath"}, "habits": {"challenge", "tracker"},
        "common": {"alle", *KIND.values()}}
# AC-47 des Issues #229, namentlich. Nicht dabei: was AC-32 verlangt (levels[].name, levels[].effect, joker.maxOnHand).
AC47 = {
    "breath.endGong", "exercise.nameEn", "program.rounds",
    "program.steps[].workSeconds", "program.steps[].restSeconds",
    "program.parts[].steps[].workSeconds", "program.parts[].steps[].restSeconds",
    "tracker.answer.note", "tracker.answer.min", "tracker.answer.max", "tracker.rhythm.times",
    "tracker.answer.goal.trackerId", "tracker.answer.goal.minutes",
    "challenge.stages[].content.goal.trackerId", "challenge.stages[].content.goal.minutes",
    "challenge.title", "challenge.symbol", "tracker.mode", "tracker.joker", "tracker.dayStartHour", "tracker.dailyGoal",
    "reminder.title", "reminder.lookbackHours", "reminder.target",
    # Am 2026-12-10 nach der Gegenprüfung in AC-47 des Issues ergänzt: kein Test ändert genau diese Angabe.
    "breath.holdInSeconds", "breath.exhaleSeconds", "breath.holdOutSeconds",
    "breath.sections[].inhaleSeconds", "breath.sections[].holdInSeconds",
    "tracker.levels[].icon", "tracker.joker.earnEveryDays", "reminder.why",
    "breath.sections[].exhaleSeconds", "program.parts[].steps[].exerciseId", "program.parts[].steps[].bothSides", "exercise.why",
}


def changed(value, change):
    out = json.loads(json.dumps(value))
    *way, last_key = change["path"].split(".")
    node = out
    step = lambda n, k: int(k) if isinstance(n, list) else k
    for k in way:
        node = node[step(node, k)]
    if change.get("remove") is True:
        node.pop(step(node, last_key))
    else:
        node[step(node, last_key)] = change["value"]
    return out


def walk(value, path, out):
    if isinstance(value, dict):
        for k, v in value.items():
            out.add(f"{path}.{k}")
            walk(v, f"{path}.{k}", out)
    elif isinstance(value, list):
        for v in value:
            walk(v, f"{path}[]", out)


def pair_paths():
    paths = set()
    for file in sorted(glob.glob(f"{PAIRS}/*.json")):
        d = json.load(open(file, encoding="utf8"))
        kind, inputs = KIND[d["tool"]], {None: d["input"]}
        for v in d.get("variants", []):
            inputs[v["name"]] = changed(inputs[v.get("base")], v["change"])
        for value in inputs.values():
            walk(value, kind, paths)
    return paths


def known_tests():
    names = set()
    for folder in ("LeanHealthTimerTests", "LeanHealthTimerUITests"):
        for file in glob.glob(f"{folder}/**/*.swift", recursive=True):
            names |= set(re.findall(r"^\s*(?:@\w+\s+)*func (test\w+)\(", open(file, encoding="utf8").read(), re.M))
    for file in glob.glob("server/test/*.test.ts") + glob.glob("Contracts/validator/test/**/*.test.*", recursive=True):
        for _, title in re.findall(r"^\s*(?:test|it)\(\s*([\"'`])(.+?)\1\s*,", open(file, encoding="utf8").read(), re.M):
            names |= {title, title.split(":")[0] if title.startswith("test") else title}
    return names


def rows_of(text):
    rows = []
    for line in text.splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if line.startswith("|") and re.fullmatch(r"`[a-z]+\.[^`]+`", cells[0]):
            rows.append(cells)
    return rows


def last(path):
    return path.split(".")[-1].replace("[]", "")


def problems(rows, fields, paths, tests):
    bad, seen = [], set()
    for cells in rows:
        key = cells[0].strip("`")
        if len(cells) != 4 or not all(cells):
            bad.append(f"{key}: Zeile braucht vier gefüllte Spalten")
            continue
        if key in seen:
            bad.append(f"{key}: Zeile doppelt")
        seen.add(key)
        kind = key.split(".")[0]
        if kind not in AREA["common"]:
            bad.append(f"{key}: Lieferart {kind} unbekannt")
        if not any(f["name"] == last(key) for f in fields):
            bad.append(f"{key}: steht nicht in felder.json (Zeile veraltet)")
        if kind == "alle" and any(last(p) == last(key) for p in paths):
            bad.append(f"{key}: hat Pfade in den Paaren, braucht Zeilen je Lieferart")
        named = re.findall(r"`([^`]+)`", cells[2])
        for name in named:
            if name not in tests and name.split("/")[-1] not in tests:
                bad.append(f"{key}: Test „{name}“ gibt es nicht")
        if cells[3] == "belegt":
            if not named:
                bad.append(f"{key}: belegt ohne Testnamen")
        elif cells[3] != "offen, Runde 7":
            bad.append(f"{key}: Stand „{cells[3]}“ ist weder „belegt“ noch „offen, Runde 7“")
        elif key not in AC47:
            bad.append(f"{key}: offen, steht aber nicht in AC-47")
    for path in sorted(paths):
        if path not in seen:
            bad.append(f"{path}: keine Zeile (kommt in einem Paar vor)")
    for f in fields:
        if not any(last(k) == f["name"] and k.split(".")[0] in AREA[f["area"]] for k in seen):
            bad.append(f"{f['name']}: keine Zeile im Bereich {f['area']} (steht in felder.json)")
    return bad


failed = 0


def report(ok, text):
    global failed
    failed += 0 if ok else 1
    print(("ok   " if ok else "FAIL ") + text)


fields = json.load(open(FIELDS, encoding="utf8"))["fields"]
paths, tests = pair_paths(), known_tests()
rows = rows_of(open(TABLE, encoding="utf8").read()) if os.path.exists(TABLE) else []
report(os.path.exists(TABLE), f"Tabelle {TABLE} vorhanden")
bad = problems(rows, fields, paths, tests)
for line in bad:
    report(False, line)
checked = len(paths | {c[0].strip("`") for c in rows})
report(checked > 67, f"geprüfte Angaben: {checked} ({len(paths)} Pfade aus Paaren, {len(fields)} Namen aus felder.json, {len(rows)} Zeilen)")
offen = [c[0].strip("`") for c in rows if c[-1].startswith("offen")]
print(f"     offen (Runde 7): {len(offen)}" + (": " + ", ".join(offen) if offen else ""))


# Gegenproben (AC-7): je ein Fehler an einer Kopie; erwartet wird eine neue Meldung, die diese Angabe nennt.
def probe(what, angabe, rows2, fields2):
    new = [p for p in problems(rows2, fields2, paths, tests) if p not in bad and p.startswith(angabe + ":")]
    report(bool(new), f"Gegenprobe {what}: {new[0] if new else 'nicht bemerkt'}")


def copy():
    return [list(c) for c in rows]


KEY = "tracker.levels[].effect"
index = next((i for i, c in enumerate(rows) if c[0].strip("`") == KEY), None)
if index is None:
    report(False, f"Gegenproben brauchen die Zeile {KEY}")
else:
    probe("Zeile fehlt", KEY, [c for i, c in enumerate(copy()) if i != index], fields)
    invented = copy()
    invented[index][2] = "`testGibtEsNichtErfunden`"
    probe("Testname erfunden", KEY, invented, fields)
    probe("Feld nur in felder.json", "nurImVertrag", copy(), fields + [{"name": "nurImVertrag", "area": "habits"}])
    unfinished = copy()
    unfinished[index][3] = "offen, Runde 7"
    probe("offen ohne AC-47", KEY, unfinished, fields)

print("ALLE PRÜFUNGEN BESTANDEN" if failed == 0 else f"{failed} Prüfung(en) fehlgeschlagen")
sys.exit(1 if failed else 0)
PY
