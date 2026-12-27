---
entity_id: bug-14-zombie-deeplink
type: bugfix
created: 2026-12-27
updated: 2026-12-27
status: draft
workflow: bug-14-zombie-deeplink
issue: 14
---

# Mini-Spec: Workout-Programm räumt auf, wenn ein Link den Reiter wechselt (#14)

Von Claude lieferbar: nicht betroffen (Abspieler-Verhalten, kein Lieferformat).

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Workout. **Baustein:** Abspieler eines Programms (`WorkoutProgramSessionCard`), Ende der Sitzung.
- **Gibt es schon:** Seit #36 beendet die Karte die Sitzung in `onDisappear` (Reiterwechsel von außen). Funktioniert, solange das Training kürzer als 3 s lief.
- **Echter Unterschied:** Nach mehr als 3 s Training bleibt die Karte stehen und hält beim Zurückkehren den Bildschirm wieder wach (Zombie). Keine Kosmetik: Bildschirm geht nicht mehr aus.

## Ursache (belegt, Messprotokoll im Issue-Kommentar vom 2026-12-27)

1. Ein Link aus dem Hintergrund wechselt den Reiter, `TabView` behält den Workout-Reiter samt Zustand. `onDisappear` der Karte feuert im Zustand *inactive*, `endSession(manual: true)` läuft an.
2. `endSession` (`Tabs/WorkoutProgramsView.swift`, `if await logSession() { return }  // Effort-Sheet ruft close()`): Nach mehr als 3 s (`meetsMinimum`) zeigt `logSession` das Bewertungsblatt bzw. den Hinweis „Not Saved to Health“ und überlässt `close()` diesem Blatt. Die Karte ist unsichtbar, das Blatt erscheint nie, `WorkoutTab.runningSet` bleibt gesetzt.
3. Beim Zurückkehren auf den Reiter startet `.task` der Karte neu und ruft `setIdleTimer(true)` trotz beendeter Sitzung (`sessionEnded`); der Ablauf startet erneut.

## Entscheidungen

1. **Abbau-Pfad schließt selbst:** `onDisappear` ruft `endSession(manual: true, presentable: false)`. Mit `presentable: false` speichert `endSession` wie bisher (Tagebuch, Health, Live Activity aus, Bildschirmsperre frei), zeigt aber weder Bewertungsblatt noch Speicherhinweis und ruft danach `close()`. Alle anderen Aufrufer bleiben unverändert (`presentable` Vorgabe `true`).
2. **Kein Neustart nach Ende:** `.task` der Karte bricht sofort ab, wenn `sessionEnded` gesetzt ist (kein `setIdleTimer(true)`, kein erneuter Ablauf).
   *Alternative:* Bewertungsblatt beim Zurückkehren nachholen; verworfen, weil die Karte dann als Zwischenzustand mit wacher Bildschirmsperre stehen bliebe und mehr Zustand bräuchte.
3. Nicht angefasst: freies Training (`WorkoutTab`, eigener Abbau-Pfad, Fehler dort nicht nachgestellt), Meditation und Atem.

## Acceptance Criteria

- **AC-1:** Programm starten, mindestens 5 s trainieren, App in den Hintergrund, Link `henemm-lht://start?tab=atem&preset=Box%20Breathing` öffnen, zurück auf den Workout-Reiter: Die Trainingskarte (`workout.training.close`) ist weg und `workout.idleTimer` meldet `off` (UI-Test, vorher rot).
- **AC-2:** Derselbe Ablauf schreibt die Einheit weiter ins Tagebuch bzw. nach Health wie ein manuelles Beenden; nur Bewertungsblatt und Speicherhinweis entfallen (Quelltext-Prüfung im Unit-Test: `onDisappear` nutzt `presentable: false`, `.task` prüft `sessionEnded`).
- **AC-3:** Die bestehenden Abläufe aus #36 bleiben grün: Abbruch im Startvorlauf und Reiterwechsel im Training nach 2 s (`WorkoutAufraeumenUITests`), sowie manuelles Schließen mit Bewertungsblatt (`SessionFeedbackUITests`).

## Scope

- `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (ca. 10 Zeilen App-Code)
- `LeanHealthTimerUITests/WorkoutAufraeumenUITests.swift` (neuer Test)
- `LeanHealthTimerTests/WorkoutAbbauQuelltextTests.swift` (Quelltext-Prüfung, neue Datei)

Keine neuen Berechtigungen, keine AppStorage-Schlüssel, kein sichtbarer Text.

## Test Plan

1. RED: `WorkoutAufraeumenUITests/testDeepLinkImHintergrundRaeumtAuf` (AC-1) und `WorkoutAbbauQuelltextTests` (AC-2) zeigen den Fehler.
2. GREEN: beide grün; dazu `WorkoutAufraeumenUITests/` und `SessionFeedbackUITests/` (AC-3), alles über `Scripts/mit-sperren.sh` mit `UITEST_NO_RETRY=1`.

## Definition of Done

- Build grün, die genannten Unit- und UI-Tests grün (`Executed N tests`, N ≥ 1, keine Wiederholung).
- Ablauf im Simulator als Nutzer durchgespielt (UI-Test mit echtem Link aus dem Hintergrund).
- Issue #14 mit Ergebnis kommentiert und geschlossen.
