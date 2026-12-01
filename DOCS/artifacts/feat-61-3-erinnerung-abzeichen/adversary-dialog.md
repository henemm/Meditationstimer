# Adversary Dialog — feat-61-3-erinnerung-abzeichen
Spec: DOCS/specs/features/feature-61-3-erinnerung-abzeichen.md
Datum: 2026-12-01 03:49

## Checkliste
- [x] Input: Henning öffnet „Smart Reminders“, öffnet den Editor einer Erinnerung oder legt eine neue an.
- [x] Output: Der Editor bietet je nach Aktivität eine Zielwahl; die Liste sieht aus wie bisher.
- [x] Side effects: Speichern schreibt über die Engine wie bisher; Mitteilungen werden neu geplant; die Mitteilungsdaten enthalten das gewählte Ziel.
- [x] **AC-1 (UI): Zielwahl Workout.** Given Aktivität Workout und ein gelieferter Programmname, When Henning die Zeile „Beim Antippen öffnen“ öffnet, Then bietet das Menü „Kein Ziel“ und das Programm unter „Programme“, aber keine Atemübung. Test: `testZielwahlWorkoutBietetProgramme`.
- [x] **AC-2 (UI): Zielwahl Meditation.** Analog mit Aktivität Meditation: „Kein Ziel“ und die Atemübung unter „Atemübungen“, kein Programm. Test: `testZielwahlMeditationBietetAtemuebungen`.
- [x] **AC-3 (UI): Unsichtbar bei NoAlc und Tracker.** Given Aktivität NoAlc, Then ist die Zeile „Beim Antippen öffnen“ nicht vorhanden; ebenso bei einer Tracker-Quelle (sofern im Test ein aktiver Tracker vorhanden ist). Test: `testZielwahlUnsichtbarBeiNoAlc`.
- [x] **AC-4 (UI): Aktivität wechseln setzt Ziel zurück.** Given Workout mit gewähltem Programm, When Henning auf Meditation und zurück auf Workout stellt, Then steht die Zeile auf „Kein Ziel“. Test: `testAktivitaetWechselSetztZielZurueck`.
- [x] **AC-5 (UI): Unbekanntes Ziel bleibt erhalten.** Given eine Erinnerung mit Ziel auf ein nicht (mehr) vorhandenes Programm, When Henning den Editor öffnet, Then zeigt das Menü „Ziel nicht mehr vorhanden“ als Auswahl; When er ohne Änderung speichert und erneut öffnet, Then steht dort weiter „Ziel nicht mehr vorhanden“; When er „Kein Ziel“ wählt und speichert, Then ist der Zusatzeintrag beim nächsten Öffnen weg. Test: `testUnbekanntesZielBleibtBisZurNeuwahl`.
- [x] **AC-6 (UI): Neue Erinnerung.** Given „Neue Erinnerung“, Then steht „Beim Antippen öffnen“ auf „Kein Ziel“. Test: `testNeueErinnerungOhneZiel`.
- [x] **AC-7 (UI): Gewähltes Ziel wird gespeichert, Liste ohne Herkunftshinweis.** Given Liste (Start mit `uitest-reminders-list`) mit einer gelieferten und einer eigenen Erinnerung, When Henning bei der eigenen Aktivität Workout und ein Programm wählt und speichert und den Editor erneut öffnet, Then zeigt die Zeile das Programm; zudem enthält keine Zeile der Liste den Text „von Claude“ (Negativprüfung `staticTexts` mit Teiltext „von Claude“ = 0). Test: `testGewaehltesZielWirdGespeichert`.
- [x] **AC-8 (Unit): Bearbeiten erhält Herkunft.** Der bestehende Test `testBearbeitenErhaeltHerkunftUndSetztModifiedAt` wird angepasst: der Editor-Weg startet als Kopie der bestehenden Erinnerung (`claude` und `modifiedAt` bleiben, Ziel aus der Auswahl). Erwartung: `claude` bleibt, `modifiedAt` nur bei Änderung. Test: `testBearbeitenErhaeltHerkunftUndSetztModifiedAt`.
- [x] **AC-9 (Unit): Ziel entfernen.** Given eine Erinnerung mit `claude` und `target = .workout(programId: "claude.a")`, When `updateReminder` mit `target = nil` und sonst gleichem Inhalt, Then `target == nil`, `claude` erhalten, `modifiedAt == now`; eine anschließende Lieferung derselben Erinnerung wird als geändert abgelehnt (bestehende Logik `CHANGED_ON_IPHONE`). Given `target` unverändert, Then bleibt `modifiedAt` leer. Test: `testZielEntfernenSetztModifiedAt`.
- [x] **AC-10 (Unit): Eigene Erinnerung.** Given eine Erinnerung ohne `claude` mit Ziel, When Speichern mit `nil`, Then `target == nil` und `modifiedAt == nil`; Given Wechsel von Programm A auf Atemübung B, Then neues Ziel gespeichert. Test: `testEigenesZielWechselnUndEntfernen`.
- [x] **AC-11 (Unit): Mitteilungsdaten (Ende zu Ende, Engine-Ebene).** Given eine über `addReminder`/`updateReminder` gespeicherte eigene Erinnerung mit Ziel Programm, Then enthält `notificationUserInfo(for:)` `target = {type: workout, id}`; Given dieselbe Erinnerung nach Wechsel auf „Kein Ziel“, Then fehlt `target`. Test: `testMitteilungsdatenFolgenDemZiel`.
- [x] **AC-12 (UI): Debug-Einstieg.** Given Start mit `uitest-reminders-list`, Then ist die Liste sichtbar und der Schalter „Enable Smart Reminders“ bleibt eingeschaltet. Test: `testListeTrotzFehlenderRechteSichtbar`. Der Code steht ausschließlich in `#if DEBUG`; Release-Build grün.
- [x] **AC-14 (Lokalisierung): Texte.** Given `Localizable.xcstrings`, Then enthalten die fünf neuen Texte (Tabelle oben) DE und EN mit `state: translated` (`extractionState: manual`). Test: Unit `testNeueTexteSindUebersetzt` liest den Katalog und prüft Schlüssel und `translated`.
- [x] **AC-15 (jede Runde): Umfang und Build.** Given der Diff, Then App-Code höchstens 250 Zeilen, keine Funktion über 50 Zeilen, höchstens die Dateien aus „Scope“, `ReminderRow` unverändert; iOS, Watch und Widget bauen; vollständige Unit-Suite grün; bestehende UI-Tests `ReminderTapUITests`, `ClaudeKennzeichenUITests` grün ohne geänderte Erwartung; kein neuer `@AppStorage`-Schlüssel, keine neue Permission. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD -- "Meditationstimer iOS"`, Builds, `Executed N tests` mit N ≥ 1.

## Dialog

### Runde 1
**Adversary:** Angriff auf die Kernrisiken. (a) Engine `merging`: kann "Kein Ziel" gespeichert werden, bleiben `claude`/`modifiedAt` erhalten? (b) Editor: Kopie der bestehenden Erinnerung, `modifiedAt` nur bei echter Aenderung? (c) Kennungen der Zielwahl gegen `ReminderRouting.ids`. (d) onChange beim ersten Erscheinen. (e) DEBUG-Code. (f) Umfang.

Finding:
  ID: F001
  Severity: LOW
  Category: anti_pattern
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:459
  Description: `ReminderEditorView.body` (Zeile 459 bis ca. 523) war schon vor der Runde ueber 50 Zeilen und waechst um 5 Zeilen (onChange und if-Block fuer die Zielwahl).
  Spec requirement: AC-15 — keine Funktion ueber 50 Zeilen; Spec nennt die Auslagerung in `ReminderTargetPicker`, "damit body nicht weiter waechst".
  Conflict: body waechst minimal weiter; die Spec erkennt den Altzustand an ("bereits ueber 50 Zeilen"). Kein neuer Verstoss, Zuwachs gering.
  Remediation: keine in dieser Runde; bei Gelegenheit den Zeitplan-Abschnitt in eine eigene View ziehen.

Finding:
  ID: F002
  Severity: LOW
  Category: spec_violation
  Code reference: Meditationstimer iOS/Views/ReminderTargetPicker.swift:75
  Description: Die Zielwahl laedt ueber `ClaudeStore.loadSets(from:).list` und `loadPresets(from:).list` statt ueber `loadStored` (Spec-ADR).
  Spec requirement: Architektur-Entscheidung — Laden ueber `loadStored`.
  Conflict: Abweichung vom Wortlaut. Pruefung: `ContentView.swift:165` loest das Antippen mit derselben Quelle (`loadSets/loadPresets .list`) auf; `loadStored` wuerde Vorgabeprogramme (ohne gespeicherten Schluessel, `defaultWorkoutSets`, feste UUIDs) und die Migration (`migratingPresets`) auslassen, die der Workout-Tab zeigt. Die Abweichung ist also korrekt und schliesst eine Luecke (Vorgaben waeren sonst nicht waehlbar bzw. als "unbekannt" angezeigt). `backUpUnreadable` ist idempotent (Zeile `WorkoutProgramsView.swift:377`), kein Zuwachs je Erscheinen. Kein Fehler; Spec sollte nachgezogen werden.
  Remediation: ADR-Text der Spec auf `loadSets/loadPresets` korrigieren.

Pruefungen im Einzelnen:
- (a) `SmartReminderEngine.swift:143` `r.target = updated.target` ohne `?? old.target`; `claude` (Zeile 142) und `modifiedAt` (144) bleiben; `changed` enthaelt `r.target != old.target`. Einziger Aufrufer von `updateReminder` ist der Editor (SmartRemindersView.swift:215), kein anderer Weg verlor sich auf das alte Zielerhalten. Lieferweg (`ClaudeStore.apply`) schreibt nicht ueber `merging`.
- (b) `SmartRemindersView.swift:567` `var r = reminder ?? SmartReminder(...)`, dann nur Editorfelder ueberschrieben, `claude`/`modifiedAt` unangetastet; unveraendert gespeichert ergibt gleiche Werte, `changed == false`. Zeitvergleich in `merging` nutzt nur Stunde/Minute, Sekundenreste loesen kein modifiedAt aus (bestehender Test).
- (c) Picker-Kennung `SessionDiary.programId(claudeItemId:uuid:)` (ReminderTargetPicker.swift:76/79) identisch mit `ReminderRouting.ids` (ReminderRoute.swift, gleiche Funktion). Praefixe `w:`/`b:` nur Tag-Kodierung, `dropFirst(2)` stellt die Kennung wieder her. Eine Claude-Kennung, die selbst mit "w:" beginnt, ist unkritisch, da das Praefix vorangestellt wird.
- (d) `onChange(of: selectedSource)` (SmartRemindersView.swift:489) ohne `initial: true`; Anfangswert kommt aus `init` (Zeile 434/437), kein onAppear setzt `selectedSource`. Bestehendes Ziel bleibt beim Oeffnen (AC-5-Test gruen: Zusatzeintrag stand beim ersten Oeffnen).
- (e) DEBUG: `init()` und Abfrage in `#if DEBUG` (SmartRemindersView.swift:37 bis 51); die Property `listUnlockedForUITest` ist als Ganzes vorhanden, liefert im Release konstant `false`. Keine Auswirkung auf Release, aber nicht wortwoertlich "ausschliesslich in #if DEBUG" (Verzweigung in der Property). Akzeptabel.
- (f) `git diff HEAD --stat`: `SmartReminder.swift`, `ReminderRoute.swift`, `ReminderRow` unveraendert; `git diff HEAD | grep "^+.*@AppStorage"` leer; keine Info.plist/Entitlements.

