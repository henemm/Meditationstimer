# Adversary Dialog — feat-341-seitenwechsel
Spec: DOCS/specs/features/feature-341-seitenwechsel.md
Datum: 2026-12-20 16:20

## Checkliste
- [x] **Input:** Claude liefert ein Programm mit `exerciseId: "builtin.seitliche-planke"`, `workSeconds: 10`, `bothSides: true`.
- [x] **Output:** Die App zeigt „Seitliche Planke“ als eine Übung: rechts 10 s, „Seite wechseln“ 5 s, links 10 s; am Ende der rechten Seite ein kurzer Ton, das Startsignal endet zum Beginn der linken.
- [x] **Side effects:** Übungsauswahl und Abschrift führen acht Übungen mehr. Keine neuen Berechtigungen, keine neuen gespeicherten Einstellungen, keine neuen Audiodateien.
- [x] **AC-1:** Given die Lieferprobe `zusatz-s1-seitenwechsel.json` mit seitenlosen Übungen und `bothSides: true` (nach Zeit und nach Wiederholungen) / When die App sie ohne Zutun annimmt und abspielt / Then läuft jede Übung als rechts, 5 s „Seite wechseln“, links unter ihrem Namen ohne Seite. Das ist der erste rote Test.
- [x] **AC-2:** Given eine Zeitübung mit zwei Seiten / When die erste Seite abläuft / Then spielt `countdown-transition` dort gar nicht, und genau am Ende spielt einmal `kurz`.
- [x] **AC-3:** Given die Wechselzeit von 5 s ohne Anhalten / When sie läuft / Then spielt genau einmal `auftakt`, geplant auf 5 s minus seine Länge, sodass er zum Beginn der zweiten Seite endet.
- [x] **AC-4:** Given eine Zeitübung mit zwei Seiten / When die zweite Seite noch 3 s hat / Then spielt `countdown-transition` genau einmal wie bisher.
- [x] **AC-5:** Given eine Übung nach Wiederholungen mit zwei Seiten / When auf der ersten Seite „Fertig“ getippt wird / Then folgen `kurz` und `auftakt` wie bei einer Zeitübung, und `countdown-transition` spielt nie.
- [x] **AC-6:** Given die Wechselzeit vor Beginn des Auftakts / When angehalten und später fortgesetzt wird / Then spielt während des Anhaltens nichts, und `auftakt` spielt danach genau einmal passend zur Restzeit.
- [x] **AC-7:** Given die Restzeit der Wechselzeit ist kürzer als der Auftakt / When fortgesetzt wird / Then wird kein weiterer Auftakt geplant, und `kurz` wird nicht wiederholt.
- [x] **AC-8:** Given die Wechselzeit läuft / When das Training beendet oder verlassen wird / Then spielt der geplante Auftakt nicht mehr.
- [x] **AC-9:** Given eine einseitige Übung und Core Circuit / When sie ablaufen / Then sind Schritte, Dauer und Klänge unverändert, `kurz` kommt nicht vor.
- [x] **AC-10:** Given App-Datenbank und `builtin-exercises.json` / When beide verglichen werden / Then haben beide 75 Einträge in gleicher Reihenfolge mit gleicher Kennung, gleichem Namen und gleicher Kategorie, und die ersten 67 sind unverändert.
- [x] **AC-11:** Given die acht neuen Übungen / When Name, Wirkung und Anleitung auf Deutsch und Englisch angezeigt werden / Then entsprechen sie wörtlich den Tabellen dieser Spec.
- [x] **AC-12:** Given eine Abschrift mit den seitenlosen Übungen / When Claude die Übungen auflistet oder sucht / Then erscheinen die acht seitenlosen Einträge und keiner der 16 Paar-Einträge.
- [x] **AC-13:** Given eine Abschrift einer älteren App ohne seitenlose Übungen / When Claude die Übungen auflistet / Then erscheinen alle 16 Paar-Einträge und keine seitenlose Übung.
- [x] **AC-14:** Given ein Programm mit alten Kennungen „… links“/„… rechts“ / When es geliefert, aktualisiert oder mit `show` gelesen wird / Then wird es angenommen und gefunden wie bisher.
- [x] **AC-15:** Given Bauplan und Werkzeugbeschreibung für Programme / When Claude sie liest / Then steht dort, dass einseitige Übungen ein Schritt mit `bothSides: true` sind, dass Dauer und Anzahl je Seite gelten und dass die App den Wechsel selbst macht.
- [x] **AC-16:** Given die fünf Sätze der Gegenprobe aus der Analyse, je zwei Läufe gegen den Prüfdienst / When das Modell sie beantwortet / Then nutzen alle angenommenen Lieferungen für einseitige Übungen `bothSides: true` und keine enthält eine Kennung auf `-links` oder `-rechts`. Protokoll in `DOCS/probe/protokoll-seitenwechsel.md`.
- [x] **AC-17:** Given ein geliefertes Workout mit seitenloser Übung / When es in der App bearbeitet wird / Then zeigt die Übungsauswahl den Namen der Übung und nicht „Eigene Übung…“.

