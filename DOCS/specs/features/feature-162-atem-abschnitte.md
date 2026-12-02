---
entity_id: feature-162-atem-abschnitte
type: feature
created: 2026-12-02
updated: 2026-12-02
status: draft
workflow: feat-162-atem-abschnitte
issue: 162
parent: epic-160-inhaltsmodell-umbau
---

# G2 Atem: Muster wechselt je Abschnitt (#162)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Eine Atemübung kann aus mehreren Abschnitten bestehen (z. B. erst Box-Atmung, dann 4-7-8), je Abschnitt mit eigenem Muster und eigenen Runden. Der Atem-Abspieler spielt dazu erstmals den Ablauf aus dem Modell von #161 (`FlowSpec`) ab. Eigene Vorgaben bekommen im Editor eine Abschnittsliste; bestehende Vorgaben laufen unverändert. Sichtbar für Henning: Editor-Abschnitte und die Zeile „Abschnitt n von m · Muster“ während der Übung.

## Source

- Kontext und Analyse (maßgeblich): `DOCS/context/feat-162-atem-abschnitte.md` (Variante A gewählt)
- Entscheidung: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (neue Felder optional, Leser-Brücke, Golden-Tests)
- Vorgänger: `DOCS/specs/features/feature-161-ablauf-modell.md` (Modell, Brücke, Golden-Werte)
- Freigegebener Entwurf (PO 2026-12-02, Kommentar an Issue #162): Seite https://claude.ai/artifact/7ngKwiz6nA4ch6mcNsoMJw, Repo `DOCS/artifacts/feat-162-atem-abschnitte/entwurf.html`. Gewählt: „Abschnitte zum Aufklappen“. Verworfen: alle Abschnitte offen untereinander; eigene Unterseite je Abschnitt.

## Affected Files

- `Meditationstimer iOS/Tabs/AtemView.swift` (MODIFY: `BreathSection`, `Preset`, `PhaseProgressView`, `EditorView`; toter `SessionCard.advance` entfällt)
- `Meditationstimer iOS/Models/FlowSpec.swift` (MODIFY: Brücke iteriert alle Abschnitte)
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY: neue Texte DE/EN)
- `LeanHealthTimerTests/FlowSpecBridgeTests.swift` (MODIFY: Testcode)
- `LeanHealthTimerTests/BreathSectionsTests.swift` (neu, Testcode)
- `LeanHealthTimerUITests/AtemSectionsUITests.swift` (neu, Testcode)

Nicht berührt: Watch, Widget, Shortcuts/AppIntents, Erinnerungen, SessionDiary, `Contracts/`, `server/`, `ClaudeApply`, `ClaudeDelivery`, `TranscriptBuilder`, `ClaudeStore`.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| #161 Ablauf-Modell (`FlowSpec`, Leser-Brücke, Golden-Tests) | Voraussetzung | gemergt (PR #189) |
| Epic #160 Inhaltsmodell-Umbau | übergeordnet | offen, G2 |
| #163 G3 Halten bis Tippen | baut auf diesem Abspieler auf | offen |
| #169 G9 Sperrbildschirm mehrstufig | Live Activity bleibt hier wie heute | offen |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0001 (`DOCS/adr/0001-inhaltsmodell-grundformen.md`) — Grundform „Ablauf“; Regel „neue Felder in gespeicherten Codables optional, Bestand über die Leser-Brücke unverändert, je Vorgabe ein Golden-Test“. Keine neue ADR nötig: Variante A setzt ADR-0001 um, ohne sie zu ändern.

## Scope

- App-Code: höchstens 250 Zeilen (Schätzung 165 bis 215), 3 App-Dateien (die Stringkatalog-Einträge zählen nicht als Logik). Jede Funktion unter 50 Zeilen.
- Löschen von totem Code (`SessionCard.advance` samt nur davon genutzter Hilfen) zählt nicht zum Budget.
- Schnitt-Reserve, falls nach dem Abspieler über 200 Zeilen: **G2a** (Modell, Brücke, Abspieler, Anzeige, ca. 90 Zeilen) und **G2b** (Editor, ca. 75 Zeilen). Die Zeilengrenze wird nie angehoben.

## Modell

