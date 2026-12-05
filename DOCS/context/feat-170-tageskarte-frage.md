# Context: feat-170-tageskarte-frage (Issue #170, Epic #160 G10)

## Request Summary
Die Karte „Heute“ einer Challenge kann statt eines Impulses eine Frage stellen (z. B. „Was hat dich heute ruhig
gemacht?“) mit Notizfeld; die Notiz wird gespeichert und ist im Rückblick sichtbar. Nicht enthalten: Aufgabe (G11),
Ziel (G12).

## Wichtigster Befund
Vieles existiert bereits:
- `ClaudeChallenge.Impulse` hat `question: String?` (`Meditationstimer iOS/Models/ClaudeDelivery.swift:52-55`),
  gespeichert in `ClaudeStoredChallenge` (`ClaudeApply.swift:58-66`, JSON in UserDefaults `claudeChallenges`,
  `ClaudeStore.swift:129-135`).
- `ChallengeCompleteSheet.swift:21-24` zeigt die Frage als Überschrift (`challengeSheetQuestion`) und ein freies
  Notizfeld (`challengeSheetNote`).
- Notiz je Tag: `TrackerLog.note` (`Services/TrackerSchema.swift:77`), geschrieben von `ChallengeEntryWriter.complete`
  (`Services/ChallengeProgress.swift:108-135`), normalisiert (`normalizedNote` 75-80, eine Zeile, ≤ 300 Zeichen).
- Die Karte zeigt nach Abschluss die Notiz des Tages (`ChallengeTodayCard.swift:148-156`, `challengeDoneNote`).

Lücke:
1. Keine Kartenart „Frage“: Stufen-`content.type` kennt nur `impulses` (gelesen) und `goal` (→ `.unsupported`),
   `ClaudeDelivery.swift:238-266`; >1 Stufe → unsupported. Kein Enum für Kartenarten.
2. Die Karte rendert `impulse.question` nicht (`ChallengeTodayCard.swift:131-161`), nur `impulse.text`.
3. Kein Rückblick der Challenge-Notizen in der App (nur Server-`history.challenges[].notes`,
   `openspec/specs/integrations/claude-challenge.md:72-74`).

## Related Files
- `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` (162 Z.) — Karte, Kennungen `challengeImpulseText`,
  `challengeCompleteButton`, `challengeDoneNote` u. a.
- `Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift` — Abschluss-Blatt mit Frage + Notiz
- `Meditationstimer iOS/Models/ClaudeDelivery.swift`, `ClaudeApply.swift`, `ClaudeStore.swift` — Lieferung/Speicherung
- `Services/ChallengeProgress.swift` — Fortschritt, Notiz schreiben
- `Meditationstimer iOS/Tabs/TrackerTab.swift:32-37,44,73-75,119-134` — Verdrahtung, Notizen je Item
- `TrackerHistorySheet.swift` — Verlauf von Tracker-Einträgen (möglicher Ort für Rückblick)
- Server/Vertrag: `server/src/mcp.ts:98`, `server/src/forms.ts:78`, `Contracts/validator/src/challenge.ts:27-32`
  (question optional, 1–120 Zeichen), `Contracts/deliveries/{valid,invalid}/challenge-*.json`

## Existing Patterns
- Codable-Erweiterungen mit Rückfall beim Dekodieren (ADR 0001 Z. 37; vgl. `StepCue` unbekannt → `.rest`).
- Alt-Daten ohne neues Feld bleiben gültig (optionale Felder, vgl. `Preset.display`, `WorkoutPhase.reps`).

## Dependencies / Dependents
- ADR `DOCS/adr/0001-inhaltsmodell-grundformen.md` Z. 28 (Tageskarte: Impuls, Frage mit Notiz, Aufgabe, Ziel), Z. 36
  (kein Schema V3 nötig; Notiz über `TrackerLog.note`).
- Specs: `openspec/specs/integrations/claude-challenge.md`, `claude-gewohnheit-stufenplan.md` (Z. 27-33 Stufentypen),
  `DOCS/specs/features/feature-63-2-challenge-annahme.md`, `feature-63-3-challenge-fortschritt.md`.
- Folge-Issues G11 #171, G12 #172 bauen auf derselben Kartenart-Unterscheidung auf.
- Dienst-Seite (Cloud-Issues G21–G26) liefert später die Kartenart; App muss sie annehmen.

## Tests
- Unit: `ChallengeTodayStateTests`, `ChallengeProgressTests`, `ChallengeProgressWriteTests`,
  `ClaudeChallengeAnnahmeTests`, `ClaudeDeliveryDecodingTests`, `ClaudeApplyTests`, `ClaudeStoreTests`.
- UI: `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift` (u. a. testSheetShowsQuestionAsHeading,
  testCompleteWithNoteShowsDoneAndNote); Einspeisung über Startargument `uitest-claude-apply`.

## Risks
- Abgrenzung offen: Ist „Frage“ eine eigene Kartenart je Stufe/Tag oder reicht ein Impuls, der nur aus Frage besteht?
  (PO-Frage in der Analyse, mit Entwurf vor der Spec.)
- Wo ist der „Rückblick“ in der App? Existiert nicht → neuer sichtbarer Ort, Entwurfspflicht.
- Vertrag App ↔ Dienst: neue Kartenart muss in Validator/Contracts zur App passen; Dienst-Änderung ist Cloud-Arbeit
  (anderer Ort) — Abgrenzung nötig.
