#!/bin/bash
# Datenschutz-Manifeste (#336): Inhalt (AC-1), Abgleich mit dem Quelltext (AC-2), Archivprüfung und ihr Einbau in den
# Upload (AC-3), Vorlage für die Store-Angaben (AC-5). Ohne Netz und ohne echtes xcodebuild (nur als Attrappe).
# Aufruf: ./Tests/release/test-336-datenschutz-manifest.sh   (Exit 0 = alles grün)
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
TMP_336="$(mktemp -d "${TMPDIR:-/tmp}/test-336.XXXXXX")" || exit 1
trap 'rm -rf "$TMP_336"' EXIT
export TMP_336
python3 - <<'PY'
import json, os, plistlib, re, shutil, subprocess, sys

TMP = os.environ["TMP_336"]
PBX = "Meditationstimer.xcodeproj/project.pbxproj"
PRUEFER = "Scripts/pruefe-datenschutz-archiv.sh"
UPLOAD = "Scripts/testflight-upload.sh"
VORLAGE = "DOCS/store/datenschutzangaben.md"
ENTWURF = "DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md"
NAME = "PrivacyInfo.xcprivacy"
MANIFESTE = {"App": f"Meditationstimer iOS/{NAME}", "Widget": f"MeditationstimerWidget/{NAME}",
             "Watch": f"Meditationstimer Watch App/{NAME}"}
TARGETS = {"App": "Lean Health Timer", "Widget": "MeditationstimerWidgetExtension", "Watch": "Meditationstimer Watch App"}
TYP = "NSPrivacyCollectedDataType"
API = "NSPrivacyAccessedAPICategory"
ZWECK = "NSPrivacyCollectedDataTypePurposeAppFunctionality"
DATENTYPEN = {"User ID": "UserID", "Device ID": "DeviceID", "Health": "Health", "Fitness": "Fitness",
              "Other User Content": "OtherUserContent", "Other Diagnostic Data": "OtherDiagnosticData"}
gut = schlecht = 0


def melde(ok, text, detail=""):
    global gut, schlecht
    if ok:
        gut += 1
        print(f"PASS: {text}")
    else:
        schlecht += 1
        print(f"FAIL: {text}" + (f" — {detail}" if detail else ""))


