---
entity_id: feature-229-4-hoerbare-technik
type: feature
created: 2026-12-09
updated: 2026-12-09
status: draft
workflow: feat-229-technik-uhr
issue: 229
epic: 160
step: S12/11, Restabschluss Runde 1 von 4 (nur AC-31)
parent: wirkungsnachweis
---

# S12 Restabschluss Runde 1: keine hörbare Technik (AC-31, #229, Epic #160)

Von Claude lieferbar: ja, unverändert. Diese Runde berührt keinen Inhalt des Vertrags, keine Inhaltsart, kein Feld und keinen sichtbaren oder hörbaren Text. Sie ist eine reine Barrierefreiheits-Korrektur: Prüfwerte, die nur die UI-Tests lesen sollen, hört VoiceOver heute im ausgelieferten Build mit. Was Claude liefert und wie es abgespielt wird, bleibt gleich; deshalb entfällt eine neue Lieferprobe, und weil nichts Sichtbares umgestaltet wird, ist kein Entwurf nötig.

Quelle der Akzeptanzkriterien: Issue #229, AC-31 (Wortlaut: „Im ausgelieferten Build liest VoiceOver an Karten und Tagesansicht keine Prüfwerte vor („day“, „evening“, „1/3 2/7“, `yyyy-MM-dd`, „x/o/-“, „meditation:15“, „filled“, „empty“; Stellen in ChallengeTodayCard.swift:235,262,338,362,367,397,399,409 und DayDetailSheet.swift). Prüfwerte gibt es nur im Testmodus (Startargument) oder über Kennungen; ein Unit-Test belegt, dass sie ohne Testmodus fehlen, und die sprechenden Beschriftungen sind auf Deutsch und Englisch geprüft. Wirkt das auf die Tests anderer Bereiche, werden sie mitgezogen.“). Analyse: `DOCS/context/feat-229-technik-uhr.md` (Abschnitt „Analysis“, Variante A, verbindlich).

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO. Eine Produktfrage ist nicht offen: kein neues Design, kein neuer Text, keine neue Oberfläche. Die Entscheidungen sind technisch und vom Tech Lead getroffen.

## Ziel vor Ticket

- **Bereich:** Gewohnheiten (Karten „Heute“, Tagesansicht im Kalender) und eine gleichartige Stelle in Meditation (Glockenmarken am Ring). Baustein: fester Rahmen der Darstellung.
- **Was die App schon kann:** Alle Karten und die Tagesansicht tragen sprechende, lokalisierte Texte („Tag x von y“, „x von y diese Woche“, „Erledigt“, „kein Eintrag“ …). VoiceOver liest sie vor.
- **Echter Unterschied, der bleibt:** Dieselben Elemente tragen zusätzlich Prüfwerte für die UI-Tests (`accessibilityValue`), die VoiceOver im ausgelieferten Build mitliest („1/3 2/7“, „x/o/-“, „filled“). Das stört blinde und sehbehinderte Nutzer. Kein „abgedeckt“: Die Stellen sind einzeln belegt (Tabelle unten).

## Purpose

Prüfwerte der UI-Tests werden nur noch im Testmodus (Startargument `enable-testing`) gesetzt; im ausgelieferten Build bleibt für VoiceOver nur der sprechende Text. Reine Prüf-Elemente (Punktreihen, Glockenmarken) sind außerhalb des Testmodus für VoiceOver verborgen. Kennungen (`accessibilityIdentifier`) bleiben unverändert, damit die UI-Tests ohne Änderung weiterlaufen.

## Source

- Issue #229 (AC-31), Epic #160, ADR 0002
- Analyse: `DOCS/context/feat-229-technik-uhr.md`
- Vorbild Testmodus-Erkennung: `ClaudeSync.isSilent(arguments:environment:)` (`Meditationstimer iOS/Claude/ClaudeSync.swift` Z. 36 bis 38: `arguments.contains("enable-testing")`); Vorbild DEBUG-Prüfelement: `Tabs/AtemView.swift` Z. 716 bis 722 (`atem.session.liveStep`, schon nur mit Startargument)
- Code (gelesen, Stand `9ba2072`):
  - `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` Z. 235, 262, 338, 362, 367, 397, 399, 409
  - `Meditationstimer iOS/Views/DayDetailSheet.swift` Z. 463, 478
  - `Meditationstimer iOS/UI/CircularRing.swift` Z. 91 bis 93

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002 (keine neue ADR, stützt sich auf ADR-0002)