## Dialog

### Runde 1
**Adversary:** Lauf der Suiten und Angriff auf den Ablauf in der App. Unit (Simulator iPhone 17 Pro OS 27.2, ohne Parallelität, unter Sperren): 1503 Tests, 1 übersprungen (Bug-36-XCTSkip, vorbestehend), 0 Fehler. Dienst (Wegwerf-Postgres im Scratchpad, Typprüfung + alle Tests): 1747 bestanden, 0 fehlgeschlagen. UI auf eigenem Simulator, gezielt: KetteWorkoutUITests testSeitenwechselLieferprobeMitKlang, testAnhaltenInDerWechselzeitPlantAuftaktNeu, testAnhaltenNachBeginnDesAuftaktsWiederholtNichts, testBeendenInDerWechselzeitVerwirftAuftakt: Executed 4 tests, 0 failures.
Angriffe: (a) Doppelter Klang am Seitenende: `SideStepTiming.countdownBeepDue` meldet für `.right` mit zwei Seiten nichts, für einseitig und `.left` wie bisher; `kurz` nur in `beginSide(.switching)`, das nur über `SideSequence.afterEnd` bei bothSides erreicht wird (kein Weg bei Core Circuit, dort kein bothSides). (b) Auftakt nach Pause: `scheduleSwitchAuftakt` plant mit Restzeit, `switchAuftaktStarted` verhindert Wiederholung, `SwitchCuePlan.auftaktDelay` liefert nil bei Restzeit unter 2,0 s (auftakt.caf 1,996 s, kurz.caf 1,498 s, also Auftakt bei 3 s, `kurz` endet vorher). (c) Beenden: `close()` setzt `isClosed`, `play` und `checkProgress` und `doneTaps` sind gesperrt; `cancelScheduled` bei onDisappear. (d) Übungstexte: Skript vergleicht alle acht Anleitungen DE/EN in Localizable.xcstrings und in den Swift-Vorgaben wörtlich mit den Tabellen der Spec: gleich; die sieben Wirkungsschlüssel der „Left“-Fassung tragen keinen Seitenbezug.
**Implementierer:** Belege vorhanden (green-targeted.txt, green-server.txt); aktuelle Läufe bestätigen sie.

### Runde 2
**Adversary:** Andere Wege. (a) Dienst: `catalogDoc` blendet nur ein, wenn `builtin.X` in derselben ungefilterten Liste steht und Herkunft builtin ist; die 16 Paar-Kennungen sind genau die der JSON (geprüft per Skript), eigene/gelieferte Einträge unberührt, ältere Abschrift ohne seitenlose Einträge zeigt Paare (Tests mcp-read AC-12/13 grün, `show` unverändert). (b) AC-16 Belegalter: der Fingerabdruck der Dienstbeschreibung (instructions, Werkzeuge, Schemas) wurde im Wegwerf-Dienst neu berechnet: 7e1e01aea6f997df072588c91f3b2d198f1044a06a3310cab0d64f9ff81ebc31, identisch mit der Stand-Zeile von DOCS/probe/protokoll-seitenwechsel.md. Das Protokoll (10 von 10 grün, 58 exerciseId-Zeilen, keine mit -links/-rechts) gehört also zur heutigen Beschreibung. (c) Zahlenreste: kein Code oder Test mehr mit 67 Übungen; JSON 75 Einträge, catalogVersion 3, letzte acht in Spec-Reihenfolge. (d) Lieferprobe zusatz-s1-seitenwechsel.json: seitenlose Kennungen, bothSides nach Zeit und nach Wiederholungen, Test grün. (e) Restrisiko Klangendzeit: Auftakt startet über `audioQueue` mit Sitzungsaktivierung, kann daher um Millisekunden nach dem Seitenbeginn enden; kein Spec-Verstoß (Spec: „geplant auf 5 s minus Länge“), nur beobachtet.
**Implementierer:** Keine Gegenrede zu (e).

