# Context: feat-171-tageskarte-aufgabe (Issue #171, Epic #160 G11)

## Request Summary
Die Karte „Heute“ einer Challenge kann an einem Tag statt eines Impulses eine **Aufgabe** zeigen, z. B. „Handy um
21 Uhr weglegen“, die Henning abhakt. Nicht enthalten: Ziel mit Fortschritt (G12 #172), Vertrag/Dienst (G23 #183),
volle Annahme mehrstufiger Lieferungen (G25 #185).

## Abhängigkeit #170 (G10, Frage mit Notiz)
- #170 ist fertig entwickelt (Workflow phase8_complete), PR 205 offen, CI lief am 2026-12-05 ab 10:04 MEZ; noch nicht
  auf main. #171 baut direkt darauf auf: `ClaudeChallenge.Impulse.Kind` (`impulse`, `question`), erweiterbar angelegt.
- Arbeitszweig dieses Workflows startet von main; vor jeder Code-Phase muss #170 auf main sein und eingemischt werden.

## Befunde im Stand von #170 (origin/feat/170-tageskarte-frage)
- `Meditationstimer iOS/Models/ClaudeDelivery.swift`: `Impulse.Kind { impulse, question }`, Dekodieren mit Rückfall
  auf `.impulse`, Leser `readChallenge` lehnt unbekannte `kind` ab, `question` nur bei `impulse` zulässig, Text bei
  Nicht-Impuls 1–300 Zeichen.
- `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift`: Kopfzeile „Frage · Tag N von M“, Text-Kennung
  `challengeQuestionText`, Frage-Tag schreibt direkt aus der Karte über `ChallengeEntryWriter.complete`
  (`submitInline`, `.sensoryFeedback(.success)`), Erledigt-Zustand `challengeDoneState` (grünes Häkchen „Erledigt“).
- `Services/TrackerDayEntries.swift` `question(challengeItemId:day:frames:calendar:)` + `DayDetailSheet.HabitRow`
  (`dayDetail.habitQuestion.<id>`): Kalender-Tagesblatt zeigt die Frage über der Antwort.
- Keine Rücknahme eines erledigten Tages vorhanden (weder Impuls noch Frage); `ChallengeCompleteSheet` kennt nur
  Abbrechen/Abschließen.

## Entwurf aus dem Formenkatalog (#159, Abschnitt B)
https://claude.ai/artifact/XA4djEpqDJ6SKCnNZ3NmDB: Karte „Aufgabe“ mit Text „Handy um 21 Uhr weglegen“ und einem
runden Kreis rechts zum Abhaken. Freigegeben als Richtung im Epic, Details (Kopfzeile, Notiz, Rückblick) offen.

## Related Files
- `Meditationstimer iOS/Models/ClaudeDelivery.swift` — `Kind` um `task` erweitern, Prüfung „Text 1–300“ gilt mit
- `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` — Kopfzeile „Aufgabe · Tag N von M“, Abhak-Knopf
- `Services/TrackerDayEntries.swift`, `Meditationstimer iOS/Views/DayDetailSheet.swift` — Rückblick im Kalender
- `Meditationstimer iOS/Localizable.xcstrings` — neue Texte DE/EN
- `Services/ChallengeProgress.swift` — `ChallengeEntryWriter.complete` (unverändert genutzt)
- Specs: `DOCS/specs/features/feature-170-tageskarte-frage.md` (Vorbild), `openspec/specs/integrations/claude-challenge.md`,
  ADR `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Tageskarte: Impuls, Frage, Aufgabe, Ziel)

## Existing Patterns
- Neue Tagesart = neuer `Kind`-Wert; gespeicherte unbekannte Werte → Impuls, gelieferte unbekannte → Ablehnung.
- Direktes Schreiben aus der Karte (Muster `submitInline` aus #170), Feld/Zustand nur bei Erfolg ändern.
- Rückblick über gespeicherten Rahmen je Tag nachschlagen, keine Schemaänderung (ADR 0001 Z. 36).

## Tests (Vorbild)
- Unit: `ClaudeChallengeAnnahmeTests`, `ClaudeDeliveryDecodingTests`, `ChallengeProgressWriteTests`, `TrackerDayEntriesTests`.
- UI: `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift`, Einspeisung `uitest-claude-apply` mit `kind: "task"`.

## Risks
- #170 noch nicht auf main → Code-Phasen erst nach dessen Merge (sonst Konflikte in denselben vier Dateien).
- Dienst liefert noch kein `kind` (G23 #183): Henning sieht Aufgaben-Tage erst, wenn Vertrag/Dienst nachziehen.
- Sichtbare Änderung → Entwurf vor der Spec (Heute vs. Entwurf vs. Alternative, hell/dunkel) ist Pflicht.
- Abhaken ohne Rücknahme: ein Fehltipp bleibt stehen (wie heute bei Impuls/Frage). PO-Frage.

## Analysis

**Type:** Feature (G11, Epic #160)

**Ansatz:** `Impulse.Kind` um `task` ergänzen (Lieferungsprüfung aus #170 greift ohne Änderung: `question` bei Nicht-Impuls
unzulässig, Text 1–300). Karte: Kopfzeile „Aufgabe · Tag N von M“, Text normal gesetzt (Kennung `challengeTaskText`),
runder Kreis rechts (`challengeTaskCheck`, VoiceOver „Abhaken“) → `ChallengeEntryWriter.complete(note: nil)` wie
`submitInline`, `.sensoryFeedback(.success)`; danach bestehender Zustand „Erledigt“. Kalender: `TrackerDayEntries.question`
auf alle Nicht-Impuls-Tage lockern (bzw. umbenennen `dayText`), Tagesblatt zeigt Aufgabentext unter dem Haken.

**Varianten (Plan/Sonnet):**
| Variante | Tipps | App-Dateien | App-LoC | Fehltipp | Bemerkung |
|---|---|---|---|---|---|
| A1/V1 Kreis direkt, ohne Notiz | 1 | 5 | 30–40 | sofort geschrieben, keine Rücknahme | wie Formenkatalog B |
| A2/V2 wie Impuls: „Abschließen“ → Blatt, Notiz freiwillig | 2 | 5 | 15–20 | Abbrechen möglich | bestehendes Blatt |
| V3 Kreis + Notizfeld wie Frage-Tag | 1 | 5 | 45–55 | mittel | doppelt zum Frage-Tag |
Empfehlung: A1 + R1.

**Affected Files:** ClaudeDelivery.swift, ChallengeTodayCard.swift, Services/TrackerDayEntries.swift, DayDetailSheet.swift,
Localizable.xcstrings (alle MODIFY, 5 Dateien, Grenze erreicht); ChallengeProgress.swift unverändert. Tests:
ClaudeChallengeAnnahmeTests, ClaudeDeliveryDecodingTests, TrackerDayEntriesTests, ChallengeHeuteKarteUITests.

**Scope/Risk:** gering; Alt-Daten bleiben gültig, ältere App lehnt `task`-Lieferungen ab. Dienst liefert `kind` erst mit G23 #183.

**Reihenfolge:** #170 (PR 205) muss vor TDD-RED auf main sein und eingemischt werden.

**Entwurf:** `DOCS/artifacts/feat-171-tageskarte-aufgabe/index.html` (A1/A2, R1/R2, hell/dunkel). PO-Entscheidung offen.

**Open Questions (PO):** A1 oder A2; R1 oder R2. Rücknahme eines Fehltipps bleibt wie bei Impuls/Frage aus (nicht Teil von #171).
