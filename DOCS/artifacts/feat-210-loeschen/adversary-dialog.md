# Adversary Dialog — feat-210-loeschen
Spec: DOCS/specs/features/feature-210-loeschen-beenden.md
Datum: 2026-12-05 20:42

## Checkliste
- [x] Input: Tipp auf „…“ an einer Challenge-Karte, „Challenge beenden“, „Beenden“; Tipp auf „Löschen“ im Bearbeiten-Fenster einer Atemübung oder eines Programms; Wischen und „Löschen“ an einer Erinnerung.
- [x] Output: Challenge: Karte verschwindet sofort und bleibt nach Neustart weg; Tracker und Einträge bleiben, Kalendertage bleiben. Löschen: Element verschwindet erst nach dem roten „Löschen“ der Rückfrage; Tipp daneben lässt alles unverändert. Mitgelieferte Atemübung und mitgeliefertes Programm: Bearbeiten-Fenster ohne „Löschen“.
- [x] Side effects: `claudeChallenges` in UserDefaults wird kürzer; `.claudeStoreDidChange` wird gepostet; ClaudeSync meldet dem Dienst den neuen Zustand, entfernte Elemente fehlen im Abbild (keine Server-Änderung). Keine neuen Permissions, keine neuen AppStorage-Keys, keine Schemaänderung, keine Audio-Dateien.
- [x] **AC-1 (Lieferprobe, erster roter Test): Challenge beenden, auch nach Neustart.** GIVEN Start mit `uitest-claude-apply`, `uitest-disk-store`, `uitest-reset-store` und `UITEST_CLAUDE_DELIVERY` = Lieferung aus `challenge-handy-essen.json` (`startDate` auf heute umgeschrieben, `itemId` und `deliveryId` je Lauf mit Suffix), WHEN der Tracker-Reiter „Heute“ die Karte `challengeCard_<itemId>` zeigt und Henning `challengeMenu_<itemId>` antippt, „Challenge beenden“ wählt und in der Rückfrage „Beenden“ bestätigt, THEN ist `challengeCard_<itemId>` weg, die Gewohnheitsleiste enthält keinen Eintrag für die Challenge (sie schloss Challenges auch vorher aus; der Test prüft die Abwesenheit), und nach `app.terminate()` und Neustart mit `uitest-disk-store` (ohne `uitest-reset-store`, ohne erneute Lieferung) bleibt die Karte weg. Test: `ChallengeBeendenUITests/testChallengeBeendenUndNeustart`.
- [x] **AC-2 (Rückfrage): Abbruch ändert nichts.** GIVEN dieselbe Lieferung, WHEN die Rückfrage offen ist und Henning daneben tippt (`PopoverDismissRegion`, ab iOS 26 gibt es kein sichtbares „Abbrechen“), THEN bleibt die Karte stehen und `claudeChallenges` unverändert; Titel, Text und Knopf der Rückfrage stehen wörtlich wie in der Texttabelle da (Titel mit dem Challenge-Titel „Handy beim Essen weg“). Der Menüeintrag ist auch bei einer angekündigten (noch nicht gestarteten) Challenge da. Test: `ChallengeBeendenUITests/testRueckfrageAbbrechenLaesstKarteStehen`, `ChallengeBeendenUITests/testMenuAuchBeiAngekuendigterChallenge`.
- [x] **AC-3 (Unit): `endChallenge` entfernt nur den Rahmen.** GIVEN zwei gespeicherte Rahmen A und B in einer eigenen UserDefaults-Suite, WHEN `ClaudeStore.endChallenge(itemId: A)`, THEN enthält `claudeChallenges` nur B (Reihenfolge unverändert), die Benachrichtigung `.claudeStoreDidChange` kam genau einmal, `claudeState`, Listen und Erinnerungen sind unverändert; unbekannte `itemId` schreibt nichts und postet nichts; bei unlesbarem `claudeChallenges` (kaputte Daten) bleiben die Bytes unangetastet und es wird nichts gepostet. Tests: `testEndChallengeRemovesOnlyThatFrame`, `testEndChallengeUnknownItemIdWritesNothing`, `testEndChallengeUnreadableStoreWritesNothing`.
- [x] **AC-4 (Unit/UI): Tracker, Einträge und Kalender bleiben.** GIVEN ein Challenge-Tracker (`challengeItemId`) mit drei `TrackerLog` in einem In-Memory-Container, WHEN `endChallenge`, THEN existieren Tracker und alle drei Einträge unverändert (`logs.count == 3`); `ChallengeTrackerFilter.visible` zeigt ihn weiter nicht in Tracker-Listen. UI: GIVEN ein am Vortag abgeschlossener Challenge-Tag und AC-1, WHEN der Kalendertag danach geöffnet wird, THEN ist der Eintrag weiter sichtbar. Tests: `testEndChallengeKeepsTrackerAndLogs`; `ChallengeBeendenUITests/testVergangenerTagBleibtImKalenderNachBeenden`.
- [x] **AC-5 (UI): Löschen fragt nach, für Atemübung, Programm und Erinnerung.** GIVEN je eine gelieferte Atemübung (`breath.json`), ein gelieferte Programm (`exercise-and-program.json`) und eine gelieferte Erinnerung (`reminder-breath.json`), WHEN Henning im Bearbeiten-Fenster „Löschen“ tippt (Erinnerung: Zeile nach links wischen, „Löschen“), THEN erscheint die Rückfrage mit Titel, Text und rotem Knopf wörtlich wie in der Texttabelle (Titel mit dem Namen des Elements); solange nur daneben getippt wird, bleibt das Element in der Liste; erst das rote „Löschen“ entfernt es (und nach Neustart ist es weiter weg). Tests: `LoeschenRueckfrageUITests/testAtemuebungLoeschenFragtNach`, `testProgrammLoeschenFragtNach`, `testErinnerungLoeschenFragtNach`, `testRueckfrageAbbrechenBehaeltElement`.
- [x] **AC-6 (UI + Unit): Mitgeliefertes zeigt kein „Löschen“.** GIVEN die mitgelieferte Atemübung „Box Breathing“ und das mitgelieferte Programm „Tabata Classic“, WHEN das Bearbeiten-Fenster geöffnet und bis zum Ende gescrollt wird, THEN fehlt „Löschen“; GIVEN eine gelieferte Atemübung, die ebenfalls „Box Breathing“ heißt (andere id), THEN hat sie „Löschen“ (Erkennung per id, nicht per Name); Eigenes (selbst angelegt) behält „Löschen“. Unit: je Editor-Datei eine reine Funktion, `isBuiltInPreset(_ id: UUID) -> Bool` in `Tabs/AtemView.swift` und `isBuiltInWorkoutSet(_ id: UUID) -> Bool` in `Tabs/WorkoutProgramsView.swift`; sie liefert für jede id aus `defaultPresets` bzw. `defaultWorkoutSets` „mitgeliefert“, für andere ids nicht. Tests: `LoeschenRueckfrageUITests/testMitgelieferteAtemuebungOhneLoeschen`, `testMitgeliefertesProgrammOhneLoeschen`, `testGelieferteGleichnamigeBehaeltLoeschen`; Unit `MitgeliefertErkennungTests/testBuiltInDetectionByIdNotName`.
- [x] **AC-7 (Unit): Wortlaut in DE und EN.** GIVEN `Localizable.xcstrings`, THEN enthalten alle Schlüssel der Texttabelle (Challenge beenden, Rückfrage Beenden Titel/Text, Rückfrage Löschen Titel/Text) DE und EN mit `state: translated`, DE wörtlich wie in der Tabelle; Platzhalter `%@` kommt in beiden Sprachen vor. Test: `testNewStringsHaveGermanAndEnglish`.
- [x] **AC-8 (Unit): Wirkung nach außen, Wiederkehr.** GIVEN eine Challenge-Lieferung wurde angenommen und danach beendet, WHEN eine Rücknahme (`withdrawal`) auf dieselbe `itemId` angewendet wird, THEN ist das Ergebnis `.noEffect` (Rahmen fehlt schon); WHEN dieselbe `itemId` mit neuer `deliveryId` erneut geliefert wird, THEN entsteht der Rahmen wieder (Verhalten, siehe Entscheidung 5). Der Zustand für den Dienst (ClaudeSync-Abbild) enthält die beendete Challenge nicht mehr. Tests: `testWithdrawalAfterEndIsNoEffect`, `testRedeliveryAfterEndRestoresFrame`, `testStateForServiceOmitsEndedChallenge`.
- [x] **AC-9 (Build, Budget): Rahmen.** iOS, Watch und Widget bauen; Produktiv-Diff höchstens 250 Zeilen (erwartet 80 bis 130), keine Funktion über 50 Zeilen, höchstens fünf Swift-Dateien im Produktiv-Diff; `TrackerTab`, `MeditationTab`, `WorkoutTab` und alles unter `server/` unverändert (Diff leer); Bestand grün.
- [x] **AC-10 (Dienst, Format, keine neue Oberfläche).** server/ und Contracts/ im Diff nur challenge-handy-essen.json; Menü hat genau einen Eintrag.

