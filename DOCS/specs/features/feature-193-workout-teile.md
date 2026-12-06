---
entity_id: feature-193-workout-teile
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
workflow: feat-193-workout-teile
issue: 193
parent: epic-160-inhaltsmodell-umbau
---

# S1/11 Workout: Teile, Wiederholungen und Seiten von Claude beschreiben (#193)

## Approval

- [ ] Approved

## Zusammenfassung

**Von Claude lieferbar: ja.** Claude beschreibt ein Workout mit Teilen (zum Beispiel Aufwärmen, Hauptteil, Ausklang), jeder Teil mit eigener Rundenzahl. Ein Schritt endet nach Zeit oder nach Wiederholungen (Ende mit „Fertig“), und er kann „beide Seiten“ sein. Die App liest die Beschreibung, speichert sie und spielt sie ohne Zutun im bestehenden Workout-Abspieler ab. Neu sichtbar ist nur eine Zeile: „Hauptteil · Runde 2 / 3“ in der bestehenden Rundenzeile. Die App meldet dem Dienst die Fassungen `1,2`, der Dienst liefert Programme mit Teilen nur an Apps, die `2` melden. Der Vertrag (`DOCS/vertrag/`) und die Beispiele werden im selben Änderungssatz fortgeschrieben.

## Purpose

