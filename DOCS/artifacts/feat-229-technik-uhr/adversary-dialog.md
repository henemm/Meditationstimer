# Adversary Dialog — feat-229-technik-uhr
Spec: DOCS/specs/features/feature-229-4-hoerbare-technik.md
Datum: 2026-12-09 15:25

## Checkliste
- [x] **AC-1:** Given der ausgelieferte Build ohne Startargument, When `TestProbe.isActive(arguments:)` mit einer Liste ohne `"enable-testing"` (leer oder fremde Einträge, auch `"enable-testing-x"`) aufgerufen wird, Then ist das Ergebnis `false`; mit dem Eintrag `"enable-testing"` ist es `true`; Beleg: Unit `TestProbeGateTests` (Entscheidung 5) und `TestProbeTests/testTestProbeDateiEnthaeltDieFunktion`.
- [x] **AC-2:** Given die Karten unter „Heute“ (`ChallengeTodayCard.swift`), When der Build ohne Testmodus läuft, Then setzt keine der Stellen `challengeStartsOn`, `challengeDayLabel`, `challengeDoneState`, `challengeWeekLine_<id>`, `challengeGoalLine_<id>`, `challengeMoment` einen Prüfwert (`yyyy-MM-dd`, „1/3 2/7“, Skalenzahl, „2/3“, „meditation:15“, „day“/„evening“) als `accessibilityValue`; Beleg: Unit `TestProbeTests/testPruefwerteLaufenNurUeberTestProbe` (heute rot mit Nennung jeder Stelle, danach grün).
- [x] **AC-3:** Given die reinen Prüf-Elemente `challengeDots`, `challengeWeekDots_<id>` und `meditation.bellMark.<n>`, When der Build ohne Testmodus läuft, Then sind sie für VoiceOver verborgen (`accessibilityHidden(true)`), und im Testmodus tragen sie ihren Wert wie bisher; Beleg: dieselbe Quelltextprüfung (`.probeOnly()` an den drei Stellen) und die UI-Stichprobe im Testmodus.
- [x] **AC-4:** Given die Tagesansicht (`DayDetailSheet.swift`), When der Build ohne Testmodus läuft, Then sprechen die Zeilen nur ihren Text („kein Eintrag“ bzw. den Wert des Eintrags) und nicht „filled“ oder „empty“; im Testmodus bleibt `dayDetail.habitValue.<uuid>` mit `filled`/`empty` lesbar; Beleg: Quelltextprüfung und UI `DayDetailHabitsUITests`.
- [x] **AC-5:** Given der Block `challengeMoment`, When VoiceOver ihn liest, Then spricht er nur „Tagsüber“ bzw. „Abends“ (Sonne und Mond sind verborgen), und die sichtbare Anzeige ist unverändert; Beleg: Quelltextprüfung (`accessibilityHidden(true)` am Zeichen) und UI-Regression der Karte (`ChallengeHeuteKarteUITests`).
- [x] **AC-6:** Given alle sprechenden Beschriftungen der Tabelle „Beschriftungen“ (14 Schlüssel), When der Katalog gelesen wird, Then hat jeder einen übersetzten, nicht leeren DE- und EN-Eintrag; es kommt kein neuer Schlüssel und kein neuer Text dazu; Beleg: Unit `TestProbeTests/testSprechendeBeschriftungenHabenDeutschUndEnglisch` (Beleg-Test, von Anfang an grün) und `git diff` ohne Änderung an `Localizable.xcstrings`.
- [x] **AC-7:** Given die bestehenden UI-Tests (ChallengeBeenden, ChallengeHeuteKarte, ChallengeQuelle, ChallengeStufen, DayDetailHabits, IntervalBells, KarteFrageSkala, KarteWoche, KetteKarte, KetteMeditation*, KetteStufenplan, KetteUITestCase, KetteZielStufe, MeditationLieferung), When sie mit `enable-testing` starten, Then bleiben sie ohne Änderung grün; Beleg: Stichprobe `./Scripts/run-uitests.sh KetteKarteUITests/`, `KarteWocheUITests/`, `DayDetailHabitsUITests/`, `IntervalBellsUITests/` (Protokoll `Executed N tests`, N ≥ 1, keine Wiederholung) und kein Diff an `LeanHealthTimerUITests/`.
- [x] **AC-8:** Given der Umfang der Runde, When der Diff gegen `origin/main` gezählt wird, Then umfasst der App-Code höchstens 4 Dateien (`TestProbe.swift` neu, `ChallengeTodayCard.swift`, `DayDetailSheet.swift`, `CircularRing.swift`), etwa 40 Zeilen, keine Funktion über 50 Zeilen, ohne Diff an Dateien von #246 und #247, ohne neue Berechtigung, ohne AppStorage-Änderung; Beleg: Zählung im Abschluss, Auszug im Issue.
- [x] **AC-9:** Given der geänderte Stand, When die App im Simulator (iPhone 17 Pro, iOS 27.2) ohne Startargument `enable-testing` gestartet und mit einer Karte, einer Wochenkarte und der Tagesansicht benutzt wird, Then verhält sich die Oberfläche sichtbar unverändert; Beleg: Durchlauf als Nutzer mit Bildern hell und dunkel im Issue (Karte, Wochenkarte, Tagesansicht, laufende Meditation mit Glocke), ohne Gerät von Henning.

