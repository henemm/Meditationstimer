# Context: feat-169-sperrbildschirm (#169, G9 Epic #160)

## Request Summary
Sperrbildschirm (Live Activity) und Dynamic Island sollen auch bei Abläufen mit mehreren Schritten stimmen:
Atem-Abschnitte (#162), „Halten bis Tippen“ (#163), Wiederholungen mit „Fertig“ (#165), Seitenwechsel (#166).
Umfang laut Issue: Live-Activity-Daten um optionale Schritt-Angaben erweitern, App und Widget gleich halten.
Nicht enthalten: Einstiegstext (#168, andere Sitzung, ändert `Tabs/MeditationTab.swift`).

## Related Files
- `Meditationstimer iOS/MeditationActivityAttributes.swift:13-31` — ContentState: endDate, phase (1–4), ownerId, isPaused, phaseEndDate?
- `MeditationstimerWidget/MeditationActivityAttributes.swift:14-24` — Kopie, muss identisch bleiben (Codable über Prozessgrenze)
- `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift` — LockScreenView l.308+ (Doppel-Timer wenn phaseEndDate, sonst ein Timer + Icon je ownerId); Dynamic Island l.37+ (Icons je ownerId/phase), Timer `phaseEndDate ?? endDate` l.225, Expanded l.104
- `Meditationstimer iOS/LiveActivityController.swift` — start l.50 (Activity.request l.73), requestStart l.102, forceStart l.118, update l.136 (staleDate 15 s), end l.157
- `Tabs/WorkoutProgramsView.swift` — start l.822, update bei LiveStep-Wechsel l.589-597 (phase = isWork && part != .switching ? 1 : 2), Pause/Weiter l.922/l.961, Ende l.851; stepSeconds 0 für Reps l.250-252; SessionPhase.endDate nil für Reps l.497-499; „Fertig“ l.1138-1139 ohne Update
- `Tabs/AtemView.swift` — update l.554 (nur bei Phasenwechsel), requestStart l.588, forceStart l.990, end l.962; liveActivityEndDate l.166-172 (untilTap zählt 0, held addiert)
- `Tabs/MeditationTab.swift:436/462/471/546` — Offene Meditation (nicht anfassen, #168)
- `Tabs/WorkoutTab.swift:613/735/815` — Legacy-Workout
- `SessionManager.swift:51-74` — vermutlich tote LA-Helfer (nicht Teil dieses Issues)

## Existing Patterns
- Neue ContentState-Felder optional → alte JSON decodiert weiter (`testContentState_decode_withoutPhaseEndDate_backwardCompatible`).
- Optional-Felder wie `display`, `reps`, `sections` in #162–#165: Alt-Daten bleiben gültig.

## Befund (was heute falsch ist)
1. **Wiederholungen:** phaseEndDate nil, endDate aus set.totalSeconds (Reps = 0 s) → Gesamt-Countdown zu kurz, läuft ab, während man noch übt; kein Update bei „Fertig“; keine Anzahl auf dem Sperrbildschirm; Pause im Reps-Schritt verliert den Schritt-Timer.
2. **Halten bis Tippen (Atem):** Update nur beim Phasenwechsel → während des Haltens Gesamt-Countdown veraltet; Sperrbildschirm zeigt keinen „Halten — tippen“-Zustand.
3. **Seitenwechsel:** Wechsel-Fenster nutzt Pausen-Symbol (phase 2), Seite (rechts/links) nicht sichtbar.
4. **Atem-Abschnitte:** kein Hinweis, in welchem Abschnitt/welcher Runde man ist.

## Dependencies / Dependents
- ActivityKit (App ↔ Widget-Extension), FlowSpec/FlowCursor (#161/#162), WorkoutPhase.reps (#165), Seitenwechsel (#166).

## Existing Specs
- `openspec/specs/platforms/widget.md` l.11-74, 126-130; `openspec/specs/features/workouts.md` l.272-284; `openspec/specs/features/meditation-timer.md` l.139-171
- `DOCS/specs/features/feature-165-wiederholungen.md` l.93/140/206, `feature-166-seitenwechsel.md` l.97/135, `feature-162-atem-abschnitte.md` l.49/76/134, `feature-163-atem-halten.md` l.76/123

## Tests
- Unit: `LiveActivityContentStateTests` (6), `BreathSectionsTests` testAC12a/testAC13_163
- UI: `LeanHealthTimerUITests` testWorkoutLiveActivityDualTimerOnLockScreen (l.3206), testWorkoutLiveActivityDynamicIslandExpanded (l.3286)
- Keine Tests für Reps, Seitenwechsel, ownerId-Darstellung.

## Risks
- Sichtbare Änderung am Sperrbildschirm → Entwurf vor Spec Pflicht (PO-Regel), Epic-Entwurf XA4djEpqDJ6SKCnNZ3NmDB nur als Grundlage.
- Live Activity im Simulator nur eingeschränkt prüfbar (Memory: Konsolen-Diagnose / Sperrbildschirm-UI-Test vorhanden).
- Zwei Attribut-Kopien auseinanderlaufen lassen → Decode-Fehler, Aktivität verschwindet.
- Scope: Workout + Atem + Widget + 2 Attribute = 5 Dateien; ggf. Schnitt (Workout zuerst, Atem danach) nötig.
- MeditationTab.swift gehört #168 — nicht anfassen.

## Analysis

**Type:** Feature (Umbau-Schritt G9, Epic #160)

**Recherche:** `Text(timerInterval:pauseTime:countsDown:showsHours:)` und `Text(date, style: .timer)` laufen im Widget ohne App-Updates (zählt nach Ablauf eines vergangenen Datums aufwärts); lokale `activity.update` werden vom System zusammengefasst, Apple nennt keine feste Grenze → nur ereignisgesteuert aktualisieren (bestehendes Muster). Quellen: developer.apple.com/forums/thread/733305, /thread/735124, /thread/797554, developer.apple.com/documentation/activitykit/activitystate/stale.

**Varianten:**
| | A: nur endDate korrigieren | B: Schritt-Felder + Widget, nur Workout (Empfehlung) | C: B + Atem in einem Issue |
|---|---|---|---|
| behebt | Gesamtzeit teilweise | Wiederholungen, Seitenwechsel | alles |
| Dateien | 2–3 | 5 | 6 |
| App-LoC | ~40 | ~130 | ~185 |
| Grenzen | ok | ok | über 4–5 Dateien |
A zeigt weder Seite noch Anzahl → verfehlt das Issue-Ziel.

**Empfehlung B, Schnitt:** #169 = Workout (Wiederholungen + Seitenwechsel). Atem (Abschnitte, Halten bis Tippen) → neues Issue im Epic, nutzt dieselben Widget-Felder (+ AtemView, ~55 LoC).

**Affected Files (#169):**
- MODIFY `Meditationstimer iOS/MeditationActivityAttributes.swift` (+10): optionale Felder `stepLabel: String?`, `stepKind: String?` (timed/reps/untilTap/switch), `stepStartDate: Date?`, `totalOpen: Bool?`
- MODIFY `MeditationstimerWidget/MeditationActivityAttributes.swift` (+10): identisch
- MODIFY `Meditationstimer iOS/LiveActivityController.swift` (+15): Schritt-Angaben an start/update durchreichen
- MODIFY `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift` (+70): Schrittzeile, Aufwärtszähler für offene Schritte, Gesamtzeit ausblenden bei totalOpen, Wechsel-Symbol statt Pause; Dynamic Island mit
- MODIFY `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (+40): reiner Builder für Schritt-Angaben, Aufruf bei Schrittwechsel/Pause/Weiter
- NICHT: `Tabs/MeditationTab.swift` (#168), `Tabs/WorkoutTab.swift` (Legacy, nil = alte Darstellung), `AtemView.swift` (Folge-Issue)

**Technical Approach:**
- Offener Schritt (Wiederholungen): große Zeile = Übung/„12 Wdh.“, Aufwärtszähler seit Schrittbeginn; bei Pause eingefroren (statischer Text wie `timeString`).
- Gesamtzeit: ausblenden, solange noch offene Schritte kommen (ein Countdown nur über die getimten Schritte läuft vor dem Ende auf 0:00 = heutiger Fehler). Alternative: „mind. mm:ss“.
- Seitenwechsel: Seite („Rechts“/„Links“) als Zeile, Wechsel-Fenster mit eigenem Symbol und „Seite wechseln“.
- Layout-Weiche im Widget über `stepKind`, nicht mehr nur `phaseEndDate`.
- staleDate 15 s prüfen: offene Schritte dürfen nicht „veraltet“ abgeblendet werden.

**Tests:** Unit-Tests auf den Builder (getimt, Wiederholungen, Wechsel, Fertig, Pause) + Decode alter JSON + Feldgleichheit beider Attribut-Kopien. Bestehender UI-Test l.3206 macht nur Bilder ohne Prüfung; Sperrbildschirm-Darstellung per SwiftUI-Vorschau/Simulator-Bild belegen.

**Scope/Risk:** 5 Dateien, ~130 App-LoC, Risiko mittel (sichtbar, Codable über Prozessgrenze).

**Open Questions (PO):**
1. Entwurf Sperrbildschirm (Pflicht vor Spec).
2. Gesamtzeit bei offenen Schritten: ausblenden (Empfehlung) oder „mind. mm:ss“.
3. Schnitt: Atem als eigenes Issue.

## PO-Entscheidung (2026-12-05)
Entwurf freigegeben: W1 Zeit seit Beginn (Restzeit ausblenden bei offenen Schritten), W2 „Übung · Seite“, W3 „⇄ Seite wechseln“ + Wechsel-Zeichen in der Dynamic Island. Atem abgespalten → #202 (G9b). Wortlaut der Texte: Issue-Kommentar #169 „Entwurf freigegeben“. Entwurf: DOCS/artifacts/feat-169-sperrbildschirm/entwurf.html, https://claude.ai/artifact/CPqD9deaVVDCRupG9cGtdi
