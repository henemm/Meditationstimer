# Kontext: feat-63-impuls-challenge (#63, B5b App)

## Request Summary
Claude liefert eine Impuls-Challenge (Lieferart `challenge`, eine Stufe mit Impulsliste). Die App soll sie annehmen,
im Tracker-Reiter oben unter „Heute“ den Impuls des Tages mit „Tag X von N“ zeigen, Abschließen mit optionaler Notiz
erlauben, ausgelassene Tage neutral zeigen (je Tag: nachholen / um einen Tag verlängern / so lassen), ruhig enden,
und über dem Kalender eine Leiste mit Punktreihe zeigen (Antippen hebt den Zeitraum hervor). Challenges zählen nicht
in den inneren Kreis (bleibt NoAlc, PO 28.11.). Antworten als Tracker-Einträge. Erster Schritt: versionierte
Tracker-Datenbank mit Tests auf echtem Altbestand.

## Format (Cloud-Seite #62 fertig)
- Spec `openspec/specs/integrations/claude-challenge.md`: `title` 1–40, `symbol`, `description?`, `startDate`
  (JJJJ-MM-TT, ≤30 Tage voraus), `stages[]` mit `days` 1–90 und `content {type:"impulses", impulses:[{text, moment
  day|evening, question?}]}`, Impulsliste genau `days` lang, Summe ≤90.
- Abschrift v2 `challenges[].progress`: `days[] {date, status done|skipped|open|made_up, note?}`, `extendedBy` 0–90;
  letzter Tag = `startDate + Σdays + extendedBy − 1`.
- Beispiele: `Contracts/deliveries/valid/challenge-*.json`, `Contracts/transcript/v2/valid/with-challenge.json`,
  Schemas in `Contracts/schema/`, Referenzprüfer `Contracts/validator/src/challenge.ts`.
