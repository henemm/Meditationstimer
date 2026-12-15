---
entity_id: fix-287-karten-erinnerung-text
type: bugfix
created: 2026-12-15
updated: 2026-12-15
status: draft
workflow: fix-287-karten-erinnerung-text
---

# Fix: Erinnerung an eine Karte nennt in der Liste die richtige Bedingung (#287)

## Approval

- [ ] Approved

## Purpose

Eine Erinnerung an eine Karte (Beispiel „Schlaf-Check“) steht in der Erinnerungsliste mit „… in den letzten 12 Stunden
keine Meditation“. Das ist falsch: Sie kommt, solange für die Karte an diesem Tag noch nichts eingetragen ist. Die Liste
nennt künftig genau das. Von Claude lieferbar: ja, unverändert; Lieferung, Planung und Mitteilung funktionieren bereits.

## Source

| Feld | Wert |
|------|------|
| Entity | `fix-287-karten-erinnerung-text` |
| Kontext & Analyse | `DOCS/context/fix-287-karten-erinnerung-text.md` (Abschnitt „Analysis“) |
| Ticket | #287 (Fund der Kettenprobe #262; PO-Entscheidung 2026-12-12: Ticket anlegen) |
| Bereich / Baustein | Gewohnheiten, Karte mit Erinnerung |

## Root Cause

- `ClaudeApply.applyReminder` setzt bei Ziel `.card` `activityType = .mindfulness` (Platzhalter) und `target = .card(itemId:)`.
- `SmartReminder.description` wertet `target` nie aus. Ohne `trackerName` entscheidet `activityType`, also „keine Meditation“.
- Tatsächliche Bedingung (`SmartReminderEngine.isDoneToday`): Eine Karte gilt als erledigt, wenn am selben Kalendertag ein
  Eintrag existiert. `lookbackHours` wirkt bei Karten nicht.

## Sichtbarer Text

| | Heute | Neu |
|---|---|---|
| DE | Täglich um 21:30 wenn in den letzten 12 Stunden keine Meditation | Täglich um 21:30 wenn an diesem Tag noch kein Eintrag da ist |
| EN | Daily at 9:30 PM if no meditation in the last 12 hours | Daily at 9:30 PM if there is no entry for that day yet |

Der Rahmen („… um … wenn …“) bleibt unverändert. Verworfen: Kartenname im Text (steht nicht in der Erinnerung, der Titel
nennt ihn meist schon) und Weglassen der Bedingung (verschweigt, dass die Erinnerung bei Eintrag entfällt).

## Scope

- **Dateien:** 2 App-Dateien, 2 Testdateien. **Geschätzt:** ca. +21/-0 Zeilen App-Code, ca. 120 Zeilen Tests. **Risiko:** niedrig.
- **Enthalten:** der Bedingungstext für Erinnerungen mit Ziel Karte, Deutsch und Englisch.
- **Nicht enthalten:** Editor, Planung, Mitteilungstext, Lieferformat, Dienst.

## Affected Files

- `Meditationstimer iOS/Models/SmartReminder.swift` (MODIFY): in `description` zuerst Ziel `.card` prüfen, ca. 3 Zeilen
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY): ein neuer Schlüssel `there is no entry for that day yet` mit DE und
  EN, `extractionState: manual`, `state: translated`, ca. 18 Zeilen
- Tests: neue Datei `LeanHealthTimerTests/ReminderKartenTextTests.swift`, neue Methode in
  `LeanHealthTimerUITests/ReminderListUITests.swift`

## Implementation Details

In `SmartReminder.description` steht vor dem Zweig für `trackerName`: Ist `target` ein `.card`, lautet die Bedingung
`NSLocalizedString("there is no entry for that day yet", …)`, ohne Stundenangabe. Alle übrigen Zweige bleiben wie sie sind.
`activityType` der gelieferten Erinnerung bleibt unverändert (gespeicherte Daten, Editor und Planung hängen daran).

