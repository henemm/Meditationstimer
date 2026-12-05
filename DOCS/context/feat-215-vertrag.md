# Kontext: #215 S0 Vertrag der Beschreibungen (Epic #160)

## Request Summary

Ein Lieferformat für alle drei Bereiche (Meditation, Workout, Gewohnheiten) einmal festlegen, bevor S1 bis S11 App-Code
bauen: Vertragsseite `DOCS/vertrag/lieferformat.md`, Beispieldateien je Bereich (inkl. der elf Lieferproben), ein Test im
Dienst, Nachtrag in ADR 0002, Hinweis in `CLAUDE.md`, Prüfskript `Scripts/test-vertrag.sh`. Kein App-Code. Die sechs
Tech-Lead-Entscheidungen im Issue sind gesetzt, AC-1 bis AC-10 bindend.

## Ziel vor Ticket (Regel PO 05.12.2026)

- Bereich: alle drei (Querschnitt), Baustein: die Beschreibung selbst (Vertrag), kein Rahmen-Baustein.
- Was die App schon kann: Format v1/v2 mit Versionsabgleich (#179, `X-Delivery-Formats`), Prüfer `Contracts/validator`,
  Werkzeuge `program_create`, `breath_create`, `tracker_create`, `challenge_create`, `reminder_create`, `item_update`,
  `item_withdraw`; Bauplan `forms` wird aus dem Schema abgeleitet.
- Echter Unterschied: Es gibt keine gemeinsame Schreibweise für die **neuen** Bausteine der ADR 0002 (Teile, Abschnitte,
  Stille, Glocken, Satz, Skala, Rhythmus …). Ohne sie erfinden parallele Sitzungen eigene Namen. Kein Einzelfall, wird gebaut.
- Von Claude lieferbar: nein (der Schritt baut keine Fähigkeit, laut Issue).

## Related Files

| Datei | Rolle |
|---|---|
| `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` | Bausteine je Bereich (Abschnitt „Entscheidung“), A-2/A-3, Satz „Werkzeugzuschnitt je Schritt“ (wird abgelöst) |
| `openspec/specs/integrations/claude-lieferformat.md` | Bestehende Spec Format v1/v2, Beispielsatz-Form (`description`, `context`, `delivery`, `expected`) |
| `Contracts/schema/delivery-v1.schema.json` | Felder heute: exercise, program(+step), breath, reminder(+target), challenge(+stage, impulse, goal), tracker(+level), withdrawal |
| `Contracts/validator/src/index.ts` | `FORMATS = [/1, /2]`; v2 nimmt heute dieselben Felder wie v1 |
| `Contracts/validator/test/helpers.ts` (`loadExamples`) | liest **nur** `Contracts/deliveries/valid` und `invalid`, nicht rekursiv |
| `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift`, `ClaudeApplyTests.swift` | lesen ebenfalls nur `Contracts/deliveries/valid` |
| `server/src/write-tools.ts` | `createItem`: Umschlag `hhhaven.delivery/1`, Prüfung durch `validateDelivery`, ablegen; Ablehnung = String |
| `server/src/mcp.ts` | Werkzeug-Eingaben `z.looseObject` (unbekannte Felder gehen durch bis zum Prüfer) |
| `server/test/mcp-client.ts`, `server/test/db.ts` | Testmuster: MCP-Client gegen echtes Postgres (`DATABASE_URL`), je Test eigenes Schema |
| `server/scripts/test-local.sh` | lokaler Lauf mit Wegwerf-Postgres (Homebrew vorhanden) |
| `.github/workflows/server.yml` | CI des Dienstes; Pfadfilter enthält `Contracts/deliveries/**` **nicht**; Checkout flach (kein `origin/main`) |
| `Scripts/test-konzept-209.sh` | Muster für Prüfskripte (Bash 3.2, `ROOT`, `ONLY`, `KEEP_GOING`, md-Abschnitte) |
| `Meditationstimer iOS/CLAUDE.md` | App-Namen der gebauten Bausteine: `sections`, `untilTap`, `reps`, `bothSides`, `display` (circle), `bellEveryMinutes`, Impulse `kind: question` |

## Existing Patterns

- Beispieldatei-Form unter `Contracts/deliveries/` (`description` + Nutzlast + Erwartung); hier neue Unterordner-Form für Vertragsbeispiele.
- Neue Felder nur mit neuer Formatfassung; v2 ist offen bis zum ersten App-Release, das v2 liest (#179). Damit trägt v2 alle Ergänzungen von S1–S11.
- Werkzeug-Eingabe = Felder des Eintrags ohne `kind`/`itemId`/`revision`, dazu `why`, optional `package`.
- Challenge-`startDate` muss zwischen gestern und +30 Tagen liegen → Testdaten setzen ihn relativ (Muster `day(1)` in `mcp-challenge.test.ts`).

## Analyse-Befunde (kombiniert, Summe 2)

1. **Ort der Beispiele:** `Contracts/deliveries/vertrag/` (Unterordner am vorhandenen Ort). Prüfer- und Swift-Tests lesen nur
   `valid/`/`invalid/` → nichts bricht; zukünftige Felder würden dort als `FIELD_UNKNOWN` scheitern, deshalb nicht in `valid/`.
2. **Gewohnheiten sind heute zu einem guten Teil lieferbar:** `challenge_create` kann schon Stufen nacheinander (1–6, ≤ 90 Tage,
   Impuls je Tag) und „füllt sich selbst“ (`content.type goal`: Minuten Meditation/Workout oder Tracker). Die Lieferproben von
   S3 („Handy beim Essen weg“), S7 („Dehnen einführen“) und S8 („Meditation einüben“) nimmt das Werkzeug heute schon an.
   Das ist ein Hinweis für „Ziel vor Ticket“ bei S7/S8 (Abgleich Karte vs. Challenge), wird am Issue gemeldet, hier nicht entschieden.
3. **Meditation:** Kein Meditations-Werkzeug vorhanden. Entscheidung im Vertrag: `breath_create` wird um `sections` erweitert
   (eine Art = eine Liste „Meditationen“, wie vom PO gewählt; die App kennt `sections` am Atem-Preset schon). Alternative: neues
   `meditation_create` (Art `meditation`) – verworfen, weil zwei Arten zwei Listen nahelegen und Decision 2 ein neues Werkzeug nur bei Beleg erlaubt.
4. **Workout:** `program_create` wird um `parts` (Teil mit `name`, `rounds`, `steps`) und am Schritt um `reps`, `bothSides` erweitert (App-Namen aus G5/G6).
5. **Gemeinsame Begriffe** übernehmen die App-Namen, wo es sie gibt (`reps`, `bothSides`, `untilTap`); Bestand behält seine Namen
   (`workSeconds`, `minutes`, `days`, `title`) – Nur Ergänzen.
6. **Test-Anbindung:** Test ruft die Werkzeuge über den MCP-Client gegen Postgres; Kennzeichen `deliverableToday` wird in beide
   Richtungen geprüft (ja → angenommen, nein → heute abgelehnt), damit es ehrlich bleibt, bis ein Schritt es umlegt.
7. **CI:** Pfadfilter von `server.yml` um `Contracts/deliveries/**` und `DOCS/vertrag/**` ergänzen, sonst läuft der neue Test bei
   reinen Beispieländerungen nicht. Git-Vergleich (AC-6 „nicht abgeschwächt“, AC-9) gehört ins Skript, weil der CI-Checkout flach ist.

## Dependencies / Dependents

- Abhängig: keine (S0). Dependents: S1 #193 startet erst nach Merge; alle Schritte schreiben den Vertrag fort.
- Parallel: S3 #210 (ändert das Format nicht).

## Risks

- Felder für spätere Schritte zu früh festzurren (verworfene Alternative c) → Vertrag sagt ausdrücklich: Namen und Bausteine
  fest, Grenzen und Einzelheiten schärft der jeweilige Schritt.
- Zeitabhängige Beispiele (Challenge-Startdatum) → Test setzt `startDate` relativ.
- AC-6 „Derselbe Test“: node-Test belegt Annahme der heutigen Beispiele; „nicht abgeschwächt“ (Git) prüft das Skript.

## Analysis

**Type:** Feature (Dokument, Beispieldateien, Test, Prüfskript; kein App-Code). Von Claude lieferbar: nein (laut Issue).

### Affected Files

| Datei | Change Type | Zweck |
|---|---|---|
| `DOCS/vertrag/lieferformat.md` | CREATE | Vertrag: Regeln, Gemeinsame Begriffe, Meditation, Workout, Gewohnheiten, Erinnerung, Löschen und Beenden; nennt den Ort der Beispiele |
| `DOCS/vertrag/felder.json` | CREATE | maschinenlesbare Feldliste (Bestand + neu, je Feld Bereich und Schritt); Test prüft Rückbezug ins Dokument |
| `Contracts/deliveries/vertrag/*.json` | CREATE | elf Lieferproben S1–S11 plus so viele, dass je Bereich ≥ 3 vorliegen |
| `server/test/vertrag.test.ts` | CREATE | liest jede Beispieldatei, ruft das Werkzeug per MCP-Client, prüft Feldnamen gegen `felder.json`, nimmt `Contracts/deliveries/valid` weiter an |
| `Scripts/test-vertrag.sh` | CREATE | AC-1 bis AC-4, AC-7 bis AC-9, Git-Teil von AC-6; Schalter `ROOT`, `BASE`, `ONLY`, `KEEP_GOING` |
| `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` | MODIFY | Nachtrag 2026-12, Satz Z. 81 und A-3 (Z. 82) als abgelöst/entschieden markiert |
| `CLAUDE.md` | MODIFY | ≤ 2 Zeilen im Absatz „Inhaltsmodell“ |
| `.github/workflows/server.yml` | MODIFY | Pfadfilter `Contracts/deliveries/**`, `DOCS/vertrag/**` (beide Blöcke) |

Unverändert: `server/src/**`, `Contracts/schema/**`, `Contracts/validator/**`, `Contracts/deliveries/valid|invalid/**`, jede Swift-Datei.

### Scope / Risk

- 4 neue Dateien + ≥ 11 JSON, 3 geänderte; App-Code 0 Zeilen. Geschätzt: Dokument 200–260, Test 150, Skript 150, ADR 40.
- Risiko niedrig: nichts am Laufzeitverhalten; Unterordner `vertrag/` wird von keinem Leser erfasst (alle lesen nur `valid/`/`invalid/`, pbxproj kennt `Contracts` nicht).

### Technical Approach (entschieden)

1. **Form der Beispieldatei (Variante A):** `{description, formatVersion: 2, step: "S1".."S11", area: meditation|workout|habits, tool, deliverableToday, newFields: [...], input: {…}}`. `input` ist die Werkzeug-Eingabe (ohne kind/itemId/revision, mit `why`). Verworfen: ganze Lieferung mit Umschlag (Claude schreibt keine Umschläge), beides (driftet).
2. **`deliverableToday` in beide Richtungen:** true → Werkzeug nimmt an (`state: waiting`); false → Ablehnung, deren Text jedes Feld aus `newFields` als „nicht vorgesehen“ nennt (kein anderer Fehler). Kein Beispiel wird passend gebogen.
3. **Feldnamen maschinell:** `felder.json` ist die Liste; Test prüft (a) jeder Schlüssel jeder `input`-Nutzlast (rekursiv) steht darin, (b) jeder Eintrag steht als Backtick-Wort in `lieferformat.md`. Verworfen: Markdown-Tabelle parsen (fragil).
4. **AC-2, echte Feldnamen, kein Muster:** Dauer `seconds`, Wiederholungen `reps`, Seitenwechsel `bothSides`, Name `name`, Kennung `itemId`, Text `text`, Erinnerung `reminder`, Rhythmus `rhythm`. Bestandsnamen (`workSeconds`, `restSeconds`, `inhaleSeconds` …, `minutes`, `days`, `title`, `message`) bleiben gültig und stehen in einer eigenen Liste „Bestand“ unter der Tabelle (Nur Ergänzen).
5. **Werkzeuge:** Meditation → `breath_create` + `sections` (Stille/Atem, `seconds` oder `untilTap`, `bell`, `text`), `display`, `endGong`; Workout → `program_create` + `parts` (name, rounds, steps) und Schritt `reps`, `bothSides`; Gewohnheiten → `challenge_create`/`tracker_create` (Antwort, Erfüllt-Regel, `rhythm`, Verlauf, Text des Tages); Erinnerung → `reminder_create` mit Ziel = Inhalt; Löschen/Beenden → `item_withdraw`. Kein neues Werkzeug.
6. **S11:** `newFields: ["sections", "display"]` (Felder von S2, Spec-Validierung 2026-12-05), lieferbar erst mit S2 (trägt dieselben Felder wie „Wim-Hof-Runden“); Dokument sagt, dass S11 nichts am Format braucht.
7. **S3/S7/S8** stehen als `deliverableToday: true`; Meldung an den Issues #175/#213 (Abgleich Karte gegen Challenge), keine Entscheidung hier.
8. **Git-Prüfungen im Skript:** AC-9 (`git diff --name-only $BASE...HEAD`) und AC-6-Teil (unter `server/test/` nur neue Dateien, keine geänderten). Fehlt `$BASE`: FAIL mit Grund, nie stilles Grün; CI ruft das Skript nicht auf (flacher Checkout), es läuft lokal und im Beleg.
9. **Gegenprobe AC-10:** über `ROOT` gegen eine Kopie (Datei entfernt, Begriffszeile entfernt), Ausgabe im Beleg.
10. **Formatfassung:** Dokument sagt offen, dass der Dienst heute `/1` schreibt und der Prüfer `/1` und `/2` gleich behandelt; neue Felder gehören zu `/2`.

### Dependencies

- Test braucht Postgres (`DATABASE_URL`); lokal `server/scripts/test-local.sh` (Postgres 18 per Homebrew, node 26 vorhanden), CI `server.yml`.
- Challenge-`startDate` wird im Test relativ gesetzt (Platzhalter in der Datei).

### Open Questions

keine an den PO. AC-4-Ort: Issue-Zusatz gilt (`Contracts/deliveries/vertrag/`), wird im Beleg ausgewiesen.

## Stand der Spec-Phase (Übergabe 2026-12-05)

- Spec liegt vor und ist gegen den Wortlaut des Issues berichtigt: `DOCS/specs/features/feature-215-vertrag-lieferformat.md` (`spec_file` gesetzt). **Nicht neu schreiben.**
- Offen in `/30-write-spec`: Step 3 (spec-validator), Step 3b (po-briefer → `DOCS/briefings/feat-215-vertrag.md`, `set-briefing`), Step 4b (`auto-approve`).
- Auftrag des PO (Zusatz): #215 ohne Halt zwischen den Phasen bis in den Hauptstand und Schließen von #215; AC-1 bis AC-10 bindend; kein App-Code; PO nur zu echten Produktfragen per AskUserQuestion. Befund S3/S7/S8 („heute schon lieferbar“) an #175 und #213 als Kommentar melden. Nach Abschluss S1 #193 in frischer Sitzung mit `--model opus` in eigenem Worktree starten (Start-Regel Epic #160). Tab `wC:t1B` nicht schließen.
- Am Prüfer geprüft: unbekanntes Feld → „… ist im Format nicht vorgesehen.“, fehlendes → „… fehlt, ist aber Pflicht.“; bekannte Unterobjekte (Schritt, Ziel, Stufe) werden auf unbekannte Felder geprüft, in unbekannte Felder geht er nicht hinein.