- Zielstufen/mehrere Stufen/Lieferart `tracker` = B6 (#64/#65), nicht #63.

## Related Files
- Annahme: `Meditationstimer iOS/Models/ClaudeDelivery.swift` (Z. 141 Platzhalter `challenge`→unsupported),
  `ClaudeApply.swift` (Switch Z. 62–72, `ClaudeOrigin` Z. 11–17, Rücknahme Z. 175), `ClaudeStore.swift`
  (UserDefaults-Schlüssel Z. 41–44), `Claude/ClaudeSync.swift`, `Models/TranscriptBuilder.swift` (v2, ohne challenges).
- Daten: `Services/TrackerModels.swift` (`Tracker` Z. 199–285, `TrackerLog` Z. 439–470), Container in
  `Meditationstimer iOS/Meditationstimer_iOSApp.swift:58–87` (unversioniert, kein migrationPlan).
- Tracker-Reiter: `Meditationstimer iOS/Tabs/TrackerTab.swift` (body Z. 30–60; „Heute“ als erstes Kind im VStack).
- Kalender: `Meditationstimer iOS/CalendarView.swift` (calendarContent Z. 112–135, Markierung `highlightedDays`,
  Ringe Z. 555–566), `Services/HabitStrip.swift`, `Views/HabitStripView.swift`, Tagesansicht
  `Services/TrackerDayEntries.swift`, `Views/DayDetailSheet.swift`.
- UI-Test-Einspeisung: `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY` (`Meditationstimer_iOSApp.swift:113–133`).

## Existing Patterns
- Lieferarten: handgeschriebener Leser + `ClaudeApply` alles-oder-nichts + `.claude`-Herkunft + Paket-Rücknahme.
- Gewohnheiten-Leiste (#50) mit Auswahl → `highlightedDays` → Tageszellen markiert.
- UI-Tests mit `uitest-disk-store`/`uitest-reset-store`, Umschläge mit Zufallssuffix.

## Dependencies / Dependents
- Abhängig: #51 (Annahme-Kern), #62 (Format), #47 (Tagesansicht), #50 (Leiste) — alle geschlossen.
- Dependents: #65 (B6b) baut auf Challenge-Modell und Leiste auf.
- Tests, die sich ändern: `ClaudeDeliveryDecodingTests.swift` (Z. 20, 67–77), `TranscriptBuilderTests.swift`.

## Existing Specs
`openspec/specs/integrations/claude-challenge.md`, `features/claude-annahme.md` (challenge abgelehnt „bis B5b–B6b“),
`features/calendar-view.md` (Leiste Z. 216, Ringe Z. 40–83), `features/trackers.md`, `docs/konzept-claude-verbindung.md`
§6.5 (Z. 123–156) und §9.1 (Z. 210–237). Entwurf „Challenges im Kalender“: https://claude.ai/artifact/W4pXWkVtaFxeGfKMQgHAsP
(nur als Link).

## Risks
- **Datenbank:** kein VersionedSchema, kein Altbestand-Fixture. Ein falscher Schema-Schritt kann Hennings Tracker-Daten
  zerstören → zuerst V1 = heutiger Stand einfrieren, Fixture aus echtem V1-Store erzeugen, Leichtgewichts-Migration
  belegen.
- **Speicherort Rahmen/Impulse** offen: neue `@Model`s im neuen Schema oder UserDefaults wie andere Lieferungen.
- **Umfang** sprengt eine Runde (±250 LoC App-Code) → in Schnitte teilen (Datenbank → Annahme → „Heute“ → Leiste).
- Sichtbare UI → Entwurf vor Spec Pflicht (Heute-Karte, Leiste, Ausgelassen-Auswahl).

## Analysis

**Type:** Feature (mehrere Runden, wie #61). Score 5.

### Recherche (Internet, 2026-11-30)
Nachträgliches Einführen von `VersionedSchema` auf einen unversionierten SwiftData-Store scheitert mit
„Cannot use staged migration with an unknown model version“ (bzw. 134140), wenn V1 nicht exakt (Prüfsumme) dem
ausgelieferten Modell entspricht. Weg: heutiges Modell als V1 einfrieren, Container mit V2 + Plan öffnen, gegen eine
Kopie eines echten Altbestands testen.
Quellen: developer.apple.com/forums/thread/769149, /761735, /742924; mertbulan.com/never-use-swiftdata-without-versionedschema/

### Datenentwurf — Varianten
| | A: Rahmen als @Model in V2 | **B: Rahmen in UserDefaults, Antworten als TrackerLog** | C: alles UserDefaults |
|---|---|---|---|
| Schema | 2 neue Modelle + Marker | 1 optionales Feld `Tracker.challengeItemId` | keins |
| `ClaudeApply` (rein, alles-oder-nichts) | bricht (braucht ModelContext) | unverändert im Muster | unverändert |
| Rücknahme | zwei Speicher konsistent halten | Rahmen weg, Tracker `isActive=false`, Einträge bleiben | Hennings Notizen gingen verloren |
| Kalender/Tagesansicht | ohne Sonderweg | ohne Sonderweg | eigener Pfad, Konzeptbruch §6.5 |
| App-LoC Datenschicht | ~260 | ~170 | ~100 |

**Entscheidung: B.** Tagesstatus wird aus Einträgen berechnet (done = Eintrag am Tag, skipped = vergangen ohne Eintrag
und ohne Entscheidung, made_up = nachgeholt, open = heute). Gespeichert werden nur Hennings Entscheidungen
(`extendedBy`, je Tag nachgeholt/so gelassen) getrennt vom Claude-Rahmen; neue Revision ersetzt den Rahmen, nicht den
Fortschritt. Tracker wird beim ersten Abschließen angelegt (verknüpft über `challengeItemId`).
Tech-Lead-Festlegungen ohne PO-Frage: Einträge zurückgezogener Challenges bleiben erhalten (nichts löschen);
Abschrift (`challenges[].progress`) gehört zu #63, sonst schließt die Kette zu Claude nicht.
Ausgeklammert: Erinnerungen mit Challenge-Ziel (`ReminderTarget` kennt kein Tracker-Ziel) → #64/#65.

### Runden (je ≤5 Dateien, ≤250 LoC App-Code)
| Runde | Inhalt | App-LoC | Entwurf? |
|---|---|---|---|
| **63-1 Datenbank** | `TrackerSchema.swift` (V1 eingefroren, V2 mit `challengeItemId`, Plan lightweight), Container (auch uitest-disk-store) nutzt Plan; Altbestand-Fixture **vor** der Schemaänderung erzeugt, eingecheckt; Tests: Fixture öffnet mit V1 und mit V2+Plan, alle Felder/Beziehungen erhalten, Schreiben+Neuöffnen. Rückfall: nur optionales Feld ohne Versionierung, selber Fixture-Test. | ~95 | nein |
| 63-2 Annahme/Rücknahme | Leser `challenge`, `applyChallenge`, Schlüssel `claudeChallenges`, Rücknahme; Specs/Tests `claude-annahme`, `ClaudeDeliveryDecodingTests` nachziehen | ~150 | nein |
| 63-3 Fortschritt | `ChallengeProgress` (Tag X von N, Impuls des Tages, Status, letzter Tag, Verlängerung), Eintrag schreiben, Challenge-Tracker aus Tracker-Liste/Leiste filtern | ~170 | nein |
| 63-4 Heute-Karte | Karte im Tracker-Reiter, Abschließen mit Notiz, „startet am“, ruhiger Abschluss | ~200 | **ja** |
| 63-5 Ausgelassene Tage | je Tag nachholen / verlängern / so lassen | ~120 | **ja** |
| 63-6 Kalender-Leiste | Punktreihe, Antippen markiert Zeitraum, Antworten in Tagesansicht | ~170 | **ja** (Artefakt „Challenges im Kalender“ als Ausgang) |
| 63-7 Abschrift | `challenges[].progress` für Claude | ~100 | nein |

### Diese Runde: 63-1 — Affected Files
- CREATE `Services/TrackerSchema.swift` (V1, V2, MigrationPlan)
- MODIFY `Services/TrackerModels.swift` (`challengeItemId: String?`)
- MODIFY `Meditationstimer iOS/Meditationstimer_iOSApp.swift` (makeModelContainer mit Plan)
- MODIFY `Meditationstimer.xcodeproj/project.pbxproj` (Fixture ins Testtarget, falls nicht über Ordner-Referenz)
- CREATE Tests + Fixture `LeanHealthTimerTests/Fixtures/tracker-v1.store`

**Risiko 63-1: Hoch** (Start der App hängt am Öffnen des Stores; `fatalError` bei Fehlschlag). Absicherung: Fixture-Test als Gate.

### Weitere Risiken
- Tageszuordnung kurz vor Mitternacht / Zeitzone: Einträge mit Mittag-Zeitstempel des Kalendertags (Lektion cutoffHour).
- Neue Revision mit kürzerer Impulsliste: Fortschritt bleibt, Rahmen gilt.
- Watch/Widget öffnen den Store nicht (geprüft, nicht abschließend).

### Open Questions
Keine für 63-1. Für 63-4–63-6 Entwurf vor Spec (PO-Freigabe).
