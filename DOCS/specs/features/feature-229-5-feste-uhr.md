---
entity_id: feature-229-5-feste-uhr
type: feature
created: 2026-12-09
updated: 2026-12-09
status: draft
workflow: feat-229-feste-uhr
issue: 229
epic: 160
step: S12/11, Restabschluss Runde 2 von 4 (nur AC-33)
parent: wirkungsnachweis
---

# S12 Restabschluss Runde 2: feste Uhr im Testmodus (AC-33, #229, Epic #160)

Problem: Vier UI-Testklassen prüfen je nach echter Uhrzeit oder echtem Kalendertag nur einen von zwei Zweigen (vor oder ab 18 Uhr, Wochenmitte oder Wochenbeginn); ein Lauf vor 18 Uhr beweist den Abendzweig nie (F010/F011 aus #233). Die App bekommt im Testmodus eine einstellbare Uhr, damit jeder Zweig ein eigener Test wird, der in jedem Durchgang läuft.

Von Claude lieferbar: nicht zutreffend, keine neue Lieferangabe. Diese Runde berührt keinen Inhalt des Vertrags, keine Inhaltsart, kein Feld und keinen sichtbaren Text; was Claude liefert und wie es abgespielt wird, bleibt gleich. Ohne Testmodus rechnet die App mit der echten Uhr wie bisher. Deshalb entfällt eine neue Lieferprobe, und weil nichts Sichtbares umgestaltet wird, ist kein Entwurf nötig.

Quelle der Akzeptanzkriterien: Issue #229, AC-33 (Wortlaut: „Kein UI-Test verzweigt nach der echten Uhrzeit oder dem echten Kalendertag (`KetteZielStufeUITests.swift:330`, `ChallengeQuelleUITests.swift:159`, `KarteWocheUITests.swift:534`, `KetteUITestCase.swift:269`); die App bekommt im Testmodus eine einstellbare Uhr, und beide Zweige (vor und ab 18 Uhr, Wochenwechsel) laufen in jedem Durchgang.“). Analyse: `DOCS/context/feat-229-feste-uhr.md` (Abschnitt „Analysis“, Ansatz A, verbindlich). Hinweis: Die Zeilenangabe `KetteUITestCase.swift:269` ist veraltet; dort steht heute keine Zeitverzweigung mehr. Die echte Uhr steckt in `KetteUITestCase.swift:96` (`dayString(offset:)`) und `KetteUITestCase+Tracker.swift:263` (`otherDayOffset` nach Tag im Monat).

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO. Eine Produktfrage ist nicht offen: kein neues Design, kein neuer Text, keine neue Oberfläche. Die Entscheidungen sind technisch und vom Tech Lead getroffen.

## Ziel vor Ticket

- **Bereich:** Gewohnheiten (Karte, Wochenkarte, NoAlc-Zielstufe, Quelle). Baustein: Wirkungsnachweis S12 (#229).
- **Was die App schon kann:** Die reinen Funktionen rechnen mit `today:`/`now:`-Parameter (WeekRhythm, cardItems, CardAnswerWriter, `DayAssignment.assignedDay`, ClaudeStore, HabitStrip). Die Oberfläche (Tracker-Reiter, Kalender) und der Seed-Pfad lesen aber die echte Uhr.
- **Echter Unterschied:** Nach AC-33 laufen beide Zweige in jedem Durchgang. Für Nutzer ändert sich nichts Sichtbares. Kein „abgedeckt“: Die Stellen sind einzeln belegt (Abschnitt „Betroffene Stellen“).

## Purpose

Im Testmodus (`enable-testing`) lässt sich die Uhr der App über das Startargument `uitest-now` und die Umgebungsvariable `UITEST_NOW` auf einen festen Zeitpunkt setzen; die Uhr läuft ab da normal weiter. Die UI-Tests verzweigen nicht mehr nach der echten Uhr, sondern legen je Zweig einen festen Zeitpunkt fest.

## Source

- Issue #229 (AC-33), Epic #160, ADR 0002
- Analyse: `DOCS/context/feat-229-feste-uhr.md`
- Vorbild Testmodus-Schalter und Gate-Test: `Meditationstimer iOS/UI/TestProbe.swift` (`TestProbe.isActive(arguments:)`, Runde 1, `LeanHealthTimerTests/TestProbeGateTests.swift`)
- Vorbild Zeit als Parameter: `SessionDiary(defaults:now:)`, `ClaudeStore` mit `now: Date = Date()`

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue ADR (stützt sich auf ADR-0002)
- **Rationale:** Keine Schemaänderung, keine neue Abhängigkeit, keine frühere Entscheidung gekippt; die Uhr ist ein Testmodus-Hilfsmittel im selben Muster wie `TestProbe`.

## Betroffene Stellen (Ist, mit Befund)

UI-Tests mit Verzweigung nach echter Uhr (Stand `origin/main` 8e8f74f):

| Stelle | Befund |
|---|---|
| `KetteZielStufeUITests.swift:331` | `abend = hour >= 18`, danach Erwartung Erledigt oder offen (Z. 332 bis 342) |
| `ChallengeQuelleUITests.swift:159` | `hour >= 18`, danach `waitForDone` oder offen |
| `KarteWocheUITests.swift:534` bis 549 | `hour >= 18`, danach Wochenstand 1/3 oder 0/3; Z. 227/228 `todayIndex()` nach echtem Wochentag |
| `KetteUITestCase.swift:96` | `dayString(offset:)` rechnet von `Date()` |
| `KetteUITestCase+Tracker.swift:263` | `otherDayOffset` nach Tag im Monat |
| `KetteUITestCase.swift:126` | `ChainDelivery` Startdatum von `Date()` |

App-Stellen, die die echte Uhr lesen und für die vier Tests auf `AppClock.now` umgestellt werden:

| Stelle | Befund |
|---|---|
| `Tabs/TrackerTab.swift:35, 128` | `challengeToday = Date()`; alles Weitere reicht schon `today:` weiter, die Quellen-Fenster folgen `challengeToday` |
| `Tracker/TrackerRow.swift` (ca. Z. 391, ggf. 212/258/507) | NoAlc-Stufenknopf `logLevel` schreibt `logEntry(..., timestamp: Date())`; heute-Prüfungen der Zeile |
| `Meditationstimer_iOSApp.swift:161` bis 208 | Seed: `seedEnd(daysAgo:)`, Wochenbeginn, Lösch-Fenster beim Reset, `ClaudeStore.apply(now:)` der Testlieferung |
| `CalendarView.swift:131, 395, 533` | Monatsraster und Heute-Markierung ab `Date()` |

## Entscheidungen (verbindlich)

1. **Versatz-Uhr (Ansatz A).** `enum AppClock` in `Meditationstimer iOS/UI/TestProbe.swift` (keine neue Datei). `AppClock.now` ist `Date()` plus `offset`. Ein Versatz ungleich null gibt es nur in `#if DEBUG`, nur mit `enable-testing` und `uitest-now` und gültigem `UITEST_NOW` (ISO 8601 mit Zeitzone, `ISO8601DateFormatter`). Versatz = Ziel minus echte Zeit beim Start. Der reine Helfer `AppClock.offset(arguments:environment:realNow:)` ist ohne App prüfbar (Vorbild `TestProbe.isActive(arguments:)`). Die Uhr läuft weiter; Timer und Zeitabstände bleiben richtig.
2. **Feste Zeitpunkte liegen in der Vergangenheit.** Gestern 10:00 (vor 18 Uhr), gestern 20:00 (ab 18 Uhr), Wochenbeginn-Tag der Vorwoche 10:00 (Wochenwechsel), für `otherDayOffset` ein Tag mitten im Monat. Damit entstehen keine HealthKit-Zeitstempel in der Zukunft (ob HealthKit Zukunftswerte akzeptiert, ist nicht belegt und wird dadurch gegenstandslos). Abstand zur 18-Uhr-Grenze mindestens 2 Stunden; die Laufzeit des Tests verschiebt nichts.
3. **Uhr nur an den Einstiegsstellen** der vier Tests (Tracker-Reiter, NoAlc-Stufenknopf, Seed, Kalender), nicht an allen 99 `Date()`-Stellen. `TrackerModels` und `TrackerManager` bleiben unberührt (das Watch-Ziel sieht `TestProbe` nicht).
4. **Je Zweig ein eigener Test.** Die if/else-Tests werden je Zweig eigene Tests, die ihren Zeitpunkt über ein gemeinsames Startargument „feste Uhr“ in `KetteUITestCase` (launch, start, startTrackerList) und im eigenen Launch von `KarteWocheUITests` setzen. `dayString(offset:)`, `ChainDelivery`-Startdatum und `todayIndex()` rechnen vom festen Zeitpunkt statt von `Date()`.
5. **Rotbeleg.** Die neuen Zweig-Tests scheitern, solange die App `uitest-now` ignoriert (der jeweils zur echten Uhrzeit „falsche“ Zweig). Der Unit-Test `AppClockGateTests` nennt `AppClock` und kompiliert erst mit der Umsetzung; der Rotbeleg der Gate-Fälle ist deshalb ein Kompilierfehler und für sich kein belastbares Rot. Belastbar rot sind die UI-Zweig-Tests (Testplan). `AppClockGateTests` wird trotzdem schon in der Rot-Phase geschrieben (Rot = Unit-Ziel kompiliert nicht, weil `AppClock` fehlt; das UI-Ziel ist getrennt und liefert das belastbare Rot). Kein `override` beim PO, nie `WORKFLOW_CALLER` setzen (Tech-Lead-Vorgabe Runde 1).
6. **Grenzen.** App-Code höchstens 250 Zeilen und 5 Dateien (Ziel 45 bis 60 Zeilen, 5 Dateien); keine Funktion über 50 Zeilen. Dateien von #246 (Erinnerung) und #247 (Meditation und Workout, Tests) bleiben ohne Diff.

## Acceptance Criteria

- **AC-1:** Given der ausgelieferte Build ohne Testmodus, When `AppClock.now` gelesen wird, Then ist das Ergebnis exakt die echte Zeit (Versatz 0), auch wenn `uitest-now` und `UITEST_NOW` gesetzt sind; Beleg: Unit `AppClockGateTests` (Argumente leer, Argumente ohne `enable-testing`).
- **AC-2:** Given das Startargument `uitest-now` ohne `enable-testing`, When `AppClock.offset(arguments:environment:realNow:)` aufgerufen wird, Then ist der Versatz 0; Beleg: Unit `AppClockGateTests/testUitestNowOhneEnableTestingVersatzNull`.
- **AC-3:** Given `enable-testing` und `uitest-now`, When `UITEST_NOW` fehlt, leer oder kein gültiges ISO 8601 mit Zeitzone ist, Then ist der Versatz 0 und die App startet ohne Absturz; Beleg: Unit `AppClockGateTests` (fehlend, leer, ungültiger Text, Datum ohne Zone).
- **AC-4:** Given `enable-testing`, `uitest-now` und ein gültiges `UITEST_NOW`, When `AppClock.now` zum Zeitpunkt t nach dem Start gelesen wird, Then liegt es beim Ziel plus t (die Uhr läuft weiter, kein Einfrieren); Beleg: Unit `AppClockGateTests` (zwei Lesezeitpunkte mit festem `realNow`, Abstand bleibt erhalten).
- **AC-5:** Given `KetteZielStufeUITests` mit festem Zeitpunkt vor 18 Uhr und mit festem Zeitpunkt ab 18 Uhr, When die Zielstufe gesetzt wird, Then gibt es je Zweig einen eigenen UI-Test mit seiner Erwartung (offen vor 18, Erledigt ab 18), und beide laufen in jedem Lauf; Beleg: zwei Testnamen mit `Executed N tests`, N größer gleich 2, keine Wiederholung.
- **AC-6:** Given `ChallengeQuelleUITests` mit festem Zeitpunkt vor 18 Uhr und mit festem Zeitpunkt ab 18 Uhr, When die Quelle ausgewertet wird, Then prüft je Zweig ein eigener UI-Test (offen bzw. `waitForDone`), beide laufen in jedem Lauf; Beleg: zwei Testnamen mit Protokollzeile.
- **AC-7:** Given `KarteWocheUITests`, When der feste Zeitpunkt Wochenmitte vor 18 Uhr, Wochenmitte ab 18 Uhr bzw. Wochenbeginn-Tag der Vorwoche vor 18 Uhr gesetzt ist, Then zeigt die Karte 1/3 mit Eintrag gestern, 1/3 mit Eintrag heute bzw. 0/3 für die Vorwoche; jeder Fall ist ein eigener UI-Test, `todayIndex()` rechnet vom festen Zeitpunkt; Beleg: drei Testnamen mit Protokollzeile.
- **AC-8:** Given `otherDayOffset` in `KetteUITestCase+Tracker.swift`, When er berechnet wird, Then hängt er nicht von der echten Tageszahl ab, sondern von einem festen Tag mitten im Monat; Beleg: Quelltextprüfung (kein `Date()` im Zweig) und UI-Lauf der Tracker-Tests, die ihn benutzen.
- **AC-9:** Given die vier Dateien `KetteZielStufeUITests.swift`, `ChallengeQuelleUITests.swift`, `KarteWocheUITests.swift` und `KetteUITestCase.swift` samt `KetteUITestCase+Tracker.swift`, When per `grep` nach `Date()` und `hour >= 18` zur Verzweigung gesucht wird, Then gibt es keinen Treffer, der eine Testverzweigung steuert; Beleg: grep-Ausgabe im Abschluss (erlaubt sind nur feste Zeitpunkte als Konstanten und Rechnen vom festen Zeitpunkt).
- **AC-10:** Given die festen Zeitpunkte der Tests, When sie gelesen werden, Then liegt jeder in der Vergangenheit und mindestens 2 Stunden von der 18-Uhr-Grenze entfernt (zum Beispiel 10:00 und 20:00 gestern); Beleg: Quelltextprüfung der Konstanten und Durchlauf zu zwei verschiedenen echten Tageszeiten (vor und nach 18 Uhr) mit gleichem Ergebnis.
- **AC-11:** Given `CLAUDE.md` (Abschnitt Startargumente), When die Runde fertig ist, Then steht dort eine Zeile zu `uitest-now` und `UITEST_NOW` (nur mit `enable-testing`, nur DEBUG, ISO 8601 mit Zone, Uhr läuft weiter); Beleg: `git diff` der Datei.
- **AC-12:** Given der Umfang der Runde, When der Diff gegen `origin/main` gezählt wird, Then umfasst der App-Code höchstens 5 Dateien (`TestProbe.swift`, `TrackerTab.swift`, `TrackerRow.swift`, `Meditationstimer_iOSApp.swift`, `CalendarView.swift`) und etwa 45 bis 60 Zeilen (Grenze 250), ohne Diff an Dateien von #246 und #247, ohne neue Berechtigung und ohne AppStorage-Änderung; Beleg: Zählung im Abschluss, Auszug im Issue.
- **AC-13:** Given der geänderte Stand ohne Startargument `enable-testing` im Simulator, When Tracker-Reiter, Karte, Wochenkarte und Kalender benutzt werden, Then verhält sich die Oberfläche sichtbar unverändert; Beleg: Durchlauf als Nutzer mit Bildern im Issue, ohne Gerät von Henning.

## Scope

Grenze: App-Code höchstens 250 Zeilen, höchstens 5 Dateien (Ziel: 45 bis 60 Zeilen, 5 Dateien); Funktionen höchstens 50 Zeilen.

### Affected Files

| Datei | Änderung | Zeilen ca. |
|---|---|---|
| `Meditationstimer iOS/UI/TestProbe.swift` | MODIFY: `enum AppClock` mit `now`, `offset(arguments:environment:realNow:)`, nur `#if DEBUG` | 25 |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY: `challengeToday = AppClock.now` (Z. 35, 128) | 3 |
| `Meditationstimer iOS/Tracker/TrackerRow.swift` | MODIFY: `logLevel` schreibt `timestamp: AppClock.now`, heute-Prüfungen der Zeile mitziehen | 5 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY: Seed, Wochenbeginn, Lösch-Fenster, `ClaudeStore.apply(now:)` auf `AppClock.now` | 12 |
| `Meditationstimer iOS/CalendarView.swift` | MODIFY: Monatsraster und Heute-Markierung ab `AppClock.now` (Z. 131, 395, 533) | 5 |

Tests (zählen nicht zur Grenze):

| Datei | Änderung |
|---|---|
| `LeanHealthTimerUITests/KetteUITestCase.swift` | MODIFY: Startparameter „feste Uhr“, `dayString(offset:)`, `ChainDelivery`-Startdatum |
| `LeanHealthTimerUITests/KetteUITestCase+Tracker.swift` | MODIFY: `otherDayOffset` fest |
| `LeanHealthTimerUITests/KetteZielStufeUITests.swift` | MODIFY: if/else in zwei Tests (vor/ab 18) |
| `LeanHealthTimerUITests/ChallengeQuelleUITests.swift` | MODIFY: if/else in zwei Tests (vor/ab 18) |
| `LeanHealthTimerUITests/KarteWocheUITests.swift` | MODIFY: eigener Launch mit fester Uhr, drei Zweig-Tests, `todayIndex()` |
| `LeanHealthTimerTests/AppClockGateTests.swift` | CREATE: Gate-Tests der Uhr |

Doku: `CLAUDE.md` (eine Zeile Startargumente), diese Spec.

### Estimated Changes

- App-Dateien: 5, Zeilen etwa +45 bis +60 / -10
- Testdateien: 6

## Nicht anfassen (Grenzen und Nicht-Ziele)

- `Tracker/ChallengeTodayCard.swift` (Z. 380, 435, Antwort schreiben): Kein betroffener Test antwortet; die Datei wäre die sechste App-Datei. Antworten schreiben bleibt an der echten Uhr.
- Erinnerungen und alle Dateien von #246 (`SmartReminder*`, `ReminderTap*`, `ReminderListUITests`, `ReminderLieferungUITests`, `SmartRemindersView.swift`): tabu.
- Meditation- und Workout-Tests samt Timeouts (#247): tabu, dort keine Verzweigung nach Uhrzeit.
- Alle übrigen `Date()`-Stellen (unter anderem `DayDetailSheet.swift`, `HabitStrip.swift`, `TrackerManager.swift`, HealthKit-Fenster außerhalb des Tracker-Reiters): unverändert. Ein Test, der sie zusammen mit `uitest-now` berührt, muss das selbst absichern.
- `Contracts/`, `server/`, `DOCS/vertrag/`, `Localizable.xcstrings`.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| Runde 1 (`TestProbe.swift`, AC-31, PR #256) | Vorgänger, ausgeliefert | `origin/main` |
| S12 Schnitte 0 bis 2 (#233, #234) | Vorgänger, ausgeliefert | `origin/main` |
| #246 (Erinnerung), #247 (Meditation und Workout, Tests) | parallel, keine gemeinsame Datei | #247 offen, keine laufende Sitzung |
| Rechnerweite Sperren `/tmp/heavy-build.lock`, `/tmp/loose-ends-testlauf.lock` | je Lauf nehmen und freigeben | siehe Testplan |

Keine neue Bibliothek, kein neues Werkzeug.

## Alternativen

- **A (gewählt): Versatz-Uhr.** 5 App-Dateien, jeder Zweig und der Wochenwechsel in jedem Lauf prüfbar, Uhr läuft weiter, Unit-Gate belegt Versatz 0 ohne Testmodus.
- **B: Zeitzone per `TZ`.** Null App-Zeilen, aber deckt den Wochenwechsel nicht in jedem Lauf ab, die Wirkung von `TZ` auf iOS ist unbelegt, und der Wortlaut „einstellbare Uhr“ wird nicht erfüllt. Verworfen. Kippen würde die Entscheidung, falls AC-33 auf die 18-Uhr-Grenze reduziert würde.
- **C: eingefrorene Uhr.** `now` minus Start ist immer 0 (Abbruchprüfung `TrackerManager:94`, Zeitabstände), außerdem Mischung mit echten Health-Zeitstempeln; kein Vorteil gegenüber A. Verworfen. Kippen würde die Entscheidung, falls kein Test mehr Zeitabstände oder Health-Zeitstempel berührt und eine Zeile weniger Code wichtiger wäre.

## Test Plan

Vor jedem `xcodebuild`- und Simulator-Lauf die Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, nach dem Lauf freigeben; fremde Sperren nie anfassen (kein `rmdir` einer Sperre, die nicht dieser Workflow genommen hat); `/tmp/meditationstimer-uitest.lock` prüfen. UI-Läufe immer `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; ein Lauf zählt nur mit `Executed N tests`, N größer gleich 1. Keine zwei UI-Läufe auf einem Simulator; der Mac wird nie selbst stumm geschaltet.

### Automated Tests (TDD RED)

- [ ] Test 1 (UI, rot): GIVEN `KetteZielStufeUITests` mit festem Zeitpunkt gestern 20:00 WHEN die Zielstufe gesetzt wird THEN erscheint Erledigt; rot, solange die App `uitest-now` ignoriert und der Lauf vor 18 Uhr stattfindet; ebenso der Zweig gestern 10:00 (offen) bei einem Lauf ab 18 Uhr
- [ ] Test 2 (UI, rot): GIVEN `ChallengeQuelleUITests` mit festem Zeitpunkt gestern 20:00 bzw. gestern 10:00 WHEN die Quelle ausgewertet wird THEN Erledigt bzw. offen, je Zweig ein Test
- [ ] Test 3 (UI, rot): GIVEN `KarteWocheUITests` mit Wochenmitte 10:00, Wochenmitte 20:00 und Wochenbeginn-Tag der Vorwoche 10:00 WHEN die Wochenkarte angezeigt wird THEN 1/3 (gestern), 1/3 (heute) bzw. 0/3 (Vorwoche)
- [ ] Test 4 (Unit, nach Anlegen von `AppClock`): GIVEN `AppClockGateTests` WHEN Argumente leer, ohne `enable-testing`, `UITEST_NOW` fehlend, leer, ungültig oder ohne Zone THEN Versatz 0; mit allen drei Bedingungen THEN Versatz Ziel minus `realNow` und die Uhr läuft weiter
- [ ] Test 5 (Quelltext): GIVEN die vier Testdateien WHEN per grep nach `Date()` und `hour >= 18` zur Verzweigung gesucht wird THEN kein Treffer
- [ ] Test 6 (UI-Regression): GIVEN die Tracker- und Karten-Tests (`KetteKarteUITests/`, `KetteStufenplanUITests/`, `ChallengeHeuteKarteUITests/`, `DayDetailHabitsUITests/`) WHEN sie mit `enable-testing` ohne `uitest-now` starten THEN bleiben sie grün
- [ ] Test 7 (Zeitunabhängigkeit): GIVEN dieselben neuen Tests WHEN sie vor und nach 18 Uhr echter Zeit laufen THEN identisches Ergebnis

Reihenfolge: (1) UI-Zweig-Tests schreiben und Rot-Lauf sichern, (2) `AppClock` und die fünf App-Stellen umsetzen, `AppClockGateTests` ergänzen, (3) Unit-Suite und UI-Zweig-Tests grün, UI-Regression, Durchlauf im Simulator ohne Startargument.

## Definition of Done

- [ ] AC-1 bis AC-13 einzeln belegt (Testname und Protokollzeile, grep-Ausgabe bzw. Bild), im Kommentar am Issue #229
- [ ] Build ohne Fehler; Unit-Suite grün mit `Executed N tests`, N größer gleich 1
- [ ] Rot-Protokoll der Zweig-Tests vor der Umsetzung gesichert
- [ ] UI-Zweig-Tests grün ohne Wiederholung; UI-Regression grün
- [ ] Sperren freigegeben; Hauptstand vor der Auslieferung eingearbeitet; PR-Text „Teil von #229“, #229 bleibt offen

## Nicht Teil

- AC-32, AC-19, AC-17, AC-34, AC-35: Runde 3.
- AC-8 und AC-18 (Gesamtabschluss, Abschlusskommentar mit Tabellen): Runde 4, nach Schließen von #246 und #247.
- Eine Uhr in allen `Date()`-Stellen der App, Antwort schreiben auf der Karte, Erinnerungen, Meditation und Workout.

## Seiteneffekte

- Keine neuen Berechtigungen, keine Info.plist-, AppStorage- oder Datenbankänderung, keine neue Abhängigkeit.
- Im ausgelieferten Build bleibt `AppClock.now` gleich `Date()`; der Versatz-Code steht nur in `#if DEBUG`.
- Unter `uitest-now` laufen Stellen außerhalb der fünf Dateien weiter an der echten Uhr (siehe Grenzen).

## Risiken

- **Kundenwirkung:** Außerhalb des Testmodus muss die Uhr exakt `Date()` bleiben; abgesichert durch `AppClockGateTests` (AC-1 bis AC-3) und `#if DEBUG`.
- **HealthKit-Zeitpunkte:** Seed und Quelle (Minuten) nutzen echte Zeitstempel; eine verschobene App-Uhr muss zu den Seed-Zeitpunkten passen, sonst zählt die Quelle falsch. Gegenmaßnahme: Seed rechnet über `AppClock.now`, feste Zeitpunkte nur in der Vergangenheit (Entscheidung 2).
- **Vorbeilaufende Stellen:** Alles, was weiter `Date()` liest, läuft an der App-Uhr vorbei; nur relevant, wenn ein Test es mit `uitest-now` berührt (Abgrenzung oben).
- **Simulator-Uhr:** nicht stellbar; darum liegt der Ansatz in der App.
- **Umfang:** 250 Zeilen und 5 Dateien; die Grenze hält nur, weil `ChallengeTodayCard.swift` bewusst ausgenommen ist.
- **Parallelarbeit:** #247 offen; Dateien nicht anfassen. Simulator ist geteilt; Sperren nehmen.
- **Ton:** UI-Läufe sind stumm.

## Changelog

- 2026-12-09: Initial spec created (Issue #229, Epic #160, Restabschluss Runde 2: AC-33 feste Uhr im Testmodus)