- `BreathSection` (neu, in `AtemView.swift`): `inhale`, `holdIn`, `exhale`, `holdOut`, `rounds` (alle `Int`); `Codable`, `Hashable`.
- `Preset` bekommt `var sections: [BreathSection]?` (optional, Standard `nil`, `init`-Parameter mit Standardwert). Das synthetisierte Codable nutzt `decodeIfPresent`: altes JSON ergibt `sections == nil`, kein Datenverlust, kein neuer Speicher-Schlüssel.
- `Preset.resolved: [BreathSection]` = `sections` (nicht leer) sonst ein Abschnitt aus den flachen Feldern (`rounds = repetitions`).
- `Preset.totalSeconds` = Summe über `resolved` von `(inhale + holdIn + exhale + holdOut) * max(1, rounds)`. Für `sections == nil` identisch zu heute.
- Ein Abschnitt ⇒ `sections = nil` (flach wie heute). Ab zwei Abschnitten: `sections` gesetzt, die flachen Felder spiegeln beim Sichern den **ersten** Abschnitt (nur der Editor schreibt sie). Damit bleiben Liste, Info-Blatt, Claude-Abschrift (`TranscriptBuilder`) und `applyBreath` unverändert lauffähig; Claude sieht bis G19/G20 nur Abschnitt 1.
- Musterformat je Abschnitt: `inhale-holdIn-exhale-holdOut`, ein abschließendes `holdOut` von 0 entfällt („4-7-8“ statt „4-7-8-0“). Die bestehende `rhythmString` bleibt für die Liste unverändert.

## Leser-Brücke und Abspieler

