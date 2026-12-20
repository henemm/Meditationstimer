# Adversary Dialog — fix-340-intervallglocke
Spec: DOCS/specs/fast/fix-340-intervallglocke.md
Datum: 2026-12-20 10:46

## Checkliste
- [x] **AC-1:** Given eine freie Meditation mit Glocke alle N Minuten / When ein Glockenzeitpunkt erreicht ist / Then spielt die App `IntervalBells.sound` = `glocke`, und kein App-Code der Meditation nennt mehr `takt`.
- [x] **AC-2:** Given eine gelieferte Meditation (Lieferprobe `zusatz-s5-startgong-runden`) / When sie im Simulator durchläuft / Then nennt das Klangprotokoll für alle Glocken nach der ersten `glocke:soft` bzw. `glocke:normal`, und die leise Glocke spielt mit Faktor 0,5.
- [x] **AC-3:** Given dieselben Sitzungen / When Start, Wechsel zum Ausklang und Ende erreicht werden / Then spielen unverändert `gong-ende`, `gong-dreimal`, `gong-ende`, der leise Startgong weiter mit 0,35.
- [x] **AC-4:** Given `glocke.caf` und `gong-dreimal.caf` / When ein Test beide Dateien misst / Then weicht der Spitzenpegel höchstens 1 dB ab, die Datei enthält genau einen Anschlag, dauert 5 bis 7 s und endet in Stille.
- [x] **AC-5:** Given Intervallglocken bei 1 Minute Abstand / When die bestehenden Tests zu Zeitpunkten, versäumten Glocken und Marken laufen / Then sind sie unverändert grün; Tonsitzung, Hintergrundklang und Sperrbildschirm-Code bleiben unberührt.
- [x] **AC-6:** Given Vertrag, Wirkungstabelle und Entwicklerdoku / When man die Zwischenglocke nachschlägt / Then steht dort `glocke` statt `takt`, und `test-wirkungstabelle.sh` sowie `test-vertrag.sh` sind grün.

## Dialog

### Runde 1
**Adversary:** (ohne Verdict; UI-Beleg offen)
Code reference: Meditationstimer iOS/Models/IntervalBells.swift:12
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:466
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:201
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:336
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:646

Geprüft und kein Verstoss gefunden:
- AC-1: Einzige Quelle `IntervalBells.sound="glocke"`; MeditationTab:466, AtemView:201 (bellSound), :646 (playBell) nutzen sie. `grep` auf `takt` in App-Code, Server, Scripts, Watch, Widget, Doku (ohne Altnotizen unter DOCS/context): 0 Treffer; `takt.caf` nicht im pbxproj (Ordner-Synchronisierung, Watch bezieht nur `auftakt.caf`). Bewertung: PROVEN (Code), Test `testMeditationNenntTaktNichtMehr` prüft per Regex `\btakt\b` nur die drei Dateien, genügt dem Spec-Wortlaut.
- AC-3: `volume(named:soft:)` gibt 0,5 nur für `glocke`, sonst 0,35; Test `KetteMeditationUnitTests:313-314` prüft beides. `gong-ende`/`gong-dreimal`-Aufrufe in MeditationTab:488/500/509/554 unverändert (Diff).
- AC-4 selbst gemessen (afinfo, Python): glocke.caf 1 Kanal, 44,1 kHz, Int16, 5,776 s, Spitze 1311 gegen 1390 bei gong-dreimal = -0,5 dB; erste Abtastwerte 0,0,0,0,1 (kein Klick, Einblendung), letzte 50 ms Spitze 5 (rund -48 dB). Der Test misst dasselbe, `strikes` hat Gegenprobe auf 3 Anschläge im Dreifach-Schlag.
- AC-5: Diff berührt nur 3 App-Dateien; Tonsitzung/Hintergrundklang/Sperrbildschirm unberührt. Unit-Beleg green-targeted.txt: 43 Tests, 0 Fehler (Zeilen 49-50), mindestens ein Test je Lauf. UI-Beleg offen.
- AC-6: `Scripts/test-vertrag.sh` und `Tests/release/test-wirkungstabelle.sh` selbst ausgeführt: beide "ALLE PRÜFUNGEN BESTANDEN"/grün. lieferformat.md, CLAUDE.md, openspec-Datei nennen `glocke`.
- Zwei GongPlayer: MeditationTab nutzt denselben `AtemView.GongPlayer` (MeditationTab:57); nur ein Typ, keine Doppelung.
- Überlappung: Glocke (5,8 s) läuft neben folgendem Gong und beim Sitzungsende weiter (AVAudioPlayer-Liste `active`, mixt). Beenden: MeditationTab stoppt Spieler nie per `stopAll` (auch vorher nicht, Diff ohne Änderung); AtemView stoppt bei manuellem Ende/endGong=false via `gong.stopAll()` (:1113), das erfasst auch die Glocke. Bei 1-Minuten-Abstand überlappen sich Glocken nicht (5,8 s < 60 s). Beobachtung, kein Befund: Nach manuellem Abbruch in MeditationTab kann die Glocke bis 5,8 s statt vorher 2 s nachklingen; `bgAudio.stop()` (setActive(false)) wird bei laufendem Spieler vom System abgelehnt und mit `try?` verschluckt, der Klang endet nicht abrupt.
- Klick am Anfang: siehe AC-4, kein Klick.