Keine Schemaänderung, keine neue Abhängigkeit, keine frühere Entscheidung gekippt. Kippen würde die Variante A nur, wenn UI-Tests künftig gegen einen Release-Build liefen (dann bräuchte es eine Umgebungsvariable statt eines Startarguments).

## Betroffene Stellen (Ist, mit Befund)

| Stelle | Kennung | heutiger Prüfwert | sprechender Text, der bleibt | Neu |
|---|---|---|---|---|
| `ChallengeTodayCard.swift:235` | `challengeStartsOn` | Datum `yyyy-MM-dd` | „Startet am %@.“ | `.testProbe` |
| `:262` | `challengeDayLabel` | `dayValue` („1/3 2/7“) | „Tag x von y“, „Stufe s von n · Tag d von D“ (mit „Frage · “), „täglich“, „%lld Tage“ | `.testProbe` |
| `:338` | `challengeDoneState` | Skalenzahl, sonst leer | „✓ n von 5“, „Erledigt“ | `.testProbe` |
| `:362` | `challengeWeekDots_<id>` | „x/o/-“ | (Punkte tragen nichts; Information steht in der Wochenzeile) | `.probeOnly()` plus `.testProbe` |
| `:367` | `challengeWeekLine_<id>` | „2/3“ | „x von y diese Woche“, „✓ x von y diese Woche“ | `.testProbe` |
| `:397` | `challengeDots` | „x/o/-“ | (Punkte tragen nichts; Information steht in „Tag x von y“) | `.probeOnly()` plus `.testProbe` |
| `:399` | `challengeGoalLine_<id>` | `goalValue` („meditation:15“, „tracker:<Name>“) | Text der Ziel-Zeile (`goalLine`) | `.testProbe` |
| `:409` | `challengeMoment` | „day“/„evening“ | „Tagsüber“, „Abends“ | `.testProbe`; Zeichen ☀︎/☾ per `.accessibilityHidden(true)` |
| `DayDetailSheet.swift:463` | `dayDetail.habitValue.<uuid>` | „filled“ | Wert des Eintrags (`entry.value`) | `.testProbe` |
| `:478` | `dayDetail.habitValue.<uuid>` | „empty“ | „kein Eintrag“ | `.testProbe` |
| `CircularRing.swift:93` | `meditation.bellMark.<n>` | „past“/„upcoming“ | (Marke trägt nichts; „Glocke alle N Minuten“ steht darunter) | `.probeOnly()` plus `.testProbe` |

Befund Sonne/Mond (Entscheidung 2 des Tech Lead, im Code geprüft): Der Block `challengeMoment` ist `.accessibilityElement(children: .combine)` aus zwei Texten, `Text(verbatim: "☀︎"/"☾")` und „Tagsüber“/„Abends“. Das Zeichen wird heute mitgelesen („sun“ bzw. „moon“ als Symbolbeschreibung); darum wird es für VoiceOver verborgen. Die sichtbare Anzeige ändert sich nicht.

Beschriftungen, die schon auf Deutsch und Englisch existieren (Schlüssel wörtlich in `Meditationstimer iOS/Localizable.xcstrings`, geprüft am 2026-12-09, alle `translated`):

| Schlüssel (DE) | EN |
|---|---|
| `Tag %lld von %lld` | Day %lld of %lld |
| `Stufe %lld von %lld · Tag %lld von %lld` | Stage %lld of %lld · Day %lld of %lld |
| `Frage · Tag %lld von %lld` | Question · Day %lld of %lld |
| `Frage · Stufe %lld von %lld · Tag %lld von %lld` | Question · Stage %lld of %lld · Day %lld of %lld |
| `täglich` | daily |
| `%lld Tage` | %lld days |
| `%lld von %lld diese Woche` | %lld of %lld this week |
| `✓ %lld von %lld diese Woche` | ✓ %lld of %lld this week |
| `✓ %lld von 5` | ✓ %lld of 5 |
| `Erledigt` | Done |
| `Tagsüber` | Daytime |
| `Abends` | Evening |
| `kein Eintrag` | no entry |
| `Startet am %@.` | Starts on %@. |