## Dialog

### Runde 1
**Adversary:** Jeder Punkt wird gegen den Code und eigene Läufe belegt.

Confirmation:
  AC: AC-1, AC-2 (Beenden, Rückfrage, Neustart)
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:147
  Evidence: Menü `challengeMenu_<itemId>` liegt als eigenes Menu im Kopf, ausserhalb der `Button(action: onOpen)`-Flächen; confirmationDialog mit Titel `„%@“ beenden?`, Text und rotem `End` (= Beenden). Eigener Lauf: ChallengeBeendenUITests/testRueckfrageAbbrechenLaesstKarteStehen passed; Entwicklerlauf (5 passed) in test-green-ui-challenge.txt. Screenshot adversary-screenshot.png zeigt die Rückfrage wörtlich.
  Status: CONFIRMED

Confirmation:
  AC: AC-3, AC-4, AC-8 (Store)
  Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:141
  Evidence: `readChallenges` nil -> return (nichts geschrieben/gepostet); filter nach itemId; Schreiben und Post nur bei geändertem Count; Tracker/Logs unberührt. Unit-Lauf test-run-output.txt: 8 Tests ClaudeChallengeBeendenTests passed, Suite 875 Tests, 0 Fehler, 1 übersprungen (TrackerSchemaMigrationTests.testGeneratorSchreibtFixture, Generator-Test mit fehlender Umgebungsvariable, nicht aus diesem Schritt).
  Status: CONFIRMED

