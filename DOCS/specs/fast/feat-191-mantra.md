---
entity_id: feat-191-mantra
type: feature
created: 2026-12-28
updated: 2026-12-28
status: draft
workflow: feat-191-mantra
issue: 191
epic: 387
---

# Mini-Spec: Satz oder Mantra während der ganzen Meditation, Thema danach (#191)

Von Claude lieferbar: nicht nötig. Den Satz tippt Henning selbst vor der offenen Meditation, das Thema danach ebenso. Claude liest das Thema im Rückblick (Abschrift), liefert aber nichts dafür.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Meditation. **Baustein:** offene Meditation (Einstiegstext #168, Ablauf mit Meditation und Ausklang) und Tagebuch der Sitzungen.
- **Gibt es schon:** Einstiegstext vor dem Start (bis 140 Zeichen, höchstens 3 Zeilen), sichtbar nur in Phase 1, im Ausklang ersetzt durch „AUSKLANG“. Workouts haben eine Rückmeldung mit Notiz (`SessionFeedbackSection`, `SessionDiary.note`), die Claude im Rückblick liest.
- **Echter Unterschied:** Satz bleibt die ganze Meditation stehen und sieht bei jeder Länge gut aus; nach der Meditation lässt sich ein Thema festhalten, das in der Tagesansicht und im Rückblick erscheint. Für Meditationen gibt es heute keinen Ort für ein Thema.

## Entscheidungen (PO-Auswahl 28.12.2026, Issue-Kommentar 8142964521)

1. **Satz Variante A:** über dem Ring, in Phase 1 und Ausklang. Größe nach Länge: bis 20 Zeichen groß (`.title`), bis 80 Zeichen normal (`.title3`), darüber `.body`; höchstens 6 Zeilen, nichts abgeschnitten (Schriftverkleinerung statt „…“). Im Ausklang darunter klein „Ausklang“ (vorhandener Schlüssel `Closing`). Ohne Satz bleibt alles wie heute (Titel „MEDITATION“/„AUSKLANG“). *Verworfen:* B, Phase als Titel und Satz unter dem Ring.
2. **Eingabe:** Feld bleibt am Ort, wächst bis 6 Zeilen, höchstens 300 Zeichen. Hinweis „Satz oder Mantra hinzufügen“ ersetzt „Einstiegstext hinzufügen“.
3. **Thema Variante A:** nach dem Ende der offenen Meditation (Gong oder „Beenden“) erscheint ein kleines Blatt mit freiem Feld, aber nur, wenn eine Tagebuch-Sitzung entstanden ist (mehr als 5 s gelaufen, wie heute). „Speichern“ legt das Thema an die Sitzung, „Überspringen“ oder Wegwischen speichert nichts. Leer gespeichert = nichts. *Verworfen:* B, frühere Themen zum Antippen.
4. **Ablage:** im vorhandenen Feld `SessionDiaryEntry.note` (gleiche Bereinigung wie beim Workout, höchstens 200 Zeichen, einzeilig). Keine neue Datenbank, kein neuer AppStorage-Schlüssel.
5. **Tagesansicht:** unter der Meditation steht das Thema als zweite Zeile, zugeordnet über den Startzeitpunkt (Tagebuch `startedAt` = Health-Start, Abweichung höchstens 2 s).
6. **Rückblick für Claude:** Meditations-Sitzungen in der Abschrift bekommen das optionale Feld `topic` (1 bis 200 Zeichen, gleiches Zeichenmuster wie `feedback.note`), nur bei `kind = meditation`. Schema `transcript-v2.schema.json` und Server (`transcripts.ts`, `history.ts`) nehmen es an und geben es im Verlauf weiter. Der Server wird vor dem nächsten App-Build ausgerollt, sonst lehnt er Abschriften mit `topic` ab.
   *Alternative:* `feedback.note` für Meditationen erlauben; verworfen, weil `feedback` eine Bewertung verlangt und für Workout gedacht ist.
7. Atemübungen und gelieferte Meditationen bleiben unverändert (eigene Sätze je Abschnitt).

Keine ADR kippt.

## Scope

App-Code (rund 120 Zeilen): `Tabs/MeditationTab.swift` (Feld, RunCard, Themenblatt), `Models/IntroText.swift` (300 Zeichen, Größenstufe), `Models/SessionDiary.swift` (Thema an Meditations-Sitzung), `Models/TranscriptBuilder.swift` (`topic`), `Views/DayDetailSheet.swift` (Thema in der Zeile), `Localizable.xcstrings`. Vertrag: `Contracts/transcript/transcript-v2.schema.json` samt Beispiel. Server: `server/src/transcripts.ts`, `server/src/history.ts` mit Tests. Keine neuen Berechtigungen, keine Klänge.

Neue sichtbare Texte (DE / EN): „Satz oder Mantra hinzufügen“ / „Add a phrase or mantra“; „Welches Thema hatte diese Meditation?“ / „What was this meditation about?“; „Ein Wort oder ein Satz (optional)“ / „A word or a sentence (optional)“; „Speichern“ / „Save“; „Überspringen“ / „Skip“. „Ausklang“/„Closing“ besteht schon. Bedienungshilfe-Name des Felds: „Satz oder Mantra“ / „Phrase or mantra“.

## Acceptance Criteria

- **AC-1:** Given das Eingabefeld der offenen Meditation / When es leer ist / Then zeigt es „Satz oder Mantra hinzufügen“ (aus `UITestCatalog`), und ein eingetippter Text von 400 Zeichen wird auf 300 Zeichen gekürzt; das Feld zeigt bis zu 6 Zeilen.
- **AC-2:** Given ein Satz von 300 Zeichen / When die Meditation läuft (Phase 1) und danach der Ausklang (Phase 2) / Then trägt `meditation.runIntro` in beiden Phasen den vollen Satz, ist sichtbar, und der Knopf „Beenden“ bleibt antippbar; im Ausklang steht zusätzlich die Zeile „Ausklang“ (`meditation.runPhase`).
- **AC-3:** Given Sätze mit 2, 50 und 200 Zeichen / When `IntroText.size(for:)` sie einstuft / Then ergibt das groß, normal und klein; Grenzen genau bei 20 und 80 Zeichen.
- **AC-4:** Given eine offene Meditation ohne Satz / When sie läuft / Then zeigt die Karte wie heute den Titel der Phase und kein `meditation.runIntro`.
- **AC-5:** Given eine offene Meditation, die länger als 5 s lief / When sie endet (natürlich oder mit „Beenden“) / Then erscheint das Blatt `meditation.topic.sheet` mit „Welches Thema hatte diese Meditation?“; nach Eingabe „Dankbarkeit“ und „Speichern“ steht in der letzten Tagebuch-Sitzung (`kind=meditation`) `note=Dankbarkeit`.
- **AC-6:** Given das Themenblatt / When „Überspringen“ getippt wird oder leer gespeichert wird / Then schließt es, und die Sitzung hat keine Notiz; Given eine Meditation unter 5 s / When sie mit „Beenden“ endet / Then erscheint kein Blatt.
- **AC-7:** Given eine Meditation mit Thema „Dankbarkeit“ / When die Tagesansicht dieses Tages geöffnet wird / Then steht „Dankbarkeit“ in der Zeile dieser Meditation; Workouts und Meditationen ohne Thema zeigen keine zweite Zeile.
- **AC-8:** Given Tagebuch-Einträge Meditation mit Notiz, Meditation ohne Notiz und Workout mit Bewertung / When `TranscriptBuilder` die Abschrift baut / Then hat nur die erste Meditation `topic`, kein Workout und keine Atemübung trägt `topic`, und die Abschrift besteht die Prüfung gegen `transcript-v2.schema.json`.
- **AC-9:** Given eine Abschrift mit `topic` an einer Meditation / When der Server sie annimmt und den Verlauf liefert / Then steht `topic` in der Sitzung im Verlauf; `topic` an einem Workout oder über 200 Zeichen wird mit Schemafehler abgelehnt (Server-Tests).
- **AC-10 (nachgelagert):** Given der neue Server-Stand / When er im Betrieb ausgerollt ist / Then antwortet `GET /health` und eine Abschrift mit `topic` wird angenommen (Beleg per `workflow.py nachweis`).

## Was darf sich nicht ändern

- Atemübungen, gelieferte Meditationen und Workout-Rückmeldung verhalten sich wie bisher.
- Ablauf, Gongs, Intervallglocken, Health-Eintrag und Live Activity der offenen Meditation.
- Abschriften ohne `topic` bleiben gültig (bestehende Beispiele grün).

## Test Plan

1. **Unit (zuerst rot):** `IntroText` (300, Größenstufe, AC-1, AC-3), `SessionDiary` Thema an Meditation (AC-5, AC-6), `TranscriptBuilder` + Schema (AC-8).
2. **UI im Simulator (`Scripts/run-uitests.sh Klasse/`):** neue Klasse `MantraThemaUITests` für AC-1, AC-2, AC-4 bis AC-7; Text über `UITestCatalog`, Tagebuch über `SessionDiary`-Prüfzeile.
3. **Server:** `npm test` in `server/` (AC-9); Vertrag `Contracts/validator` (AC-8).
4. **Durchlauf:** App im Simulator starten, kurzen und langen Satz, Ende, Thema speichern, Tagesansicht ansehen (Bilder hell ins Issue).

## Definition of Done

- [ ] Alle Tests oben grün, je Lauf mindestens ein ausgeführter Test
- [ ] Durchlauf im Simulator belegt
- [ ] Server ausgerollt (AC-10), danach erst App-Build
- [ ] Vertragsdoku und `Meditationstimer iOS/CLAUDE.md` nennen `topic`
