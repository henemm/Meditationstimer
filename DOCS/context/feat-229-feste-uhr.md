# Kontext: feat-229-feste-uhr (#229 Runde 2, AC-33 feste Uhr)

## Ziel vor Ticket (Epic #160, ADR 0002)

- Bereich: Gewohnheiten (Karte, Wochenkarte, NoAlc-Zielstufe, Quelle), Baustein: Wirkungsnachweis S12 (#229).
- Was die App schon kann: Reine Funktionen rechnen mit `today:`/`now:`-Parameter (WeekRhythm, cardItems, CardAnswerWriter, DayAssignment.assignedDay, ClaudeStore, HabitStrip). Die Oberfläche (TrackerTab, ChallengeTodayCard, CalendarView) und der Seed-Pfad lesen aber die echte Uhr.
- Echter Unterschied: Heute prüfen UI-Tests je nach Tageszeit nur einen von zwei Zweigen (vor/ab 18 Uhr, Wochentag). Ein Lauf vor 18 Uhr beweist den Abendzweig nie (F010/F011 in #233). Nach AC-33 laufen beide Zweige in jedem Durchgang. Keine sichtbare Änderung für Nutzer.

## AC-33 (Issue #229, Wortlaut)

Kein UI-Test verzweigt nach der echten Uhrzeit oder dem echten Kalendertag (`KetteZielStufeUITests.swift:330`, `ChallengeQuelleUITests.swift:159`, `KarteWocheUITests.swift:534`, `KetteUITestCase.swift:269`); die App bekommt im Testmodus eine einstellbare Uhr, und beide Zweige (vor und ab 18 Uhr, Wochenwechsel) laufen in jedem Durchgang.

## Betroffene Stellen (Stand origin/main 8e8f74f)

### UI-Tests mit Verzweigung nach echter Uhr
- `LeanHealthTimerUITests/KetteZielStufeUITests.swift:331` `abend = hour >= 18` → Erwartung Erledigt/offen (Z. 332–342).
- `LeanHealthTimerUITests/ChallengeQuelleUITests.swift:159` `hour >= 18` → `waitForDone` oder offen.
- `LeanHealthTimerUITests/KarteWocheUITests.swift:534–549` `hour >= 18` → Wochenstand 1/3 oder 0/3; Z. 227–228 `todayIndex()` nach echtem Wochentag.
- `LeanHealthTimerUITests/KetteUITestCase.swift:269`: heute keine Zeitverzweigung mehr (Zeilenangabe im Issue veraltet); echte Uhr steckt in `KetteUITestCase.swift:96` (`dayString(offset:)`) und `KetteUITestCase+Tracker.swift:263` (`otherDayOffset` nach Tag im Monat).
- Außerhalb des Scopes: `ReminderLieferungUITests.swift` (Erinnerung, Dateien von #246 tabu), Timeouts in Meditation-/Workout-Tests (#247 tabu, keine Verzweigung).

### App: echte Uhr an der Oberfläche
- `Meditationstimer iOS/Tabs/TrackerTab.swift:35, 128` `challengeToday = Date()`; Z. 134, 163 `Calendar.current`; Z. 196, 209 reichen `today:` weiter.
- `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:380, 435` `let now = Date()` (Antwort schreiben, Z. 439 `today: now`).
- `Meditationstimer iOS/CalendarView.swift:131, 395` Monatsraster ab `Date()`.
- `Meditationstimer iOS/Views/DayDetailSheet.swift` (2× `Date()`).
- `Services/TrackerManager.swift:62` `logEntry(timestamp: Date = Date())` (NoAlc-Eintrag); `Services/TrackerModels.swift` `DayAssignment` (cutoffHour, nimmt Datum als Parameter).
- `Services/HabitStrip.swift:32` `today: Date = Date()`.
- Seed: `Meditationstimer iOS/Meditationstimer_iOSApp.swift:161–208` (`seedEnd(daysAgo:)`, Wochenbeginn, Health-Abfrage mit `Date()`).

### Vorhandene Uhr-Abstraktion
- Keine (kein AppClock, kein `UITEST_NOW`). Testmodus-Schalter zentral in `Meditationstimer iOS/UI/TestProbe.swift` (Runde 1).
- Startargumente in `Meditationstimer_iOSApp.swift:45–216` (`#if DEBUG`).
- Unit-Tests nutzen feste Daten (`CardTestSupport.swift:35`, `ReminderS10Support.swift:79`).

## Risiken

- Kundenwirkung: Außerhalb des Testmodus muss die Uhr exakt `Date()` bleiben (Gate-Test wie `TestProbeGateTests`).
- HealthKit-Zeitpunkte (Seed, Quelle Minuten) sind echte Zeitstempel: Eine verschobene App-Uhr muss zu den Seed-Zeitpunkten passen, sonst zählt die Quelle falsch.
- Simulator-Uhr selbst ist nicht stellbar; Ansatz muss in der App liegen.
- Grenze 250 Zeilen App-Code, 4–5 Dateien: Uhr nur an den Einstiegsstellen der vier Tests (Tracker-Reiter, Karte, Kalender/Tagesblatt, Seed), nicht in allen 99 `Date()`-Stellen.
- Parallel: #247 (Meditation/Workout-Tests) offen, keine laufende Sitzung; Dateien nicht anfassen.

## Ähnliche Lösungen

- `SessionDiary(defaults:now:)` (Closure-Injektion), `ClaudeStore` `now: Date = Date()`-Parameter, Runde 1 `TestProbe` (Startargument-Schalter mit Gate-Test).

## Analysis

### Art und Ziel
Feature (Testbarkeit), keine sichtbare Änderung für Nutzer. Problem in zwei Sätzen: Vier UI-Tests prüfen je nach echter Uhrzeit/echtem Kalendertag nur einen von zwei Zweigen, ein Lauf vor 18 Uhr beweist den Abendzweig nie (F010/F011). Die App braucht im Testmodus eine einstellbare Uhr, damit jeder Zweig ein eigener, immer laufender Test wird.

### Gewählter Ansatz: A Versatz-Uhr
- `AppClock.now` = `Date() + offset`. `offset` ≠ 0 nur in `#if DEBUG`, nur mit `enable-testing` UND Startargument `uitest-now` und gültigem `UITEST_NOW` (ISO 8601 mit Zone, `ISO8601DateFormatter`); offset = Ziel − Startzeitpunkt. Reiner Helfer `AppClock.offset(arguments:environment:realNow:)` (prüfbar wie `TestProbe.isActive(arguments:)`). Ort: `Meditationstimer iOS/UI/TestProbe.swift` (keine neue Datei). Die Uhr läuft weiter (Timer, Abstände bleiben richtig).
- Feste Zeitpunkte liegen in den Tests immer in der Vergangenheit (gestern 10:00 = vor 18 Uhr, gestern 20:00 = ab 18 Uhr, Wochenbeginn-Tag der Vorwoche 10:00 = Wochenwechsel; für den Tag-Wechsel im Kalender ein Tag mitten im Monat), damit keine Health-Zeitstempel in der Zukunft entstehen (Annahme HealthKit/Zukunft nicht belegt, Frage dadurch gegenstandslos). Abstand ≥ 2 h zur 18-Uhr-Grenze, Laufzeit verschiebt nichts.

### App-Stellen (5 Dateien, ca. 45–60 Zeilen)
1. `UI/TestProbe.swift`: `enum AppClock` (~25 Z.).
2. `Tabs/TrackerTab.swift:35, 128`: `challengeToday = AppClock.now` (alles Weitere hat schon `today:`; Quellen-Fenster folgen `challengeToday`).
3. `Tracker/TrackerRow.swift:~391` `logLevel` → `logEntry(..., timestamp: AppClock.now)` (NoAlc-Stufenknopf); ggf. 212/258/507 (heute-Prüfungen der Zeile) mitziehen. `TrackerModels`/`TrackerManager` bleiben unberührt (Watch-Target sieht TestProbe nicht).
4. `Meditationstimer_iOSApp.swift`: Seed (`seedEnd`, Wochenbeginn und Lösch-Fenster beim Reset, `ClaudeStore.apply(now:)` der Testlieferung) auf `AppClock.now`.
5. `CalendarView.swift:131, 395, 533`: Monatsraster und Heute-Markierung ab `AppClock.now` (für `otherDayOffset`).
- Bewusst NICHT: `ChallengeTodayCard.swift:380/435` (Antwort schreiben, kein betroffener Test antwortet; wäre 6. Datei) → als Grenze in der Spec.

### Test-Seite (zählt nicht zur Grenze)
- Gemeinsamer Startparameter „feste Uhr“ in `KetteUITestCase` (launch/start/startTrackerList) und `KarteWocheUITests` (eigener Launch).
- `KetteUITestCase.dayString(offset:)`, `ChainDelivery` Startdatum (Z.126), `KarteWocheUITests.todayIndex()` rechnen vom festen Zeitpunkt statt `Date()`.
- If/else-Tests werden je Zweig eigene Tests: KetteZielStufe (vor/ab 18), ChallengeQuelle (vor/ab 18), KarteWoche (Wochenmitte vor 18 → 1/3 gestern, ab 18 → 1/3 heute, Wochenbeginn vor 18 → 0/3 Vorwoche), `otherDayOffset` fest (Tag mitten im Monat).
- Unit `AppClockGateTests`: ohne Argumente exakt echte Zeit; mit `uitest-now` ohne `enable-testing` Versatz 0; gültig → Ziel; ungültig/fehlend → 0; Uhr läuft weiter.
- Rot zuerst: neue Zweig-Tests scheitern, solange die App `uitest-now` ignoriert (der jeweils „falsche“ Zweig zur echten Uhrzeit).

### Verworfene Alternativen
- B Zeitzone per `TZ` (0 App-Zeilen): deckt Wochenwechsel nicht in jedem Lauf ab, Wirkung von `TZ` auf iOS unbelegt, erfüllt den Wortlaut „einstellbare Uhr“ nicht. Kippt, falls AC-33 auf die 18-Uhr-Grenze reduziert würde.
- C eingefrorene Uhr: `now − start` immer 0 (Abbruchprüfung `TrackerManager:94`, Zeitabstände), Mischung mit echten Health-Zeitstempeln; kein Vorteil gegenüber A.

### Risiken
- Stellen, die weiter `Date()` lesen (Erinnerungen, HealthKit-Fenster außerhalb TrackerTab), laufen im Uhr-Testmodus an der App-Uhr vorbei; nur relevant, wenn ein Test sie mit `uitest-now` berührt. Abgrenzung in der Spec.
- Kundenwirkung: Gate-Unit-Test sichert Versatz 0 ohne Testmodus.
- Rechnersperren vor jedem Lauf; Simulator geteilt (w52).
