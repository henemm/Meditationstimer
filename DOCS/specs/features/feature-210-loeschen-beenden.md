---
entity_id: feature-210-loeschen-beenden
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
workflow: feat-210-loeschen
issue: 210
epic: 160
parent: DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
risk: low-medium
affected_files:
  - Meditationstimer iOS/Models/ClaudeStore.swift
  - Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
  - Meditationstimer iOS/Tabs/AtemView.swift
  - Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
  - Meditationstimer iOS/SmartRemindersView.swift
  - Meditationstimer iOS/Localizable.xcstrings
  - Contracts/deliveries/valid/challenge-handy-essen.json
  - LeanHealthTimerTests/ClaudeChallengeBeendenTests.swift
  - LeanHealthTimerTests/MitgeliefertErkennungTests.swift
  - LeanHealthTimerUITests/ChallengeBeendenUITests.swift
  - LeanHealthTimerUITests/LoeschenRueckfrageUITests.swift
  - LeanHealthTimerUITests/DeleteConfirmHelper.swift
---

# S3/11 Löschen und Beenden für alles Gelieferte (#210, Epic #160)

Von Claude lieferbar: ja. Eine Challenge „Handy beim Essen weg“ (7 Tage, ein Impuls je Tag) ist ein normales `challenge_create`; die Beispieldatei `Contracts/deliveries/valid/challenge-handy-essen.json` ist neu in diesem Schritt (liegt auf dem Zweig), der Validator nimmt sie an, es gibt kein neues Feld im Lieferformat. Sie läuft ohne Zutun in „Heute“ und lässt sich dort beenden. Atemübung, Workout-Programm und Erinnerung von Claude sind schon lieferbar (`breath.json`, `exercise-and-program.json`, `reminder-*.json`) und lassen sich löschen.

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Querregel der ADR 0002: „Alles Gelieferte kann Henning löschen oder beenden; Eigenes und Mitgeliefertes bleibt unberührt.“ Bisher fehlt das Beenden einer Challenge ganz; Löschen von Atemübung, Programm und Erinnerung fragt nicht nach; mitgelieferte Übungen und Programme zeigen fälschlich „Löschen“.

Was Henning merkt: Eine laufende oder angekündigte Challenge hat oben rechts einen „…“-Knopf mit „Challenge beenden“ und einer Rückfrage; danach ist die Karte weg, auch nach Neustart, die bisherigen Tage bleiben im Kalender. Löschen einer Atemübung, eines Programms und einer Erinnerung fragt einmal nach. Mitgelieferte Atemübungen und Programme zeigen kein „Löschen“ mehr.

## Source

- Kontext, Analyse, PO-Entscheidung 05.12.2026: `DOCS/context/feat-210-loeschen.md` (der Abschnitt „PO-Entscheidung 05.12.2026“ überschreibt dessen Tabelle „Affected Files“)
- Freigegebener Entwurf: `DOCS/artifacts/feat-210-loeschen/index.html`; Wortlaut verbindlich aus dem Issue-Kommentar „PO-Freigabe Entwurf (Henning, 05.12.2026)“ (Texttabelle unten)
- ADR: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (Querregel, K1 bis K7)
- Format-Vorbilder: `DOCS/specs/features/feature-65-gewohnheiten-von-claude.md`, `DOCS/specs/features/feature-63-3-challenge-fortschritt.md`

## Entscheidungen (verbindlich, nicht neu zu entscheiden)