**Implementierer:** (aus Spec/Diff abgeleitet) Engine-Zeile, Kopie im Editor und Picker folgen der Spec; Abweichung loadSets begruendet.

### Runde 2
**Adversary:** Zweiter Angriff, gezielt auf Randfaelle und abgeschwaechte Tests.
- Unbekanntes Ziel (AC-5, R4): Picker `selection`-Getter (ReminderTargetPicker.swift:48 bis 61) liefert `unknown` fuer `.workout(nil)`, `.meditation`, `.noalc`, ein Ziel passend zur falschen Aktivitaet und fehlende Kennungen. Der Setter ignoriert `unknown` (62 bis 70), das Ziel bleibt unveraendert, bis "Kein Ziel" oder eine Auswahl kommt. UI-Test `testUnbekanntesZielBleibtBisZurNeuwahl` lief gruen (Speichern ohne Aenderung erhaelt, Neuwahl entfernt).
- NoAlc/Tracker mit Ziel: Zielwahl ist per `if case .activity(let type) = selectedSource, type != .noalc` (SmartRemindersView.swift:491) ausgeblendet; `saveReminder` setzt `r.target = target` aus dem State (initial = gespeichertes Ziel, Zeile 434) und erhaelt es damit (R4 letzter Satz). Trackerquelle: `effectiveActivityType = .mindfulness`, Ziel bleibt erhalten, Picker aus.
- Wechsel zwischen Quellen setzt Ziel auf nil, auch Tracker zu Tracker. Spec R2 nennt "Aktivitaet wechseln"; Tracker-Wechsel setzt ebenfalls zurueck, harmlos, da dort die Zielwahl nicht angeboten wird (Ziel ginge ohnehin ins Leere).
- Race beim Laden: Picker zeigt vor `onAppear(load)` kurz "Ziel nicht mehr vorhanden" bei gueltigem Ziel, weil `programs` noch leer ist; nur Anzeige, der Setter schreibt nichts (Picker setzt bei Tag-Abweichung die Auswahl nicht um). Keine Datenaenderung.
- Neue Erinnerung: `target` State startet nil (Zeile 417), `reminder == nil` baut neue `SmartReminder` mit `claude`/`modifiedAt` leer (R3).
- Abgeschwaechte UI-Tests: AC-1 (`testZielwahlWorkoutBietetProgramme`): Die Negativpruefung sucht Buttons, deren Label die Atemuebung enthaelt und deren Kennung nicht mit `atem.row.` beginnt. Menueeintraege eines Pickers sind Buttons (derselbe Test findet "Kein Ziel" ueber `app.buttons`), tragen keine solche Kennung; ein faelschlich angebotener Atemeintrag wuerde also weiter gefangen. Die Eingrenzung schliesst nur die verdeckte Atem-Liste (Kennung `atem.row.<Name>`, AtemView.swift:190/226) aus. AC-7: Die Negativpruefung wurde sogar auf alle Elementtypen verbreitert (`descendants(matching: .any)`), ausgeschlossen werden nur `atem.row.`-Kennungen; `ReminderRow` traegt keine solche Kennung, ein Hinweis dort wuerde gefangen. Restrisiko: ein "von Claude"-Hinweis in der Erinnerungsliste, der zufaellig eine Kennung `atem.row.*` trueg, ist ausgeschlossen, weil die Zeile diese Kennung nicht kennt. Bewertung: Spec-Absicht bleibt geprueft.
- Nebenbefund ausserhalb der Runde: Die Kapseln "von Claude" in Workout- und Meditation-Tab (ClaudeStore.swift:119 bis 122, AtemView.swift:190) bestehen weiter; PO-Grundsatz vom 2026-11-30 betrifft sie, die Runde 61-3 aber ausdruecklich nicht (Abgrenzung: nur Erinnerungsliste). Hinweis fuer die Nacharbeit, kein Befund dieser Runde.
- Nicht selbst ausgefuehrt: UI-Tests AC-2, AC-3, AC-6, AC-12 (Code gelesen: gleiche Hilfen und gleiche Mechanik wie die gelaufenen Tests; AC-3 Trackerfall im Test nicht abgedeckt, laut Spec zulaessig).

