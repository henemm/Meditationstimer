# Adversary Dialog — feat-161-ablauf-modell
Spec: DOCS/specs/features/feature-161-ablauf-modell.md
Datum: 2026-12-02 10:04

## Checkliste
- [x] Input: eine Atem-Vorgabe oder ein Workout-Set (eingebaut, gespeichert oder aus altem JSON dekodiert).
- [x] Output: ein `FlowSpec` mit gleicher Kennung und dem Ablauf, den die heutige Abspiel-Logik spielt (ohne Schlusspause der letzten Runde).
- [x] Side effects: keine. Nichts im Bestand ruft das Modell auf; es wird nichts gespeichert.
- [x] **AC-1 (Golden Atem):** Given je eine der 6 Atem-Vorgaben aus `MeditationTab.defaultPresets`, When `FlowSpec(preset)` gebildet wird, Then entspricht der Ablauf genau der Golden-Tabelle (Kennung, Name, Look, Runden, Schritte inkl. Auslassen von Halten = 0). Je Vorgabe ein eigener Test. Zusätzlich: `defaultPresets.count == 6`.
- [x] **AC-2 (Golden Workout):** Given je eines der 4 Sets aus `defaultWorkoutSets`, When `FlowSpec(set)` gebildet wird, Then entspricht der Ablauf genau der Golden-Beschreibung (Kennung, Name, Look, Runden, Schritte mit `text`, kein `rest` bei Pause 0). Je Programm ein eigener Test. Zusätzlich: `defaultWorkoutSets.count == 4`.
- [x] **AC-3 (gleiche Kennung = gleicher Ablauf):** Given dieselbe Vorgabe zweimal gelesen, Then sind beide Abläufe gleich und tragen die feste Kennung der Vorgabe.
- [x] **AC-4 (Phasen-IDs irrelevant):** Given zwei Sets mit gleichem Inhalt, aber verschiedenen `WorkoutPhase.id`, Then sind ihre Abläufe gleich.
- [x] **AC-5 (Alt-JSON Atem):** Given JSON eines Atem-Presets ohne `description`, `claude`, `modifiedAt`, When es dekodiert und gelesen wird, Then entsteht der erwartete Ablauf.
- [x] **AC-6 (Alt-JSON Workout):** Given JSON eines Sets mit Phasen ohne `exerciseId` und `hint` (und ohne `description`, `claude`, `modifiedAt`), When es dekodiert und gelesen wird, Then entsteht der erwartete Ablauf, `say = nil`.
- [x] **AC-7 (Rundreise):** Given ein `FlowSpec`, When es kodiert und wieder dekodiert wird, Then ist das Ergebnis gleich. Der Nachweis läuft für einen Atem- und einen Workout-Ablauf.
- [x] **AC-8 (neue Felder optional):** Given JSON eines `FlowStep` ohne `text` und `say`, Then dekodiert es mit beiden `nil`.
- [x] **AC-9 (Regression):** Alle bestehenden Unit-Tests bleiben grün (u. a. `StableDefaultIdsTests`, `WorkoutPhaseMigrationTests`, `ClaudeStoreTests`).

## Dialog

