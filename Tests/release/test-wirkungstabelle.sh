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
#   Stand:  `belegt` oder `Vermerk: <Grund>` (Grund mindestens 20 Zeichen); `offen` ist nicht mehr zulässig (Runde 7, AC-1).
#   Jede der 37 AC-47-Angaben (36 bisher offene plus `reminder.withdraw`) braucht eine Zeile. Steht sie auf `belegt`, liegt
#   in einem Paar unter Contracts/deliveries/vertrag/ eine Variante mit genau diesem change.path (Ablehnungen: eine
#   Variante mit dem abgelehnten Wert; `reminder.withdraw`: ein Paar mit `withdraw`). Spec: DOCS/specs/fast/feat-229-runde7-abdeckung-paare.md.
# Am Ende Gegenproben an Wegwerf-Kopien: Das Skript muss jeweils scheitern und die Angabe nennen.
set -u
cd "$(dirname "$0")/../.." || exit 1
exec python3 -I - <<'PY'
import glob, json, os, re, sys

TABLE, FIELDS, PAIRS = "DOCS/vertrag/wirkungstabelle.md", "DOCS/vertrag/felder.json", "Contracts/deliveries/vertrag"
KIND = {"program_create": "program", "breath_create": "breath", "challenge_create": "challenge",
        "tracker_create": "tracker", "reminder_create": "reminder", "exercise_define": "exercise",
        "meditation_text_set": "meditationText"}  # #396
AREA = {"workout": {"program", "exercise"}, "meditation": {"breath", "meditationText"}, "habits": {"challenge", "tracker"},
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
    # Runde 7 (AC-1): Rücknahme einer Erinnerung, bisher ohne Zeile.
    "reminder.withdraw",
}
assert len(AC47) == 37, len(AC47)
# Ablehnungen: Der Dienst nimmt den Wert nicht an, eine Variante mit dem Wert kann es im Paar nicht geben (jede Variante ist
# eine gültige Lieferung). Belegt ist die Angabe durch einen Diensttest, der genau diesen Wert aus der Eingabe eines Paars
# ändert (Aufruf `pair(`, `inputOf(`, `inputOfVariant(` oder `variantInput(`) und den Feldpfad nennt.
REJECTED = {
    "tracker.answer.min": "/items/0/answer/min",
    "tracker.answer.max": "/items/0/answer/max",
    "tracker.joker.earnEveryDays": "/items/0/joker/earnEveryDays",
}
PAIR_CALL = re.compile(r"\b(pair|inputOf|inputOfVariant|variantInput|trackerInputFrom)\(")
NO_FIELD = {"reminder.withdraw"}  # keine Angabe der Lieferung, sondern ein Werkzeug (item_withdraw)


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


def variant_paths():
    """Normalisierte Pfade aller Varianten (`<lieferart>.<pfad>`), dazu Paare mit `withdraw`."""
    normal = set()
    for file in sorted(glob.glob(f"{PAIRS}/*.json")):
        d = json.load(open(file, encoding="utf8"))
        kind = KIND[d["tool"]]
        if "withdraw" in d:
            normal.add(f"{kind}.withdraw")
        for v in d.get("variants", []):
            normal.add(kind + "." + re.sub(r"\.\d+", "[]", v["change"]["path"]))
    return normal


def server_blocks():
    """Titel -> Quelltext des Diensttests (bis zum nächsten `test(` am Zeilenanfang)."""
    blocks = {}
    for file in glob.glob("server/test/*.test.ts"):
        text = open(file, encoding="utf8").read()
        parts = re.split(r"^(?=test\()", text, flags=re.M)
        for part in parts:
            m = re.match(r"test\(\s*([\"'`])(.+?)\1", part)
            if m:
                blocks[m.group(2)] = part
    return blocks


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
        if line.startswith("|") and re.fullmatch(r"`[a-z][a-zA-Z]*\.[^`]+`", cells[0]):
            rows.append(cells)
    return rows


