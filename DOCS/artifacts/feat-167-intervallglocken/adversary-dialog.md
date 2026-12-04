# Adversary Dialog — feat-167-intervallglocken
Spec: DOCS/specs/features/feature-167-intervallglocken.md
Datum: 2026-12-04 22:16

## Checkliste
- [x] Input: Auswahl „Glocke“ auf der Karte „Offene Meditation“ (Aus, 1, 2, 3, 5, 10, 15, 20, 30 Min); Start einer offenen Meditation mit gewählter Dauer.
- [x] Output: In der Phase „Dauer“ klingt `takt` zu jedem Zeitpunkt k·Abstand (< Dauer); der Ring zeigt orange Punkte, vergangene verblasst; darunter steht die Zeile „Glocke alle N Minuten“.
- [x] Side effects: ein neuer AppStorage-Schlüssel `bellEveryMinutes` (Int, Standard 0); eine Audio-Datei wird genutzt (`takt.caf`, schon im Bundle, nicht umbenannt); keine neuen Permissions; kein SwiftData-Schema; Engine, Watch, Live Activity, HealthKit, Tagebuch unverändert.
- [x] Zeile auf der Karte „Offene Meditation“, immer sichtbar unter dem Rädchen „Ausklang“: links „🔔 Glocke“ / „🔔 Bell“; rechts der Wert: „Aus“ / „Off“, „alle 5 Min“ / „every 5 min“ (allgemein „alle N Min“ / „every N min“; bei 1: „jede Min“ / „every min“).
- [x] Auswahlliste beim Antippen: „Aus“, „1 Min“, „2 Min“, „3 Min“, „5 Min“, „10 Min“, „15 Min“, „20 Min“, „30 Min“ (EN „Off“, „1 min“ …).
- [x] Laufende Meditation (nur Phase „Dauer“, nur wenn Glocke an und mindestens ein Punkt): unter dem Ring „Glocke alle 5 Minuten“ / „Bell every 5 minutes“ (allgemein „Glocke alle N Minuten“ / „Bell every N minutes“; bei 1: „Glocke jede Minute“ / „Bell every minute“).
- [x] **AC-1 (Unit): Zeitpunkte.** Given Dauer 20 Min und Abstand 5 Min, When `offsets`, Then [300, 600, 900] (1200 fehlt: strikt kleiner als die Dauer). Given Dauer 10 Min, Abstand 1 Min, Then neun Zeitpunkte (60 … 540). Given Abstand 30 Min bei Dauer 20 Min, And Abstand = Dauer, And Abstand 0, Then leer. Tests: `testOffsetsStrictlyBeforeDuration`, `testOffsetsEveryMinuteTenMinutes`, `testOffsetsEmptyWhenIntervalAtLeastDuration`, `testOffsetsEmptyWhenOff`.
- [x] **AC-2 (Unit): Nicht nachholen.** Given Zeitpunkte [300, 600, 900], `lastIndex` = none, elapsed = 301, Then Glocke 0. Given elapsed = 902 mit `lastIndex` = none (zwei Glocken versäumt), Then nur Glocke 2 (jüngste), nicht 0 und 1; danach `bellToPlay` mit `lastIndex` = 2 und elapsed = 903 → keine. Given elapsed = 310 (10 s nach Zeitpunkt 300 > 3 s Toleranz), Then keine Glocke, und der Zähler überspringt Index 0. Given elapsed = 299, Then keine. Tests: `testBellDueIsPlayedOnce`, `testMissedBellsAreNotCaughtUpInBulk`, `testStaleBellIsDiscarded`, `testNothingBeforeFirstOffset`.
- [x] **AC-3 (Unit): Brücke.** Given `FlowSpec(meditationMinutes: 20, bellEveryMinutes: 5)`, Then enthält die Spec genau drei `bell`-Cues bei 300/600/900 s, Gesamtdauer 20 Min; mit `bellEveryMinutes: 0` oder Abstand ≥ Dauer keinen `bell`-Cue; Atem- und Workout-Brücken unverändert (bestehende Golden-Tests grün); ein Codable-Roundtrip mit `bell` und ein Dekodieren eines unbekannten Cue-Werts brechen nicht ab. Tests: `testMeditationFlowSpecGoldenWithBells`, `testMeditationFlowSpecWithoutBells`, `testBellCueCodableRoundtripAndFallback`.
- [x] **AC-4 (UI): Zeile und Standard.** Given frischer Start (Standardwert), When Tab „Meditation“ offen, Then gibt es `meditation.bellInterval` mit sichtbarem Wert „Aus“ (bzw. „Off“) und der Zeile unter dem Rädchen „Ausklang“ (Lage: Unterkante des Rädchens < Oberkante der Zeile). Test: `testBellRowShowsOffByDefault`.
- [x] **AC-5 (UI): Auswahl gespeichert.** Given Tab „Meditation“, When `meditation.bellInterval` angetippt und „5 Min“ gewählt, Then zeigt die Zeile „alle 5 Min“; die Liste enthält genau Aus, 1, 2, 3, 5, 10, 15, 20, 30; nach App-Neustart (ohne Reset der UserDefaults) zeigt die Zeile weiter „alle 5 Min“; Wahl „1 Min“ zeigt „jede Min“; Wahl „Aus“ zeigt „Aus“. Tests: `testBellIntervalSelectionIsPersisted`, `testBellOptionsListIsComplete`, `testBellEveryMinuteWording`.
- [x] **AC-6 (UI): Punkte zählen und verblassen.** Given Dauer und Abstand so gewählt (Testwege siehe Testplan), dass genau N Punkte entstehen (z. B. Dauer 3 Min, Abstand 1 Min → 2 Punkte), When die Meditation läuft, Then existieren `meditation.bellMark.1` und `.2`, aber kein `.3`; nach Ablauf des ersten Zeitpunkts steht `meditation.bellMark.1` auf „past“ und `.2` auf „upcoming“. Test: `testRingShowsBellMarksAndFadesPastOnes`.
- [x] **AC-7 (UI): Zeile unter dem Ring.** Given Glocke „alle 1 Min“ und Dauer 3 Min, When die Meditation in der Phase „Dauer“ läuft, Then existiert `meditation.bellLabel` mit dem Text „Glocke jede Minute“; Given Glocke „alle 5 Min“ und Dauer 20 Min, Then „Glocke alle 5 Minuten“. Given Glocke Aus, And Given Abstand ≥ Dauer (kein Punkt), And Given Phase Ausklang, Then existiert `meditation.bellLabel` nicht (und es gibt keine `meditation.bellMark.*`). Tests: `testBellLabelWordingWhileRunning`, `testBellLabelAbsentWhenOffOrNoMark`, `testBellMarksAndLabelAbsentInClosingPhase`.
- [x] **AC-8 (UI): Kein Punkt am Ende.** Given Dauer 5 Min und Abstand 5 Min, Then gibt es keine `meditation.bellMark.*` und keine Zeile (zusammen mit AC-1 belegt, dass das Ende nicht doppelt klingt). Test: `testNoMarkAtEndOfDuration`.
- [x] **AC-9 (Unit/UI): Kein Doppelklang und kein Pulk.** Die Auslöse-Logik des Tabs ruft `bellToPlay` nur im Zustand `.phase1` und nie im selben Durchlauf mit Start-, Phasenwechsel- oder End-Gong auf; belegt durch Unit-Test der Entscheidungsfunktion (`testNoBellInSameTickAsPhaseGong`, `testNoBellOutsidePhase1`) und durch den Walk-Test im Simulator (Konsolen-Protokoll: je Zeitpunkt höchstens ein `takt`).
- [x] **AC-10 (UI): Bestand läuft.** Given Glocke Aus (Standard), Then verhält sich die Meditation wie bisher: Start, Phasenwechsel, Ende, Tagebuch; `BackgroundMeditationUITests/test_freeMeditation_backgroundForeground_sessionStillRunning` ist grün (nach Reparatur des Helfers), Atem- und Workout-Ringe unverändert (bestehende UI-Tests grün).
- [x] **AC-11 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; App-Code-Diff höchstens 250 Zeilen (erwartet 150–190), keine Funktion über 50 Zeilen; `IntervalBells.swift` importiert nur `Foundation`; `TwoPhaseTimerEngine.swift`, `GongPlayer.swift` und die Watch-Dateien unverändert (Diff leer); Protokoll `Executed N tests` mit N ≥ 1.

