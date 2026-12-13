#!/usr/bin/env bash
# Prüfskript für #202 (S11 Sperrbildschirm für jede Meditation), AC-4, AC-5, AC-8, AC-9.
# Spec: DOCS/specs/features/feature-202-sperrbildschirm.md. Muster: Tests/release/test-229-7-feste-uhr.sh (test-213-umfang.sh ist seit #229 Runde 8 entfernt).
# Vergleicht den Arbeitsstand (versioniert und unversioniert) mit BASE (Standard origin/main):
#   AC-4  Beispieldateien, Lieferprobe, server/, felder.json und beide MeditationActivityAttributes byte-gleich;
#         Scripts/test-vertrag.sh grün.
#   AC-5  Localizable.xcstrings unverändert.
#   AC-8  keine neue Datei unter "Meditationstimer iOS/" oder MeditationstimerWidget/, keine hinzugefügte Zeile mit
#         @AppStorage, keine geänderte *Settings*.swift.
#   AC-9  App-Code nur in den vier Dateien der Scope-Tabelle, zusammen höchstens 250 Zeilen (Zugänge + Abgänge).
# Tests, Contracts, server, DOCS und CLAUDE.md zählen nicht als App-Code.
set -u
cd "$(dirname "$0")/../.."
# Fest auf die Auslieferung von #202 (83d13d8e, PR #231) bezogen, damit spätere Schritte die Prüfung nicht rot färben
# (Gegenprüfung #262). ZIEL= (leer) vergleicht wie früher den Arbeitsstand mit BASE.
BASE="${BASE:-83d13d8e^1}"
ZIEL="${ZIEL-83d13d8e}"
unversioniert() { [ -z "$ZIEL" ] && git ls-files --others --exclude-standard -- "$@"; return 0; }
LIMIT=250
FAILED=0

fail() { echo "FAIL $1"; FAILED=$((FAILED + 1)); }
ok() { echo "ok   $1"; }

git rev-parse --verify --quiet "$BASE" >/dev/null || { echo "FAIL Basis $BASE unbekannt"; exit 1; }
[ -z "$ZIEL" ] || git rev-parse --verify --quiet "$ZIEL" >/dev/null || { echo "FAIL Ziel $ZIEL unbekannt"; exit 1; }

SCOPE=(
  "Meditationstimer iOS/Models/FlowSpec.swift"
  "Meditationstimer iOS/Tabs/AtemView.swift"
  "Meditationstimer iOS/LiveActivityController.swift"
  "MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift"
)
UNCHANGED=(
  "Contracts/deliveries/valid/breath-wim-hof-runden.json"
  "Contracts/deliveries/valid/breath-zazen-25.json"
  "Contracts/deliveries/valid/breath-koerperreise-am-abend.json"
  "Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json"
  "server/"
  "DOCS/vertrag/felder.json"
  "Meditationstimer iOS/MeditationActivityAttributes.swift"
  "MeditationstimerWidget/MeditationActivityAttributes.swift"
  "Meditationstimer iOS/Localizable.xcstrings"
  "Meditationstimer.xcodeproj/project.pbxproj"
)

# --- AC-4 / AC-5: byte-gleich zu BASE (auch keine unversionierten Zusätze) ---
for f in "${UNCHANGED[@]}"; do
  changed="$(git diff --name-only "$BASE" ${ZIEL:+"$ZIEL"} -- "$f")"
  untracked="$(unversioniert "$f")"
  if [ -n "$changed$untracked" ]; then fail "geändert, muss byte-gleich bleiben: $f"; else ok "unverändert: $f"; fi
done

# --- Geänderte und neue Dateien gegenüber BASE ---
CHANGED="$( { git diff --name-only "$BASE" ${ZIEL:+"$ZIEL"}; unversioniert; } | sort -u)"
ADDED="$( { git diff --name-only --diff-filter=A "$BASE" ${ZIEL:+"$ZIEL"}; unversioniert; } | sort -u)"

is_app() {
  case "$1" in
    *CLAUDE.md|*.md) return 1 ;;
    "Meditationstimer iOS/"*|MeditationstimerWidget/*|"Meditationstimer Watch App/"*|Services/*|Shared/*) return 0 ;;
    *) return 1 ;;
  esac
}
in_scope() {
  local f="$1" s
  for s in "${SCOPE[@]}"; do [ "$f" = "$s" ] && return 0; done
  return 1
}

# --- AC-8: keine neue Datei unter App- oder Widget-Ordner ---
new_app="$(printf '%s\n' "$ADDED" | grep -E '^(Meditationstimer iOS/|MeditationstimerWidget/)' | grep -v 'CLAUDE\.md$' || true)"
if [ -n "$new_app" ]; then fail "neue Datei(en) im App-/Widget-Ordner: $(echo $new_app)"; else ok "keine neue Datei unter 'Meditationstimer iOS/' oder MeditationstimerWidget/"; fi

# --- AC-8: keine geänderte Einstellungs-Datei ---
settings="$(printf '%s\n' "$CHANGED" | grep -E 'Settings[^/]*\.swift$' || true)"
if [ -n "$settings" ]; then fail "Einstellungs-Datei geändert: $(echo $settings)"; else ok "keine *Settings*.swift geändert"; fi

# --- AC-8: kein hinzugefügtes @AppStorage im App-Code ---
appstorage="$(git diff "$BASE" ${ZIEL:+"$ZIEL"} -- 'Meditationstimer iOS/*.swift' 'MeditationstimerWidget/*.swift' | grep -E '^\+[^+].*@AppStorage' || true)"
if [ -n "$appstorage" ]; then fail "hinzugefügtes @AppStorage: $appstorage"; else ok "kein hinzugefügtes @AppStorage"; fi

# --- AC-9: App-Code nur in den vier Scope-Dateien ---
outside=""
while IFS= read -r f; do
  [ -z "$f" ] && continue
  if is_app "$f" && ! in_scope "$f"; then outside="$outside$f; "; fi
done <<< "$CHANGED"
if [ -n "$outside" ]; then fail "App-Code außerhalb der Scope-Tabelle: $outside"; else ok "App-Code nur in den Scope-Dateien"; fi

# --- AC-9: Zeilen (Zugänge + Abgänge) über die Scope-Dateien ---
total=0
for f in "${SCOPE[@]}"; do
  read -r a d _ < <(git diff --numstat "$BASE" ${ZIEL:+"$ZIEL"} -- "$f" | head -1; echo "0 0 -")
  n=$(( ${a:-0} + ${d:-0} ))
  echo "     $n  $f"
  total=$((total + n))
done
echo "     App-Code gesamt: $total Zeilen (Grenze $LIMIT)"
[ "$total" -le "$LIMIT" ] && ok "Umfang höchstens $LIMIT Zeilen" || fail "Umfang $total Zeilen über der Grenze $LIMIT"

# --- AC-4: Prüfer des Dienstes ---
if bash Scripts/test-vertrag.sh >/tmp/test-202-vertrag.$$ 2>&1; then
  ok "Scripts/test-vertrag.sh grün"
else
  tail -20 /tmp/test-202-vertrag.$$
  fail "Scripts/test-vertrag.sh rot"
fi
rm -f /tmp/test-202-vertrag.$$

[ "$FAILED" -eq 0 ] && { echo "ALLE PRÜFUNGEN BESTANDEN"; exit 0; }
echo "$FAILED Prüfung(en) fehlgeschlagen"
exit 1