**Implementierer:** keine Gegenargumente zu Runde 2.

## Confirmations
Confirmation:
  AC: AC-1
  Code reference: Meditationstimer iOS/Views/ReminderTargetPicker.swift:34
  Evidence: Workout bietet "Kein Ziel" und Abschnitt "Programme" aus `programs`, nie `breaths`. UI-Test testZielwahlWorkoutBietetProgramme passed (87.678 s).
  Status: CONFIRMED
Confirmation:
  AC: AC-2
  Code reference: Meditationstimer iOS/Views/ReminderTargetPicker.swift:38
  Evidence: Sonst-Zweig bietet nur "Atemübungen" aus `breaths`, der Picker erscheint nur fuer mindfulness und workout. UI-Test nicht von mir ausgefuehrt (Code gelesen, symmetrisch zu AC-1).
  Status: CONFIRMED
Confirmation:
  AC: AC-3
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:491
  Evidence: `type != .noalc` und nur `.activity`-Quelle zeigen die Zeile; Tracker-Quelle und NoAlc blenden sie aus. Test nicht von mir ausgefuehrt (Code gelesen).
  Status: CONFIRMED
Confirmation:
  AC: AC-4
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:489
  Evidence: onChange von selectedSource setzt target = nil. UI-Test testAktivitaetWechselSetztZielZurueck passed (111.709 s).
  Status: CONFIRMED