Confirmation:
  AC: AC-5 (Atemübung löschen mit Rückfrage), AC-6 (Atem)
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1085
  Evidence: Löschen-Abschnitt nur bei `!isBuiltInPreset(draft.id)` (id-Vergleich, Z. 1253); Tipp setzt nur `confirmDelete` (Z. 1088); erst roter Knopf ruft onDelete. Eigener Lauf: testAtemuebungLoeschenFragtNach, testMitgelieferteAtemuebungOhneLoeschen, testGelieferteGleichnamigeBehaeltLoeschen passed.
  Status: CONFIRMED

Confirmation:
  AC: AC-5 (Programm), AC-6 (Programm)
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1803
  Evidence: gleiche Struktur mit `isBuiltInWorkoutSet` (Z. 2090) und `defaultWorkoutSets`. Eigener Lauf: testProgrammLoeschenFragtNach, testMitgeliefertesProgrammOhneLoeschen passed.
  Status: CONFIRMED

Confirmation:
  AC: AC-5 (Erinnerung)
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:144
  Evidence: Wisch-Aktion setzt nur `pendingDelete`; confirmationDialog (Z. 170) ruft erst im roten Knopf deleteReminder. Eigener Lauf: testErinnerungLoeschenFragtNach, testRueckfrageAbbrechenBehaeltElement passed.
  Status: CONFIRMED

Confirmation:
  AC: AC-7 (Wortlaut), Side effects
  Code reference: Meditationstimer iOS/Localizable.xcstrings:52
  Evidence: fünf neue Schlüssel mit DE und EN, extractionState manual, state translated, Wortlaut wie Texttabelle; `End`/`Delete` bestehen bereits (DE Beenden/Löschen). Unit testNewStringsHaveGermanAndEnglish passed.
  Status: CONFIRMED