Kein neuer Schlüssel, kein neuer Text. Die Ziel-Zeile (`goalLine`) ist ein vorhandener, bereits lokalisierter Text und wird hier nicht verändert.

## Entscheidungen (verbindlich)

1. **Hilfsdatei `Meditationstimer iOS/UI/TestProbe.swift` (neu).**
   - `enum TestProbe { nonisolated static func isActive(arguments: [String]) -> Bool }`: `true` genau dann, wenn `arguments` den Eintrag `"enable-testing"` enthält (reine Funktion, Vorbild `ClaudeSync.isSilent`).
   - `static var isActive: Bool`: ruft `isActive(arguments: ProcessInfo.processInfo.arguments)`.
   - `extension View`: `testProbe(_ value: String) -> some View` setzt im Testmodus `accessibilityValue(value)`, sonst gibt es die View unverändert zurück; `probeOnly() -> some View` setzt außerhalb des Testmodus `accessibilityHidden(true)`, im Testmodus unverändert. Weil `accessibilityValue(Text)` an zwei Stellen mit `Text(verbatim:)` steht, nimmt `testProbe` einen `String`; das Ergebnis ist gleich.
   - Kein `#if DEBUG`: Das Release bekommt kein Startargument, der Unit-Test bleibt in jeder Konfiguration möglich. Kennungen bleiben überall unverändert.
2. **Reine Prüf-Elemente.** `challengeDots`, `challengeWeekDots_<id>` (beide `children: .ignore`, ohne Label) und `meditation.bellMark.<n>` tragen ohne den Wert nichts; sie bekommen `.probeOnly()` und `.testProbe(...)`, damit im ausgelieferten Build keine leeren Elemente im Baum hängen. Die Information steht sprechend an der Tageszeile, der Wochenzeile bzw. unter dem Ring („Glocke alle N Minuten“).
3. **Sonne/Mond** werden für VoiceOver verborgen (siehe Befund), `challengeMoment` behält `.combine`, damit das Element nur „Tagsüber“/„Abends“ sagt.
4. **Kein neuer sichtbarer oder hörbarer Text** (Tabelle oben; die Schlüssel sind vorhanden).
5. **Rotbeleg (TDD) und Gate-Test: Abwägung.** Ein Test, der `TestProbe` nennt, kompiliert heute nicht; ein Kompilierfehler ist kein belastbares Rot (er zeigt keine einzelne Stelle, und das Ziel `LeanHealthTimerTests` baut als Ganzes, ein nicht kompilierender Test verdeckt auch die anderen). Darum gilt:
   - **Phase 4 (rot):** `LeanHealthTimerTests/TestProbeTests.swift`, kompiliert ohne `TestProbe`, weil es Quelltext liest:
     - `testPruefwerteLaufenNurUeberTestProbe`: liest über `#filePath` relativ (zwei Ebenen hoch ins Repo) `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift`, `Meditationstimer iOS/Views/DayDetailSheet.swift`, `Meditationstimer iOS/UI/CircularRing.swift` und prüft: In den Dateien steht kein `.accessibilityValue(` mehr, das nicht Teil von `TestProbe.swift` ist (nach Ersetzung bleibt kein direkter Aufruf); jede der elf Stellen der Tabelle (Kennung) läuft über `.testProbe(` oder `.probeOnly()`; die Zeichen ☀︎/☾ sind mit `.accessibilityHidden(true)` verborgen. Schlägt je Stelle mit Datei, Kennung und Zeile fehl (heute 11 Treffer).
     - `testSprechendeBeschriftungenHabenDeutschUndEnglisch`: liest `Meditationstimer iOS/Localizable.xcstrings` als JSON und prüft für jeden der 14 Schlüssel der Tabelle: Eintrag `de` und `en` vorhanden, `state == "translated"`, `value` nicht leer. Dieser Test ist von Anfang an grün (die Einträge bestehen); er ist ein Beleg-Test, kein roter Test. Der Abschlusskommentar sagt es so.
     - `testTestProbeDateiEnthaeltDieFunktion`: liest `Meditationstimer iOS/UI/TestProbe.swift`; heute rot (Datei fehlt); nach Umsetzung grün (enthält `static func isActive(arguments:`, den Wert `"enable-testing"`, `func testProbe(`, `func probeOnly(`).
   - **Verhaltenstest `LeanHealthTimerTests/TestProbeGateTests.swift` (QA-Writer):** `testOhneStartargumentNichtAktiv` (`[]`, `["x"]` → false), `testMitEnableTestingAktiv` (`["a", "enable-testing"]` → true), `testNurExakterName` (`["enable-testing-x"]` → false). Er kann erst kompilieren, wenn `TestProbe` existiert; er wäre in Phase 4 ein Kompilierfehler, der den ganzen Rot-Lauf von `LeanHealthTimerTests` verdeckt, und Phase 5 erlaubt nur Quelltext, keine Testdateien (Edit-Gate, `.claude/openspec.yaml` rechnet `LeanHealthTimerTests/` zu den Testpfaden). Der Rot-Lauf besteht deshalb allein aus den Quelltextprüfungen. Der Verhaltenstest wird vom QA-Writer unmittelbar nach dem Anlegen von `TestProbe.swift` ergänzt, in dem Schritt, den der Workflow für Testdateien offen hält; **Prüfung der Vereinbarkeit:** Ob die Hooks einen Testdatei-Edit nach Phase 4 zulassen, ist nicht belegt. Sauberste Alternative, falls nicht: der Tech Lead legt `TestProbeGateTests.swift` mit der Aufgabe in Phase 4 an, aber `TestProbe.swift` entsteht in Phase 4 durch den Developer-Agenten nicht; stattdessen wird der Verhaltenstest in Phase 6 vom Adversary verlangt und vom Tech Lead per `override` mit Begründung in derselben Runde ergänzt (Testcode nach dem Rot-Beleg ändert den Nutzen der Quelltextprüfung nicht, der Rotbeleg bleibt unberührt). Begründung: Die Verhaltensprüfung belegt die Funktion, die Quelltextprüfung belegt den Einbau; beide zusammen sind der Unit-Beleg aus AC-31. Das Fehlen des Verhaltenstests im Rot-Lauf ist kein Verstoß gegen „zuerst rot“, weil der Rot-Beleg der Einbau ist und `isActive` zwei Zeilen hat.
