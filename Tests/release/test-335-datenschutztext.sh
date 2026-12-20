#!/bin/bash
# Datenschutztext (#335): Pflichtaussagen und gleicher Aufbau in beiden Entwürfen.
# DATENSCHUTZ_LIVE=1 vergleicht zusätzlich die Live-Seiten mit dem Entwurf: jeder Absatz, gleiche Reihenfolge,
# kein weiterer Text, Verweis auf die andere Sprache.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
exec python3 - <<'PY'
import html, os, re, sys, urllib.request

ORDNER = "DOCS/artifacts/docs-335-datenschutztext/"
SEITEN = {"de": "https://www.henemm.com/privacy-policy/", "en": "https://www.henemm.com/privacy-policy-en/"}
PFLICHT = {
    "de": ["HENEMM GmbH", "E-Mail:", "Anthropic", "Hetzner", "Apple Health", "90 Tage", "14 Tagen",
           "30 Tage", "Serien", "NoAlc", "„Abmelden“", "„Verbindung trennen“", "Herzfrequenz", "zufällige Kennung"],
    "en": ["HENEMM GmbH", "Email:", "Anthropic", "Hetzner", "Apple Health", "90 days", "14 days",
           "30 days", "streaks", "NoAlc", '"Sign out"', '"Disconnect"', "heart rate", "random identifier"],
}
# #338: freigegebener Wortlaut, je Sprache Zustimmung (nach der Einleitung von Abschnitt 4) und Widerruf (vor „Abmelden und löschen“).
ZUSTIMMUNG = {
    "de": ["""**Deine Zustimmung.** Vor der Anmeldung zeigt dir die App, welche Daten an unseren Dienst und an Claude gehen, und bittet um deine ausdrückliche Zustimmung, auch für Angaben zu deiner Gesundheit (Art. 6 Abs. 1 lit. a und Art. 9 Abs. 2 lit. a DSGVO). Ohne sie kannst du dich nicht anmelden, und die App sendet nichts. Warst du schon angemeldet, fragt sie dich, bevor sie wieder etwas sendet.""",
           """**Zustimmung widerrufen.** Du kannst deine Zustimmung jederzeit widerrufen, indem du dich abmeldest oder die Verbindung trennst. Danach sendet die App nichts mehr. Nur „Verbindung trennen“ löscht auch, was schon bei unserem Dienst liegt; nach dem Abmelden kann ein verbundener Claude die letzte Abschrift weiter lesen. Was vor dem Widerruf geschehen ist, bleibt rechtmäßig. Was Claude schon gelesen hat, können wir bei Anthropic nicht löschen."""],
    "en": ["""**Your consent.** Before you sign in, the app shows you which data goes to our service and to Claude and asks for your explicit consent, including for information about your health (Art. 6(1)(a) and Art. 9(2)(a) GDPR). Without it you cannot sign in, and the app sends nothing. If you were already signed in, the app asks you before it sends anything again.""",
           """**Withdrawing your consent.** You can withdraw your consent at any time by signing out or disconnecting. After that the app sends nothing more. Only “Disconnect” also deletes what our service already holds; after signing out, a connected Claude can still read the last transcript. What happened before you withdrew remains lawful. We cannot delete at Anthropic what Claude has already read."""],
}
NACHBARN = {"de": ("**Anmeldung.**", "**Abmelden und löschen.**"), "en": ("**Sign-in.**", "**Signing out and deleting.**")}
# Was das Theme im Inhaltsbereich (<main>) selbst vor und nach dem Text zeigt; alles andere muss im Entwurf stehen.
TITEL = {"de": "Datenschutzerklärung — Healthy Habits Haven", "en": "Privacy Policy — Healthy Habits Haven"}
RAHMEN_VOR = {s: ["HENEMM /", f"{t} /", t] for s, t in TITEL.items()}  # Breadcrumb, Seitentitel
RAHMEN_NACH = ["There are no articles to list here yet.", "↑"]  # leere Artikelliste, Knopf „nach oben“
VERWEIS = {"de": ("/privacy-policy-en/", "English version"), "en": ("/privacy-policy/", "Deutsche Fassung")}
offen = 0
live = os.environ.get("DATENSCHUTZ_LIVE") == "1"