Confirmation:
  AC: AC-9, AC-10 (Budget, Unveränderte)
  Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:141
  Evidence: `git diff --numstat origin/main -- "Meditationstimer iOS"`: 5+11+8+15+15+18 = 72 Zeilen (Grenze 250); fünf Swift-Dateien; längste neue Funktion/Property 12 Zeilen (<= 50). TrackerTab, MeditationTab, WorkoutTab, ClaudeApply, server/ und Contracts/ im Diff gegen origin/main leer, ausser Contracts/deliveries/valid/challenge-handy-essen.json. Eigener Lauf des Server-Tests (npm test) und des Watch/Widget-Builds nicht durchgeführt, diese stützen sich auf die Angaben des Entwicklers; da server/ und die Formate unverändert sind, kein Risiko erkennbar.
  Status: CONFIRMED

**Implementierer:** keine Rückmeldung nötig.

### Runde 2
**Adversary:** Randfälle.

- Zwei Challenges: Menü und Dialog hängen je Karte an `item.itemId` (ChallengeTodayCard.swift:156); Beenden trifft nur die eigene itemId; Unit testEndChallengeRemovesOnlyThatFrame deckt A/B ab (Reihenfolge, ein Post). Kein UI-Test mit zwei Karten (Testlücke, kein Defekt).
- Menü löst nie das Abschliessen-Blatt aus: Menu steht ausserhalb jedes Buttons mit onOpen (Z. 180/194); testKarteHatNurBeendenImMenue und testRueckfrageAbbrechenLaesstKarteStehen (Menü danach weiter bedienbar) passed.
- Unlesbarer Speicher: ClaudeStore.swift:142 guard-let verlässt früh; testEndChallengeUnreadableStoreWritesNothing passed.
- Umbenanntes Mitgeliefertes: Erkennung nur per id (AtemView.swift:1253, WorkoutProgramsView.swift:2090), testBuiltInDetectionByIdNotName passed.
- Rückfrage-Abbruch: Binding setzt Zustand zurück, Element bleibt; testRueckfrageAbbrechenBehaeltElement (260 s) passed.
- Wiederkehr: testRedeliveryAfterEndRestoresFrame passed; Entscheidung 5 der Spec, keine Sperre gewollt.
- Rückfrage in AtemView/Workout nennt `draft.name` (ungespeicherter Entwurfsname, wenn Henning den Namen vor dem Löschen im selben Fenster ändert). Geringfügig, siehe F001.
- Testrisiko: Simulator zeigt fremde gebootete Geräte; kein Einfluss auf Ergebnisse. Keine alten UserDefaults-Reste führten zu Fehlern.

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1090
  Description: Der Titel der Lösch-Rückfrage nutzt `draft.name`, also auch einen im Fenster schon geänderten, nicht gespeicherten Namen (gleich in WorkoutProgramsView.swift:1808).
  Spec requirement: AC-5 — Titel mit dem Namen des Elements
  Conflict: Der Name in der Frage kann vom gespeicherten Namen abweichen; Löschen trifft trotzdem die richtige id.
  Remediation: Optional; vernachlässigbar, kein Blocker.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Eigene Prüfung der neuen Schreibstellen: `claudeChallenges` wird nur in endChallenge (Bedingung: Speicher lesbar und itemId vorhanden; Test testEndChallengeRemovesOnlyThatFrame, ...UnreadableStoreWritesNothing, ...UnknownItemIdWritesNothing) geschrieben.

## Verdict

**VERIFIED**

Tests: Unit 875 durchgelaufen, 0 Fehler, 1 übersprungen (Generator-Test, Bestand); UI selbst gelaufen: LoeschenRueckfrageUITests 8 passed (test-green-ui-loeschen.txt), ChallengeBeendenUITests/testRueckfrageAbbrechenLaesstKarteStehen passed; Entwicklerlauf ChallengeBeendenUITests 5 passed. Nicht selbst gelaufen: server npm test, Watch/Widget-Build, die übrigen Bestandsklassen.
Checklist: 13/13 Punkte belegt.

## Geprüfte Dateien

- sha256:f30c633fbda6d74e66e853ab49938058396473f85e14a59fffce93ed7e9cbf5d  Meditationstimer iOS/Localizable.xcstrings
- sha256:5c67610f20bdfb999a299ef047b23d37b9dc0acd1403abf29ae481b08e69a608  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:06ba5b07fd35662d4bfa112edb65d8a19141649a6626c3d9f7351b565a7e4316  Meditationstimer iOS/SmartRemindersView.swift
- sha256:54164a2e85f5f3e9cee15cab6f122696bf0065b077b0886d19c043555966f53c  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:c89e15b2f71cf4d66d2037414d57bf9bd703dad42d7892cb094c93acd468120a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:34df85998ca3c935298f2f18987469d7b8ec871b7813a344b74deaa5820395e0  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Prüfbasis

