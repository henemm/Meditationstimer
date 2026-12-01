# Kontext: feat-63-2-challenge-annahme (#63 Runde 63-2)

Gesamtplan und Datenentscheidung (Variante B) stehen in `DOCS/context/feat-63-impuls-challenge.md`;
Runde 63-1 (versionierte Tracker-Datenbank, `Tracker.challengeItemId`) ist mit #152 auf main.

## Request Summary
Die App nimmt die Lieferart `challenge` an (bisher ganze Lieferung `KIND_NOT_SUPPORTED`), legt den
Claude-Rahmen (Titel, Symbol, Beschreibung, Startdatum, eine Impuls-Stufe) im eigenen Schlüssel
`claudeChallenges` ab, ersetzt ihn bei höherer Revision und entfernt ihn bei Rücknahme (einzeln oder Paket).
Noch keine Anzeige (63-4), kein Fortschritt (63-3), keine Abschrift (63-7).

## Related Files
- `Meditationstimer iOS/Models/ClaudeDelivery.swift` — Item-Structs Z. 11–50, `read` Z. 77–102 (lehnt
  `.unsupported` ab), `readItem` Z. 117–160 (`"challenge"` → `.unsupported` Z. 151), Muster `readTracker` Z. 193–224.
- `Meditationstimer iOS/Models/ClaudeApply.swift` — `ClaudeApplyState` Z. 57–65, Hauptschleife `apply` Z. 68–100
  (Übernahme `final.*` Z. 93–96), `applyWithdrawal` Z. 193–218, Muster `applyTracker` Z. 286–299.
- `Meditationstimer iOS/Models/ClaudeStore.swift` — Schlüssel Z. 41–45, `loadReminders` Z. 126–129,
  `apply` Z. 143–170 (Laden → rein anwenden → Listen schreiben → `claudeState` zuletzt → Meldung).
- Tests: `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift` (Z. 20 `unsupportedKinds = ["challenge"]`,
  Z. 67–77), `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift:242–250` (`testChallengeStaysUnsupported`
  muss kippen). Beispiele `Contracts/deliveries/valid/challenge-*.json` (6), `invalid/challenge-*.json` (22).
- Specs: `openspec/specs/integrations/claude-challenge.md` §2 (Format), `openspec/specs/features/claude-annahme.md`
  Z. 16 und Z. 52 (challenge abgelehnt).

## Existing Patterns
- Handgeschriebener Leser je Art; prüft nur, was die App zum sicheren Abbilden braucht, den Rest prüft der Dienst
  (Festlegung 1 aus #65).
- `apply` ist rein und alles-oder-nichts: `work` sammelt, `final` übernimmt nur ohne `.rejected`.
- Revision: Treffer über `itemId`, gleiche/ältere Revision → `.noEffect` (wie `applyTracker`).
- Rücknahme trifft über `itemId` oder `packageId`; Sperre „auf dem iPhone geändert“ nur für Dinge mit `modifiedAt`.
- Eigene Listen unter eigenem UserDefaults-Schlüssel (`smartReminders`), `claudeState` nur Gedächtnis.

## Dependencies / Dependents
- Abhängig: #51 (Annahme-Kern), #62 (Format), 63-1 (Datenbank) — erledigt.
- Dependents: 63-3 (Fortschritt liest `claudeChallenges`), 63-4 (Heute-Karte), 63-7 (Abschrift), #65 (Stufenpläne
  und Ziel-Stufen erweitern den Leser).

## Analysis

**Type:** Feature-Runde, Score 2 (Scope Medium, Blast Radius Medium, Unsicherheit Low).

### Ansatz (Empfehlung)
1. **Leser** `readChallenge`: `itemId`, `revision`, `title`, `symbol`, `description?`, `startDate` (JJJJ-MM-TT als
   Kalendertag), genau eine Stufe mit `content.type == "impulses"`, Impulsliste genau `days` lang, `moment`
   `day|evening`, `question?`. Mehrere Stufen oder Ziel-Stufen → ganze Lieferung `KIND_NOT_SUPPORTED`
   („Stufenpläne und Ziele kann die App noch nicht annehmen.“) — die gehören zu #65.