def melde(gut, text):
    """Eine Zeile je Prüfung, damit Scripts/release-test-lauf.sh sie zählt."""
    global offen
    offen += not gut
    print(f"{'OK  ' if gut else 'FAIL'} {text}")


def glatt(text):
    text = html.unescape(text)
    for a, b in {"“": '"', "”": '"', "„": '"', "’": "'", "‘": "'", "…": "...", "\u00a0": " "}.items():
        text = text.replace(a, b)
    return re.sub(r"\s+", "", text)


def absaetze(md):
    md = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", md)
    zeilen = (re.sub(r"^(#+|-)\s+", "", z.strip()) for z in md.splitlines())
    return [re.sub(r"\*+", "", z) for z in zeilen if z]


def aufbau(md):
    arten = (re.match(r"#+|- |\*\*", z) for z in md.splitlines() if z.strip())
    return [a.group(0) if a else "p" for a in arten]


texte = {s: open(f"{ORDNER}entwurf-{s}.md", encoding="utf-8").read() for s in SEITEN}
for s, t in texte.items():
    for p in PFLICHT[s]:
        melde(p in t, f"{s}: Entwurf nennt {p}")
    zeilen = [z for z in t.splitlines() if z.strip()]
    for name, absatz, nachbar in zip(("Zustimmung", "Widerruf"), ZUSTIMMUNG[s], NACHBARN[s]):
        melde(zeilen.count(absatz) == 1, f"{s}: Absatz {name} im freigegebenen Wortlaut")
        i = zeilen.index(absatz) if absatz in zeilen else -1
        melde(i >= 0 and zeilen[i + 1].startswith(nachbar), f"{s}: Absatz {name} steht direkt vor {nachbar}")
melde(aufbau(texte["de"]) == aufbau(texte["en"]), "beide Fassungen haben denselben Aufbau")

for s, url in SEITEN.items() if live else []:
    try:
        roh = urllib.request.urlopen(url, timeout=30).read().decode()
    except Exception as e:
        melde(False, f"{s}: {url} nicht lesbar: {e}")
        continue
    main = re.search(r"(?s)<main\b.*</main>", roh)
    if not main:
        melde(False, f"{s}: {url} hat keinen Inhaltsbereich <main>")
        continue
    main = re.sub(r"(?s)<(script|style)\b.*?</\1>|<a\b[^>]*aria-label=\"?Anchor\b[^>]*>#</a>", "", main.group(0))
    rest = glatt(re.sub(r"<[^>]+>", "", main))
    luecken = []  # Text vor, zwischen und nach den Absätzen
    for a in absaetze(texte[s]):
        davor, gefunden, danach = rest.partition(glatt(a))
        melde(bool(gefunden), f"{s}: live gleich, in Reihenfolge: {a[:80]}")
        if gefunden:
            luecken.append(davor)
            rest = danach
    luecken.append(rest)
    for i, rahmen in (0, RAHMEN_VOR[s]), (-1, RAHMEN_NACH):
        for r in rahmen:
            luecken[i] = luecken[i].replace(glatt(r), "", 1)
    ziel, name = VERWEIS[s]
    if name not in texte[s]:
        luecken = [re.sub("^·?" + re.escape(glatt(name)) + "$", "", l) for l in luecken]
    zusatz = " | ".join(l[:80] for l in luecken if l)
    melde(not zusatz, f"{s}: live kein Text außerhalb des Entwurfs" + (f": {zusatz}" if zusatz else ""))
    href = r"""<a\b[^>]*\shref=["']?(https://www\.henemm\.com)?""" + re.escape(ziel) + r"""["'\s>]"""
    melde(bool(re.search(href, main)), f"{s}: live Verweis auf {ziel}")

sys.exit(1 if offen else 0)
PY