- Parallele Sitzung auf dem MacBook arbeitet an #168 (Meditation) — keine Dateiüberschneidung erwartet.

## Analysis

**Type:** Feature (G10, Epic #160)

**Befunde (belegt):**
- Rückblick existiert schon: `CalendarView` (@Query nur `isActive`) → `TrackerDayEntries.group` (filtert nicht nach `showInCalendar`, nimmt Challenge-Tracker mit) → `DayDetailSheet.HabitRow` zeigt „✓“ + `entry.note`. Die Frage steht dort nicht (TrackerLog hat kein Feld dafür).
- `Impulse.question` ist heute die Nachfrage zu einem Impuls (Blatt-Überschrift); als Kennzeichen „Frage-Tag“ ungeeignet (mehrdeutig mit Alt-Lieferungen).
- `readChallenge` prüft Schlüssel streng (`text/moment/question`) → ältere App lehnt eine Lieferung mit neuem Feld ab (sicher, nichts falsch angezeigt).
- Simulator-Bild „heute“ (Impuls-Tag, Tag 4 von 14) aufgenommen: `DOCS/artifacts/feat-170-tageskarte-frage/img/`.

**Varianten Lieferung:**
| Variante | Vertrag | Alt-Daten | Alte App | G11/G12 | App-Dateien/LoC | Risiko |
|---|---|---|---|---|---|---|
| (a) `kind` je Tag (`impulse`/`question`, optional) | +1 Feld | gültig (nil = Impuls) | lehnt ab | gut (task/goal als weitere Werte) | 5 / ~90–130 | gering |
| (b) Impuls mit `question` = Frage-Karte | keine | Bedeutung bricht | zeigt alt | schlecht | 2 / ~30 | hoch |
| (c) Stufen-Inhalt `type: "questions"` | neuer Typ | gültig | lehnt ab | mittel, kein Mischen je Stufe | 5–6 / ~150–200 | mittel |
Empfehlung: (a). Fragetext in `text` (≤300); `question` bei `kind: question` unzulässig; unbekannter `kind` beim Lesen der Lieferung abgelehnt, beim Dekodieren gespeicherter Rahmen Rückfall auf Impuls.

**Entwurf (PO-Entscheidung offen, Issue-Kommentar 2026-12-05):** K1 Knopf „Antworten“ → bestehendes Blatt (empfohlen) vs. K2 Notizfeld auf der Karte; R1 Frage über der Antwort im Kalender-Tagesblatt (empfohlen; Frage aus gespeichertem Rahmen je Tag nachschlagen, ohne Schemaänderung) vs. R2 unverändert.

**Affected Files (App, bei K1+R1):**
- `Meditationstimer iOS/Models/ClaudeDelivery.swift` — MODIFY (`Impulse.Kind`, Leser, Kombinationsprüfung)
- `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` — MODIFY (Kopfzeile „Frage ·“, Haupttext, Knopf „Antworten“)
- `Meditationstimer iOS/Views/DayDetailSheet.swift` + `Services/TrackerDayEntries.swift` — MODIFY (Frage über Notiz, R1)
- `Meditationstimer iOS/Localizable.xcstrings` — MODIFY („Frage · Tag %lld von %lld“, „Antworten“)
- `ChallengeCompleteSheet.swift` — vermutlich unverändert (Überschrift aus Frage-Text bei kind question: ggf. 2 Zeilen)
- Tests: `ClaudeChallengeAnnahmeTests`, `ChallengeTodayStateTests`, `TrackerDayEntries`-Tests, `ChallengeHeuteKarteUITests`

**Vertrag/Dienst (nicht App-Code):** `Contracts/schema/delivery-v1.schema.json`, `Contracts/validator/src/challenge.ts`, Fixtures valid/invalid — eigener Schritt; Dienst (`server/src`, `challenge_create`, `forms`) ist Cloud-Arbeit. Reihenfolge: Vertrag → Dienst → App; App ohne Dienst testbar über `uitest-claude-apply`.

**Scope/Risk:** App ~110–150 LoC in 5 Dateien (innerhalb der Grenze), Risiko gering (optionales Feld, Alt-Daten gültig). Hinweis: ältere App-Versionen nehmen Frage-Challenges nicht an.

**Open Questions:** (1) PO: K1 oder K2, R1 oder R2. (2) Vertragsteil als eigenes Issue im Epic (ein Schritt je Issue) oder Teil dieser Runde — Tech-Lead-Entscheidung in der Spec: eigenes Issue, wenn Contracts + App zusammen die 5 Dateien sprengen.

**PO-Entscheidung 2026-12-05:** K2 (Notizfeld direkt auf der Karte, Knopf „Abschließen“, kein Blatt) + R1 (Frage über der Antwort im Kalender-Tagesblatt). Texte wörtlich im Issue-Kommentar „Entwurf freigegeben“. Folge für den Scope: Speichern direkt aus der Karte (Fokus/Tastatur in der Liste, Schreiben über `ChallengeEntryWriter.complete`, Fehlerfall: Text bleibt im Feld) — App-Schätzung ~170–210 LoC; Vertragsteil (Contracts) als eigenes Issue im Epic prüfen, damit die Dateigrenze hält.