1. **Beenden einer Challenge** entfernt nur den Rahmen aus `claudeChallenges`. SwiftData-Tracker (`challengeItemId`) und alle Einträge bleiben; vergangene Kalendertage bleiben sichtbar (Querregel „Kalender bleibt unverändert“; Verhalten wie bei Rücknahme, `applyWithdrawal`).
2. **Rückfrage** als `confirmationDialog` (Apple-Sprechblase). Ab iOS 26 hat er kein sichtbares „Abbrechen“; Abbruch durch Tipp daneben (Memory „Rückfrage = Apple-Sprechblase“, PO 2026-11-25).
3. **Löschen** von Atemübung (Bearbeiten-Fenster), Workout-Programm (Bearbeiten-Fenster) und Erinnerung (Wischen) fragt neu nach (PO 05.12.2026).
4. **Mitgeliefert** wird per `id` aus `MeditationTab.defaultPresets` bzw. `defaultWorkoutSets` erkannt, nie per Name. Eine gelieferte Übung namens „Box Breathing“ behält „Löschen“. Der Issue-Text nennt „Box 4-4-4-4“; im Code heißt die mitgelieferte Übung „Box Breathing“ (id `e1d5a3c9-6f28-47b0-9d14-b5a07e8c2f65`, Muster 4-4-4-4). Maßgeblich ist die id.
5. **Keine Grabstein-Liste:** Liefert Claude dieselbe `itemId` nach Löschen oder Beenden erneut (neue `deliveryId`), erscheint der Inhalt wieder (`ClaudeApply` legt bei fehlendem Rahmen neu an). Das ist gewolltes Verhalten, gleich wie bei Atemübungen und Programmen heute. Ein Unit-Test hält es fest (AC-8, `testRedeliveryAfterEndRestoresFrame`); einen Schutz dagegen gibt es bewusst nicht.
6. Keine Datei unter `server/`, kein neues Feld im Lieferformat, keine neue Anlege- oder Bearbeiten-Oberfläche (K7).

## Neue sichtbare Texte (wörtlich aus dem Issue-Kommentar der PO-Freigabe)

| Ort | Text DE | Text EN | Wann |
|---|---|---|---|
| Challenge-Karte, Menü „…“ (Kennung `challengeMenu_<itemId>`) | Challenge beenden | End Challenge | immer bei laufender oder angekündigter Challenge in „Heute“ |
| Rückfrage Beenden, Titel | „<Titel>“ beenden? | End “<Title>”? | nach Tipp auf „Challenge beenden“; z. B. „Handy beim Essen weg“ beenden? |
| Rückfrage Beenden, Text | Die Karte verschwindet aus „Heute“. Bisherige Tage bleiben im Kalender. | The card disappears from “Today”. Past days stay in the calendar. | wie Titel |
| Rückfrage Beenden, Knopf (rot, `.destructive`) | Beenden | End | wie Titel |
| Rückfrage Löschen, Titel | „<Name>“ löschen? | Delete “<Name>”? | nach Tipp auf „Löschen“ (Atemübung, Programm) oder Wischen-Löschen (Erinnerung); z. B. „Abendruhe“ löschen? |
| Rückfrage Löschen, Text | Das lässt sich nicht rückgängig machen. | This can’t be undone. | wie Titel |
| Rückfrage Löschen, Knopf (rot, `.destructive`) | Löschen | Delete | wie Titel |

Je Eintrag in `Localizable.xcstrings` DE und EN wörtlich wie in der Tabelle (`extractionState: manual`, `state: translated`; sonst Großbuchstaben im Debug-Build, Memory „xcstrings New Keys“). Vorhandene Schlüssel „Beenden“ und „Delete“ bleiben unverändert; die Namen in „<Titel>“ und „<Name>“ sind Platzhalter.

## Scope

### Affected Files

App-Code, erwartet 80 bis 130 Zeilen (Grenze 250; Tests zählen nicht). Fünf Swift-Dateien plus Texte, alle unter `Meditationstimer iOS/`:

- `Models/ClaudeStore.swift` (MODIFY, ca. +15): `static func endChallenge(itemId: String, in defaults: UserDefaults = .standard, center: NotificationCenter? = .default)`. Liest über `readChallenges`; ist der Speicher unlesbar (`nil`), wird nichts geschrieben und nichts gepostet. Sonst Rahmen mit dieser `itemId` entfernen, Liste zurückschreiben (nur wenn sich etwas ändert), `.claudeStoreDidChange` posten.
- `Tracker/ChallengeTodayCard.swift` (MODIFY, ca. +40): „…“-Menü oben rechts im Kopf der Karte (Kennung `challengeMenu_<itemId>`, außerhalb jeder `onOpen`-Fläche), Eintrag „Challenge beenden“, Zustand `confirmEnd`, `confirmationDialog` mit Titel, Text, rotem „Beenden“ → `ClaudeStore.endChallenge`. `TrackerTab` lädt die Rahmen bereits bei `.claudeStoreDidChange` neu und bleibt unverändert.
- `Tabs/AtemView.swift` (MODIFY, ca. +20): im `EditorView` „Löschen“ nur, wenn die id nicht in `MeditationTab.defaultPresets` steht; Tipp auf „Löschen“ öffnet den `confirmationDialog` (Kennung des Knopfs bleibt der Text), erst der rote „Löschen“ ruft `onDelete`.
- `Tabs/WorkoutProgramsView.swift` (MODIFY, ca. +20): gleiche Änderung im `SetEditor` mit `defaultWorkoutSets`.
- `SmartRemindersView.swift` (MODIFY, ca. +15): Wisch-Aktion „Delete“ setzt `pendingDelete`; `confirmationDialog` ruft erst bei „Löschen“ `deleteReminder`.
- `Localizable.xcstrings` (MODIFY): Texte oben, DE und EN.

