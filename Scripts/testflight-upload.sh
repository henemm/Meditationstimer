#!/bin/bash
# Archiviert "Lean Health Timer" (Release) und lädt den Build zu TestFlight hoch (#207).
# Aufruf: ./Scripts/testflight-upload.sh
# Signierung über das in Xcode angemeldete Konto (Cloud-Signierung, -allowProvisioningUpdates).
set -euo pipefail
cd "$(dirname "$0")/.."

BUILD_DIR="build/testflight"
ARCHIVE="$BUILD_DIR/LeanHealthTimer.xcarchive"
EXPORT_DIR="$BUILD_DIR/export"
APP_PLIST="$ARCHIVE/Products/Applications/Lean Health Timer.app/Info.plist"
PB=/usr/libexec/PlistBuddy

# Alte Ergebnisse entfernen (nur der eigene Build-Ordner)
rm -rf "$ARCHIVE" "$EXPORT_DIR"
mkdir -p "$BUILD_DIR"

# 1. Archiv bauen
echo "==> Archiviere (Release, generic/platform=iOS) …"
xcodebuild -project Meditationstimer.xcodeproj \
  -scheme "Lean Health Timer" \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  archive

# 2. Versionsnummern im Archiv prüfen und ausgeben
BUILD=$("$PB" -c "Print :CFBundleVersion" "$APP_PLIST")
VERSION=$("$PB" -c "Print :CFBundleShortVersionString" "$APP_PLIST")
echo "==> Archiv enthält Version $VERSION (Build $BUILD)"
CLAUDE=$("$PB" -c "Print :HHClaudeEnabled" "$APP_PLIST" 2>/dev/null || true)
if [ "$CLAUDE" != "true" ]; then
  echo "FEHLER: HHClaudeEnabled ist im Archiv nicht true (gefunden: '${CLAUDE:-fehlt}'); ohne den Schalter fehlt die Claude-Verbindung (#332)." >&2
  exit 1
fi

# 3. Datenschutz-Manifeste im Archiv prüfen (#336); ein Fehler bricht hier ab (set -e)
./Scripts/pruefe-datenschutz-archiv.sh "$ARCHIVE"

# App-Icon prüfen (#413); ein Fehler bricht vor dem Upload ab. Eine Watch-App wird mitgeprüft, sobald das Archiv
# eine enthält (heute bettet das iPhone-Target keine ein).
APP="$ARCHIVE/Products/Applications/Lean Health Timer.app"
PAKETE=("$APP")
for watch in "$APP/Watch/"*.app; do
  if [ -d "$watch" ]; then PAKETE+=("$watch"); fi
done
./Scripts/pruefe-appicon.sh "${PAKETE[@]}"

# 4. Exportieren und hochladen (destination=upload in den ExportOptions)
echo "==> Exportiere und lade zu App Store Connect hoch …"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportOptionsPlist Scripts/ExportOptions-testflight.plist \
  -exportPath "$EXPORT_DIR" \
  -allowProvisioningUpdates

echo "==> Upload abgeschlossen: $VERSION ($BUILD)"
