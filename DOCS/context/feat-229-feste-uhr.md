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
