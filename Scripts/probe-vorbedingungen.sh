#!/usr/bin/env bash
#
# probe-vorbedingungen.sh - prüft die Vorbedingungen des Gerätelaufs ohne Gerät (#241, Nachtrag 5, AC-6)
#
# VERWENDUNG:
#   ./Scripts/probe-vorbedingungen.sh
#   PROBE_WARTEN_MIN=60 ./Scripts/probe-vorbedingungen.sh
#   PROBE_BAU_RECHNER="MacBook Pro" PROBE_BAU_QUELLE="<Fundstelle der Bestätigung>" ./Scripts/probe-vorbedingungen.sh
#
# Prüft, ohne Gerät und ohne Hennings Konto:
#   1. Apple-Konto in Xcode (nur die lokale Liste der Konten in den Xcode-Einstellungen, Anzahl; nichts wird ausgegeben oder angefragt).
#   2. Archiv für das Gerät auf dem Stand mit D4: xcodebuild archive (Release, generic/platform=iOS) ohne -allowProvisioningUpdates
#      (keine Anfrage an Apple), danach codesign --verify. Nur Build und Archiv, keine Installation auf einem Gerät.
#   3. Dienst im Betrieb: nur GET /health, nur der Statuscode. Datenbank und Umgebung des Betriebs werden nie gelesen.
#   3b. Anmeldung im Betrieb ohne Konto (#294): GET /oauth/auth mit der Client-ID von Claude Code; Loopback-Rücksprung mit
#      freiem Port (localhost, 127.0.0.1) muss 303 liefern, Gegenproben (anderer Pfad, Fremdhost, localhost.evil.example,
#      127.0.0.1@evil.example) 400. Nur Statuscodes, keine Anmeldung, nichts wird gespeichert.
#   4. Der Plan beschreibt die Anmeldung an der Verbindung (Abschnitt in DOCS/probe/geraetelauf.md).
# Ergebnis als Abschnitt „## Vorbedingungen“ in DOCS/probe/geraetelauf.md (ersetzt den bisherigen Abschnitt;
# die Unterüberschrift „### Vorbedingungen des Durchgangs (#328)“ bleibt stehen, sie wird von Hand gepflegt).
# Fehlt das Apple-Konto, meldet das Skript „Apple-Konto in Xcode fehlt“ als offene Vorbedingung und läuft weiter.
# Bau-Rechner (#241 Gerätelauf startklar, AC-1): Sind PROBE_BAU_RECHNER und PROBE_BAU_QUELLE beide gesetzt, gelten Apple-Konto
# und Archiv als „vom Bau-Rechner <Rechner> bestätigt (Quelle <Fundstelle>)“; dann wird lokal weder das Konto gelesen noch ein
# Archiv gebaut (keine Sperren nötig). Ohne beide Angaben bleibt die lokale Prüfung (1., 2.) wie bisher. Kein Fernzugriff.
# Die rechnerweiten Sperren nimmt das Skript selbst (vor xcodebuild) und löst nur die eigenen; läuft schon ein xcodebuild,
# wartet es (fremde Läufe werden nie beendet).
#
# Exit 0: alle Vorbedingungen erfüllt. 3: mindestens eine offen (im Abschnitt genannt). 2: Sperren oder Aufbau gescheitert.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2

PLAN="DOCS/probe/geraetelauf.md"
BETRIEB="https://habits.henemm.com"
D4="27f2286"
ARCHIV="build/probe/LeanHealthTimer-geraet.xcarchive"
LOG="build/probe/archiv.log"
WARTEN_MIN="${PROBE_WARTEN_MIN:-60}"
heavy=nein; loose=nein

freigeben() {
  if [ "$loose" = ja ]; then rmdir /tmp/loose-ends-testlauf.lock 2>/dev/null || true; loose=nein; fi
  if [ "$heavy" = ja ]; then rmdir /tmp/heavy-build.lock 2>/dev/null || true; heavy=nein; fi
}
trap freigeben EXIT
trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP

# Beide Sperren oder keine, nachrangig: höchstens WARTEN_MIN Minuten warten; danach warten, bis kein xcodebuild mehr läuft.
sperren_nehmen() {
  local ende=$((SECONDS + WARTEN_MIN * 60))
  while :; do
    if mkdir /tmp/heavy-build.lock 2>/dev/null; then
      heavy=ja
      if mkdir /tmp/loose-ends-testlauf.lock 2>/dev/null; then loose=ja; fi
    fi
    if [ "$loose" = ja ]; then break; fi
    freigeben
    if [ "$SECONDS" -ge "$ende" ]; then echo "Abbruch: Sperren nach $WARTEN_MIN Minuten noch belegt" >&2; return 1; fi
    sleep 10
  done
  while pgrep -x xcodebuild >/dev/null; do
    if [ "$SECONDS" -ge "$ende" ]; then echo "Abbruch: fremder xcodebuild läuft nach $WARTEN_MIN Minuten noch" >&2; return 1; fi
    echo "Warte: ein anderer xcodebuild läuft" >&2
    sleep 15
  done
}

# Anzahl der Apple-Konten in Xcode (lokale Einstellungen; keine Inhalte, nur die Zahl der Einträge).
konto() {
  local n
  n="$(defaults read com.apple.dt.Xcode DVTDeveloperAccountManagerAppleIDLists 2>/dev/null | grep -cE '^[[:space:]]*identifier[[:space:]]*=')"
  if [ "${n:-0}" -gt 0 ]; then echo "vorhanden ($n in den Xcode-Einstellungen)"; else echo "Apple-Konto in Xcode fehlt (offene Vorbedingung; Xcode > Einstellungen > Accounts, nur Henning)"; fi
}

# Archiv bauen und Signatur prüfen; gibt eine Ergebniszeile aus. Ohne -allowProvisioningUpdates: nur lokale Profile und Zertifikate.
archiv() {
  local app autor
  mkdir -p "$(dirname "$ARCHIV")"
  rm -rf "$ARCHIV"
  if ! xcodebuild -project Meditationstimer.xcodeproj -scheme "Lean Health Timer" -configuration Release \
       -destination "generic/platform=iOS" -archivePath "$ARCHIV" archive >"$LOG" 2>&1; then
    if grep -qiE 'No Accounts|No account for team|Sign in with your Apple ID|requires a development team' "$LOG"; then
      echo "nicht gebaut: Apple-Konto in Xcode fehlt (Signieren ohne Konto nicht möglich; Protokoll $LOG)"
    elif grep -qiE 'Provisioning profile|No profiles for' "$LOG"; then
      echo "nicht signierbar: kein passendes Profil lokal, neue Profile holt Xcode nur mit Apple-Konto ($(grep -m 1 -iE 'Provisioning profile|No profiles for' "$LOG" | sed -E 's/^.*error: //' | cut -c1-200); Protokoll $LOG)"
    else
      echo "nicht gebaut: $(grep -m 1 -E 'error:' "$LOG" | sed -E 's/^.*error: //' | cut -c1-200) (Protokoll $LOG)"
    fi
    return 1
  fi
  app="$(ls -d "$ARCHIV"/Products/Applications/*.app 2>/dev/null | head -n 1)"
  if [ -z "$app" ] || ! codesign --verify --deep --strict "$app" 2>>"$LOG"; then
    echo "gebaut, Signatur ungültig (codesign --verify, Protokoll $LOG)"; return 1
  fi
  autor="$(codesign -dvv "$app" 2>&1 | sed -n 's/^Authority=\([^:]*\).*/\1/p' | head -n 1)"
  echo "gebaut und signiert (${autor:-unbekannte Signatur}, nicht installiert): \`$ARCHIV\`"
}

dienst() {
  local status
  status="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$BETRIEB/health" || true)"
  echo "$status"
}

# #294: /oauth/auth ohne Konto, nur Statuscode. Ausgabe: eine Zeile, beginnt mit „erfüllt“ oder „abweichend“.
anmeldung() {
  local cid="https://claude.ai/oauth/claude-code-client-metadata" port=$((49152 + RANDOM % 16000)) f u st erw fehl=""
  local -a faelle=("303 http://localhost:$port/callback" "303 http://127.0.0.1:$port/callback"
    "400 http://127.0.0.1:$port/anders" "400 https://evil.example/callback"
    "400 http://localhost.evil.example/callback" "400 http://127.0.0.1@evil.example/callback")
  for f in "${faelle[@]}"; do
    erw="${f%% *}"; u="${f#* }"
    st="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 -G "$BETRIEB/oauth/auth" --data-urlencode "client_id=$cid" \
      --data-urlencode "redirect_uri=$u" --data-urlencode response_type=code --data-urlencode code_challenge_method=S256 \
      --data-urlencode code_challenge=E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGjSstw-cM --data-urlencode state=probe || true)"
    [ "$st" = "$erw" ] || fehl="$fehl, \`$u\` → ${st:-keine Antwort} statt $erw"
  done
  if [ -z "$fehl" ]; then echo "erfüllt: freier Port $port auf localhost und 127.0.0.1 → 303, vier Gegenproben → 400"
  else echo "abweichend${fehl}"; fi
}