6. **UI-Tests bleiben unverändert** (Liste unten), weil sie alle mit `enable-testing` starten (`KetteUITestCase.swift` Z. 123, 167; `KetteMeditationHilfe.swift` Z. 241) und der Testmodus die Werte weiter setzt. Stichprobe: `KetteKarteUITests`, `KarteWocheUITests`, `DayDetailHabitsUITests`, `IntervalBellsUITests`.
7. **Grenzen.** Höchstens 4 App-Dateien (3 geändert, 1 neu), etwa 40 Zeilen. Dateien von #246 (Erinnerung) und #247 (Meditation- und Workout-UI-Tests) bleiben ohne Diff; `CircularRing.swift` ist App-Code und gehört nicht dazu. Rechnerweite Sperren: vor jedem `xcodebuild`- oder Simulator-Lauf `mkdir /tmp/heavy-build.lock` und `mkdir /tmp/loose-ends-testlauf.lock`, nach jedem Lauf freigeben; fremde Sperren nie anfassen (kein `rmdir` einer Sperre, die nicht dieser Workflow genommen hat).

## Acceptance Criteria

- **AC-1:** Given der ausgelieferte Build ohne Startargument, When `TestProbe.isActive(arguments:)` mit einer Liste ohne `"enable-testing"` (leer oder fremde Einträge, auch `"enable-testing-x"`) aufgerufen wird, Then ist das Ergebnis `false`; mit dem Eintrag `"enable-testing"` ist es `true`; Beleg: Unit `TestProbeGateTests` (Entscheidung 5) und `TestProbeTests/testTestProbeDateiEnthaeltDieFunktion`.
- **AC-2:** Given die Karten unter „Heute“ (`ChallengeTodayCard.swift`), When der Build ohne Testmodus läuft, Then setzt keine der Stellen `challengeStartsOn`, `challengeDayLabel`, `challengeDoneState`, `challengeWeekLine_<id>`, `challengeGoalLine_<id>`, `challengeMoment` einen Prüfwert (`yyyy-MM-dd`, „1/3 2/7“, Skalenzahl, „2/3“, „meditation:15“, „day“/„evening“) als `accessibilityValue`; Beleg: Unit `TestProbeTests/testPruefwerteLaufenNurUeberTestProbe` (heute rot mit Nennung jeder Stelle, danach grün).
- **AC-3:** Given die reinen Prüf-Elemente `challengeDots`, `challengeWeekDots_<id>` und `meditation.bellMark.<n>`, When der Build ohne Testmodus läuft, Then sind sie für VoiceOver verborgen (`accessibilityHidden(true)`), und im Testmodus tragen sie ihren Wert wie bisher; Beleg: dieselbe Quelltextprüfung (`.probeOnly()` an den drei Stellen) und die UI-Stichprobe im Testmodus.
- **AC-4:** Given die Tagesansicht (`DayDetailSheet.swift`), When der Build ohne Testmodus läuft, Then sprechen die Zeilen nur ihren Text („kein Eintrag“ bzw. den Wert des Eintrags) und nicht „filled“ oder „empty“; im Testmodus bleibt `dayDetail.habitValue.<uuid>` mit `filled`/`empty` lesbar; Beleg: Quelltextprüfung und UI `DayDetailHabitsUITests`.
- **AC-5:** Given der Block `challengeMoment`, When VoiceOver ihn liest, Then spricht er nur „Tagsüber“ bzw. „Abends“ (Sonne und Mond sind verborgen), und die sichtbare Anzeige ist unverändert; Beleg: Quelltextprüfung (`accessibilityHidden(true)` am Zeichen) und UI-Regression der Karte (`ChallengeHeuteKarteUITests`).
- **AC-6:** Given alle sprechenden Beschriftungen der Tabelle „Beschriftungen“ (14 Schlüssel), When der Katalog gelesen wird, Then hat jeder einen übersetzten, nicht leeren DE- und EN-Eintrag; es kommt kein neuer Schlüssel und kein neuer Text dazu; Beleg: Unit `TestProbeTests/testSprechendeBeschriftungenHabenDeutschUndEnglisch` (Beleg-Test, von Anfang an grün) und `git diff` ohne Änderung an `Localizable.xcstrings`.
- **AC-7:** Given die bestehenden UI-Tests (ChallengeBeenden, ChallengeHeuteKarte, ChallengeQuelle, ChallengeStufen, DayDetailHabits, IntervalBells, KarteFrageSkala, KarteWoche, KetteKarte, KetteMeditation*, KetteStufenplan, KetteUITestCase, KetteZielStufe, MeditationLieferung), When sie mit `enable-testing` starten, Then bleiben sie ohne Änderung grün; Beleg: Stichprobe `./Scripts/run-uitests.sh KetteKarteUITests/`, `KarteWocheUITests/`, `DayDetailHabitsUITests/`, `IntervalBellsUITests/` (Protokoll `Executed N tests`, N ≥ 1, keine Wiederholung) und kein Diff an `LeanHealthTimerUITests/`.
- **AC-8:** Given der Umfang der Runde, When der Diff gegen `origin/main` gezählt wird, Then umfasst der App-Code höchstens 4 Dateien (`TestProbe.swift` neu, `ChallengeTodayCard.swift`, `DayDetailSheet.swift`, `CircularRing.swift`), etwa 40 Zeilen, keine Funktion über 50 Zeilen, ohne Diff an Dateien von #246 und #247, ohne neue Berechtigung, ohne AppStorage-Änderung; Beleg: Zählung im Abschluss, Auszug im Issue.
- **AC-9:** Given der geänderte Stand, When die App im Simulator (iPhone 17 Pro, iOS 27.2) ohne Startargument `enable-testing` gestartet und mit einer Karte, einer Wochenkarte und der Tagesansicht benutzt wird, Then verhält sich die Oberfläche sichtbar unverändert; Beleg: Durchlauf als Nutzer mit Bildern hell und dunkel im Issue (Karte, Wochenkarte, Tagesansicht, laufende Meditation mit Glocke), ohne Gerät von Henning.