def lies(pfad):
    try:
        with open(pfad, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return None


def lade(pfad):
    """(Inhalt, "") oder (None, Grund)."""
    if not os.path.isfile(pfad):
        return None, f"{pfad} fehlt"
    try:
        with open(pfad, "rb") as f:
            d = plistlib.load(f)
    except Exception as e:
        return None, f"{pfad} nicht lesbar: {e}"
    return (d, "") if isinstance(d, dict) else (None, f"{pfad}: oberste Ebene ist kein Dictionary")


def eintraege(d, schluessel):
    liste = (d or {}).get(schluessel)
    return [e for e in liste if isinstance(e, dict)] if isinstance(liste, list) else []


def apis(d):
    return [(e.get("NSPrivacyAccessedAPIType"), e.get("NSPrivacyAccessedAPITypeReasons"))
            for e in eintraege(d, "NSPrivacyAccessedAPITypes")]


# --- AC-1: Inhalt der drei Manifeste ---------------------------------------------------------------------------------
inhalt = {}
for ziel, pfad in MANIFESTE.items():
    d, grund = lade(pfad)
    inhalt[ziel] = d
    lint = d is not None and subprocess.run(["plutil", "-lint", pfad], capture_output=True).returncode == 0
    melde(lint, f"AC-1 {ziel}: Manifest vorhanden und gültig", grund or "plutil -lint scheitert")
    d = d or {}
    melde(d.get("NSPrivacyTracking") is False, f"AC-1 {ziel}: NSPrivacyTracking ist echter Bool false",
          grund or repr(d.get("NSPrivacyTracking")))
    melde(d.get("NSPrivacyTrackingDomains") == [], f"AC-1 {ziel}: NSPrivacyTrackingDomains ist leer",
          grund or repr(d.get("NSPrivacyTrackingDomains")))
    roh = d.get("NSPrivacyCollectedDataTypes")
    if ziel == "App":
        liste = eintraege(d, "NSPrivacyCollectedDataTypes")
        ist = [str(e.get(TYP)) for e in liste]
        soll = [TYP + k for k in DATENTYPEN.values()]
        melde(isinstance(roh, list) and len(roh) == len(soll) and sorted(ist) == sorted(soll),
              "AC-1 App: genau die sechs Datentypen, keine Dubletten", grund or f"gefunden: {ist}")
        for t in soll:
            e = next((x for x in liste if x.get(TYP) == t), None)
            melde(e is not None and e.get(TYP + "Linked") is True and e.get(TYP + "Tracking") is False
                  and e.get(TYP + "Purposes") == [ZWECK],
                  f"AC-1 App: {t} verknüpft, kein Tracking, Zweck nur App Functionality",
                  grund or ("fehlt" if e is None else repr(e)))
    else:
        melde(roh == [], f"AC-1 {ziel}: keine gesammelten Daten (leere Liste)", grund or repr(roh))
    api = d.get("NSPrivacyAccessedAPITypes")
    if ziel == "Widget":
        melde(api == [], "AC-1 Widget: keine begründungspflichtigen Schnittstellen (leere Liste)", grund or repr(api))
    else:
        melde(api == [{"NSPrivacyAccessedAPIType": API + "UserDefaults", "NSPrivacyAccessedAPITypeReasons": ["CA92.1"]}],
              f"AC-1 {ziel}: genau UserDefaults mit Grund CA92.1", grund or repr(api))

# --- AC-2: Quelltext gegen Manifest ----------------------------------------------------------------------------------
# Symbole: developer.apple.com, „Describing use of required reason API“ / NSPrivacyAccessedAPIType (Stand 2026-12-20).
# member = Eigenschaft (nur nach einem Punkt, sonst schlüge jede eigene Variable gleichen Namens an),
# dazu die Swift-Eigenschaften (URLResourceValues) und NSDictionary-Methoden, die dieselben Werte ohne Schlüssel liefern;
# funktion = freie C-Funktion, typ = Typname. AppStorage steht nicht in der Liste, ist aber UserDefaults in SwiftUI.
SYMBOLE = {
    "FileTimestamp": {"member": ["creationDate", "modificationDate", "fileModificationDate", "contentModificationDateKey",
                                 "creationDateKey", "contentModificationDate", "fileCreationDate"],
                      "funktion": ["getattrlist", "getattrlistbulk", "fgetattrlist", "stat", "fstat", "fstatat", "lstat",
                                   "getattrlistat"]},
    "SystemBootTime": {"member": ["systemUptime"], "funktion": ["mach_absolute_time"]},
    "DiskSpace": {"member": ["volumeAvailableCapacityKey", "volumeAvailableCapacityForImportantUsageKey",
                             "volumeAvailableCapacityForOpportunisticUsageKey", "volumeTotalCapacityKey",
                             "systemFreeSize", "systemSize", "volumeAvailableCapacity",
                             "volumeAvailableCapacityForImportantUsage", "volumeAvailableCapacityForOpportunisticUsage",
                             "volumeTotalCapacity"],
                  "funktion": ["statfs", "statvfs", "fstatfs", "fstatvfs", "getattrlist", "fgetattrlist", "getattrlistat"]},
    "ActiveKeyboards": {"member": ["activeInputModes"]},
    "UserDefaults": {"typ": ["UserDefaults", "AppStorage"]},
}
MUSTER = {"member": r"\.\s*{}\b", "typ": r"\b{}\b",
          "funktion": r"(?:(?<![.\w])(?<!func )|(?<=Darwin\.)|(?<=Foundation\.)){}\s*\("}
BEISPIEL = {"member": "let x = wert.{}", "typ": "let x = {}.self", "funktion": "let x = {}(a, b)"}


def nur_code(q):
    """Swift ohne Kommentare und String-Inhalte; Code in \\(…) bleibt stehen."""
    aus, i, n = [], 0, len(q)
    stapel = []  # offene Interpolationen: [Klammertiefe, Anführung, Rauten]

    def text(i, anf, raute):
        """Liest String-Inhalt ab i; liefert (Position, Interpolation beginnt?)."""
        ende, flucht = anf + raute, "\\" + raute
        while i < n:
            if q.startswith(ende, i):
                return i + len(ende), False
            if q.startswith(flucht, i):
                i += len(flucht)
                if q.startswith("(", i):
                    return i + 1, True
                i += 1
            elif anf == '"' and q[i] == "\n":
                return i, False
            else:
                i += 1
        return i, False

    while i < n:
        if q.startswith("//", i):
            j = q.find("\n", i)
            i = n if j < 0 else j
            continue
        if q.startswith("/*", i):
            tiefe, i = 1, i + 2
            while i < n and tiefe:
                if q.startswith("/*", i):
                    tiefe, i = tiefe + 1, i + 2
                elif q.startswith("*/", i):
                    tiefe, i = tiefe - 1, i + 2
                else:
                    i += 1
            aus.append(" ")
            continue
        m = re.compile(r'(#*)("""|")').match(q, i)
        if m:
            raute, anf = m.groups()
            i, innen = text(m.end(), anf, raute)
            aus.append(" ")
            if innen:
                stapel.append([1, anf, raute])
            continue
        if stapel and q[i] in "()":
            stapel[-1][0] += 1 if q[i] == "(" else -1
            if stapel[-1][0] == 0:
                _, anf, raute = stapel.pop()
                i, innen = text(i + 1, anf, raute)
                aus.append(" ")
                if innen:
                    stapel.append([1, anf, raute])
                continue
        aus.append(q[i])
        i += 1
    return "".join(aus)


def suche(quellen):
    """Kategorie -> Fundstellen „Datei (Symbol)“."""
    funde = {}
    for pfad in quellen:
        code = nur_code(lies(pfad) or "")
        for kat, arten in SYMBOLE.items():
            for art, namen in arten.items():
                for s in namen:
                    if re.search(MUSTER[art].format(s), code):
                        funde.setdefault(kat, []).append(f"{pfad} ({s})")
    return funde


def vergleiche(funde, d):
    """Abweichungen zwischen Fundstellen und Manifest, in beide Richtungen."""
    erklaert = {t: g for t, g in apis(d)}
    fehler = [f"{k} benutzt, aber ohne Grund im Manifest: {orte[0]}" for k, orte in funde.items()
              if not erklaert.get(API + k)]
    return fehler + [f"{t} im Manifest, aber im Code nicht benutzt" for t in erklaert
                     if str(t)[len(API):] not in funde]


def dateien_der_ziele():
    """Dateien je Ziel laut Projektdatei: Quellenphase, eigene Ordner ohne Ausnahmen, Ausnahmen fremder Ordner."""
    roh = subprocess.run(["plutil", "-convert", "json", "-o", "-", PBX], capture_output=True)
    if roh.returncode:
        return {}
    proj = json.loads(roh.stdout)
    o = proj["objects"]
    pfade = {}

    def gehe(gid, basis):
        g = o[gid]
        pfade[gid] = os.path.join(basis, g.get("path", ""))
        for c in g.get("children", []):
            gehe(c, pfade[gid])

    gehe(o[proj["rootObject"]]["mainGroup"], "")
    ordner = {k: v for k, v in o.items() if v["isa"] == "PBXFileSystemSynchronizedRootGroup"}
    ergebnis = {}
    for tid, t in o.items():
        if t["isa"] != "PBXNativeTarget":
            continue
        dateien = set()
        for phase in (o[p] for p in t["buildPhases"]):
            if phase["isa"] == "PBXSourcesBuildPhase":
                dateien |= {pfade[o[b]["fileRef"]] for b in phase["files"] if "fileRef" in o[b]}
        for gid, g in ordner.items():
            ausnahmen = {os.path.join(pfade[gid], f) for e in g.get("exceptions", []) if o[e].get("target") == tid
                         for f in o[e].get("membershipExceptions", [])}
            if gid in t.get("fileSystemSynchronizedGroups", []):
                alle = {os.path.join(w, f) for w, _, fs in os.walk(pfade[gid]) for f in fs}
                dateien |= alle - ausnahmen
            else:
                dateien |= ausnahmen
        ergebnis[t["name"]] = dateien
    return ergebnis


ziele = dateien_der_ziele()
quellen = {z: sorted(f for f in ziele.get(t, ()) if f.endswith(".swift")) for z, t in TARGETS.items()}
# Belege für die Zuordnung: geteilte Datei, Services und Ausnahme werden richtig aufgelöst.
for ziel, drin, nicht in (
        ("App", "Services/AmbientSoundPlayer.swift", "Services/RuntimeSessionHelper.swift"),
        ("Widget", "Meditationstimer iOS/MeditationActivityAttributes.swift", "MeditationstimerWidget/MeditationActivityAttributes.swift"),
        ("Watch", "Services/HealthKitManager.swift", "Services/AmbientSoundPlayer.swift")):
    q = quellen[ziel]
    fehlend = [f for f in q if not os.path.isfile(f)]
    melde(drin in q and nicht not in q and not fehlend,
          f"AC-2 {ziel}: {len(q)} Quellen laut Projektdatei, mit {drin}, ohne {nicht}", f"nicht auf der Platte: {fehlend}")
for ziel, pfad in MANIFESTE.items():
    melde(pfad in ziele.get(TARGETS[ziel], ()), f"AC-2 {ziel}: Manifest gehört laut Projektdatei zum Ziel {TARGETS[ziel]}",
          f"{pfad} fehlt oder ist ausgenommen")
    funde = suche(quellen[ziel])
    abw = vergleiche(funde, inhalt[ziel])
    stand = ", ".join(f"{k}: {len(v)} Fundstellen" for k, v in funde.items()) or "nichts"
    melde(bool(quellen[ziel]) and inhalt[ziel] is not None and not abw,
          f"AC-2 {ziel}: Code und Manifest nennen dieselben Schnittstellen (Code: {stand})",
          "; ".join(([] if inhalt[ziel] is not None else [f"{pfad} fehlt oder ist ungültig"]) + abw))

# Gegenproben: Die Suche schlägt bei jedem Symbol an, aber nicht in Kommentaren und Strings.
probe = os.path.join(TMP, "Probe.swift")


def schreibe(text):
    with open(probe, "w", encoding="utf-8") as f:
        f.write(text)


alle_beispiele = []
for kat, arten in SYMBOLE.items():
    stumm = []
    for art, namen in arten.items():
        for s in namen:
            zeile = BEISPIEL[art].format(s)
            alle_beispiele.append(zeile)
            schreibe(zeile + "\n")
            if not any(f"({s})" in ort for ort in suche([probe]).get(kat, [])):
                stumm.append(s)
    melde(not stumm, f"AC-2 Gegenprobe: {kat} wird in künstlicher Quelle gefunden", f"nicht erkannt: {stumm}")
block = "\n".join(alle_beispiele)
schreibe("\n".join("// " + z for z in alle_beispiele) + f"\n/* außen /* innen */\n{block}\n*/\n"
         + "\n".join(f'let s = "\\"{z}"' for z in alle_beispiele) + f'\nlet m = """\n{block}\n"""\nlet r = #"a"{alle_beispiele[0]}"#\n'
         + "let volumeFactor = 1\nlet creationDate = 2\nobjekt.stat(1)\n")
melde(suche([probe]) == {}, "AC-2 Gegenprobe: Kommentare, Strings und eigene Namen schlagen nicht an", str(suche([probe])))
schreibe('let s = "a \\(f("b", UserDefaults.standard)) c" // Ende\nlet t = x.systemUptime\n')
melde(set(suche([probe])) == {"UserDefaults", "SystemBootTime"}, "AC-2 Gegenprobe: Code in einer String-Interpolation und danach zählt",
      str(suche([probe])))
for kat, namen in (("FileTimestamp", ["creationDate", "contentModificationDate"]),
                   ("DiskSpace", ["volumeAvailableCapacity", "volumeAvailableCapacityForImportantUsage",
                                  "volumeAvailableCapacityForOpportunisticUsage", "volumeTotalCapacity"])):
    stumm = []
    for s in namen:
        schreibe(f"let werte = try url.resourceValues(forKeys: schluessel)\nlet x = werte.{s}\n")
        if suche([probe]) != {kat: [f"{probe} ({s})"]}:
            stumm.append(s)
    melde(not stumm, f"AC-2 Gegenprobe: {kat} über die Swift-Eigenschaft ohne Schlüssel wird gefunden", f"nicht erkannt: {stumm}")
schreibe("let x = ProcessInfo.processInfo.systemUptime\n")
leer = {"NSPrivacyAccessedAPITypes": []}
nur_ud = {"NSPrivacyAccessedAPITypes": [{"NSPrivacyAccessedAPIType": API + "UserDefaults", "NSPrivacyAccessedAPITypeReasons": ["CA92.1"]}]}
melde(len(vergleiche(suche([probe]), leer)) == 1, "AC-2 Gegenprobe: benutzte Schnittstelle ohne Grund fällt auf")
melde(len(vergleiche({}, nur_ud)) == 1, "AC-2 Gegenprobe: erklärte, aber unbenutzte Schnittstelle fällt auf")

# --- AC-3: Archivprüfung ---------------------------------------------------------------------------------------------
APP = "Products/Applications/Lean Health Timer.app"
IM_ARCHIV = {"App": APP, "Widget": f"{APP}/PlugIns/MeditationstimerWidgetExtension.appex",
             "Watch": f"{APP}/Watch/Meditationstimer Watch App.app"}


def archiv(name, watch):
    """Nachgebautes Archiv mit den Manifesten des Quellstands (fehlt eines, ein leeres als Platzhalter)."""
    wurzel = os.path.join(TMP, name + ".xcarchive")
    for ziel, ort in IM_ARCHIV.items():
        if ziel == "Watch" and not watch:
            continue
        os.makedirs(os.path.join(wurzel, ort))
        ziel_datei = os.path.join(wurzel, ort, NAME)
        if os.path.isfile(MANIFESTE[ziel]):
            shutil.copyfile(MANIFESTE[ziel], ziel_datei)
        else:
            with open(ziel_datei, "wb") as f:
                plistlib.dump({}, f)
    with open(os.path.join(wurzel, APP, "Info.plist"), "wb") as f:
        plistlib.dump({"CFBundleVersion": "8", "CFBundleShortVersionString": "3.2.1", "HHClaudeEnabled": True}, f)
    return wurzel


def manifest_in(wurzel, ziel):
    return os.path.join(wurzel, IM_ARCHIV[ziel], NAME)


def aendere(pfad, ziel):
    """Gültige plist, aber anderer Inhalt: je Ziel an einer anderen Stelle."""
    d = lade(pfad)[0] or {}
    if ziel == "App":
        d["NSPrivacyCollectedDataTypes"] = d.get("NSPrivacyCollectedDataTypes", [])[:-1] or [{TYP: TYP + "Name"}]
    elif ziel == "Widget":
        d["NSPrivacyTracking"] = True
    else:
        d["NSPrivacyAccessedAPITypes"] = [{"NSPrivacyAccessedAPIType": API + "UserDefaults",
                                           "NSPrivacyAccessedAPITypeReasons": ["1C8F.1"]}]
    with open(pfad, "wb") as f:
        plistlib.dump(d, f)


def pruefe(pfad):
    """(Exit-Code, Ausgabe); ohne ausführbares Prüfskript (None, Grund)."""
    if not os.access(PRUEFER, os.X_OK):
        return None, f"{PRUEFER} fehlt oder ist nicht ausführbar"
    try:
        r = subprocess.run([os.path.abspath(PRUEFER), pfad], capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired) as e:
        return None, str(e)
    return r.returncode, r.stdout + r.stderr


def zeige(code, aus):
    return aus if code is None else f"Exit {code}: {aus.strip()[-300:]}"


gueltig = {}
for watch, wort in ((False, "nein"), (True, "ja")):
    code, aus = pruefe(archiv(f"gut-{wort}", watch))
    gueltig[watch] = code == 0
    melde(code == 0, f"AC-3 Archiv vollständig, Watch-App {wort}: Exit 0", zeige(code, aus))
    melde(code == 0 and f"Watch-App enthalten: {wort}" in aus, f"AC-3 Ausgabe nennt „Watch-App enthalten: {wort}“", zeige(code, aus))


def negativ(name, wurzel, watch):
    """Zählt nur, wenn dasselbe Archiv ohne den Fehler besteht; 126/127 heißt, das Skript lief nicht."""
    code, aus = pruefe(wurzel)
    melde(gueltig[watch] and code not in (None, 0, 126, 127), f"AC-3 {name}: Exit ungleich 0",
          zeige(code, aus) + ("" if gueltig[watch] else " (Gutfall besteht nicht)"))


for ziel in MANIFESTE:
    w = ziel == "Watch"
    a = archiv(f"ohne-{ziel}", w)
    os.remove(manifest_in(a, ziel))
    negativ(f"Manifest fehlt ({ziel})", a, w)
    a = archiv(f"anders-{ziel}", w)
    aendere(manifest_in(a, ziel), ziel)
    negativ(f"Manifest weicht vom Quellstand ab ({ziel})", a, w)
a = archiv("binaer", True)
for ziel in MANIFESTE:
    d = lade(manifest_in(a, ziel))[0]
    with open(manifest_in(a, ziel), "wb") as f:
        plistlib.dump(d or {}, f, fmt=plistlib.FMT_BINARY)
code, aus = pruefe(a)
melde(code == 0, "AC-3 binäre Manifeste mit gleichem Inhalt: Exit 0", zeige(code, aus))
a = archiv("ohne-widget-buendel", False)
shutil.rmtree(os.path.join(a, APP, "PlugIns"))
negativ("Widget fehlt im Archiv", a, False)
a = archiv("ohne-app-buendel", False)
shutil.rmtree(os.path.join(a, APP))
negativ("App fehlt im Archiv", a, False)
negativ("Archiv fehlt", os.path.join(TMP, "gibt-es-nicht.xcarchive"), False)

# --- AC-3: Einbau in den Upload --------------------------------------------------------------------------------------
# Befehle ohne Kommentarzeilen, Fortsetzungszeilen zusammengezogen.
skript = lies(UPLOAD) or ""
befehle = re.sub(r"\\\n\s*", " ", "\n".join(z for z in skript.splitlines() if not z.lstrip().startswith("#"))).splitlines()


def stelle(muster):
    return next((i for i, b in enumerate(befehle) if re.search(muster, b)), None)


i_archiv, i_pruef, i_export = (stelle(m) for m in (r"xcodebuild .* archive\s*$", re.escape(os.path.basename(PRUEFER)),
                                                   r"xcodebuild .*-exportArchive"))
melde(None not in (i_archiv, i_pruef, i_export) and i_archiv < i_pruef < i_export,
      "AC-3 Upload-Skript prüft nach dem Archivieren und vor -exportArchive",
      f"Zeilenfolge: Archiv {i_archiv}, Prüfung {i_pruef}, Export {i_export}")
aufruf = befehle[i_pruef].strip() if i_pruef is not None else ""
melde(bool(aufruf) and not re.search(r"[|&;]|^(if|while|until|!)\s|^[A-Za-z_]+=|^(echo|local)\b", aufruf)
      and bool(re.search(r"\$\{?ARCHIVE\b", aufruf)) and not any(re.search(r"set \+\w*e|trap .*ERR", b) for b in befehle),
      "AC-3 Aufruf mit $ARCHIVE, Fehler wird nicht abgefangen", aufruf or f"kein Aufruf von {PRUEFER}")


def upload(name, quelle):
    """Fährt eine Kopie des Upload-Skripts mit xcodebuild-Attrappe; liefert (Exit, Export aufgerufen?, Ausgabe)."""
    repo, bin_ = os.path.join(TMP, name, "repo"), os.path.join(TMP, name, "bin")
    os.makedirs(os.path.join(repo, "Scripts"))
    os.makedirs(bin_)
    for p in [UPLOAD, PRUEFER, *MANIFESTE.values()]:
        if os.path.isfile(p):
            os.makedirs(os.path.dirname(os.path.join(repo, p)), exist_ok=True)
            shutil.copy(p, os.path.join(repo, p))
    icon = os.path.join(repo, "Scripts/pruefe-appicon.sh")  # Icon-Prüfung (#413) ist hier nicht Gegenstand
    with open(icon, "w", encoding="utf-8") as f:
        f.write("#!/bin/bash\nexit 0\n")
    os.chmod(icon, 0o755)
    attrappe = os.path.join(bin_, "xcodebuild")
    with open(attrappe, "w", encoding="utf-8") as f:
        f.write('#!/bin/bash\nfor a in "$@"; do\n'
                '  [ "$a" = "-exportArchive" ] && { touch "$PROBE_EXPORT"; exit 0; }\ndone\n'
                'while [ $# -gt 1 ]; do\n'
                '  [ "$1" = "-archivePath" ] && cp -R "$PROBE_ARCHIV" "$2"\n  shift\ndone\nexit 0\n')
    os.chmod(attrappe, 0o755)
    marke = os.path.join(TMP, name, "export-aufgerufen")
    env = dict(os.environ, PATH=bin_ + ":" + os.environ["PATH"], PROBE_EXPORT=marke, PROBE_ARCHIV=quelle)
    try:
        r = subprocess.run(["bash", os.path.join(repo, UPLOAD)], capture_output=True, text=True, timeout=60, env=env,
                           stdin=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired) as e:
        return None, os.path.exists(marke), str(e)
    return r.returncode, os.path.exists(marke), r.stdout + r.stderr


if not skript or re.search(r"/xcodebuild|xcrun", skript):  # die Attrappe griffe nicht, nie das echte Werkzeug starten
    for text in ("vollständiges Archiv wird hochgeladen", "fehlerhaftes Archiv bricht vor dem Hochladen ab"):
        melde(False, f"AC-3 Probelauf: {text}", f"{UPLOAD} fehlt oder ruft xcodebuild nicht über PATH auf")
else:
    code, export, aus = upload("upload-gut", archiv("upload-gut-quelle", False))
    upload_gut = code == 0 and export
    melde(upload_gut, "AC-3 Probelauf: vollständiges Archiv wird hochgeladen", f"Export: {export}, {zeige(code, aus)}")
    a = archiv("upload-schlecht-quelle", False)
    os.remove(manifest_in(a, "App"))
    code, export, aus = upload("upload-schlecht", a)
    melde(upload_gut and code not in (None, 0, 126, 127) and not export,
          "AC-3 Probelauf: fehlerhaftes Archiv bricht vor dem Hochladen ab", f"Export: {export}, {zeige(code, aus)}")

# --- AC-5: Vorlage für die Store-Angaben -----------------------------------------------------------------------------
KOPF = ["Datentyp", "Verknüpft", "Tracking", "Zweck", "Absatz im Datenschutztext"]
# Passende Absätze laut Spec, Entscheidung 2; weitere sind erlaubt.
PASSEND = {"User ID": ["Anmeldung"], "Device ID": ["Kennung dieser Installation"], "Health": ["Angaben zu deiner Gesundheit"],
           "Fitness": ["Deine Einheiten der letzten 90 Tage", "Deine Serien"],
           "Other User Content": ["Die Abschrift", "Lieferungen und Wünsche"], "Other Diagnostic Data": ["Server-Protokolle"]}
vorlage = lies(VORLAGE)
fehlt = f"{VORLAGE} fehlt" if vorlage is None else ""
tabelle, im_kopf = [], False
for z in (vorlage or "").splitlines():
    zellen = [c.strip() for c in z.strip().strip("|").split("|")] if z.strip().startswith("|") else None
    if zellen == KOPF:
        im_kopf = True
    elif zellen is None:
        im_kopf = False
    elif im_kopf and not all(re.fullmatch(r":?-+:?", c) for c in zellen):
        tabelle.append(zellen)
namen = [z[0] for z in tabelle]
melde(bool(tabelle) and all(len(z) == len(KOPF) for z in tabelle), "AC-5 Vorlage enthält die Tabelle mit fünf Spalten",
      fehlt or f"Kopfzeile erwartet: {KOPF}")
app_typen = [e.get(TYP) for e in eintraege(inhalt["App"], "NSPrivacyCollectedDataTypes")]
melde(bool(app_typen) and sorted(TYP + DATENTYPEN.get(n, "?" + n) for n in namen) == sorted(map(str, app_typen)),
      "AC-5 Vorlage und App-Manifest nennen dieselben Datentypen", fehlt or f"Vorlage: {namen}, Manifest: {app_typen}")
abschnitt = re.search(r"(?ms)^## 4\..*?(?=^## |\Z)", lies(ENTWURF) or "")
absaetze = set(re.findall(r"(?m)^\*\*(.+?)\.\*\*|^- \*\*(.+?):?\*\*", abschnitt.group(0)) if abschnitt else [])
absaetze = {a or b for a, b in absaetze}
melde(bool(absaetze), "AC-5 Abschnitt 4 des Datenschutztexts hat fette Überschriften", f"{ENTWURF} nicht lesbar")
JANEIN = {True: "ja", False: "nein"}
for name, typ in DATENTYPEN.items():
    z = next((z for z in tabelle if z[0] == name and len(z) == len(KOPF)), None)
    e = next((e for e in eintraege(inhalt["App"], "NSPrivacyCollectedDataTypes") if e.get(TYP) == TYP + typ), None)
    soll = None
    if e is not None:
        zwecke = e.get(TYP + "Purposes")
        soll = [JANEIN.get(e.get(TYP + "Linked")), JANEIN.get(e.get(TYP + "Tracking")),
                "App Functionality" if zwecke == [ZWECK] else repr(zwecke)]
    melde(z is not None and z[1:4] == soll, f"AC-5 {name}: Verknüpft, Tracking und Zweck wie im App-Manifest",
          fehlt or f"Vorlage: {z and z[1:4]}, Manifest: {soll}")
    genannt = [a.strip() for a in z[4].split(" / ")] if z else []
    unbekannt = [a for a in genannt if a not in absaetze]
    ohne = [a for a in PASSEND[name] if a not in genannt]
    melde(bool(genannt) and not unbekannt and not ohne, f"AC-5 {name}: Absätze stehen wörtlich im Datenschutztext und passen",
          fehlt or f"nicht im Text: {unbekannt}, es fehlt: {ohne}")

print("---")
print(f"Executed {gut + schlecht} checks, {gut} passed, {schlecht} failed")
sys.exit(1 if schlecht else 0)
PY
