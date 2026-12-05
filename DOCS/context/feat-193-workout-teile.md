# Context: feat-193-workout-teile (#193, S1 von Epic #160)

## Request Summary
Claude liefert per `program_create` ein Workout mit Teilen (`parts`: je `name`, `rounds`, `steps`); Schritte enden nach
Zeit (`workSeconds`) oder nach Wiederholungen (`reps`, Ende mit „Fertig“), optional `bothSides`. Die App liest, speichert
und spielt es ohne Zutun ab und zeigt „<Teil> · Runde x / y“. Die App meldet `X-Delivery-Formats: 1,2`; der Dienst gibt
Lieferungen mit Teilen nur an Apps, die `2` melden. Vertrag (`DOCS/vertrag/lieferformat.md`, `felder.json`, Beispiele)
wird im selben Änderungssatz geschärft. Lieferprobe „Kraft zu Hause“ ist der erste rote Test.

## Ziel vor Ticket (CLAUDE.md, PO 05.12.2026)
- Bereich: Workout. Baustein: Teil mit Rundenzahl; Schrittende Zeit/Wiederholungen; Seitenwechsel.
- Kann die App schon: Wiederholungen (G5 #165) und Seiten (G6 #166) im Speicher-/Abspielmodell und im Editor;
  Rundenzahl am ganzen Programm; Claude-Lieferung von Programmen mit Zeit-Schritten.
- Echter Unterschied: (a) Teile mit eigener Rundenzahl gibt es nirgends; (b) `reps`/`bothSides` sind nicht lieferbar
  (Validator `FIELD_UNKNOWN`, App-Leser ignoriert sie bzw. verlangt `workSeconds`); (c) Fassung 2 nicht wirksam
  (App sendet keinen Header, Dienst schreibt immer `/1`).

## Related Files (App, Pfad `Meditationstimer iOS/`)
| Datei | Rolle |
|---|---|
| `Models/ClaudeDelivery.swift` | Handgeschriebener Leser; `ClaudeProgramStep` (l.18) nur exerciseId/workSeconds/restSeconds/hint; `ClaudeProgram` (l.22) rounds+steps Pflicht (`case "program"` ~l.155) |
| `Models/ClaudeApply.swift` | `applyProgram` (l.164-188) → `WorkoutPhase(...)`, `WorkoutSet(..., repetitions: p.rounds)`; setzt reps/bothSides nie |
| `Tabs/WorkoutProgramsView.swift` | `WorkoutSet` (l.177, synth. Codable, UserDefaults-JSON `workoutProgramSets`), `WorkoutPhase` (l.221, `reps`, `bothSides`); Abspieler `WorkoutProgramSessionCard` (l.503ff: `currentPhase`, `currentRound`, `sidePart`; `advancePhase` ~l.1372, `goToNextPhase` ~l.1424); „Runde %lld / %lld“ in `ProgressRingsView` l.1119 (ohne a11y-Kennung); „Als Nächstes“ l.987-1003/1256-1266/1332-1357; Ansage `WorkoutAnnouncement` l.438-455; `SetEditorView` l.1697 (bearbeitet nur phases/repetitions); `LiveStepFields.workout` l.2173 |
| `Models/FlowSpec.swift` | Mehrabschnittsmodell (sections mit rounds) — Workout-Abspieler nutzt es nicht; Brücke `FlowSpec(WorkoutSet)` ohne Aufrufer |
| `Claude/ServiceClient.swift` | `claimDelivery` l.63, Helfer `json()` ~l.80 setzt nur Content-Type/X-Device — **kein** `X-Delivery-Formats` |
| `Meditationstimer_iOSApp.swift` l.116-140 | DEBUG `uitest-claude-apply` → `ClaudeDelivery.read` (Fehler still verworfen) → `ClaudeStore.apply` |
| `Localizable.xcstrings` | „Round %lld / %lld“ l.3706 |

## Related Files (Dienst/Vertrag)
| Datei | Rolle |
|---|---|
| `Contracts/validator/src/index.ts` | `FORMATS` /1,/2 (l.20); `checkStep` (~l.113) nur 4 Felder, workSeconds Pflicht; `checkProgram` (l.123) rounds 1-99, steps 1-40, Summe ≤ 14400 s |
| `Contracts/validator/src/messages.ts` | Meldungen („Feld „parts“ ist im Format nicht vorgesehen“ l.53) |
| `server/src/write-tools.ts` | `envelope()` l.109 schreibt fest `hhhaven.delivery/1`; `createItem` l.176 |
| `server/src/mcp.ts` | `PROGRAM_FIELDS` (~l.68-80, loose), Beschreibung ohne parts/reps/bothSides; Registrierung l.158 |
| `server/src/app-routes.ts` l.128 / `deliveries.ts` l.32 | `deliveryFormats` + Claim-Filter `doc->>'format' = ANY(...)` — fertig (G19) |
| `server/test/vertrag.test.ts` | `deliverableToday` false ⇒ erwartet FIELD_UNKNOWN je `newFields`; muss für S1-Beispiele auf true kippen |
| `DOCS/vertrag/lieferformat.md`, `felder.json` | Workout-Tabelle „heute lieferbar: nein“ für parts/reps/bothSides |
| `Contracts/deliveries/vertrag/s1-kraft-zu-hause.json`, `zusatz-s1-huefte-oeffnen.json`, `zusatz-s1-tabata-klassisch.json` | Beispiele S1 |
| `Contracts/catalog/builtin-exercises.json` | Alle sechs IDs der Lieferprobe vorhanden; für „Hüfte öffnen“ fehlen Taube und Figur Vier |

## Existing Patterns
- Optionale Felder mit `decodeIfPresent`, nur bei Wert kodiert (reps, bothSides) → Alt-Daten bleiben gültig, keine
  SwiftData-Migration (Programme liegen als JSON in UserDefaults).
- Fehler im Dienst: „<Pfad>: <Meldung> Ausweg: <Hinweis>“, nichts gespeichert (AC-5 passt).
- UI-Tests: `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY` (Muster `ClaudeSpeichernUITests.swift:109`), Programmzeile
  `workout.programRow.<name>.start`; Abspieler-Kennungen `workout.training.doneButton`, `.sideLabel`, `.switchLabel`.

## Dependencies / Dependents
- Abspieler-Folge (Runde × Phase × Seite) speist Ansage, „Als Nächstes“, Live Activity (`LiveStepFields`), Health-Eintrag.
- Editor `SetEditorView` reicht den ganzen `WorkoutSet` durch → `parts` überlebt Speichern, würde aber nicht angezeigt.
- Rücknahme (`item_withdraw`) existiert bereits für Programme (AC-8 voraussichtlich ohne neuen Code).

## Existing Specs
`DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (K1-K7), `DOCS/specs/features/feature-215-vertrag-lieferformat.md`,
G5/G6/G19-Specs unter `DOCS/specs/features/`.

## Risks
1. **Umfang:** App-Teil (Leser, Anwendung, Modellfeld, Abspieler-Folge über Teile, Anzeige, Header, Live Activity)
   liegt nahe/über 250 Zeilen App-Code → Analyse muss schneiden (ggf. Runde je Schnitt).
2. **Abspieler:** `currentRound`/`set.repetitions`/`set.phases` an vielen Stellen; Teile dürfen Bestand (Programme ohne
   Teile) nicht verändern (K6). Alternative: Teile beim Anwenden in flache Phasen auflösen vs. echtes Teil-Modell vs.
   Umstieg auf FlowSpec/FlowCursor.
3. **Fassung:** Header `1,2` darf erst gesendet werden, wenn die App `/2` wirklich lesen kann (gleicher Änderungssatz).
4. **Beispiel „Hüfte öffnen“** (AC-3) braucht Taube/Figur Vier → `claude.*`-Übungen mitliefern oder Beispiel anpassen;
   „Physio-Übungen mit Hinweis“ gibt es noch nicht als Datei.
5. Dienst-Tests nur mit `--test-concurrency=4` (migrate.test.ts-Sperre, behebt Sitzung wC:t1G).

## Analysis

### Type
Feature (Epic #160, Schritt S1, Bereich Workout). Von Claude lieferbar nach diesem Schritt: ja.

### Ziel vor Ticket
Echter Unterschied zum Bestand: Teile mit eigener Rundenzahl (neu), Wiederholungen und Seiten **lieferbar** machen
(Abspielen kann die App schon, G5/G6), Fassung 2 wirksam (G19 nur Rahmen). Kein Einzelfall: deckt Kraft, Hüfte, Yoga-Folge,
Physio, Tabata ab (K4).

### Varianten (Plan-Agent, Zahlen = App-Code)
| | A Teile beim Anwenden ausrollen | B echtes Teil-Modell im Abspieler | C Abspieler auf FlowSpec/FlowCursor |
|---|---|---|---|
| App-LoC | ~90–115 | ~220–300 | 350+ |
| Abspieler-Stellen | 1 (Rundentext) | ~25 (Index Teil/Runde/Schritt) | ganzer Abspieler |
| Risiko Bestand (K6) | sehr gering, flache Programme unverändert | mittel–hoch | hoch |
| Editor (AC-7) | trivial (keine Teil-Struktur, nur Marken am Schritt) | Rundreise `parts` nötig | wie B |
| passt in eine Runde ≤ 250 | ja | knapp/über | nein |

**Empfehlung A.** Kippt keine ADR; ADR 0002 verlangt einen festen Rahmen, kein bestimmtes Speichermodell.
Alternative B bleibt möglich, falls Teile später im Editor sichtbar werden sollen (K7 schließt das derzeit aus).

### Technical Approach (A)
1. **Vertrag** (`lieferformat.md`, `felder.json`): Workout-Zeilen auf „heute lieferbar: ja“; Schärfung: Programm hat
   entweder `rounds`+`steps` oder `parts` (1–8 Teile, je `name` ≤ 40, `rounds` 1–99, `steps` 1–40); Schritt hat genau eines von
   `workSeconds` oder `reps` (1–99); `bothSides` optional; ausgerollt höchstens 120 Schritte; Gesamtzeit ≤ 14 400 s
   (Wiederholungsschritt 0 s, beide Seiten = 2 × Arbeit + 5 s + Pause). Beispiele: S1-Dateien `deliverableToday: true`,
   neu „Physio-Übungen mit Hinweis“; Kopien unter `Contracts/deliveries/valid/` für App-Tests.
2. **Prüfer/Schema** (`Contracts/validator/src/index.ts`, `messages.ts`, `Contracts/schema/delivery-v1.schema.json`
   bzw. v2-Teil): Felder annehmen, Fehler mit Feldpfad und Ausweg (AC-5: Schritt ohne Ende).
3. **Dienst**: `write-tools.ts envelope()` schreibt `/2`, sobald `parts`, `reps` oder `bothSides` vorkommen, sonst `/1`;
   `mcp.ts`/`forms.ts` Beschreibung; `read-tools.ts:130` Summen über Teile; Tests in `server/test/` (vertrag, Claim mit
   Header `1` → bleibt `waiting`), `--test-concurrency=4`.
4. **App** (4 Dateien):
   - `Models/ClaudeDelivery.swift`: `ClaudeProgramStep` + `reps`, `bothSides`, `workSeconds` optional;
     `ClaudeProgramPart`; `ClaudeProgram.parts` (dann `rounds`/`steps` nicht Pflicht).
   - `Models/ClaudeApply.swift`: `applyProgram` rollt Teile × Runden × Schritte zu Phasen aus, `repetitions = 1`;
     setzt `reps`, `bothSides`, Marken `partName`, `partRound`, `partRounds`. Ohne Teile: Pfad unverändert (+ reps/bothSides).
   - `Tabs/WorkoutProgramsView.swift`: `WorkoutPhase` + 3 optionale Marken (decodeIfPresent/encodeIfPresent);
     Rundenzeile l.1119 zeigt „<Teil> · Runde x / y“, wenn die aktuelle Phase eine Marke trägt; Kennung
     `workout.training.roundLabel`.
   - `Claude/ServiceClient.swift`: `X-Delivery-Formats: 1,2` beim Abholen.
   - Optional im Budget: `Models/TranscriptBuilder.swift` meldet Teile, `reps`, `bothSides` zurück (sonst sieht Claude
     ein flaches Programm und verliert Wiederholungen schon heute, G5/G6).
5. Reihenfolge der Tests: Lieferprobe „Kraft zu Hause“ als erster roter UI-Test (AC-1/2), dann Dienst (AC-4/5),
   Raster (AC-3), Bestand (AC-6), Editor (AC-7), Rücknahme (AC-8).

### Semantik unter A
- Pause: letzte Übung einer Runde behält ihre Pause (bestehende Regel „Pause zwischen Runden“); die Schlusspause
  entfällt wie heute nur ganz am Ende (`repetitions == 1`). „Kraft“: 45 s zwischen Hauptteil-Runden und vor dem Ausklang.
- „Übung x / y“ zeigt die Position im ausgerollten Ablauf (Kraft: 12 Schritte). Hinnehmbar, nicht Teil der AC.
- Wiederholungsschritt: `workDuration` ist Pflichtfeld des Speichermodells; Konvention G5 im Editor prüfen (Spec legt
  Wert fest, z. B. 30, wirkt nicht, weil `stepSeconds` bei `reps` 0 liefert).
- Editor: zeigt ausgerollte Schritte ohne Teil-Angabe (AC-7 erfüllt); Marken überleben Öffnen/Schließen, weil der
  ganze `WorkoutSet` durchgereicht wird und `onChange(repetitions)` beim bloßen Öffnen nicht feuert. Wer selbst umbaut,
  behält evtl. veraltete Marken — in der Spec als bekannte Grenze vermerken.

### Dependencies
Claim-Filter und `deliveryFormats` (G19) fertig; Rücknahme `item_withdraw` für Programme fertig (AC-8 ohne App-Code).

### Open Questions (keine PO-Frage nötig)
- AC-3 nennt für „Hüfte öffnen“ Taube, Figur Vier, Hüftbeuger; die Vertragsdatei aus #215 nutzt Ausfallschritte,
  Schmetterling, Hüftkreisen, Beinpendel, Kindhaltung (alle im Katalog; Taube/Figur Vier fehlen dort). Entscheidung Tech
  Lead: die Vertragsdatei gilt, AC-3 wird in der Spec auf ihre Übungen angepasst und dem PO in der Freigabe genannt.
- Sichtbare Änderung ist nur der im Issue wörtlich festgelegte Text „<Teil> · Runde x / y“ in der bestehenden Zeile;
  kein neuer Screen → keine Entwurfsseite.
