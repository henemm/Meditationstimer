#!/usr/bin/env bash
# Prüfskript für Spike #159: ADR 0001 „Inhaltsmodell: vier Grundformen“.
# Spec: DOCS/specs/features/spike-159-formenkatalog.md (AC-1 bis AC-11).
# ROOT erlaubt den Lauf gegen eine Kopie (Test 3: Skript ist nicht blind).
# BASE ist der Vergleichsstand für AC-10 (Standard origin/main).
set -u
ROOT="${ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
BASE="${BASE:-origin/main}"
ADR="$ROOT/DOCS/adr/0001-inhaltsmodell-grundformen.md"
KONZEPT="$ROOT/DOCS/konzept-claude-verbindung.md"
SPEC="$ROOT/DOCS/specs/features/spike-159-formenkatalog.md"
PASSED=0

fail() { echo "FAIL $1"; echo "Checks: $PASSED passed, 1 failed"; exit 1; }
ok() { echo "ok   $1"; PASSED=$((PASSED + 1)); }

# AC-1
[ -f "$ADR" ] || fail "AC-1 ADR fehlt: DOCS/adr/0001-inhaltsmodell-grundformen.md"
ok "AC-1 ADR existiert"

# AC-2
for h in "Kontext" "Entscheidung" "Betrachtete Alternativen" "Konsequenzen"; do
  grep -qiE "^#+ .*$h" "$ADR" || fail "AC-2 Überschrift fehlt: $h"
done
ok "AC-2 Überschriften Kontext/Entscheidung/Alternativen/Konsequenzen"

# AC-3: Grundformen als Überschrift oder Aufzählungspunkt
for f in "Ablauf" "Erfassung" "Plan" "Anstoß"; do
  grep -qE "^(#+|[0-9]+\.|[-*]) +(\*\*)?$f" "$ADR" || fail "AC-3 Grundform fehlt: $f"
done
ok "AC-3 vier Grundformen"

# AC-4: V0 und V2 je mit Ablehnung in derselben Tabellenzeile
grep -qE "^\|.*Grund der Ablehnung" "$ADR" || fail "AC-4 Alternativen-Tabelle ohne Spalte „Grund der Ablehnung“"
for v in "V0" "V2"; do
  # Zeile der Variante mit mindestens drei gefüllten Zellen (Variante, Kern, Grund)
  grep -E "^\| *$v" "$ADR" | awk -F'|' '{ n = 0; for (i = 2; i < NF; i++) if ($i ~ /[^ ]/) n++; if (n >= 3) ok = 1 }
    END { exit ok ? 0 : 1 }' || fail "AC-4 Alternative $v ohne Ablehnungsgrund"
done
ok "AC-4 V0 und V2 mit Ablehnungsgrund"

# AC-5
grep -q "#160" "$ADR" || fail "AC-5 Verweis auf #160 fehlt"
grep -q "#159" "$ADR" || fail "AC-5 Verweis auf #159 fehlt"
ok "AC-5 Verweise #159 und #160"

# AC-6: alle neun Werkzeuge in Tabellenzeilen
for t in exercise_define program_create breath_create reminder_create challenge_create \
         tracker_create item_update item_withdraw wish_report; do
  grep -qE "^\|.*\b$t\b" "$ADR" || fail "AC-6 Werkzeug fehlt in Tabelle: $t"
done
ok "AC-6 Werkzeug-Tabelle vollständig"

# AC-7
grep -q "§6" "$ADR" || fail "AC-7 §6 nicht genannt"
grep -q "§10" "$ADR" || fail "AC-7 §10 nicht genannt"
grep -E "§15" "$ADR" | grep -qiE "gültig|bleibt" || fail "AC-7 §15 nicht als gültig festgehalten"
ok "AC-7 gekippte Entscheidungen §6/§10, §15 gültig"

# AC-8: Hinweis direkt im Abschnitt §6 bzw. §10, Überschriftenzahl 17
section_has() { # $1 = Abschnittsnummer
  awk -v n="$1" '
    /^## / { inside = ($0 ~ "^## " n "\\. ") ; next }
    inside && /ADR 0001 \(#159\)/ { found = 1 }
    END { exit found ? 0 : 1 }' "$KONZEPT"
}
section_has 6 || fail "AC-8 Konzept §6 ohne Hinweis „ADR 0001 (#159)“"
section_has 10 || fail "AC-8 Konzept §10 ohne Hinweis „ADR 0001 (#159)“"
[ "$(grep -c '^## ' "$KONZEPT")" -eq 17 ] || fail "AC-8 Zahl der ##-Überschriften im Konzept ist nicht 17"
ok "AC-8 Konzept §6/§10 mit Hinweis, 17 Überschriften"

# AC-9: Verweis im Abschnitt Architecture der CLAUDE.md
awk '
  /^### / { inside = ($0 ~ /^### Architecture/) ; next }
  /^## /  { inside = 0 }
  inside && /ADR 0001/ { found = 1 }
  END { exit found ? 0 : 1 }' "$ROOT/CLAUDE.md" || fail "AC-9 CLAUDE.md Architektur ohne Verweis auf ADR 0001"
ok "AC-9 CLAUDE.md verweist auf ADR 0001"

# AC-10: nur erlaubte Dateien geändert (gegen BASE, inkl. unversionierter Dateien)
if git -C "$ROOT" rev-parse --verify -q "$BASE" >/dev/null; then
  CHANGED="$( { git -C "$ROOT" diff --name-only "$BASE"; git -C "$ROOT" ls-files --others --exclude-standard; } | sort -u)"
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    case "$f" in
      DOCS/adr/0001-inhaltsmodell-grundformen.md|DOCS/konzept-claude-verbindung.md|CLAUDE.md|Scripts/test-adr-0001.sh) ;;
      DOCS/specs/features/spike-159-formenkatalog.md|DOCS/briefings/spike-159-formenkatalog.md) ;;
      DOCS/context/spike-159-formenkatalog.md|DOCS/artifacts/spike-159-formenkatalog/*) ;;
      .claude/*) ;;
      *.swift|Contracts/*|LeanHealthTimer*) fail "AC-10 verbotene Datei geändert: $f" ;;
      *) fail "AC-10 Datei außerhalb des Scopes geändert: $f" ;;
    esac
  done <<< "$CHANGED"
  ok "AC-10 nur Dateien aus dem Scope geändert"
else
  ok "AC-10 übersprungen (kein Vergleichsstand $BASE, Lauf gegen Kopie)"
fi

# AC-11: keine Platzhalter-Marker, keine Codeblöcke über 30 Zeilen
for file in "$SPEC" "$ADR"; do
  grep -nE "TODO:|\[TODO\]|\[TBD\]|\bTBD\b|FIXME:|XXX:" "$file" >/dev/null \
    && fail "AC-11 Platzhalter-Marker in ${file#$ROOT/}"
  awk '/^```/ { if (open) { if (n > 30) bad = 1; open = 0 } else { open = 1; n = 0 } ; next }
       open { n++ } END { exit bad ? 1 : 0 }' "$file" \
    || fail "AC-11 Codeblock über 30 Zeilen in ${file#$ROOT/}"
done
ok "AC-11 keine Platzhalter, keine langen Codeblöcke"

echo "Checks: $PASSED passed"
exit 0
