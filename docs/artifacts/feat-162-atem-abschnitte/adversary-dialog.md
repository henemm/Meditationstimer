# Adversary Dialog — feat-162-atem-abschnitte
Spec: DOCS/specs/features/feature-162-atem-abschnitte.md
Datum: 2026-12-02 12:32

## Checkliste
- [x] Input: ein Preset (eingebaut, gespeichert, altes JSON, im Editor bearbeitet) mit oder ohne `sections`.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:96 (resolved: sections nicht leer, sonst flache Felder)
- [x] Output: Ablauf, Gesamtdauer und Anzeige wie oben; bestehende Vorgaben identisch zu heute.
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:49 (Bruecke iteriert resolved)
- [x] Side effects: Beim Sichern im Editor werden `sections` und die flachen Felder gesetzt (siehe Modell); `modifiedAt` wie heute. Kein neuer Speicher-Schlüssel, keine Berechtigung, kein Audio. `Preset`-Gleichheit umfasst jetzt `sections` (Vergleiche in `ClaudeStore` und `MeditationTab` bleiben gültig). Eine Claude-Aktualisierung ersetzt ein Preset ganz (`sections = nil`); der Überschreibschutz über `modifiedAt` schützt von Henning bearbeitete Übungen wie bisher.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:103 (withSections spiegelt, sections nil bei einem Abschnitt); MeditationTab.swift:193 savingEdit vergleicht ganze Presets
- [x] **AC-1 (Alt-JSON):** Given JSON eines Presets ohne `sections`, When es dekodiert wird, Then ist `sections == nil` und alle Felder sind unverändert; die Liste der Standardvorgaben bleibt lesbar (kein Rückfall auf die Standardliste).
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:75 (sections optional, Standard nil); Test testAC1_AltJsonOhneSectionsIstNil passed (test-run-output.txt)
- [x] **AC-2 (Rundreise):** Given ein Preset mit drei Abschnitten, When es kodiert und dekodiert wird, Then ist das Ergebnis gleich.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:123 (BreathSection Codable, Hashable); testAC2_RundreiseMitDreiAbschnitten passed
- [x] **AC-3 (Gesamtdauer):** Given Abschnitte, Then ist `totalSeconds` die Summe `(Zyklus * max(1, Runden))` über alle Abschnitte; Runden 0 zählt als 1; für `sections == nil` ist der Wert gleich dem heutigen.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:100 und Meditationstimer iOS/Tabs/AtemView.swift:134 (max(1, rounds), Summe ueber resolved)
- [x] **AC-4 (Brücke N Abschnitte):** Given ein Preset mit N Abschnitten, When `FlowSpec(preset)` gebildet wird, Then hat der Ablauf N `FlowSection` in Reihenfolge mit den richtigen Schritten (Halten 0 ausgelassen) und Runden.
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:50 (ein FlowSection je Element, Halten 0 ausgelassen)
- [x] **AC-5 (Golden Ein-Abschnitt):** Die 6 Golden-Tests aus #161 (`FlowSpecBridgeTests`) laufen unverändert und grün.
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:49 (6 Golden-Tests AC1_* in FlowSpecBridgeTests passed)
- [x] **AC-6 (Abspielreihenfolge):** Given ein Mehr-Abschnitt-Preset, Then liefert der Cursor die Folge Schritt → Runde → Abschnitt → fertig mit genau den erwarteten Schritten, Rundenzählern und Abschnittsnummern; Halten 0 wird übersprungen; `rounds` 0 wird als 1 gespielt; das letzte `holdOut` der letzten Runde wird gespielt. Für Ein-Abschnitt-Vorgaben ist die Schrittfolge gleich der heutigen.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:48 (next: Schritt, Runde mit max(1, rounds), Abschnitt, nil) und Meditationstimer iOS/Tabs/AtemView.swift:717 (advance; onPhaseChanged nur nicht-fertig). Vergleich mit alter Logik: identisch, auch rounds 0 (alt repIndex 1 >= 0 endet nach Runde 1), letztes holdOut gespielt, holdIn 0 uebersprungen
- [x] **AC-7 (Spiegelung beim Sichern):** Given Editor-Ergebnis mit zwei oder mehr Abschnitten, Then entsprechen `inhale`, `holdIn`, `exhale`, `holdOut`, `repetitions` den Werten des ersten Abschnitts. Given genau ein Abschnitt, Then ist `sections == nil`.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:103 und Meditationstimer iOS/Tabs/AtemView.swift:910 (Sichern ueber withSections)
- [x] **AC-8 (Musterformat):** Given Abschnitt 4-7-8-0, Then lautet die Anzeige „4-7-8“; Given 4-4-4-4 „4-4-4-4“; Given 4-0-6-0 „4-0-6“.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:131 (patternString)
- [x] **AC-9 (Editor ein Muster):** Der Editor eines Presets ohne Abschnitte sieht aus wie heute und zeigt zusätzlich „＋ Abschnitt hinzufügen“ (`atem.editor.addSection`); weder Überschrift „Abschnitte“ noch Abschnittszeilen.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:872 (sections.count < 2 zeigt flache Raeder plus addSectionButton)
- [x] **AC-10 (Editor Abschnitte):** Antippen von `addSection` erzeugt Abschnitt 2 mit Muster und Runden von Abschnitt 1; ab dann Überschrift „Abschnitte“ und Zeilen `atem.editor.section.1` und `.2` mit „<Muster> · <r> Runden“; Antippen klappt auf und zeigt Räder und „Abschnitt entfernen“; höchstens 5 Abschnitte, bei 5 ist `addSection` nicht mehr vorhanden; Entfernen bis auf einen ⇒ Editor wie in AC-9. „Gesamtdauer“ summiert alle Abschnitte.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:938 (Grenze 5, Button entfaellt) und Meditationstimer iOS/Tabs/AtemView.swift:975 (Zeilen-IDs); UI-Tests AC10 passed (test-green-ui-output.txt)
- [x] **AC-11 (Anzeige in der Sitzung):** Bei zwei oder mehr Abschnitten zeigt `atem.session.sectionLabel` „Abschnitt n von m · Muster“ und wechselt beim Übergang zu Abschnitt 2; `atem.session.roundLabel` zeigt „Runde x / y“ des laufenden Abschnitts. Bei einem Abschnitt gibt es kein `sectionLabel`.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:635 (sectionLabel nur bei spec.sections.count > 1) und Meditationstimer iOS/Tabs/AtemView.swift:668 (roundLabel je laufendem Abschnitt)
- [x] **AC-12 (Live Activity und Dauer):** Ende der Live Activity und äußerer Ring nutzen `preset.totalSeconds` (Summe); Phasenzählung 1 bis 4 unverändert.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:138 (liveActivityEndDate), benutzt in Meditationstimer iOS/Tabs/AtemView.swift:472, Meditationstimer iOS/Tabs/AtemView.swift:507, Meditationstimer iOS/Tabs/AtemView.swift:807; sessionTotal Meditationstimer iOS/Tabs/AtemView.swift:503; grep: kein Leser von cycleSeconds oder flachen Feldern fuer die Dauer
- [x] **AC-13 (Regression):** Alle bestehenden Unit-Tests grün (u. a. `FlowSpecBridgeTests`, `ClaudeStoreTests`, `StableDefaultIdsTests`); `test_breathingExercise_backgroundForeground_sessionStillRunning` bleibt grün.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:717 (advance auf Cursor umgestellt, Ein-Abschnitt gleich alt). Unit-Suite 747 Tests, 0 failures (test-run-output.txt); UI-Regression: Test Case '-[LeanHealthTimerUITests.BackgroundMeditationUITests test_breathingExercise_backgroundForeground_sessionStillRunning]' passed, TEST SUCCEEDED (test-green-regression-output.txt, Datei 12:34:57, AtemView.swift zuletzt 12:09:56)
- [x] **AC-14 (Umfang und Aufräumen):** Produktiv-Diff höchstens 250 Zeilen App-Code (Löschungen zählen nicht); `SessionCard.advance` ist entfernt, nichts Unbenutztes bleibt zurück.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:717 (SessionCard.advance, setPhase, duration(for:), cycleSeconds entfernt, kein Rest per grep). Diff +204/-113 und +11/-8; nicht-leere Zusatzzeilen 181 <= 250

