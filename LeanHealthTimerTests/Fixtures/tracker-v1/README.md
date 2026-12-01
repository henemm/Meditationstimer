# Fixture: Tracker-Altbestand V1 (#63, Runde 63-1)

`tracker-v1.store` ist ein SwiftData-Store aus dem **ausgelieferten, unversionierten Modell**
(`Schema([Tracker.self, TrackerLog.self])`, `ModelConfiguration(url:)`, kein Migrationsplan),
also genau so, wie `makeModelContainer()` vor #63 geöffnet hat.

- Erzeugt am 2026-11-30 aus dem Stand `origin/main` 5ef4271 (`Services/TrackerModels.swift` ohne `challengeItemId`).
- Generator: `TrackerSchemaMigrationTests.testGeneratorSchreibtFixture`, nur mit
  `TEST_RUNNER_TRACKER_FIXTURE_GENERATE=<Zielordner>` (sonst übersprungen).
- Inhalt: 4 Tracker (NoAlc mit Stufen, Wasser-Zähler, Ja/Nein, inaktiver Saboteur), 6 Einträge;
  feste Werte in `TrackerFixtureV1` derselben Testdatei.
- Die `-wal`-Datei war nach dem Schließen leer (0 Byte), daher liegt nur die Hauptdatei im Repo.
- Tests öffnen **nie** diese Datei, sondern immer eine Kopie in einem temporären Ordner,
  weil SwiftData sie beim Öffnen migriert.