## Expected Behavior

- **Input:** eine Erinnerung mit Ziel Karte, gleich welcher `lookbackHours` und Wochentage.
- **Output:** Tage, Uhrzeit und die neue Bedingung in der Sprache der App.
- **Side effects:** keine. Keine neuen Berechtigungen, keine geänderten AppStorage-Schlüssel, Planung und Mitteilungstext
  unverändert. Der neue Text erscheint nur in der Erinnerungsliste; der Gewohnheits-Editor zeigt nur
  Erinnerungen mit `trackerID`, und die haben Karten-Erinnerungen nicht.

## Acceptance Criteria

- **AC-1:** Given eine von Claude gelieferte tägliche Erinnerung an die Karte „Schlaf-Check“ / When Henning die
  Erinnerungsliste öffnet / Then zeigt die Zeile die Bedingung „an diesem Tag noch kein Eintrag da ist“ (Deutsch) bzw.
  „there is no entry for that day yet“ (Englisch) und keine Aussage über Meditation.
  - Test: UI-Test in `ReminderListUITests` mit der Lieferung aus `vertrag/s10b-schlaf-check-taeglich.json`, erwarteter
    Wortlaut aus `UITestCatalog.text`; je ein Lauf auf deutsch und auf englisch eingestelltem Simulator.
- **AC-2:** Given eine Karten-Erinnerung mit Rückblick 1 Stunde oder 12 Stunden und mit einzelnen Wochentagen / When ihre
  Beschreibung gebildet wird / Then steht dort dieselbe Karten-Bedingung ohne Stundenangabe, Tage und Uhrzeit bleiben richtig.
  - Test: Unit-Test auf `SmartReminder.description`.
- **AC-3:** Given Erinnerungen an Meditation, Workout, NoAlc, ein Preset oder einen Tracker / When ihre Beschreibung gebildet
  wird / Then lautet sie wortgleich wie bisher, mit Stundenangabe.
  - Test: Unit-Test als Gegenprobe je Art.
- **AC-4:** Given der neue Text im Übersetzungskatalog / When die App auf Deutsch oder Englisch läuft / Then liegt in beiden
  Sprachen genau der Wortlaut aus „Sichtbarer Text“ vor.
  - Test: Unit-Test gegen beide Sprach-Bundles der App (Muster `WorkoutSpracheTests`).

## Test Plan

AC-1, AC-2 und AC-4 sind vor der Änderung rot, AC-3 ist die Gegenprobe und schon vorher grün. Builds und Testläufe nur über
`Scripts/mit-sperren.sh`, der UI-Test auf eigenem Simulator (`SIMULATOR_NAME`). `Tests/release/test-234-sprache.sh` und
`Tests/release/test-229-6-paare.sh` bleiben grün. Keine Komplett-UI-Suite, der Umfang ist ein Anzeigetext.

## Definition of Done

- AC-1 bis AC-4 durch Tests belegt, zuerst rot (AC-3 als Gegenprobe), dann grün, jeweils mit `Executed N tests`, N ≥ 1.
- UI-Test auf Deutsch und auf Englisch grün, Bild der Liste in beiden Sprachen am Issue.
- Unit-Tests der App grün, Build grün, unabhängige Prüfung bestanden.
- Änderung ausgeliefert, Belegkommentar am Issue, danach #287 geschlossen.

## Known Limitations

Außerhalb dieses Umfangs, nur am Issue genannt:

- Der Editor einer Karten-Erinnerung zeigt als Anlass „Meditation“ und einen Rückblick in Stunden, der bei Karten nicht wirkt.
- `no %@ logged in the last %d hours` (Erinnerung an einen Tracker) hat keine deutsche Übersetzung.
- Karten, die sich selbst füllen, haben nie einen Eintrag; ihre Erinnerung kommt an jedem gewählten Tag. Der Text bleibt richtig.

## Changelog

- 2026-12-15: Erste Fassung