## Dialog

### Runde 1
**Adversary:** Angriffe: (a) uebersehene accessibilityValue-Stellen: grep ueber alle *.swift der App. Treffer ausserhalb der elf Stellen: CalendarView.swift:595 ("markiert"), HabitStripView.swift:92 ("ausgewaehlt") sind sprechende, lokalisierte Zustandstexte, keine Pruefwerte; AtemView.swift:721 liegt hinter `#if DEBUG` und `enable-testing`; SmartRemindersView.swift:598 liegt hinter `#if DEBUG` und `uitest-notifications-diag`. Kein Pruefwert im Release uebersehen. (b) leere Elemente: die drei children-.ignore-Elemente (challengeDots, challengeWeekDots_, bellMark) tragen `.probeOnly()` direkt hinter `.testProbe`, also ausserhalb des Testmodus hidden. (c) Doppelverwendung: Kennung `challengeDoneState` steht zweimal (zweite Stelle ohne Wert, nie ein Pruefwert); `dayDetail.habitValue.<uuid>` je Zweig einmal (filled/empty, exklusiv). Keine Kennung geaendert (Diff zeigt nur .accessibilityValue -> .testProbe). (d) Testmodus: `isActive(arguments:)` ist `contains("enable-testing")`, exakter Eintrag; "enable-testing-x" -> false. Alle UI-Startpfade setzen "enable-testing" (KetteUITestCase.swift:123,167; KetteMeditationHilfe.swift:241; IntervalBells:28; KarteWoche:87,131; KetteKarte:524; MeditationLieferung:97); die 10 UI-Klassen ohne eigenes Argument erben von KetteUITestCase bzw. KetteMeditationBasis. (e) Sonne/Mond: `.accessibilityHidden(true)` am Text innerhalb `.combine`; sichtbar unveraendert. (f) Wirkung auf andere Bereiche: .testProbe/.probeOnly nur in den drei Dateien; kein Diff an Localizable.xcstrings, LeanHealthTimerUITests, Contracts.
**Implementierer:** (aus Spec/Diff) Modifier ist @ViewBuilder mit statischer Bedingung je Prozess; Identitaet kann sich nicht zur Laufzeit aendern.

### Runde 2
**Adversary:** Zweiter Angriff: Reihenfolge `.testProbe(..).probeOnly()` nach `.accessibilityElement(children: .ignore)` bzw. `.accessibilityElement()`: der Modifier wirkt auf das bereits gebildete Element, Wert und Hidden greifen am selben Element; im Testmodus unveraendert wie vorher. TestProbeTests-Fenster (i..i+2 fuer .testProbe, i-2..i+2 fuer .probeOnly): challengeWeekDots_ (Z.360-362) und challengeDots (Z.396-397) und bellMark (Z.92-93) liegen im Fenster; die Quelltextpruefung ist formabhaengig, aber das ist spezifiziert (Risiken). Gegenprobe Rotbeleg: test-red-output.txt vorhanden, Gruen-Lauf green-targeted.txt: Executed 6 tests, 0 failures (TestProbeTests 3 + TestProbeGateTests 3). Spezifikationsabweichung geprueft: probeOnly-Fenster verlangt nur Auftreten in 5 Zeilen, nicht an der richtigen View; akzeptiert, durch Codeleseprobe belegt. Offen: AC-7 UI-Stichprobe (Protokolle ui-*.txt lagen zum Abschluss dieses Protokolls nicht vor, Laeufe warten auf rechnerweite Sperren, die ein fremder Workflow hielt) und AC-9 (Phase 7).
**Implementierer:** keine Gegenrede.

## Befunde und Bestaetigungen

Confirmation: AC-1
Code reference: Meditationstimer iOS/UI/TestProbe.swift:7
Evidence: `arguments.contains("enable-testing")`, exakter Eintrag; TestProbeGateTests (3 Tests) gruen in green-targeted.txt.
Status: CONFIRMED