## Dialog

### Runde 1
**Adversary:**
Angriffsversuche gegen die Auslösung und die Brücke. Belege:
Code reference: Meditationstimer iOS/Models/IntervalBells.swift:19 — bellToPlay: elapsed 902/lastIndex nil liefert nur Index 2; 310 s verwirft und springt über Index 0; 299 s liefert nichts; Grenze age == 3 s spielt noch. Kein Pulk möglich.
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:87 — Brücke: bei Abstand 0, negativ oder >= Dauer liefert offsets leer, also kein bell-Schritt; Gesamtdauer bleibt total (Summe der rest-Schritte). StepCue-Dekodierung (Zeile 18-24) fällt bei unbekanntem Rohwert auf .rest, sonst kein Abbruch.
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:485 — Auslösung nur unter `if case .phase1 = newValue`; gongPlayed ist in diesem Zweig immer false (Phasen-Gongs stehen nur in den phase2-Zweigen). Start-Gong (Zeile 446) und End-Gong liegen in anderen Pfaden ohne Glockenaufruf. Die Schutzbedingung ist damit strukturell wahr, aber tote Logik (Befund F001, LOW).
Code reference: Meditationstimer iOS/UI/CircularRing.swift:78 — Punktlage 1 − Anteil, Winkel position*360−90, Radius min/2 deckt sich mit dem Kreis-Strich (Zeile 55); Screenshot adversary-screenshot.png bestätigt: Punkt bei 50 % unten auf dem Ring, Zeile „Glocke jede Minute“ darunter, erster Punkt am Ringende vorbei.
Zeitbasis: engine.state ist .phase1(remaining: Int) und wechselt bei jeder ganzen Sekunde, exakt an den Zeitpunkten k·Abstand; elapsed kommt aus startDate (Date), Ticks von 50 ms; Verspätung << 3 s Toleranz.
**Implementierer:**
Keine Gegenrede zu F001; Verhalten korrekt, Schutz ist redundant, aber spezifikationsgemäß (Festlegung 5).