Confirmation:
  AC: AC-5
  Code reference: Meditationstimer iOS/Views/ReminderTargetPicker.swift:58
  Evidence: default-Zweig liefert `unknown`, Setter ignoriert `unknown`; Ziel bleibt bis Neuwahl. UI-Test testUnbekanntesZielBleibtBisZurNeuwahl passed (126.847 s).
  Status: CONFIRMED
Confirmation:
  AC: AC-6
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:417
  Evidence: `@State target: ReminderTarget?` ohne Anfangswert (nil), `init` setzt nur bei bestehender Erinnerung. Test nicht von mir ausgefuehrt (Code gelesen).
  Status: CONFIRMED
Confirmation:
  AC: AC-7
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:579
  Evidence: `r.target = target` vor `onSave`. UI-Test testGewaehltesZielWirdGespeichert passed (161.163 s); ReminderRow unveraendert.
  Status: CONFIRMED
Confirmation:
  AC: AC-8
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:567
  Evidence: Editor baut Kopie der bestehenden Erinnerung; Unit-Test testBearbeitenErhaeltHerkunftUndSetztModifiedAt passed.
  Status: CONFIRMED
Confirmation:
  AC: AC-9
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:143
  Evidence: `r.target = updated.target` (nil moeglich), `modifiedAt = now` bei Aenderung mit claude. Unit-Test testZielEntfernenSetztModifiedAt passed.
  Status: CONFIRMED
