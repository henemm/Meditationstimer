---
entity_id: fix-251-healthsheet-kennungen
type: infrastructure
created: 2026-12-26
updated: 2026-12-26
status: draft
workflow: uitest-healthsheet-kennungen-251
issue: 251
epic: 160
---

# Mini-Spec: Health-Helfer der UI-Tests findet Blätter über Kennungen (#251)

Von Claude lieferbar: nicht betroffen (Test-Infrastruktur, keine sichtbare App-Änderung, kein Eintrag im Lieferformat).

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** keiner der drei (reine Test-Infrastruktur). Gemeinsamer Helfer aller UI-Tests (`LeanHealthTimerUITests/HealthSheetHelper.swift`).
- **Gibt es schon:** Das Systemblatt „Health-Zugriff“ wird für „Nicht erlauben“, „Erlauben“ und „Alle … auswählen“ schon über `UIA.Health.*`-Kennungen gefunden; Texte stehen nur als Rückfall daneben. Die Prüfung `test-234-sprache.sh` kennt den Helfer nicht.
- **Echter Unterschied:** Drei eigene Hinweisfenster der App (Alert „Health Access“ in Workout- und Meditationsreiter, „Workout won't be saved“, „Not Saved to Health“) werden heute nur über ihren Text (DE/EN) gefunden, ebenso die Knöpfe „Allow“, „Start Anyway“ und „OK“. Dazu bleiben im Systemblatt Textsuchen ohne Kennung (Bestätigungsknopf „OK“, Titelleiste, „Alle Dateneinträge …“).

## Ursache

Die Alerts in `WorkoutTab.swift:195`, `:224`, `MeditationTab.swift:236` und `WorkoutProgramsView.swift:711` tragen keine Kennungen an ihren Knöpfen. Der Helfer greift darum zu Text; der ist sprachabhängig und wacklig.

## Entscheidungen

1. **Kennungen an den Alert-Knöpfen der App** (nur `.accessibilityIdentifier`, kein sichtbarer Text, keine Logik): `health.alert.allow`, `health.alert.cancel` (Workout- und Meditationsreiter, gleiche Kennungen, nie zugleich sichtbar), `workout.notSaved.startAnyway`, `workout.notSaved.settings`, `workout.saveFailed.ok`, `workout.saveFailed.settings`. Der Alert selbst wird über seinen Knopf erkannt, nicht über den Titel.
   *Alternative:* Kennung am Alert; SwiftUI bietet dafür keine verlässliche Stelle.
2. **Helfer nutzt für die App-Alerts nur diese Kennungen** (`healthAccessAlert`, `workoutNotSavedAlert`, `workoutWriteFailedAlert` und die Knopfsuchen in `handleProgramStartHealthPrompts`, `acknowledgeWriteFailedAlertIfAny`, `startOpenMeditation`). Die Texte fallen dort weg.
3. **Systemblatt:** Zuerst wird im Simulator (DE und EN) der Baum des Blatts ausgelesen; wo das System eine Kennung liefert (`UIA.Health.*`, `HKHealthPrivacyHostAuthorizationView`, `HealthUI.HKAuthorizationTimeBoundedView`), wird nur sie genutzt. Wo keine existiert (erwartet: Bestätigungsknopf „OK“, Eintrag „Alle Dateneinträge …“), bleibt die Textsuche als **benannte Ausnahme**: ein Block im Kopf des Helfers nennt je Stelle den Text in DE und EN und den Grund („fremder Prozess, System liefert keine Kennung“). Textsuchen stehen nur dort, nirgends sonst im Helfer.
4. **Nachweis, dass es hält:** `Tests/release/test-251-healthsheet-kennungen.sh` (Muster `test-234-sprache.sh`) prüft, dass `HealthSheetHelper.swift` außerhalb des Ausnahmeblocks keine Textsuche (`label ==`, `CONTAINS`, `BEGINSWITH`, `buttons["Text"]` u. a.) enthält und jede Ausnahme im Kopfblock steht.
5. **Grenzen:** App-Code nur Kennungen an Knöpfen (unter 15 Zeilen, 3 Dateien); keine neue Abhängigkeit, kein neuer Berechtigungs- oder AppStorage-Schlüssel, keine Audio-Dateien. Verhalten der App unverändert.

## Acceptance Criteria

- **AC-1:** Jeder Knopf der drei App-Alerts (Health-Freigabe in Workout- und Meditationsreiter, „Workout won't be saved“, „Not Saved to Health“) trägt die in Entscheidung 1 genannte Kennung; ein UI-Test findet jeden Knopf im Simulator allein über sie, in deutscher und englischer Simulatorsprache.
- **AC-2:** `HealthSheetHelper.swift` bedient die drei App-Alerts ohne jede Textsuche; die bisherigen Tests, die die Helfer nutzen (u. a. `ProgrammFreigabeUITests`, `WorkoutHintUITests`, `MeditationSatzUITests`), laufen unverändert grün.
- **AC-3:** Für das Systemblatt ist im Helfer je Stelle belegt, ob eine Kennung genutzt wird oder eine benannte Ausnahme gilt; jede Ausnahme steht mit DE-Text, EN-Text und Begründung im Kopfblock des Helfers, Grundlage ist der im Simulator ausgelesene Baum (Auszug im Issue-Kommentar).
- **AC-4:** `test-251-healthsheet-kennungen.sh` ist rot, solange eine Textsuche außerhalb des Ausnahmeblocks steht (Gegenprobe mit eingefügter Textsuche), und grün auf dem Stand nach der Umsetzung.
- **AC-5:** Ein vollständiger Durchlauf der Freigabe-Blätter belegt den Helfer: `ProgrammFreigabeUITests` und ein Test mit Meditationsstart (`allowHealthSheetCompletely`) laufen auf dem frischen Simulator (`uitest-neuer-simulator.sh`) grün, Protokoll mit „Executed N tests“, N ≥ 1, kein „WACKLIG“.
- **AC-6:** Die App verhält sich unverändert: Unit-Tests und der Build sind grün, kein sichtbarer Text und keine Lokalisierung ändern sich.

## Scope

- **Dateien App (nur Kennungen):** `Meditationstimer iOS/Tabs/WorkoutTab.swift`, `MeditationTab.swift`, `WorkoutProgramsView.swift`.
- **Dateien Test:** `LeanHealthTimerUITests/HealthSheetHelper.swift`, neu `Tests/release/test-251-healthsheet-kennungen.sh`.
- **Nicht dabei:** andere UI-Test-Dateien, Texte der App, Lokalisierung, Verhalten der Alerts.

## Test Plan

1. Rot zuerst: `test-251-healthsheet-kennungen.sh` (scheitert am heutigen Helfer) und ein UI-Test, der jeden Alert-Knopf über seine Kennung sucht (scheitert, solange die Kennungen fehlen).
2. Grün: Kennungen setzen, Helfer umstellen, Ausnahmeblock schreiben.
3. Gegenprobe zu AC-4, danach `ProgrammFreigabeUITests` und ein Meditationsstart-Test auf dem frischen Simulator, Unit-Tests und Build.

## Definition of Done

Alle AC grün mit Protokoll („Executed N tests“, N ≥ 1, kein „WACKLIG“), Ausnahmeblock und Baum-Auszug im Issue #251 dokumentiert, Build und Unit-Tests grün, Issue erst nach Abschluss geschlossen.

## Klarstellungen (Tech Lead, 2026-12-26)

- **Umfang erweitert:** `LeanHealthTimerUITests/ProgrammFreigabeUITests.swift` und `HealthAlertKennungenUITests.swift` gehören dazu. Grund: Auf iOS 27.2 erscheint jeder SwiftUI-Alert-Knopf mit `.accessibilityIdentifier` doppelt im Baum (`Button > Button`); die Zählung `buttons.count == 2` und Index-Tipps werden durch Kennungssuche (`.firstMatch`) ersetzt, Testabsicht unverändert. `test-234-sprache.sh` führt die englische Unterklasse als benannte Ausnahme.
- **AC-3:** Ohne englischen Baum und ohne Rückfrage „OK“ vertretbar: Der Ausnahmeblock nennt DE, EN, Grund und je Stelle „Verifiziert: DE …, EN nicht verifiziert (Annahme)“. Der Simulator startet deutsch.
- **AC-1:** `workout.saveFailed.*` nur im Code gesetzt, kein UI-Test löst den Alert aus (im Simulator nicht herstellbar).