Wiederholungen (G5, #165) und Seiten (G6, #166) kann der Abspieler schon, aber Claude kann sie nicht liefern, und Teile mit eigener Rundenzahl gibt es nirgends. Ohne diesen Schritt bleibt jede Kraft-, Dehn- oder Physio-Folge, die aus mehreren Abschnitten besteht, für Claude unbeschreibbar. Der Schritt macht den Baustein „Teil“ des Rahmens Workout (ADR 0002, K4) lieferbar und die Formatfassung 2 erstmals wirksam.

## Source

- Kontext und Analyse (verbindlich: Variante A, „Technical Approach (A)“, „Semantik unter A“, „Open Questions“): `DOCS/context/feat-193-workout-teile.md`
- Entscheidung: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (K1 bis K7), Nachtrag 2026-12
- Vertrag: `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`, Beispiele `Contracts/deliveries/vertrag/s1-kraft-zu-hause.json`, `zusatz-s1-huefte-oeffnen.json`, `zusatz-s1-tabata-klassisch.json`
- Format-Vorlage dieser Spec: `DOCS/specs/features/feature-215-vertrag-lieferformat.md`
- Vorarbeiten: G5 `DOCS/specs/features/feature-165-wiederholungen.md`, G6 `feature-166-seitenwechsel.md`, G19 `feature-179-lieferformat-v2.md`

## Ziel vor Ticket

- **Bereich:** Workout. **Baustein:** Teil mit Rundenzahl; Schrittende nach Zeit oder Wiederholungen; Seitenwechsel.
- **Was die App schon kann:** Wiederholungsschritte (G5) und beide Seiten (G6) im Speicher- und Abspielmodell und im Editor; Rundenzahl am ganzen Programm; Claude-Lieferung von Programmen mit Zeit-Schritten; Fassungsabgleich im Dienst (`deliveryFormats`, Claim-Filter, G19) und Rücknahme (`item_withdraw`).
- **Echter Unterschied (kein Einzelfall, keine Kosmetik):** (a) Teile mit eigener Rundenzahl gibt es nirgends; (b) `reps` und `bothSides` sind nicht lieferbar (Prüfer meldet `FIELD_UNKNOWN`, der App-Leser ignoriert sie oder verlangt `workSeconds`); (c) Fassung 2 ist nicht wirksam (App sendet keinen Header, Dienst schreibt immer `/1`). Der Baustein deckt Kraft, Hüfte, Yoga-Folge, Physio und Tabata ab.

## Entscheidungen des Tech Leads

1. **Variante A (Teile beim Anwenden ausrollen).** `applyProgram` rollt Teile × Runden × Schritte zu flachen `WorkoutPhase`-Einträgen aus und setzt `repetitions = 1`. Jede ausgerollte Phase trägt drei optionale Marken `partName`, `partRound`, `partRounds`. Der Abspieler, die Ansage, „Als Nächstes“, die Live Activity und der Health-Eintrag bleiben unverändert, weil sie nur eine flache Phasenfolge sehen.
2. **Ohne Teile bleibt der Pfad unverändert** (K6): `rounds` und `steps` am Programm laufen wie heute (`repetitions = rounds`), nur `reps` und `bothSides` kommen hinzu. Programme ohne Marken zeigen die Rundenzeile wie heute.
3. **Pausenregel:** `restSeconds` jedes Schritts bleibt an der ausgerollten Phase, ohne Eingriff beim Ausrollen. Die letzte Übung eines Teils behält ihre Pause, auch zwischen zwei Teilen und zwischen zwei Runden desselben Teils. Die Schlusspause der allerletzten Phase entfällt wie heute (Regel „Pause nach der letzten Phase gibt es nur zwischen Runden“, hier gilt `repetitions == 1`). Beispiel „Kraft zu Hause“: 45 s Pause nach jedem Hauptteil-Schritt, also auch zwischen den Hauptteil-Runden und vor dem Ausklang.
4. **`workDuration` bei Wiederholungsschritten ist 30.** Das Speichermodell verlangt `workDuration` (1 bis 600), die G5-Konvention im Editor ist 30 (neue Phase `workDuration: 30`, beim Umschalten auf Wiederholungen bleibt der Wert erhalten). Bei `reps` liefert `stepSeconds(isWork:)` 0; der Wert wirkt weder im Abspieler noch in der Gesamtdauer, und er erscheint nur wieder, wenn der Nutzer im Editor auf „Zeit“ zurückschaltet.
5. **„Übung x / y“ zeigt die Position im ausgerollten Ablauf** (Kraft zu Hause: 12 Schritte). Hinnehmbar und nicht Teil der Akzeptanzkriterien; es wird nichts umgebaut.
6. **Teilanzeige nur ohne Programmwiederholung:** Die Zeile „<Teil> · Runde x / y“ erscheint nur, wenn die aktuelle Phase alle drei Marken trägt **und** `set.repetitions == 1`. Setzt der Nutzer im Editor die Programm-Wiederholungen eines gelieferten Programms hoch, wiederholt sich die ganze ausgerollte Folge; die Marken würden dann falsch zählen, deshalb zeigt die Zeile in dem Fall den bestehenden Text „Runde x / y“.
7. **Editor (AC-7):** `SetEditorView` zeigt die ausgerollten Schritte als flache Liste, ohne Teil-Angabe. Er reicht den ganzen `WorkoutSet` durch, die Marken überleben Öffnen und Schließen; `onChange(repetitions)` feuert beim bloßen Öffnen nicht. **Bekannte Grenze:** Wer im Editor Schritte löscht, verschiebt oder einfügt, behält an den bestehenden Schritten ihre Marken; die Anzeige „Runde x / y“ kann dann von der neuen Reihenfolge abweichen. Es gibt keinen Code, der die Marken beim Umbau nachführt (K7: keine Teil-Struktur in der Oberfläche). Eine neue Lieferung (höhere `revision`) ersetzt die Phasen samt Marken vollständig.
8. **Formatfassung:** Der Dienst schreibt `hhhaven.delivery/2`, sobald in der Eingabe `parts`, `reps` oder `bothSides` vorkommen, sonst `/1` (Bestand bleibt `/1`). Die App sendet beim Abholen `X-Delivery-Formats: 1,2`. Der Header geht erst raus, wenn der Leser `/2` mit Teilen, `reps` und `bothSides` wirklich liest (gleicher Änderungssatz).
9. **Rückmeldung an Claude (`TranscriptBuilder.swift`):** nicht in dieser Runde (siehe Scope: Dateigrenze). Claude sieht beim Zurücklesen weiterhin ein flaches Programm ohne `reps`/`bothSides`/Teile, wie schon seit G5 und G6. Das ist Folgearbeit, kein Teil von #193.

## Scope

### Affected Files

App-Code (zählt zum Limit, 5 Dateien einschließlich Texttabelle):

| Datei | Change Type | Zweck | Zeilen (geschätzt) |
|---|---|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY | `ClaudeProgramStep` + `reps`, `bothSides`, `workSeconds` optional (genau eines von `workSeconds`/`reps`); `ClaudeProgramPart`; `ClaudeProgram.parts`, `rounds`/`steps` dann nicht Pflicht; Bereichsprüfung | 45 |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY | `applyProgram`: Teile × Runden × Schritte ausrollen, `repetitions = 1`, Marken setzen, `reps`/`bothSides` übernehmen; ohne Teile Pfad unverändert | 50 |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | MODIFY | `WorkoutPhase` + drei optionale Marken (`decodeIfPresent`/`encodeIfPresent`); Rundenzeile (l.1119) mit Teilanzeige und Kennung `workout.training.roundLabel` | 25 |
| `Meditationstimer iOS/Claude/ServiceClient.swift` | MODIFY | Header `X-Delivery-Formats: 1,2` beim Abholen | 3 |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | neuer Schlüssel „%@ · Round %lld / %lld“, DE und EN | 12 |

### Estimated Changes

| Art | Dateien | Zeilen (geschätzt) |
|---|---|---|
| App-Code (zählt zum Limit) | 5 | etwa 135, Grenze 250 |
| Dienst und Vertrag | 13 | etwa 250 |
| Tests | 4 | etwa 600 |

Keine weitere App-Datei.

`Models/TranscriptBuilder.swift` (Rückmeldung von Teilen, `reps`, `bothSides`) ist **im Budget optional** (etwa 35 Zeilen) und **entfällt in dieser Runde**. Regel: Sie käme als sechste App-Datei dazu und überschritte die Dateigrenze von fünf; sie wird nur aufgenommen, wenn der Developer zeigt, dass eine der fünf Dateien oben entfällt (dann bleibt es bei fünf), und die Summe unter 250 liegt. Andernfalls: weglassen und der Bericht nennt die Lücke als Folgearbeit.

Dienst und Vertrag (zählen nicht zum Limit):

| Datei | Change Type | Zweck |
|---|---|---|
| `Contracts/validator/src/index.ts` | MODIFY | `checkStep` (`workSeconds` oder `reps`, `bothSides`), `checkProgram` (`parts` oder `rounds`+`steps`, ausgerollt ≤ 120, Gesamtzeit) |
| `Contracts/validator/src/messages.ts` | MODIFY | neue Meldungen mit Feldpfad und Ausweg |
| `Contracts/schema/delivery-v1.schema.json` | MODIFY | `parts`, `reps`, `bothSides` im Schema, damit `forms` den Bauplan zeigt |
| `server/src/write-tools.ts` | MODIFY | `envelope()` schreibt `/2` bei `parts`/`reps`/`bothSides`, sonst `/1` |
| `server/src/mcp.ts` | MODIFY | `PROGRAM_FIELDS` und Werkzeugbeschreibung nennen `parts`, `reps`, `bothSides` |
| `server/src/read-tools.ts` | MODIFY | Summen (`roundsTotal`, Schrittzahl) über Teile, Wiederholungsschritt 0 s, beide Seiten wie in der App |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json` | MODIFY | Workout-Tabelle auf „heute lieferbar: ja“, Schärfung aus dem Abschnitt „Vertragsschärfung“; `felder.json` bleibt in den Namen unverändert |
| `Contracts/deliveries/vertrag/s1-kraft-zu-hause.json`, `zusatz-s1-huefte-oeffnen.json` | MODIFY | `deliverableToday: true` (`newFields` bleibt als Hinweis) |
| `Contracts/deliveries/vertrag/zusatz-s1-physio-ruecken.json` | CREATE | neue Beispieldatei „Physio-Übungen mit Hinweis“ (unten) |
| `Contracts/deliveries/valid/program-kraft-zu-hause.json`, `program-huefte-oeffnen.json`, `program-physio-ruecken.json`; `Contracts/deliveries/invalid/program-step-ohne-ende.json` | CREATE | vollständige Lieferungen (`hhhaven.delivery/2`, Aufbau `delivery`/`description`/`expected` wie die vorhandenen Dateien) für UI- und Unit-Tests der App; Inhalt gleich dem `input` der Vertragsbeispiele |

Tests (zählen nicht zum Limit, werden voll geprüft):

| Datei | Change Type |
|---|---|
| `LeanHealthTimerUITests/WorkoutTeileUITests.swift` | CREATE |
| `LeanHealthTimerTests/ClaudeProgramPartsTests.swift` | CREATE |
| `server/test/workout-teile.test.ts` | CREATE |
| `server/test/vertrag.test.ts` | MODIFY (nur die Erwartung `deliverableToday` für die drei Beispiele des Schritts, einschließlich `zusatz-s1-physio-ruecken.json`; die S0-Regel „nur neue Dateien“ gilt für #215, nicht hier) |

## Vertragsschärfung (Fortschreibung von `lieferformat.md`)

Feste Grenzen, geprüft im Prüfer (`Contracts/validator`) und im App-Leser:

| Ebene | Regel |
|---|---|
| Programm | entweder `rounds` (1 bis 99) und `steps` (1 bis 40), oder `parts`; beides zugleich oder keines von beiden ist ein Fehler |
| `parts` | 1 bis 8 Teile |
| Teil | `name` (Text, höchstens 40 Zeichen, nicht leer), `rounds` (1 bis 99), `steps` (1 bis 40) |
| Schritt | `exerciseId` (Pflicht), `restSeconds` (0 bis 600, Pflicht), `hint` (höchstens 80 Zeichen, optional), genau eines von `workSeconds` (1 bis 600) oder `reps` (1 bis 99), `bothSides` (Wahrheitswert, optional) |
| ausgerollt | Summe über alle Teile von `rounds` × Schrittzahl: höchstens 120 Schritte |
| Gesamtzeit | höchstens 14 400 s. Je Schritt: Zeitschritt `workSeconds + restSeconds`; Wiederholungsschritt `0 + restSeconds`; mit `bothSides` `2 × Arbeit + 5 + restSeconds` (Arbeit ist 0 bei `reps`). Je Teil mal `rounds`, dann Summe über alle Teile. Die Obergrenze zählt die Schlusspause mit (Schätzung nach oben) |

Fehlermeldungen: Aufbau wie bisher „`<Feldpfad>`: `<Meldung>` Ausweg: `<Hinweis>`“; der Pfad folgt `ptr()` (`/items/0/parts/1/steps/0`). Nichts wird gespeichert. Festgelegte Fälle:

- Schritt ohne Ende: „Der Schritt hat weder „workSeconds“ noch „reps“. Ausweg: Gib genau eines davon an: „workSeconds“ für einen Schritt nach Zeit oder „reps“ für einen Schritt nach Wiederholungen.“
- Schritt mit beidem: „Der Schritt hat „workSeconds“ und „reps“. Ausweg: Lass eines davon weg.“
- Programm mit `parts` und `rounds`/`steps`: „„parts“ und „rounds“ mit „steps“ gelten nicht zusammen. Ausweg: Nimm entweder „parts“ oder „rounds“ mit „steps“.“
- Programm ohne beides: „Das Programm braucht „parts“ oder „rounds“ mit „steps“. Ausweg: …“ (wie der Fehler davor, nur „fehlt“).
- ausgerollt zu viele Schritte: „Das Programm hat ausgerollt 140 Schritte, erlaubt sind 120. Ausweg: Weniger Runden oder weniger Schritte.“
- Gesamtzeit: bestehende Meldung `M.total(base, total, 14400)`.
- `parts` leer oder über 8, Name leer oder über 40, `rounds`/`steps`/`reps` außerhalb des Bereichs, `bothSides` kein Wahrheitswert: die bestehenden Meldungen für Länge, Bereich und Typ, jeweils mit dem Feldpfad des Teils oder Schritts.
- Ein Programm mit unbekanntem Feld an Teil oder Schritt: „Feld „<name>“ ist im Format nicht vorgesehen“ (Bestandsmeldung, jetzt auch für Teil und Schritt).

**Formatfassung:** `/2`, sobald `parts`, `reps` oder `bothSides` irgendwo in der Eingabe vorkommen, sonst `/1`. Der Claim-Filter (G19) liefert `/2`-Lieferungen nur an Apps, die `2` melden; eine App, die nur `1` meldet, sieht sie nicht, die Lieferung bleibt `waiting`.

## Beispiel „Physio-Übungen mit Hinweis“ (neue Datei)

`Contracts/deliveries/vertrag/zusatz-s1-physio-ruecken.json`, Form wie die anderen Beispiele (acht Schlüssel, `formatVersion` 2, `step` `S1`, `area` `workout`, `tool` `program_create`, `deliverableToday` true, `newFields` `["parts", "reps", "bothSides"]` — Schlüssel, die der Prüfer vor diesem Schritt als nicht vorgesehen meldete). Nur Übungen aus `Contracts/catalog/builtin-exercises.json`. `description` der Datei: „Physio-Folge in drei Teilen, jeder Schritt mit Hinweis.“

`input`:

```json
{ "name": "Rücken stabilisieren", "symbol": "🧘",
  "description": "Mobilisieren, Kräftigen, Dehnen. Vorschlag, kein medizinischer Rat.",
  "parts": [
    { "name": "Mobilisieren", "rounds": 1, "steps": [
      { "exerciseId": "builtin.cat-cow", "reps": 10, "restSeconds": 10, "hint": "Langsam mit dem Atem bewegen." },
      { "exerciseId": "builtin.cobra-dehnung", "workSeconds": 30, "restSeconds": 15, "hint": "Schultern weg von den Ohren, nur so weit wie angenehm." } ] },
    { "name": "Kräftigen", "rounds": 2, "steps": [
      { "exerciseId": "builtin.glute-bridges", "reps": 12, "restSeconds": 30, "hint": "Becken anheben, ohne ins Hohlkreuz zu gehen." },
      { "exerciseId": "builtin.dead-bug", "reps": 8, "bothSides": true, "restSeconds": 30, "hint": "Unteren Rücken am Boden halten." } ] },
    { "name": "Dehnen", "rounds": 1, "steps": [
      { "exerciseId": "builtin.sitzende-vorbeuge", "workSeconds": 45, "restSeconds": 10, "hint": "Rücken lang, Atem fließen lassen." },
      { "exerciseId": "builtin.kindspose", "workSeconds": 60, "restSeconds": 0, "hint": "Stirn ablegen, ruhig ausatmen." } ] } ],
  "why": "Rücken in drei Schritten lockern und stabilisieren." }
```

Ausgerollt 8 Schritte (2 + 2×2 + 2), Gesamtzeit 300 s (Mobilisieren 55, Kräftigen 2 × (30 + 35) = 130, Dehnen 115). Kein neues Feld gegenüber „Kraft zu Hause“; die Datei zeigt Hinweise je Schritt, `reps` mit `bothSides` und Zeit-Schritte in einem Programm.

Gesamtzeiten der anderen Beispiele zur Kontrolle: „Kraft zu Hause“ 560 s, 12 Schritte (Aufwärmen 80, Hauptteil 3 × 140 = 420, Ausklang 60); „Hüfte öffnen“ 475 s, 5 Schritte (5 × 95).

## Sichtbarer neuer Text (wörtlich)

- Rundenzeile im Workout-Abspieler, nur bei einer Phase mit Marke (und `repetitions == 1`): **„<Name des Teils> · Runde x / y“**, zum Beispiel „Hauptteil · Runde 2 / 3“, „Aufwärmen · Runde 1 / 1“. Die Zeile ist die bestehende Rundenzeile unter „Übung x / y“; kein neuer Bildschirm, keine Entwurfsseite.
- Kennung: `workout.training.roundLabel`. Sie steht auf dem Text der Rundenzeile in beiden Fällen (mit Teil und ohne), damit Tests auch den unveränderten Bestandstext lesen.
- Texttabelle `Localizable.xcstrings`: Schlüssel `%@ · Round %lld / %lld` mit EN „%@ · Round %lld / %lld“ und DE „%@ · Runde %lld / %lld“, beide mit `extractionState` `manual` und `state` `translated` (sonst erscheint der Schlüssel im Debug-Build großgeschrieben). Der Bestandsschlüssel „Round %lld / %lld“ bleibt.

## Acceptance Criteria

AC-1 bis AC-9 wörtlich aus Issue #193 (Stand 2026-12-05); einzige Abweichung ist AC-3 (nächster Abschnitt). AC-10 ist ein Zusatz. Jedes Kriterium ist ein automatischer Test.

- **AC-1 (Lieferprobe, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = Beispieldatei „Kraft zu Hause“ aus `Contracts/deliveries/valid/` (Aufwärmen 1 Runde; Hauptteil 3 Runden mit 12 Liegestütze, 15 Kniebeugen, 10 Rudern je Seite, Pause 45 Sekunden; Ausklang 1 Runde mit Kindhaltung 60 Sekunden) WHEN der UI-Test das Programm „Kraft zu Hause“ startet, ohne vorher etwas einzustellen THEN zeigt der Workout-Abspieler nacheinander „Aufwärmen · Runde 1 / 1“, „Hauptteil · Runde 1 / 3“ bis „Hauptteil · Runde 3 / 3“ und „Ausklang · Runde 1 / 1“, und die Sitzung endet nach der Kindhaltung.
- **AC-2 (Schrittende, K5):** GIVEN „Kraft zu Hause“ läuft WHEN der Schritt „12 Liegestütze“ erscheint THEN bleibt er stehen, bis der Test „Fertig“ tippt; „10 Rudern je Seite“ läuft nacheinander für beide Seiten mit Wechsel (G6); „Kindhaltung“ endet nach 60 Sekunden ohne Tippen; zwischen den Übungen des Hauptteils läuft eine Pause von 45 Sekunden.
- **AC-3 (Raster, K3/K4; angepasst, siehe „Abweichung vom Issue“):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN nacheinander die Beispieldateien „Hüfte öffnen“ (1 Runde; Ausfallschritte, Schmetterling, Hüftkreisen, Beinpendel, Kindhaltung; je 45 Sekunden je Seite, Hinweis je Übung) und „Physio-Übungen mit Hinweis“ (Programm „Rücken stabilisieren“) per `uitest-claude-apply` eingespeist und gestartet werden THEN laufen beide bis zum Ende, und der Hinweis jeder Übung ist im Abspieler sichtbar.
- **AC-4 (Fassung, G19):** GIVEN die App holt Lieferungen ab WHEN sie `POST /app/deliveries/claim` sendet THEN enthält der Header `X-Delivery-Formats` die Fassung, die Teile lesen kann; ein Test in `server/test/` belegt, dass eine Lieferung mit Teilen an eine App, die nur `1` meldet, nicht ausgeliefert wird und `waiting` bleibt.
- **AC-5 (Dienst, K1):** GIVEN die Beispieldatei „Kraft zu Hause“ WHEN ein Test in `server/test/` sie an `program_create` gibt THEN nimmt das Werkzeug sie an; dieselbe Datei ist Eingabe eines Unit-Tests der App, der sie ohne Fehler liest. GIVEN eine Beschreibung mit einem Schritt, der weder nach Sekunden noch nach Wiederholungen endet WHEN sie an `program_create` geht THEN antwortet der Dienst mit `isError`, der Text nennt den Feldpfad und einen Ausweg, und nichts wird gespeichert.
- **AC-6 (Bestand, K6):** GIVEN Lieferungen im bisherigen Format ohne Teile (`Contracts/deliveries/valid/program-builtin.json`, `exercise-and-program.json`) WHEN die App sie annimmt THEN entstehen dieselben Programme mit denselben Kennungen, Runden und Schritten wie vorher; `ClaudeApplyTests`, `ClaudeDeliveryDecodingTests`, `WorkoutRepsUITests` und `WorkoutSidesUITests` bleiben grün.
- **AC-7 (K7):** GIVEN „Kraft zu Hause“ ist geliefert WHEN der Test das eingefrorene Bearbeiten-Blatt des Programms öffnet und schließt THEN zeigt es keine Angabe für Teile, es gibt keine neue Anlege-Oberfläche, und Teile, Runden, Wiederholungen und Seiten des Programms sind danach unverändert.
- **AC-8 (Löschen, K2):** GIVEN „Kraft zu Hause“ ist geliefert WHEN eine Rücknahme über `item_withdraw` (Lieferung `kind: "withdrawal"` mit der `itemId`) eingespeist wird THEN ist das Programm aus der Programmliste verschwunden; ein Löschweg in der App folgt mit S3 (#210).
- **AC-9 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll enthält `Executed N tests` mit N ≥ 1; der Umfang beträgt höchstens 250 Zeilen App-Code (Tests zählen nicht).
- **AC-10 (Vertrag im selben Änderungssatz; Zusatz aus der Projektregel, nicht im Issue):** GIVEN dieser Änderungssatz WHEN man `DOCS/vertrag/lieferformat.md`, `felder.json` und die Beispiele prüft THEN stehen dort die Schärfung aus „Vertragsschärfung“, die Workout-Zeilen auf „heute lieferbar: ja“, die Beispiele des Schritts mit `deliverableToday: true`, und `Scripts/test-vertrag.sh` sowie `server/test/vertrag.test.ts` sind grün.

## Abweichung vom Issue

AC-3 nennt für „Hüfte öffnen“ die Übungen Taube, Figur Vier und Hüftbeuger-Dehnung. Im Katalog `Contracts/catalog/builtin-exercises.json` fehlen Taube und Figur Vier. Maßgeblich ist die Vertragsdatei aus #215 (`zusatz-s1-huefte-oeffnen.json`): Ausfallschritte, Schmetterling, Hüftkreisen, Beinpendel, Kindhaltung. AC-3 ist deshalb auf diese Übungen angepasst; der Wortlaut des Issues ist in diesem Punkt überholt. Die Lieferprobe soll mit Katalog-Übungen laufen, ohne Zutun und ohne neue Übungen. „Physio-Übungen mit Hinweis“ gibt es noch nicht als Datei und wird neu angelegt (Abschnitt oben). Die Abweichung wird dem PO in der Freigabe genannt.

## Test Plan

Reihenfolge: Lieferprobe zuerst. Alle Tests werden vor der Umsetzung geschrieben; die neuen Fähigkeiten müssen rot sein (TDD), Test 7 ist Bestandsschutz und vorher grün. UI-Tests laufen nur über `./Scripts/run-uitests.sh Klasse/Methode` (nie ohne Klasse); ein Lauf gilt nur bei `Executed N tests` mit N ≥ 1. Dienst-Tests nur mit `node --test --test-concurrency=4` (in `server/`, Wrapper `server/scripts/test-local.sh`). Vor jedem UI-Lauf Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen. Neue UI-Tests nutzen `uitest-claude-apply` mit `UITEST_CLAUDE_DELIVERY` (Muster `ClaudeSpeichernUITests.swift:109`) und `HealthSheetHelper` für das Health-Fenster.

**Wartezeiten:** Pausen und Zeitschritte sind echte Zeit; der Abspieler hat keinen Überspringen-Knopf. AC-1 und AC-3 verlangen den Lauf bis zum Ende, deshalb laufen die drei Beispiele unverändert und vollständig: „Kraft zu Hause“ etwa 10 Minuten (560 s plus Tipps), „Hüfte öffnen“ etwa 8 Minuten (475 s), „Rücken stabilisieren“ etwa 5 Minuten (300 s). Keine Kurzfassung, keine Test-Abkürzung im App-Code. Die Tests warten je Schritt mit eigener Frist (Schrittzeit + 20 s) auf das nächste erwartete Element, nie mit festem `sleep` über den ganzen Lauf. Jeder der drei Läufe wird einzeln gestartet (`Klasse/Methode`), im Hintergrund, mit Wachhalten des Rechners nur, wenn der Ton-Fehler -66681 auftritt.

1. **Lieferprobe „Kraft zu Hause“** (AC-1, AC-2), `WorkoutTeileUITests/testLieferprobeKraftZuHauseLaeuftOhneZutun`, `LeanHealthTimerUITests/WorkoutTeileUITests.swift`: `Contracts/deliveries/valid/program-kraft-zu-hause.json` einspeisen; Zeile `workout.programRow.Kraft zu Hause.start` erscheint; Start ohne Einstellung; `workout.training.roundLabel` zeigt nacheinander „Aufwärmen · Runde 1 / 1“, „Hauptteil · Runde 1 / 3“, „2 / 3“, „3 / 3“, „Ausklang · Runde 1 / 1“. Im Hauptteil: „12×“ bleibt mindestens 5 s stehen, bis der Test `workout.training.doneButton` tippt; danach läuft die Pause 45 s (der nächste Schritt erscheint frühestens nach 40 s); „Umgekehrtes Rudern“ zeigt `sideLabel` rechts, nach „Fertig“ `switchLabel`, dann links, wieder „Fertig“. „Kindhaltung“ endet nach 60 s ohne Tippen, die Sitzung endet (Abspieler geschlossen bzw. Abschlussanzeige). Erster roter Test des Schritts (heute: Lieferung wird vom Leser verworfen, Zeile fehlt).
2. *(entfällt; in Test 1 enthalten)*
3. **Dienst** (AC-4, AC-5), `server/test/workout-teile.test.ts` (neu): `program_create` mit `parts`, `reps`, `bothSides` wird angenommen (`isError` false, `state: waiting`) und mit Umschlag `/2` gespeichert; ein Programm im Bestandsformat bleibt `/1`; Claim mit `X-Delivery-Formats: 1` liefert die `/2`-Lieferung nicht (bleibt `waiting`), mit `1,2` schon; Fehlerfälle: Schritt ohne Ende, Schritt mit beidem, `parts` zusammen mit `rounds`/`steps`, 9 Teile, 121 ausgerollte Schritte, Gesamtzeit über 14 400 s, `reps` 0 und 100: jeweils `isError` true, Text enthält den Feldpfad (zum Beispiel `/items/0/parts/1/steps/0`) und „Ausweg:“, nichts gespeichert (Liste leer). `read-tools`: Summe „Kraft zu Hause“ = 560 s und 12 Schritte. AC-5: Das `input` aus `vertrag/s1-kraft-zu-hause.json` geht an `program_create`; der gespeicherte Eintrag gleicht dem Eintrag in `valid/program-kraft-zu-hause.json` (ohne Kennungen und Zeitstempel), dieselbe `valid`-Datei liest der App-Unit-Test.
4. **Vertrag** (AC-10): `server/test/vertrag.test.ts` mit `deliverableToday: true` für `s1-kraft-zu-hause.json`, `zusatz-s1-huefte-oeffnen.json`, `zusatz-s1-physio-ruecken.json` (Annahme, Antwort `waiting`); alle übrigen Testfälle unverändert grün; `Scripts/test-vertrag.sh` Exit 0.
5. **Raster** (AC-3), `WorkoutTeileUITests/testHuefteOeffnenLaeuftBisZumEndeMitHinweis` und `testPhysioLaeuftBisZumEndeMitHinweis`: je Datei aus `Contracts/deliveries/valid/` (`program-huefte-oeffnen.json`, `program-physio-ruecken.json`) einspeisen, starten und bis zum Ende laufen lassen (Wiederholungsschritte mit „Fertig“); bei jedem Schritt ist `workout.training.hint` mit dem Hinweis dieses Schritts sichtbar (Hüfte: fünf Hinweise, erster „Hüfte nach vorn sinken lassen.“, je Schritt `sideLabel` rechts, Wechsel, links; Physio: sechs Hinweise, Rundenzeile „Mobilisieren · Runde 1 / 1“, „Kräftigen · Runde 1 / 2“, „2 / 2“, „Dehnen · Runde 1 / 1“). Die Sitzung endet.
6. **Unit-Tests der Anwendung** (AC-4, AC-5, AC-6), `LeanHealthTimerTests/ClaudeProgramPartsTests.swift`: `ClaudeProgramPartsTests/testAusrollenKraftZuHause` (liest `valid/program-kraft-zu-hause.json`, AC-5; 12 Phasen, `repetitions == 1`, Marken `Hauptteil` 1/3 bis 3/3, `workDuration` 30 bei Wiederholungsschritten, `reps` und `bothSides` übernommen, `restSeconds` unverändert), `testAusrollenOhneTeileBleibtWieBisher` (Tabata: 2 Phasen, `repetitions == 4`, keine Marken), `testLeserNimmtFassung2UndLehntSchrittOhneEndeAb`, `testHuefteOeffnenIstBeideSeiten`, `ClaudeProgramPartsTests/testAbholenSendetFormatHeader` (URLProtocol-Stub, Header `X-Delivery-Formats` = `1,2`), `testPhaseMarkenRundreiseUndAltJson` (JSON ohne Marken dekodiert; ohne Marken wird nichts kodiert).
7. **Bestand, Bestandsschutz, vor der Umsetzung grün** (AC-6; dazu `ClaudeApplyTests`, `ClaudeDeliveryDecodingTests` unverändert grün), `WorkoutTeileUITests/testProgrammOhneTeileZeigtBisherigeRundenzeile`: Tabata klassisch (`zusatz-s1-tabata-klassisch.json`) einspeisen, starten; Rundenzeile `workout.training.roundLabel` zeigt „Runde 1 / 4“ (kein „·“, kein Teilname). Die bestehenden Suiten `WorkoutRepsUITests` und `WorkoutSidesUITests` laufen unverändert grün.
8. **Editor** (AC-7), `WorkoutTeileUITests/testEditorZeigtAusgerollteSchritteUndBehaeltTeile`: „Kraft zu Hause“ einspeisen, Programm im Editor öffnen, Schrittzahl 12 sichtbar, kein Teilname in der Liste; schließen ohne Änderung; starten; Rundenzeile zeigt weiter „Aufwärmen · Runde 1 / 1“.
9. **Rücknahme** (AC-8), `WorkoutTeileUITests/testRuecknahmeEntferntProgramm`: Programm einspeisen, dann die Rücknahme-Lieferung derselben `itemId` (nach dem Muster in `ClaudeSpeichernUITests`); Zeile verschwindet. Meldet der Test, dass der Leser die Rücknahme nicht kennt, ist das ein Befund und kein Grund, den Test zu biegen.

10. **Abschluss** (AC-9): Abschluss-Prüfung des Workflows: Unit-Suite und die UI-Tests dieses Schritts grün mit `Executed N tests` (N ≥ 1) je Protokoll; Zeilenzählung des App-Codes höchstens 250.

Zum roten Stand: Test 1, 3, 4, 5, 6, 8 sind vor der Umsetzung rot (Lieferung wird verworfen, Dienst lehnt ab); Test 7 und 9 (Rücknahme: erst Programm mit Teilen liefern, das scheitert heute) werden im Beleg einzeln ausgewiesen.

## Nicht im Umfang

- Keine Anlege- oder Bearbeiten-Oberfläche für Teile (ADR 0002, K7; „Claude konfiguriert, die App spielt ab“).
- Kein Löschweg in der App für gelieferte Programme: gehört zu S3, #210.
- Kein Umbau des Workout-Abspielers auf `FlowSpec`/`FlowCursor` (Variante C).
- Kein Hinweis „von Claude“ in der App (PO 2026-11-30); die Herkunft bleibt intern.
- Keine Rückmeldung von Teilen, `reps` und `bothSides` im `TranscriptBuilder` (Folgearbeit, siehe Entscheidung 9).
- Keine Änderung an Standardprogrammen, Watch, Widget oder der Live-Activity-Darstellung.

## Verworfene Varianten

- **B: echtes Teil-Modell im Abspieler** (Index Teil/Runde/Schritt, etwa 25 Stellen im Abspieler, 220 bis 300 Zeilen App-Code, Rundreise von `parts` im Editor nötig). Verworfen: sprengt die 250 Zeilen oder liegt knapp daran, Risiko für Bestandsprogramme (K6) mittel bis hoch, und die einzige sichtbare Wirkung ist dieselbe Rundenzeile. B wird erst nötig, wenn Teile im Editor sichtbar werden sollen; K7 schließt das aus.
- **C: Abspieler auf FlowSpec/FlowCursor umstellen** (350 und mehr Zeilen, ganzer Abspieler betroffen). Verworfen: nicht in einer Runde zu liefern, hohes Risiko für den Bestand, kein Gewinn für die Lieferfähigkeit.
- **A (gewählt):** etwa 135 Zeilen, eine Stelle im Abspieler (Rundentext), flache Programme unverändert.

## Seiteneffekte

- **Keine neuen Berechtigungen**, keine Änderung an Info.plist oder Entitlements.
- **Keine `@AppStorage`-Schlüssel geändert.** Programme liegen als JSON in `UserDefaults` (`workoutProgramSets`); die drei Marken sind neue optionale Felder (`decodeIfPresent`, nur bei Wert kodiert), Alt-Daten bleiben gültig.
- **Keine SwiftData-Migration**, kein neues `TrackerSchemaVn`.
- **Dienst:** der Umschlag `/2` erscheint nur bei neuen Feldern; alle heutigen Lieferungen bleiben `/1` und verhalten sich gleich. Der Header `X-Delivery-Formats: 1,2` ändert für eine App ohne `/2`-Lieferungen nichts.
- **Texttabelle:** ein neuer Schlüssel in `Localizable.xcstrings`; keine Audio-Dateien.
- Live Activity, Ansage, „Als Nächstes“ und Health-Eintrag lesen die flache Phasenfolge und ändern sich nicht.

## Offene Punkte

Keine an den PO. Am Code geprüft (2026-12-05):

- Der App-Leser prüft die Formatfassung nicht (`format` wird nur gelesen); `/2` braucht dort keine eigene Freischaltung.
- Der Leser kennt die Rücknahme (`case "withdrawal"`), AC-8 braucht voraussichtlich keinen App-Code.
- `Contracts/schema/delivery-v1.schema.json` führt Programm-Felder und wird ergänzt.

## Dependencies

| Richtung | Issue | Art |
|---|---|---|
| Vorgänger | #215 (S0, Vertrag) | gemergt (Commit 850aee9); S1 schreibt ihn fort |
| Vorgänger | G19 #179 (Fassungsabgleich im Dienst) | vorhanden |
| Vorgänger | G5 #165, G6 #166, G9 #169 | gebaut |
| Nachfolger | S2 bis S11 (#180, #210, #211, #212, #173, #175, #213, #177, #178, #202) | nutzen die gleiche Fassung `/2` |
| Folgearbeit | Rückmeldung von Teilen, `reps`, `bothSides` im `TranscriptBuilder` | wird dem PO beim Abschluss von #193 als Befund genannt; Issue erst nach seinem Ja |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002 (keine neue ADR). Variante A ändert kein Speichermodell außer drei optionalen Feldern an der Phase und kippt keine Entscheidung. ADR 0002 verlangt einen festen Rahmen je Bereich, kein bestimmtes Speichermodell; der Nachtrag 2026-12 (Vertrag lebt im Repo, je Schritt fortgeschrieben) gilt.

## Definition of Done

- [ ] Alle Tests aus dem Test Plan grün, mit `Executed N tests` (N ≥ 1) belegt; bestehende Unit- und UI-Suiten unverändert grün (auch `WorkoutRepsUITests`, `WorkoutSidesUITests`, `LiveActivityStepUITests`)
- [ ] Dienst-Tests grün (`node --test --test-concurrency=4`), `Scripts/test-vertrag.sh` Exit 0
- [ ] App-Code höchstens fünf Dateien und höchstens 250 Zeilen (Testcode, Dienst und Vertrag zählen nicht)
- [ ] Die App im Simulator gestartet, „Kraft zu Hause“ per Lieferung eingespielt und durchgespielt (registrierter Durchlauf, Stand der Änderung)
- [ ] `DOCS/vertrag/lieferformat.md` und `felder.json` im selben Änderungssatz fortgeschrieben; `CLAUDE.md` (App-Ordner) um die Teile-Marken ergänzt
- [ ] Issue #193 mit Beleg aktualisiert und geschlossen; Befund „Rückmeldung von Teilen“ dem PO genannt

## Changelog

- 2026-12-05: Initial spec created (Workflow feat-193-workout-teile, Issue #193)
- 2026-12-05: Überschrift „Akzeptanzkriterien“ in „Acceptance Criteria“ umbenannt, weil das Edit-Gate der Umsetzung nur diese Überschrift erkennt; Inhalt der AC unverändert.