## Dialog

### Runde 1
**Adversary:** Angriff auf AC-6: Cursor gegen alte advance-Logik (git show ac3b5e5). Szenarien: holdIn 0, holdOut 0, rounds 0, letzte Runde mit holdOut, Abschnittswechsel, Ende ohne onPhaseChanged.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:48 (next klemmt rounds auf mindestens 1, wie altes repIndex >= repetitions)
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:717 (advance: bei nil nur finished, wie alt phase == oldPhase)
Ergebnis: kein Abweichung gefunden. Angriff auf AC-12: grep nach cycleSeconds, repIndex, duration(for: im iOS-Code ohne Treffer ausser WorkoutTab (eigener Zustand).
**Implementierer:** (nicht erreichbar, Befund liegt nicht vor)

### Runde 2
**Adversary:** Angriff auf Seiteneffekte und Editor: Spiegelung, sections == nil bei einem Abschnitt, savingEdit-Vergleich, Entfernen waehrend aufgeklappt, Plural, Watch/Widget.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:103 (withSections: erster Abschnitt gespiegelt, nil bei Einzelabschnitt; ohne Aenderung bleibt Preset gleich, modifiedAt unveraendert)
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:938 (Abschnitt-Grenze 5; Entfernen setzt expanded = nil, value() ist indexsicher)
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:50 (Bruecke fuer sections nil byte-gleich)
Ergebnis: Katalog gueltiges JSON, Positionsargumente %1$d..%3$@ in DE und EN gleich, Plural one/other fuer Runde/Runden; Schluessel im Code identisch (Section %d of %d · %@, %@ · %d rounds, Sections, Section %d, ＋ Add Section, Remove Section). Watch/Widget verwenden AtemView.Preset nicht (grep). Nur kosmetisch: pickerRow setzt fuer flache Raeder accessibilityIdentifier(""), ohne Folgen.
**Implementierer:** (nicht erreichbar, kein Gegenbefund)
Nachtrag: AC-13 UI-Regression selbst geprueft (Datei 12:34:57 nach letzter Quelländerung 12:09:56), Test Case passed, TEST SUCCEEDED.

### Runde 2
**Adversary:**
**Implementierer:**

## Herkunft der Vorbedingungen

entfällt: kein default_lang konfiguriert

## Verdict

**VERIFIED**

Alle 17 Checklistenpunkte bewiesen, keine Befunde; AC-13 durch test-green-regression-output.txt belegt.

## Geprüfte Dateien

- sha256:a4fa5e204db313f934608bbf6749228351fa086088c52a1cfd6fd36499358f84  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:ca37fb9de4f0548cdf5a19fe866227e3d801aad4ff22a049cdbcc706488d8529  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: ac3b5e5979ef0cecc04de7677d9c4842e46eeaf2
- blob:1ec744001a2ba70e1f08ca17a251cd823c8c82ee  Meditationstimer iOS/Models/FlowSpec.swift
- blob:fdf0990a7118ad971274561e0e95bd763ff006cf  Meditationstimer iOS/Tabs/AtemView.swift
- fp:951402f59043a48827a1cdbf075bf4a9c74c3a35963790d4947cf8d186a00791  Meditationstimer iOS/Models/FlowSpec.swift
- fp:50e417f72460b5de991386187c6357c4a1a0d1bcc3599465bcb5dbccc0a1fd07  Meditationstimer iOS/Tabs/AtemView.swift
