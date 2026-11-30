---
entity_id: feature-61-3-erinnerung-abzeichen
type: feature
created: 2026-11-30
updated: 2026-11-30
status: draft
workflow: feat-61-3-erinnerung-abzeichen
issue: 61
epic: 44
round: 61-3
parent: openspec/specs/integrations/claude-erinnerung.md
---

# Erinnerung: Zielwahl im Editor (#61, B4b, Runde 61-3)

Der Dateiname behält „abzeichen“ (Workflow-Name). Ein Abzeichen gibt es nicht mehr, siehe PO-Entscheidungen.

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Letzte Runde von #61. Im Editor von „Smart Reminders“ legt Henning für jede Erinnerung fest, welches Programm oder welche Atemübung beim Antippen der Mitteilung hervorgehoben wird (Weg aus 61-2), oder dass es kein Ziel gibt. Damit lässt sich ein Ziel auch wieder entfernen.

## Source

- Kontext und Analyse (Ansatz A + (i), Alternativen): `DOCS/context/feat-61-3-erinnerung-abzeichen.md`
- Vorgänger-Specs: `DOCS/specs/features/feature-61-erinnerung-annehmen.md` (R12; Risiken „Ziel entfernen erst ab 61-3“, „Vorgezogenes modifiedAt“, „Liste hinter Rechte-Schranke“), `DOCS/specs/features/feature-61-2-erinnerung-antippen.md`
- Freigegebener Entwurf (PO 2026-11-30, Issue-Kommentar #61, Repo `docs/artifacts/feat-61-3-erinnerung-abzeichen/`): Variante A für die Zielwahl. Das im Entwurf gezeigte Abzeichen ist durch die PO-Änderung vom selben Tag gestrichen.

## PO-Entscheidungen (nicht neu zu entscheiden)

- 2026-11-30: **Variante A, Zielwahl passend zur Aktivität.** Verworfen: B, freie Zielwahl (Ziel könnte der geprüften Aktivität widersprechen).
- **PO 2026-11-30: kein Herkunftshinweis „von Claude“ in der App.** Der Nutzer gibt Claude selbst den Auftrag; ein Hinweis ist überflüssig. Kein Abzeichen, keine Kennzeichnung der Zeile, `ReminderRow` bleibt unverändert. (Verworfen: `ClaudeOriginBadge` in der Zeile mit „von Claude“ / „von Claude, geändert“.)
- Henning darf das Ziel jeder Erinnerung ändern oder entfernen. Intern gilt eine geänderte Claude-Erinnerung weiter als geändert (`modifiedAt`), damit Claude sie nicht überschreibt (R12 aus 61-1, unverändert, nicht sichtbar).
- Kein Vorschlagen von Knäuel oder Perlen; nicht berührt.

### Neue sichtbare Texte (DE / EN)

| Ort | Deutsch | Englisch |
|---|---|---|
| Zeile im Zeitplan, direkt unter „Aktivität“ | „Beim Antippen öffnen“ | „Open on tap“ |
| Erste Option | „Kein Ziel“ | „No target“ |
| Menü-Überschrift bei Workout | „Programme“ | „Programs“ |
| Menü-Überschrift bei Meditation | „Atemübungen“ | „Breathing exercises“ |
| Zusatzeintrag bei unbekanntem Ziel | „Ziel nicht mehr vorhanden“ | „Target no longer available“ |

## Abgrenzung

- **Nicht in dieser Runde:** jede Herkunftsanzeige in der Liste; Englisch-Reste im Editor (z. B. „General“, „Schedule“, „Look-back Period“, „Built-in“; bestehender Zustand); Zielwahl für NoAlc oder Tracker-Quellen; Sofortstart; Watch; Änderungen an der Hervorhebung im Ziel-Tab (61-2).
- `.meditation` und `.noalc` als Ziel werden **nicht neu angeboten**; bestehende (von Claude gesetzte) bleiben erhalten (R4).
- Keine Änderung an `SmartReminder.swift`, `ReminderRoute.swift`, `ReminderRow`, Dienst, Schema.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine; die Entscheidungen stammen aus der Analyse und dem freigegebenen Entwurf.

Festgelegt:

- **Der Editor führt `target` selbst.** `saveReminder` baut die Erinnerung als **Kopie** der bestehenden (`var r = reminder ?? SmartReminder(...)`) und überschreibt nur die im Editor bearbeiteten Felder; `claude` und `modifiedAt` bleiben dadurch unangetastet. `target` kommt aus der Auswahl.
- **Engine `merging` ohne `?? old.target`.** Sonst ließe sich „Kein Ziel“ nie speichern. `claude`-Erhalt, `modifiedAt` und der bestehende `changed`-Vergleich (enthält `target`) bleiben; nichts davon wird doppelt gebaut.
- **Zielwahl als eigene View** `ReminderTargetPicker` (`Binding<ReminderTarget?>`, Aktivität, Listen), damit `ReminderEditorView.body` (bereits über 50 Zeilen) nicht weiter wächst. Kennungen über `SessionDiary.programId(claudeItemId:uuid:)`, dieselben wie in `ReminderRouting.ids` (61-2), damit gewähltes Ziel und Auflösung beim Antippen übereinstimmen.
- **Laden:** `WorkoutSet.loadStored(from: .standard)` und `AtemView.Preset.loadStored(from: .standard)` (`Models/ClaudeStore.swift`), einmal beim Erscheinen der Zielwahl.

Alternativen, verworfen: B freie Zielwahl; Flag `clearTarget` am Modell (neuer Zustand, neues Feld); gar kein Ziel-Editor (Ziel ließe sich nie entfernen, eigene Erinnerungen könnten nicht auf Programme zeigen).

## Scope

App-Code, Grenze ±250 Zeilen, höchstens 5 Dateien; Tests zählen nicht. Pfade unter `Meditationstimer iOS/`.

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `SmartRemindersView.swift` | ändern | Editor-State `target`; Zielwahl unter „Aktivität“; `saveReminder` als Kopie; Aktivitätswechsel setzt `target = nil`; DEBUG-Argument `uitest-reminders-list` | 30 bis 45 |
| `Views/ReminderTargetPicker.swift` | neu | Zielwahl-Zeile (Menü), Listen, Zusatzeintrag „Ziel nicht mehr vorhanden“ | 80 bis 95 |
| `SmartReminderEngine.swift` | ändern | Zeile 143: `r.target = updated.target` | ±1 |
| `Localizable.xcstrings` | ändern | fünf neue Schlüssel DE/EN (siehe Tabelle) | Katalog, kein Code |

Summe App-Code etwa 110 bis 140 Zeilen, drei Code-Dateien plus Katalog; keine Funktion über 50 Zeilen. Übersteigt der Diff 250 Zeilen, wird nicht angehoben, sondern gesplittet. `project.pbxproj` bleibt unberührt: `Meditationstimer iOS/` ist eine synchronisierte Gruppe (`PBXFileSystemSynchronizedRootGroup`), die neue Datei wird automatisch aufgenommen; im Bau bestätigen, sonst Eintrag nachziehen und im Changelog vermerken.

Testdateien (nicht im Budget): `LeanHealthTimerTests/SmartReminderEngineTests.swift` (anpassen und ergänzen), neu `LeanHealthTimerUITests/ReminderListUITests.swift`.

**Kein neuer `@AppStorage`-Schlüssel, keine neue Permission, keine Änderung an Info.plist oder Entitlements, keine neuen Audio-Dateien.** Gelesen werden nur die bestehenden Schlüssel `workoutProgramSets` und `atemPresets`; Erinnerungen werden wie bisher über die Engine geschrieben.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `SmartReminder.target/claude/modifiedAt` (61-1) | Upstream | optionale Felder |
| `SmartReminderEngine.merging` (R12) | Upstream | wird um eine Zeile angepasst |
| `ReminderRouting.ids` und Antippen (61-2) | Upstream | gewähltes Ziel wird beim Antippen aufgelöst |
| `ClaudeStore.apply` und `uitest-claude-apply` | Upstream | Testdaten |
| Downstream | keine | mit 61-3 ist #61 fertig |

## Expected Behavior

- Input: Henning öffnet „Smart Reminders“, öffnet den Editor einer Erinnerung oder legt eine neue an.
- Output: Der Editor bietet je nach Aktivität eine Zielwahl; die Liste sieht aus wie bisher.
- Side effects: Speichern schreibt über die Engine wie bisher; Mitteilungen werden neu geplant; die Mitteilungsdaten enthalten das gewählte Ziel.

### Was Henning merkt

Im Editor einer Erinnerung steht unter „Aktivität“ eine neue Zeile „Beim Antippen öffnen“. Bei Workout wählt er dort ein Programm, bei Meditation eine Atemübung, oder „Kein Ziel“. Tippt er später auf die Mitteilung, zeigt die App genau dieses Programm bzw. diese Atemübung. Wechselt er die Aktivität, springt die Zeile auf „Kein Ziel“. Gibt es das Ziel nicht mehr, steht dort „Ziel nicht mehr vorhanden“, bis er etwas anderes wählt. Bei NoAlc und eigenen Trackern gibt es die Zeile nicht. Die Liste der Erinnerungen bleibt unverändert, ohne Herkunftshinweis.

### Regeln

**R1. Zielwahl, Sichtbarkeit.** Im Abschnitt Zeitplan, direkt unter „Aktivität“, Zeile „Beim Antippen öffnen“ (Menü):

| Quelle der Erinnerung | Zielwahl |
|---|---|
| Aktivität Workout | „Kein Ziel“ + Abschnitt „Programme“ (alle Programme) |
| Aktivität Meditation | „Kein Ziel“ + Abschnitt „Atemübungen“ (alle Atemübungen) |
| Aktivität NoAlc | unsichtbar |
| Quelle Tracker | unsichtbar |

Programme und Atemübungen mit Namen; Kennung je Eintrag `SessionDiary.programId(claudeItemId:uuid:)`. Wert der Zeile: „Kein Ziel“ = `nil`, Programm = `.workout(programId: id)`, Atemübung = `.breath(breathId: id)`.

**R2. Aktivität wechseln.** Wechselt Henning „Aktivität“, wird das Ziel auf „Kein Ziel“ gesetzt (auch bei Workout → Meditation → Workout). Beim ersten Öffnen eines bestehenden Eintrags bleibt das gespeicherte Ziel stehen.

**R3. Neue Erinnerung.** Ziel standardmäßig „Kein Ziel“ (`nil`), `claude` und `modifiedAt` leer.

**R4. Unbekanntes Ziel.** Ist das gespeicherte Ziel in der Liste nicht zu finden (Programm oder Atemübung gelöscht oder zurückgenommen; `.meditation` oder `.noalc` von Claude gesetzt; Ziel passt nicht zur Aktivität), zeigt das Menü einen festen Zusatzeintrag „Ziel nicht mehr vorhanden“ als aktuelle Auswahl. Er trägt dasselbe Ziel wie vorher und bleibt beim Speichern erhalten, bis Henning „Kein Ziel“ oder ein anderes Ziel wählt; danach ist er weg. Kein Absturz. Bei Aktivität NoAlc oder Tracker-Quelle (Zielwahl unsichtbar) bleibt ein vorhandenes Ziel beim Speichern unverändert, solange die Aktivität nicht gewechselt wird.

**R5. Speichern.** Der Editor speichert als Kopie der bestehenden Erinnerung und setzt `target` aus der Auswahl. Die Engine (`merging`) übernimmt `updated.target` unverändert, auch `nil`. `claude` wird erhalten; `modifiedAt` wird nur gesetzt, wenn bei einer Erinnerung mit `claude` etwas geändert wurde (bestehender `changed`-Vergleich, enthält `target`). Folge: Ziel entfernen oder ändern setzt dort `modifiedAt` (intern, schützt vor Überschreiben durch eine spätere Lieferung); unverändert speichern lässt `modifiedAt` leer. Nichts davon ist in der Oberfläche sichtbar.

**R6. DEBUG-Einstieg für die Liste.** Startargument `uitest-reminders-list` (nur `#if DEBUG`): die Liste ist trotz fehlender Rechte (Simulator) sichtbar; `smartRemindersEnabled` wird dabei nicht automatisch ausgeschaltet (`checkAllPermissions` überspringt die Abschaltung). Ohne das Argument und in Release unverändert.

**R7. Mitteilungsdaten.** Für eine gespeicherte Erinnerung enthält `SmartReminderEngine.notificationUserInfo(for:)` `target` genau dann, wenn ein Ziel gewählt wurde (Programm → `{type: workout, id}`, Atemübung → `{type: breath, id}`), sonst fehlt der Schlüssel.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests`. Ein Testlauf zählt nur mit `Executed N tests`, N ≥ 1; UI-Einzeltests als `Klasse/Methode`.

- **AC-1 (UI): Zielwahl Workout.** Given Aktivität Workout und ein gelieferter Programmname, When Henning die Zeile „Beim Antippen öffnen“ öffnet, Then bietet das Menü „Kein Ziel“ und das Programm unter „Programme“, aber keine Atemübung. Test: `testZielwahlWorkoutBietetProgramme`.
- **AC-2 (UI): Zielwahl Meditation.** Analog mit Aktivität Meditation: „Kein Ziel“ und die Atemübung unter „Atemübungen“, kein Programm. Test: `testZielwahlMeditationBietetAtemuebungen`.
- **AC-3 (UI): Unsichtbar bei NoAlc und Tracker.** Given Aktivität NoAlc, Then ist die Zeile „Beim Antippen öffnen“ nicht vorhanden; ebenso bei einer Tracker-Quelle (sofern im Test ein aktiver Tracker vorhanden ist). Test: `testZielwahlUnsichtbarBeiNoAlc`.
- **AC-4 (UI): Aktivität wechseln setzt Ziel zurück.** Given Workout mit gewähltem Programm, When Henning auf Meditation und zurück auf Workout stellt, Then steht die Zeile auf „Kein Ziel“. Test: `testAktivitaetWechselSetztZielZurueck`.
- **AC-5 (UI): Unbekanntes Ziel bleibt erhalten.** Given eine Erinnerung mit Ziel auf ein nicht (mehr) vorhandenes Programm, When Henning den Editor öffnet, Then zeigt das Menü „Ziel nicht mehr vorhanden“ als Auswahl; When er ohne Änderung speichert und erneut öffnet, Then steht dort weiter „Ziel nicht mehr vorhanden“; When er „Kein Ziel“ wählt und speichert, Then ist der Zusatzeintrag beim nächsten Öffnen weg. Test: `testUnbekanntesZielBleibtBisZurNeuwahl`.
- **AC-6 (UI): Neue Erinnerung.** Given „Neue Erinnerung“, Then steht „Beim Antippen öffnen“ auf „Kein Ziel“. Test: `testNeueErinnerungOhneZiel`.
- **AC-7 (UI): Gewähltes Ziel wird gespeichert, Liste ohne Herkunftshinweis.** Given Liste (Start mit `uitest-reminders-list`) mit einer gelieferten und einer eigenen Erinnerung, When Henning bei der eigenen Aktivität Workout und ein Programm wählt und speichert und den Editor erneut öffnet, Then zeigt die Zeile das Programm; zudem enthält keine Zeile der Liste den Text „von Claude“ (Negativprüfung `staticTexts` mit Teiltext „von Claude“ = 0). Test: `testGewaehltesZielWirdGespeichert`.
- **AC-8 (Unit): Bearbeiten erhält Herkunft.** Der bestehende Test `testBearbeitenErhaeltHerkunftUndSetztModifiedAt` wird angepasst: der Editor-Weg startet als Kopie der bestehenden Erinnerung (`claude` und `modifiedAt` bleiben, Ziel aus der Auswahl). Erwartung: `claude` bleibt, `modifiedAt` nur bei Änderung. Test: `testBearbeitenErhaeltHerkunftUndSetztModifiedAt`.
- **AC-9 (Unit): Ziel entfernen.** Given eine Erinnerung mit `claude` und `target = .workout(programId: "claude.a")`, When `updateReminder` mit `target = nil` und sonst gleichem Inhalt, Then `target == nil`, `claude` erhalten, `modifiedAt == now`; eine anschließende Lieferung derselben Erinnerung wird als geändert abgelehnt (bestehende Logik `CHANGED_ON_IPHONE`). Given `target` unverändert, Then bleibt `modifiedAt` leer. Test: `testZielEntfernenSetztModifiedAt`.
- **AC-10 (Unit): Eigene Erinnerung.** Given eine Erinnerung ohne `claude` mit Ziel, When Speichern mit `nil`, Then `target == nil` und `modifiedAt == nil`; Given Wechsel von Programm A auf Atemübung B, Then neues Ziel gespeichert. Test: `testEigenesZielWechselnUndEntfernen`.
- **AC-11 (Unit): Mitteilungsdaten (Ende zu Ende, Engine-Ebene).** Given eine über `addReminder`/`updateReminder` gespeicherte eigene Erinnerung mit Ziel Programm, Then enthält `notificationUserInfo(for:)` `target = {type: workout, id}`; Given dieselbe Erinnerung nach Wechsel auf „Kein Ziel“, Then fehlt `target`. Test: `testMitteilungsdatenFolgenDemZiel`.
- **AC-12 (UI): Debug-Einstieg.** Given Start mit `uitest-reminders-list`, Then ist die Liste sichtbar und der Schalter „Enable Smart Reminders“ bleibt eingeschaltet. Test: `testListeTrotzFehlenderRechteSichtbar`. Der Code steht ausschließlich in `#if DEBUG`; Release-Build grün.
- **AC-13 (Durchlauf, „App benutzen“, durch Claude im Simulator).** Given die App im Simulator `iPhone 17 Pro` (iOS 27.2) mit einer Lieferung (Programm, Atemübung, Erinnerung), When Smart Reminders geöffnet, bei einer eigenen Erinnerung ein Programm als Ziel gewählt, gespeichert und die Mitteilung angetippt wird (`xcrun simctl push` oder `uitest-reminder-tap`), Then öffnet die App das Programm hervorgehoben (61-2); Belege als Screenshots im Validierungsbericht (Hell und Dunkel). Kein Gerät von Henning.
- **AC-14 (Lokalisierung): Texte.** Given `Localizable.xcstrings`, Then enthalten die fünf neuen Texte (Tabelle oben) DE und EN mit `state: translated` (`extractionState: manual`). Test: Unit `testNeueTexteSindUebersetzt` liest den Katalog und prüft Schlüssel und `translated`.
- **AC-15 (jede Runde): Umfang und Build.** Given der Diff, Then App-Code höchstens 250 Zeilen, keine Funktion über 50 Zeilen, höchstens die Dateien aus „Scope“, `ReminderRow` unverändert; iOS, Watch und Widget bauen; vollständige Unit-Suite grün; bestehende UI-Tests `ReminderTapUITests`, `ClaudeKennzeichenUITests` grün ohne geänderte Erwartung; kein neuer `@AppStorage`-Schlüssel, keine neue Permission. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD -- "Meditationstimer iOS"`, Builds, `Executed N tests` mit N ≥ 1.

## Tests

- **Unit** (`LeanHealthTimerTests/SmartReminderEngineTests.swift`, ab Zeile 520): AC-8 bis AC-11, AC-14. Reine Engine-Funktionen mit eigener `UserDefaults`-Suite, kein UI. Bestehendes Verhalten (Erhalt von `claude`, `modifiedAt`-Logik) wird nicht umgeschrieben, nur der Zielweg ergänzt.
- **UI, neu** (`LeanHealthTimerUITests/ReminderListUITests.swift`): AC-1 bis AC-7, AC-12. Start mit `enable-testing` und `uitest-reminders-list`. **Testdaten:** Programme, Atemübung und Erinnerungen kommen über den vorhandenen Lieferweg `uitest-claude-apply` mit `UITEST_CLAUDE_DELIVERY` (eigene Umschläge, Muster `ClaudeKennzeichenUITests.swift`: `envelope`, `programItem`, `breathItem`, Erinnerungs-Element, eindeutige ASCII-Namen mit Suffix, Rücknahme im `tearDown`). Eigene Erinnerungen entstehen im Test über den Editor. Für AC-5 wird die Erinnerung mit Programmziel geliefert und das Programm danach per Rücknahme entfernt; geht das über den Lieferweg nicht, wird die Erinnerung im Editor auf ein Programm gestellt und das Programm zurückgenommen. Ein zweites Vorbelegen von UserDefaults ist **nicht** vorgesehen (kein zweiter Weg neben dem Lieferweg).
- **Hilfen:** `openTab(_:)` positionsbasiert (Tab-Knöpfe haben keine Kennung), `element(_:)` über `descendants(matching: .any)`, `dismissSystemAlertsIfAny()`, `HealthSheetHelper.swift`. Der Weg zu „Smart Reminders“ geht über Einstellungen wie in vorhandenen Tests.
- **RED zuerst:** AC-9 scheitert, weil `merging` das alte Ziel zurückholt; AC-11 scheitert am Wechsel auf „Kein Ziel“; UI-Tests scheitern, weil die Zeile „Beim Antippen öffnen“ fehlt.
- **Bestehende Tests:** `ReminderTapUITests`, `ClaudeKennzeichenUITests`, `SmartReminderEngineTests` (außer dem angepassten Test) bleiben grün ohne geänderte Erwartung.

## Test Plan

- [ ] Unit: AC-8, AC-9, AC-10 (Bearbeiten erhält Herkunft; Ziel entfernen setzt `modifiedAt`; eigene Erinnerung)
- [ ] Unit: AC-11 (Mitteilungsdaten folgen dem Ziel)
- [ ] Unit: AC-14 (neue Texte DE/EN übersetzt)
- [ ] UI: AC-1 bis AC-4 (Zielwahl je Aktivität, unsichtbar bei NoAlc, Wechsel setzt zurück)
- [ ] UI: AC-5, AC-6, AC-7 (unbekanntes Ziel bleibt, neue Erinnerung ohne Ziel, Ziel gespeichert, kein Herkunftshinweis)
- [ ] UI: AC-12 (Liste ohne Rechte sichtbar)
- [ ] Durchlauf: AC-13 (Simulator, Screenshots Hell/Dunkel)
- [ ] Umfang und Build: AC-15

## Risiken

- **PO 2026-11-30: kein Herkunftshinweis „von Claude“ in der App.** `ReminderRow` bleibt unverändert; `claude` und `modifiedAt` bleiben als interner Schutz vor Überschreiben.
- **Ziel entfernen (aus 61-1):** bisher unmöglich wegen `?? old.target`; diese Runde behebt es mit einer Zeile in der Engine. Betrifft alle Bearbeitungswege von `updateReminder`; geprüft über AC-8 bis AC-10 und die bestehenden Engine-Tests.
- **Vorgezogenes `modifiedAt`:** Speichert Henning eine geliefert angelegte Erinnerung ohne Änderung, darf `modifiedAt` nicht gesetzt werden, sonst würde Claude sie grundlos nicht mehr aktualisieren können. Der Editor baut als Kopie, damit der `changed`-Vergleich nur echte Unterschiede sieht; geprüft über AC-8 und AC-9.
- **Liste hinter Rechte-Schranke:** Die Liste erscheint nur mit `smartRemindersEnabled && allPermissionsGranted`; im Simulator nie erfüllt. Der DEBUG-Einstieg (R6) hebt das nur für Tests auf; im Betrieb gilt die Schranke unverändert.
- **Ziel zeigt ins Leere:** Gelöschtes oder zurückgenommenes Programm: Zusatzeintrag (R4); Antippen der Mitteilung öffnet laut 61-2 nur den Tab ohne Rahmen.
- **Aktivität und Ziel auseinander:** Wird das Ziel von Claude mit unpassender Aktivität geliefert, erscheint „Ziel nicht mehr vorhanden“ (R4) und bleibt, bis Henning wählt.
- **Englisch-Reste im Editor:** nicht Teil der Runde. Die fünf neuen Texte sind in DE und EN vorhanden.
- **Menü mit vielen Einträgen:** Lange Listen laufen im Menü; keine Suche vorgesehen.
- **Neue Datei und Projektgruppe:** Wird `ReminderTargetPicker.swift` nicht automatisch aufgenommen, ist `project.pbxproj` anzupassen (Mehrumfang eine Datei).
- **UI-Tests und Ton:** Läufe sind hörbar (PO 2026-11-27); keine Töne hinzufügen.

## Definition of Done

- [ ] AC-1 bis AC-12 und AC-14 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1 (UI-Einzeltests als `Klasse/Methode`)
- [ ] Vollständige Unit-Suite grün; `ReminderTapUITests`, `ClaudeKennzeichenUITests` und weitere vorhandene UI-Tests grün ohne geänderte Erwartung
- [ ] Durchlauf AC-13 im Simulator durch Claude mit Screenshots (Hell und Dunkel) im Validierungsbericht
- [ ] Build grün für iOS (Simulator `iPhone 17 Pro`, iOS 27.2), Watch, Widget und iOS Release
- [ ] AC-15: App-Code ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen; fünf neue Texte DE/EN; kein neuer `@AppStorage`-Schlüssel, keine neue Berechtigung
- [ ] Issue #61 mit Stand der Runde 61-3 aktualisiert und, wenn alles erledigt, geschlossen

## Changelog

- 2026-11-30: Initial spec created (Variante A, Zielwahl passend zur Aktivität, PO-Freigabe des Entwurfs 2026-11-30)
- 2026-11-30: PO-Änderung eingearbeitet: kein Abzeichen „von Claude“ in der Liste, `ReminderRow` unverändert, keine Texte und Kennung dafür