Unverändert: `Tabs/MeditationTab.swift`, `Tabs/WorkoutTab.swift`, `Tabs/TrackerTab.swift`, `Models/ClaudeApply.swift`; außerhalb des App-Ordners `Services/HabitStrip.swift`, `Services/ChallengeProgress.swift` (Repo-Wurzel) und `server/`. Die Beispieldatei `Contracts/deliveries/valid/challenge-handy-essen.json` ist neu in diesem Schritt (auf dem Zweig bereits angelegt, auf `main` noch nicht vorhanden); sie ist die einzige Änderung unter `Contracts/`.

Tests (zählen nicht zum Budget):

- `LeanHealthTimerTests/ClaudeChallengeBeendenTests.swift` (CREATE)
- `LeanHealthTimerTests/MitgeliefertErkennungTests.swift` (CREATE)
- `LeanHealthTimerUITests/ChallengeBeendenUITests.swift` (CREATE)
- `LeanHealthTimerUITests/LoeschenRueckfrageUITests.swift` (CREATE)
- `LeanHealthTimerUITests/DeleteConfirmHelper.swift` (CREATE, gemeinsamer Helfer für die Rückfrage)
- Anzupassen (heute Löschen ohne Rückfrage, siehe Abschnitt „Bestehende UI-Tests“)

## Dependencies

| Abhängigkeit | Art | Wofür |
|---|---|---|
| `ClaudeStore` (`claudeChallenges`, `readChallenges`, `.claudeStoreDidChange`) | Bestand, wird erweitert | Rahmen der Challenge entfernen, „Heute“ neu laden |
| `ClaudeApply` (`applyWithdrawal`, Annahme) | Bestand, unverändert | Rücknahme und erneute Lieferung wirken wie vorher |
| `ChallengeTrackerFilter`, `ChallengeProgress`, SwiftData-`Tracker`/`TrackerLog` | Bestand, unverändert | Fortschritt und Kalendertage bleiben |
| `MeditationTab.defaultPresets`, `defaultWorkoutSets` | Bestand, nur gelesen | Mitgeliefertes per id erkennen |
| `SmartReminder.title` | Bestand, nur gelesen | Name in der Lösch-Rückfrage |
| `uitest-claude-apply`, `uitest-disk-store`, `uitest-reset-store` | Test-Startargumente | Lieferprobe und Neustart |
| Issue-Kommentar „PO-Freigabe Entwurf (Henning, 05.12.2026)“ | PO-Vorgabe | Wortlaut |

Keine neue Bibliothek, kein neuer Dienst.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002 (`DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`), Querregel „Löschen/Beenden“. Diese Spec setzt die Regel um und kippt keine frühere Entscheidung. Rationale: Die App spielt ab, was Claude liefert; Henning nutzt und löscht. Deshalb entsteht hier nur das Beenden und die Rückfrage, keine Verwaltung. Kein neuer ADR nötig.

## Expected Behavior

- Input: Tipp auf „…“ an einer Challenge-Karte, „Challenge beenden“, „Beenden“; Tipp auf „Löschen“ im Bearbeiten-Fenster einer Atemübung oder eines Programms; Wischen und „Löschen“ an einer Erinnerung.
- Output: Challenge: Karte verschwindet sofort und bleibt nach Neustart weg; Tracker und Einträge bleiben, Kalendertage bleiben. Löschen: Element verschwindet erst nach dem roten „Löschen“ der Rückfrage; Tipp daneben lässt alles unverändert. Mitgelieferte Atemübung und mitgeliefertes Programm: Bearbeiten-Fenster ohne „Löschen“.
- Side effects: `claudeChallenges` in UserDefaults wird kürzer; `.claudeStoreDidChange` wird gepostet; ClaudeSync meldet dem Dienst den neuen Zustand, entfernte Elemente fehlen im Abbild (keine Server-Änderung). Keine neuen Permissions, keine neuen AppStorage-Keys, keine Schemaänderung, keine Audio-Dateien.

