# Meditationstimer - Project Guide

**Project-specific context for Claude Code. See `~/.claude/CLAUDE.md` for global collaboration rules.**

---

## Rollen und Zusammenarbeit (PO-Vorgabe 2026-11-08, gilt für jede Sitzung, auch Cloud)

- **Henning ist Product Owner, kein Programmierer**; er schaut nie in Git, PRs oder CI. Antworten an ihn: einfache Sprache, Ergebnis statt Mechanik, Fachbegriffe kurz übersetzt.
- **Claude ist Tech Lead** und entscheidet technisch selbst, nach etablierter Praxis, den Specs, ADRs und früher getroffenen Entscheidungen (Issues, Doku) dieses Repos. Keine Abkürzungen, keine ungetesteten Experimente am Live-System; nur bei echten Produkt-Zielkonflikten Optionen mit begründeter Empfehlung vorlegen.
- **Git ist allein Claudes Sache:** Branch, Commit, Push, PR, CI abwarten, Merge, Deploy, Issues, ohne Rückfrage und ohne Bericht darüber. Das hebt die Standardvorsicht („Commit/Push nur auf Nachfrage") und jede Vorlage „Merge bleibt beim PO" für dieses Repo ausdrücklich auf. Andere Sitzungen/Instanzen sind ebenfalls Claude Code; nie Arbeit an den PO abgeben.
- **Den PO fragen nur zu Produktentscheidungen** (Freigabe von Anforderungen, fachliche Zielkonflikte), per `AskUserQuestion`, nie als Freitext. Tooling, Git, Hooks, Server-Mechanik klärt Claude selbst.
- **Aufgaben nur als GitHub-Issues** in diesem Repo; ein Issue erst schließen, wenn es end-to-end erledigt ist.

Weitere feste Projektregeln (Begründung und Anlässe: `DOCS/arbeitsweise.md`):

- **Einfach statt kompliziert (PO 13.11.2026):** immer den einfachen Weg wählen, Bewährtes übernehmen (z. B. Loose Ends), nichts komplizierter machen als nötig; beim Problem bleiben, bevor Detailfragen kommen.
- **Gründlichkeit vor Geschwindigkeit:** erst Fehlermeldung/Schnittstelle im Internet nachschlagen, Fehler reproduzieren, Root Cause belegen, dann fixen. Fertig heißt: Feature funktioniert beweisbar (alle Tests grün), nicht „Code geschrieben".
- **Keine manuellen Tests für Henning.** Alles automatisiert (Unit- und UI-Tests, TDD). Nie „bitte auf dem Gerät prüfen". Bei UI-Fehlern im Screenshot gilt der Screenshot, nicht der Code.
- **Hennings Geräte nur auf sein Wort:** nichts auf seinem iPhone/iPad/Watch/Mac, auch nichts Lesendes, bevor er wörtlich „jetzt ist ein Test möglich" schreibt. Simulator und eigene Rechner-Ressourcen sind frei.
- **Einstieg jeder Aufgabe über `/00-intake`.** Workflow-Checkpoints (Keywords) setzt nur der Hook auf Hennings getippte Freigabe; nie `WORKFLOW_CALLER=phase_listener` o. ä. selbst setzen, nie einen Hook umgehen.
- **Hintergrund-Klänge:** Claude optimiert nur den Klang; Auswahl, Endlosschleifen und Einbau macht Henning. Offene Punkte nennen, keinen eigenen nächsten Schritt vorschlagen.
- **Kein Hinweis „von Claude“ in der App (PO 30.11.2026):** Was Claude liefert, sieht aus wie Eigenes; kein Kennzeichen, kein Abschnitt „Von Claude“. Henning gibt Claude selbst den Auftrag. Herkunft bleibt nur intern (Aktualisieren, Zurücknehmen, Überschreibschutz).
- **Antworten an Henning ohne Git-Vokabular** (kein checkout, branch, merge, commit, PR); Befehle zum Eintippen bekommt er nie.

---

## Arbeitsteilung im Workflow (Agenten)

Der Haupt-Agent koordiniert und liest/schreibt Specs und Docs; Code und Tests entstehen über die spezialisierten Agenten
(Developer, QA-Writer) in der jeweils dafür freigegebenen Phase. Das ist Aufgabenteilung des Workflows, keine Abgabe an den PO.

---

## Entry-Points (Workflow starten)

| Command | Wann | Was passiert |
|---------|------|-------------|
| `/00-intake #<N>` | **Einstieg jeder neuen Aufgabe** (Bug, Feature, Spike) | Klassifiziert und startet den passenden Ablauf |
| `/10-bug [Beschreibung]` | Bug gemeldet | 6 parallele Agenten analysieren, 3 Checkpoints bis Commit |
| `/11-feature [Beschreibung]` | Feature gewuenscht | User-Advocate + Planner, 3 Checkpoints bis Commit |
| `/08-workflow` | Status pruefen | Zeigt aktiven Workflow, Phase, Checkpoints |
| `/00-reset` | Neustart | Workflow abschliessen/zuruecksetzen |

## 8-Phasen-Workflow (v6)

```
phase0_idle → phase1_context → phase2_analyse → phase3_spec
→ phase4_tdd_red → phase5_implement → phase6_adversary → phase7_done
```

### 3 Human Checkpoints (Keywords)

| # | Phase | Keyword | Was Henning sieht |
|---|-------|---------|-------------------|
| 1 | phase2_analyse | "stimmt" | Root Cause + betroffene Stellen + Ansatz |
| 2 | phase4_tdd_red | "go" | Test-Namen + was geprueft + FAILED Output |
| 3 | phase6_adversary | "commit" | ALL GREEN + Adversary-Verdict (Freigabe des Ergebnisses; Git macht danach Claude) |

Die Keywords gibt Henning als getippte Freigabe der Produktergebnisse; sie sind keine Git-Aufgabe für ihn.

### Code Modification Rules (Hook-enforced)

- **phase4_tdd_red:** Nur Test-Dateien editierbar (QA-Writer)
- **phase5_implement:** Nur Source-Dateien editierbar (Developer-Agent)
- **Alle anderen Phasen:** Keine Code-Edits

---

## Agenten-Team (.claude/agents/)

| Agent | Modell | Rolle | Wann |
|-------|--------|-------|------|
| **bug-intake** | Haiku | Strukturierte Bug-Erfassung | Phase 1 (Bugs) |
| **user-advocate** | Haiku | User-Perspektive (kein Code!) | Phase 2 |
| **bug-investigator** | Sonnet | Root Cause Analysis (5 parallel) | Phase 2 (Bugs) |
| **feature-planner** | Sonnet | Technische Machbarkeit | Phase 2 (Features) |
| **spec-writer** | Sonnet | Spezifikation erstellen | Phase 3 |
| **qa-writer** | Sonnet | TDD RED Tests (kein Source-Code!) | Phase 4 |
| **developer** | Sonnet | Implementation in Worktree | Phase 5 |
| **implementation-validator** | Sonnet | Adversary (bricht, nicht validiert) | Phase 6 |
| **test-runner** | Haiku | Tests ausfuehren + Report | Jederzeit |
| **localizer** | Haiku | DE/EN Lokalisierung | Vor Commit |

### Informations-Isolation (KRITISCH)

- **User-Advocate:** Bekommt NUR Feature/Bug-Beschreibung, KEINEN Code
- **Bug-Investigators:** Unabhaengig, sehen NICHT die Ergebnisse anderer
- **Developer:** Bekommt Spec + Tests + affected_files, NICHT die Analyse
- **Adversary:** Bekommt NUR Spec + affected_files, NICHT Developer-Report

---

## Workflow-State Management

`workflow.py` liegt seit dem Umzug der Hooks ins Plugin `agent-os-openspec` nicht mehr lokal,
sondern im Plugin-Cache (jeweils neueste installierte Version):

```bash
WFPY=$(ls -d ~/.claude/plugins/cache/henemm-private/agent-os-openspec/*/core/hooks/workflow.py | sort -V | tail -1)

python3 "$WFPY" start "bug-xyz"      # Neuer Workflow
python3 "$WFPY" status                # Status
python3 "$WFPY" phase phase3_spec     # Phase setzen
python3 "$WFPY" mark-context "path"   # Context-File
python3 "$WFPY" mark-green "passed"   # Tests gruen
python3 "$WFPY" mark-adversary-verdict VERIFIED
python3 "$WFPY" complete              # Abschliessen
```

Workflows als individuelle JSON-Dateien in `.claude/workflows/`.

---

## NoAlc Tracker Terminologie

| Begriff | Code-Location | UI-Merkmal |
|---------|---------------|------------|
| **Legacy NoAlc** | `TrackerTab.swift` → `noAlcCard` | Joker-Anzeige (z.B. "0/3") |
| **Generic NoAlc** | `TrackerRow.swift` → `levelBasedLayout` | Level-Status |

---

## HealthKit First

| HealthKit Typ | Tracker |
|---------------|---------|
| `numberOfAlcoholicBeverages` | NoAlc |
| `dietaryWater` | Wasser |
| `dietaryCaffeine` | Kaffee |
| `stateOfMind` | Stimmung/Mood |

---

## XCUITest - NUR MIT SKRIPT!

```bash
./Scripts/run-uitests.sh                            # Alle UI Tests
./Scripts/run-uitests.sh Klasse/testMethodName      # Einzelner Test — IMMER mit Klasse!
./Scripts/run-uitests.sh Klasse/                    # Ganze Klasse (Schrägstrich am Ende, #155)
```

### Startargumente für UI-Tests

- `enable-testing`: SwiftData nur im Arbeitsspeicher (Standard aller UI-Tests).
- `uitest-disk-store` (nur DEBUG): eigene Datei `Application Support/uitest.store`, übersteht einen Neustart.
- `uitest-reset-store` (nur DEBUG, mit `uitest-disk-store`): löscht `uitest.store` samt `-wal`/`-shm` vor dem Öffnen.
- `uitest-reminder-tap` (nur DEBUG): simuliert das Antippen einer Erinnerung. `UITEST_REMINDER_TARGET` = JSON wie `userInfo["target"]`, `UITEST_REMINDER_DELAY` = Sekunden bis zum Tipp (0 = vor der Oberfläche, Kaltstart).
- `uitest-claude-apply` (nur DEBUG): speist eine Claude-Lieferung ein, ohne Verbindung zu Claude. `UITEST_CLAUDE_DELIVERY` = JSON der Lieferung (z. B. Art `tracker`, Gewohnheit von Claude, #65).
- `uitest-reminders-list` (nur DEBUG): zeigt die Erinnerungsliste auch ohne Mitteilungsrechte.

### Health-Fenster in UI-Tests

`LeanHealthTimerUITests/HealthSheetHelper.swift` bündelt die Helfer für Health-Blätter (`dismissHealthSheetIfAny(until:)`, `dismissStartHealthSheetIfAny`, `handleProgramStartHealthPrompts`); UI-Tests nutzen sie, statt eigene Taps auf das Health-Fenster zu bauen.

### Simulator

| Variable | Wert |
|----------|------|
| Name | iPhone 17 Pro |
| iOS Version | 27.2 |
| Destination | `platform=iOS Simulator,name=iPhone 17 Pro,OS=27.2` |

**Rechner:** Entwickelt wird auf dem MacBook Pro und (seit 2026-12-04) auf dem iMac (`ssh imac`),
beide mit Checkout unter `/Users/hem/Developer/Meditationstimer/Meditationstimer`, Xcode 27.2 und
Simulator iOS 27.2. Die UI-Test-Sperrdatei gilt je Rechner; dieselbe Aufgabe nie auf beiden zugleich
(`workflow.py claim`).

Immer per **Name + OS** adressieren, nie per fester UDID — die ändert sich mit jedem
Runtime-Update (#19). `run-uitests.sh` löst die UDID zur Laufzeit selbst auf.

### ⛔ Einzeltest IMMER als `Klasse/Methode` aufrufen

Ohne Schrägstrich baut das Skript den Filter `LeanHealthTimerUITests/LeanHealthTimerUITests/<methode>`
— es unterstellt, die Testklasse heiße wie das Target. Trifft der Filter nichts, läuft **kein einziger
Test**, `xcodebuild` meldet trotzdem `** TEST SUCCEEDED **`, und das Skript druckt „ALLE TESTS
BESTANDEN" (#33, #29 — beide offen). Am 2026-09-23 hat das in der Abschlussvalidierung von #25d
beinahe ein falsches Grün durchgewinkt.

**Ein Testlauf gilt nur als bestanden, wenn im Protokoll `Executed N tests` mit N ≥ 1 steht.**
`TEST SUCCEEDED` allein beweist nichts. Unter Xcode 27 lautet die Erfolgszeile der Unit-Suite
`Test case 'Klasse.methode()' passed` (kleines „c"), bei UI-Tests `Test Case '-[Klasse methode]' passed`.

---

## Dev-Tools (Scripts/)

`Scripts/apac-export.swift` dekodiert die APAC-Raumspur (Ambisonics) aus iPhone-Aufnahmen zu
Float32-PCM; Prüfskript `Scripts/test-apac-export.sh` (benoetigt ffmpeg/ffprobe). Reines
Entwickler-Werkzeug, kein Teil der App.

---

## Project Overview

**Healthy Habits Haven (HHHaven)** — Meditation & Wellness App (SwiftUI)

**Version:** 3.2.0 | **Xcode 27.0 / Swift 6.4** | **iOS 18.5+, watchOS 9.0+**

### Architecture

```
iOS / watchOS / Widget Apps (UI)
            |
    Shared Service Layer (Services/)
    - TwoPhaseTimerEngine, HealthKitManager
    - StreakManager, GongPlayer
            |
    HealthKit, ActivityKit, WatchConnectivity
```

**Tracker-Datenbank (versioniert, #63):** Den Tracker-`ModelContainer` baut allein `TrackerStore.makeContainer` (`Services/TrackerSchema.swift`), nie direkt. Jede Schemaänderung braucht eine neue `TrackerSchemaVn` plus Stufe in `TrackerMigrationPlan`; `TrackerSchemaV1` bleibt eingefroren und wird nie geändert. Prüfung gegen den Altbestand: Fixture `LeanHealthTimerTests/Fixtures/tracker-v1/` (`TrackerSchemaMigrationTests`). Sichtbare Tracker-Listen (`@Query` für Liste, Erinnerungs-Auswahl, Gewohnheitsleiste) filtern mit `ChallengeTrackerFilter.visible` (`Services/ChallengeProgress.swift`), damit versteckte Challenge-Tracker nie auftauchen.

**Inhaltsmodell (ADR 0001, #159):** Inhalte folgen vier Grundformen – Ablauf, Erfassung, Plan, Anstoß (`DOCS/adr/0001-inhaltsmodell-grundformen.md`); Umbau schrittweise in Epic #160.

**Ablauf-Modell (G1, #161):** `Meditationstimer iOS/Models/FlowSpec.swift` (FlowSpec/FlowSection/FlowStep) mit reiner Leser-Brücke `FlowSpec(AtemView.Preset)` und `FlowSpec(WorkoutSet)`. Der Atem-Abspieler (`AtemView`) spielt seit #162 (G2) `FlowSpec(preset)` über `FlowCursor` ab (Schritt → Runde → Abschnitt); `AtemView.Preset` trägt optional `sections: [BreathSection]?` (bis 5 Abschnitte mit eigenem Muster und eigener Rundenzahl, Alt-Daten ohne Feld bleiben gültig). `FlowSpec(WorkoutSet)` hat noch keinen Aufrufer. Seit #163 (G3) kann ein Abschnitt „Halten bis Tippen“ sein (`BreathSection.untilTap`, `FlowStep` holdOut mit seconds 0 und untilTap true): endet nur per Tipp (Fehltipp-Sperre 1 s), zählt 0 zur Gesamtdauer, das Tagebuch speichert `holdSeconds`; der letzte Abschnitt ist nicht entfernbar. Neue Vorgaben brauchen einen Golden-Test in `FlowSpecBridgeTests`. Seit #164 (G4) hat jede Atem-Übung eine Darstellung: „Ringe“ (Standard, `Preset.display == nil`) oder „Kreis“ (`.circle`, optional, Alt-Daten bleiben gültig): ein gefüllter Kreis wächst im Sitzungsring beim Einatmen (`AtemView.circleScale` 0.35→1.0, Phasenwort in der Mitte); bei „Bewegung reduzieren“ feste Größe, Deckkraft folgt der Kurve (`circleOpacity`); „Halten bis Tippen“ zeigt den Kreis klein und voll deckend mit weißer Halte-Uhr, Hinweis `atem.session.holdHint` darunter; `applyBreath` (Claude-Aktualisierung) behält `display`. Kennungen: `atem.editor.display`, `atem.session.circle`, `atem.session.circleWord`, `atem.session.holdHint`. Seit #165 (G5) kann eine Workout-Übung statt einer Zeit eine Anzahl Wiederholungen haben (`WorkoutPhase.reps`, optional, 1…99, Alt-Daten ohne Feld bleiben gültig): Der Editor schaltet zwischen Zeit und Anzahl um, die Liste zeigt „12×“; im Training endet ein Wiederholungsschritt nur per Knopf „Fertig“ (`RepsFinishGate`: gesperrt in der ersten Sekunde und während Pause, kein Auto-Ende, kein Piepton), die Erholung bleibt zeitbasiert, der Schritt zählt 0 zur Gesamtdauer, und die Pausenzeit wird bei jedem Schrittwechsel zurückgesetzt; `FlowSpec(WorkoutSet)` bildet ihn als untilTap-Schritt mit reps ab. Kennungen: `workout.phaseEditor.modePicker`, `workout.phaseEditor.repsPicker`, `workout.training.doneButton`, `workout.training.repsCount`, `workout.training.repsLabel`. Seit #167 (G7) hat die offene Meditation Intervallglocken: Zeile „🔔 Glocke“ (`meditation.bellInterval`, Auswahl aus/1/2/3/5/10/15/20/30 min, `@AppStorage("bellEveryMinutes")`, 0 = aus) im Meditation-Tab; Brücke `FlowSpec(meditationMinutes:bellEveryMinutes:)` baut stille `rest`-Strecken mit `bell`-Schritten (Dauer 0) dazwischen, `bellOffsets` liest sie zurück. Reine Logik in `Models/IntervalBells.swift`: Glocken nur in Phase „Dauer“, nie zum Endzeitpunkt, nie im selben Durchlauf wie ein Gong; versäumte Glocken (> 3 s alt, z. B. nach Hintergrund) werden übersprungen, nie nachgeholt. Der Ring zeigt die Glockenzeitpunkte als Marken (`CircularRing.bellMarks`) und darunter „Glocke alle N Minuten“. Unbekannte `StepCue`-Rohwerte dekodieren zu `.rest`. Seit #166 (G6) kann eine Workout-Übung „Beide Seiten“ sein (`WorkoutPhase.bothSides`, optional, nur bei true kodiert, Alt-Daten bleiben gültig): erst rechte Seite, 5 s Wechselzeit (`WorkoutPhase.switchSeconds`, Ansage „Seite wechseln“ nach `speakExerciseNames`), dann linke Seite, dann die normale Pause; der Abspieler führt einen Seitenanteil `SidePart` (rechts, Wechsel, links) neben `currentPhase`, „Fertig“ gilt je Seite und nie in der Wechselzeit (`SideFinishGate`); `FlowStep.side` (`StepSide`) und die Brücke `FlowSpec(WorkoutSet)` bilden es als Arbeit rechts, Wechselschritt (5 s), Arbeit links ab. Kennungen: `workout.phaseEditor.bothSidesToggle`, `workout.training.sideLabel`, `workout.training.switchLabel`, `workout.training.switchNext`, `workout.training.switchCountdown`.

### Build Commands

```bash
# Build
xcodebuild -project Meditationstimer.xcodeproj \
  -scheme "Lean Health Timer" -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=27.2' build

# Unit Tests
xcodebuild test -project Meditationstimer.xcodeproj \
  -scheme "Lean Health Timer" \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=27.2' \
  -only-testing:LeanHealthTimerTests
```

### Project Structure

```
Meditationstimer/
├── .claude/agents/          # Spezialisierte Agenten (10 Agenten)
├── .claude/commands/        # Orchestrator Entry-Points
├── .claude/hooks/           # Nur noch session_start.py lokal — edit_gate, bash_gate, post_bash,
│                             #   phase_listener, workflow.py liegen im Plugin agent-os-openspec (3.26.6)
├── .claude/workflows/       # Workflow JSON-Dateien (pro Workflow)
├── .agent-os/standards/     # Coding Standards
├── openspec/specs/          # Feature Specifications
├── Services/                # Shared Business Logic
├── Meditationstimer iOS/    # iOS App
├── Meditationstimer Watch/  # watchOS App
├── Tests/                   # Unit Tests (66 tests)
└── Scripts/                 # Build/Test Automation
```

### Documentation

| Location | Content |
|----------|---------|
| `.agent-os/standards/` | Coding Standards |
| `openspec/specs/` | Feature Specifications |
| **GitHub Issues** | Bugs & Tasks (`gh issue list`) |

### Localization

- **Primary:** German (DE) | **Secondary:** English (EN)
- **File:** `Meditationstimer iOS/Localizable.xcstrings`

---

**For global collaboration rules, see `~/.claude/CLAUDE.md`**