# Ersetzt den Abschnitt „## Vorbedingungen“ im Plan durch den Inhalt der Datei $1.
abschnitt_schreiben() {
  python3 -I - "$PLAN" "$1" <<'PY'
import sys
plan, neu = sys.argv[1], open(sys.argv[2], encoding="utf8").read().rstrip("\n") + "\n"
zeilen = open(plan, encoding="utf8").read().split("\n")
start = next((i for i, z in enumerate(zeilen) if z.startswith("## Vorbedingungen")), None)
if start is None:
    sys.exit("Abschnitt ## Vorbedingungen fehlt im Plan")
ende = next((i for i in range(start + 1, len(zeilen)) if zeilen[i].startswith("## ")), len(zeilen))
hand = next((i for i in range(start, ende) if zeilen[i].startswith("### Vorbedingungen des Durchgangs (#328)")), None)
if hand is not None:
    neu += "\n" + "\n".join(zeilen[hand:ende]).rstrip("\n") + "\n"
text = "\n".join(zeilen[:start]) + "\n" + neu + "\n" + "\n".join(zeilen[ende:])
open(plan, "w", encoding="utf8").write(text)
PY
}

main() {
  local sha mit_d4 k a s o anm offen=0 tmp
  sha="$(git rev-parse HEAD)"
  # Wie Scripts/probe-auftraege.sh: Vermerk, wenn Dateien (ohne .claude/) vom Commit abweichen.
  if [ -n "$(git status --porcelain -- . ':(exclude).claude' 2>/dev/null)" ]; then sha="$sha (ungesicherte Änderungen)"; fi
  if git merge-base --is-ancestor "$D4" HEAD 2>/dev/null; then mit_d4="mit D4 ($D4)"; else mit_d4="OHNE D4 ($D4 fehlt)"; offen=1; fi
  if [ -n "${PROBE_BAU_RECHNER:-}" ] && [ -n "${PROBE_BAU_QUELLE:-}" ]; then
    k="vom Bau-Rechner $PROBE_BAU_RECHNER bestätigt (Quelle $PROBE_BAU_QUELLE); lokal nicht geprüft"
    a="vom Bau-Rechner $PROBE_BAU_RECHNER bestätigt (Quelle $PROBE_BAU_QUELLE); kein lokales Archiv"
  else
    k="$(konto)"; case "$k" in vorhanden*) ;; *) offen=1 ;; esac
    sperren_nehmen || exit 2
    echo "Archiv für das Gerät wird gebaut (Protokoll $LOG) …"
    a="$(archiv)" || offen=1
    freigeben
  fi
  s="$(dienst)"; [ "$s" = 200 ] || offen=1
  o="$(anmeldung)"; case "$o" in erfüllt*) ;; *) offen=1 ;; esac
  if grep -q '^## Anmeldung an der Verbindung' "$PLAN"; then anm="beschrieben (Abschnitt „Anmeldung an der Verbindung“)"; else anm="fehlt im Plan"; offen=1; fi
  tmp="$(mktemp "${TMPDIR:-/tmp}/vorbedingungen.XXXXXX")" || exit 2
  {
    echo "## Vorbedingungen"
    echo
    echo "Geprüft von \`Scripts/probe-vorbedingungen.sh\` am $(date '+%Y-%m-%d %H:%M %Z') auf Code $sha, $mit_d4; ohne Gerät und ohne"
    echo "Hennings Konto, am Betrieb nur \`GET /health\` und \`GET /oauth/auth\` ohne Anmeldung. Ergebnis: $([ "$offen" -eq 0 ] && echo "alle erfüllt" || echo "mindestens eine offen")."
    echo
    echo "- **Apple-Konto in Xcode:** $k"
    echo "- **Archiv für das Gerät:** $a"
    echo "- **Dienst im Betrieb:** \`GET $BETRIEB/health\` → Status ${s:-keine Antwort}"
    echo "- **Anmeldung im Betrieb:** \`GET $BETRIEB/oauth/auth\` ohne Konto → $o"
    echo "- **Anmeldung an der Verbindung:** $anm"
  } >"$tmp"
  abschnitt_schreiben "$tmp" || { rm -f "$tmp"; exit 2; }
  cat "$tmp"; rm -f "$tmp"
  [ "$offen" -eq 0 ] && exit 0
  exit 3
}

main
