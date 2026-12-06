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

## Analysis

### Art
Feature (Bereich Meditation, Baustein Abspieler-Rahmen → Sperrbildschirm). Von Claude lieferbar: ja — keine Formatänderung, jede Beschreibung (Atem, Stille, Satz) bekommt die Anzeige ohne Feld.

### Befunde (Code geprüft)
- Atem sendet heute keine `LiveStepFields` (AtemView :584 update, :624 requestStart, :1082 forceStart); Widget zeigt Pfeil (Phase 1–4) + Gesamt-Countdown. Stille mappt per `Phase.init` default auf `.inhale` → Pfeil hoch bei Stille (sichtbar falsch).
- Gesamt-Endzeit heute `start + totalSeconds + held`: läuft während Halten weiter ab (falsch).
- AtemView kennt keine Pause → kein Pausen-Zweig.
- `onPhaseChanged` feuert bei jedem Nicht-Glocken-Schritt aus `advance()`; `endHold()` ruft `advance()` → Update nach dem Tipp kommt. Keine zusätzlichen Updates nötig.
- `sectionName(isHold:)` ist private in der View; Text „Abschnitt %1$d von %2$d · %3$@“, „Luft anhalten“, „Stille“, Titel oder Muster → wird statisch gehoben und von Abspieler + Live Activity gemeinsam genutzt (keine neuen Texte, AC-5).
- Wim-Hof rollt auf 9 Abschnitte aus; Abspieler zeigt ebenfalls „von 9“.

### Ansatz (Variante B, Empfehlung Plan-Agent + eigene)
1. Reine Funktion `LiveStepFields.breath(spec:preset:cursor:phaseStart:)`: stepLabel = Abspieler-Text; stepKind `timed` mit Abschnittsende = phaseStart + Rest der Runde + restliche Runden; bei untilTap neuer stepKind `hold` mit stepStartDate; totalOpen = true, solange ein Halten (inkl. aktuellem) bevorsteht.
2. `staleDate` nil auch bei `hold`.
3. AtemView: drei Aufrufe mit `step:` und `phaseEndDate:` versorgen.
4. Widget additiv: `hold` → groß Aufwärtszähler, klein leer (Sperrbildschirm, Dynamic Island compact/expanded).
- Dateien: AtemView, LiveActivityController, FlowSpec (oder neue Datei), Widget LiveActivity → 4; ca. 130 Zeilen App-Code. Kein neues ContentState-Feld.

| Variante | Inhalt | Dateien | Zeilen | Risiko |
|---|---|---|---|---|
| A | nur Zeile + Abschnittsende | 2 | ~60 | Halten bleibt falsch, AC-1 nicht erfüllt |
| **B** | A + Halten + Gesamtzeit ausblenden + staleDate | 4 | ~130 | niedrig–mittel |
| C | B + Pfeil behalten / Satz | 5 | ~230 | nahe Limit, mehr Widget-Bau |

### Entwurf (PO-Regel UI)
`DOCS/artifacts/feat-202-sperrbildschirm/entwurf.html`, Issue-Kommentar #issuecomment-7464439019, https://claude.ai/artifact/6ZuLbyDYtw8bAh3JCuBiY3. PO hat am 2026-12-06 die Empfehlung freigegeben (ohne Pfeil, Halten = Aufwärtszähler, kein Satz); Festlegung im Issue-Kommentar „Entwurf freigegeben“.

### Risiken
- Abschnittsende über Runden: Rechnung muss Glocken (0 s) und Startglocke berücksichtigen (Unit-Tests: Atem-Runden, Stille mit Glocken, Halten, letzter Abschnitt).
- Workout-Bestand (AC-6): Widget-Änderung nur im neuen `hold`-Zweig; `LiveActivityStepUITests` + `LiveStepFieldsTests` bleiben grün.
- Beleg AC-1/3/7 nur über Konsolen-Diagnose (Widget-Prozess aus XCUITest nicht lesbar).
