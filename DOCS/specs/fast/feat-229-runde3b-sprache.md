---
entity_id: feat-229-runde3b-sprache
type: feature
created: 2026-12-10
updated: 2026-12-10
status: draft
workflow: feat-229-runde3b-sprache
issue: 229
epic: 160
step: S12/11, Restabschluss Runde 3b (Rest von AC-17)
---

# S12 Runde 3b: Die letzten drei Testgruppen laufen in jeder Sprache (#229, Epic #160)

Von Claude lieferbar: ja, unverändert. Diese Runde baut keine neue Fähigkeit; sie macht den Nachweis der Lieferungen aus S2 (Atem), S3 (Löschen mit Rückfrage) und S4 (Stille und Glocken) unabhängig von der Sprache.

## Problem

`AtemLieferungUITests`, `LoeschenRueckfrageUITests` und `MeditationLieferungUITests` erzwingen Deutsch und suchen Knöpfe über deutschen Text. Fehler, die nur auf Englisch auftreten, fallen so nie auf. `Tests/release/test-234-sprache.sh` führt die drei Dateien deshalb als Ausnahme „Runde 3b“.

## Ziel vor Ticket

- **Bereich:** Meditation (S2, S4), Löschen in Meditation, Workout und Erinnerungen (S3). **Baustein:** Prüfmittel, keine neue Form.
- **Was die App schon kann:** alles Geprüfte, samt deutschen und englischen Texten. **Echter Unterschied:** Kennungen an Knöpfen, die bisher nur über Text auffindbar sind.

## Lösung

1. **Kennungen in der App** (nur Kennungen, kein Text, kein Aussehen):
   - `AtemView`: `atem.row.<Name>.start`, `atem.session.end`, `atem.editor.save`, `atem.editor.cancel` (beide Fenster), `atem.editor.delete`, `atem.editor.deleteConfirm`
   - `MeditationTab`: `atem.list.heading`
   - `WorkoutProgramsView`: `workout.setEditor.deleteConfirm`
   - `SmartRemindersView`: `reminder.delete` (Wischen), `reminder.deleteConfirm`
2. **Texte aus dem Katalog:** Wo ein sichtbarer Text selbst geprüft wird (Abschnittszeile, Zeilentext, Überschrift, Rückfrage), liest der Test den erwarteten Wortlaut aus `Localizable.xcstrings` in der Sprache des Simulators (neuer Helfer `UITestCatalog.swift`). Fehlt eine Übersetzung, scheitert der Test.
3. **Gemeinsame Helfer:** `DeleteConfirmHelper` erkennt die Rückfrage in beiden Sprachen; `KetteMeditationHilfe` findet Start und Ende über die neuen Kennungen statt über die Lage. Andere Testklassen, die diese Helfer nutzen, bleiben grün.
4. **Sprachprüfung:** Die drei Dateien kommen in die geprüfte Liste, die drei Ausnahmen „Runde 3b“ entfallen.

Die Kennung `Bearbeiten` am Knopf „…“ der Zeile bleibt: sie ist eine Kennung, kein Text, und sieben weitere Testklassen nutzen sie.

**Alternative (verworfen):** Knöpfe weiter über ihre Lage finden, ohne Änderung an der App. Das ist brüchig bei jeder Umgestaltung; die Kennungen machen auch die vorhandene Lage-Suche überflüssig. Keine ADR betroffen.

## Acceptance Criteria

