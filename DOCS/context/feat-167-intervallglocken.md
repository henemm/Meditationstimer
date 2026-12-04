# Kontext: feat-167-intervallglocken (#167, Epic #160 G7)

## Request Summary
Während der Meditation klingt eine Glocke in festen, einstellbaren Abständen (z. B. alle 5 Minuten);
Punkte auf dem Ring zeigen, wann sie kommt. Meditation wird dafür als Ablauf mit Glocken-Ereignissen
beschrieben (ADR 0001). Nicht enthalten: Einstiegstext (G8, #168).

Epic-Entwurf A3 (Formenkatalog, https://claude.ai/artifact/XA4djEpqDJ6SKCnNZ3NmDB): blauer Ring mit
orangen Punkten an den Glockenzeitpunkten, Restzeit in der Mitte, darunter „Glocke alle 5 Minuten“.

## Related Files
- `Meditationstimer iOS/Tabs/MeditationTab.swift` — Dauer-Picker (`@AppStorage("phase1Minutes")` :34, `phase2Minutes`),
  Start (:381 `bgAudio.start()`, :386 Start-Gong `gong-ende`), Phasenwechsel-Gong `gong-dreimal` (:397/:405,
  Schutz `didPlayPhase2Gong`), End-Gong (:447), `RunCard` mit `CircularRing(progress:lineWidth:30)` (:540, 320×320).
- `Services/TwoPhaseTimerEngine.swift` — Zustand idle/phase1/phase2/finished, aus Datumsrechnung (startDate,
  phase1EndDate, endDate); Ticker 50 ms auf Main. `MeditationEngine` = typealias.
- `Services/GongPlayer.swift` — spielt Bundle-Klänge sofort (`play(named:)`), `.playback` + `.mixWithOthers`;
  `AudioTestMode.volumeFactor()` = 0 bei `enable-testing` (#131).
- `Meditationstimer iOS/BackgroundAudioKeeper.swift` — stille Endlosschleife (numberOfLoops -1, volume 0) hält
  die App bei gesperrtem Bildschirm am Leben; `UIBackgroundModes` audio. Dadurch feuern Gongs reaktiv per Ticker.
- `Meditationstimer iOS/UI/CircularRing.swift` — Trim 0…progress, -90° gedreht; progress = Restanteil der Phase
  (schrumpft 1→0), je Phase getrennt.
- `Meditationstimer iOS/Models/FlowSpec.swift` — StepCue, FlowLook (breath, workout), FlowStep, FlowSection, FlowSpec;
  Brücken für Atem-Preset und WorkoutSet; nichts für Meditation.
- Watch `Meditationstimer Watch App/ContentView.swift` (eigene Picker, Haptik, Mitteilungen), Live Activity
  `MeditationActivityAttributes.swift` (endDate, phase, phaseEndDate) — von festen Glocken nicht berührt.
- `Meditationstimer iOS/Localizable.xcstrings` — Schlüssel = englischer Quelltext („Duration“, „Closing“).

## Existing Patterns
- Gongs: reaktiv bei Zustandswechsel im Ticker, Doppelschutz per Flag.
- Einstellungen per `@AppStorage`, Int-Minuten.
- Kennungen nach Muster `atem.session.*` (Meditationsring hat bisher keine).
- UI-Tests: `BackgroundMeditationUITests.startFreeMeditation()` (Tab „Meditation“, `play.circle.fill`,
  Health-Helfer, wartet auf „Beenden“).

## Dependencies / Dependents
- Abhängig von #161 (FlowSpec) — erledigt.
- #168 (G8 Einstiegstext) baut darauf auf; #169 (G9 Sperrbildschirm) indirekt.
- Lieferformat v2 (#179/#180) sieht Intervallglocken noch nicht vor (`DOCS/context/feat-179-lieferformat-v2.md:26`).

## Existing Specs
- `openspec/specs/features/meditation-timer.md` (Zweiphasen-Timer, Audio Cues :88; Satz „foreground-only“ ist
  veraltet, tatsächlich läuft der Hintergrund über BackgroundAudioKeeper).
- `DOCS/adr/0001-inhaltsmodell-grundformen.md` — Ablauf umfasst Intervallglocken; neue Felder optional,
  Codable-Enums mit Fallback; langfristig ein gemeinsamer Abspieler.

## Risks
- Glocke bei gesperrtem Bildschirm: hängt am Stilleschleifen-Mechanismus; bei Unterbrechung (Anruf) verpasst
  der Ticker ggf. Zeitpunkte → Glocke darf nicht nachgeholt im Pulk klingen (Recherche: Apple-Forum 687587,
  746319, 839578 — Apps werden ohne Audio angehalten).
- Zusammenfallen: Glocke auf Phasenwechsel oder Ende → nicht doppelt klingen.
- Ring schrumpft je Phase; Punkte nur für die Meditationsphase, Lage relativ zur Restzeit.
- Welcher Klang für die Glocke (vorhanden: gong-ende, gong-dreimal) — PO-Frage.
- Ort der Einstellung (Karte vs. Einstellungen) und erlaubte Abstände — PO-Frage für den Entwurf.
- Watch: bleibt außen vor (Entscheidung in der Analyse bestätigen).
- Umfang „Meditation als FlowSpec“ vs. nur Glocken im bestehenden Timer: Scoping-Grenze 250 Zeilen.

## Analysis

**Type:** Feature (Epic #160, G7)

**Entwurf (vor Spec, PO-Freigabe offen):** https://claude.ai/artifact/CLix3iKkgbHy7DAa1C231C ·
Repo: `DOCS/artifacts/feat-167-intervallglocken/entwurf.html` (Bilder `img/entwurf-hell.png`, `img/entwurf-dunkel.png`).
E1 (Empfehlung): Menüzeile „🔔 Glocke · alle 5 Min“ unter den Rädchen, Auswahl Aus/1/2/3/5/10/15/20/30 Min, Standard Aus.
E1-alt: drittes Rädchen „Glocke“. E2 (Empfehlung): orange Punkte auf dem Ring, vergangene verblasst, Zeile
„Glocke alle 5 Minuten“ unter dem Ring. E2-alt: Striche quer über den Ring, ohne Zeile.

### Affected Files (App-Code)
| Datei | Change | Zweck |
|---|---|---|
| `Meditationstimer iOS/Models/IntervalBells.swift` | CREATE | reine Logik: `offsets(durationSeconds:everySeconds:)` (k·Abstand < Dauer), `bellToPlay(elapsed:offsets:lastIndex:tolerance:)` (höchstens jüngste fällige, veraltete > ~3 s verworfen, nie Pulk) |
| `Meditationstimer iOS/Models/FlowSpec.swift` | MODIFY | `StepCue.bell` + Brücke `FlowSpec(meditationMinutes:bellEveryMinutes:)` (Zeitpunkte aus `IntervalBells`), ADR 0001 als Datenquelle; Codable-Fallback für unbekannte Cues prüfen |
| `Meditationstimer iOS/UI/CircularRing.swift` | MODIFY | optional `bellMarks: [Double] = []` (Anteil 1 − t/D), Punkte > progress gedimmt; abwärtskompatibel für Atem/Workout |
| `Meditationstimer iOS/Tabs/MeditationTab.swift` | MODIFY | `@AppStorage("bellEveryMinutes")` (0 = aus), Menüzeile in `openMeditationCard`, Auslösung in `handleEngineStateChange` nur in `.phase1` (elapsed aus `engine.startDate`), Zähler-Reset bei Start/`resetSession`, RunCard-Punkte + Zeile + Kennungen |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | „Bell“, „Off“, „every %d min“, „Bell every %d minutes“ (DE/EN) |

Tests (zählen nicht zur Grenze): `LeanHealthTimerTests/IntervalBellsTests.swift` (neu), `FlowSpecBridgeTests` (Golden-Test
Meditation), UI-Test in `BackgroundMeditationUITests` oder neue Klasse (Kennungen `meditation.bellInterval`,
`meditation.ring`, `meditation.bellMark.<k>`, `meditation.bellLabel`).

### Scope / Risk
5 App-Dateien, ca. 150–190 LoC (Mischform). Risiko gering bis mittel: Timer, Gongs, HealthKit, Tagebuch,
Live Activity bleiben unverändert; Engine (`TwoPhaseTimerEngine`) wird nicht angefasst.

### Technical Approach (Empfehlung: Mischform)
| Variante | Dateien | LoC | Risiko | ADR 0001 |
|---|---|---|---|---|
| A nur Glocken im Timer | 3–4 | 110–140 | gering | nicht erfüllt |
| B Meditation über FlowSpec-Abspieler | ≥6 | ≥300 (sprengt Grenze) | hoch | erfüllt |
| **Mischform**: FlowSpec-Brücke liefert Zeitpunkte, Abspielen im bestehenden Timer | 5 | 150–190 | gering–mittel | Datenquelle erfüllt, gemeinsamer Abspieler bleibt „langfristig“ |

- Glocke wird NICHT im 50-ms-Ticker der RunCard (nur Anzeige) ausgelöst, sondern an `engine.state` (ändert sich sekündlich) im Tab.
- Regeln: nur Phase 1; nie auf dem Phasenende (strikt kleiner); Abstand ≥ Dauer → keine Glocke; verpasste nicht nachholen.
- Gesperrter Bildschirm läuft über `BackgroundAudioKeeper` (bestehend); im Simulator nur bedingt prüfbar.
- Klang: PO-Frage; „gong-ende“ ist Start/Ende → verwechselbar, Empfehlung anderer Klang (Kandidaten im Entwurf zum Anhören).

### Dependencies
#161 erledigt. #168 (G8) baut auf der Meditation-Brücke auf. Watch und Live Activity unberührt.

### Befund Testumfeld (vor Phase 4 beheben)
`BackgroundMeditationUITests/test_freeMeditation_backgroundForeground_sessionStillRunning` scheitert im Simulator
reproduzierbar (2/2, 2026-12-04): Health-Blatt „Health-Zugriff“ (iOS 27.2, mit „Thema auswählen“) wird vom Helfer
nicht geschlossen, „Beenden“ erscheint nie. Der neue UI-Test startet die Meditation genauso → Helfer in Phase 4 reparieren.

### Open Questions (PO, am Entwurf)
1. Ort der Einstellung: E1 (Menüzeile, empfohlen) oder E1-alt (drittes Rädchen) oder nur in den Einstellungen.
2. Anzeige im Ring: E2 (Punkte + Zeile, empfohlen) oder E2-alt (Striche).
3. Klang: welcher der vorhandenen (nicht „Gong Ende“ empfohlen) oder ein neuer.
4. Abstände: Aus, 1, 2, 3, 5, 10, 15, 20, 30 Min (Vorschlag), Standard Aus.
5. Spec-Abweichung: „foreground-only“ in `openspec/specs/features/meditation-timer.md` ist veraltet → in Spec mitkorrigieren.

### PO-Entscheidung 2026-12-04

Gewählt: **E1** (schmale Zeile unter den Rädchen) und **E2** (orange Punkte auf dem Ring + Textzeile). Verworfen: E1-alt (drittes Rädchen), „nur in den Einstellungen“, E2-alt (Striche ohne Zeile).
Klang: **Takt** (`takt.caf`, ca. 2 s; Gong Ende verworfen wegen Verwechslung mit dem Ende).
Abstände: **Aus, 1, 2, 3, 5, 10, 15, 20, 30 Minuten**, ab Werk **Aus**.

Neue sichtbare Texte (DE / EN):
- Zeile auf der Karte „Offene Meditation“, immer sichtbar unter dem Rädchen „Ausklang“: links „🔔 Glocke“ / „🔔 Bell“; rechts der gewählte Wert: „Aus“ / „Off“ bzw. „alle 5 Min“ / „every 5 min“ (bei 1: „jede Min“ / „every min“).
- Auswahlliste beim Antippen: „Aus“, „1 Min“, „2 Min“, „3 Min“, „5 Min“, „10 Min“, „15 Min“, „20 Min“, „30 Min“ (EN „Off“, „1 min“ …).
- Laufende Meditation (nur Phase Dauer, nur wenn Glocke an und mindestens ein Punkt): unter dem Ring „Glocke alle 5 Minuten“ / „Bell every 5 minutes“ (bei 1: „Glocke jede Minute“ / „Bell every minute“).
- Ring: orange Punkte an den Glockenzeitpunkten; vergangene verblasst. Kein Punkt am Ende der Dauer; im Ausklang keine Punkte und keine Zeile.

### Phase 4 (TDD RED) — Festlegungen Tech Lead 2026-12-04

**Testumfeld repariert:** Ursache war nicht der Helfer selbst, sondern dass `BackgroundMeditationUITests` das
Start-Blatt „Health-Zugriff“ (nur „Minuten der Achtsamkeit“, liegt ab App-Start über allem, iOS 27.2) nie wegräumt;
Tab- und Play-Tipp gingen ins Leere (Video/Baum im xcresult: `HKHealthPrivacyHostAuthorizationView` 35 s lang).
Neu: `XCUIApplication.startOpenMeditation()` in `HealthSheetHelper.swift` (Start-Blatt ablehnen → Tab → Play →
optional Alert/Blatt → wartet auf „Beenden“); `BackgroundMeditationUITests` ruft `dismissStartHealthSheetIfAny()`
im setUp. Beleg: `DOCS/artifacts/feat-167-intervallglocken/helper-red-output.txt` (3/3 rot) →
`helper-green-output.txt` (grün).

**Schnittstellen (Tests prüfen genau diese):**
- `enum IntervalBells`: `offsets(durationSeconds:everySeconds:) -> [Int]`;
  `bellToPlay(elapsed: TimeInterval, offsets:, lastIndex: Int?, tolerance: TimeInterval = 3) -> (play: Int?, lastIndex: Int?)`
  (Abweichung von Spec `-> Int?`: neuer Zähler wird mitgeliefert, sonst ist „Zähler überspringt“ nicht ausdrückbar);
  `shouldCheckBell(inPhase1:gongPlayedThisPass:) -> Bool`.
- `StepCue.bell`; unbekannte Cue-Rohwerte dekodieren zu `.rest`. `FlowLook.meditation`.
- `FlowSpec(meditationMinutes:bellEveryMinutes:)`: ein Abschnitt, rounds 1, `.rest`-Strecken und `.bell` (seconds 0)
  abwechselnd, z. B. 20/5 → rest 300, bell, rest 300, bell, rest 300, bell, rest 300; `var bellOffsets: [Int]`.
- UI-Tests setzen Werte per UserDefaults-Startargument (`-bellEveryMinutes 1 -phase1Minutes 3`), kein App-Code dafür.