- `FlowSpec(AtemView.Preset)`: ein `FlowSection` je Element von `resolved`, Schritte wie in #161 (Halten bei 0 entfällt, Ein- und Ausatmen immer), `rounds` = `rounds` des Abschnitts. Für `sections == nil` byte-gleich zu heute; die 6 Golden-Tests aus #161 bleiben unverändert grün.
- `PhaseProgressView` spielt `FlowSpec(preset)` ab. Cursor (Abschnitt, Runde, Schritt): nächster Schritt, sonst nächste Runde (`rounds` auf mindestens 1 geklemmt, F001 aus #161), sonst nächster Abschnitt (Runde 1, erster Schritt), sonst fertig.
- Ein Halten von 0 s wird übersprungen. Das letzte Halten (`holdOut`) der letzten Runde jedes Abschnitts, auch des letzten, wird gespielt (die Schlusspause-Auslassung F002 gilt nur für Workout-`rest`).
- Klang je Schritt über `StepCue` und Klangthema wie heute; `onPhaseChanged` nach jedem Schrittwechsel (für alle heutigen Vorgaben gleichwertig zum bisherigen `phase != oldPhase`).
- Äußerer Ring, `sessionTotal`, Live-Activity-`endDate` über `preset.totalSeconds` (Summe aller Abschnitte). Live Activity bleibt wie heute: Phase 1 bis 4, Ende = Gesamtdauer (mehrstufig ist G9).
- Der tote `SessionCard.advance` entfällt, ebenso Hilfen, die danach unbenutzt sind.

## Freigegebene Oberfläche (wörtlich, PO 2026-12-02)

**Editor, ein Abschnitt (wie heute):** Rhythmus-Räder und Runden wie bisher, darunter eine Zeile „＋ Abschnitt hinzufügen“ (EN „＋ Add Section“).

**Editor, ab zwei Abschnitten:**
- Überschrift „Abschnitte“ (EN „Sections“).
- Je Abschnitt eine Zeile: links „Abschnitt n“ (EN „Section n“), rechts „<Muster> · <r> Runden“ (EN „4-7-8 · 4 rounds“).
- Antippen klappt den Abschnitt auf: Räder Einatmen, Halten (ein), Ausatmen, Halten (aus), Runden, dazu der rote Knopf „Abschnitt entfernen“ (EN „Remove Section“).
- Am Ende „＋ Abschnitt hinzufügen“.
- Ein neuer Abschnitt übernimmt das Muster (und die Runden) des letzten. Höchstens 5 Abschnitte; bei 5 entfällt die Zeile „＋ Abschnitt hinzufügen“.
- Entfernen bis auf einen Abschnitt ⇒ Editor wie heute (ein Muster).
- „Gesamtdauer“ summiert alle Abschnitte.

**Während der Übung:** Über den Ringen steht „Abschnitt n von m · <Muster>“ (EN „Section n of m · <pattern>“), nur bei zwei oder mehr Abschnitten; darunter wie heute „Runde x / y“, bezogen auf den laufenden Abschnitt (y = Runden dieses Abschnitts). Bei einem Abschnitt ändert sich die Anzeige nicht.

Neue Texte in `Localizable.xcstrings` (DE und EN, `extractionState: manual`, `state: translated`, sonst erscheinen sie im Debug-Build in Großbuchstaben): „Abschnitte“, „Abschnitt %d“, „%@ · %d Runden“ (Plural-Variante für 1 Runde), „＋ Abschnitt hinzufügen“, „Abschnitt entfernen“, „Abschnitt %d von %d · %@“.

## Accessibility-Kennungen

| Element | Kennung |
|---|---|
| Zeile „＋ Abschnitt hinzufügen“ | `atem.editor.addSection` |
| Überschrift „Abschnitte“ | `atem.editor.sections.header` |
| Abschnittszeile n (1-basiert) | `atem.editor.section.<n>` |
| Knopf „Abschnitt entfernen“ in Abschnitt n | `atem.editor.section.<n>.remove` |
| Räder in Abschnitt n | `atem.editor.section.<n>.inhale`, `.holdIn`, `.exhale`, `.holdOut`, `.rounds` |
| Gesamtdauer im Editor | `atem.editor.totalDuration` |
| Text „Abschnitt n von m · Muster“ in der Sitzung | `atem.session.sectionLabel` |
| Text „Runde x / y“ in der Sitzung | `atem.session.roundLabel` |

Bei einem Abschnitt gibt es weder `atem.editor.section.1` noch `atem.editor.sections.header` noch `atem.session.sectionLabel`; die heutigen Räder behalten ihre bisherigen Kennungen (soweit vorhanden).

## Expected Behavior

- Input: ein Preset (eingebaut, gespeichert, altes JSON, im Editor bearbeitet) mit oder ohne `sections`.
- Output: Ablauf, Gesamtdauer und Anzeige wie oben; bestehende Vorgaben identisch zu heute.
- Side effects: Beim Sichern im Editor werden `sections` und die flachen Felder gesetzt (siehe Modell); `modifiedAt` wie heute. Kein neuer Speicher-Schlüssel, keine Berechtigung, kein Audio. `Preset`-Gleichheit umfasst jetzt `sections` (Vergleiche in `ClaudeStore` und `MeditationTab` bleiben gültig). Eine Claude-Aktualisierung ersetzt ein Preset ganz (`sections = nil`); der Überschreibschutz über `modifiedAt` schützt von Henning bearbeitete Übungen wie bisher.

## Nicht enthalten

Halten bis Tippen (G3, #163), atmender Kreis (G4, #164), Lieferformat v2, `Contracts/`, `server/` (G19/G20), mehrstufige Live Activity (G9). Die Claude-Abschrift bleibt flach (Claude sieht Abschnitt 1).

## Acceptance Criteria

- **AC-1 (Alt-JSON):** Given JSON eines Presets ohne `sections`, When es dekodiert wird, Then ist `sections == nil` und alle Felder sind unverändert; die Liste der Standardvorgaben bleibt lesbar (kein Rückfall auf die Standardliste).
- **AC-2 (Rundreise):** Given ein Preset mit drei Abschnitten, When es kodiert und dekodiert wird, Then ist das Ergebnis gleich.
- **AC-3 (Gesamtdauer):** Given Abschnitte, Then ist `totalSeconds` die Summe `(Zyklus * max(1, Runden))` über alle Abschnitte; Runden 0 zählt als 1; für `sections == nil` ist der Wert gleich dem heutigen.
- **AC-4 (Brücke N Abschnitte):** Given ein Preset mit N Abschnitten, When `FlowSpec(preset)` gebildet wird, Then hat der Ablauf N `FlowSection` in Reihenfolge mit den richtigen Schritten (Halten 0 ausgelassen) und Runden.
- **AC-5 (Golden Ein-Abschnitt):** Die 6 Golden-Tests aus #161 (`FlowSpecBridgeTests`) laufen unverändert und grün.
- **AC-6 (Abspielreihenfolge):** Given ein Mehr-Abschnitt-Preset, Then liefert der Cursor die Folge Schritt → Runde → Abschnitt → fertig mit genau den erwarteten Schritten, Rundenzählern und Abschnittsnummern; Halten 0 wird übersprungen; `rounds` 0 wird als 1 gespielt; das letzte `holdOut` der letzten Runde wird gespielt. Für Ein-Abschnitt-Vorgaben ist die Schrittfolge gleich der heutigen.
- **AC-7 (Spiegelung beim Sichern):** Given Editor-Ergebnis mit zwei oder mehr Abschnitten, Then entsprechen `inhale`, `holdIn`, `exhale`, `holdOut`, `repetitions` den Werten des ersten Abschnitts. Given genau ein Abschnitt, Then ist `sections == nil`.
- **AC-8 (Musterformat):** Given Abschnitt 4-7-8-0, Then lautet die Anzeige „4-7-8“; Given 4-4-4-4 „4-4-4-4“; Given 4-0-6-0 „4-0-6“.
- **AC-9 (Editor ein Muster):** Der Editor eines Presets ohne Abschnitte sieht aus wie heute und zeigt zusätzlich „＋ Abschnitt hinzufügen“ (`atem.editor.addSection`); weder Überschrift „Abschnitte“ noch Abschnittszeilen.
- **AC-10 (Editor Abschnitte):** Antippen von `addSection` erzeugt Abschnitt 2 mit Muster und Runden von Abschnitt 1; ab dann Überschrift „Abschnitte“ und Zeilen `atem.editor.section.1` und `.2` mit „<Muster> · <r> Runden“; Antippen klappt auf und zeigt Räder und „Abschnitt entfernen“; höchstens 5 Abschnitte, bei 5 ist `addSection` nicht mehr vorhanden; Entfernen bis auf einen ⇒ Editor wie in AC-9. „Gesamtdauer“ summiert alle Abschnitte.
- **AC-11 (Anzeige in der Sitzung):** Bei zwei oder mehr Abschnitten zeigt `atem.session.sectionLabel` „Abschnitt n von m · Muster“ und wechselt beim Übergang zu Abschnitt 2; `atem.session.roundLabel` zeigt „Runde x / y“ des laufenden Abschnitts. Bei einem Abschnitt gibt es kein `sectionLabel`.
- **AC-12 (Live Activity und Dauer):** Ende der Live Activity und äußerer Ring nutzen `preset.totalSeconds` (Summe); Phasenzählung 1 bis 4 unverändert.
- **AC-13 (Regression):** Alle bestehenden Unit-Tests grün (u. a. `FlowSpecBridgeTests`, `ClaudeStoreTests`, `StableDefaultIdsTests`); `test_breathingExercise_backgroundForeground_sessionStillRunning` bleibt grün.
- **AC-14 (Umfang und Aufräumen):** Produktiv-Diff höchstens 250 Zeilen App-Code (Löschungen zählen nicht); `SessionCard.advance` ist entfernt, nichts Unbenutztes bleibt zurück.

## Test Plan

Unit-Tests in `LeanHealthTimerTests/BreathSectionsTests.swift` (neu) und `LeanHealthTimerTests/FlowSpecBridgeTests.swift` (erweitert), XCTest, `@testable import Lean_Health_Timer`, deutsche `testXyz`-Namen. Die Abspielreihenfolge liegt als reine, testbare Cursor-Funktion vor (kein Timer nötig).

- [ ] Unit Test AC-1: Alt-JSON Preset ohne `sections` ⇒ `sections == nil`
- [ ] Unit Test AC-2: Rundreise mit drei Abschnitten
- [ ] Unit Test AC-3: `totalSeconds` Summe, Runden 0 ⇒ 1, Ein-Abschnitt gleich heute
- [ ] Unit Test AC-4: Brücke mit N Abschnitten
- [ ] Unit Test AC-5: bestehende 6 Golden-Tests unverändert grün
- [ ] Unit Test AC-6: Cursor-Reihenfolge Mehr-Abschnitt, 0-s-Halten, `rounds` 0, letztes `holdOut`; Ein-Abschnitt gleich heute
- [ ] Unit Test AC-7: Spiegelung erster Abschnitt, Ein-Abschnitt ⇒ nil
- [ ] Unit Test AC-8: Musterformat ohne End-0
- [ ] UI Test AC-9, AC-10, AC-11 (`LeanHealthTimerUITests/AtemSectionsUITests.swift`, Start mit `enable-testing`): neue Atem-Vorgabe über die Plus-Karte im Atem-Bereich anlegen (Name, Muster 1-0-1-0, 1 Runde); `atem.editor.addSection` tippen ⇒ Abschnitt 2 erscheint, Überschrift „Abschnitte“, Zeilenwerte stimmen; Sichern; Sitzung starten ⇒ `atem.session.sectionLabel` beginnt mit „Abschnitt 1 von 2“ und wechselt nach wenigen Sekunden zu „Abschnitt 2 von 2“. Zusätzlich: Abschnitt entfernen bis auf einen ⇒ Editor wie in AC-9; fünf Abschnitte ⇒ `addSection` verschwindet. Aufruf nur über `./Scripts/run-uitests.sh AtemSectionsUITests/<testMethode>`; gültig nur mit `Executed N tests`, N ≥ 1. Sekundenwerte so kurz, dass jeder Test unter einer Minute bleibt.
- [ ] Test AC-12 (zwei Teile): (a) Unit: für ein Mehr-Abschnitt-Preset liefert `totalSeconds` die Summe, und die Hilfe für das Live-Activity-Ende (`start + preset.totalSeconds`, als reine Funktion herausgezogen und von `requestStart`, `update` und `forceStart` benutzt) ergibt genau diesen Zeitpunkt; (b) UI (in `AtemSectionsUITests`): Sitzung mit zwei Abschnitten läuft nach dem Wechsel zu „Abschnitt 2 von 2“ weiter und endet erst danach, also nicht nach der Dauer von Abschnitt 1. Der Adversary prüft zusätzlich, dass kein Verwender mehr die flachen Felder für die Dauer liest.
- [ ] UI-Regression AC-13: `BackgroundMeditationUITests/test_breathingExercise_backgroundForeground_sessionStillRunning`
- [ ] Vollständige Unit-Suite grün

Zusätzlich nach der Umsetzung der übliche Durchlauf im Simulator als Nutzer: Box Breathing unverändert starten (kein Abschnittstext); eigene Übung mit zwei Abschnitten anlegen, sichern, starten, Wechsel beobachten (Screenshots).

## Alternativen

- (B) `sections: [FlowSection]?` mit generischen Schritten: verworfen, würde das Format vor G19/G20 festlegen und der Editor müsste verlustbehaftet abbilden.
- (C) flache Felder durch Abschnitte ersetzen: verworfen, verletzt die ADR-Regel „neue Felder optional“, Risiko unlesbarer Altdaten.
- Editor als eigene Unterseite je Abschnitt oder alle Abschnitte offen untereinander: im Entwurf gezeigt, vom PO verworfen. Keine bestehende ADR wird gekippt; ADR 0001 wird umgesetzt.

## Risiken

- Der zentrale Atem-Abspieler wird ersetzt (Risiko mittel). Gegenmaßnahmen: Golden-Tests der Brücke, Cursor-Test gegen die heutige Schrittfolge, Regressions-UI-Test, Durchlauf im Simulator.
- Datenverlust ausgeschlossen, solange `sections` optional bleibt (AC-1).
- Keine offenen PO-Fragen.

## Definition of Done

- [ ] AC-1 bis AC-14 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite grün; neue UI-Tests und die Regression grün
- [ ] Build grün (Simulator `iPhone 17 Pro`, iOS 27.2)
- [ ] Produktiv-Diff höchstens 250 Zeilen App-Code
- [ ] Durchlauf im Simulator wie oben
- [ ] Adversary-Prüfung: Verdict VERIFIED

## Changelog

- 2026-12-02: Initial spec created
- 2026-12-02: Dependencies und ADR-Abschnitt ergänzt (Spec-Validator)
- 2026-12-02: Eigener Test für AC-12 ergänzt (PO-Briefing)