### Runde 1
**Adversary:** Golden-Werte im Test Literale? Bruecke gegen echte Abspiel-Logik?
- Tests: FlowSpecBridgeTests Zeilen 53-136 nutzen Literale (UUID, Name, Runden, Schritte); nur der Zugriff auf die Vorgabe laeuft ueber defaultPresets/defaultWorkoutSets per Kennung. Kein Wert aus FlowSpec abgeleitet.
- AtemView.advance (AtemView.swift:459-487): inhale immer, holdIn nur wenn > 0, exhale immer, holdOut nur wenn > 0, Abbruch bei repIndex >= repetitions. Bruecke FlowSpec.swift:48-55 identisch (holdIn/holdOut = 0 ausgelassen).
- WorkoutProgramsView.advancePhase (:1244-1247): needsRest = restDuration > 0 && !(letzte Phase && letzte Runde). Bruecke FlowSpec.swift:61-64: rest nur bei > 0; die Schlusspause der letzten Runde ist laut Spec Abspielregel, nicht Modell. Letzte-Phase-Pause bleibt fuer Pausen zwischen Runden erhalten (korrekt).
- Seiteneffekte: Suche nach FlowSpec( / StepCue / FlowStep ausserhalb Datei und Test: keine Treffer. git status: nur FlowSpec.swift neu, keine Bestandsdatei geaendert. Keine Speicherung, kein UserDefaults.
**Implementierer:** (nicht beteiligt, Adversary-Isolation)

### Runde 2
**Adversary:** Randfaelle bohren.
- repetitions = 0 (nicht ueber UI erreichbar, Picker 1...99): Atem spielt 1 Runde (advance prueft >=), Modell rounds 0; WorkoutSet.totalSeconds nutzt max(1,..). Nur Rand ausserhalb des gueltigen Bereichs, LOW, G2 muss es klemmen. Kein Spec-Verstoss (Spec: rounds = repetitions).
- Workout repetitions == 1 mit Pause > 0 in letzter Phase: Modell enthaelt trailing rest, Abspieler ueberspringt ihn. Entspricht der Spec-Aussage (Abspielregel, G2/G4); eingebaute Sets betroffen: nein (Tabata/Quick Burn Pause 0). LOW, Hinweis fuer G2.
- restDuration = 0 bei nicht-letzter Phase: Bruecke laesst rest aus, Abspieler (needsRest false) ebenso. Gedeckt.
- Alt-JSON: Tests AC-5/6 (Zeilen 169-192) dekodieren ohne description/claude/modifiedAt bzw. exerciseId/hint; say = nil. Gruen.
- Voller Lauf: xcodebuild -only-testing:LeanHealthTimerTests: Executed 727 tests, with 1 test skipped and 0 failures; FlowSpecBridgeTests 19 Tests bestanden, 0 Fehler. Ausgabe: docs/artifacts/feat-161-ablauf-modell/test-run-output.txt. Der eine uebersprungene Test ist ein bestehender (nicht FlowSpec), Lauf ist nicht 0-bestanden.
**Implementierer:** (nicht beteiligt)

## Confirmations

Confirmation:
  AC: AC-1, AC-2, AC-3, AC-4, AC-5, AC-6, AC-7, AC-8
  Evidence: Bruecke und Modell lesen die Vorgaben wie die Spec; 19 Tests gruen mit Literalen.
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:48
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:59
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:25

Confirmation:
  AC: AC-9
  Evidence: Gesamte Unit-Suite 727 Tests, 0 Fehler.
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:70

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Models/FlowSpec.swift:66
  Description: rounds = set.repetitions ohne Klemmung; bei 0 spielt der Abspieler (Atem) trotzdem eine Runde.
  Spec requirement: Expected Behavior - Ablauf, den die heutige Abspiel-Logik spielt
  Conflict: Nur ausserhalb des UI-Bereichs (1...99); kein Spec-Verstoss.
  Remediation: In G2 beim Abspielen klemmen (max(1, rounds)).

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Models/FlowSpec.swift:63
  Description: Pause der letzten Phase wird immer aufgenommen; bei 1 Runde spielt der Abspieler sie nicht.
  Spec requirement: Expected Behavior - ohne Schlusspause der letzten Runde
  Conflict: Spec weist das ausdruecklich der Abspielregel zu (G2/G4).
  Remediation: Beim Abspielen die Schlusspause der letzten Runde auslassen.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Tests: 727 ausgefuehrt, 0 Fehler, 1 uebersprungen (bestehend). Checkliste 12/12 belegt. Zwei LOW-Hinweise fuer G2.

## Geprüfte Dateien

- sha256:4ec7ecb2e1562ef79b1f22872070e78b00cc003eaba283b6f5d0af1440d8c337  Meditationstimer iOS/Models/FlowSpec.swift

## Prüfbasis

- base: 0275f2602246180998f20994f8f777525b488b38
- blob:38d3551e799ae4bbfad3de2d340e16ac2fa138f5  Meditationstimer iOS/Models/FlowSpec.swift

## Geprüfte Dateien

- sha256:4ec7ecb2e1562ef79b1f22872070e78b00cc003eaba283b6f5d0af1440d8c337  Meditationstimer iOS/Models/FlowSpec.swift

## Prüfbasis

- base: 0275f2602246180998f20994f8f777525b488b38
- blob:38d3551e799ae4bbfad3de2d340e16ac2fa138f5  Meditationstimer iOS/Models/FlowSpec.swift