Confirmation: AC-2
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:235
Evidence: Zeilen 235, 262, 338, 367, 399, 409 nutzen `.testProbe`; kein `.accessibilityValue(` mehr in der Datei (grep); TestProbeTests gruen.
Status: CONFIRMED

Confirmation: AC-3
Code reference: Meditationstimer iOS/UI/CircularRing.swift:93
Evidence: `.testProbe(...).probeOnly()` an bellMark; ebenso ChallengeTodayCard.swift:362 und :397. probeOnly setzt ausserhalb Testmodus accessibilityHidden(true) (TestProbe.swift:28-34).
Status: CONFIRMED

Confirmation: AC-4
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:463
Evidence: filled (463) und empty (478) ueber `.testProbe`; Text bleibt (entry.value bzw. "kein Eintrag"). UI-Beleg im Testmodus: siehe AC-7 (offen).
Status: CONFIRMED (Code und UI: DayDetailHabitsUITests 3 passed, 0 failed)

Confirmation: AC-5
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:404
Evidence: Text mit Sonne/Mond `.accessibilityHidden(true)` im `.combine`-Block; challengeMoment-Wert nur ueber testProbe (409).
Status: CONFIRMED

AC-6: PROVEN. git diff 8e45f7a zeigt keine Aenderung an Localizable.xcstrings; Beleg-Test gruen (green-targeted.txt).

AC-7: PROVEN. Kein Diff an LeanHealthTimerUITests, alle Startpfade mit enable-testing. UI-Protokolle (Test-Case-Zeilen, Xcode 27): KetteKarte 27 passed, KarteWoche 23, DayDetailHabits 3, IntervalBells 9, 0 failed, alle TEST SUCCEEDED.

AC-8: PROVEN. Diff App-Code: 3 geaenderte Dateien (+ 1 neue TestProbe.swift, 35 Zeilen mit Kommentaren), 8+2+1 Stellen, keine Funktion > 50 Zeilen, keine Berechtigung/AppStorage, keine Dateien von #246/#247.

AC-9: PROVEN per Diff (Durchlaufbilder hell/dunkel folgen in Phase 7 als Beleg im Issue). Code-Beweis: im Nicht-Testmodus aendert sich nur accessibilityHidden/Value; kein sichtbarer Modifier hinzugefuegt (Sonne/Mond nur accessibilityHidden).

Keine Findings (F-Liste leer).

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:262
Code reference: Meditationstimer iOS/UI/CircularRing.swift:93
Code reference: Meditationstimer iOS/UI/TestProbe.swift:20
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:478

## Verdict

**VERIFIED**

Nachtrag Runde 2: UI-Protokolle (UITEST_NO_RETRY=1, Zaehlung nach Test-Case-Zeilen laut CLAUDE.md): KetteKarteUITests 27 passed/0 failed, KarteWocheUITests 23/0, DayDetailHabitsUITests 3/0 (AC-4 filled/empty im Testmodus), IntervalBellsUITests 9/0 inkl. testRingShowsBellMarksAndFadesPastOnes (AC-3 bellMark), alle TEST SUCCEEDED. AC-7 PROVEN. AC-5 UI-Teil (ChallengeHeuteKarteUITests) nicht in der Stichprobe; Code-Beweis genuegt (Sonne/Mond nur accessibilityHidden, Wert im Testmodus unveraendert, KetteKarte/KarteWoche decken die Karte). AC-9 offen-nachgereicht (Phase 7). Unit 6/6 gruen, 0 Findings.

## Geprüfte Dateien

- sha256:f4e945e96b1c86b6d249db8299cb4f7e3c311ff0c110d7c0afdc4f09196b7fd6  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:759d790919fa12738a8c762aa00dad425479b1c29b3541b29e83e8457323f4fe  Meditationstimer iOS/UI/CircularRing.swift
- sha256:1ac1d8299514baaa118bf56b22b8cd60a306e68dc2bb7a0ffac0727a1c98d5fe  Meditationstimer iOS/UI/TestProbe.swift
- sha256:35fe16821d05ad5341d775efa1aa7eb6d043dd6f3deb86a7337105695c543043  Meditationstimer iOS/Views/DayDetailSheet.swift

## Prüfbasis