**Implementierer:** offen.

### Runde 2
**Adversary:**
Code reference: Meditationstimer iOS/Models/IntervalBells.swift:12
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:466
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:201
Evidence UI: `ui-tests.txt`: KetteMeditationKlangUITests 9 von 9, IntervalBellsUITests 9 von 9 bestanden, EXIT 0/0.
- AC-2 PROVEN: `testStartgongErsteGlockeUndFolgerunden` (KetteMeditationKlangUITests.swift:144) vergleicht das echte Klangprotokoll mit `["gong-ende:soft","glocke:normal","glocke:soft","glocke:normal"]`; `testGlockenProtokollNachAblauf` (:112) verlangt `glocke:` für alle Intervallglocken. Faktor 0,5 per Unit-Test (KetteMeditationUnitTests:313), nicht per UI (Ton wird nicht gemessen).
- AC-3: `gong-ende` (Start/Ende) und der leise Startgong `gong-ende:soft` sind per UI-Protokoll bzw. Unit-Test (0,35) belegt. `gong-dreimal` (Wechsel zum Ausklang) ist NICHT durch einen Test belegt (kein Test nennt es ausser Dateiexistenz in WorkoutAudioTests); belegt nur durch unveränderten Code (Diff ohne Zeilen bei MeditationTab:500/509). Das genügt für "unverändert", ist aber keine Testabdeckung.
- AC-5 PROVEN: IntervalBellsUITests 9/9 grün, Unit 43/0.
- Repo-weiter grep nach `\btakt\b` ausserhalb DOCS/archive/.git/.claude (ohne auftakt/atemtakt): einziger Treffer ist `GlockeKlangTests.swift` (der Test selbst). Kein Rest in Watch, Widget, Server, Scripts.
- Kosmetik, kein Befund: Testnamen `...BleibtTakt` heissen noch so (KetteMeditationKlangUITests:176, :190).
**Implementierer:** keine Einwände.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Geänderte Felder: `IntervalBells.sound` (Konstante, kein Schreibpunkt) und `bellLastIndex`/`bellOffsets` unverändert; keine verdächtige Zeile.

## Verdict
**VERIFIED**

## Geprüfte Dateien

- sha256:f9aa9e6905d278695277fab8597758857af4fcd31858ad3a56a33404301f87de  Meditationstimer iOS/Models/IntervalBells.swift
- sha256:8f10e60cbb514111281683c5549b46351c5384e12ddd9b6f95433a019439367e  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:caf828ae061181118479ec7b21a45479279434cd8e397d1fcdc4d5f79b057fb0  Meditationstimer iOS/Tabs/MeditationTab.swift

## Prüfbasis

- base: 8a4d3f832ed17a34a77113b90612c01dc1aab5b1
- blob:3830496cfe2d47fb084ee9b12771417c2cc400bc  Meditationstimer iOS/Models/IntervalBells.swift
- blob:3d3b750464a87e90d5d94ea7e647c9489cc57938  Meditationstimer iOS/Tabs/AtemView.swift
- blob:3d3c46ae4e66b67db6cf49d0e7646a985b7a9625  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:5836c2b7e240f657908b987e18c26ad6db2aa66aefbec6209271f6d287bd0b46  Meditationstimer iOS/Models/IntervalBells.swift
- fp:7a62c6daac33bba970f2e803e43b843b218518431f3da816e13197a17a7ffc7f  Meditationstimer iOS/Tabs/AtemView.swift
- fp:5db74915e2a9b019fdfea3864955d3af34743bace247930750c535ad3293b818  Meditationstimer iOS/Tabs/MeditationTab.swift
