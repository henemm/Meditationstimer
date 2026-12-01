---
entity_id: feature-141-claude-uebungen-auswahl
type: feature
created: 2026-11-29
updated: 2026-11-29
status: draft
workflow: feat-141-claude-uebungen-auswahl
issue: 141
epic: 44
parent: claude-annahme
---

# Von Claude gelieferte Übungen in der Übungsauswahl des Schritt-Editors (#141)

> **Aufgehoben durch #149 (PO 2026-11-30/2026-12-01):** Kein sichtbarer Hinweis „von Claude“ mehr (Kapsel, Abschnitt „Von Claude“, Zusatz „· von Claude“ in der Übungsauswahl). Herkunft bleibt intern. Siehe `DOCS/specs/features/feature-149-kein-claude-hinweis.md`.


## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Einzeln von Claude gelieferte Übungen (Kennung `claude.*`, gespeichert im `ClaudeStore`) sind heute in der Programm-Schritt-Übung nicht wählbar: das Auswahlmenü „Name“ im Schritt-Editor kennt nur die 67 mitgelieferten Übungen. Nach dieser Runde stehen gelieferte Übungen im selben Menü, alphabetisch zwischen den Katalogübungen, mit dem Zusatz „· von Claude“ (Englisch „· from Claude“). Die Wahl übernimmt Name und Kennung in den Schritt. Elternspec: `openspec/specs/features/claude-annahme.md`, Regel 2 („Übungen in den Übungskatalog“, Abweichung Schnitt 2a: eigener Speicher).

Was Henning merkt: Eine von Claude gelieferte Übung wie „Nackendehnung im Sitzen“ lässt sich im Schritt-Editor direkt aus dem Menü „Name“ wählen, statt den Namen von Hand als „Eigene Übung…“ einzutippen.

## Source

- Kontext und Analyse: `DOCS/context/feat-141-claude-uebungen-auswahl.md` (Abschnitte „Analysis“, „PO-Entscheidung Entwurf“)
- Reproduktion 29.11.2026 (Simulator iPhone 17 Pro): Lieferung mit Übung `claude.nackendehnung-sitzen`, Auswahl zeigt sie nicht. Screenshots `DOCS/artifacts/feat-141-claude-uebungen-auswahl/heute-*.png`
- Entwurf: `DOCS/artifacts/feat-141-claude-uebungen-auswahl/entwurf.html`, veröffentlicht https://claude.ai/artifact/63VQEHZWUPt36YNytqRnJk
- Maßgeblich für die sichtbaren Texte: Issue-Kommentar „Entwurf freigegeben (PO, 29.11.2026)“ an #141 (gewählte Variante B, verworfene A und C, Wortlaut „<Name> · von Claude“ / „<Name> · from Claude“)
- Vorgänger: `DOCS/specs/features/feature-51-s3-kennzeichen.md` (Auflösung `claude.*` nur über `ClaudeStore`), `DOCS/specs/features/feature-51-s2b2-editor.md` (`applyKeepingClaudeId`)

## PO-Entscheidungen (29.11.2026, verbindlich)

1. Übungsauswahl statt „nur als Teil von Programmen“ oder eigener Liste „Meine Übungen“.
2. **Variante B:** Gelieferte Übungen stehen **alphabetisch nach Namen zwischen den 67 Katalogübungen** (gemeinsame Sortierung), kein eigener Abschnitt. Verworfen: A (Abschnitt oben), C (Abschnitt unten).
3. Menütext `<Name> · von Claude`, Englisch `<Name> · from Claude`.
4. Rückzug: Eintrag verschwindet; Schritte behalten Namen und Kennung und erscheinen als „Eigene Übung…“ mit Namensfeld (heutiges Verhalten), kein leerer Picker.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine. Es gibt keine nummerierte ADR für diesen Bereich; maßgeblich bleibt die Architektur-Entscheidung in `feature-51-s3-kennzeichen` („`claude.*` wird nur über `ClaudeStore` aufgelöst, nicht in `ExerciseDatabase.info(forId:)`“).