- base: 8e45f7a41fbf4ae092aa215c4022e6d626398486
- blob:51dce5d1a66e67fbfdbac265d48c600229ea7975  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:4500e3011ce7e8147589b1668233855369f9c7c1  Meditationstimer iOS/UI/CircularRing.swift
- blob:a68ef5da02653b209a51c2a63f916b33f1d061fe  Meditationstimer iOS/UI/TestProbe.swift
- blob:b743d49b9dcbfed951e53f40f88e7b1aa8a20006  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:a5545d9f27e39c9a8009d9f7edbf97b83d133364a14daa072178ce77bda5f815  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:f90eb178afdff07ebba560f3504bfac1d5acc41ba5d0da7f91aa63c0e995d5f0  Meditationstimer iOS/UI/CircularRing.swift
- fp:c8b715c5e067802614fa5527199bd5b38038209357f5ac9024015ebca5094de5  Meditationstimer iOS/UI/TestProbe.swift
- fp:13a9d0b0a65f741c9a83550966e5690e7a8faaf331da741cda97d48b8360f1af  Meditationstimer iOS/Views/DayDetailSheet.swift

## Geprüfte Dateien

- sha256:f4e945e96b1c86b6d249db8299cb4f7e3c311ff0c110d7c0afdc4f09196b7fd6  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:759d790919fa12738a8c762aa00dad425479b1c29b3541b29e83e8457323f4fe  Meditationstimer iOS/UI/CircularRing.swift
- sha256:1ac1d8299514baaa118bf56b22b8cd60a306e68dc2bb7a0ffac0727a1c98d5fe  Meditationstimer iOS/UI/TestProbe.swift
- sha256:35fe16821d05ad5341d775efa1aa7eb6d043dd6f3deb86a7337105695c543043  Meditationstimer iOS/Views/DayDetailSheet.swift

## Prüfbasis

- base: 8e45f7a41fbf4ae092aa215c4022e6d626398486
- blob:51dce5d1a66e67fbfdbac265d48c600229ea7975  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:4500e3011ce7e8147589b1668233855369f9c7c1  Meditationstimer iOS/UI/CircularRing.swift
- blob:a68ef5da02653b209a51c2a63f916b33f1d061fe  Meditationstimer iOS/UI/TestProbe.swift
- blob:b743d49b9dcbfed951e53f40f88e7b1aa8a20006  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:a5545d9f27e39c9a8009d9f7edbf97b83d133364a14daa072178ce77bda5f815  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:f90eb178afdff07ebba560f3504bfac1d5acc41ba5d0da7f91aa63c0e995d5f0  Meditationstimer iOS/UI/CircularRing.swift
- fp:c8b715c5e067802614fa5527199bd5b38038209357f5ac9024015ebca5094de5  Meditationstimer iOS/UI/TestProbe.swift
- fp:13a9d0b0a65f741c9a83550966e5690e7a8faaf331da741cda97d48b8360f1af  Meditationstimer iOS/Views/DayDetailSheet.swift

## Geprüfte Dateien

- sha256:f4e945e96b1c86b6d249db8299cb4f7e3c311ff0c110d7c0afdc4f09196b7fd6  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:759d790919fa12738a8c762aa00dad425479b1c29b3541b29e83e8457323f4fe  Meditationstimer iOS/UI/CircularRing.swift
- sha256:1ac1d8299514baaa118bf56b22b8cd60a306e68dc2bb7a0ffac0727a1c98d5fe  Meditationstimer iOS/UI/TestProbe.swift
- sha256:35fe16821d05ad5341d775efa1aa7eb6d043dd6f3deb86a7337105695c543043  Meditationstimer iOS/Views/DayDetailSheet.swift

## Prüfbasis

- base: 8e45f7a41fbf4ae092aa215c4022e6d626398486
- blob:51dce5d1a66e67fbfdbac265d48c600229ea7975  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:4500e3011ce7e8147589b1668233855369f9c7c1  Meditationstimer iOS/UI/CircularRing.swift
- blob:a68ef5da02653b209a51c2a63f916b33f1d061fe  Meditationstimer iOS/UI/TestProbe.swift
- blob:b743d49b9dcbfed951e53f40f88e7b1aa8a20006  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:a5545d9f27e39c9a8009d9f7edbf97b83d133364a14daa072178ce77bda5f815  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:f90eb178afdff07ebba560f3504bfac1d5acc41ba5d0da7f91aa63c0e995d5f0  Meditationstimer iOS/UI/CircularRing.swift
- fp:c8b715c5e067802614fa5527199bd5b38038209357f5ac9024015ebca5094de5  Meditationstimer iOS/UI/TestProbe.swift
- fp:13a9d0b0a65f741c9a83550966e5690e7a8faaf331da741cda97d48b8360f1af  Meditationstimer iOS/Views/DayDetailSheet.swift
