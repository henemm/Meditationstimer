# Context: feat-213-karte-quelle (#213, S8/11 Epic #160, Karten-Spur)

## Request Summary
Eine Karte unter „Heute“ füllt sich selbst aus Minuten Meditation, Minuten Workout oder dem Stand eines Trackers.
Geliefert wird das als Challenge mit Ziel-Stufe (`content.type = goal`). Der Dienst nimmt Ziel-Stufen schon an; die App
lehnt jede Challenge mit einer Ziel-Stufe als `KIND_NOT_SUPPORTED` ab. Nach S8 nimmt die App sie an, die Karte zeigt
„füllt sich von selbst“ ohne Eintragen-Knopf, und der Tag gilt als erfüllt, sobald die Quelle das Ziel erreicht.
AC-1…AC-9 im Issue sind bindend.

## Bereich / Baustein (Ziel vor Ticket)
Bereich Gewohnheiten, Baustein „Antwort: füllt sich selbst“ (Vertrag Zeile 93 `auto`) über den heute lieferbaren Weg
„Verlauf: Ziel-Stufe“ (Zeile 96, `challenge_create` mit `goal`). Einzige Brücke zwischen den Bereichen.

## Related Files
| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:381-406` | `readChallenge`: jede `goal`-Stufe → `.unsupported`; liest nur Impuls-Stufen |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:67-89` | `ClaudeChallenge` (days, impulses flach, `stageDays`) |
| `Meditationstimer iOS/Models/ClaudeApply.swift:71-80, 352-365` | `ClaudeStoredChallenge` (Codable, Ablage `claudeChallenges`) + `applyChallenge`; Tracker-Prüfung `TARGET_UNKNOWN` als Muster bei :302 |
| `Services/ChallengeProgress.swift` | `compute(…entryDays:…)` → Tagesstatus done/skipped/open aus Eintragstagen |
| `Services/ChallengeStages.swift` | Stufe/Tag in Stufe (S7) |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:32-100` | `ChallengeTodayState.items` (Zustand) + Ansicht; Antwortarten `none/note/scale` |
| `Services/HealthKitManager.swift:144, 176, 484-680` | Meditation = HK-Achtsamkeit, Workout = HKWorkout; `fetchDailyMinutes*` → `[Tag: (mindfulness, workout)]`, Kalendertag ohne cutoffHour |
| `Services/TrackerModels.swift:96, ~330, 778-787` | `DayAssignment`, `effectiveSuccessCondition`, privates `evaluateDayOutcome` (Erfüllt je Tag) |
| `Services/TrackerDayEntries.swift` | Tagesgruppen je Tracker (Tagesblatt) |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift:60-144` | Startargumente `uitest-*`; keines legt eine Sitzung an |
| `Meditationstimer iOS/Models/TranscriptBuilder.swift` | Abschrift: kein `progress`/`goals` für Challenges (Dienst kennt `progress.goals` optional) |
| `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift:184-200, 247-250, 343-370` | Ausgangstests „Ziel-Stufen weiter KIND_NOT_SUPPORTED“ – werden in S8 umgestellt |
| `LeanHealthTimerTests/ChallengeTodayStateTests.swift`, `ChallengeProgressTests.swift` | Unit-Muster Zustand/Fortschritt |
| `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift`, `HabitStripUITests`, `ChallengeBeendenUITests` | UI-Muster Lieferung per `uitest-claude-apply`, Karte `challengeCard_<id>`, Beenden |
| `Contracts/validator/src/challenge.ts:55-100`, `server/src/mcp.ts:105,177`, `server/src/write-tools.ts:133,189` | Dienst prüft Ziel (Minuten 1-180, Tracker bekannt → `TARGET_UNKNOWN`) |
| `server/test/vertrag.test.ts:301`, `server/test/mcp-challenge.test.ts` | Muster: valid/-Dateien durch `validateDelivery`; Werkzeug-Test mit eigenen Eingaben |
| `Contracts/deliveries/valid/challenge-meditation-einueben.json` | Bestehende S7-Datei gleichen Titels (Impulse, 3 Stufen) – Lieferprobe braucht eigene Datei |
| `DOCS/vertrag/lieferformat.md:93,96,101` | Zeilen zu `auto`/Ziel-Stufen; S4 #211 ändert die Datei parallel |