## Reihenfolge (Lieferprobe zuerst, entfällt als eigener Schritt, siehe Einleitung)

1. Phase 4: `TestProbeTests.swift` schreiben und den Rot-Lauf sichern (`testPruefwerteLaufenNurUeberTestProbe` und `testTestProbeDateiEnthaeltDieFunktion` rot, Beleg-Test grün), unter den Sperren aus Entscheidung 7.
2. Phase 5: `TestProbe.swift` anlegen, die elf Stellen umstellen; dann `TestProbeGateTests.swift` ergänzen (Entscheidung 5).
3. Unit-Suite grün, UI-Stichprobe grün, Durchlauf im Simulator ohne Startargument.

## Scope

Grenze: App-Code höchstens 250 Zeilen, höchstens 5 Dateien (Ziel: etwa 40 Zeilen, 4 Dateien); Funktionen höchstens 50 Zeilen.

| Datei | Änderung | Zeilen ca. |
|---|---|---|
| `Meditationstimer iOS/UI/TestProbe.swift` | CREATE: `TestProbe`, `testProbe`, `probeOnly` | 22 |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: acht Stellen auf `.testProbe`/`.probeOnly()`, Sonne/Mond verborgen | 12 |
| `Meditationstimer iOS/Views/DayDetailSheet.swift` | MODIFY: zwei Stellen | 2 |
| `Meditationstimer iOS/UI/CircularRing.swift` | MODIFY: eine Stelle | 3 |

