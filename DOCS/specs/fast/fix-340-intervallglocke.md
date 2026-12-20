---
entity_id: fix-340-intervallglocke
type: bugfix
created: 2026-12-20
updated: 2026-12-20
status: draft
workflow: fix-340-intervallglocke
issue: 340
epic: 326
---

# Mini-Spec: Die Glocke zwischendurch klingt wie eine Glocke (#340)

Von Claude lieferbar: ja, ohne Formatänderung; gelieferte Meditationen mit Zwischenglocken bekommen den neuen Klang von selbst.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Meditation. **Baustein:** Glocke im Abschnitt und Intervallglocke.
- **Gibt es schon:** Zeitpunkte, Anzeige, leise Glocke, Startgong, Dreifach-Schlag beim Wechsel zum Ausklang.
- **Echter Unterschied:** nur der Klang. Heute spielt `takt` (hart, −13,8 LUFS, nach 0,5 s fast weg), gewünscht ist die Glocke aus `gong-dreimal`.

## Ursache

`MeditationTab.swift:466` und `AtemView.swift:201`, `:645` spielen `takt`. So gewählt in #167, abgelöst durch Hennings Befund vom 20.12.2026.

## Entscheidungen

1. **Neue Datei `glocke.caf`:** der dritte Schlag aus `gong-dreimal` (einziger mit vollständigem Ausklingen), ab 10 ms vor dem Anschlag, 5 ms Einblendung, sonst unveränderte Abtastwerte (PCM 16 Bit, mono, 44,1 kHz), rund 6 s. Keine Verstärkung, damit die Lautstärke dem Dreifach-Schlag gleicht.
   *Alternative:* `gong-ende` verwenden (schon vorhanden); verworfen, weil er mit dem Ende verwechselbar ist (#167) und Henning den anderen Klang nennt.
2. **Ein Schlag**, drei bleiben das Zeichen für den Ausklang.
3. **Eine Quelle für den Klangnamen:** `IntervalBells.sound = "glocke"`, genutzt in beiden Tabs.
4. **Leise Glocke (`bell.soft`):** Faktor 0,5 statt 0,35, nur für `glocke`. Grund: Die Aufnahme ist rund 25 dB leiser als die übrigen Klänge, mit 0,35 wäre die leise Glocke bei halber Gerätelautstärke kaum hörbar. Der leise Startgong `gong-ende` behält 0,35.
   *Alternative:* 0,35 für alles, verworfen aus demselben Grund.
5. **`takt.caf` entfällt**, weil nichts in der App es danach noch abspielt.
6. **Abgrenzung #341:** Klänge im Workout bleiben unverändert. `glocke.caf` steht #341 zur Verfügung.

Keine ADR kippt; die Klangfestlegungen in #167, #211 und #308 („übrige Glocken bleiben `takt`“) sind abgelöst.

## Scope

App-Code: `Models/IntervalBells.swift`, `Tabs/MeditationTab.swift`, `Tabs/AtemView.swift` (zusammen rund 15 Zeilen). Klang: `glocke.caf` neu, `takt.caf` weg. Keine neuen Berechtigungen, keine AppStorage-Schlüssel, keine neuen sichtbaren Texte.
Tests: `KetteMeditationUnitTests`, `KetteMeditationHilfe`, `KetteMeditationKlangUITests`, neuer Test für die Klangdatei. Doku: `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/wirkungstabelle.md`, `Meditationstimer iOS/CLAUDE.md`, Beschreibung in `zusatz-s5-startgong-runden.json`.

## Acceptance Criteria

- **AC-1:** Given eine freie Meditation mit Glocke alle N Minuten / When ein Glockenzeitpunkt erreicht ist / Then spielt die App `IntervalBells.sound` = `glocke`, und kein App-Code der Meditation nennt mehr `takt`.
- **AC-2:** Given eine gelieferte Meditation (Lieferprobe `zusatz-s5-startgong-runden`) / When sie im Simulator durchläuft / Then nennt das Klangprotokoll für alle Glocken nach der ersten `glocke:soft` bzw. `glocke:normal`, und die leise Glocke spielt mit Faktor 0,5.
- **AC-3:** Given dieselben Sitzungen / When Start, Wechsel zum Ausklang und Ende erreicht werden / Then spielen unverändert `gong-ende`, `gong-dreimal`, `gong-ende`, der leise Startgong weiter mit 0,35.
- **AC-4:** Given `glocke.caf` und `gong-dreimal.caf` / When ein Test beide Dateien misst / Then weicht der Spitzenpegel höchstens 1 dB ab, die Datei enthält genau einen Anschlag, dauert 5 bis 7 s und endet in Stille.
- **AC-5:** Given Intervallglocken bei 1 Minute Abstand / When die bestehenden Tests zu Zeitpunkten, versäumten Glocken und Marken laufen / Then sind sie unverändert grün; Tonsitzung, Hintergrundklang und Sperrbildschirm-Code bleiben unberührt.
- **AC-6:** Given Vertrag, Wirkungstabelle und Entwicklerdoku / When man die Zwischenglocke nachschlägt / Then steht dort `glocke` statt `takt`, und `test-wirkungstabelle.sh` sowie `test-vertrag.sh` sind grün.

## Test Plan

1. **Unit (zuerst rot):** `KetteMeditationUnitTests` (`testKlangEntscheidungSoft`, `testBellSoundErsteGlocke`) erwarten `glocke:*` und Faktor 0,5; neuer Test `GlockeKlangTests` misst Dateien (AC-4), prüft `IntervalBells.sound`, und dass die Datei im App-Paket liegt (AC-1, AC-2, AC-3, AC-4).
2. **UI im Simulator:** `KetteMeditationKlangUITests` (Klangprotokoll, AC-2, AC-3) und `IntervalBellsUITests` (AC-5).
3. **Skripte:** `Scripts/test-vertrag.sh`, `Tests/release/test-wirkungstabelle.sh` (AC-6).

## Definition of Done

- [ ] Alle Tests oben grün mit mindestens einem ausgeführten Test je Lauf
- [ ] Klangprobe liegt Henning als Datei vor (ob der Klang gefällt, kann kein Test sagen)
- [ ] Vertrag, Wirkungstabelle und Entwicklerdoku nennen `glocke`
- [ ] Hinweis an #341, dass `glocke.caf` bereitsteht