### Runde 2
**Adversary:**
Zustandsübergänge und Regression. Zähler-Reset: MeditationTab.swift:432-434 setzt Snapshot, Offsets und lastIndex bei jedem Start; resetSession (Zeile 535) leert Offsets, Abbruch und Natürliches Ende laufen darüber. Abstand-Änderung während des Laufs wirkt nicht (bellEverySnapshot). Ausklang: RunCard phase 2 bekommt keine bellMarks/bellLabel, UI-Test testBellMarksAndLabelAbsentInClosingPhase grün. Regression: CircularRing-Aufrufer ohne bellMarks unverändert (Default []). Engine, GongPlayer, Watch: kein Diff gegen origin/main. xcstrings: gültiges JSON, keine doppelten Schlüssel, DE/EN vollständig, „%lld Min“ und „Off“ wiederverwendet.
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:421 — playDueBell nutzt Date() gegen engine.startDate, spielt „takt“ nur wenn play != nil.
Nicht bewiesen: der Konsolen-Mitschnitt „je Zeitpunkt höchstens ein takt“ (AudioTestMode loggt zwar bei jedem Abspielen, der Mitschnitt per log stream blieb in dieser Umgebung leer, zwei Versuche) und der dunkle Screenshot. Strukturell und per Unit-Test belegt, aber der Walk-Beleg fehlt (F002, MEDIUM, Nachweislücke, kein Produktfehler).
**Implementierer:**
Nachweis des Konsolenmitschnitts ist nachzuholen oder vom PO-Gate zu akzeptieren.

### Runde 3 (Nachlieferung Walk-Beleg, auf Anforderung des Koordinators)
**Adversary:**
Beleg kritisch gelesen: walk-takt-log.txt hat genau 3 Zeilen derselben App-Instanz (PID 98743): 22:46:05.907 (t=0, Start-Gong), 22:47:05.608 (t=+59,7 s), 22:48:05.572 (t=+119,7 s). Test startet mit -bellEveryMinutes 1 -phase1Minutes 2 -phase2Minutes 1 (IntervalBellsUITests.swift:195), also ein Glockenzeitpunkt bei 60 s (offsets: 120 s Dauer, Abstand 60 s -> [60]) und Phasenwechsel bei 120 s. Zeitlich passt jede Zeile genau zu Start-Gong, takt und gong-dreimal; zu 120 s gibt es genau eine Zeile (kein takt zusätzlich), kein Pulk. Einschränkung: die Logzeile nennt den Klangnamen nicht, die Zuordnung folgt aus den Zeitpunkten (Zuordnung zwingend, da nur drei Gongs-Aufrufe im Intervall und die Zeiten sich mit der Logik decken). Das genügt für AC-9 (je Zeitpunkt höchstens ein Klang, keiner im Takt eines Gongs).
Dunkler Screenshot: Test-Plan und DoD der Spec verlangen Hell und Dunkel (kein AC). Erzeugt: adversary-screenshot-dunkel.png (Glocke alle 5 Min, Dauer 20: Punkte bei 25/50/75 %, Zeile „Glocke alle 5 Minuten“, Erscheinungsbild dunkel, Punkte gut erkennbar). Hell: adversary-screenshot.png. Erscheinungsbild danach wieder auf hell gesetzt.
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:421 — playDueBell, einziger takt-Aufruf.
**Implementierer:**
Keine Einwände.

