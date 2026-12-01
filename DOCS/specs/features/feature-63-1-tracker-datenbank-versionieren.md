---
entity_id: feature-63-1-tracker-datenbank-versionieren
type: feature
created: 2026-11-30
updated: 2026-11-30
status: draft
workflow: feat-63-impuls-challenge
issue: 63
epic: 44
round: 63-1
parent: openspec/specs/integrations/claude-challenge.md
risk: high
affected_files:
  - Services/TrackerSchema.swift
  - Services/TrackerModels.swift
  - Meditationstimer iOS/Meditationstimer_iOSApp.swift
  - LeanHealthTimerTests/TrackerSchemaMigrationTests.swift
  - LeanHealthTimerTests/Fixtures/tracker-v1/
---

# Tracker-Datenbank versionieren (#63, B5b, Runde 63-1 von 7)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Die Tracker-Datenbank bekommt eine Versionsnummer, damit die folgenden Runden der Impuls-Challenge sicher neue Felder ergänzen können. Hennings vorhandene Tracker und Einträge bleiben unverändert erhalten; die App startet mit einer bereits vorhandenen alten Datenbank. Diese Runde ändert nichts, was Henning sieht.

## Source

- Kontext und Analyse (Variante B, Runden-Schnitt, Risiko): `DOCS/context/feat-63-impuls-challenge.md`, Abschnitt „Analysis“, „Diese Runde: 63-1“
- Vorbild für Aufbau: `DOCS/specs/features/feature-61-2-erinnerung-antippen.md`

### Recherche (Internet, 2026-11-30)

Wird auf einen bisher unversionierten SwiftData-Store nachträglich `VersionedSchema` mit Migrationsplan eingeführt, scheitert das Öffnen mit „Cannot use staged migration with an unknown model version“ (bzw. Fehler 134140), sobald V1 nicht exakt (Prüfsumme der Entitäten) dem ausgelieferten Modell entspricht. Der Weg: heutiges Modell wörtlich als V1 einfrieren, Container mit V2 und Plan öffnen, gegen die Kopie eines echten Altbestands testen.

Quellen:
- https://developer.apple.com/forums/thread/769149
- https://developer.apple.com/forums/thread/761735
- https://developer.apple.com/forums/thread/742924
- https://mertbulan.com/never-use-swiftdata-without-versionedschema/

## Abgrenzung

- **Nicht in dieser Runde:** alles zur Challenge selbst (Annahme, Rücknahme, Fortschritt, Heute-Karte, Kalender-Leiste, Abschrift) = Runden 63-2 bis 63-7.
- Keine Änderung der Oberfläche, kein neuer sichtbarer Text, kein neuer `@AppStorage`-Schlüssel, keine Änderung an `Info.plist` oder Entitlements, keine neue Berechtigung, keine Audio-Dateien.
- Das neue Feld `challengeItemId` wird in dieser Runde von nichts gelesen oder geschrieben außer den Tests.
- Watch und Widget öffnen den Store nicht (Stand der Analyse, nicht abschließend); sie werden nicht angefasst, aber im Build geprüft.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine; die Entscheidung (Rahmen in UserDefaults, nur ein optionales Feld im Schema, Variante B) steht in der Analyse von #63.

Festgelegt:

