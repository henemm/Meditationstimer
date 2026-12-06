# Kontext: #202 S11/11 Sperrbildschirm für jede Meditation

## Ziel vor Ticket (PO-Regel 05.12.2026)
- **Bereich:** Meditation (ADR 0002). **Baustein:** fester Rahmen des Abspielers, Teil Sperrbildschirm und Dynamic Island.
- **Was die App schon kann:** G9 (#169) zeigt bei Workout-Programmen den aktuellen Schritt auf dem Sperrbildschirm
  (`MeditationAttributes.ContentState` mit sechs optionalen Schrittfeldern, `LiveStepFields`, Widget `WorkoutStepContent`).
  Der Atem-Abspieler (`AtemView`, ownerId `AtemTab`) startet eine Live Activity, meldet aber nur Phase 1–4 (Pfeile) und die
  Gesamt-Endzeit; Abschnitt, Titel, Restzeit des Abschnitts und „Halten bis Tippen“ fehlen.
- **Echter Unterschied:** Jede gelieferte Meditation (Atem-Folge, Stille, Satz) zeigt auf dem Sperrbildschirm Abschnitt und
  Zeit, abgeleitet aus dem Ablauf, ohne Feld in der Beschreibung. Kein Einzelfall, sondern eine Fähigkeit des Rahmens.

## Betroffene Stellen
- `Meditationstimer iOS/Tabs/AtemView.swift`: `beginSessionAfterCountdown` (Start, ~Z. 612), `onPhaseChanged` (~Z. 569,
  sendet heute nur `phase`/`endDate`), `advance()` (~Z. 989), Abschnittszeile im Abspieler „Abschnitt %d von %d · %@“
  (`sectionName`, ~Z. 751/815), Halten bis Tippen (`untilTap`, `holds`), `liveActivityEndDate` (~Z. 195), Ende ~Z. 1054,
  Konflikt-Neustart `forceStart` ~Z. 1082.
- `Meditationstimer iOS/LiveActivityController.swift`: `LiveStepFields` (Z. 12), `start/update(step:)`, `staleDate`
  (nil bei `reps`/pausiert; „Halten“ hat ebenfalls kein Ende).
- `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift`: `stepKind != nil` → `WorkoutStepContent`
  (Zeile orange, groß Countdown `phaseEndDate`, klein Gesamt `endDate`; `reps` zeigt „12×“ + Zeit seit Schrittbeginn).
  Dynamic Island nutzt dieselben Felder.
- Attribut-Kopien App/Widget (`MeditationActivityAttributes.swift`) – nur bei neuem Feld anfassen (Ziel: kein neues Feld).
- Vertrag `DOCS/vertrag/lieferformat.md` Regel 6 und Z. 48 nennen S11 schon („ändert nichts am Format“); fortschreiben.

## Beispielinhalte (unverändert, `Contracts/deliveries/valid/`)
- `breath-wim-hof-runden.json`: 3 Abschnitte (30× 2/2, Halten bis Tippen, 5/15/1), Folge ×3 → ausgerollt 9 Abschnitte.
- `breath-zazen-25.json`: Stille „Sitzen“ 1500 s (Glocke alle 5 min) + „Ausklang“ 120 s.
- `breath-koerperreise-am-abend.json`: 8 Stille-Abschnitte à 90 s mit Titel und Satz.
- Lieferprobe im Vertrag: `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json` (existiert schon).

## Ähnliche Lösungen
- `LiveStepFields.workout(...)` in `WorkoutProgramsView.swift` Z. 2202: reine Funktion, Unit-getestet in
  `LiveStepFieldsTests`. Muster für eine reine `LiveStepFields.breath(spec:cursor:...)`.
- UI-Tests mit Lieferungen: `MeditationLieferungUITests`, `MeditationSatzUITests`, `AtemLieferungUITests`
  (Einspeisen per `uitest-claude-apply`). `LiveActivityStepUITests`: Widget-Prozess und Konsole sind aus XCUITest nicht
  lesbar; Beleg der Live-Activity-Zeilen über Konsolen-Diagnose im Durchlauf als Nutzer (Memory „UI-Test: Meditation starten“).

## Risiken
- Halten bis Tippen hat kein Ende: `staleDate` muss nil sein, sonst graut iOS die Anzeige aus.
- Wim-Hof Runde 1 hat 120 Updates (30 Runden × 4 Phasen); Updates je Schritt sind wie heute (bereits je Phase).
- Abschnitt-Restzeit bei Stille mit Glocken: Glocken sind Schritte der Dauer 0, Abschnittsende = Summe der Schritte.
- Bestand Workout (AC-6) darf sich nicht ändern; Widget-Änderung nur additiv (neuer `stepKind`).
- Konsolen-Diagnose im Simulator: Live Activities im Simulator laufen, Beleg über `log stream` der App-Zeilen.