def last(path):
    return path.split(".")[-1].replace("[]", "")


def problems(rows, fields, paths, tests, variants):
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
        if key not in NO_FIELD and not any(f["name"] == last(key) for f in fields):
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
            if key in REJECTED:
                blocks = [server_blocks().get(n, "") for n in named]
                if not any(PAIR_CALL.search(b) and REJECTED[key] in b for b in blocks):
                    bad.append(f"{key}: belegt, aber kein Diensttest in der Spalte Test ändert den Wert aus einem Paar und nennt {REJECTED[key]}")
            elif key in AC47 and key not in variants:
                bad.append(f"{key}: belegt, aber keine Variante mit change.path {key} (reminder.withdraw: Paar mit withdraw)")
        elif cells[3].startswith("Vermerk:"):
            if len(cells[3][len("Vermerk:"):].strip()) < 20:
                bad.append(f"{key}: Vermerk braucht einen Grund von mindestens 20 Zeichen")
            if not named:
                bad.append(f"{key}: Vermerk ohne Testnamen in der Spalte Test")
        else:
            bad.append(f"{key}: Stand „{cells[3]}“ ist weder „belegt“ noch „Vermerk: <Grund>“ (offen ist nicht mehr zulässig)")
    for key in sorted(AC47):
        if key not in seen:
            bad.append(f"{key}: keine Zeile (AC-47 verlangt sie)")
    for path in sorted(paths):
        if path not in seen and path not in AC47:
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
paths, tests, variants = pair_paths(), known_tests(), variant_paths()
rows = rows_of(open(TABLE, encoding="utf8").read()) if os.path.exists(TABLE) else []
report(os.path.exists(TABLE), f"Tabelle {TABLE} vorhanden")
bad = problems(rows, fields, paths, tests, variants)
for line in bad:
    report(False, line)
checked = len(paths | {c[0].strip("`") for c in rows})
report(checked > 67, f"geprüfte Angaben: {checked} ({len(paths)} Pfade aus Paaren, {len(fields)} Namen aus felder.json, {len(rows)} Zeilen)")
offen = [c[0].strip("`") for c in rows if c[-1].startswith("offen")]
print(f"     offen: {len(offen)}" + (": " + ", ".join(offen) if offen else ""))


# Gegenproben (AC-7): je ein Fehler an einer Kopie; erwartet wird eine neue Meldung, die diese Angabe nennt.
def probe(what, angabe, rows2, fields2, variants2=None):
    v2 = variants if variants2 is None else variants2
    new = [p for p in problems(rows2, fields2, paths, tests, v2) if p not in bad and p.startswith(angabe + ":")]
    report(bool(new), f"Gegenprobe {what}: {new[0] if new else 'nicht bemerkt'}")


def copy():
    return [list(c) for c in rows]


def row_index(key):
    return next((i for i, c in enumerate(rows) if c[0].strip("`") == key), None)


KEY = "tracker.levels[].effect"
index = row_index(KEY)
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
    probe("offen (nicht mehr zulässig)", KEY, unfinished, fields)

# Runde 7: belegte AC-47-Angabe ohne Variante und Vermerk ohne Grund (Wegwerf-Kopien der Zeile tracker.dailyGoal).
AKEY = "tracker.dailyGoal"
aindex = row_index(AKEY)
if aindex is None:
    report(False, f"Gegenproben brauchen die Zeile {AKEY}")
else:
    belegt = copy()
    belegt[aindex][3] = "belegt"
    probe("belegt ohne Variante", AKEY, belegt, fields, variants - {AKEY})
    vermerk = copy()
    vermerk[aindex][3] = "Vermerk: kurz"
    probe("Vermerk ohne Grund", AKEY, vermerk, fields)

print("ALLE PRÜFUNGEN BESTANDEN" if failed == 0 else f"{failed} Prüfung(en) fehlgeschlagen")
sys.exit(1 if failed else 0)
PY