- **V1 ist ein wörtlicher Einfrierstand** des heute ausgelieferten, unversionierten Modells: dieselben gespeicherten Eigenschaften mit Namen, Typen und Vorgabewerten, dieselbe Beziehung (`logs` mit `deleteRule: .cascade` und Gegenstück `tracker`). Berechnete Eigenschaften und Methoden gehören nicht in V1. Gemeinsam genutzte Wert-Typen (`TrackerType`, `TrackingMode` usw.) werden nicht kopiert, da sie als Rohwert gespeichert werden.
- **V2 ist das lebende Modell** (`Tracker`, `TrackerLog` aus `TrackerModels.swift`) plus `var challengeItemId: String? = nil` an `Tracker`.
- **Plan:** `TrackerMigrationPlan: SchemaMigrationPlan`, Schemas `[V1, V2]`, eine Stufe `.lightweight(fromVersion: V1, toVersion: V2)`.
- **Ein Weg zum Container:** Die drei Wege in `makeModelContainer()` (Standard-Store, `uitest-disk-store`, im Speicher) bauen ihr `ModelContainer` über eine gemeinsame, testbare Funktion `TrackerStore.makeContainer(configuration:)` in `TrackerSchema.swift` mit `Schema(versionedSchema: TrackerSchemaV2.self)` und `migrationPlan: TrackerMigrationPlan.self`. Damit prüft Test 4 genau den Weg, den die App geht.

**Alternativen:**
- Rückfall (siehe unten): nur das optionale Feld, ohne Versionierung (automatische leichtgewichtige Migration von SwiftData).
- Neue `@Model`s für Challenge-Rahmen in V2 (Variante A der Analyse): verworfen, bricht den reinen `ClaudeApply`.

## Dependencies

| Abhängigkeit | Art | Bemerkung |
|---|---|---|
| `Services/TrackerModels.swift` (`Tracker`, `TrackerLog`) | Quelle für V1-Einfrierstand und V2 | V1 muss Feld für Feld gleich bleiben |
| `makeModelContainer()` in `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | Aufrufer | alle drei Wege nutzen Schema V2 + Plan |
| SwiftData `VersionedSchema` / `SchemaMigrationPlan` (iOS 17+) | Framework | Ziel iOS 18.5+, verfügbar |
| Folgerunden 63-2 bis 63-7 | Dependents | nutzen `Tracker.challengeItemId` |

## Scope

App-Code, Grenze ±250 Zeilen, höchstens 5 Dateien; Tests und Fixture zählen nicht. Erwartet 3 App-Dateien, etwa 95 Zeilen.

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Services/TrackerSchema.swift` | neu | `TrackerSchemaV1` (eingefroren, Version 1.0.0), `TrackerSchemaV2` (2.0.0), `TrackerMigrationPlan`, `TrackerStore.makeContainer(configuration:)` | 80 |
| `Services/TrackerModels.swift` | ändern | `var challengeItemId: String? = nil` an `Tracker`, sonst nichts | 2 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | ändern | `makeModelContainer()`: drei Wege über `TrackerStore.makeContainer` | 12 |

`project.pbxproj` bleibt unberührt, wenn der Projektordner synchronisierte Gruppen nutzt; sonst wird die Fixture dort dem Testtarget als Ressource zugeordnet (vierte App-Datei, ohne Zeilenbudget, da Projektdatei). Hängt `Services/` an mehreren Targets (Watch, Widget), muss `TrackerSchema.swift` dort mitkompiliert werden, wo `TrackerModels.swift` kompiliert wird; der Build aller Targets prüft das (AC-9).

Testdateien (nicht im Budget): `LeanHealthTimerTests/TrackerSchemaMigrationTests.swift` und `LeanHealthTimerTests/Fixtures/tracker-v1/`.

## Fixture Altbestand

- **Erzeugung vor der Schemaänderung.** Im RED-Schritt, solange `TrackerModels.swift` noch ohne `challengeItemId` ist, erzeugt ein Generator ein Store aus dem **heutigen, unveränderten Modell** (`Schema([Tracker.self, TrackerLog.self])`, `ModelConfiguration(url:)`, kein Plan, also genau so, wie `makeModelContainer()` heute öffnet). Der Commit-Stand der Erzeugung wird im Fixture-Ordner in `README.md` festgehalten.
- **Inhalt (realistisch):**
  - NoAlc-Tracker mit `levelsData`, `successConditionData`, `rewardConfigData`, `dayAssignmentRaw`, `storageStrategyRaw`, `healthKitType`, `supportsReminders`, `smartReminderID`, `defaultLookbackHours`, `showInCalendar`, `displayOrder`
  - Zähler-Tracker mit `dailyGoal`, `showInWidget`, `widgetOrder`
  - Ja/Nein-Tracker, außerdem ein inaktiver (`isActive == false`)
  - Einträge mit `note`, `trigger`, `location`, `value` nil und nicht nil, `syncedToHealthKit` wahr und falsch, mehrere Zeitstempel (auch kurz vor Mitternacht)
  - Alle Beziehungen `Tracker.logs` ↔ `TrackerLog.tracker` gesetzt