### Confirmations
Confirmation: Input/Output/Side effects
Code reference: Meditationstimer iOS/Services/ExerciseDatabase.swift:611
Evidence: acht Einträge ab Zeile 611 in Spec-Reihenfolge, Namen-EN-Zuordnung ab Zeile 760; ExerciseCatalogTests und TranscriptBuilderTests grün (75 Einträge).
Status: CONFIRMED

Confirmation: AC-1, AC-5
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1445
Evidence: beginSide(.switching) spielt kurz, plant Auftakt; Lieferprobe-UI-Test mit Klangfolge grün (Zeit- und Wiederholungsübung).
Status: CONFIRMED

Confirmation: AC-2, AC-4, AC-9
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2277
Evidence: leadsToSwitch unterdrückt countdown-transition nur für .right mit isBothSides; einseitig und .left unverändert; WorkoutSidesTests grün, einseitige Übung am Ende der Lieferprobe mit countdown-transition@right.
Status: CONFIRMED

Confirmation: AC-3, AC-6, AC-7
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1400
Evidence: Planung nur ohne bereits begonnenen Auftakt, Restzeit minus Länge, nil unter der Länge; WorkoutSwitchCueTests (4) und UI-Tests Anhalten vor und nach Beginn des Auftakts grün.
Status: CONFIRMED

Confirmation: AC-8
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:184
Evidence: close() sperrt Klang und Fortschritt, aufgerufen bei manuellem Ende (Zeile 899); testBeendenInDerWechselzeitVerwirftAuftakt grün.
Status: CONFIRMED

Confirmation: Klang kurz geladen
Code reference: Meditationstimer iOS/WorkoutSoundPlayer.swift:64
Evidence: .kurz in prepare() geladen, WorkoutSwitchCueTests.testKurzIstGeladenUndEndetVorDemAuftakt grün.
Status: CONFIRMED

Confirmation: AC-10, AC-11, AC-17
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:395
Evidence: pickerCatalog liefert alle 75 Katalogübungen (Auswahl enthält die Kennung); Anleitungstexte DE/EN gleich der Spec (Skript); WorkoutPhaseMigrationTests und WorkoutSpracheTests grün.
Status: CONFIRMED

Confirmation: AC-12, AC-13, AC-14
Code reference: server/src/read-tools.ts:171
Evidence: hidden nur bei builtin.X in derselben Liste; mcp-read-Tests (neu/älter/eigene/show) grün, 1747 Dienst-Tests grün.
Status: CONFIRMED

Confirmation: AC-15
Code reference: server/src/forms.ts:71
Evidence: BOTH_SIDES_HELP (bothSides: true, je Seite, Wechsel macht die App) steht im Bauplan Programm und in STEP; ONE_SIDE_HELP für Übungen.
Status: CONFIRMED

Confirmation: AC-15 Werkzeugbeschreibung
Code reference: server/src/mcp.ts:77
Evidence: STEP enthält BOTH_SIDES_HELP und gilt für steps und parts; exercise_define trägt ONE_SIDE_HELP.
Status: CONFIRMED

Confirmation: AC-16
Code reference: server/src/forms.ts:71
Evidence: Fingerabdruck der aktuellen Beschreibung gleich dem im Protokoll (10 von 10 grün, keine Paar-Kennung); Modell nicht neu befragt.
Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:2aac6d9f516d4b6536644be018e696e60e9c98a7501599f86f4f25f934166c69  Meditationstimer iOS/Services/ExerciseDatabase.swift
- sha256:a32b38c9981092bbd52dc8232086ed6e67fe3df7da68110e17e2b6f2c28bc8ff  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:4782dabf014ae7a96be05252af75c9f175f91dae955596014919525fc183c22a  Meditationstimer iOS/WorkoutSoundPlayer.swift
- sha256:995e91bcafa26034c50c919029b02a1f2a84d10ba298f15388fa5d999d5f9a62  server/src/forms.ts
- sha256:0c7a93fb0cf4ed89c512979ed1a6e98f076c0681733779a61cfe847bce6387ea  server/src/mcp.ts
- sha256:e53ff05e06e36809a208ab91867bc66dcb885c147b2e579abc4e1f2f84df4c04  server/src/read-tools.ts

