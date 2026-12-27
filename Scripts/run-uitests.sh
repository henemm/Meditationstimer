#!/bin/bash
#
# run-uitests.sh - XCUITest Runner mit automatischer Simulator-Vorbereitung
#
# VERWENDUNG:
#   ./Scripts/run-uitests.sh                    # Alle UI Tests
#   ./Scripts/run-uitests.sh testName           # Einzelner Test
#
# Dieses Skript:
# 1. Bereitet den Simulator vor (PFLICHT!)
# 2. Führt Tests mit Retry-Logik aus
# 3. Bei Exit Code 64: Löscht DerivedData und versucht erneut
# 4. Zeigt Ergebnis an
#
# Exit 0: alle Tests grün. Exit 1: rot (oder abgebrochen). Exit 3: wacklig, also kein dauerhaftes Rot, aber mindestens ein Test war
# im selben Aufruf rot und grün (Wiederholung, feste Durchläufe, zweiter Versuch); jeder steht als „WACKLIG: …“ in Ausgabe und
# Protokoll (#229). Auswertung: Scripts/lib/uitest-auswertung.sh, Prüfung: Tests/release/test-229-4-wacklig.sh.
#

# Simulator per Name + OS statt fester UDID — UDIDs ändern sich mit jedem
# Runtime-Update (siehe #19). Die UDID wird zur Laufzeit aufgelöst, weil
# simctl boot/bootstatus/erase eine UDID brauchen. Laufzeit per Umgebungsvariable
# überschreibbar, z. B. SIMULATOR_OS=27.0 ./Scripts/run-uitests.sh (#74).
# Gerätename ebenso, z. B. SIMULATOR_NAME=feat229-runde5 (#229 Runde 5; Vorgabe „iPhone 17 Pro“).
SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 17 Pro}"
SIMULATOR_OS="${SIMULATOR_OS:-27.2}"
SIMULATOR_ID=$(xcrun simctl list devices available "iOS $SIMULATOR_OS" \
    | grep "^    $SIMULATOR_NAME (" \
    | grep -oE '[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}' \
    | head -1)
if [ -z "$SIMULATOR_ID" ]; then
    echo "❌ Kein verfügbarer Simulator '$SIMULATOR_NAME' mit iOS $SIMULATOR_OS gefunden."
    echo "   Verfügbare Geräte: xcrun simctl list devices available"
    echo "   Andere Laufzeit: SIMULATOR_OS=<Version> $0 ..."
    exit 1
fi
PROJECT="Meditationstimer.xcodeproj"
SCHEME="Lean Health Timer"
UITEST_TARGET="LeanHealthTimerUITests"
LOG_VERSUCH_1="/tmp/xcuitest_output-versuch1.log"   # nur nach Code 64: Protokoll des ersten Versuchs
# shellcheck source=lib/uitest-auswertung.sh
. "$(dirname "$0")/lib/uitest-auswertung.sh" || exit 1
# shellcheck source=lib/derived-data.sh
. "$(dirname "$0")/lib/derived-data.sh" || exit 1
# shellcheck source=lib/poster-speicher.sh
. "$(dirname "$0")/lib/poster-speicher.sh" || exit 1

# ============================================
# FUNKTIONEN
# ============================================

prepare_simulator() {
    echo "📱 Simulator vorbereiten..."
    echo ""

    # Nur den eigenen Simulator stoppen (#123: nie alle, parallele Sitzungen nutzen eigene Geräte)
    echo "   → Stoppe Simulator $SIMULATOR_NAME..."
    xcrun simctl shutdown "$SIMULATOR_ID" 2>/dev/null || true

    # CoreSimulator Service neustarten (behebt 90% der Launch-Fehler)
    echo "   → Starte CoreSimulator Service neu..."
    launchctl kickstart -k system/com.apple.coresimulatorservice 2>/dev/null || true
    sleep 3

    # Aufgeblähter Poster-Speicher treibt PosterBoard in eine Absturzschleife: über der Grenze vor dem Booten leeren (#229)
    poster_speicher_pruefen "$SIMULATOR_ID" || true

    # Ziel-Simulator booten
    echo "   → Boote Simulator $SIMULATOR_NAME (iOS $SIMULATOR_OS, $SIMULATOR_ID)..."
    xcrun simctl boot "$SIMULATOR_ID" 2>/dev/null || true

    # WARTEN bis Simulator bereit ist
    echo "   → Warte auf Simulator..."
    xcrun simctl bootstatus "$SIMULATOR_ID" -b

    # Die Mitteilungsanfrage der ersten App ginge sonst verloren (#229); bei Ablauf nur Warnung.
    "$(dirname "$0")/sim-mitteilungen-bereit.sh" "$SIMULATOR_ID" || true

    echo ""
    echo "✅ Simulator bereit!"
}

