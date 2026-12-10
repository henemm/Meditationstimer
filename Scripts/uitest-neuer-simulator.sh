#!/bin/bash
# Fährt UI-Tests auf einem eigenen, fabrikneuen Simulator (#229, AC-34): Nur dort kommen die Health-Abfragen des ersten
# Starts, `simctl uninstall` setzt sie nicht zurück.
# Aufruf: Scripts/uitest-neuer-simulator.sh [-n <Durchläufe>] <Klasse/Methode>...
# Umgebung: UITEST_SIM_NAME (Standard feat229-frisch; muss auf -frisch enden, weil das Gerät geleert wird),
# UITEST_SIM_OS (27.2), UITEST_OUT (Ablage von Protokoll, Bildern).
# Je Durchlauf wird das eigene Gerät geleert; der gemeinsame Simulator und fremde Geräte bleiben unberührt. Das Skript nimmt
# und löst beide rechnerweiten Sperren selbst. Keine Wiederholung bei Fehlern. Grün nur mit „Executed N tests“, N >= 1.
set -u
cd "$(dirname "$0")/.." || exit 1
RUNS=1
[ "${1:-}" = "-n" ] && { RUNS="$2"; shift 2; }
[ $# -ge 1 ] || { echo "Aufruf: $0 [-n <Durchläufe>] <Klasse/Methode>..."; exit 2; }
NAME="${UITEST_SIM_NAME:-feat229-frisch}"; OS="${UITEST_SIM_OS:-27.2}"
case "$NAME" in *-frisch) ;; *) echo "Gerätename muss auf -frisch enden, weil das Gerät geleert wird: $NAME"; exit 2 ;; esac
OUT="${UITEST_OUT:-$(mktemp -d)}/$(date +%H%M%S)"; mkdir -p "$OUT" || exit 1
FILTER=()
for t in "$@"; do
  case "$t" in */?*) FILTER+=("-only-testing:LeanHealthTimerUITests/$t") ;; *) echo "Nur Klasse/Methode: $t"; exit 2 ;; esac
done

LOCKS=(/tmp/heavy-build.lock /tmp/loose-ends-testlauf.lock); OWNER="feat-229.$$"; ID=""
release() {
  [ -n "$ID" ] && xcrun simctl shutdown "$ID" 2>/dev/null
  for l in "${LOCKS[@]}"; do
    [ -d "$l/$OWNER" ] && rmdir "${l:?}/${OWNER:?}" && rmdir "${l:?}"
  done
}
trap release EXIT
for l in "${LOCKS[@]}"; do until mkdir "$l" 2>/dev/null; do sleep 15; done; mkdir "$l/$OWNER"; done
while pgrep -x xcodebuild >/dev/null; do sleep 10; done

RUNTIME="com.apple.CoreSimulator.SimRuntime.iOS-${OS//./-}"
ID="$(xcrun simctl list devices -j | jq -r --arg r "$RUNTIME" --arg n "$NAME" '.devices[$r][]? | select(.name == $n) | .udid' | head -1)"
[ -n "$ID" ] || ID="$(xcrun simctl create "$NAME" com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro "$RUNTIME")"
[ -n "$ID" ] || { echo "Simulator $NAME lässt sich nicht anlegen"; exit 1; }

STATUS=0
for ((run = 1; run <= RUNS; run++)); do
  LOG="$OUT/lauf-$run.log"; RESULT="$OUT/lauf-$run.xcresult"
  xcrun simctl shutdown "$ID" 2>/dev/null
  xcrun simctl erase "$ID" || exit 1
  { xcrun simctl boot "$ID" && xcrun simctl bootstatus "$ID" -b >/dev/null; } || exit 1
  Scripts/sim-mitteilungen-bereit.sh "$ID" || true   # nur Warnung
  xcodebuild test -project Meditationstimer.xcodeproj -scheme "Lean Health Timer" -destination "platform=iOS Simulator,id=$ID" \
    -parallel-testing-enabled NO -resultBundlePath "$RESULT" "${FILTER[@]}" > "$LOG" 2>&1 || STATUS=1
  echo "== Durchlauf $run ($NAME, frisch geleert)"
  grep -E "Test Case .*(passed|failed)|Executed [0-9]+ test|error: " "$LOG" | cut -c1-400 | sort -u | tail -15
  grep -qE "Executed [1-9][0-9]* test" "$LOG" || { echo "Kein Test gelaufen"; STATUS=1; }
  xcrun xcresulttool export attachments --path "$RESULT" --output-path "$OUT/bilder-$run" >/dev/null 2>&1
done
echo "Ablage: $OUT"
exit $STATUS
