# Context: feat-161-ablauf-modell (G1, Epic #160)

## Request Summary

Issue #161 (G1 aus Epic #160, Grundlage ADR 0001): ein gemeinsames Modell „Ablauf aus Schritten“ einführen
(Dauer; später Wiederholungen / bis Tippen; Seite; Text; Ansage; Klang- und Darstellungs-Vorgabe aus fester Liste)
und eine Leser-Brücke, die vorhandene Atem-Vorgaben (4 Phasen + Runden) und Workout-Sets (Arbeit/Pause × Runden)
als Ablauf liest. Je eingebauter Vorgabe ein Test „gleiche feste Kennung = gleicher Ablauf“. Alte gespeicherte
Vorgaben dekodieren weiter (neue Felder optional). Nicht enthalten: Bildschirm-Umbau, neue Schritt-Arten im Abspielen.
Für Henning ändert sich sichtbar nichts.

## Related Files

| Datei | Relevanz |
|---|---|
| `Meditationstimer iOS/Tabs/AtemView.swift:43` | `AtemView.Preset` (Codable): inhale, holdIn, exhale, holdOut, repetitions, description, claude, modifiedAt |
| `Meditationstimer iOS/Tabs/AtemView.swift:459` (+ Kopie `:687`) | Abspiel-Logik Atem: holdIn/holdOut werden bei 0 übersprungen, inhale/exhale immer gespielt |
| `Meditationstimer iOS/Tabs/MeditationTab.swift:71` | 6 eingebaute Atem-Vorgaben mit festen UUIDs (#117) |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:177/219` | `WorkoutSet` + `WorkoutPhase` (eigener Decoder: exerciseId-Ableitung, hint-Normalisierung) |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1241` | Abspiel-Logik Workout: Pause nur wenn restDuration > 0 und nicht letzte Phase der letzten Runde |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift:875` | 4 eingebaute Workout-Sets mit festen UUIDs; `WorkoutPhase`-IDs darin sind **zufällig** (`UUID()`) |
| `Meditationstimer iOS/Models/ClaudeStore.swift:41` | Speicher-Schlüssel `workoutProgramSets`, `atemPresets` (UserDefaults, JSON) |
| `Meditationstimer iOS/Models/ClaudeApply.swift:11` | `ClaudeOrigin` (Herkunft, nur intern) |
| `Meditationstimer iOS/Models/BreathPreset.swift` | Altes, ungenutztes Modell (nirgends referenziert) — nicht Teil von G1 |
| `LeanHealthTimerTests/StableDefaultIdsTests.swift` | Golden-UUIDs aller 10 Vorgaben (Literale) — Vorbild für Gleichheitstests |
| `LeanHealthTimerTests/WorkoutPhaseMigrationTests.swift` | Vorbild für Dekodier-/Migrationstests alter JSON-Stände |
| `DOCS/adr/0001-inhaltsmodell-grundformen.md` | Entscheidung V1, Regel „Leser-Brücke, je Vorgabe ein Test“ |
| `DOCS/context/spike-159-formenkatalog.md:80` | A1 = Modell + Adapter + Migrationstests ohne UI, ca. 200 Zeilen; Arbeitsname `FlowSpec` |

## Existing Patterns

- Modelle sind schlichte `Codable`-Structs, gespeichert als JSON in UserDefaults; neue Felder optional (`decodeIfPresent`).
- Xcode-Projekt nutzt synchronisierte Ordner: neue Dateien in `Meditationstimer iOS/Models/` bzw. `LeanHealthTimerTests/` werden automatisch aufgenommen.
- Tests: XCTest mit `@testable import Lean_Health_Timer`, Golden-Werte als Literale, nie aus dem Code abgeleitet.

## Dependencies / Dependents

- Brücke liest `AtemView.Preset`, `WorkoutSet`, `WorkoutPhase`; nichts im Bestand hängt von der Brücke ab (noch kein Abspieler).
- Spätere Issues (G2 Atem-Player, G3 Darstellung, G4 Workout, G5 Live Activity) bauen auf dem Modell auf.

## Existing Specs

- `DOCS/specs/features/feature-117-stabile-kennungen.md` (feste UUIDs).
- Keine Spec für Ablauf/FlowSpec bisher.

## Risks

1. **Abspiel-Treue:** Die Brücke muss den tatsächlich gespielten Ablauf abbilden (übersprungene 0-Sekunden-Halten, keine
   Schlusspause nach der letzten Übung der letzten Runde). `WorkoutSet.totalSeconds` zählt diese Schlusspause mit —
   Gesamtdauer des Ablaufs und angezeigte Dauer können abweichen; muss in der Spec entschieden werden.
2. **Gleichheit ohne stabile Phasen-IDs:** Eingebaute `WorkoutPhase`-IDs sind je Start zufällig. Ein Ablauf darf seine
   Gleichheit nicht an diese IDs knüpfen (oder Schritt-IDs deterministisch ableiten).
3. **„Neue Felder optional“:** Unklar, ob G1 die gespeicherten Vorgaben überhaupt um Felder erweitert oder nur liest.
   Minimalvariante: nur lesen, keine Speicheränderung → kein Migrationsrisiko.
4. Nur Modell, keine UI: Durchspielen im Simulator belegt nur, dass Atem/Workout unverändert laufen.

## Analysis

**Type:** Feature (Grundlage, ohne sichtbare Änderung)

### Affected Files

| Datei | Change | Zweck |
|---|---|---|
| `Meditationstimer iOS/Models/FlowSpec.swift` | CREATE | Typen `FlowSpec`, `FlowSection`, `FlowStep`, `StepCue`, `FlowLook` + Leser-Brücke (`init(_ preset: AtemView.Preset)`, `init(_ set: WorkoutSet)`), unter `#if os(iOS)` wie die Quelltypen |
| `LeanHealthTimerTests/FlowSpecBridgeTests.swift` | CREATE | 10 Golden-Tests (6 Atem, 4 Workout) über `MeditationTab.defaultPresets` / `defaultWorkoutSets`, 1 Test Phasen-IDs irrelevant, 1 Test Alt-JSON → dekodieren → lesen, 1 Codable-Rundreise |

Keine Änderung an Bestandsdateien, keine Speicheränderung (kein neuer UserDefaults-Schlüssel, kein neues Feld in Preset/WorkoutSet).

### Varianten (Plan-Agent, Sonnet)

| | (a) Abspielen expandiert | (b) Struktur: Muster × Runden | (c) (b) + gespeichertes Ablauf-Feld |
|---|---|---|---|
| App-Code | ~110 | ~90 | ~150 + Codable-Pfad in 2 Bestandsdateien |
| Treue | voll (0-s-Halten, Schlusspause) | 0-s-Halten weg; Schlusspause = Abspielregel | wie (b) |
| Passt zu G2–G5 | schlecht (Runden gehen verloren) | gut (ADR: Abschnitte mit Muster, Runden) | wie (b) |
| Bestandsrisiko | gering | gering | mittel (Doppelwahrheit, Migration) |

**Empfehlung: (b), reiner Leser.**

### Technical Approach

- `FlowSpec { id: UUID (= UUID der Vorgabe), name, look: FlowLook, sections: [FlowSection] }`, `FlowSection { steps, rounds }`,
  `FlowStep { cue: StepCue, seconds, text: String?, say: String? }`. Alle `Equatable` + `Codable` (synthetisiert; optionale Felder → spätere Erweiterung dekodiert Altes).
- Keine eigenen IDs auf Abschnitt/Schritt → `Equatable` hängt nie an zufälligen `WorkoutPhase.id`.
- `StepCue` (Klang-Vorgabe, feste Liste): `inhale, holdIn, exhale, holdOut, work, rest` — genau die heutigen Fälle.
  `FlowLook` (Darstellungs-Vorgabe): `breath, workout`. Klangthema bleibt Nutzereinstellung, kein Feld.
- Brücke Atem: ein Abschnitt, Schritte inhale, holdIn (nur >0), exhale, holdOut (nur >0); rounds = repetitions. `text`/`say` nil.
- Brücke Workout: ein Abschnitt, je Phase `work` (text = Name, say = hint), danach `rest` nur bei restDuration > 0; rounds = repetitions.
  Die entfallende Schlusspause der letzten Runde bleibt Abspielregel (G2/G4), nicht Teil des Modells. Kein `totalSeconds` in G1.
- „Übung n von N“ / „Runde n von M“ erzeugt später der Abspieler aus Position, kein Feld.
- Nicht in G1 (spätere Issues): Wiederholungen statt Zeit, bis Tippen, Seite. Modell ist dafür per optionale Felder erweiterbar.

### Scope / Risk

1 App-Datei (~90–110 Zeilen), 1 Test-Datei. Risiko niedrig: nichts im Bestand ruft das Modell auf, keine Speicheränderung.

### Dependencies

Liest `AtemView.Preset`, `WorkoutSet`, `WorkoutPhase` (nur iOS-Target). Tests über die echten Symbole `MeditationTab.defaultPresets` und `defaultWorkoutSets`, Golden-Werte als Literale.

### Open Questions

Keine PO-Frage: rein technische Grundlage, sichtbar ändert sich nichts. Abweichungen von der Anzeige-Dauer (Schlusspause) entscheidet G4.