## Existing Patterns
- Stufen flach abgebildet (S7): `days` = Summe, `impulses` aneinandergehängt, `stageDays` optional. Ziel-Stufen
  brauchen zusätzlich je Stufe ein optionales Ziel (Codable optional, Altdaten ohne Feld = Impulse).
- Fortschritt arbeitet mit „Eintragstagen“; für Ziel-Stufen kommen die erfüllten Tage aus der Quelle statt aus Einträgen.
- Minuten je Tag liefert HealthKit asynchron; Tracker-Erfüllung steckt privat in `evaluateDayOutcome`.

## Dependencies / Dependents
- Upstream: S7 #175 (Stufen, ausgeliefert PR #225), S6 #173 (Karte), S3 #210 (Beenden).
- Parallel: S4 #211 schreibt am Vertrag → vor Auslieferung Hauptstand einarbeiten.

## Risiken
- UI-Tests: keine Möglichkeit, eine gespeicherte Sitzung ohne echten Timer herzustellen; HealthKit-Rechte im Simulator.
- Umfang ≤ 250 Zeilen App-Code: Annahme + Modell + Quelle + Anzeige + Testeinspeisung.
- Doppelter Titel „Meditation einüben“ in valid/ (S7-Impulse vs. S8-Ziel).
- Tracker-Quelle mit cutoffHour vs. Kalendertag der Challenge.