## Acceptance Criteria

Die Nummern dieser Spec sind eigene; die Zuordnung zu den Kriterien des Issues steht in der Tabelle „Zuordnung zum Issue“ unten. „Unit“ = `LeanHealthTimerTests/ClaudeChallengeBeendenTests.swift`, „UI-B“ = `LeanHealthTimerUITests/ChallengeBeendenUITests.swift`, „UI-L“ = `LeanHealthTimerUITests/LoeschenRueckfrageUITests.swift`. UI-Tests laufen nur als `Klasse/Methode` über `./Scripts/run-uitests.sh`; ein Lauf gilt nur mit `Executed N tests`, N ≥ 1.

- **AC-1 (Lieferprobe, erster roter Test): Challenge beenden, auch nach Neustart.** GIVEN Start mit `uitest-claude-apply`, `uitest-disk-store`, `uitest-reset-store` und `UITEST_CLAUDE_DELIVERY` = Lieferung aus `challenge-handy-essen.json` (`startDate` auf heute umgeschrieben, `itemId` und `deliveryId` je Lauf mit Suffix), WHEN der Tracker-Reiter „Heute“ die Karte `challengeCard_<itemId>` zeigt und Henning `challengeMenu_<itemId>` antippt, „Challenge beenden“ wählt und in der Rückfrage „Beenden“ bestätigt, THEN ist `challengeCard_<itemId>` weg, die Gewohnheitsleiste enthält keinen Eintrag für die Challenge (sie schloss Challenges auch vorher aus; der Test prüft die Abwesenheit), und nach `app.terminate()` und Neustart mit `uitest-disk-store` (ohne `uitest-reset-store`, ohne erneute Lieferung) bleibt die Karte weg. Test: `ChallengeBeendenUITests/testChallengeBeendenUndNeustart`.
- **AC-2 (Rückfrage): Abbruch ändert nichts.** GIVEN dieselbe Lieferung, WHEN die Rückfrage offen ist und Henning daneben tippt (`PopoverDismissRegion`, ab iOS 26 gibt es kein sichtbares „Abbrechen“), THEN bleibt die Karte stehen und `claudeChallenges` unverändert; Titel, Text und Knopf der Rückfrage stehen wörtlich wie in der Texttabelle da (Titel mit dem Challenge-Titel „Handy beim Essen weg“). Der Menüeintrag ist auch bei einer angekündigten (noch nicht gestarteten) Challenge da. Test: `ChallengeBeendenUITests/testRueckfrageAbbrechenLaesstKarteStehen`, `ChallengeBeendenUITests/testMenuAuchBeiAngekuendigterChallenge`.
- **AC-3 (Unit): `endChallenge` entfernt nur den Rahmen.** GIVEN zwei gespeicherte Rahmen A und B in einer eigenen UserDefaults-Suite, WHEN `ClaudeStore.endChallenge(itemId: A)`, THEN enthält `claudeChallenges` nur B (Reihenfolge unverändert), die Benachrichtigung `.claudeStoreDidChange` kam genau einmal, `claudeState`, Listen und Erinnerungen sind unverändert; unbekannte `itemId` schreibt nichts und postet nichts; bei unlesbarem `claudeChallenges` (kaputte Daten) bleiben die Bytes unangetastet und es wird nichts gepostet. Tests: `testEndChallengeRemovesOnlyThatFrame`, `testEndChallengeUnknownItemIdWritesNothing`, `testEndChallengeUnreadableStoreWritesNothing`.
- **AC-4 (Unit/UI): Tracker, Einträge und Kalender bleiben.** GIVEN ein Challenge-Tracker (`challengeItemId`) mit drei `TrackerLog` in einem In-Memory-Container, WHEN `endChallenge`, THEN existieren Tracker und alle drei Einträge unverändert (`logs.count == 3`); `ChallengeTrackerFilter.visible` zeigt ihn weiter nicht in Tracker-Listen. UI: GIVEN ein am Vortag abgeschlossener Challenge-Tag und AC-1, WHEN der Kalendertag danach geöffnet wird, THEN ist der Eintrag weiter sichtbar. Tests: `testEndChallengeKeepsTrackerAndLogs`; `ChallengeBeendenUITests/testVergangenerTagBleibtImKalenderNachBeenden`.
- **AC-5 (UI): Löschen fragt nach, für Atemübung, Programm und Erinnerung.** GIVEN je eine gelieferte Atemübung (`breath.json`), ein gelieferte Programm (`exercise-and-program.json`) und eine gelieferte Erinnerung (`reminder-breath.json`), WHEN Henning im Bearbeiten-Fenster „Löschen“ tippt (Erinnerung: Zeile nach links wischen, „Löschen“), THEN erscheint die Rückfrage mit Titel, Text und rotem Knopf wörtlich wie in der Texttabelle (Titel mit dem Namen des Elements); solange nur daneben getippt wird, bleibt das Element in der Liste; erst das rote „Löschen“ entfernt es (und nach Neustart ist es weiter weg). Tests: `LoeschenRueckfrageUITests/testAtemuebungLoeschenFragtNach`, `testProgrammLoeschenFragtNach`, `testErinnerungLoeschenFragtNach`, `testRueckfrageAbbrechenBehaeltElement`.
- **AC-6 (UI + Unit): Mitgeliefertes zeigt kein „Löschen“.** GIVEN die mitgelieferte Atemübung „Box Breathing“ und das mitgelieferte Programm „Tabata Classic“, WHEN das Bearbeiten-Fenster geöffnet und bis zum Ende gescrollt wird, THEN fehlt „Löschen“; GIVEN eine gelieferte Atemübung, die ebenfalls „Box Breathing“ heißt (andere id), THEN hat sie „Löschen“ (Erkennung per id, nicht per Name); Eigenes (selbst angelegt) behält „Löschen“. Unit: je Editor-Datei eine reine Funktion, `isBuiltInPreset(_ id: UUID) -> Bool` in `Tabs/AtemView.swift` und `isBuiltInWorkoutSet(_ id: UUID) -> Bool` in `Tabs/WorkoutProgramsView.swift`; sie liefert für jede id aus `defaultPresets` bzw. `defaultWorkoutSets` „mitgeliefert“, für andere ids nicht. Tests: `LoeschenRueckfrageUITests/testMitgelieferteAtemuebungOhneLoeschen`, `testMitgeliefertesProgrammOhneLoeschen`, `testGelieferteGleichnamigeBehaeltLoeschen`; Unit `MitgeliefertErkennungTests/testBuiltInDetectionByIdNotName`.
- **AC-7 (Unit): Wortlaut in DE und EN.** GIVEN `Localizable.xcstrings`, THEN enthalten alle Schlüssel der Texttabelle (Challenge beenden, Rückfrage Beenden Titel/Text, Rückfrage Löschen Titel/Text) DE und EN mit `state: translated`, DE wörtlich wie in der Tabelle; Platzhalter `%@` kommt in beiden Sprachen vor. Test: `testNewStringsHaveGermanAndEnglish`.
- **AC-8 (Unit): Wirkung nach außen, Wiederkehr.** GIVEN eine Challenge-Lieferung wurde angenommen und danach beendet, WHEN eine Rücknahme (`withdrawal`) auf dieselbe `itemId` angewendet wird, THEN ist das Ergebnis `.noEffect` (Rahmen fehlt schon); WHEN dieselbe `itemId` mit neuer `deliveryId` erneut geliefert wird, THEN entsteht der Rahmen wieder (Verhalten, siehe Entscheidung 5). Der Zustand für den Dienst (ClaudeSync-Abbild) enthält die beendete Challenge nicht mehr. Tests: `testWithdrawalAfterEndIsNoEffect`, `testRedeliveryAfterEndRestoresFrame`, `testStateForServiceOmitsEndedChallenge`.
- **AC-9 (Build, Budget): Rahmen.** iOS, Watch und Widget bauen; Produktiv-Diff höchstens 250 Zeilen (erwartet 80 bis 130), keine Funktion über 50 Zeilen, höchstens fünf Swift-Dateien im Produktiv-Diff; `TrackerTab`, `MeditationTab`, `WorkoutTab` und alles unter `server/` unverändert (Diff leer); Bestand grün.
- **AC-10 (Dienst, Format, keine neue Oberfläche).** GIVEN die Beispieldateien `challenge-handy-essen.json`, `breath.json`, `exercise-and-program.json`, `reminder-breath.json`, `withdraw-item.json`, `withdraw-package.json`, WHEN der Schritt fertig ist, THEN ist `server/test/deliveries.test.ts` ohne Änderung unter `server/` grün und der Diff gegen `main` enthält unter `server/` und `Contracts/` nur die neue Datei `challenge-handy-essen.json`; Rücknahmen wirken wie vorher (`ClaudeChallengeAnnahmeTests`, `ClaudeReminderApplyTests`, `ChallengeHeuteKarteUITests` grün, unverändert). In den Listen von Programmen, Atemübungen, Erinnerungen und in „Heute“ gibt es an Geliefertem nur die neuen Elemente dieser Spec (Menü `challengeMenu_<itemId>`, Rückfragen), keinen neuen Anlegen- oder Bearbeiten-Knopf. Tests: `npm test` in `server/`; `ChallengeBeendenUITests/testKarteHatNurBeendenImMenue` (Menü hat genau einen Eintrag).

