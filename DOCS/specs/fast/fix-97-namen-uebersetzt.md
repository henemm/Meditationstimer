---
entity_id: fix-97-namen-uebersetzt
type: bugfix
created: 2026-12-27
updated: 2026-12-27
status: draft
workflow: fix-97-namen-uebersetzt
issue: 97
---

# Mini-Spec: Namen von Vorlagen-Trackern und Stimmungsstufen überall übersetzt (#97)

Von Claude lieferbar: nicht betroffen (reine Anzeige); Namen aus Lieferungen von Claude und selbst gewählte Namen bleiben unverändert.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Gewohnheiten (Tracker). **Baustein:** Anzeige des Tracker-Namens.
- **Gibt es schon:** `TrackerRow` übersetzt den Namen per `String(localized: String.LocalizationValue(tracker.name))`; Stufen haben `TrackerLevel.localizedLabel`.
- **Echter Unterschied:** `LevelSelectionView:64` und `:148` und `SmartRemindersView:499` zeigen `tracker.name` roh. Im Katalog fehlen zudem die Schlüssel der Vorlagen „Drink Water“ usw. und der Stufen „Awful … Great“, „Low/Medium/High“; dort bleibt auch die Liste englisch.

## Ursache

Gespeichert wird der englische Schlüssel (`TrackerPreset.name`). Anzeige ohne Übersetzung an den genannten Stellen; Katalog unvollständig (`Localizable.xcstrings`).

## Entscheidungen

1. **Eine Quelle:** `Tracker.displayName` (Services/TrackerModels.swift) = die bestehende Zeile aus `TrackerRow`. `TrackerRow`, `LevelSelectionView` (Titel und Navigationstitel) und `SmartRemindersView` (Auswahl) nutzen sie. Schlüssel ohne Katalogeintrag (eigene Namen, Lieferungen von Claude) kommen unverändert zurück.
2. **Katalog:** fehlende Schlüssel ergänzt, Deutsch = `TrackerPreset.localizedName` bzw. übliche Stufenwörter, Englisch = Schlüssel. Vor der Änderung Hauptstand geholt (#91 ändert dieselbe Datei).
   *Alternative:* `preset.localizedName` beim Anlegen speichern; verworfen, weil gespeicherte Namen sprachfest wären und Bestand nicht mitzöge.
3. ~~Nicht angefasst: `HabitStripView`~~ — abgelöst durch F002 (Klarstellungen).

## Acceptance Criteria

- **AC-1:** Für jede Vorlage in `TrackerPreset.all` hat der Katalog Deutsch (gleich `localizedName`) und Englisch für `preset.name`.
- **AC-2:** Für jede Stufe der Vorlagen-Stufenlisten (Stimmung, Energie) hat der Katalog Deutsch und Englisch für `labelKey`.
- **AC-3:** `Tracker.displayName` liefert für eine Vorlage den Katalogwortlaut der laufenden Sprache (Englisch im Test), für einen eigenen Namen den Namen selbst.
- **AC-4:** `LevelSelectionView` und `SmartRemindersView` zeigen `displayName`, kein rohes `tracker.name`; ein Test über die Quelltexte belegt das.

## Scope

Geändert: `Services/TrackerModels.swift`, `Tracker/TrackerRow.swift`, `Tracker/LevelSelectionView.swift`, `SmartRemindersView.swift`, `Localizable.xcstrings`; neu ein Unit-Test. Keine neuen Berechtigungen, keine AppStorage-Schlüssel, keine Audio-Dateien.

## Definition of Done

Neue Tests erst rot, dann grün; Build grün; betroffene Tests (Tracker, Katalog) grün; Hauptstand eingeholt, ausgeliefert, Issue geschlossen.

## Test Plan

Unit-Test `TrackerAnzeigeNameTests` liest den Katalog (Muster `UITestCatalog`) und prüft AC-1 bis AC-3 in englischer Simulatorsprache; AC-4 im selben Test: er liest die Quelltexte von `LevelSelectionView` und `SmartRemindersView` und verlangt `displayName`, kein `Text(tracker.name)`, `Text("\(tracker.icon) \(tracker.name)")` oder `.navigationTitle(tracker.name)`. Kurzer Lauf nur dieser Klasse über `Scripts/mit-sperren.sh`.

## Klarstellungen

- Adversary F001 (2026-12-27, Tech Lead): Das Ticketziel „überall“ gilt; `DayDetailSheet` (Tagesdetail) zeigt den Namen ebenfalls über `displayName` (Feld in `TrackerDayEntries.Row`). Test AC-4 prüft auch dessen Quelltext. Scope erweitert um `Services/TrackerDayEntries.swift` und `Views/DayDetailSheet.swift`.
- Adversary F002 (Tech Lead): `HabitStripView` zeigt Vorlagen-Tracker (z. B. Stimmung) in der Kalender-Leiste; `displayName` lässt Namen aus Lieferungen von Claude unverändert, daher kein Widerspruch zu Entscheidung 3. Titel und Bedienhilfe-Beschriftung nutzen `displayName`; Test AC-4 prüft die Datei mit.
- Adversary F003 (Tech Lead): Die Ziel-Zeile der Challenge-Karte zeigt den Namen aus der Lieferung von Claude bzw. dem versteckten Challenge-Tracker; das ist kein Vorlagenname und bleibt außerhalb von #97.