## Übergabe-Notizen (Ende Phase 1)
- PO-Auftrag: bis zur Auslieferung ohne Halt zwischen den Phasen; vor Auslieferung Hauptstand einarbeiten (S4 #211).
- herdr-Bereich w0 (Vorgänger #175) ist geschlossen.
- Offen für die Analyse: Summe der Minuten je Tag oder Einzelsitzung; Ziel „Bewegung am Tag“; Erfüllt-Regel der
  Tracker-Quelle (`evaluateDayOutcome` ist privat); UI-Test-Einspeisung einer Sitzung (kein `uitest-`-Argument,
  HealthKit im Simulator); eigener Dateiname für die Lieferprobe; Abschrift ohne `progress.goals` (im Dienst optional).

## Analysis

### Befunde (Phase 2, 2026-12-06)
- **Erfüllt-Regel steht schon im Dienst:** `server/src/forms.ts:80`: „Ein Tag gilt als erreicht, wenn die Minuten erreicht
  sind bzw. der Tag beim Tracker nach dessen Regeln gelungen ist.“ → Minuten = Summe des Kalendertags (AC-2), Tracker =
  dessen eigene Tagesregel (`evaluateDayOutcome` → `.success`). Offene Frage 1 und 3 des Issues damit beantwortet.
- **Zielminuten „Bewegung am Tag“** sind Inhalt der Lieferung (Claude wählt), keine App-Regel; Beispieldatei: 20 Minuten.
- **Annahme:** einziger Sperrpunkt `ClaudeDelivery.readChallenge` (goal → `.unsupported`). Dienst prüft Ziel schon
  (1–180 Min., Tracker bekannt); App muss nur lesen + Tracker-Kennung auflösen (builtin.noalc / own.<uuid> / claude.<id>).
- **Anzeige:** einziger Produktionsweg `TrackerTab.challengeItems` → `ChallengeTodayState.items` → `ChallengeProgress.compute`;
  erfüllte Tage heute nur aus Logs versteckter Challenge-Tracker. HabitStrip filtert Challenges aus (unberührt), Kalender
  liest Challenge-Tracker-Logs (unberührt, Querregel).
- **Minuten:** `HealthKitManager.fetchDailyMinutesFiltered(from:to:)` (nur app-eigene Sitzungen, Summe je Kalendertag) –
  gleiche Quelle wie Kalender-Ringe und Streaks. Async → in `TrackerTab` als `@State` laden.
- **Testhaken:** kein HealthKit-Haken in der App, `HealthKitManager` ohne Protokoll. Schreibfunktionen vorhanden
  (`logMindfulness`, `logWorkout`).
- **Vorgängerin** w12:p1 war beim Start dieser Sitzung schon geschlossen.

### Ziel vor Ticket
Bereich Gewohnheiten, Baustein „Antwort: füllt sich selbst“. Vorhanden: Streaks und Kalender-Ringe zeigen Minuten,
aber global und passiv, ohne Ziel, Stufe oder Karte. Echter Unterschied: Brücke Karte „Heute“ + Ziel + Quelle
(Minuten Meditation/Workout oder Tracker). Kein „abgedeckt“. Rechenarbeit (Minuten je Tag) existiert, S8 ist Verdrahtung.
Von Claude lieferbar: ja (Dienst nimmt Ziel-Stufen schon an, App bisher nicht).

### Varianten (Plan/Sonnet, Zahlen geschätzt)
| | Variante | App-LoC | Risiko |
|---|---|---|---|
| A | a1 `stageGoals` je Stufe | ~45 | Index Tag→Impuls braucht Abbildung |
| A | **a2 je Tag ein Eintrag, `Impulse.kind .goal` + Ziel** | ~35 | Altdaten-Dekodierung prüfen |
| A | a3 eigene Stufenliste | ~90 | zweites Modell neben S7 |
| B | **reine Funktion erfüllte Tage + `compute(sourceDays:)` + async Laden in TrackerTab** | ~70 | Neuladen nach Sitzung |
| C | **c1 DEBUG-Start legt echte HealthKit-Sitzung an, echter Lesepfad** | ~20 | Test muss Health erlauben |
| C | c2 Minuten vortäuschen | ~10 | prüft nur halben Weg (Lehre #136) |
| C | c3 echter Timerlauf | 0 | 10 Min. Laufzeit |

### Empfehlung
a2 + gefilterte Tagessummen (nur App-Sitzungen, wie Kalender/Streaks) + `sourceDays` in `compute` (Default leer → Bestand
unverändert) + Tracker-Quelle über dessen eigene Tagesregel (`evaluateDayOutcome` intern freigeben, Tag per
`DayAssignment`) + c1 mit Erlauben-Pfad im Test-Helper; c2 nur offen gemeldeter Rückfall. Karte an Ziel-Tagen:
Punkte, „füllt sich von selbst“, kein „Abschließen“; erfüllt → „Erledigt“. Neuladen bei Rückkehr in den Vordergrund
und beim Öffnen des Reiters.

### Umfang
~150–190 Zeilen App-Code, aber 7 Dateien (ClaudeDelivery, ChallengeProgress inkl. Quelle, ChallengeTodayCard,
TrackerTab, TrackerModels, App-Startargument, ggf. ClaudeApply). Grenze 4–5 Dateien wird gerissen → PO-Frage;
Alternative: Schnitt (S8a Meditation/Workout, S8b Tracker-Quelle AC-4), widerspricht aber Issue-Zuschnitt.

### Risiken
cutoffHour (Tracker) vs. Kalendertag (Challenge); Neuladen nach Sitzung; Altdaten; drei bisher abgelehnte Beispieldateien
werden angenommen (Annahmetests umstellen); doppelter Titel → neue Datei `challenge-goal-meditation-einueben.json`;
S4 #211 ändert parallel den Vertrag.

### Entwurf (Pflicht vor Spec)
Karte zeigt an Ziel-Tagen neuen Text und keinen Knopf → Vorschau „Heute“ vs. Entwurf + Alternative (mit Fortschritt
„6 von 10 Min.“) unter `DOCS/artifacts/feat-213-karte-quelle/`, Freigabe durch PO vor `/30-write-spec`.

### PO-Entscheidung (2026-12-06)
- Entwurf **E1** freigegeben: Ziel-Zeile statt Impuls, darunter „füllt sich von selbst“ (EN „fills in by itself“), kein Knopf, kein
  Zwischenstand; erreicht → Tagespunkt grün + „Erledigt“. Ziel-Zeilen: „10 Minuten Meditation“, „20 Minuten Workout“,
  „<Tracker>: Tag gelungen“. E2 (Balken „6 von 10 Min.“) verworfen. Seite: `DOCS/artifacts/feat-213-karte-quelle/index.html`.
- Umfang: **ein Schritt**, 7 Dateien bei ~190 Zeilen App-Code akzeptiert; kein Schnitt S8a/S8b.
- Hinweis: main enthält seit 2026-12-06 #211 (Meditation S4, PR #226), das den Vertrag ändert; Spec gegen den neuen Stand schreiben.