run_tests() {
    local test_filter="$1"

    echo ""
    echo "═══════════════════════════════════════════════════════════════════════"
    echo "  🧪 Tests ausführen"
    echo "═══════════════════════════════════════════════════════════════════════"
    echo ""

    # Tests mit Retry ausführen
    # -parallel-testing-enabled NO: Runner startet unter Xcode 27.0 sonst auf einem
    # Simulator-Klon nicht (Issue #23)
    # UITEST_NO_RETRY=1: ohne Wiederholung (#229 S0-6, Wiederholungen verdecken wackliges Gruen).
    # UITEST_ITERATIONS=<n>: n Durchlaeufe (nur mit UITEST_NO_RETRY=1; ohne Wiederholung, jeder Durchlauf zaehlt).
    local retry_args=(-retry-tests-on-failure -test-iterations 3)
    if [ "${UITEST_NO_RETRY:-0}" = "1" ]; then
        retry_args=()  # genau ein Lauf; xcodebuild lehnt -test-iterations 1 ab
        if [ "${UITEST_ITERATIONS:-1}" -gt 1 ]; then
            retry_args=(-test-iterations "$UITEST_ITERATIONS")  # feste Zahl Durchlaeufe, keine Wiederholung
        fi
    fi
    xcodebuild test \
      -project "$PROJECT" \
      -scheme "$SCHEME" \
      -destination "platform=iOS Simulator,id=$SIMULATOR_ID" \
      "${retry_args[@]}" \
      -parallel-testing-enabled NO \
      $test_filter \
      2>&1 | tee /tmp/xcuitest_output.log | grep -E "(Test Case|passed|failed|error:|TEST SUCCEEDED|TEST FAILED|Code=64)"

    return ${PIPESTATUS[0]}
}

clean_derived_data() {
    echo ""
    echo "═══════════════════════════════════════════════════════════════════════"
    echo "  🗑️  EXIT CODE 64 ERKANNT - DerivedData wird gelöscht"
    echo "═══════════════════════════════════════════════════════════════════════"
    echo ""
    echo "   Dies ist die häufigste Lösung für 'Failed to launch xctrunner'."
    echo ""

    # Nur der eigene Projektordner am wirklichen Ort (#358); nicht ermittelbar = nichts löschen
    if derived_data_bereinigen "$PROJECT" "$SCHEME"; then
        echo "   ✅ DerivedData des Projekts gelöscht"
    else
        echo "   ⚠️  DerivedData NICHT gelöscht (Projektordner nicht ermittelbar)"
    fi

    # Simulator auch zurücksetzen
    echo "   → Setze Simulator zurück..."
    xcrun simctl shutdown "$SIMULATOR_ID" 2>/dev/null || true
    xcrun simctl erase "$SIMULATOR_ID" 2>/dev/null || true
    echo "   ✅ Simulator zurückgesetzt"
    echo ""
}

# ============================================
# HAUPTPROGRAMM
# ============================================

echo "═══════════════════════════════════════════════════════════════════════"
echo "  🧪 XCUITest Runner - Automatische Vorbereitung + Auto-Repair"
echo "═══════════════════════════════════════════════════════════════════════"
echo ""

# Test-Target bestimmen
if [ -n "$1" ]; then
    # Wenn der Parameter einen "/" enthält, wird er als "Klasse/Methode" interpretiert
    # z.B. "BackgroundMeditationUITests/test_foo" → -only-testing:LeanHealthTimerUITests/BackgroundMeditationUITests/test_foo
    # Andernfalls wird die Default-Klasse (LeanHealthTimerUITests) verwendet
    # "Klasse/" (Schrägstrich am Ende) = ganze Klasse; sonst entstünde ein leerer Methodenfilter, der 0 Tests
    # ausführt und trotzdem TEST SUCCEEDED meldet (#155)
    if [[ "$1" == */ ]]; then
        TEST_FILTER="-only-testing:$UITEST_TARGET/${1%/}"
    elif [[ "$1" == *"/"* ]]; then
        TEST_FILTER="-only-testing:$UITEST_TARGET/$1"
    else
        TEST_FILTER="-only-testing:$UITEST_TARGET/$UITEST_TARGET/$1"
    fi
    echo "📋 Einzelner Test: $1"
else
    TEST_FILTER="-only-testing:$UITEST_TARGET"
    echo "📋 Alle UI Tests"
fi

# ============================================
# VERSUCH 1: Normal
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  VERSUCH 1/2"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

prepare_simulator
run_tests "$TEST_FILTER"
TEST_EXIT_CODE=$?

# Prüfe auf Exit Code 64 (Simulator Launch Failure)
rm -f "$LOG_VERSUCH_1"
if grep -q "Code=64" /tmp/xcuitest_output.log 2>/dev/null; then
    echo ""
    echo "⚠️  Exit Code 64 erkannt - Simulator konnte App nicht starten"

    # Der zweite Versuch überschreibt das Protokoll; ein Rot aus dem ersten darf nicht verschwinden (#229).
    cp /tmp/xcuitest_output.log "$LOG_VERSUCH_1"

    # ============================================
    # VERSUCH 2: Nach DerivedData-Cleanup
    # ============================================
    clean_derived_data

    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  VERSUCH 2/2 (nach DerivedData-Cleanup)"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    prepare_simulator
    run_tests "$TEST_FILTER"
    TEST_EXIT_CODE=$?
fi

# ============================================
# ERGEBNIS
# ============================================
LOGS=(/tmp/xcuitest_output.log)
[ -f "$LOG_VERSUCH_1" ] && LOGS+=("$LOG_VERSUCH_1")
uitest_abschluss "${LOGS[@]}"
ERGEBNIS=$?

if [ "$ERGEBNIS" -eq 1 ]; then
    # Hinweis bei Exit Code 64 nach beiden Versuchen
    if grep -q "Code=64" /tmp/xcuitest_output.log 2>/dev/null; then
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "  ⚠️  EXIT CODE 64 PERSISTIERT"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo "  Weitere Schritte zum Versuchen:"
        echo "  1. Xcode komplett beenden und neu starten"
        echo "  2. Mac neu starten"
        echo "  3. Simulator manuell löschen und neu erstellen:"
        echo "     xcrun simctl delete $SIMULATOR_ID"
        echo "     xcrun simctl create '$SIMULATOR_NAME' '$SIMULATOR_NAME' 'iOS $SIMULATOR_OS'"
        echo ""
    fi
fi
exit "$ERGEBNIS"
