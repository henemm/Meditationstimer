#!/bin/bash
# Statische Prüfung der TestFlight-Konfiguration (#207, AC-1 bis AC-3).
# Aufruf: ./Tests/release/test-testflight-config.sh   (Exit 0 = alles grün)
set -u
cd "$(dirname "$0")/../.."

PBX="Meditationstimer.xcodeproj/project.pbxproj"
INFO="Meditationstimer-iOS-Info.plist"
EXPORT="Scripts/ExportOptions-testflight.plist"
UPLOAD="Scripts/testflight-upload.sh"
PB=/usr/libexec/PlistBuddy
EXPECTED_BUILD=14
PASS=0; FAIL=0

check() { # check <name> <bedingung-ergebnis 0/1> <detail>
  if [ "$2" -eq 0 ]; then echo "PASS: $1"; PASS=$((PASS+1))
  else echo "FAIL: $1 — $3"; FAIL=$((FAIL+1)); fi
}
plistval() { "$PB" -c "Print :$2" "$1" 2>/dev/null; }

# --- AC-1: Versionsnummern ---------------------------------------------------
total=$(grep -c "CURRENT_PROJECT_VERSION = " "$PBX")
good=$(grep -c "CURRENT_PROJECT_VERSION = $EXPECTED_BUILD;" "$PBX")
[ "$total" -eq 12 ] && [ "$good" -eq 12 ]; check "AC-1 Build-Nummer $EXPECTED_BUILD in allen 12 Konfigurationen" $? "gefunden: $good von $total"

app_versions=$(grep "MARKETING_VERSION = 3\." "$PBX" | sed 's/.*= \(.*\);/\1/' | sort -u | tr '\n' ' ')
echo "$app_versions" | grep -Eq '^(3\.2\.0|3\.2\.1|3\.2\.2) $'; check "AC-1 Marketing-Version der App 3.2.0 (oder dokumentiert 3.2.1)" $? "gefunden: $app_versions"

# --- AC-2: Exportkonformität ---------------------------------------------------
enc=$(plistval "$INFO" ITSAppUsesNonExemptEncryption)
[ "$enc" = "false" ]; check "AC-2 ITSAppUsesNonExemptEncryption = false" $? "gefunden: '${enc:-fehlt}'"

# --- #332: Claude-Verbindung in der fertigen Fassung -------------------------
cl=$(plistval "$INFO" HHClaudeEnabled)
[ "$cl" = "true" ]; check "#332 HHClaudeEnabled = true (Bool) in $INFO" $? "gefunden: '${cl:-fehlt}'"
grep -A1 "<key>HHClaudeEnabled</key>" "$INFO" | grep -q "<true/>"; check "#332 HHClaudeEnabled ist echter Bool" $? "kein <true/>"

# --- AC-3: ExportOptions -------------------------------------------------------
if [ -f "$EXPORT" ]; then
  plutil -lint "$EXPORT" >/dev/null 2>&1; check "AC-3 ExportOptions ist gültige plist" $? "plutil -lint scheitert"
  for kv in "method=app-store-connect" "destination=upload" "teamID=XK87E2B3VR" "signingStyle=automatic"; do
    k=${kv%%=*}; v=${kv#*=}; got=$(plistval "$EXPORT" "$k")
    [ "$got" = "$v" ]; check "AC-3 ExportOptions $k = $v" $? "gefunden: '${got:-fehlt}'"
  done
else
  check "AC-3 ExportOptions-Datei vorhanden" 1 "$EXPORT fehlt"
fi

# --- AC-3: Upload-Skript -------------------------------------------------------
if [ -f "$UPLOAD" ]; then
  [ -x "$UPLOAD" ]; check "AC-3 Upload-Skript ausführbar" $? "kein Ausführrecht"
  bash -n "$UPLOAD" 2>/dev/null; check "AC-3 Upload-Skript besteht bash -n" $? "Syntaxfehler"
  grep -Eq '^set -[a-z]*e' "$UPLOAD"; check "AC-3 Upload-Skript bricht bei Fehlern ab (set -e)" $? "kein 'set -e…'"
  grep -q -- "-scheme \"Lean Health Timer\"" "$UPLOAD"; check "AC-3 Schema \"Lean Health Timer\"" $? "fehlt"
  grep -q -- "-configuration Release" "$UPLOAD"; check "AC-3 Konfiguration Release" $? "fehlt"
  grep -q -- "generic/platform=iOS" "$UPLOAD"; check "AC-3 Ziel generic/platform=iOS" $? "fehlt"
  grep -q -- "-allowProvisioningUpdates" "$UPLOAD"; check "AC-3 -allowProvisioningUpdates" $? "fehlt"
  grep -q -- " archive" "$UPLOAD"; check "AC-3 archiviert" $? "kein 'archive'"
  grep -q -- "-exportArchive" "$UPLOAD"; check "AC-3 exportiert/lädt hoch (-exportArchive)" $? "fehlt"
  grep -q -- "ExportOptions-testflight.plist" "$UPLOAD"; check "AC-3 nutzt ExportOptions-testflight.plist" $? "fehlt"
  grep -q -- "HHClaudeEnabled" "$UPLOAD"; check "#332 Upload-Skript prüft HHClaudeEnabled im Archiv" $? "fehlt"
  grep -v '^[[:space:]]*#' "$UPLOAD" | grep -q -- "pruefe-datenschutz-archiv.sh"; check "#336 Upload-Skript ruft pruefe-datenschutz-archiv.sh auf" $? "fehlt"
  grep -v '^[[:space:]]*#' "$UPLOAD" | grep -q -- "pruefe-appicon.sh"; check "#413 Upload-Skript prüft das App-Icon im Archiv" $? "fehlt"
else
  check "AC-3 Upload-Skript vorhanden" 1 "$UPLOAD fehlt"
fi

echo "---"
echo "Executed $((PASS+FAIL)) checks, $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
