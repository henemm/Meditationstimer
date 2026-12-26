#!/usr/bin/env bash
# Prüfskript für #251 (AC-4): Der Health-Helfer der UI-Tests findet Blätter über Kennungen, nicht über Text.
# Spec: DOCS/specs/fast/fix-251-healthsheet-kennungen.md. Muster: Tests/release/test-234-sprache.sh.
#
# Geprüft wird LeanHealthTimerUITests/HealthSheetHelper.swift (oder, als Argument, eine Fremddatei für die Gegenprobe).
# Regeln:
#   1. Die Datei trägt einen Ausnahmeblock: `// SYSTEMBLATT-AUSNAHMEN` bis `// ENDE SYSTEMBLATT-AUSNAHMEN`, vor der
#      ersten `extension`. Er nennt je Stelle DE-Text, EN-Text und Grund (Wörter "DE:", "EN:", "Grund:").
#   2. Außerhalb dieses Blocks steht in Codezeilen keine Textsuche:
#        (b) Text-Prädikat `label ==`, `label CONTAINS`, `label BEGINSWITH`, `label MATCHES`, `label ENDSWITH`,
#            `label LIKE`, `label IN`,
#        (c) `buttons["Text"]` (auch staticTexts, textFields, otherElements, images, cells, switches, alerts, sheets,
#            navigationBars, `.any)`) mit einem Literal, das keine Kennung mit Punkt ist; Interpolation ist erlaubt.
#        (d) `identifier == 'Text'` (auch BEGINSWITH, CONTAINS, LIKE, MATCHES, ENDSWITH) mit einem Literal, das keine Kennung
#            ist: Kennung = mit Punkt (z. B. UIA.Health.Allow.Button) oder CamelCase-Wort ab 8 Zeichen
#            (z. B. HKHealthPrivacyHostAuthorizationView); Titel wie 'Health-Zugriff' oder 'Health Access' sind Text (#251, F003).
#      Kommentarzeilen zählen nicht.
#
# Aufruf:
#   Tests/release/test-251-healthsheet-kennungen.sh              prüft den echten Helfer und die Eigenprobe der Prüfung
#   Tests/release/test-251-healthsheet-kennungen.sh <datei.swift> Gegenprobe: prüft nur diese Datei (rot bei Textsuche)
# Mit Zusammenfassungszeile: Scripts/release-test-lauf.sh Tests/release/test-251-healthsheet-kennungen.sh
set -u
cd "$(dirname "$0")/../.."
HELPER="LeanHealthTimerUITests/HealthSheetHelper.swift"
FAILED=0
CHECKS=0

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); CHECKS=$((CHECKS + 1)); }
ok() { echo "OK   $1"; CHECKS=$((CHECKS + 1)); }

