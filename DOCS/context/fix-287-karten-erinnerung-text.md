# Context: fix-287-karten-erinnerung-text (#287)

## Request Summary
Eine Erinnerung an eine Karte („Schlaf-Check“) zeigt in der Erinnerungsliste „… keine Meditation“. Der Text soll zur Karte passen, DE und EN, belegt per UI-Test mit gelieferter Karten-Erinnerung. Bereich: Gewohnheiten, Baustein Karte mit Erinnerung; Lieferung und Mitteilung funktionieren bereits, falsch ist nur der Listentext.

## Related Files
| File | Relevance |
|------|-----------|
| `Meditationstimer iOS/Models/SmartReminder.swift` | `description` wertet `target` nicht aus, nur `trackerName` und `activityType` |
| `Meditationstimer iOS/Models/ClaudeApply.swift` (`applyReminder`) | setzt bei Ziel `.card` `activityType = .mindfulness` |
| `Meditationstimer iOS/SmartReminderEngine.swift` (`isDoneToday`) | Karte: erledigt bei Eintrag am selben Kalendertag, `lookbackHours` ohne Wirkung |
| `Meditationstimer iOS/SmartRemindersView.swift:362`, `Tracker/TrackerEditorSheet.swift:172` | zeigen `description` an |
| `Meditationstimer iOS/Localizable.xcstrings` | Texte DE/EN, Rahmen `%@ at %@ if %@` |
| `LeanHealthTimerUITests/ReminderListUITests.swift` | Liste mit gelieferten Erinnerungen, Zeile `reminder.row.<itemId>` |
| `Contracts/deliveries/vertrag/s10-schlaf-check-erinnerung.json` | vorhandenes Beispielpaar mit Ziel Karte |

## Existing Patterns
- Bedingungstexte als Katalogschlüssel mit DE und EN, eingesetzt in den Rahmen.
- UI-Tests ohne erzwungene Sprache, Wortlaut über `UITestCatalog.text`.

## Dependencies
- Upstream: `ReminderTarget.card(itemId:)`, Claude-Lieferung.
- Downstream: zwei Anzeigestellen; Planung und Mitteilung nutzen `description` nicht.

## Existing Specs
- `DOCS/specs/features/feature-238-s10b-erinnerung.md`, Spec zu #178 (S10).

## Risks & Considerations
- Keine Stundenangabe bei Karten: Sie wäre falsch, weil der Kalendertag zählt.
- Selbstfüllende Karten haben nie Einträge, ihre Erinnerung kommt immer; der Text muss auch dafür stimmen.
- `activityType` nicht ändern (gespeicherte Daten, Editor, Planung).
- Nebenbefund außerhalb: „no %@ logged in the last %d hours“ ohne deutsche Übersetzung.

## Analysis

**Art:** Bug. **Bereich/Baustein:** Gewohnheiten, Karte mit Erinnerung. Von Claude lieferbar: ja (unverändert), falsch ist nur der Listentext.

### Ursache (belegt im Code, unabhängig bestätigt)
- `ClaudeApply.swift:326-336` setzt bei Ziel `.card` `activityType = .mindfulness` und `target = .card`.
- `SmartReminder.swift:107-161` (`description`) liest `target` nie; ohne `trackerName` entscheidet `activityType`, also „keine Meditation“.
- `SmartReminderEngine.swift:694-698`: Karte gilt als erledigt bei Eintrag am selben Kalendertag, `lookbackHours` ohne Wirkung. Ein Wochenrhythmus der Karte wirkt auf die Erinnerung nicht.

### Varianten
| Variante | Text | Bewertung |
|---|---|---|
| A (empfohlen) | DE „an diesem Tag noch kein Eintrag da ist“, EN „there is no entry for that day yet“ | entspricht dem Verhalten, ein neuer Katalogschlüssel |
| B Kartenname im Text | „‚Schlaf-Check‘ noch nicht eingetragen ist“ | Name steht nicht in der Erinnerung, Liste hinge an der Datenbank; der Titel nennt ihn meist schon |
| C ohne Bedingung | „Täglich um 21:30“ | verschweigt, dass die Erinnerung bei Eintrag entfällt, Sonderfall im Rahmen |

Keine ADR kippt dadurch.

### Umfang
- App: `SmartReminder.swift` (Zweig `.card` vor den übrigen Fällen), `Localizable.xcstrings` (ein Schlüssel DE/EN); etwa 20 Zeilen. Risiko niedrig.
- Tests, zuerst rot: Unit-Test `description` für Karte samt Gegenprobe Meditation unverändert; Katalogtext in beiden Sprach-Bundles (Muster `WorkoutSpracheTests.swift:40-62`); UI-Test in `ReminderListUITests` mit gelieferter Karten-Erinnerung und `UITestCatalog.text`, je ein Lauf auf deutschem und englischem Simulator.
- Vor dem UI-Test `Tests/release/test-234-sprache.sh` beachten (keine Textsuche, keine erzwungene Sprache).
- `activityType` bleibt unverändert.

### Befunde außerhalb des Umfangs (nur im Issue nennen)
- Der Editor einer Karten-Erinnerung zeigt als Anlass „Meditation“ und einen Rückblick in Stunden, der für Karten nicht wirkt (`SmartRemindersView.swift:429-435, 489-499`).
- „no %@ logged in the last %d hours“ ohne deutsche Übersetzung.