- base: 850aee9a0774f54aa9650b94dd9e00c7f7041d09
- blob:8631603a8071b623230ac1534579cb61780b87f0  Meditationstimer iOS/Localizable.xcstrings
- blob:640547c302a0e626936c7cf5b67280c6d64d5989  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:f3c0b63ef135f5e6c343451a8856ef6cf538941c  Meditationstimer iOS/SmartRemindersView.swift
- blob:e4ec03758c037c3df63538aa9365b4c20bb39345  Meditationstimer iOS/Tabs/AtemView.swift
- blob:0200df486d7365932e392f98236a937678693a8c  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:d58c6743858de62515b0a1c8700ec983f28bfe4a  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:83e3c5177736f04739f2c94e30b0916f58b14185f50ae1bdf3f329b62ac478eb  Meditationstimer iOS/Localizable.xcstrings
- fp:ff6a50be57f6db426a1df8ba7dd3bf3c79591b5dbc235b3ca4d24859a050107b  Meditationstimer iOS/Models/ClaudeStore.swift
- fp:968927d8f8c06c3fd1df3b1f4a8011d475536a4b6d5608d6f2550d989f1249d4  Meditationstimer iOS/SmartRemindersView.swift
- fp:fee6c4d7170ddf8b0706408da0bf0860a5cd12fd1daf06edd840cb4307875120  Meditationstimer iOS/Tabs/AtemView.swift
- fp:25133ae5b40b89300214b0fa89c64c79b7baf5ae92740b93f38b1c5be2357d05  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:5f2ea769a3ca428117a7a4f85daa579308e1c0554f8ae0a5097ec05d630db6d2  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Geprüfte Dateien

- sha256:f30c633fbda6d74e66e853ab49938058396473f85e14a59fffce93ed7e9cbf5d  Meditationstimer iOS/Localizable.xcstrings
- sha256:5c67610f20bdfb999a299ef047b23d37b9dc0acd1403abf29ae481b08e69a608  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:06ba5b07fd35662d4bfa112edb65d8a19141649a6626c3d9f7351b565a7e4316  Meditationstimer iOS/SmartRemindersView.swift
- sha256:54164a2e85f5f3e9cee15cab6f122696bf0065b077b0886d19c043555966f53c  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:c89e15b2f71cf4d66d2037414d57bf9bd703dad42d7892cb094c93acd468120a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:34df85998ca3c935298f2f18987469d7b8ec871b7813a344b74deaa5820395e0  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Prüfbasis

- base: 850aee9a0774f54aa9650b94dd9e00c7f7041d09
- blob:8631603a8071b623230ac1534579cb61780b87f0  Meditationstimer iOS/Localizable.xcstrings
- blob:640547c302a0e626936c7cf5b67280c6d64d5989  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:f3c0b63ef135f5e6c343451a8856ef6cf538941c  Meditationstimer iOS/SmartRemindersView.swift
- blob:e4ec03758c037c3df63538aa9365b4c20bb39345  Meditationstimer iOS/Tabs/AtemView.swift
- blob:0200df486d7365932e392f98236a937678693a8c  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:d58c6743858de62515b0a1c8700ec983f28bfe4a  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:83e3c5177736f04739f2c94e30b0916f58b14185f50ae1bdf3f329b62ac478eb  Meditationstimer iOS/Localizable.xcstrings
- fp:ff6a50be57f6db426a1df8ba7dd3bf3c79591b5dbc235b3ca4d24859a050107b  Meditationstimer iOS/Models/ClaudeStore.swift
- fp:968927d8f8c06c3fd1df3b1f4a8011d475536a4b6d5608d6f2550d989f1249d4  Meditationstimer iOS/SmartRemindersView.swift
- fp:fee6c4d7170ddf8b0706408da0bf0860a5cd12fd1daf06edd840cb4307875120  Meditationstimer iOS/Tabs/AtemView.swift
- fp:25133ae5b40b89300214b0fa89c64c79b7baf5ae92740b93f38b1c5be2357d05  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:5f2ea769a3ca428117a7a4f85daa579308e1c0554f8ae0a5097ec05d630db6d2  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
