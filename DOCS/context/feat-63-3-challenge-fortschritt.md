# Context: #63 Runde 63-3 — Fortschritt der Impuls-Challenge

Workflow `feat-63-3-challenge-fortschritt` · Issue #63 · Score 2 (voller Prozess, Context + Analyse kombiniert)
Gesamtplan und Datenentwurf (Variante B): `DOCS/context/feat-63-impuls-challenge.md`, Runden-Tabelle Zeile 90.

## Request Summary
Die App rechnet aus dem von Claude gelieferten Rahmen (63-2, UserDefaults `claudeChallenges`) und Hennings Einträgen
den Fortschritt einer Challenge aus: Tag X von N, Impuls des Tages, Status je Tag, letzter Tag, Verlängerung.
Sie kann den Impuls eines Tages abschließen (Eintrag mit optionaler Notiz in einem verknüpften Tracker, der beim
ersten Abschließen angelegt wird). Challenge-Tracker erscheinen nicht in der Tracker-Liste, nicht in der
Gewohnheiten-Leiste über dem Kalender und nicht in der Tracker-Auswahl des Erinnerungs-Editors.
**Keine sichtbare Änderung** in dieser Runde (Karte folgt in 63-4) → kein Entwurf nötig.

## Related Files
| Datei | Rolle | Änderung 63-3 |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeApply.swift:58` | `ClaudeStoredChallenge` (title, symbol, description, startDate `JJJJ-MM-TT`, days, impulses, claude-Herkunft mit itemId) | nur lesen |
| `Meditationstimer iOS/Models/ClaudeStore.swift:139` | `loadChallenges(from:)` | nur lesen |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:51` | `ClaudeChallenge.Impulse` (text, moment day/evening, question?) | nur lesen |
| `Services/TrackerModels.swift:244` | `Tracker.challengeItemId: String?` (63-1, Schema V2) | nur lesen |
| `Services/TrackerManager.swift:26,56` | `createTracker`, `logEntry(note:timestamp:)`; HealthKit nur wenn `saveToHealthKit` | nutzen |
| `Meditationstimer iOS/Tabs/TrackerTab.swift:22` | `@Query isActive` → Tracker-Liste | Filter `challengeItemId == nil` |
| `Services/HabitStrip.swift:19` | reiner Filter für die Leiste (#50) | Filter `challengeItemId == nil` |
| `Meditationstimer iOS/SmartRemindersView.swift:403` | `@Query isActive` → Tracker-Auswahl im Erinnerungs-Editor | Filter `challengeItemId == nil` |
| NEU `Services/ChallengeProgress.swift` | reine Berechnung + Schreiben eines Eintrags | CREATE (+ pbxproj, Projekt nutzt explizite Dateiverweise für Services) |

Nicht betroffen: Widget und Watch lesen keine Tracker. Tagesansicht im Kalender (`TrackerDayEntries.group`) bleibt
unverändert — dort sollen die Antworten laut 63-6 erscheinen.

## Existing Patterns
- Reine Kerne + dünne SwiftData-Brücke: `ClaudeApply` (rein) / `ClaudeTrackerGateway` (ModelContext, Rollback bei Fehler).
- Tageszuordnung: `Tracker.effectiveDayAssignment` ist `.timestamp`, wenn `dayAssignmentRaw == nil`. Einträge mit
  **Mittag** des Kalendertags (Lektion cutoffHour, MEMORY Nr. 2).
- `HabitStrip`/`TrackerDayEntries` als testbare statische Filter (Unit-Tests ohne UI).

## Analyse / Ansatz (Empfehlung)
1. `ChallengeProgress` (rein, `Services/ChallengeProgress.swift`):
   Eingabe: Rahmen (startDate, days, impulses), `extendedBy` (0 in 63-3, Speicherung der Entscheidung folgt 63-5),
   Menge nachgeholter Tage (leer in 63-3), Menge der Kalendertage mit Eintrag, heute, Kalender.
   Ausgabe: `totalDays = days + extendedBy`, `day` (0 vor Start, sonst 1…totalDays), `lastDay = start + totalDays − 1`,
   `impulseToday` (nil vor Start, nach Ende und an Verlängerungstagen), Status je Tag von Start bis min(heute, lastDay):
   `done` (Eintrag), `made_up` (Eintrag + als nachgeholt markiert), `skipped` (vergangen ohne Eintrag), `open` (heute ohne Eintrag),
   `isFinished` (heute > lastDay). Entspricht der Abschrift-Festlegung in `openspec/specs/integrations/claude-challenge.md` §3/§4.
2. Eintrag schreiben (Brücke mit ModelContext): Tracker mit `challengeItemId == itemId` suchen, sonst anlegen
   (Name = Titel, Symbol, `.good`, Ja/Nein, `saveToHealthKit=false`, `showInCalendar=false`, `dayAssignmentRaw=nil`);
   höchstens ein Eintrag je Tag (zweites Abschließen ändert nur die Notiz); Zeitstempel 12:00 des Kalendertags; Notiz
   einzeilig, ≤300 Zeichen, leer → nil.
3. Filter an drei Stellen (Tracker-Liste, Leiste, Erinnerungs-Tracker-Auswahl).

Rücknahme: Rahmen entfernt 63-2; Tracker und Einträge bleiben (nichts löschen); da Challenge-Tracker ohnehin gefiltert
sind, ist `isActive=false` bei Rücknahme hier nicht nötig (Tech-Lead-Festlegung).

### Alternative
- Fortschritt **gespeichert** statt berechnet (Status je Tag als JSON neben dem Rahmen): einfacher zu lesen, aber zweite
  Wahrheit neben den Einträgen → Gefahr von Abweichungen. Würde Entscheidung B (Context #63) kippen. Verworfen.
- Ausblenden per `isActive=false` statt eigenem Filter: kein Code an drei Stellen, aber dann verschwinden die Einträge
  auch aus Tagesansicht/Statistik-Abfragen auf `isActive`, und die Rücknahme-Logik verliert ihr Unterscheidungsmerkmal. Verworfen.

## Dependencies / Dependents
- Hängt an 63-1 (Schema V2) und 63-2 (Rahmen) — beide gemergt.
- 63-4 (Heute-Karte) nutzt `ChallengeProgress` + Schreiben; 63-5 liefert `extendedBy`/nachgeholt; 63-7 die Abschrift.

## Risks
- `#Predicate` mit `== nil` auf optionalem String: in SwiftData unterstützt; Test über In-Memory-Container absichern.
- Zeitzone/Mitternacht: Tage nur über `Calendar` des Geräts, `startDate` als lokaler Kalendertag parsen.
- Neue Revision mit anderer Länge: Berechnung immer aus dem aktuellen Rahmen, Einträge bleiben.
- Datei-Zahl: 4 App-Dateien + pbxproj, ~170 LoC — innerhalb der Grenzen.

## Analysis

**Type:** Feature (unsichtbare Grundlage für 63-4), Runde 63-3 von #63.

### Affected Files (Change Type)
| Datei | Change | Inhalt |
|---|---|---|
| `Services/ChallengeProgress.swift` | CREATE | reiner Rechenkern + Schreib-Brücke (ModelContext) |
| `Meditationstimer.xcodeproj/project.pbxproj` | MODIFY | neue Datei ins iOS-Target (explizite Dateiverweise) |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY | `#Predicate { $0.isActive && $0.challengeItemId == nil }` |
| `Meditationstimer iOS/SmartRemindersView.swift` | MODIFY | gleicher Predicate in der Tracker-Auswahl (Z. 403) |
| `Services/HabitStrip.swift` | MODIFY | zusätzlicher Filter `challengeItemId == nil` (Schutz, `showInCalendar=false` greift ohnehin) |

Scope: 5 Dateien (Grenze erreicht, keine sechste anfassen; sonst Rückfall „Schreiben erst in 63-4“), ~160 LoC App-Code.
Risiko: niedrig–mittel — keine Schemaänderung, keine sichtbare UI; Gefahren sind Kalender-Randfälle und der Filter auf der täglich benutzten Liste.

### Technical Approach (Variante B der Bewertung, gewählt)
- **Rechenkern** Eingabe: Rahmen (`startDate` lokal geparst, `days`, `impulses`), `Decisions { extendedBy: Int, madeUp: Set<Date> }`
  (in 63-3 immer leer/0, Persistenz folgt 63-5 — Signatur bleibt dann gleich), Kalendertage mit Eintrag, heute, Calendar.
  Ausgabe: `totalDays`, `day` (0 vor Start, sonst min(heute−start+1, totalDays)), `lastDay`, `impulseToday`
  (nur wenn 1 ≤ day ≤ days und heute ≤ lastDay; Bounds-Check auf `impulses`), Tagesliste start…min(heute,lastDay) mit
  `done`/`made_up`/`skipped`/`open`, `isFinished`. Einträge außerhalb [start, lastDay] zählen nicht, bleiben aber gespeichert.
  `madeUp`-Tage außerhalb des Bereichs werden ignoriert. „Verlängert“/„so lassen“ ändern den Tagesstatus nicht.
- **Schreib-Brücke**: TrackerLog **direkt** anlegen statt `TrackerManager.logEntry` (logEntry ruft immer den
  Erinnerungs-Abbruch-Singleton auf; HealthKit unnötig; „ein Eintrag je Tag“ braucht eigene Suche). Tracker per
  `challengeItemId` suchen, sonst anlegen (`.good`, Ja/Nein, `saveToHealthKit=false`, `showInCalendar=false`,
  `dayAssignmentRaw=nil`, `isActive=true`); `tracker.name`/`icon` beim Schreiben aus dem Rahmen nachziehen.
  Parameter `day`: abgelehnt außerhalb [start, lastDay] und für Zukunftstage. Zeitstempel 12:00 des Tags. Zweites
  Abschließen am selben Tag ersetzt nur die Notiz. Notiz: getrimmt, Zeilenumbrüche → Leerzeichen, ≤300 Zeichen, leer → nil.
  Fehler beim Speichern → `rollback()`, Rückgabe false.
- **Filter** an drei Stellen, jede mit Test (HabitStrip rein; Predicate über In-Memory-Container).

### Sichtbarer Nebeneffekt (gewollt)
Ein Eintrag macht den Tag im Kalender aktiv und erscheint in der Tagesansicht (`CalendarView:30` → `TrackerDayEntries`),
wie für 63-6 vorgesehen. Tritt erst ein, wenn 63-4 das Abschließen anbietet.

### Dependencies
63-1 (Schema V2), 63-2 (Rahmen) gemergt. Nutzer: 63-4 (Karte), 63-5 (Decisions-Persistenz), 63-7 (Abschrift).
Randfall `createDefaultTrackersIfNeeded` (fetchCount>0): Standard-Tracker entstehen beim Start, Challenge-Tracker erst
nach Annahme + Abschließen → keine Änderung, nur Testhinweis.

### Open Questions
Keine (keine Produktentscheidung offen; alles innerhalb Variante B und Spec `claude-challenge.md`).

## Abstimmung mit Nachbarsitzungen (2026-12-01)

- Nach dem Merge von 63-3 per SendMessage an `zazzy-chasing-waffle-f7` (Nachfolgerin von `-61`; bei Fehlschlag ListAgents nach „zazzy-chasing-waffle“) (#155, Runde 63-4 Heute-Karte) Bescheid geben; sie setzt an TrackerTab.swift erst danach an und rebased.
- `feat-65-gewohnheiten-5f` meidet TrackerTab, SmartRemindersView, HabitStrip und pbxproj bis zum Merge.
- 63-4-Spec ist freigegeben und nutzt die Schnittstelle aus dem Kopf von ChallengeProgressTests.swift wörtlich; jede Namens- oder Parameteränderung vor dem Merge sofort an diese Sitzung melden.