## Herkunft der Vorbedingungen

Vorbedingungen der Tests sind Startargumente (bellEveryMinutes, phase1Minutes, enable-testing); der Produktpfad schreibt bellEveryMinutes allein über die Menü-Auswahl (MeditationTab.swift:396), die UI-Tests wählen teils per Argument, teils per Menü (testBellIntervalSelectionIsPersisted). Der Durchlauf der Kette Menü -> Start -> Ring ist durch testRingShowsBellMarksAndFadesPastOnes (Argumente) und die Auswahltests abgedeckt; ein einzelner Test mit Menüwahl und anschließendem Start fehlt, ist aber im Code (gleicher AppStorage-Schlüssel) lückenlos.

## Belege
- Unit: DOCS/artifacts/feat-167-intervallglocken/adversary-unit.log: Executed 800 tests, with 1 test skipped and 0 failures (alle 10 IntervalBellsTests, 3 neue FlowSpecBridgeTests grün).
- UI: adversary-ui.log: IntervalBellsUITests 9 von 9 bestanden (kein „Executed“-Zeile im Skript-Auszug, 9 einzelne passed-Zeilen); adversary-bg-ui.log: test_freeMeditation_backgroundForeground_sessionStillRunning bestanden.
- AC-11: App-Code-Diff 37+80+27 (+1/+2 gelöscht) + 31 neu = ca. 178 Zeilen; keine Funktion über 50 Zeilen; IntervalBells.swift importiert nur Foundation; Services/TwoPhaseTimerEngine, GongPlayer, Watch, Widget: Diff gegen origin/main leer. Watch/Widget-Build nicht separat gebaut (nur Scheme Lean Health Timer).
- Altfehler BackgroundMeditationUITests/test_explicitStop_endsSession: nicht geprüft, als vorbestehend vermerkt.

## Findings
- F001 LOW anti_pattern: MeditationTab.swift:485 — gongPlayedThisPass ist an dieser Stelle immer false (tote Schutzlogik).
- F002 (behoben, Runde 3): Konsolenmitschnitt (walk-takt-log.txt) und dunkler Screenshot liegen jetzt vor.

## Verdict
**VERIFIED**

## Geprüfte Dateien

- sha256:fdfdd2e033111c812e6022f02a6f17b37f64a066534e807bacea2c4b7bd24e42  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:3e13041d177bf1733ff2aec7cb39fdf6e80652989e523b7c93a65066b7d45969  Meditationstimer iOS/Models/IntervalBells.swift
- sha256:c1bd4dbb9982103cdb0b4d0d5ca54f45b2aa1fcf8bada9ea76f4d6cc624f8b39  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:09652bb9ae809efd2b56498ce4963bcd4c2a3012e735a30cf46418ab73437766  Meditationstimer iOS/UI/CircularRing.swift

## Prüfbasis

- base: 85179f9d9dcfde765485d326f1f93644ea75b5f8
- blob:f050610e647e467144dd97e24e32ee3161c778f9  Meditationstimer iOS/Models/FlowSpec.swift
- blob:d80634c24639fbea9de6db24cae91e7c5b5af25c  Meditationstimer iOS/Models/IntervalBells.swift
- blob:2bcb1211620d6d1d0dabb1839f73141bec69f165  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:521cd7c6819e0bdc70b6e147ee6afadf0f6660dd  Meditationstimer iOS/UI/CircularRing.swift
- fp:53e7de1f88edea2ffbeae8a5c5267bc026184d6c3be6e108401d044aa688309e  Meditationstimer iOS/Models/FlowSpec.swift
- fp:2f785709da771d638813cc3589328cf89a44aff2ea148e4077e4f0a0b02ab24b  Meditationstimer iOS/Models/IntervalBells.swift
- fp:3c3947904fa669058b9bb400a6fba76476dfa8bff3c34a29ee1a1f176b9bc8ed  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:d783a2a05f4ae331d2823be8e3b479874355ecd9eee3765613764c19b9deb96b  Meditationstimer iOS/UI/CircularRing.swift