**Entscheidung dieser Runde:** Katalog und gelieferte Übungen werden **erst in der Anzeige des Schritt-Editors** zu einer Optionsliste zusammengeführt. `ExerciseDatabase` und `pickerCatalog` bleiben reine Katalogquellen.

**Begründung:** `pickerCatalog` speist auch `newDefault` (Vorgabe neuer Schritte) und ist per Test auf 67 Einträge festgelegt; `ExerciseDatabase.info(forId:)` hat drei Aufrufer, die „nur Katalog“ voraussetzen. Eine Zusammenführung an der Quelle würde deren Verhalten ändern. Die Anzeige ist die einzige Stelle, die beide Listen braucht.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `openspec/specs/features/claude-annahme.md` Regel 2 | Elternspec | wird um die Übungsauswahl ergänzt |
| `ClaudeStoredExercise` in `claudeState.exercises` (`name`, `claude.itemId`) | Upstream (#51 Schnitt 2a/2b-1) | Quelle der Liste |
| `ClaudeStore.readState(from:)`, `storedExercise(id:defaults:)` | Upstream (#51 Schnitt 3) | nur lesen |
| `WorkoutPhase.applyKeepingClaudeId(ownName:)` | Upstream (#51 Schnitt 2b-2) | hält Kennung bei Rückzug |
| `WorkoutPhase.pickerCatalog`, `newDefault` | Bestand | unverändert |
| DEBUG-Einstieg `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY`, `withdrawalJSON(itemId:)` in `ClaudeSpeichernUITests` | Test-Hebel (Bestand) | Lieferung und Rückzug in UI-Tests |
| Issue #141, Epic #44 | Ticket | |

## Scope

In Scope:

- Gelieferte Übungen erscheinen als Optionen im Picker `workout.phaseEditor.exercisePicker`.
- Wahl übernimmt Name (gelieferter Name) und Kennung `claude.*` in den Schritt.
- Bestehender Schritt mit `claude.*`-Kennung, deren Übung noch geliefert ist, öffnet mit diesem Eintrag gewählt.
- Optionen werden beim Öffnen des Editors gelesen (wie `catalogOptions`).

Nicht in Scope:

- `nameEn` der gelieferten Übung: wird nicht genutzt, Englisch zeigt den gelieferten Namen plus „· from Claude“.
- Kapsel im Menü (ein Menü-Picker kann keine Kapsel rendern, daher Text am Eintrag).
- Änderung an `ExerciseDatabase`, `pickerCatalog`, `newDefault`, `ClaudeApply`, `ExerciseDetailSheet`, Rückzug-Logik.
- Eine Verwaltungsliste gelieferter Übungen in der App.
- Watch und Widget.

## Affected Files

App-Code (3 Dateien, geschätzt +65 bis +80 Zeilen, Grenze ±250; Tests zählen nicht). Aufschlüsselung: `ClaudeStore.swift` ca. 10 (Liste), `WorkoutProgramsView.swift` ca. 40–55 (Optionstyp und Zusammenführung ca. 20, `.claude`-Fall und `apply`-Zweig ca. 8, `init`-Klassifikation ca. 5, Picker-Schleife und Binding ca. 10), `Localizable.xcstrings` ca. 15 (ein Eintrag DE/EN; JSON zählt mit):

- `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (MODIFY: `ExerciseSelection.claude(id:)` und Zweig in `WorkoutPhase.apply(_:)` mit Name aus `ClaudeStore`; reine Funktion für die zusammengeführte Optionsliste; `PhaseEditorView.init` klassifiziert `claude.*` mit vorhandener Option als Auswahl; Picker zeigt die Optionen)
- `Meditationstimer iOS/Models/ClaudeStore.swift` (MODIFY: öffentliche Liste gelieferter Übungen, Kennung + Name, sortiert; importiert weiter nur `Foundation`)
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY: Format „%@ · von Claude“ / „%@ · from Claude“, `extractionState: manual`, `state: translated`)

Tests und Specs:

- `LeanHealthTimerTests/ClaudeUebungsauswahlTests.swift` (CREATE)
- `LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift` (CREATE)
- `LeanHealthTimerUITests/ClaudeSpeichernUITests.swift` (MODIFY: `testSchrittEditorBehaeltClaudeUebung`)
- `openspec/specs/features/claude-annahme.md` (MODIFY: Regel 2 um Übungsauswahl ergänzen)

Unverändert: `ExerciseDatabase.swift` (Katalog bleibt 67 Einträge, `info(forId:)` löst `claude.*` weiter nicht auf), `ClaudeApply.swift` (Quelltext-Wächter), `ExerciseDetailSheet.swift`.

## Festlegungen (Tech-Lead)

Verbindlich ist das beschriebene Verhalten; Namen dürfen bei der Umsetzung nur mit Begründung im RED-Bericht abweichen.

1. **Liste im Store:** `ClaudeStore.deliveredExercises(defaults:) -> [(id: String, name: String)]` liest `claudeState.exercises` (Kennung = `claude.itemId`, Name = gespeicherter `name`), ohne Schreiben, sortiert nach Name (`localizedCompare`), bei gleichem Namen nach Kennung. Unlesbarer (`readState(...).unreadable`) oder leerer Zustand ergibt eine leere Liste. Der Parameter `defaults` (Vorgabe `.standard`) macht die Funktion in Unit-Tests mit eigener `UserDefaults`-Suite prüfbar.
2. **Zusammenführung nur in der Anzeige:** `pickerCatalog` bleibt unverändert (67 Einträge, Vorgabe von `newDefault`). Eine neue reine Funktion (z. B. `WorkoutPhase.pickerOptions(catalog:delivered:)`) führt Katalog und Lieferungen in **einer** Liste zusammen, sortiert über den lokalisierten Namen mit `localizedCompare` (wie `pickerCatalog`); bei gleichem Namen steht der Katalogeintrag vor dem Claude-Eintrag, mehrere Claude-Einträge gleichen Namens nach Kennung. Ein Eintrag trägt Kennung, Anzeigetext und Herkunft (Katalog oder Claude). Der Anzeigetext der Claude-Einträge ist `<Name> · von Claude` (lokalisiertes Format); sortiert wird nach dem reinen Namen, nicht nach dem Anzeigetext.
3. **`apply`:** neuer Fall `ExerciseSelection.claude(id:)`: setzt `exerciseId = id` und `name` aus `ClaudeStore.storedExercise(id:defaults:)` (Name unverändert, falls die Kennung nicht gefunden wird, wie beim Katalogfall). Für Unit-Tests bekommt `apply` einen Parameter `defaults: UserDefaults = .standard`, den nur der Claude-Zweig nutzt; bestehende Aufrufer bleiben unverändert.
4. **`PhaseEditorView.init`:** Die Klassifikation wird als reine Funktion herausgelöst (z. B. `WorkoutPhase.isPickerSelection(exerciseId:options:) -> Bool`, Eingang: Kennung des Schritts und die Optionsliste aus Festlegung 2); `init` ruft sie mit den beim Öffnen gelesenen Optionen auf. Daran hängen die Unit-Tests von AC-6, ohne View. Regel: eine `claude.*`-Kennung, zu der die Optionsliste (beim Öffnen gelesen) einen Eintrag hat, gilt als Auswahl (`useCustomExercise == false`). Ohne Eintrag (zurückgezogen) bleibt es bei „Eigene Übung…“ mit Namensfeld; `applyKeepingClaudeId` hält dort die Kennung bei unverändertem Namen.
5. **Picker-Wert:** Der `tag` einer Claude-Option ist die volle Kennung; die Barrierefreiheits-Kennung ist `workout.exercisePicker.option.<volle Kennung>` (also `workout.exercisePicker.option.claude.<slug>`). Im `set` des Bindings wird ein Wert mit Präfix `claude.` über `apply(.claude(id:))`, sonst über `apply(.catalog(id:))` verarbeitet.
6. **Lokalisierung (DE → EN):** `%@ · von Claude` → `%@ · from Claude`. Eintrag mit `"extractionState": "manual"` und `"state": "translated"` (Lehre Bug 38: Schlüssel ohne Übersetzung erscheinen im Debug-Build in Großbuchstaben).

## Expected Behavior

- Input: Henning öffnet den Schritt-Editor (neu oder bestehend) und tippt das Menü „Name“. Im Zustand liegen null oder mehr gelieferte Übungen.
- Output: Das Menü zeigt die 67 Katalogübungen und zusätzlich jede gelieferte Übung als `<Name> · von Claude` an ihrer alphabetischen Stelle, danach „Eigene Übung…“. Die Wahl setzt Name und Kennung im Schritt, das Feld „Name“ zeigt den gewählten Eintrag.
- Side effects: Keine neuen Permissions, keine neuen AppStorage-Keys, keine Audio-Dateien. Rein lesend auf `claudeState`; geschrieben wird nur der Schritt-Entwurf im Editor wie bei jeder anderen Wahl.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests/ClaudeUebungsauswahlTests.swift`, „UI“ = `LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift`. Lieferweg der UI-Tests: DEBUG-Startargument `uitest-claude-apply` plus `UITEST_CLAUDE_DELIVERY` (Muster `launch(delivery:)` aus `ClaudeSpeichernUITests`, Übung wie `exercise` in `package-mixed.json`, eindeutige Namen, Kategorie ein `ExerciseCategory`-Fall wie `core` oder `stretching`).

- **AC-1 (Unit): Liste gelieferter Übungen.** Given ein `claudeState` mit zwei Übungen („Zebra-Dehnung“, „Adler-Stand“), When `deliveredExercises`, Then kommen beide mit Kennung und Namen alphabetisch zurück; bei leerem Zustand und bei unlesbarem Zustand (Datenmüll unter dem Schlüssel) jeweils eine leere Liste ohne Absturz. Tests: `testDeliveredExercisesSortedByName`, `testDeliveredExercisesEmptyWithoutState`, `testDeliveredExercisesEmptyWhenStateUnreadable`. Zustand über eigene `UserDefaults`-Suite (`defaults:`).
- **AC-2 (Unit): Katalog unverändert.** Given eine Lieferung im Zustand, Then hat `WorkoutPhase.pickerCatalog()` weiter genau 67 Einträge ohne `claude.*`, und `newDefault` nimmt den ersten Katalogeintrag. Test: `testPickerCatalogUnchangedByDelivery` (der bestehende `test_pickerCatalog_has67DistinctLocalizedNames` bleibt grün).
- **AC-3 (Unit): Gemeinsame Sortierung.** Given Katalog und eine gelieferte Übung, deren Name alphabetisch mitten im Katalog liegt, When die Optionsliste gebildet wird, Then steht der Claude-Eintrag zwischen den beiden benachbarten Katalogeinträgen und nicht am Anfang oder Ende; die Liste hat 67 + N Einträge. Test: `testOptionsInterleaveDeliveredAlphabetically`.
- **AC-4 (Unit): Anzeigetext.** Given eine gelieferte Übung, Then lautet der Anzeigetext `<Name> · von Claude` (DE) und trägt Kennung `claude.*`; Katalogeinträge tragen den unveränderten Namen ohne Zusatz. Test: `testOptionLabelHasVonClaudeSuffixOnlyForDelivered`.
- **AC-5 (Unit): `apply` übernimmt Name und Kennung.** Given ein Schritt mit Katalogübung und eine gelieferte Übung im Zustand, When `apply(.claude(id:))`, Then ist `exerciseId` die Kennung und `name` der gelieferte Name; bei unbekannter Kennung bleibt der Name unverändert. Tests: `testApplyClaudeSetsNameAndId`, `testApplyClaudeUnknownIdKeepsName`.
- **AC-6 (Unit): Klassifikation im Editor.** Given ein Schritt mit `claude.*`-Kennung, Then gilt er bei vorhandener Option als Auswahl, bei fehlender Option (zurückgezogen) als eigene Übung mit unverändertem Namen und Kennung (`applyKeepingClaudeId`). Tests: `testClaudeIdWithOptionIsSelection`, `testClaudeIdWithoutOptionStaysOwnExercise`.
- **AC-7 (UI): Gelieferte Übung steht im Menü.** Given eine Lieferung mit einer Übung und ein neuer Schritt im Programm-Editor, When das Menü `workout.phaseEditor.exercisePicker` geöffnet wird, Then existiert `workout.exercisePicker.option.claude.<slug>` mit Text `<Name> · von Claude`, und die 67 Katalogoptionen sind weiter vorhanden. Test: `testGelieferteUebungStehtImAuswahlmenue`.
- **AC-8 (UI): Wahl übernimmt die Übung.** Given AC-7, When die Option getippt wird, Then zeigt das Feld „Name“ (Picker-Wert) den Eintrag mit `<Name>` und „von Claude“, das Namensfeld `workout.phaseEditor.ownNameField` existiert **nicht**, und nach Speichern des Schritts zeigt die Schrittzeile den gelieferten Namen. Test: `testWahlUebernimmtGelieferteUebungInSchritt`.
- **AC-9 (UI): Bestehender Schritt öffnet mit gewähltem Eintrag.** Given ein gelieferte Programm, dessen Schritt die gelieferte Übung nutzt (Lieferung mit Übung und Programm), When der Schritt geöffnet wird, Then zeigt der Picker-Wert den Eintrag `<Name> · von Claude` und es gibt kein Namensfeld. Nachweis: neuer Test `ClaudeUebungsauswahlUITests/testBestehenderSchrittZeigtGelieferteUebungAlsAuswahl`. Zusätzlich wird der Bestandstest `ClaudeSpeichernUITests/testSchrittEditorBehaeltClaudeUebung` an das neue Verhalten angepasst, weil er heute das Gegenteil erwartet (`ownNameField` mit dem Namen; neu: Picker-Wert enthält den Namen, kein `ownNameField`; der Rest des Tests, Speichern, Revision 2 abgelehnt, Schritt behält die Übung, bleibt unverändert).
- **AC-10 (UI): Rückzug.** Given eine Lieferung mit Übung und Programm-Schritt darauf, When das Paket per `withdrawalJSON` zurückgezogen wird (Übung ohne Sperrprüfung, Programm nur, wenn von Henning unverändert) und ein neuer Schritt-Editor geöffnet wird, Then gibt es `workout.exercisePicker.option.claude.<slug>` nicht mehr. Test: `testNachRueckzugVerschwindetEintragAusAuswahl`. Der Fall „Schritt nutzt die Übung noch“ ist AC-11.
- **AC-11 (UI): Schritt nach Rückzug der Übung.** Given ein von Henning geändertes Programm (Rücknahme wird abgelehnt) mit Schritt auf eine gelieferte Übung, und die Übung wurde per Rückzug-Lieferung (`withdrawalJSON(itemId:)`, Übungen ohne Sperrprüfung) entfernt, When der Schritt geöffnet wird, Then zeigt der Editor „Eigene Übung…“ mit Namensfeld und unverändertem Namen, kein leerer Picker, und nach Speichern behält der Schritt Namen und Kennung. Test: `testSchrittOhneEintragFaelltAufEigeneUebungZurueck`.
- **AC-12 (UI): Englisch.** Given Start mit `-AppleLanguages (en)` und AC-7, Then lautet der Eintrag `<Name> · from Claude` ohne deutschen Zusatz und ohne Großbuchstaben-Schlüssel. Test: `testEintragIstEnglischLokalisiert`.
- **AC-13 (UI): Ohne Lieferung unverändert.** Given ein Start ohne Lieferung, Then zählt das Menü genau 67 `workout.exercisePicker.option.*` ohne `claude.`-Einträge; der bestehende `WorkoutHintUITests/test_exercisePicker_showsOnlyCatalogNames_german` bleibt grün. Test: `testOhneLieferungNurKatalogUebungen`.
- **AC-14 (jede Runde): Reinheit, Build, Budget.** `ClaudeApply.swift` und `ExerciseDatabase.swift` unverändert, `testApplyDateiIstFoundationOnlyUndOhneSeiteneffekte` grün; `ClaudeStore.swift` importiert nur `Foundation`; iOS, Watch und Widget bauen; Produktiv-Diff höchstens 250 Zeilen (erwartet 65 bis 80), keine Funktion über 50 Zeilen; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`ClaudeStoreTests`, `ClaudeKennzeichenTests`, `ClaudeSpeichernUITests`, `ClaudeKennzeichenUITests`, `WorkoutPhaseMigrationTests`) grün.

## Randfälle

- **Revision mit neuem Namen:** Liefert Claude eine neue Revision derselben Übung unter anderem Namen, behält ein Schritt, der sie nutzt, seinen gespeicherten Namen bis zur Neuwahl (kein stilles Umbenennen). Das Menü zeigt den neuen Namen. Öffnet Henning den Schritt, steht der Picker auf dem Eintrag der Kennung (Wert über Kennung); der Schrittname ändert sich erst, wenn er die Option erneut wählt.
- **Namensgleichheit mit einer Katalogübung:** Heißt eine gelieferte Übung wie eine Katalogübung, sind beide Einträge sichtbar und durch den Zusatz „· von Claude“ unterscheidbar; sie haben verschiedene Kennungen und Tags. Nichts wird zusammengelegt.
- **Zwei Lieferungen mit gleichem Namen:** beide erscheinen, Kennungen verschieden; Reihenfolge stabil nach Name, dann Kennung.
- **Lieferung nach dem Öffnen des Editors:** Der Editor liest die Optionen beim Öffnen; eine später eintreffende Lieferung erscheint beim nächsten Öffnen.
- **Unlesbarer `claudeState`:** leere Claude-Liste, Katalog unverändert, kein Absturz; `claude.*`-Schritt fällt wie bei Rückzug auf „Eigene Übung…“.
- **Neuer Schritt:** Vorgabe bleibt die erste Katalogübung (`newDefault`), nie eine gelieferte.

## Alternativen (verworfen)

- **A – Abschnitt „Von Claude“ oben im Menü:** klare Trennung, aber lange Liste nach unten verschoben und Auswahl nicht mehr alphabetisch; vom PO nicht gewählt.
- **C – Abschnitt unten vor „Eigene Übung…“:** gelieferte Übungen schwer zu finden; vom PO nicht gewählt.
- **Claude-Übungen in `ExerciseDatabase.info(forId:)` auflösen:** ändert drei Katalog-Aufrufer, die „nur Katalog“ voraussetzen; verworfen (siehe Spec Schnitt 3 #51).
- **Gelieferte Übungen in `pickerCatalog` mischen:** bricht den Test auf 67 Einträge und `newDefault`; verworfen, Zusammenführung nur in der Anzeige.

## Risiken

- **Menü-Picker ohne Kapsel:** Kennzeichnung nur als Text am Eintrag; im Menü ist das Zeichen deshalb schlichter als die Kapsel in den Listen. Entscheidung des PO (Variante B).
- **Picker-Wert nicht in den Optionen:** Zeigt der Picker auf eine nicht vorhandene Option (zurückgezogen), erscheint ein leerer Picker; abgesichert durch die Klassifikation in `init` (AC-6, AC-11).
- **XCUITest-Auffindbarkeit:** Optionen eines Menü-Pickers sind nur bei geöffnetem Menü im Baum; Tests öffnen das Menü zuerst (Muster `WorkoutHintUITests`); der Picker-Wert wird über `value` des Pickers geprüft, nicht über verdeckte Elemente (Lehre aus Cluster D: nie aus `exists` auf den Bildschirmzustand schließen).
- **Sortierung:** `localizedCompare` ist locale-abhängig; Unit-Test nutzt Namen mit eindeutiger Lage (Anfangsbuchstaben weit auseinander), damit er in DE und EN gleich ausfällt.
- **Bestandstest-Umstellung:** `testSchrittEditorBehaeltClaudeUebung` ändert nur die Erwartung am Namensfeld; Test nicht abschwächen (Speichern, Revision 2, Behalten der Übung bleiben).
- **Lokalisierung:** Fehlende Übersetzung erscheint im Debug-Build in Großbuchstaben (Bug 38); AC-12 prüft darauf.
- **Budget:** erwartet +65 bis +80 Zeilen App-Code; bei Überschreitung von 250 STOP.

## Test Plan

- [ ] Unit (neue Datei `LeanHealthTimerTests/ClaudeUebungsauswahlTests.swift`): AC-1 bis AC-6
- [ ] UI (neue Datei `LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift`): AC-7 bis AC-13 (AC-9 über `testBestehenderSchrittZeigtGelieferteUebungAlsAuswahl`); Aufruf `./Scripts/run-uitests.sh ClaudeUebungsauswahlUITests/<Methode>` (immer mit Klasse); Nachweis nur mit `Executed N tests`, N ≥ 1
- [ ] Angepasster Bestandstest (Folge von AC-9, kein eigener Nachweis): `ClaudeSpeichernUITests/testSchrittEditorBehaeltClaudeUebung`
- [ ] Bestand: `WorkoutPhaseMigrationTests` (67 Einträge), `WorkoutHintUITests/test_exercisePicker_showsOnlyCatalogNames_german`, `ClaudeStoreTests`, `ClaudeKennzeichenTests`, Quelltext-Wächter `ClaudeApply`
- [ ] RED-Beleg: neue Tests scheitern zuerst (Liste, `.claude`-Zweig, Option und Zusatz fehlen; Bestandstest zeigt Namensfeld statt Picker-Wert)
- [ ] Durchlauf als Nutzer im Simulator vor Übergabe: Paket mit Übung liefern, Schritt-Editor öffnen, Eintrag „· von Claude“ an alphabetischer Stelle sehen und wählen, Schritt speichern, Paket zurückziehen und Menü erneut prüfen, Screenshots Dunkel und Hell (kein Gerät von Henning)

## Definition of Done

- [ ] Build grün für iOS, Watch und Widget
- [ ] AC-1 bis AC-14 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite und die genannten UI-Tests grün
- [ ] Produktiv-Diff ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen
- [ ] Adversary-Prüfung: Verdict VERIFIED
- [ ] `openspec/specs/features/claude-annahme.md` Regel 2 um die Übungsauswahl ergänzt
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten

## Changelog

- 2026-11-29: Nach Validierung ergänzt: ADR, Dependencies, Gleichstand-Regel, `defaults:` für Unit-Tests, Test für unlesbaren Zustand, AC-9-Zuordnung, AC-11 ohne Bedingung, Budget-Aufschlüsselung, Verweis auf Issue-Kommentar.
- 2026-11-29: Angelegt aus Analyse und PO-freigegebenem Entwurf (Variante B: alphabetisch einsortiert, Zusatz „· von Claude“). Claude-Übungen werden nur in der Anzeige des Editors mit dem Katalog zusammengeführt; `ExerciseDatabase` und `pickerCatalog` bleiben unverändert.