- **AC-1:** Given die drei Testdateien, When `Tests/release/test-234-sprache.sh` läuft, Then prüft es sie als normale Dateien, findet weder erzwungene Sprache noch Textsuche, und keine Ausnahme nennt mehr „Runde 3b“; Beleg: Skript rot vor, grün nach der Umstellung.
- **AC-2:** Given ein Simulator auf Deutsch, When alle Tests der drei Klassen ohne Wiederholung laufen, Then sind alle grün mit `Executed N tests`, N gleich der Zahl der Testmethoden.
- **AC-3:** Given ein Simulator auf Englisch, When alle Tests der drei Klassen ohne Wiederholung laufen, Then sind alle grün mit derselben Zahl, und die App zeigt dabei nachweislich englische Texte.
- **AC-4:** Given die Umstellung, When man jede Prüfung vorher und nachher vergleicht, Then ist keine Zusicherung entfallen oder schwächer: Wortlaut der Rückfrage (Titel mit Namen, Text, roter Knopf), Abschnittszeile, Zeilentext, Überschrift, fehlendes „Löschen“ bei Mitgeliefertem, fehlendes „Speichern“ bei Stille, Mindest- und Höchstzeiten.
- **AC-5:** Given die Negativprüfungen „kein Löschen bei Mitgeliefertem“ und „kein Bearbeiten bei Stille“, When in einer Wegwerf-Kopie der Knopf dort doch erscheint, Then werden die Tests rot; am echten Stand sind sie grün.
- **AC-6:** Given die geänderten gemeinsamen Helfer, When die Klassen laufen, die sie nutzen (`MeditationSatzUITests`, `MeditationSperrbildschirmUITests`, `KetteMeditation…UITests`, Lösch-Schritte in `AtemKreisUITests`, `AtemSectionsUITests`, `ClaudeSpeichernUITests`), Then bleiben sie grün.
- **AC-7:** Given die App, When Nutzer sie auf Deutsch oder Englisch bedienen, Then sehen und hören sie dasselbe wie vorher: kein Text, keine Beschriftung, kein Aussehen geändert, nur Kennungen ergänzt.

## Scope

App (4, etwa 15 Zeilen): `Meditationstimer iOS/Tabs/AtemView.swift`, `Meditationstimer iOS/Tabs/MeditationTab.swift`, `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift`, `Meditationstimer iOS/SmartRemindersView.swift`

Tests und Skripte (zählen nicht): `AtemLieferungUITests.swift`, `LoeschenRueckfrageUITests.swift`, `MeditationLieferungUITests.swift`, `DeleteConfirmHelper.swift`, `KetteMeditationHilfe.swift`, `UITestCatalog.swift` (neu), `Tests/release/test-234-sprache.sh`

## Test Plan

- [ ] Test 1 (Skript, zuerst rot): Sprachprüfung mit den drei Dateien in der geprüften Liste (AC-1)
- [ ] Test 2 (UI, Deutsch und Englisch): die drei Klassen vollständig, ohne Wiederholung (AC-2, AC-3, AC-4, AC-7)
- [ ] Test 3 (Gegenprobe in Wegwerf-Kopie): Knopf „Löschen“ bei Mitgeliefertem und Bearbeiten-Fenster bei Stille wieder eingebaut, Tests rot (AC-5)
- [ ] Test 4 (UI): Klassen mit den geänderten gemeinsamen Helfern (AC-6)
- [ ] Test 5 (Unit): ganze Suite, samt Übersetzungsprüfung der Rückfragetexte (AC-7)

## Definition of Done

- [ ] AC-1 bis AC-7 einzeln belegt im Kommentar an #229, AC-17 des Issues damit erledigt
- [ ] Jeder zählende Testlauf zeigt `Executed N tests` mit N ≥ 1
- [ ] Eigener Simulator gelöscht, gemeinsamer Simulator unverändert auf Deutsch, Sperren frei
- [ ] Ausgeliefert als „Teil von #229“, #229 bleibt offen

## Nicht Teil

Runden 4 bis 8 von #229, die Ausnahmen zu Issue #253 und zur gemeinsamen Hauptklasse. #229 bleibt offen.

## Seiteneffekte

Keine Berechtigung, kein AppStorage-Schlüssel, keine Abhängigkeit, kein sichtbarer oder hörbarer Text.

## Risiken

- Manche Kennungen erreichen Knöpfe in der System-Rückfrage nicht: am Elementbaum prüfen; Rückfall ist der Katalogtext.
- Englischlauf stellt den gemeinsamen Simulator um: beide Sperren halten, danach zurückstellen; besser eigener Simulator.