## Prüfbasis

- base: 9aa10575f6b2f14f0fe77fe78d8e234fab3ea996
- blob:168a96b40315f171441c6ba1358dcf5f3a49ba98  Meditationstimer iOS/Services/ExerciseDatabase.swift
- blob:6542325abe38cd7ff990d746faaf20294d56b4d5  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:c6c2a3bc56c6c85514c57f8b0f3dc830f03e9fef  Meditationstimer iOS/WorkoutSoundPlayer.swift
- blob:38c908de8bc0e16ca78b3a8606da2b0d2528be94  server/src/forms.ts
- blob:dbb78f412e87e7c0f4ec8a004336e1aa17f7cf76  server/src/mcp.ts
- blob:2591928663dc6245d62f7d15bc010cdef0ea1eb8  server/src/read-tools.ts
- fp:0ffd26fb951063dc4f5d8111eb129e33bd90574495fe133c59c89478475a6b20  Meditationstimer iOS/Services/ExerciseDatabase.swift
- fp:817d8d74dd5f6f842913ec126addc44777cf9d937c463ad52f93a38d8ee58349  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:bd3c6fde4a7c03c4b5504df733e426fe2d8614837185c07701cd6d1ab641f899  Meditationstimer iOS/WorkoutSoundPlayer.swift
- fp:d4c4acb375145436fdcdb3ea2fe48a540014015f7959f1c1993314132751f25c  server/src/forms.ts
- fp:90c086a1d12b19626a7eda3a9724769545e4c4573dfe355770b4df6b270d43ca  server/src/mcp.ts
- fp:a99719e38805c3b9afeb82c3e085aa60c26923061112cc961807a52ad4ff277f  server/src/read-tools.ts

## Geprüfte Dateien

- sha256:2aac6d9f516d4b6536644be018e696e60e9c98a7501599f86f4f25f934166c69  Meditationstimer iOS/Services/ExerciseDatabase.swift
- sha256:a32b38c9981092bbd52dc8232086ed6e67fe3df7da68110e17e2b6f2c28bc8ff  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:4782dabf014ae7a96be05252af75c9f175f91dae955596014919525fc183c22a  Meditationstimer iOS/WorkoutSoundPlayer.swift
- sha256:995e91bcafa26034c50c919029b02a1f2a84d10ba298f15388fa5d999d5f9a62  server/src/forms.ts
- sha256:0c7a93fb0cf4ed89c512979ed1a6e98f076c0681733779a61cfe847bce6387ea  server/src/mcp.ts
- sha256:e53ff05e06e36809a208ab91867bc66dcb885c147b2e579abc4e1f2f84df4c04  server/src/read-tools.ts

## Prüfbasis

- base: 9aa10575f6b2f14f0fe77fe78d8e234fab3ea996
- blob:168a96b40315f171441c6ba1358dcf5f3a49ba98  Meditationstimer iOS/Services/ExerciseDatabase.swift
- blob:6542325abe38cd7ff990d746faaf20294d56b4d5  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:c6c2a3bc56c6c85514c57f8b0f3dc830f03e9fef  Meditationstimer iOS/WorkoutSoundPlayer.swift
- blob:38c908de8bc0e16ca78b3a8606da2b0d2528be94  server/src/forms.ts
- blob:dbb78f412e87e7c0f4ec8a004336e1aa17f7cf76  server/src/mcp.ts
- blob:2591928663dc6245d62f7d15bc010cdef0ea1eb8  server/src/read-tools.ts
- fp:0ffd26fb951063dc4f5d8111eb129e33bd90574495fe133c59c89478475a6b20  Meditationstimer iOS/Services/ExerciseDatabase.swift
- fp:817d8d74dd5f6f842913ec126addc44777cf9d937c463ad52f93a38d8ee58349  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:bd3c6fde4a7c03c4b5504df733e426fe2d8614837185c07701cd6d1ab641f899  Meditationstimer iOS/WorkoutSoundPlayer.swift
- fp:d4c4acb375145436fdcdb3ea2fe48a540014015f7959f1c1993314132751f25c  server/src/forms.ts
- fp:90c086a1d12b19626a7eda3a9724769545e4c4573dfe355770b4df6b270d43ca  server/src/mcp.ts
- fp:a99719e38805c3b9afeb82c3e085aa60c26923061112cc961807a52ad4ff277f  server/src/read-tools.ts