Tests (zählen nicht): `LeanHealthTimerTests/TestProbeTests.swift` (neu), `LeanHealthTimerTests/TestProbeGateTests.swift` (neu). Doku: `Meditationstimer iOS/CLAUDE.md` (ein Satz: Prüfwerte nur im Testmodus über `TestProbe`; Kennungen unverändert), diese Spec.

## Nicht anfassen

- Dateien von #246 (Erinnerung: `SmartReminder*`, `ReminderTap*`, `ReminderListUITests`, `SmartRemindersView.swift`) und #247 (Meditation- und Workout-UI-Tests, Gewohnheiten/Erinnerung).
- `LeanHealthTimerUITests/` (alle bestehenden UI-Tests, siehe AC-7), `Localizable.xcstrings`, `Contracts/`, `server/`, `DOCS/vertrag/`.
- `Tabs/AtemView.swift` und `SmartRemindersView.swift`: schon richtig gelöst (nur mit Startargument bzw. DEBUG), unverändert.

## Test Plan

UI-Läufe immer `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; ein Lauf zählt nur mit `Executed N tests`, N ≥ 1. Vor jedem `xcodebuild`- und Simulator-Lauf die Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, nach dem Lauf freigeben; fremde Sperren nie anfassen; `/tmp/meditationstimer-uitest.lock` prüfen.

### Automated Tests (TDD RED)

- [ ] Unit (rot): `TestProbeTests/testPruefwerteLaufenNurUeberTestProbe`, `testTestProbeDateiEnthaeltDieFunktion`
- [ ] Unit (Beleg, schon grün): `TestProbeTests/testSprechendeBeschriftungenHabenDeutschUndEnglisch`
- [ ] Unit (nach Anlegen von `TestProbe`): `TestProbeGateTests/testOhneStartargumentNichtAktiv`, `testMitEnableTestingAktiv`, `testNurExakterName`
- [ ] UI-Regression (unverändert): `KetteKarteUITests/`, `KarteWocheUITests/`, `DayDetailHabitsUITests/`, `IntervalBellsUITests/`
- [ ] Durchlauf im Simulator ohne `enable-testing`, Bilder hell und dunkel im Issue

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S12 Schnitte 0 bis 2 (#233, #234, Schnitt 0 PR #236) | Vorgänger, ausgeliefert | `origin/main` |
| #246 (Erinnerung), #247 (Meditation und Workout, Tests) | laufen parallel, keine gemeinsame Datei | in Arbeit |
| Rechnerweite Sperren `/tmp/heavy-build.lock`, `/tmp/loose-ends-testlauf.lock` | je Lauf nehmen und freigeben | Entscheidung 7 |

Keine neue Bibliothek, kein neues Werkzeug.

## Definition of Done

- [ ] AC-1 bis AC-9 einzeln belegt (Testname und Protokollzeile bzw. Bild), im Kommentar am Issue #229
- [ ] Build ohne Fehler; Unit-Suite grün mit `Executed N tests`, N ≥ 1
- [ ] Rot-Protokoll vor der Umsetzung gesichert; benannt, welcher Test schon grün startet (`testSprechendeBeschriftungenHabenDeutschUndEnglisch`)
- [ ] UI-Stichprobe grün ohne Wiederholung, kein Diff an `LeanHealthTimerUITests/`
- [ ] Durchlauf im Simulator ohne Startargument, Bilder im Issue
- [ ] Sperren freigegeben; Hauptstand vor der Auslieferung eingearbeitet; PR-Text „Teil von #229“, #229 bleibt offen

## Nicht Teil

- AC-33 (feste Uhr im Testmodus): Runde 2.
- AC-32, AC-19, AC-17, AC-34, AC-35: Runde 3.
- AC-8 und AC-18 (Gesamtabschluss, Abschlusskommentar mit Tabellen): Runde 4, nach Schließen von #246 und #247.
- Neue Inhaltsarten, Felder, neuer sichtbarer oder hörbarer Text, neues Design, Änderung der Kennungen.
- Weitere VoiceOver-Verbesserungen über die elf Stellen hinaus (nicht belegt, nicht beauftragt).

## Seiteneffekte

- Keine neuen Berechtigungen, keine Info.plist- oder AppStorage-Änderung, keine Datenbankänderung, keine Audio-Dateien, keine neue Abhängigkeit.
- Im ausgelieferten Build: VoiceOver liest an den Stellen keinen Prüfwert mehr; Punktreihen und Glockenmarken sind für VoiceOver nicht mehr vorhanden (sie trugen nur den Prüfwert). Sichtbar ändert sich nichts.
- Im Testmodus ändert sich nichts; Kennungen sind unverändert.

## Risiken

- **Verhaltenstest nach Phase 4:** Ob die Hooks Testdatei-Edits nach Phase 4 zulassen, ist nicht belegt; Rückfall in Entscheidung 5 (Ergänzung per `override` mit Begründung, nie `WORKFLOW_CALLER` setzen).
- **Leere Elemente:** Entfällt der Wert, dürfen `challengeDots`, `challengeWeekDots_<id>` und `meditation.bellMark.<n>` nicht leer im Baum bleiben; dafür `.probeOnly()` (AC-3).
- **Quelltextprüfung ist formabhängig:** Sie sucht Textmuster; ändert ein späterer Schnitt die Schreibweise, muss der Test mit. Gewollt: Er soll rot werden, wenn jemand wieder einen Prüfwert direkt setzt.
- **Hintergrund-Läufe:** keine zwei UI-Läufe auf einem Simulator; Sperren und Sperrdatei prüfen.
- **Ton:** UI-Läufe sind stumm; Mac nie selbst stumm schalten.

## Alternativen

- **A (gewählt): Modifier plus reine Funktion.** 3 geänderte Dateien plus 1 neue, kein UI-Test betroffen, Unit-Beleg möglich.
- **B: nur `#if DEBUG`.** 3 Dateien, kein Unit-Beleg „fehlt ohne Testmodus“ möglich; Release würde zwar sauber, die Aussage bliebe aber ungeprüft. Verworfen.
- **C: Wert in der Kennung kodieren.** Etwa 16 UI-Testklassen müssten umgestellt werden; widerspricht „UI-Tests unverändert“ (Entscheidung 6). Verworfen.
- **Rotbeleg:** Alternative „Test nennt `TestProbe` und scheitert am Kompilieren“ verworfen (Entscheidung 5); Alternative „zuerst leeres Gerüst mit falscher Rückgabe“ verworfen, weil Phase 4 nur Testdateien erlaubt und ein Gerüst Quelltext wäre.
- Kippen würde A, wenn UI-Tests künftig gegen den Release-Build liefen (dann Umgebungsvariable statt Startargument).

## Abweichungen von der Analyse

1. Die Analyse nennt neun Prüfwerte in `ChallengeTodayCard.swift`; im Code sind es acht Stellen (Z. 235, 262, 338, 362, 367, 397, 399, 409), dazu zwei in `DayDetailSheet.swift` und eine in `CircularRing.swift`: zusammen elf.
2. Der Rotbeleg der Analyse („Hilfsfunktion der Karte“) ist durch die Quelltextprüfung ersetzt (Entscheidung 5); der Verhaltenstest `TestProbeGateTests` folgt nach dem Anlegen von `TestProbe.swift`.
3. Zwei weitere Textstellen des Katalogs gehören zu den sprechenden Beschriftungen (`täglich`, `%lld Tage` an `challengeDayLabel`) und stehen in der Tabelle, weil das Element mit Prüfwert sie sonst überdeckt.

## Changelog

- 2026-12-09: Initial spec created (Issue #229, Epic #160, Restabschluss Runde 1: AC-31 keine hörbare Technik)