# Gibt je Verstoß eine Zeile aus (leer = sauber). $1 = Datei.
textsuchen() {
  awk -v file="$(basename "$1")" '
    /\/\/ ENDE SYSTEMBLATT-AUSNAHMEN/ { inblock = 0; next }
    /\/\/ SYSTEMBLATT-AUSNAHMEN/ { inblock = 1; next }
    {
      line = $0
      if (inblock) next
      if (line ~ /^[ \t]*\/\//) next
      if (line ~ /label (==|CONTAINS|BEGINSWITH|MATCHES|ENDSWITH|LIKE|IN)([^A-Za-z]|$)/) { print file ":" NR ": (b) Text-Praedikat: " line; next }
      rest = line
      while (match(rest, /(buttons|staticTexts|textFields|otherElements|images|cells|switches|alerts|sheets|navigationBars|\.any\))\["[^"]*"\]/)) {
        token = substr(rest, RSTART, RLENGTH)
        rest = substr(rest, RSTART + RLENGTH)
        lit = token; sub(/^[^"]*"/, "", lit); sub(/"\]$/, "", lit)
        if (lit ~ /\\\(/) continue
        if (lit ~ /^[A-Za-z][A-Za-z0-9]*\.[A-Za-z0-9]/) continue
        print file ":" NR ": (c) fester Text \"" lit "\": " line
      }
      rest = line
      while (match(rest, /identifier (==|BEGINSWITH|CONTAINS|LIKE|MATCHES|ENDSWITH) *[\047"][^\047"]*[\047"]/)) {
        token = substr(rest, RSTART, RLENGTH)
        rest = substr(rest, RSTART + RLENGTH)
        lit = token; sub(/^[^\047"]*[\047"]/, "", lit); sub(/[\047"]$/, "", lit)
        if (lit ~ /\./) continue
        if (length(lit) >= 8 && lit ~ /^[A-Za-z][A-Za-z0-9]*$/ && substr(lit, 2) ~ /[A-Z]/) continue
        print file ":" NR ": (d) Kennung mit Text-Literal \"" lit "\": " line
      }
    }' "$1"
}

# Gibt Fehler zum Ausnahmeblock aus (leer = in Ordnung). $1 = Datei.
blockfehler() {
  local f="$1" start end firstExt block
  start="$(grep -n '// SYSTEMBLATT-AUSNAHMEN' "$f" | grep -v 'ENDE SYSTEMBLATT' | head -1 | cut -d: -f1)"
  end="$(grep -n '// ENDE SYSTEMBLATT-AUSNAHMEN' "$f" | head -1 | cut -d: -f1)"
  firstExt="$(grep -n '^extension ' "$f" | head -1 | cut -d: -f1)"
  if [ -z "$start" ] || [ -z "$end" ]; then echo "Ausnahmeblock (// SYSTEMBLATT-AUSNAHMEN ... // ENDE SYSTEMBLATT-AUSNAHMEN) fehlt"; return; fi
  if [ "$end" -le "$start" ]; then echo "Ausnahmeblock: Ende steht vor dem Anfang"; return; fi
  if [ -n "$firstExt" ] && [ "$start" -gt "$firstExt" ]; then echo "Ausnahmeblock steht nicht im Dateikopf (vor der ersten extension)"; return; fi
  block="$(sed -n "${start},${end}p" "$f")"
  for key in 'DE:' 'EN:' 'Grund:'; do
    printf '%s\n' "$block" | grep -q "$key" || echo "Ausnahmeblock nennt \"$key\" nicht"
  done
}

# Prüft eine Datei vollständig; Ausgabe wie Release-Tests. $1 = Datei, $2 = Anzeigename.
pruefe_datei() {
  local f="$1" name="$2" hits berr
  if [ ! -f "$f" ]; then fail "$name fehlt"; return; fi
  hits="$(textsuchen "$f")"
  if [ -n "$hits" ]; then
    fail "$name: $(printf '%s\n' "$hits" | wc -l | tr -d ' ') Textsuche(n) außerhalb des Ausnahmeblocks"
    printf '%s\n' "$hits" | sed 's/^/       /'
  else
    ok "$name ohne Textsuche außerhalb des Ausnahmeblocks"
  fi
  berr="$(blockfehler "$f")"
  if [ -n "$berr" ]; then fail "$name: Ausnahmeblock mangelhaft"; printf '%s\n' "$berr" | sed 's/^/       /'
  else ok "$name: Ausnahmeblock im Kopf, nennt DE, EN und Grund"; fi
}

abschluss() {
  echo
  echo "Executed $CHECKS tests, with $FAILED failures"
  [ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
  echo "$FAILED Prüfung(en) fehlgeschlagen"
  exit 1
}

# ---------- Gegenprobe mit Fremddatei ----------
if [ $# -ge 1 ]; then
  pruefe_datei "$1" "$1"
  abschluss
fi

# ---------- Eigenprobe: die Prüfung selbst erkennt Verstöße ----------
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-251.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
SAUBER="$TMP/sauber.swift"
cat > "$SAUBER" <<'EOF'
import XCTest

// SYSTEMBLATT-AUSNAHMEN
// Stelle: Bestaetigungsknopf im Health-Blatt
//   DE: OK
//   EN: OK
//   Grund: fremder Prozess, System liefert keine Kennung
let okLabel = NSPredicate(format: "label == 'OK'")
// ENDE SYSTEMBLATT-AUSNAHMEN

extension XCUIApplication {
    func eins() {
        // label == 'Kommentar' zählt nicht
        _ = buttons["health.alert.allow"]
        _ = buttons["\(name)"]
        _ = navigationBars.matching(NSPredicate(format: "identifier == 'HKHealthPrivacyHostAuthorizationView' OR identifier == 'UIA.Health.Allow.Button'"))
    }
}
EOF
if [ -z "$(textsuchen "$SAUBER")" ] && [ -z "$(blockfehler "$SAUBER")" ]; then ok "Eigenprobe: saubere Datei mit Ausnahmeblock besteht"
else fail "Eigenprobe: saubere Datei wird fälschlich beanstandet"; fi

einfuegen() { # $1 = Zeile, die in den Code eingefügt wird; Ergebnis nach $TMP/rot.swift
  sed "s|_ = buttons\[\"health.alert.allow\"\]|_ = buttons[\"health.alert.allow\"]\n        $1|" "$SAUBER" > "$TMP/rot.swift"
}
for zeile in \
  '_ = alerts.buttons.matching(NSPredicate(format: "label == '"'"'Allow'"'"'")).firstMatch' \
  '_ = alerts.buttons.matching(NSPredicate(format: "label CONTAINS '"'"'Allow'"'"'")).firstMatch' \
  '_ = alerts.buttons.matching(NSPredicate(format: "label BEGINSWITH '"'"'Start'"'"'")).firstMatch' \
  '_ = alerts.buttons.matching(NSPredicate(format: "label IN {'"'"'A'"'"'}")).firstMatch' \
  '_ = alert.buttons["OK"]' \
  '_ = navigationBars.matching(NSPredicate(format: "identifier == '"'"'Health Access'"'"'")).firstMatch' \
  '_ = navigationBars.matching(NSPredicate(format: "identifier == '"'"'Health-Zugriff'"'"'")).firstMatch'; do
  einfuegen "$zeile"
  if [ -n "$(textsuchen "$TMP/rot.swift")" ]; then ok "Eigenprobe: eingefügte Textsuche wird erkannt ($zeile)"
  else fail "Eigenprobe: eingefügte Textsuche bleibt unentdeckt ($zeile)"; fi
done

sed 's|^// SYSTEMBLATT-AUSNAHMEN$||; s|^// ENDE SYSTEMBLATT-AUSNAHMEN$||' "$SAUBER" > "$TMP/ohneblock.swift"
if [ -n "$(blockfehler "$TMP/ohneblock.swift")" ]; then ok "Eigenprobe: fehlender Ausnahmeblock wird erkannt"
else fail "Eigenprobe: fehlender Ausnahmeblock bleibt unentdeckt"; fi

# ---------- Der echte Helfer ----------
pruefe_datei "$HELPER" "$HELPER"

abschluss