2. **Kern** `applyChallenge`: Rahmen + `ClaudeOrigin` in `state.challenges`; neue `itemId` → anhängen, höhere
   Revision → Rahmen ersetzen, sonst `.noEffect`. `applyWithdrawal` entfernt passende Rahmen (keine Sperre, Henning
   ändert Rahmen nicht). Einträge/Tracker bleiben unberührt (es gibt in 63-2 noch keine).
3. **Speicher** `ClaudeStore`: Schlüssel `claudeChallenges` laden (unlesbar → `unreadableResult`, nichts ändern),
   bei `.applied` und Änderung schreiben, `loadChallenges` als Leser für 63-3/63-4.

### Alternativen (verworfen)
- **Rahmen in `claudeState`** (Gedächtnis): weniger Code, aber vermischt Liste und Gedächtnis entgegen dem
  bestehenden Muster; 63-3/63-4 müssten das Gedächtnis lesen.
- **Rahmen als SwiftData-Modell** (Variante A aus dem Gesamtplan): `apply` bliebe nicht rein, zweiter Speicher;
  bereits am 2026-11-30 verworfen.
- **Alle Challenge-Formen jetzt lesen** (Stufen, Ziele): Annahme ohne Anzeige wäre für Henning eine stille
  Lieferung, die nie erscheint → ablehnen, bis #65 sie kann.

### Betroffene Dateien (App-Code ~130 LoC)
- MODIFY `Meditationstimer iOS/Models/ClaudeDelivery.swift` (~60)
- MODIFY `Meditationstimer iOS/Models/ClaudeApply.swift` (~40)
- MODIFY `Meditationstimer iOS/Models/ClaudeStore.swift` (~30)
- Tests: neue `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift`, anpassen `ClaudeDeliveryDecodingTests.swift`,
  `ClaudeTrackerAnnahmeTests.swift` (AC-1 kippt bewusst).
- Spec nachziehen: `openspec/specs/features/claude-annahme.md`.

## Risks
- **Stille Lieferung:** Nach 63-2 meldet die App „angenommen“, zeigt aber noch nichts, bis 63-4 kommt. Auf main
  vertretbar, weil Claude nur liefert, wenn Henning es anstößt; Runden folgen direkt.
- **Revision ändert Länge/Startdatum:** Fortschritt liegt getrennt (63-3/63-5) — in 63-2 nur Rahmen ersetzen.
- **Rücknahme mit vorhandenen Einträgen:** ab 63-3 muss die Rücknahme den verknüpften Tracker deaktivieren, nicht
  löschen; in 63-2 ohne Wirkung, als Hinweis für 63-3 festgehalten.
- **Startdatum-Zeitzone:** Kalendertag, nicht UTC-Zeitpunkt; als `String` JJJJ-MM-TT oder `DateComponents` ablegen,
  nicht als `Date` um Mitternacht UTC (Lehre cutoffHour/Bug 37).
- Dekodiertests iterieren über alle `valid/challenge-*.json`: Mehrstufen-/Ziel-Beispiele müssen dort als
  „noch nicht unterstützt“ erwartet werden.

### Prüfung gegen den Plan (Phase 2, 2026-12-01)
- Außer `ClaudeApply.apply` und `ClaudeDelivery.readItem` schaltet kein App-Code über `ClaudeItem`
  (`SmartRemindersView` trifft nur `ReminderTarget.tracker`) → keine weiteren Fundstellen.
- `KIND_NOT_SUPPORTED` erwarten nur `ClaudeTrackerAnnahmeTests` und `ClaudeDeliveryDecodingTests` → beide anpassen.
- Offene PO-Fragen: keine (kein sichtbarer Teil in dieser Runde, kein Entwurf nötig).