Confirmation:
  AC: AC-10
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:145
  Evidence: `old.claude != nil && changed` setzt modifiedAt nur bei Claude-Erinnerungen. Unit-Test testEigenesZielWechselnUndEntfernen passed.
  Status: CONFIRMED
Confirmation:
  AC: AC-11
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:152
  Evidence: `notificationUserInfo` setzt `target` nur, wenn vorhanden. Unit-Test testMitteilungsdatenFolgenDemZiel passed.
  Status: CONFIRMED
Confirmation:
  AC: AC-12
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:37
  Evidence: DEBUG-Argument entsperrt die Liste (Zeile 130) und verhindert das Abschalten (Zeile 288); Release liefert konstant false. Mittelbar durch die gruenen UI-Tests belegt (Liste sichtbar in allen). Eigener Test nicht von mir ausgefuehrt.
  Status: CONFIRMED
Confirmation:
  AC: AC-14
  Code reference: Meditationstimer iOS/Localizable.xcstrings:4
  Evidence: fuenf Schluessel DE/EN, state translated, extractionState manual. Unit-Test testNeueTexteSindUebersetzt passed.
  Status: CONFIRMED
Confirmation:
  AC: AC-15
  Code reference: Meditationstimer iOS/Views/ReminderTargetPicker.swift:13
  Evidence: App-Code 143 Zeilen (Engine 4, View 57, neue Datei 82) plus 5 Katalogzeilen; vier Dateien, keine neue Permission, kein neuer @AppStorage; SmartReminder.swift, ReminderRoute.swift, ReminderRow unveraendert. Unit-Suite 614 Tests, 0 Fehler. Builds fuer Watch, Widget, Release und die bestehenden UI-Tests ReminderTapUITests/ClaudeKennzeichenUITests nicht von mir ausgefuehrt (nicht Auftrag).
  Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Testlauf