- **Dateien:** Store samt `-wal` und `-shm`, falls vorhanden, sonst ein vorher per Checkpoint auf eine Datei zusammengeführtes Store. Ordner `LeanHealthTimerTests/Fixtures/tracker-v1/` mit `README.md`, wird als Testressource eingebunden.
- **Reproduzierbar:** Der Generator bleibt im Repo (Test `testGeneratorSchreibtFixture` nur bei gesetzter Umgebungsvariable `TRACKER_FIXTURE_GENERATE=<Zielordner>`, sonst übersprungen). Nach der Schemaänderung schreibt er über `TrackerSchemaV1` allein; die Echtheit der eingecheckten Datei (aus dem unveränderten Modell) belegt Test 3, nicht der Generator.
- Tests arbeiten immer auf einer **Kopie** in einem temporären Ordner; die eingecheckte Fixture wird nie geöffnet.

## Expected Behavior

- Input: ein vorhandenes Store, erzeugt vom bisherigen Modell, ohne Versionskennung.
- Output: App und Tests öffnen es mit `TrackerSchemaV2` und `TrackerMigrationPlan`; alle Tracker, Einträge und Beziehungen sind unverändert, `challengeItemId` ist bei allen vorhandenen Trackern `nil`.
- Side effects: Beim ersten Öffnen schreibt SwiftData die neue Modellversion in das Store (leichtgewichtige Migration, kein Datenverlust). Ein späteres Zurück auf eine App-Version ohne `challengeItemId` ist nicht Teil der Zusage.

### Regeln

- **R1.** V1 entspricht in Entitäten, Eigenschaften, Typen, Optionalität und Beziehung dem ausgelieferten Modell; sonst scheitert das Öffnen des Altbestands (siehe Rückfall).
- **R2.** V2 unterscheidet sich von V1 nur durch das optionale Feld `challengeItemId` (Vorgabe `nil`); die Stufe ist `.lightweight`.
- **R3.** Alle drei Wege der App (Standard-Store, `uitest-disk-store`, Speicher) nutzen `TrackerStore.makeContainer`. Der `fatalError` bei Fehlschlag in `makeModelContainer()` bleibt als letzte Absicherung, wird aber durch die Tests auf Altbestand nicht erreicht.
- **R4.** Bestehende Tests, die `Schema([Tracker.self, TrackerLog.self])` selbst bauen (Speicher-Container ohne Plan), bleiben unverändert und grün.

### Rückfall (nur Tech Lead, nur während der Umsetzung)

Beweist Test 3 (AC-3), dass V1 nicht exakt dem ausgelieferten Modell entspricht und sich nicht angleichen lässt, entscheidet der Tech Lead: `VersionedSchema` und Plan entfallen, es bleibt nur das optionale Feld `challengeItemId` (automatische leichtgewichtige Migration), `TrackerStore.makeContainer` baut mit `Schema([Tracker.self, TrackerLog.self])` ohne Plan. Die Fixture-Tests AC-1 und AC-2 gelten unverändert; AC-3 entfällt dann, und die Änderung steht mit Begründung im Changelog dieser Spec und im Issue #63.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`. Ein Testlauf zählt nur mit `Executed N tests` bzw. `Test case … passed` mit N ≥ 1.