## Zuordnung zum Issue

| Issue #210 | Diese Spec |
|---|---|
| AC-1 Lieferprobe | AC-1, AC-2 |
| AC-2 Raster (Atemübung, Programm, Erinnerung löschen) | AC-5 |
| AC-3 Eigenes bleibt, Mitgeliefertes ohne Löschen | AC-6 (Eigenes und Mitgeliefertes bleiben nach dem Löschen des Gelieferten in ihren Listen: Teil von `testAtemuebungLoeschenFragtNach` und `testProgrammLoeschenFragtNach`) |
| AC-4 Wortlaut | Texttabelle, AC-2, AC-5, AC-7 |
| AC-5 kein Dienst- oder Formatwechsel | AC-10 |
| AC-6 Bestand, Kalendertage bleiben | AC-4, AC-8, AC-10 |
| AC-7 keine neue Anlege- oder Bearbeiten-Oberfläche | AC-10 |
| AC-8 Abschluss, Umfang | AC-9 |

## Bestehende UI-Tests, die heute ohne Rückfrage löschen

Alle tippen „Löschen“ und gehen davon aus, dass danach sofort gelöscht ist. Mit der Rückfrage braucht jeder einen zweiten Tipp. Sie nutzen künftig einen gemeinsamen Helfer (neue Datei `LeanHealthTimerUITests/DeleteConfirmHelper.swift`, Vorbild `HealthSheetHelper.swift`), der den zweiten, roten „Löschen“-Knopf der Rückfrage bestätigt. Er unterscheidet den Knopf im Formular vom Knopf der Rückfrage, weil beide „Löschen“ heißen. Er sucht den Knopf der Rückfrage, nachdem der erste Tipp erfolgt ist.

