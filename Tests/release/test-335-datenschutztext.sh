#!/bin/bash
# Datenschutztext (#335): Pflichtaussagen und gleicher Aufbau in beiden Entwürfen.
# DATENSCHUTZ_LIVE=1 vergleicht zusätzlich die Live-Seiten Absatz für Absatz mit dem Entwurf.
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
melde(aufbau(texte["de"]) == aufbau(texte["en"]), "beide Fassungen haben denselben Aufbau")

for s, url in SEITEN.items() if live else []:
    try:
        roh = urllib.request.urlopen(url, timeout=30).read().decode()
    except Exception as e:
        melde(False, f"{s}: {url} nicht lesbar: {e}")
        continue
    seite = glatt(re.sub(r"<[^>]+>", "", re.sub(r"(?s)<(script|style).*?</\1>", "", roh)))
    for a in absaetze(texte[s]):
        melde(glatt(a) in seite, f"{s}: live gleich: {a[:80]}")

sys.exit(1 if offen else 0)
PY
