---
entity_id: feature-167-intervallglocken
type: feature
created: 2026-12-04
updated: 2026-12-04
status: draft
workflow: feat-167-intervallglocken
issue: 167
epic: 160
parent: meditation-timer
---

# Intervallglocken während der Meditation (#167, Epic #160 G7)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Während der offenen Meditation klingt in festen, einstellbaren Abständen (zum Beispiel alle 5 Minuten) eine Glocke. Orange Punkte auf dem Ring zeigen, wann sie kommt. Die Meditation wird dafür als Ablauf mit Glocken-Ereignissen beschrieben (ADR 0001, Grundform „Ablauf“).

Was Henning merkt: Auf der Karte „Offene Meditation“ steht unter dem Rädchen „Ausklang“ eine Zeile „🔔 Glocke“ mit Wert. Wählt er dort einen Abstand, sieht er in der laufenden Meditation Punkte auf dem Ring und hört zu diesen Zeitpunkten die Glocke. Ab Werk ist alles aus, nichts ändert sich für bestehende Nutzung.

## Source

- Analyse und PO-Entscheidung 2026-12-04 (bindend, wörtliche Texte): `DOCS/context/feat-167-intervallglocken.md`
- Entwurf: `DOCS/artifacts/feat-167-intervallglocken/entwurf.html` (Bilder `img/entwurf-hell.png`, `img/entwurf-dunkel.png`)
- Modell: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Ablauf umfasst Intervallglocken; neue Felder optional)
- Bestehende Spec: `openspec/specs/features/meditation-timer.md`
- Format-Vorbild: `DOCS/specs/features/feature-65-gewohnheiten-von-claude.md` (eine Vorlage `_template.md` gibt es im Repo nicht)

## PO-Entscheidungen (2026-12-04, verbindlich)

1. **E1 (Ort):** schmale Zeile unter dem Rädchen „Ausklang“. Verworfen: drittes Rädchen, nur in den Einstellungen.
2. **E2 (Anzeige):** orange Punkte auf dem Ring plus Textzeile darunter. Verworfen: Striche quer über den Ring ohne Zeile.
3. **Klang:** Takt (`takt.caf`, ca. 2 s). „Gong Ende“ verworfen (Verwechslung mit dem Ende).
4. **Abstände:** Aus, 1, 2, 3, 5, 10, 15, 20, 30 Minuten; ab Werk Aus.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine neue; stützt sich auf ADR 0001.

**Entscheidung (Mischform):** Die Zeitpunkte entstehen als reine Logik (`IntervalBells`) und werden über eine FlowSpec-Brücke als Ablauf mit `StepCue.bell` beschrieben (Datenquelle nach ADR 0001). Abgespielt wird weiter im bestehenden Meditations-Timer: Der Tab löst die Glocke aus, die Engine bleibt unangetastet.

