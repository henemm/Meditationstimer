# Context: feat-173-checkin (#173, G13 in Epic #160)

## Request Summary

Neue Erfassung „Check-in“: eigene Frage (z. B. „Wie erholt bist du aufgewacht?“), täglich Antwort auf einer Skala 1–5
plus Notiz, sichtbar im Kalender/Tagesblatt. Nicht enthalten: Umstellung von Stimmung/Dankbarkeit (G14).

PO-Präzisierung 2026-12-05 (Issue-Kommentar; ADR-Text kommt mit PR #208 der #171-Sitzung, noch nicht auf main):
„Der Check-in ist die Tageskarte ohne Plan, täglich wiederkehrend, mit Antwortart Skala 1–5. Das Notizfeld der
Frage-Karte (#170) wird wiederverwendet, kein zweites gebaut.“ ADR 0001: kein Tracker-Schema V3; Check-in über
`.levels` plus Notiz. Neue Wünsche = neue Antwortart, nie neue Kartenart; Feld `kind` aus #170 ist die Lieferangabe
der Antwortart.

## Related Files

| Datei | Rolle |
|---|---|
| `Services/TrackerModels.swift` | `TrackingMode` L24 (counter, yesNo, awareness, avoidance, levels); `Tracker` L200 (`levelsData`, `challengeItemId` L244); `TrackerLevel` L42 (id, key, icon, labelKey, streakEffect), `moodLevels` L168; `TrackerLog` L445 (`value`, `note`); `TrackerPreset.all` ~L486 |
| `Services/TrackerSchema.swift` | V1 eingefroren, V2 live, kein V3 nötig |
| `Services/ChallengeProgress.swift` | `ChallengeTrackerFilter.visible` L83; `ChallengeEntryWriter.complete` L92–135 (Notiz normalisiert, 1 Zeile, ≤300, ein Log je Tag) |
| `Services/TrackerManager.swift` | `logEntry(value:note:)` L56 |
| `Services/TrackerDayEntries.swift` | Zeilen fürs Tagesblatt; Stufen-Anzeige „Icon Label“, Notiz = Label wird versteckt; `question(challengeItemId:day:frames:calendar:)` |
| `Meditationstimer iOS/Tracker/TrackerEditorSheet.swift` | Editor, `levelsSection` L279, 2–5 Stufen |
| `Meditationstimer iOS/Tracker/TrackerRow.swift` | `levelBasedLayout` L82, Stufen-Knöpfe |
| `Meditationstimer iOS/Tracker/LevelSelectionView.swift` | schreibt Notiz automatisch = „Icon Label“ (L212); keine freie Notiz |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | #170 Frage-Karte: Inline-Notizfeld `challengeInlineNote`, `challengeCompleteButton`, `challengeQuestionText` |
| `Meditationstimer iOS/Views/DayDetailSheet.swift` | Tagesblatt, `HabitRow(row:, question:)`, Frage über Notiz |
| `Meditationstimer iOS/CalendarView.swift` | L115 `TrackerDayEntries.group` → Tagesblatt |
| `Models/ClaudeDelivery.swift` | `ClaudeTracker` L40 (levels), `ClaudeChallenge.Impulse.Kind {impulse, question}` L55 mit Fallback L67 |
| `Models/ClaudeApply.swift` | `applyTracker` L306, `applyChallenge` L321 |

## Existing Patterns

- Stufen-Gewohnheit (`.levels`): Wert = `level.id`, Notiz automatisch „Icon Label“.
- Frage-Karte (#170): gehört zu einer Challenge (begrenzte Tage), Notiz im versteckten Challenge-Tracker (`.yesNo`),
  Fragetext nicht im Eintrag, sondern zur Anzeigezeit aus dem Challenge-Rahmen gelesen.
- Stimmung-Vorlage nutzt bereits `.levels` mit 5 Stufen (`moodLevels`).

## Dependencies / Dependents

- Tagesblatt und Kalender lesen beide Notizpfade (`TrackerDayEntries.entry(for:)`); ein Check-in berührt beide.
- Claude-Lieferweg `tracker_create` (Dienst nicht in diesem Repo) soll laut ADR später um Check-in erweitert werden —
  gehört zu Gruppe F/Lieferformat, nicht zwingend zu #173.

## Existing Specs

- `DOCS/specs/features/feature-170-tageskarte-frage.md`, `openspec/specs/integrations/claude-challenge.md` §4b
- `openspec/specs/features/trackers.md`, `generic-tracker-system.md`, `calendar-view.md`
- `DOCS/specs/features/feature-65-gewohnheiten-von-claude.md`

## Tests

- Unit: TrackerDayEntriesTests, ChallengeProgressWriteTests, ChallengeTrackerFilterTests, ClaudeTrackerAnnahmeTests,
  ClaudeChallengeAnnahmeTests, TrackerModelTests, TrackerSchemaMigrationTests
- UI: ChallengeHeuteKarteUITests (Frage-Tag), DayDetailHabitsUITests, ClaudeGewohnheitUITests; kein eigener UI-Test für
  Stufen-Eintrag gefunden

## Risks / offene Punkte für die Analyse

1. **Wo der Check-in lebt:** Tracker mit `.levels` (ADR) vs. Tageskarte ohne Plan (PO-Präzisierung). Beides vereinbar,
   wenn ein `.levels`-Tracker mit 5 Stufen eine Frage trägt — aber wo wird die Frage gespeichert, ohne Schema V3?
   (Möglichkeiten: Tracker-Name als Frage; Frage in `levelsData`-JSON; UserDefaults-Codable.)
2. **Notiz:** Stufen-Weg schreibt heute die Notiz automatisch; Check-in braucht freie Notiz → Wiederverwendung des
   #170-Notizfelds (Inline auf der Karte).
3. **Darstellung:** Karte „heute“ wie #170 (Frage, Skala 1–5, Notiz) — Entwurf nötig (UI-Regel: Entwurf vor Spec).
4. **Anlegen:** durch Henning im Editor (neue Vorlage/Art „Check-in“) und/oder durch Claude — Umfang klären.
5. Scoping: ≤5 Dateien, ≤250 Zeilen App-Code.

## Analysis

**Type:** Feature (G13, Epic #160)

**Technical Approach (Empfehlung, Variante A):**
- Check-in = `.levels`-Tracker mit fester Konstante `TrackerLevel.checkInLevels` (ids 1–5, keys `checkin1`…`checkin5`,
  Icon/Label "1"…"5", alle `.success`). Erkennung `Tracker.isCheckIn` über Key-Präfix `checkin` (kein Schema V3).
- Frage = `tracker.name` (kein zusätzliches Feld; levelsData-JSON/UserDefaults verworfen: zweiter Datenpfad ohne Nutzen).
- Neues Preset „Check-in“ in `TrackerPreset.all` (healthKitType nil, keine Flamme/Serie).
- `TrackerRow`: eigener `checkInLayout` (Frage als Überschrift, Knöpfe 1–5, Notizfeld + „Abschließen“); Notizfeld aus
  `ChallengeTodayCard` (#170) als kleine gemeinsame View herausziehen, beide nutzen sie (PO: kein zweites Notizfeld).
  Notiz normalisiert wie `ChallengeEntryWriter` (1 Zeile, ≤300). Datumsknopf und Streak-Badge für Check-ins aus.
- Ein Eintrag je Tag: letzter Log des Tages gilt bereits im Tagesblatt (`logs.max`) und Status (`todayLogs.last`);
  Neu-Antwort ersetzt sichtbar die alte. Ob alte Logs gelöscht werden: in der Spec festlegen (Empfehlung: ersetzen).
- `TrackerDayEntries.displayValue`: Check-in → „n von 5“ statt „Icon Label“.
- `TrackerTab.calculateListHeight` (L145, fix 200 pt je Level-Tracker, Liste `scrollDisabled`): Zweig für Check-in (~260 pt).
- `TrackerEditorSheet`: Stufen-Editor für Check-ins ausblenden (sonst `saveLevelsToTracker` L539–551 schreibt ids 0-basiert
  neu und zerstört Check-in + Altlogs), Namensfeld-Label „Frage“.
- `Text(verbatim:)` für die Frage (Freitext, kein Lokalisierungsschlüssel).

**Affected Files:**
| Datei | Change | LoC ca. |
|---|---|---|
| Services/TrackerModels.swift | MODIFY (Konstante, isCheckIn, Preset) | +25 |
| Meditationstimer iOS/Tracker/TrackerRow.swift | MODIFY (checkInLayout, Weiche) | +65 |
| Meditationstimer iOS/Tracker/ChallengeTodayCard.swift | MODIFY (gemeinsames Notizfeld) | +10 |
| Services/TrackerDayEntries.swift | MODIFY („n von 5“) | +8 |
| Meditationstimer iOS/Tabs/TrackerTab.swift | MODIFY (Höhe) | +4 |
| Meditationstimer iOS/Tracker/TrackerEditorSheet.swift | MODIFY (Schutz, Label) | +6 |
| Localizable.xcstrings | MODIFY („Check-in“, „Frage“, „%lld von 5“) | Daten |

**Scope/Risk:** ~120 LoC App-Code, 6 Swift-Dateien (+ Strings) → 1 über Dateilimit; Grund: Notizfeld-Wiederverwendung
(PO-Vorgabe). Risiko mittel-niedrig: berührt Tracker-Liste und Tagesblatt, keine Datenbankänderung, HealthKit/Widget/
Kalenderring aus (saveToHealthKit/showInWidget/showInCalendar false).

**Varianten:**
| Variante | Dateien | LoC | Urteil |
|---|---|---|---|
| A: Karte in der Tracker-Liste (empfohlen) | 6 | ~120 | gering riskant |
| B: Karte oben bei „Heute dran“, aus Liste gefiltert | 6–7 | ~190 | ChallengeTodayItem/Section + Filter erweitern, Bearbeiten/Sortieren neu |
| C: A ohne gemeinsames Notizfeld | 5 | ~110 | verletzt PO-Vorgabe |

**Dependencies:** Tagesblatt (`DayDetailSheet.HabitRow`) zeigt Name + Notiz bereits; keine Änderung dort nötig.
Claude-Lieferweg (`tracker_create`) bleibt draußen (Gruppe F).

**Entwurf:** `DOCS/artifacts/feat-173-checkin/index.html` (https://claude.ai/artifact/2UEsF3QHPyi2WiZ5cYJrEE), A/B, hell/dunkel.

**Open Questions (PO):** Entwurf A oder B freigeben (inkl. neue Texte). Danach /30-write-spec.

## PO-Entscheidung 2026-12-05

Henning: „Für mich ist die einzige relevante Frage: was ist generisch, so dass es auf möglichst viele unterschiedliche
Fälle trifft. […] ein System zu schaffen, was offen für zukünftige Ideen ist.“ Sechs Dateien: freigegeben.

**Entscheidung (Tech Lead, nach diesem Kriterium): Variante B, verallgemeinert.** Begründung: ADR 0001 (Präzisierung
2026-12-05) sagt „Check-in ist dieselbe Tageskarte ohne Plan … nie neue Kartenart“. Variante A baut eine zweite Karte in
`TrackerRow` (Sonderfall). B macht die Tageskarte selbst generisch:
- **Eine Tageskarte** (`ChallengeTodayCard`) mit **Antwortart** `none` (Impuls) / `note` (Frage, #170) / `scale` (1–5 +
  Notiz). Weitere Antwortarten (z. B. Emoji-Skala für Stimmung, G14) kommen als neuer Fall dazu, keine neue Karte.
- **Zwei Quellen** füttern sie: Challenge-Tag (Plan, bestehend) und Check-in-Tracker (täglich, ohne Plan, neu).
  Schreiben je Quelle: Challenge → `ChallengeEntryWriter`, Check-in → `TrackerManager.logEntry(value:note:)`.
- Check-in-Tracker erscheinen im Bereich „Heute dran“ und nicht mehr in der Tracker-Liste (nur Filter der Liste in
  `TrackerTab`, nicht `ChallengeTrackerFilter.visible`, damit Kalender/Tagesblatt sie weiter zeigen). Bearbeiten über
  „•••“ auf der Karte → `TrackerEditorSheet` (Stufen-Editor für Check-ins gesperrt, Label „Frage“).
- Datenmodell unverändert wie oben (checkInLevels, isCheckIn, Frage = name, kein Schema V3), Tagesblatt „n von 5“.
- Geschätzt ~190 LoC, 6 Dateien (TrackerModels, ChallengeTodayCard, TrackerTab, TrackerDayEntries, TrackerEditorSheet,
  ggf. TrackerManager/Strings). Spec legt Schnitt fest; über 250 Zeilen → in Runden schneiden.
