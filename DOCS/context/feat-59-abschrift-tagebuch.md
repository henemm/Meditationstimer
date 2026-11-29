# Context: feat-59-abschrift-tagebuch (#59, B3b, Epic #44)

## Request Summary

Die App schickt dem Habits-Dienst heute die Abschrift **Fassung 1** (nur Bausteine + Lieferergebnisse). Ziel: Abschrift
**Fassung 2** mit `history` (Tagebuch der Einheiten der letzten 90 Tage, Rückmeldung nach dem Training, Serien
Meditation/Workout), damit Claude über das Werkzeug `history` Programme am tatsächlichen Verlauf ausrichten kann
(Konzept Abschnitt 8, Beispiel „Anpassen“).

**Teil „Was Claude sieht“ in den Einstellungen entfällt:** in #57 vom PO am 2026-11-26 gestrichen
(„~~Liste der Lieferungen, ‚Was Claude sieht‘~~ gestrichen“). #59 übernimmt diesen Teil daher nicht.

## Vertrag (steht schon, Dienst nimmt v1 und v2 an)

- Spec Dienstseite: `openspec/specs/integrations/claude-rueckblick.md` (B3a, #58 geschlossen), Abschnitt 2.
- Schema: `Contracts/transcript/transcript-v2.schema.json`, Beispiele `Contracts/transcript/v2/{valid,invalid}/`.
- Dienstprüfungen über das Schema hinaus (`server/src/transcripts.ts` `historyProblem`):
  - `startedAt` ≤ `generatedAt` und ≥ `generatedAt − 90 Tage`
  - `programId` bei `workout` muss in `programs`, bei `breath` in `breaths` der Abschrift stehen
  - `streaks.*.current ≤ longest`
- Schema-Regeln je Sitzung: `meditation` ohne `programId` und ohne `feedback`; `workout` mit `programId` Pflicht;
  `breath` mit `programId` Pflicht, ohne `feedback`. `feedback.note` 1–200 Zeichen, einzeilig, ohne Steuerzeichen.
- Eine ungültige Abschrift lehnt der Dienst **ganz** ab → App muss Einträge, die nicht passen, vorher aussortieren.
- `reminders`, `challenges`, `trackers` sind in v2 optional und **nicht** Teil von #59 (eigene Issues).

## Related Files

| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/Models/TranscriptBuilder.swift` (171 Z.) | baut Abschrift v1 (`readCurrent`, `build`); hier kommt `history` dazu, `version` → 2 |
| `Meditationstimer iOS/Models/SessionDiary.swift` (160 Z.) | Tagebuch (`sessionDiary` in UserDefaults), Einträge mit Art, `programId`, Dauer, `completed`, `rating`, `note` |
| `Meditationstimer iOS/Claude/ClaudeSync.swift:62-64` | einziger App-Aufrufer von `readCurrent`/`build` |
| `Meditationstimer iOS/StreakManager.swift` | Serien aus Health-Minuten; speichert `StreakData` in `meditationStreak`/`workoutStreak` (UserDefaults) — **ohne „längste Serie“** |
| `LeanHealthTimerTests/TranscriptBuilderTests.swift` (886 Z.) | Tests inkl. Goldendateien `Contracts/transcript/app-generated/{empty,full,limits}.json` (Byte-Vergleich, v1) |
| `DOCS/specs/features/feature-57-s3-abschrift.md` | App-Spec Abschrift v1 (Regeln R1–R14) — wird um v2 erweitert oder Nachfolge-Spec |
| `DOCS/specs/features/feature-49-tagebuch.md` | Spec Tagebuch (#49) |

## Aufrufer des Tagebuchs (welche `programId` landet drin)

- `MeditationTab.swift:414` — `meditation`, `programId: nil` ✔ passt zum Vertrag
- `AtemView.swift:743` — `breath`, `programId` = Claude-Kennung oder `own.<uuid>` ✔ (wenn Atemübung noch existiert)
- `WorkoutProgramsView.swift:742` — `workout` mit Programm-Kennung ✔ (wenn Programm noch existiert)
- `WorkoutTab.swift:791` — **freies Workout (Intervall-Timer), `programId: nil`** ✘ Vertrag verlangt bei `workout` eine Programm-Kennung

## Existing Patterns

- `TranscriptBuilder` ist rein (keine Seiteneffekte), sortierte Schlüssel, Kappungen (`prefix`), `clean()` für Texte,
  `matches()` für Kennungsmuster, `iso()` für Zeitstempel → für `history` wiederverwenden.
- `readCurrent` liest jede Quelle tolerant (`unreadable`-Flag, R14) → Tagebuch und Serien genauso lesen.
- Goldendateien als Byte-Vergleich; bei v2 müssen sie neu erzeugt werden (oder v2-Goldendateien neben v1).

## Dependencies / Dependents

- Abhängig von: A3 (#49, zu), B3a (#58, zu), B2d (#57, **offen** — Abgleich steht aber: `ClaudeSync` lädt Abschrift hoch;
  offen ist dort nur die PO-Frage zur Sichtbarkeit gelieferter Einzelübungen, siehe Memory `project_57-e2e-blockiert`).
- Dependents: Claude-Werkzeug `history` (Dienst) bekommt erst mit #59 echte Daten.

## Risks / offene Punkte für die Analyse

1. **Freies Workout ohne Programm:** Vertrag erzwingt `programId` bei `workout`. Wege: Eintrag weglassen, oder
   Vertrag/Dienst ändern (z. B. `programId` optional bzw. Sonderkennung). Weglassen verliert Verlauf; Vertragsänderung
   berührt den Dienst (Server-Deploy).
2. **Gelöschte/umbenannte Programme:** Tagebuch-Einträge zu Programmen, die nicht mehr in der Abschrift stehen, lässt der
   Dienst nicht zu → App muss sie aussortieren (oder `programId` weglassen — geht bei workout/breath nicht).
3. **„Längste Serie“ gibt es in der App nicht.** `StreakManager` kennt nur `currentStreakDays`. Wege: aus dem Tagebuch
   berechnen (90-Tage-Fenster, weicht von der Health-basierten Serie in der App ab), `longest = current` setzen
   (informationsarm), oder neue Speicherung der Bestleistung (ab jetzt). Konzept 12: Serien-Zahlen stammen aus
   Health-Minuten, „vor einer Öffnung für andere prüfen“.
4. **Rückmeldung nur bei Workout** (App setzt sie nur dort, `setFeedback` prüft `kind == .workout`) ✔ passt.
5. **Zeitfenster:** Tagebuch hält 90 Tage relativ zum Aufnahmezeitpunkt; Abschrift muss relativ zu `generatedAt` filtern
   (Grenzfall genau 90 Tage, Einträge „in der Zukunft“ durch Uhrumstellung).
6. **Golden-Byte-Tests** brechen zwangsläufig (version 2, neues Feld) → bewusst neu erzeugen, Herkunft dokumentieren.
7. **Datenschutzgrenze (Konzept 7):** keine weiteren Felder; Test, dass nur die erlaubten Schlüssel vorkommen.

## Analysis

**Type:** Feature (Erweiterung Abschrift v1 → v2, App-Seite zu B3a)

### Affected Files

| Datei | Change | Umfang |
|---|---|---|
| `Meditationstimer iOS/Models/TranscriptBuilder.swift` | MODIFY | `version` 2; `TranscriptInput` + `diary`, `streaks`; `readCurrent` liest beides tolerant (R14); neue reine Funktion `history(...)` (<50 LoC); ~90–110 LoC |
| `Meditationstimer iOS/StreakManager.swift` | MODIFY | nur bei Weiche B1: `StreakData.longestStreakDays` (`decodeIfPresent ?? 0`), in `updateStreak` `max(longest, current)`; ~15–20 LoC |
| `Meditationstimer iOS/Claude/ClaudeSync.swift` | MODIFY | Aufruf von `build` um neue Eingaben ergänzen; ~3 LoC |
| `LeanHealthTimerTests/TranscriptBuilderTests.swift` | MODIFY | neue Tests + Fixtures mit Tagebuch/Serien (zählt nicht) |
| `Contracts/transcript/app-generated/{empty,full,limits}.json` | MODIFY | Goldendateien neu erzeugen (v2), Diff von Hand prüfen; v1-Goldens entfallen (App baut kein v1 mehr) |
| `DOCS/specs/features/feature-57-s3-abschrift.md` o. neue `feature-59-abschrift-v2.md` | CREATE/MODIFY | Regeln R15 ff. |

App-Code gesamt ~120–140 LoC, 3 Dateien → innerhalb der Grenzen. Kein Server-Deploy (Dienst nimmt v2 schon an).

### Technical Approach

- `history.sessions`: Tagebuch filtern auf `generatedAt − 90 Tage ≤ startedAt ≤ generatedAt` (auf ganze Sekunden wie `iso()`), aufsteigend, `suffix(1000)`.
- `workout`/`breath` nur, wenn `programId` in den **tatsächlich gebauten** `programs`/`breaths` steht (nach `compactMap`, `unique`, `prefix(200)`); sonst Eintrag weglassen → Dienst lehnt sonst die ganze Abschrift ab.
- `meditation`: ohne `programId`, ohne `feedback`. `breath`: ohne `feedback`. `feedback` nur bei `workout` mit `rating`; `note` über `clean(…, 200, lines: false)`.
- `streaks`: aus UserDefaults `meditationStreak`/`workoutStreak` (JSON `StreakData`) lesen; fehlt → 0/0; `longest = max(longest, current)`, Deckel 10 000.
- Datenschutzgrenze: Test prüft rekursiv die Schlüsselmenge gegen die Erlaubnisliste von `transcript-v2.schema.json`.

### Weichen (Varianten)

**A – freier Intervall-Timer (Workout ohne Programm, `WorkoutTab.swift:791`)**

| Variante | App-LoC | weitere Dateien | Folgen |
|---|---|---|---|
| A1 weglassen | ~0 | – | freie Einheiten fehlen im Rückblick; kein Deploy |
| A2 Vertrag lockern (`programId` bei workout optional) | ~0 | Schema v2, `server/src/transcripts.ts` (`historyProblem` Z.183 Guard), Spec `claude-rueckblick.md`, Beispiele, Server-Tests | Server-Deploy vor App-Auslieferung Pflicht; öffnet B3a-Vertrag wieder |
| A3 Pseudo-Programm `own.free-hiit` | ~10 | – | Phantom-Programm in `programs`, irreführend für Claude — verworfen |

Empfehlung: A1 in #59; A2 bei Bedarf als eigenes Issue (Vertrag + Deploy).

**B – „längste Serie“ (App kennt keine)**

| Variante | App-LoC | Folgen |
|---|---|---|
| B1 laufender Bestwert ab jetzt in `StreakData` | ~15–20 | ehrlich, startet bei der aktuellen Serie; wächst ab Einführung |
| B2 aus Tagebuch berechnen | ~30–40 | nur 90 Tage, andere Regeln als App-Serie (Joker, Mindestminuten), `current > longest` möglich |
| B3 `longest = current` | ~3 | billig, aber falsche Aussage „Rekord = heute“ |
| B4 einmalig aus gesamter Health-Historie berechnen | ~40+ | echter Rekord, aber asynchron, Health-Abfrage über Jahre; mehr Aufwand |

Empfehlung: B1.

### Open Questions (PO)

1. Weiche A: freie Intervall-Einheiten im Rückblick weglassen (A1) oder Dienst erweitern (A2, eigenes Issue)?
2. Weiche B: „längste Serie“ als Bestwert ab jetzt (B1)?

### Dependencies

Vertrag `Contracts/transcript/transcript-v2.schema.json` + `server/src/transcripts.ts` `historyProblem` (unverändert bei A1). #57 offen, Abgleich selbst steht.

### PO-Entscheidungen (2026-11-29)

- **Weiche A → A1:** freie Intervall-Einheiten vorerst weglassen; Dienst-Erweiterung wäre ein eigenes Ticket (nicht angelegt, nur auf PO-Wunsch).
- **Weiche B → B1:** längste Serie ab jetzt als laufender Bestwert mitzählen (Startwert = aktuelle Serie), in der App nichts Sichtbares.
- „Was Claude sieht“ in den Einstellungen: entfällt (gestrichen in #57, PO 2026-11-26).