**Alternative A (nur Glocken im Timer, ohne FlowSpec):** 3–4 Dateien, ca. 110–140 Zeilen, geringstes Risiko, erfüllt ADR 0001 nicht (Meditation bliebe außerhalb des Ablauf-Modells, #168 müsste die Brücke nachholen).

**Alternative B (Meditation vollständig über den FlowSpec-Abspieler):** mindestens 6 Dateien, mindestens 300 Zeilen (sprengt die Grenze), hohes Risiko für Timer, Gongs, Health und Live Activity; erfüllt ADR 0001 ganz. Bleibt das langfristige Ziel („gemeinsamer Abspieler“), gehört in ein späteres Teil des Epics.

**Gewählt: Mischform**, weil sie die Datenquelle nach ADR 0001 liefert (G8 #168 baut darauf auf), im Limit bleibt und das Risiko gering hält.

## Scope

In Scope:

- Einstellung „Glocke“ auf der Karte „Offene Meditation“ (`@AppStorage("bellEveryMinutes")`, Minuten, 0 = aus).
- Glocke (`takt.caf` über den bestehenden `GongPlayer`) in der Phase „Dauer“ der laufenden Meditation.
- Punkte auf dem Ring und Textzeile unter dem Ring (nur Phase „Dauer“).
- Reine Logik `IntervalBells`, `StepCue.bell`, Brücke `FlowSpec(meditationMinutes:bellEveryMinutes:)`.
- `CircularRing` bekommt optional `bellMarks`, abwärtskompatibel.
- Lokalisierung DE/EN.
- Reparatur des Health-Blatt-Helfers in den UI-Tests (Testcode, siehe Testplan).
- Spec-Korrektur in `openspec/specs/features/meditation-timer.md` (siehe unten).

Nicht in Scope:

- Apple Watch (eigene Picker, Haptik, Mitteilungen) bleibt unverändert, keine Glocke dort.
- Einstiegstext (G8, #168).
- Live Activity, HealthKit, Tagebuch, `TwoPhaseTimerEngine`: unverändert.
- Lieferformat v2 / Claude-Lieferung von Glocken (#179/#180 sehen sie nicht vor).
- Gemeinsamer Ablauf-Abspieler für Meditation (Alternative B).
- Glocken im Ausklang, am Ende der Dauer oder als Vorschau beim Auswählen.

Affected Files und Estimated Changes: siehe Abschnitt „Affected Files“ (5 App-Dateien, ≈ 150–190 Zeilen App-Code).

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| #161 FlowSpec (G1) | Voraussetzung | erledigt |
| ADR 0001 Inhaltsmodell | Datenquelle Ablauf | gültig |
| `takt.caf` im Bundle | Klang | vorhanden |
| `BackgroundAudioKeeper` | Glocke bei gesperrtem Bildschirm | vorhanden, unverändert |
| #168 Einstiegstext (G8) | baut auf der Meditation-Brücke auf | offen, nachgelagert |

## Affected Files

App-Code, erwartet **≈ 150–190 Zeilen** (Grenze ±250; Tests zählen nicht). Fünf Dateien, davon eine neu:

- `Meditationstimer iOS/Models/IntervalBells.swift` (CREATE, ca. +40): reine Logik (nur Foundation). `offsets(durationSeconds:everySeconds:) -> [Int]` (k·Abstand, strikt < Dauer, k ≥ 1; Abstand ≤ 0 oder ≥ Dauer → leer) und `bellToPlay(elapsed:offsets:lastIndex:tolerance:) -> Int?` (höchstens die jüngste fällige Glocke nach `lastIndex`; Zeitpunkte, die um mehr als `tolerance` (3 s) zurückliegen, werden verworfen; nie mehrere auf einmal).
- `Meditationstimer iOS/Models/FlowSpec.swift` (MODIFY, ca. +30): `StepCue.bell` (Dekodier-Fallback für unbekannte Cues bleibt gültig) und Brücke `FlowSpec(meditationMinutes:bellEveryMinutes:)`; Zeitpunkte aus `IntervalBells`.
- `Meditationstimer iOS/UI/CircularRing.swift` (MODIFY, ca. +20): optional `bellMarks: [Double] = []` (Anteil an der Dauer), Punkte hinter dem Fortschritt gedimmt; Aufrufer ohne `bellMarks` (Atem, Workout) bleiben unverändert.
- `Meditationstimer iOS/Tabs/MeditationTab.swift` (MODIFY, ca. +70): `@AppStorage("bellEveryMinutes")`, Zeile und Auswahl in `openMeditationCard`, Auslösung in `handleEngineStateChange` nur in `.phase1`, Zähler-Reset bei Start und `resetSession`, Punkte, Zeile und Kennungen in `RunCard`.
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY, ca. +25 Zeilen JSON): neue Schlüssel DE/EN.

Tests (zählen nicht zur Grenze):

- `LeanHealthTimerTests/IntervalBellsTests.swift` (CREATE)
- `LeanHealthTimerTests/FlowSpecBridgeTests.swift` (MODIFY, Golden-Test Meditation)
- `LeanHealthTimerUITests/IntervalBellsUITests.swift` (CREATE)
- `LeanHealthTimerUITests/HealthSheetHelper.swift` (MODIFY, Reparatur)

Außerdem Dokumentation: `openspec/specs/features/meditation-timer.md` (Satz „foreground-only“ korrigieren, Abschnitt Intervallglocken ergänzen).

Unverändert: `Services/TwoPhaseTimerEngine.swift`, `Services/GongPlayer.swift`, `BackgroundAudioKeeper.swift`, Watch-App, Live-Activity-Dateien.

## Festlegungen (Tech Lead)

Verbindlich ist das beschriebene Verhalten; Namen dürfen bei der Umsetzung nur mit Begründung im RED-Bericht abweichen.

1. **Zeitpunkte:** Bei Dauer D Sekunden und Abstand A Sekunden liegen Glocken bei k·A für k ≥ 1, solange k·A < D. Ist A ≥ D, gibt es keine Glocke. Die Dauer ist die Phase „Dauer“ (`phase1Minutes`), der Ausklang zählt nicht.
2. **Verstrichene Zeit:** aus `engine.startDate` und aktuellem Datum (Datumsrechnung, nicht aus gezählten Ticks).
3. **Auslösung:** an `engine.state` im Tab (ändert sich sekündlich), nicht im 50-ms-Ticker der RunCard (der ist nur Anzeige). Nur im Zustand `.phase1`.
4. **Nicht nachholen:** Pro Auslösung wird höchstens eine Glocke gespielt, die jüngste fällige; ist ihr Zeitpunkt älter als 3 s, wird sie verworfen. Der Zähler (`lastIndex`) springt dabei über alle versäumten Glocken, sodass nichts später im Pulk nachklingt.
5. **Kein Doppelklang:** Glocken liegen strikt vor dem Phasenende (Festlegung 1). Zusätzlich spielt der Tab in einem Durchlauf, in dem Start-Gong, Phasenwechsel-Gong (`gong-dreimal`) oder End-Gong gespielt werden, keine Glocke.
6. **Klang:** `takt` (`takt.caf` in `Meditationstimer iOS/`), über `GongPlayer.play(named:)`; in UI-Tests stumm (`AudioTestMode`, `enable-testing`).
7. **Zähler-Reset:** Bei jedem Start einer Meditation und bei `resetSession` wird der Zähler zurückgesetzt. Eine Änderung des Abstands während der Meditation wirkt erst bei der nächsten Meditation (die Anzeige der laufenden Meditation nutzt den beim Start festgehaltenen Wert).
8. **Punkte:** `bellMarks[i] = offsets[i] / D` (Anteil der Dauer). Der Ring schrumpft von 1 nach 0 (`progress` = Restanteil). Ein Punkt sitzt bei Position 1 − `bellMarks[i]` des Restanteils, ist „vergangen“ (verblasst), sobald `progress` ≤ diese Position erreicht hat, und ist sonst voll orange. Kein Punkt am Ende der Dauer, keine Punkte im Ausklang.
9. **Textzeile unter dem Ring:** nur in Phase „Dauer“, nur wenn Glocke an und mindestens ein Punkt existiert.
10. **Brücke:** `FlowSpec(meditationMinutes:bellEveryMinutes:)` beschreibt die Meditation als einen Abschnitt der Dauer mit `StepCue.bell` an den Zeitpunkten der Festlegung 1. Der Tab bezieht Zeitpunkte und Punkte aus dieser Brücke; ohne Glocke liefert sie keinen `bell`-Cue. Neue Vorgaben brauchen einen Golden-Test in `FlowSpecBridgeTests` (Regel aus `CLAUDE.md`).

## Expected Behavior

- Input: Auswahl „Glocke“ auf der Karte „Offene Meditation“ (Aus, 1, 2, 3, 5, 10, 15, 20, 30 Min); Start einer offenen Meditation mit gewählter Dauer.
- Output: In der Phase „Dauer“ klingt `takt` zu jedem Zeitpunkt k·Abstand (< Dauer); der Ring zeigt orange Punkte, vergangene verblasst; darunter steht die Zeile „Glocke alle N Minuten“.
- Side effects: ein neuer AppStorage-Schlüssel `bellEveryMinutes` (Int, Standard 0); eine Audio-Datei wird genutzt (`takt.caf`, schon im Bundle, nicht umbenannt); keine neuen Permissions; kein SwiftData-Schema; Engine, Watch, Live Activity, HealthKit, Tagebuch unverändert.

### Neue sichtbare Texte (wörtlich, DE / EN)

- Zeile auf der Karte „Offene Meditation“, immer sichtbar unter dem Rädchen „Ausklang“: links „🔔 Glocke“ / „🔔 Bell“; rechts der Wert: „Aus“ / „Off“, „alle 5 Min“ / „every 5 min“ (allgemein „alle N Min“ / „every N min“; bei 1: „jede Min“ / „every min“).
- Auswahlliste beim Antippen: „Aus“, „1 Min“, „2 Min“, „3 Min“, „5 Min“, „10 Min“, „15 Min“, „20 Min“, „30 Min“ (EN „Off“, „1 min“ …).
- Laufende Meditation (nur Phase „Dauer“, nur wenn Glocke an und mindestens ein Punkt): unter dem Ring „Glocke alle 5 Minuten“ / „Bell every 5 minutes“ (allgemein „Glocke alle N Minuten“ / „Bell every N minutes“; bei 1: „Glocke jede Minute“ / „Bell every minute“).

## Kennungen (Accessibility Identifier)

- `meditation.bellInterval`: Zeile auf der Karte (Knopf, Wert als Label/Value lesbar).
- `meditation.ring`: Ring der laufenden Meditation (Container).
- `meditation.bellMark.<k>`: Punkt k (k = 1, 2, …), Wert „past“ oder „upcoming“ (accessibilityValue).
- `meditation.bellLabel`: Textzeile unter dem Ring.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests/IntervalBellsTests.swift` bzw. `FlowSpecBridgeTests.swift`, „UI“ = `LeanHealthTimerUITests/IntervalBellsUITests.swift` (Aufruf immer als `Klasse/Methode`, Nachweis nur mit `Executed N tests`, N ≥ 1).

- **AC-1 (Unit): Zeitpunkte.** Given Dauer 20 Min und Abstand 5 Min, When `offsets`, Then [300, 600, 900] (1200 fehlt: strikt kleiner als die Dauer). Given Dauer 10 Min, Abstand 1 Min, Then neun Zeitpunkte (60 … 540). Given Abstand 30 Min bei Dauer 20 Min, And Abstand = Dauer, And Abstand 0, Then leer. Tests: `testOffsetsStrictlyBeforeDuration`, `testOffsetsEveryMinuteTenMinutes`, `testOffsetsEmptyWhenIntervalAtLeastDuration`, `testOffsetsEmptyWhenOff`.
- **AC-2 (Unit): Nicht nachholen.** Given Zeitpunkte [300, 600, 900], `lastIndex` = none, elapsed = 301, Then Glocke 0. Given elapsed = 902 mit `lastIndex` = none (zwei Glocken versäumt), Then nur Glocke 2 (jüngste), nicht 0 und 1; danach `bellToPlay` mit `lastIndex` = 2 und elapsed = 903 → keine. Given elapsed = 310 (10 s nach Zeitpunkt 300 > 3 s Toleranz), Then keine Glocke, und der Zähler überspringt Index 0. Given elapsed = 299, Then keine. Tests: `testBellDueIsPlayedOnce`, `testMissedBellsAreNotCaughtUpInBulk`, `testStaleBellIsDiscarded`, `testNothingBeforeFirstOffset`.
- **AC-3 (Unit): Brücke.** Given `FlowSpec(meditationMinutes: 20, bellEveryMinutes: 5)`, Then enthält die Spec genau drei `bell`-Cues bei 300/600/900 s, Gesamtdauer 20 Min; mit `bellEveryMinutes: 0` oder Abstand ≥ Dauer keinen `bell`-Cue; Atem- und Workout-Brücken unverändert (bestehende Golden-Tests grün); ein Codable-Roundtrip mit `bell` und ein Dekodieren eines unbekannten Cue-Werts brechen nicht ab. Tests: `testMeditationFlowSpecGoldenWithBells`, `testMeditationFlowSpecWithoutBells`, `testBellCueCodableRoundtripAndFallback`.
- **AC-4 (UI): Zeile und Standard.** Given frischer Start (Standardwert), When Tab „Meditation“ offen, Then gibt es `meditation.bellInterval` mit sichtbarem Wert „Aus“ (bzw. „Off“) und der Zeile unter dem Rädchen „Ausklang“ (Lage: Unterkante des Rädchens < Oberkante der Zeile). Test: `testBellRowShowsOffByDefault`.
- **AC-5 (UI): Auswahl gespeichert.** Given Tab „Meditation“, When `meditation.bellInterval` angetippt und „5 Min“ gewählt, Then zeigt die Zeile „alle 5 Min“; die Liste enthält genau Aus, 1, 2, 3, 5, 10, 15, 20, 30; nach App-Neustart (ohne Reset der UserDefaults) zeigt die Zeile weiter „alle 5 Min“; Wahl „1 Min“ zeigt „jede Min“; Wahl „Aus“ zeigt „Aus“. Tests: `testBellIntervalSelectionIsPersisted`, `testBellOptionsListIsComplete`, `testBellEveryMinuteWording`.
- **AC-6 (UI): Punkte zählen und verblassen.** Given Dauer und Abstand so gewählt (Testwege siehe Testplan), dass genau N Punkte entstehen (z. B. Dauer 3 Min, Abstand 1 Min → 2 Punkte), When die Meditation läuft, Then existieren `meditation.bellMark.1` und `.2`, aber kein `.3`; nach Ablauf des ersten Zeitpunkts steht `meditation.bellMark.1` auf „past“ und `.2` auf „upcoming“. Test: `testRingShowsBellMarksAndFadesPastOnes`.
- **AC-7 (UI): Zeile unter dem Ring.** Given Glocke „alle 1 Min“ und Dauer 3 Min, When die Meditation in der Phase „Dauer“ läuft, Then existiert `meditation.bellLabel` mit dem Text „Glocke jede Minute“; Given Glocke „alle 5 Min“ und Dauer 20 Min, Then „Glocke alle 5 Minuten“. Given Glocke Aus, And Given Abstand ≥ Dauer (kein Punkt), And Given Phase Ausklang, Then existiert `meditation.bellLabel` nicht (und es gibt keine `meditation.bellMark.*`). Tests: `testBellLabelWordingWhileRunning`, `testBellLabelAbsentWhenOffOrNoMark`, `testBellMarksAndLabelAbsentInClosingPhase`.
- **AC-8 (UI): Kein Punkt am Ende.** Given Dauer 5 Min und Abstand 5 Min, Then gibt es keine `meditation.bellMark.*` und keine Zeile (zusammen mit AC-1 belegt, dass das Ende nicht doppelt klingt). Test: `testNoMarkAtEndOfDuration`.
- **AC-9 (Unit/UI): Kein Doppelklang und kein Pulk.** Die Auslöse-Logik des Tabs ruft `bellToPlay` nur im Zustand `.phase1` und nie im selben Durchlauf mit Start-, Phasenwechsel- oder End-Gong auf; belegt durch Unit-Test der Entscheidungsfunktion (`testNoBellInSameTickAsPhaseGong`, `testNoBellOutsidePhase1`) und durch den Walk-Test im Simulator (Konsolen-Protokoll: je Zeitpunkt höchstens ein `takt`).
- **AC-10 (UI): Bestand läuft.** Given Glocke Aus (Standard), Then verhält sich die Meditation wie bisher: Start, Phasenwechsel, Ende, Tagebuch; `BackgroundMeditationUITests/test_freeMeditation_backgroundForeground_sessionStillRunning` ist grün (nach Reparatur des Helfers), Atem- und Workout-Ringe unverändert (bestehende UI-Tests grün).
- **AC-11 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; App-Code-Diff höchstens 250 Zeilen (erwartet 150–190), keine Funktion über 50 Zeilen; `IntervalBells.swift` importiert nur `Foundation`; `TwoPhaseTimerEngine.swift`, `GongPlayer.swift` und die Watch-Dateien unverändert (Diff leer); Protokoll `Executed N tests` mit N ≥ 1.

## Randfälle

- **Abstand ≥ Dauer:** keine Glocke, keine Punkte, keine Zeile (Zeile auf der Karte zeigt weiter den gewählten Wert).
- **Dauer wird nach Wahl des Abstands verändert:** Punkte und Zeile werden beim Start aus den dann gültigen Werten berechnet; ist der Abstand ≥ Dauer, entfallen sie.
- **Glocke fällt auf Phasenwechsel oder Ende:** kann nicht auftreten (strikt kleiner als die Dauer), zusätzlich Schutz nach Festlegung 5.
- **Unterbrechung (Anruf, Audio-Stopp) oder kurz hängender Ticker:** Verpasste Glocken werden nicht im Pulk nachgeholt; höchstens die jüngste, wenn sie nicht älter als 3 s ist.
- **Bildschirm gesperrt:** Glocken laufen über den bestehenden `BackgroundAudioKeeper` (stille Endlosschleife, `UIBackgroundModes` audio). Im Simulator nur bedingt prüfbar (siehe Risiken).
- **Abbruch (Beenden) mitten in der Dauer:** Zähler wird zurückgesetzt, nächste Meditation beginnt wieder bei Glocke 1.
- **Bewegung reduzieren / Dunkel / Hell:** Punkte bleiben sichtbar (Orange auf Ring, keine Animation nötig); verblasst = geringere Deckkraft, in beiden Erscheinungsbildern erkennbar.
- **Lieferung/Altbestand:** `bellEveryMinutes` fehlt → 0 (aus); keine Migration nötig.
- **Watch läuft parallel:** unberührt; die Watch hat keine Glocke.

## Test Plan

- [ ] Unit (`IntervalBellsTests`, neu): AC-1, AC-2, AC-9 (Entscheidungsfunktion). Pflichttests, die Nutzen beweisen: strikte Grenze am Ende, kein Pulk bei versäumten Glocken, Verwerfen veralteter Glocken.
- [ ] Unit (`FlowSpecBridgeTests`, erweitert): AC-3, Golden-Test Meditation mit und ohne Glocken.
- [ ] UI (`IntervalBellsUITests`, neu): AC-4 bis AC-8. Damit Punkte und Verblassen in kurzer Zeit prüfbar sind, setzt der Test über Startargumente `bellEveryMinutes` und `phase1Minutes` per UserDefaults (Argument `-bellEveryMinutes 1 -phase1Minutes 3`); Verblassen wird nach dem ersten Zeitpunkt (ca. 60 s) über `meditation.bellMark.1` mit Wert „past“ abgefragt. Aufruf: `./Scripts/run-uitests.sh IntervalBellsUITests/<Methode>`.
- [ ] Testumfeld-Reparatur (Teil von Phase 4, Testcode): Der Helfer `LeanHealthTimerUITests/HealthSheetHelper.swift` schließt unter iOS 27.2 das Blatt „Health-Zugriff“ (mit „Thema auswählen“) nicht; `BackgroundMeditationUITests/test_freeMeditation_backgroundForeground_sessionStillRunning` scheitert deshalb reproduzierbar (2/2 am 2026-12-04, „Beenden“ erscheint nie). Der Helfer wird so angepasst, dass dieses Blatt geschlossen wird (Reparatur zuerst, mit RED-Beleg am bestehenden Test, dann GREEN). Der neue UI-Test startet die Meditation mit demselben Helfer; ohne Reparatur wäre er nicht lauffähig.
- [ ] Bestand grün: `BackgroundMeditationUITests` (komplette Klasse), Atem-/Workout-Ring-Tests, `FlowSpecBridgeTests` (alle bisherigen Golden-Tests).
- [ ] RED-Beleg: neue Tests scheitern zuerst (Typen und Kennungen fehlen).
- [ ] Walk-Test als Nutzer im Simulator vor Übergabe: Glocke „alle 1 Min“ wählen, Meditation 3 Min starten, Punkte und Zeile sehen, ersten Punkt verblassen sehen, im Konsolen-Protokoll genau einen `takt` je Zeitpunkt und keinen am Phasenende belegen, Screenshots Dunkel und Hell (kein Gerät von Henning). Gesperrter Bildschirm ist im Simulator nur über die Konsolen-Diagnose des Audio-Keepers belegbar.

## Definition of Done

- [ ] AC-1 bis AC-11 erfüllt, alle neuen Unit- und UI-Tests grün (`Executed N tests`, N ≥ 1)
- [ ] Health-Blatt-Helfer repariert, `BackgroundMeditationUITests` komplett grün
- [ ] Bestehende Unit- und UI-Tests (Atem, Workout, FlowSpec-Golden-Tests) grün
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code ≤ 250 Zeilen, keine Funktion > 50 Zeilen
- [ ] DE/EN-Texte in `Localizable.xcstrings` übersetzt (keine Großbuchstaben-Schlüssel im Debug)
- [ ] Walk-Test im Simulator mit Screenshots Hell/Dunkel und Konsolen-Beleg für `takt`
- [ ] `openspec/specs/features/meditation-timer.md` korrigiert und ergänzt, CLAUDE.md-Abschnitt Ablauf-Modell um Meditation-Brücke ergänzt

## Lokalisierung

Datei `Meditationstimer iOS/Localizable.xcstrings`, Schlüssel = englischer Quelltext, DE und EN mit `"extractionState": "manual"` und `"state": "translated"` (sonst erscheinen Schlüssel im Debug-Build in Großbuchstaben, Memory Bug 38):

- „Bell“ / „Glocke“ (Zeile, der Emoji „🔔“ steht im Code vor dem Text)
- „Off“ / „Aus“
- „every %lld min“ / „alle %lld Min“
- „every min“ / „jede Min“
- „%lld min“ / „%lld Min“ (Auswahlliste; vorhandener Schlüssel wird wiederverwendet, falls schon vorhanden)
- „Bell every %lld minutes“ / „Glocke alle %lld Minuten“
- „Bell every minute“ / „Glocke jede Minute“

## Spec-Korrektur

`openspec/specs/features/meditation-timer.md` sagt im Einleitungssatz, der Timer laufe „in foreground-only mode“. Das ist veraltet: Der Hintergrund läuft über `BackgroundAudioKeeper` (stille Endlosschleife, `UIBackgroundModes` audio), dadurch feuern Gongs auch bei gesperrtem Bildschirm. Der Satz wird in Phase 7 (Doku) korrigiert und um einen Abschnitt „Intervallglocken“ (diese Spec) ergänzt.

## Risiken

- **Glocke bei gesperrtem Bildschirm:** hängt am Stilleschleifen-Mechanismus; bei Unterbrechung (Anruf, anderer Audio-Fokus) wird die App ohne Audio angehalten (Apple-Forum 687587, 746319, 839578). Gegenmaßnahme: Nichtnachholen im Pulk (AC-2); Restrisiko dokumentiert, im Simulator nicht vollständig prüfbar.
- **Zusammenfallen mit Gongs:** durch strikte Grenze und Schutz in der Auslösung abgedeckt (AC-1, AC-9).
- **Auslösung am sekündlichen `engine.state`:** Glocke kann bis zu etwa 1 s nach dem Sollzeitpunkt klingen; Toleranz 3 s deckt das ab. Würde der State nicht regelmäßig wechseln, müsste ein eigener Sekundentakt her; die Umsetzung prüft das im RED-Bericht (Quelle der Takte im Tab nennen).
- **Mischform statt gemeinsamem Abspieler:** Die Zeitpunkte stehen doppelt (Brücke als Beschreibung, Tab als Abspieler). Gegenmaßnahme: der Tab liest Zeitpunkte ausschließlich aus der Brücke, keine zweite Berechnung.
- **UI-Test-Dauer:** AC-6 braucht rund eine Minute Laufzeit für „past“; einmalig akzeptiert, nicht Teil der Komplett-Suite-Absicherung kleinerer Änderungen.
- **Testumfeld:** Health-Blatt-Helfer unter iOS 27.2 (siehe Testplan); bleibt die Reparatur offen, sind alle Start-Tests der Meditation blockiert.
- **Budget:** erwartet 150–190 Zeilen App-Code; bei Überschreitung von 250 STOP und Rückfrage mit Schätzung.

## Alternativen (verworfen)

- **A, nur Glocken im Timer:** siehe Architektur-Entscheidung.
- **B, Meditation vollständig als FlowSpec-Abspieler:** sprengt das Limit, hohes Risiko.
- **Drittes Rädchen „Glocke“ (E1-alt):** vom PO verworfen.
- **Striche quer über den Ring ohne Zeile (E2-alt):** vom PO verworfen.
- **Klang „Gong Ende“:** vom PO verworfen (Verwechslung mit dem Ende).
- **Glocken nachholen:** verworfen, würde nach Unterbrechung im Pulk klingen.

## Changelog

- 2026-12-04: Initial spec created (Issue #167, Epic #160 G7)