- **AC-1:** (Unit) **Altbestand bleibt erhalten.** Given eine Kopie der Fixture in einem temporären Ordner, When sie über `TrackerStore.makeContainer` mit `TrackerSchemaV2` und `TrackerMigrationPlan` geöffnet wird, Then sind Anzahl und Namen aller Tracker und Einträge gleich der Fixture, jedes gespeicherte Feld (inklusive `levelsData`, `successConditionData`, `rewardConfigData`, `dayAssignmentRaw`, `storageStrategyRaw`, `smartReminderID`, `displayOrder`, `dailyGoal`, `showInCalendar`, `note`, `trigger`, `location`, `value` nil und nicht nil, `timestamp`) ist unverändert, jeder Eintrag hängt am selben Tracker (`tracker.logs` und `log.tracker` stimmen), und `challengeItemId == nil` bei jedem Tracker. Test: `testAltbestandOeffnetMitV2UndBleibtVollstaendig`.
- **AC-2:** (Unit) **Neues Feld speichern und lesen.** Given die geöffnete Fixture-Kopie, When ein Tracker `challengeItemId = "claude.test-challenge"` erhält, gespeichert, der Container freigegeben und die Datei neu geöffnet wird, Then ist der Wert gelesen gleich, die übrigen Tracker haben weiter `nil`, und die Eintragszahl ist unverändert. Test: `testChallengeItemIdUeberlebtNeuoeffnung`.
- **AC-3:** (Unit) **V1 entspricht dem ausgelieferten Modell.** Given eine frische Kopie der Fixture, When sie allein mit `Schema(versionedSchema: TrackerSchemaV1.self)` und ohne Plan geöffnet wird, Then gelingt das ohne Fehler und liefert dieselben Tracker und Einträge wie in AC-1 (ohne `challengeItemId`). Das belegt, dass V1 die Prüfsumme des ausgelieferten Stores trifft. Test: `testFixtureOeffnetMitV1Allein`.
- **AC-4:** (Unit) **Weg der App.** Given eine Kopie der Fixture als Datei, When der Container mit der Konfiguration des Weges `uitest-disk-store` (`ModelConfiguration(url:)`) über `TrackerStore.makeContainer` gebaut wird, Then entsteht er ohne Fehler und enthält die Daten aus AC-1; Given die Konfiguration des Standard-Weges auf einer Kopie (benannte URL, nicht das echte Store) bzw. im Speicher (`isStoredInMemoryOnly: true`), Then entsteht der Container ebenso ohne Fehler (Speicher leer). Test: `testContainerFunktionAlleWege`.
- **AC-5:** (Unit) **Frisches Store.** Given kein vorhandenes Store, When der Container über `TrackerStore.makeContainer` gebaut und ein Tracker mit Eintrag gespeichert wird, Then lässt er sich nach Neuöffnung lesen (Neuinstallation funktioniert). Test: `testFrischesStoreMitV2`.
- **AC-6:** (Unit) **V1 und V2 unterscheiden sich nur im neuen Feld.** Given `TrackerSchemaV1` und `TrackerSchemaV2`, Then sind ihre Versionen 1.0.0 und 2.0.0, ihre Entitätsnamen `Tracker` und `TrackerLog`, und die Eigenschaftsnamen von `Tracker` in V2 sind die von V1 plus `challengeItemId`. Test: `testSchemaVersionenUndFelder`.
- **AC-7:** (Unit) **Bestand an Tests grün.** Given die vollständige Unit-Suite, Then ist sie grün, und bestehende Tests mit `Schema([Tracker.self, TrackerLog.self])` laufen ohne geänderte Erwartung. Nachweis: `Executed N tests` mit N ≥ 1, 0 Fehler.
- **AC-8:** (Durchlauf, „App benutzen“, durch Claude im Simulator) **Start mit Altbestand.** Given der Simulator `iPhone 17 Pro` (iOS 27.2), die Fixture als `Application Support/uitest.store` abgelegt (samt `-wal`/`-shm`, falls vorhanden) und Start mit `uitest-disk-store` ohne `uitest-reset-store`, When die App startet und der Tab Tracker geöffnet wird, Then startet sie ohne Absturz und ohne `fatalError`, und die Tracker aus der Fixture sind mit ihren Namen sichtbar (Screenshot und Protokoll im Validierungsbericht). Kein Gerät von Henning.
- **AC-9:** (Umfang und Build) **Diff.** Given der Diff, Then sind es höchstens die drei App-Dateien dieser Spec (zuzüglich `project.pbxproj` nur, falls nötig), die Testdatei, die Fixture, diese Spec und Workflow-Dokumente; Produktiv-Diff höchstens 250 Zeilen, keine Funktion über 50 Zeilen; iOS, Watch und Widget bauen; kein neuer Eintrag in `Localizable.xcstrings`, `Info.plist`, `@AppStorage`. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD`, Builds.
- **AC-10:** (Reihenfolge) **Fixture vor Schemaänderung.** Given die Commit-Folge, Then liegt der Commit mit der Fixture vor dem Commit, der `challengeItemId` in `TrackerModels.swift` ergänzt, und `README.md` der Fixture nennt den Stand, aus dem sie erzeugt wurde. Nachweis: `git log` der beiden Pfade.

## Test Plan

- Unit: AC-1, AC-2 (Altbestand vollständig, neues Feld speichern und neu öffnen)
- Unit: AC-3 (V1 allein öffnet die Fixture, Beweis der Prüfsumme)
- Unit: AC-4, AC-5 (Containerfunktion für alle Wege, frisches Store)
- Unit: AC-6 (Versionen und Felder von V1/V2)
- Unit: AC-7 (vollständige Suite grün)
- Durchlauf: AC-8 (Simulator, Start mit Fixture-Store über `uitest-disk-store`)
- Umfang, Build, Reihenfolge: AC-9, AC-10
- Kein neuer UI-Test: die Runde ändert nichts Sichtbares; der Durchlauf AC-8 deckt den Start ab.

## Risiken

- **Hoch: App-Start hängt am Öffnen des Stores** (`fatalError` in `makeModelContainer()`). Absicherung: AC-1, AC-3, AC-4 als Gate, AC-8 als Durchlauf mit echtem Altbestand.
- **V1 trifft die Prüfsumme nicht:** Fehler „unknown model version“. Zuerst Abweichungen suchen (Vorgabewerte, Optionalität, Beziehung); gelingt der Angleich nicht, gilt der Rückfall.
- **Fixture aus dem falschen Stand:** Erzeugt nach der Schemaänderung wäre sie wertlos. AC-10 und AC-3 prüfen das.
- **Kopie statt Original:** Tests öffnen nie die eingecheckte Datei, da SwiftData sie beim Öffnen verändert.
- **Swift 6:** `@Model`-Klassen innerhalb von Enums müssen mit der Nebenläufigkeitsprüfung übersetzen; sonst Anpassung am Enum, nicht am Modell.
- **Mehrere Targets:** Falls Watch oder Widget `TrackerModels.swift` mitkompilieren, muss `TrackerSchema.swift` dort ebenfalls hinein (AC-9).

## Definition of Done

- [ ] AC-1 bis AC-6 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1 (kein Nulllauf).
- [ ] Vollständige Unit-Suite grün (AC-7), bestehende Tests ohne geänderte Erwartung.
- [ ] Durchlauf AC-8: App startet im Simulator mit der Fixture über `uitest-disk-store`, Tracker sichtbar, Belege im Validierungsbericht.
- [ ] Build grün für iOS (Simulator `iPhone 17 Pro`, iOS 27.2), Watch und Widget.
- [ ] AC-9 und AC-10 erfüllt: Umfang, keine neuen Texte, Schlüssel oder Berechtigungen, Fixture vor Schemaänderung.
- [ ] Issue #63 mit Stand der Runde 63-1 aktualisiert (nächste Runde: 63-2 Annahme und Rücknahme).

## Changelog

- 2026-11-30: Initial spec created (Runde 63-1, Variante B der Analyse, Rückfall dokumentiert)
