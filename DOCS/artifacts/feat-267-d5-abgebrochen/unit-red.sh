#!/bin/bash
# Nimmt beide Sperren sicher (nur eigene werden geloest), baut und testet, loest sie sofort.
cd /Users/hem/Developer/Meditationstimer/Meditationstimer/.claude/worktrees/feat-267-rueckmeldung || exit 2
OUT=DOCS/artifacts/feat-267-d5-abgebrochen/test-red-unit.txt
mine=""
for l in /tmp/heavy-build.lock /tmp/loose-ends-testlauf.lock; do
  ok=0
  for i in $(seq 1 720); do mkdir "$l" 2>/dev/null && { ok=1; break; }; sleep 5; done
  [ $ok = 1 ] || { echo "Sperre $l nicht frei geworden" > $OUT; for m in $mine; do rmdir $m; done; exit 3; }
  mine="$mine $l"
done
xcodebuild test -project Meditationstimer.xcodeproj -scheme "Lean Health Timer" -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=27.2' \
  -only-testing:LeanHealthTimerTests/HabitTranscriptEndedTests -only-testing:LeanHealthTimerTests/ClaudeSyncTriggerD5Tests \
  -only-testing:LeanHealthTimerTests/ClaudeSyncTests/testAbschriftTraegtBeendetenPlanMitEndeUndEingefrorenemStand > $OUT 2>&1
echo "exit $?" >> $OUT
for m in $mine; do rmdir $m; done