- `LeanHealthTimerUITests/AtemKreisUITests.swift` (Aufräumen, Zeile 186)
- `LeanHealthTimerUITests/AtemSectionsUITests.swift` (Aufräumen, Zeile 168)
- `LeanHealthTimerUITests/ClaudeFelderUITests.swift` (`deleteViaEditor`, Zeile 148)
- `LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift` (tearDown, Zeile 36)
- `LeanHealthTimerUITests/ClaudeSpeichernUITests.swift` (tearDown, Zeile 40, und Zeile 551)
- `LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift` (tearDown, Zeile 39)
- `LeanHealthTimerUITests/ReminderListUITests.swift` (Aufräumen per Wischen, Zeile 40; Wischen-Knopf und Rückfrage-Knopf heißen beide „Löschen“, `firstMatch` reicht nicht mehr)

Weitere Funde nach `Löschen`/`Delete` in `LeanHealthTimerUITests/` gibt es nicht. Tests, die „Box Breathing“ oder „Tabata Classic“ nur ansehen oder starten (`BackgroundMeditationUITests`, `LeanHealthTimerUITests`), bleiben unverändert.

## Randfälle

- **Speicher nicht lesbar:** Dann zeigt „Heute“ keine Challenge-Karte, es gibt also nichts zu beenden. Wird `endChallenge` trotzdem aufgerufen, schreibt und postet es nichts (AC-3).
- **Menü und Antippen der Karte:** der „…“-Knopf liegt außerhalb der Fläche, die die Notiz-/Abschließen-Blätter öffnet; Tipp auf „…“ öffnet nie das Abschließen-Blatt.
- **Zwei Challenges:** jede Karte hat ihr eigenes Menü (`challengeMenu_<itemId>`); Beenden trifft nur die gewählte.
- **Erinnerung:** Die Rückfrage nennt `SmartReminder.title`.
- **Mitgeliefertes wurde vom Nutzer umbenannt:** Erkennung per id, also weiterhin ohne „Löschen“.
- **Neustart während offener Rückfrage:** Rückfrage verfällt, nichts geändert.
- **Wiederkehr nach Löschen:** siehe Entscheidung 5.