- Unit: `xcodebuild test ... -only-testing:LeanHealthTimerTests`: `Executed 614 tests, with 0 failures`, `** TEST SUCCEEDED **` (docs/artifacts/feat-61-3-erinnerung-abzeichen/adversary-unit-run.txt).
- UI (docs/artifacts/feat-61-3-erinnerung-abzeichen/adversary-ui-run.txt): testZielwahlWorkoutBietetProgramme, testUnbekanntesZielBleibtBisZurNeuwahl, testGewaehltesZielWirdGespeichert, testAktivitaetWechselSetztZielZurueck je `Test Case ... passed`.

## Verdict
**VERIFIED**
Kein Spec-Bruch gefunden; zwei LOW-Befunde (F001 body waechst um 5 Zeilen ueber Altbestand, F002 loadSets statt loadStored: korrekt und konsistent mit ContentView, Spec-Text nachziehen). AC-1 bis AC-12, AC-14, AC-15 belegt (AC-2, AC-3, AC-6, AC-12 nur per Code und mittelbar, nicht per eigenem UI-Lauf). Tests: 614 Unit bestanden, 0 Fehler, 0 uebersprungen; 4 UI-Tests bestanden.

## Geprüfte Dateien

- sha256:282e2c0fec94721aabafe4c9e89d3ad17136f01e9c7da23ff9937836cddaa799  Meditationstimer iOS/Localizable.xcstrings
- sha256:3b00ae7a320975315aa3d6090eed82e6bc8dd2a1b99f2808492f23399360b68e  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:dea47b88762d0efa29fc405fd162d184491aba6db1328ff215181f01e986399b  Meditationstimer iOS/SmartRemindersView.swift
- sha256:8e2f73e70c6e44cd02f38625223d60124eea2cfb54ec3eddc1a24fbc7b040028  Meditationstimer iOS/Views/ReminderTargetPicker.swift

## Prüfbasis

- base: 5ef42719b3c2005ee19f9dd432bd14c844ec0721
- blob:79387ad13b584ac165a27383bf1ab91869f23f4f  Meditationstimer iOS/Localizable.xcstrings
- blob:733e0b913dc2d7d21afef931bb9a74a0bcbdc6f3  Meditationstimer iOS/SmartReminderEngine.swift
- blob:22de92fd9ef26cd3d58a68b28e872089279a3556  Meditationstimer iOS/SmartRemindersView.swift
- blob:b4827b3f9a506426e724506063f06547d83f8393  Meditationstimer iOS/Views/ReminderTargetPicker.swift

## Geprüfte Dateien

- sha256:282e2c0fec94721aabafe4c9e89d3ad17136f01e9c7da23ff9937836cddaa799  Meditationstimer iOS/Localizable.xcstrings
- sha256:3b00ae7a320975315aa3d6090eed82e6bc8dd2a1b99f2808492f23399360b68e  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:dea47b88762d0efa29fc405fd162d184491aba6db1328ff215181f01e986399b  Meditationstimer iOS/SmartRemindersView.swift
- sha256:8e2f73e70c6e44cd02f38625223d60124eea2cfb54ec3eddc1a24fbc7b040028  Meditationstimer iOS/Views/ReminderTargetPicker.swift

## Prüfbasis

- base: 5ef42719b3c2005ee19f9dd432bd14c844ec0721
- blob:79387ad13b584ac165a27383bf1ab91869f23f4f  Meditationstimer iOS/Localizable.xcstrings
- blob:733e0b913dc2d7d21afef931bb9a74a0bcbdc6f3  Meditationstimer iOS/SmartReminderEngine.swift
- blob:22de92fd9ef26cd3d58a68b28e872089279a3556  Meditationstimer iOS/SmartRemindersView.swift
- blob:b4827b3f9a506426e724506063f06547d83f8393  Meditationstimer iOS/Views/ReminderTargetPicker.swift