## Test Plan

- [ ] Erster roter Test: Lieferprobe AC-1 (Lieferung per `uitest-claude-apply` mit einem Inhalt, den es vorher nie gab; Neustart mit `uitest-disk-store`, ohne erneute Lieferung); scheitert, weil es kein Menü gibt
- [ ] Unit (neue Datei `ClaudeChallengeBeendenTests`): AC-3, AC-4 (Teil), AC-7, AC-8; Unit (neue Datei `MitgeliefertErkennungTests`): AC-6 (Teil)
- [ ] UI (`ChallengeBeendenUITests`): AC-1, AC-2, AC-4 (Teil)
- [ ] UI (`LoeschenRueckfrageUITests`): AC-5, AC-6 (Teil)
- [ ] Bestehende Tests nachziehen (Liste oben); Bestand grün: `ClaudeChallengeAnnahmeTests`, `ClaudeReminderApplyTests`, `ChallengeHeuteKarteUITests`, `StableDefaultIdsTests`, `ClaudeSpeichernUITests`, `ReminderListUITests`
- [ ] Aufrufe nur `./Scripts/run-uitests.sh Klasse/testMethode` oder `Klasse/`; Nachweis nur mit `Executed N tests`, N ≥ 1; vor jedem Lauf Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen
- [ ] Durchlauf als Nutzer im Simulator vor Übergabe (iPhone 17 Pro, iOS 27.2): Lieferung einspielen, Challenge beenden, Neustart, Karte weg, Kalender unverändert; Atemübung und Erinnerung löschen mit Rückfrage; Box Breathing ohne „Löschen“; Bilder Dunkel und Hell. Kein Gerät von Henning.

## Risiken

- **Zwei Knöpfe „Löschen“:** Formular-Knopf und Rückfrage-Knopf haben denselben Text; der Helfer muss sie trennen, sonst werden Aufräumschritte stumm wirkungslos (Folge: Reste zwischen Tests).
- **Wackelige Rückfrage-Tests:** `confirmationDialog` ab iOS 26 ohne „Abbrechen“; Abbruch nur über das Systemelement `PopoverDismissRegion` (Tipp neben die Sprechblase; Memory „Rückfrage = Apple-Sprechblase“).
- **Neuer Knopf im Kopf der Karte:** darf `challengeDoneState`, `challengeCompleteButton` und die Tippfläche der Karte nicht verdecken; bestehende `ChallengeHeuteKarteUITests` sichern das ab.
- **Mitgelieferte wiederhergestellt:** `migratingPresets` bringt gelöschte mitgelieferte Übungen ohnehin zurück; deshalb entfällt hier das Löschen, nicht das Wiederherstellen.
- **Budget:** erwartet 80 bis 130 Zeilen; bei mehr als 250 STOP.

## Alternativen (verworfen, aus der Analyse)

- B langes Drücken statt „…“ (unsichtbar, die Tracker-Karten nutzen „…“).
- C Wischen an der Karte (keine `List`, fragil).
- D Grabstein-Liste gegen Wiederkehr (neuer Speicher, +50 bis 90 Zeilen, nicht verlangt).
- E Tracker und Einträge mitlöschen (verletzt „Kalender bleibt unverändert“).
- D′ Kurzer Wortlaut „Beenden“ im Menü (weniger eindeutig neben „Abschließen“).

## Definition of Done

- [ ] Build grün für iOS, Watch und Widget
- [ ] AC-1 bis AC-10 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite und die genannten UI-Tests grün, bestehende Löschen-Tests angepasst
- [ ] Produktiv-Diff ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen, `TrackerTab`/`MeditationTab`/`WorkoutTab`/`server/` unverändert
- [ ] Adversary-Prüfung: Verdict VERIFIED
- [ ] Durchlauf als Nutzer im Simulator belegt
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten

## Changelog

- 2026-12-05: Initial spec created (S3/11: Challenge beenden, Rückfrage beim Löschen, Mitgeliefertes ohne „Löschen“; PO-Freigabe Entwurf und Entscheidung 05.12.2026)
