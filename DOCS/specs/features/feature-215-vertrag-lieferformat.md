---
entity_id: feature-215-vertrag-lieferformat
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
workflow: feat-215-vertrag
issue: 215
parent: epic-160-inhaltsmodell-umbau
---

# S0 Vertrag der Beschreibungen: ein Lieferformat für alle drei Bereiche (#215)

## Approval

- [ ] Approved

## Zusammenfassung

**Von Claude lieferbar: nein.** Dieser Schritt baut keine Fähigkeit, sondern legt einmal fest, wie Claude Inhalte in den drei Bereichen (Meditation, Workout, Gewohnheiten) beschreibt. Danach bauen S1 bis S11 gegen dieselben Namen, und parallele Sitzungen erfinden keine eigenen. Es gibt kein App-Code und keine Änderung am Dienst: nur eine Vertragsseite, eine Feldliste, 13 Beispieldateien, ein Test im Dienst, ein Prüfskript, ein Nachtrag in der ADR 0002 und zwei Zeilen in der `CLAUDE.md`.

## Purpose

Ohne gemeinsame Schreibweise für die neuen Bausteine der ADR 0002 (Teile, Abschnitte, Stille, Glocken, Satz, Skala, Rhythmus) würde jeder Schritt eigene Feldnamen wählen. Der Vertrag legt Namen und Bausteine fest; Grenzen und Einzelheiten schärft der jeweilige Schritt. Ein Test hält das Dokument, die Feldliste und die Beispiele zusammen und sagt je Beispiel ehrlich, ob der Dienst es heute annimmt.

## Source

- Kontext und Analyse (maßgeblich, Entscheidungen 1 bis 10): `DOCS/context/feat-215-vertrag.md`
- Entscheidung: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (Bausteine je Bereich; Konsequenzen Z. 80 bis 82 mit Satz zum Werkzeugzuschnitt, A-2, A-3)
- Bestehendes Format: `openspec/specs/integrations/claude-lieferformat.md`, `Contracts/schema/delivery-v1.schema.json`, `DOCS/specs/features/feature-179-lieferformat-v2.md`
- Entwurfsseite (Beispiele je Bereich): `DOCS/artifacts/konzept-160-app-nach-umbau/index.html`
- Schritte und Lieferproben: `DOCS/specs/features/konzept-209-app-nach-umbau.md` (Tabelle 2) und die Issues #193, #180, #210, #211, #212, #173, #175, #213, #177, #178, #202

## Ziel vor Ticket

- **Bereich:** alle drei (Querschnitt). **Baustein:** die Beschreibung selbst, kein Rahmen-Baustein.
- **Was die App und der Dienst schon können:** Format v1/v2 mit Versionsabgleich (#179, Header `X-Delivery-Formats`), Prüfer `Contracts/validator`, die Werkzeuge `program_create`, `breath_create`, `tracker_create`, `challenge_create`, `reminder_create`, `item_update`, `item_withdraw`, Bauplan `forms` aus dem Schema. `challenge_create` nimmt schon Stufen (1 bis 6, bis 90 Tage, Impuls je Tag) und Ziel-Stufen, die sich selbst füllen.
- **Echter Unterschied:** Für die neuen Bausteine gibt es keine gemeinsame Schreibweise. Kein Einzelfall und keine Kosmetik, sondern die Grundlage aller elf Schritte.

## Entscheidungen des Tech Leads (Issue #215, wörtlich, bindend)

1. **Ein Lieferformat für alle drei Bereiche.** Grundlage ist das vorhandene Format v2 mit Versionsabgleich (#179). Kein zweites Format daneben.
2. **Vorhandene Werkzeuge des Dienstes werden erweitert** (`program_create`, `breath_create`, `tracker_create`, `challenge_create`, `reminder_create`, `item_update`, `item_withdraw`). Kein Sammelwerkzeug für alles. Ein neues Werkzeug nur, wenn die Analyse belegt, dass kein vorhandenes den Rahmen trägt, und dann höchstens eines je Bereich.
3. **Nur Ergänzen, nie Brechen:** Neue Felder sind optional. Jede heute gültige Lieferung bleibt gültig und verhält sich gleich. Unbekannte Felder und unbekannte Aufzählungswerte bringen die App nicht zum Absturz (Dekodier-Fallback), sie meldet ihre Fassung, und der Dienst liefert nur, was die Fassung der App abspielen kann.
4. **Gleiche Dinge heißen überall gleich:** ein Feldname und eine Einheit je Begriff (Dauer, Wiederholungen, Seitenwechsel, Name, Kennung, Text, Erinnerung, Rhythmus) in allen drei Bereichen.
5. **Die festen Regeln der ADR 0001 gelten weiter** (Annahme A-3 der ADR 0002 wird zur Entscheidung): Bestand und Kennungen unverändert, kein Tracker-Schema ohne neue `TrackerSchemaVn`, höchstens sechs Erinnerungen von Claude, höchstens zwei neue Gewohnheiten gleichzeitig, Challenge höchstens 90 Tage, kein Leistungsdruck, Claude startet nichts und trägt nichts ein.
6. **Der Vertrag lebt im Repo und wird je Schritt fortgeschrieben:** Jeder Schritt S1 bis S11 ergänzt seine Felder und Beispiele im selben Änderungssatz wie den Code.

Verworfene Alternativen (Issue, wörtlich): (a) Format je Schritt entscheiden, wie in der ADR 0002 vorgesehen: bei parallelen Sitzungen entstehen abweichende Schreibweisen. (b) Ein neues Ablauf-Werkzeug für alle Bereiche: bricht die vorhandenen Werkzeuge und deren Bauplan (`forms`) ohne Gewinn. (c) Das ganze Format für alle elf Schritte jetzt fertig entwerfen: zu viel auf Vorrat, Einzelheiten zeigen sich erst im Schritt.

## Entscheidungen der Analyse (Umsetzung der sechs Entscheidungen)

Quelle: Abschnitt „Analysis“ in `DOCS/context/feat-215-vertrag.md` (Nr. 1 bis 10).

1. **Beispieldatei (Variante A):** `{description, formatVersion, step, area, tool, deliverableToday, newFields, input}`; `input` ist die Werkzeug-Eingabe ohne `kind`, `itemId`, `revision`, mit `why`.
2. **`deliverableToday` in beide Richtungen:** `true` heißt, das Werkzeug nimmt an (Antwort `state: waiting`); `false` heißt, es lehnt ab, und der Text nennt jedes Feld aus `newFields` als „nicht vorgesehen“. Kein Beispiel wird passend gebogen.
3. **Feldnamen maschinell:** `DOCS/vertrag/felder.json` ist die Liste. Zwei Prüfungen: jeder Schlüssel jeder `input`-Nutzlast steht darin (rekursiv), und jeder Eintrag steht als Backtick-Wort in `lieferformat.md`.
4. **Gemeinsame Begriffe mit echten Feldnamen:** `seconds`, `reps`, `bothSides`, `name`, `itemId`, `text`, `reminder`, `rhythm`. Bestandsnamen bleiben gültig (Nur Ergänzen).
5. **Kein neues Werkzeug nötig** (Beleg für Entscheidung 2): Meditation über `breath_create` mit `sections`, Workout über `program_create` mit `parts`, Gewohnheiten über `challenge_create` und `tracker_create`, Erinnerung über `reminder_create`, Löschen und Beenden über `item_withdraw`. Geprüfte Alternative `meditation_create` verworfen: zwei Arten legen zwei Listen nahe, der PO hat eine Liste „Meditationen“ gewählt.
6. **S11** führt kein eigenes Feld ein; seine Probe nutzt die Felder von S2, deshalb `newFields: ["sections", "display"]` (wie S2, Regel „newFields“ unten), lieferbar erst, wenn S2 die Abschnitte kann.
7. **S3, S7, S8** stehen als `deliverableToday: true`; Meldung an #175 und #213 (Abgleich Karte gegen Challenge), keine Entscheidung hier.
8. **Git-Prüfungen im Skript** (flacher CI-Checkout kennt `origin/main` nicht): AC-9 und der Git-Teil von AC-6. Fehlt `$BASE`, ist das ein FAIL mit Grund.
9. **Gegenprobe über `ROOT`** gegen eine Kopie, Ausgabe im Beleg.
10. **Formatfassung:** Der Dienst schreibt heute `hhhaven.delivery/1`; der Prüfer behandelt `/1` und `/2` gleich. Neue Felder gehören zu `/2` (offen bis zum ersten App-Release, das `/2` liest, #179).

Weitere geprüfte Varianten: ganze Lieferung mit Umschlag in der Beispieldatei (Claude schreibt keine Umschläge), Markdown-Tabellen parsen statt `felder.json` (fragil).

## Scope

### Affected Files

| Datei | Change Type | Zweck |
|---|---|---|
| `DOCS/vertrag/lieferformat.md` | CREATE | Vertragsseite (Inhalt unten) |
| `DOCS/vertrag/felder.json` | CREATE | maschinenlesbare Feldliste |
| `Contracts/deliveries/vertrag/*.json` | CREATE | 13 Beispieldateien (11 Lieferproben, 2 Zusatzbeispiele) |
| `server/test/vertrag.test.ts` | CREATE | Test im Dienst (Testcode, zählt nicht zum Zeilenlimit) |
| `Scripts/test-vertrag.sh` | CREATE | Prüfskript (Testcode) |
| `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` | MODIFY | Nachtrag; Satz zum Werkzeugzuschnitt (Z. 81) als abgelöst, A-3 (Z. 82) als entschieden markiert |
| `CLAUDE.md` | MODIFY | zwei Zeilen im Absatz „Inhaltsmodell“ |
| `.github/workflows/server.yml` | MODIFY | Pfadfilter in beiden Blöcken |

Ausdrücklich unverändert: jede Swift-Datei und `Meditationstimer iOS/`, `server/src/**`, `Contracts/schema/**`, `Contracts/validator/**`, `Contracts/deliveries/valid/**` und `invalid/**`, `LeanHealthTimerTests/**`, `LeanHealthTimerUITests/**`.

### Estimated Changes

| Art | Dateien | Zeilen (geschätzt) |
|---|---|---|
| App-Code (Swift, `server/src/`) | 0 | 0 |
| Dokumente (`lieferformat.md`, ADR-Nachtrag, `CLAUDE.md`) | 3 | etwa 300 |
| Daten (`felder.json`, 13 Beispieldateien) | 14 | etwa 340 |
| Testcode (`vertrag.test.ts`, `test-vertrag.sh`) | 2 | etwa 300 |
| CI-Konfiguration (`server.yml`) | 1 | 4 |

Zur Dateigrenze (4 bis 5 Dateien je Änderung): Die 13 Beispieldateien sind eine Datensammlung mit einer gemeinsamen Form, die AC-4 („mindestens neun, je Bereich mindestens drei, alle elf Lieferproben“) ausdrücklich verlangt; Teilen würde AC-4 in keiner Runde erfüllen. Das Zeilenlimit gilt nur für App-Code, der hier 0 ist. Deshalb eine Runde, kein Schnitt.

## Beispieldatei: genaue Form

Ort: `Contracts/deliveries/vertrag/`. Prüfer- und Swift-Tests lesen nur `valid/` und `invalid/` (nicht rekursiv); die Beispiele hier würden dort als `FIELD_UNKNOWN` scheitern und gehören deshalb nicht dorthin.

```json
{
  "description": "Kurzer Satz: was die Probe zeigt",
  "formatVersion": 2,
  "step": "S1",
  "area": "workout",
  "tool": "program_create",
  "deliverableToday": false,
  "newFields": ["parts"],
  "input": { "name": "…", "why": "…" }
}
```

Regeln:

- Genau diese acht Schlüssel, kein weiterer. `formatVersion` ist die Zahl `2`. `step` ist `"S1"` bis `"S11"`. `area` ist `meditation`, `workout` oder `habits`. `tool` ist ein Lieferwerkzeug des Dienstes (`program_create`, `breath_create`, `challenge_create`, `tracker_create`, `reminder_create`). `deliverableToday` ist ein Wahrheitswert. `newFields` ist eine Liste von Schlüsselnamen, darf leer sein.
- `input` hat kein `kind`, kein `revision` und auf oberster Ebene kein `itemId`; es hat `why` (1 bis 300 Zeichen). `itemId` darf nur innerhalb von `target` stehen (S10).
- **`newFields` führt die Schlüssel, die der heutige Prüfer als „nicht vorgesehen“ meldet.** Der Prüfer geht nicht in ein unbekanntes Feld hinein: Schlüssel unterhalb eines neuen Elternfelds (zum Beispiel `reps` unter `parts`) stehen nicht in `newFields`, wohl aber in `felder.json`. (Annahme, siehe unten.)
- **Pflichtfelder, die die neue Form ersetzt**, dürfen in `input` fehlen (`rounds` und `steps` bei `parts`, die Atemzeiten bei `sections`, `mode` bei `answer`). Die Ablehnung nennt sie dann als „fehlt, ist aber Pflicht“; das gilt nicht als anderer Fehler. Meldet der Prüfer bei einer Probe einen dritten Fehler (Typ, Länge, Bezug, Kombinationsregel), wird die Probe um Bestandsfelder ergänzt, bis nur diese zwei Meldungsarten bleiben; neue Felder werden dafür nie entfernt oder umbenannt.
- **Platzhalter für das Startdatum:** Ein Wert genau der Form `"+N"` (N von 0 bis 30, Regex `^\+[0-9]{1,2}$`) unter dem Schlüssel `startDate` ersetzt der Test durch das UTC-Kalenderdatum „heute plus N Tage“ (`new Date(Date.now() + N * 86400000).toISOString().slice(0, 10)`, wie `day(offset)` in `mcp-challenge.test.ts`). Ein echtes Datum in `startDate` einer Beispieldatei ist ein Fehler, weil es altert. In den Beispielen steht `"+1"`.
- **Dateinamen:** Lieferproben heißen `s<N>-<name>.json` (N von 1 bis 11, je genau eine). Zusatzbeispiele heißen `zusatz-s<N>-<name>.json`; ihr `step` nennt den Schritt, zu dem sie gehören. Zusatzbeispiele zählen für die Mindestzahl je Bereich, aber nicht als Lieferprobe.

## Die 13 Beispieldateien

Die Kennungen `builtin.*` stammen aus `Contracts/catalog/builtin-exercises.json`. Alle Texte sind Deutsch, Namen höchstens 40 Zeichen.

| Datei | Schritt | Bereich | Werkzeug | deliverableToday | newFields |
|---|---|---|---|---|---|
| `s1-kraft-zu-hause.json` | S1 | workout | `program_create` | false | `parts` |
| `zusatz-s1-tabata-klassisch.json` | S1 (zusätzliches Beispiel) | workout | `program_create` | true | leer |
| `zusatz-s1-huefte-oeffnen.json` | S1 (zusätzliches Beispiel) | workout | `program_create` | false | `bothSides` |
| `s2-wim-hof-runden.json` | S2 | meditation | `breath_create` | false | `sections`, `display` |
| `s3-handy-beim-essen-weg.json` | S3 | habits | `challenge_create` | true | leer |
| `s4-zazen-25.json` | S4 | meditation | `breath_create` | false | `sections`, `endGong` |
| `s5-koerperreise-am-abend.json` | S5 | meditation | `breath_create` | false | `sections`, `endGong` |
| `s6-schlaf-check.json` | S6 | habits | `tracker_create` | false | `answer`, `text`, `fulfilled` |
| `s7-dehnen-einfuehren.json` | S7 | habits | `challenge_create` | true | leer |
| `s8-meditation-einueben.json` | S8 | habits | `challenge_create` | true | leer |
| `s9-kraft-dreimal-die-woche.json` | S9 | habits | `tracker_create` | false | `answer`, `rhythm` |
| `s10-zazen-25-erinnerung.json` | S10 | meditation | `reminder_create` | false | `itemId` |
| `s11-wim-hof-sperrbildschirm.json` | S11 | meditation | `breath_create` | false | `sections`, `display` |

Je Bereich: Meditation 5 (S2, S4, S5, S10, S11), Workout 3 (S1 und zwei Zusatzbeispiele aus der Entwurfsseite: „Tabata klassisch“, „Hüfte öffnen“), Gewohnheiten 5 (S3, S6, S7, S8, S9). S10 zählt zum Bereich des Ziels (Zazen 25, Meditation). S3, S7, S8 sind heute lieferbar, weil `challenge_create` Impuls- und Ziel-Stufen schon kann.

### `input` je Datei

**`s1-kraft-zu-hause.json`** (Aufwärmen 1 Runde, Hauptteil 3 Runden, Ausklang 1 Runde):

```json
{ "name": "Kraft zu Hause", "symbol": "💪", "description": "Kraft ohne Geräte in drei Teilen.",
  "parts": [
    { "name": "Aufwärmen", "rounds": 1, "steps": [
      { "exerciseId": "builtin.hampelmaenner", "workSeconds": 40, "restSeconds": 10 },
      { "exerciseId": "builtin.hueftkreisen", "workSeconds": 30, "restSeconds": 0 } ] },
    { "name": "Hauptteil", "rounds": 3, "steps": [
      { "exerciseId": "builtin.liegestuetze", "reps": 12, "restSeconds": 45 },
      { "exerciseId": "builtin.kniebeugen", "reps": 15, "restSeconds": 45 },
      { "exerciseId": "builtin.umgekehrtes-rudern", "reps": 10, "bothSides": true, "restSeconds": 45 } ] },
    { "name": "Ausklang", "rounds": 1, "steps": [
      { "exerciseId": "builtin.kindspose", "workSeconds": 60, "restSeconds": 0 } ] } ],
  "why": "Kraftprogramm für zu Hause, wie besprochen." }
```

**`zusatz-s1-tabata-klassisch.json`** (nur Bestandsfelder):

```json
{ "name": "Tabata klassisch", "symbol": "🔥", "description": "Vier Runden, 20 Sekunden Arbeit, 10 Sekunden Pause.",
  "rounds": 4, "steps": [
    { "exerciseId": "builtin.burpees", "workSeconds": 20, "restSeconds": 10 },
    { "exerciseId": "builtin.mountain-climbers", "workSeconds": 20, "restSeconds": 10 } ],
  "why": "Kurzes Intervalltraining." }
```

**`zusatz-s1-huefte-oeffnen.json`** (eine Runde, Schritte mit `bothSides`; `hint` je Schritt ein Satz bis 80 Zeichen):

```json
{ "name": "Hüfte öffnen", "symbol": "🤸", "description": "Fünf Dehnungen, je Seite 45 Sekunden.",
  "rounds": 1, "steps": [
    { "exerciseId": "builtin.ausfallschritte", "workSeconds": 45, "restSeconds": 0, "bothSides": true, "hint": "Hüfte nach vorn sinken lassen." },
    { "exerciseId": "builtin.schmetterlings-dehnung", "workSeconds": 45, "restSeconds": 0, "bothSides": true, "hint": "Knie sanft sinken lassen." },
    { "exerciseId": "builtin.hueftkreisen", "workSeconds": 45, "restSeconds": 0, "bothSides": true, "hint": "Große, langsame Kreise." },
    { "exerciseId": "builtin.beinpendel", "workSeconds": 45, "restSeconds": 0, "bothSides": true, "hint": "Locker aus der Hüfte schwingen." },
    { "exerciseId": "builtin.kindspose", "workSeconds": 45, "restSeconds": 0, "bothSides": true, "hint": "Ruhig ausatmen." } ],
  "why": "Hüfte lockern, je Seite." }
```

**`s2-wim-hof-runden.json`** (30 Atemzüge, Luft anhalten bis Tippen, Einatmen und 15 Sekunden halten, 3 Runden; Darstellung Kreis):

```json
{ "name": "Wim-Hof-Runden", "symbol": "🫁", "description": "Dreißig Atemzüge, Luft anhalten, einatmen und halten.",
  "display": "circle", "rounds": 3,
  "sections": [
    { "inhaleSeconds": 2, "exhaleSeconds": 2, "rounds": 30 },
    { "untilTap": true },
    { "inhaleSeconds": 5, "holdInSeconds": 15, "exhaleSeconds": 1, "rounds": 1 } ],
  "why": "Atemfolge mit Anhalten bis Tippen." }
```

In S2 tragen die Abschnitte kein `type`: Ohne `type` ist ein Abschnitt Atem (wie die Abschnitte der App heute); `type` mit `silence` führt erst S4 ein. Der Abschnitt mit `untilTap` ist „Halten bis Tippen“.

**`s11-wim-hof-sperrbildschirm.json`:** gleiche Form und gleicher Inhalt wie S2 (`name`, `symbol`, `description`, `display`, `rounds`, `sections` mit allen drei Abschnitten), nur `why` lautet „Probe für den Sperrbildschirm.“. `newFields` ist `["sections", "display"]`: S11 führt kein eigenes Feld ein, die Probe nutzt aber die Felder von S2, die der heutige Prüfer als „nicht vorgesehen“ meldet (Regel „newFields führt die Schlüssel …“ oben). Der Dienst lehnt die Datei heute ab, bis S2 die Abschnitte kann.

**`s4-zazen-25.json`:**

```json
{ "name": "Zazen 25", "symbol": "🧘", "description": "Fünfundzwanzig Minuten sitzen, danach zwei Minuten Ausklang.",
  "endGong": true,
  "sections": [
    { "type": "silence", "title": "Sitzen", "seconds": 1500, "bell": { "atStart": true, "everyMinutes": 5 } },
    { "type": "silence", "title": "Ausklang", "seconds": 120, "bell": { "atStart": true } } ],
  "why": "Zazen mit Glocke alle fünf Minuten." }
```

**`s5-koerperreise-am-abend.json`:** `name` „Körperreise am Abend“, `symbol` „🌙“, `description` „Acht Stationen durch den Körper.“, `endGong: false`, `sections` mit acht Einträgen `{ "type": "silence", "title": <Station>, "text": <ein Satz>, "seconds": 90 }`. Stationen in dieser Reihenfolge: Füße, Unterschenkel, Oberschenkel, Becken, Bauch und Brust, Arme und Hände, Schultern und Nacken, Ganzer Körper; je Station ein eigener Satz (zum Beispiel „Spüre das Gewicht deiner Füße.“). Nur der erste Abschnitt hat `"bell": { "atStart": true, "soft": true }`. `why`: „Ruhige Körperreise zum Einschlafen.“

**`s6-schlaf-check.json`:**

```json
{ "name": "Schlaf-Check", "symbol": "😴", "type": "good",
  "text": "Wie erholt bist du aufgewacht?",
  "answer": { "type": "scale", "note": true },
  "fulfilled": { "rule": "entered" },
  "why": "Tägliche Frage nach dem Aufwachen, Skala 1 bis 5 mit freiwilliger Notiz." }
```

**`s9-kraft-dreimal-die-woche.json`:**

```json
{ "name": "Kraft dreimal die Woche", "symbol": "💪", "type": "good",
  "answer": { "type": "auto", "goal": { "type": "workout", "minutes": 15 } },
  "rhythm": { "unit": "week", "times": 3 },
  "why": "Drei Einheiten pro Woche; der Tag füllt sich nach einem Workout ab 15 Minuten." }
```

**`s3-handy-beim-essen-weg.json`:** `title` „Handy beim Essen weg“, `symbol` „📵“, `description` „Sieben Tage ohne Handy am Tisch.“, `startDate` `"+1"`, `stages`: eine Stufe `{ "days": 7, "content": { "type": "impulses", "impulses": [ … ] } }` mit genau 7 Impulsen `{ "text": "Tag n: Leg das Handy <Anlass> außer Reichweite.", "moment": "day" }`; Anlässe in dieser Reihenfolge: beim Frühstück, beim Mittagessen, beim Abendessen, beim Kaffee, beim Snack, beim Essen mit anderen, bei jeder Mahlzeit. `why`: „Eine Woche bewusst essen.“

**`s7-dehnen-einfuehren.json`:** `title` „Dehnen einführen“, `symbol` „🤸“, `description` „Drei Stufen, vom Einstieg zur Routine.“, `startDate` `"+1"`, drei Stufen mit `days` 3, 4 und 7; jede Stufe `content.type` `impulses` mit so vielen Impulsen wie Tage (Text je Tag eigener Satz, `moment` `day`, höchstens 300 Zeichen, zum Beispiel „Tag 1: Dehne eine Minute die Waden.“). `why`: „Dehnen in drei Stufen einführen.“

**`s8-meditation-einueben.json`:** `title` „Meditation einüben“, `symbol` „🌱“, `description` „Von zwei auf zehn Minuten.“, `startDate` `"+1"`, drei Ziel-Stufen: `{ "days": 7, "content": { "type": "goal", "goal": { "type": "meditation", "minutes": 2 } } }`, dann 7 Tage mit 5 Minuten, dann 14 Tage mit 10 Minuten. `why`: „Meditation schrittweise aufbauen.“

**`s10-zazen-25-erinnerung.json`:**

```json
{ "title": "Zazen 25", "message": "Zeit für Zazen 25. Ein ruhiger Moment wartet.",
  "time": "06:30", "weekdays": ["monday", "tuesday", "wednesday", "thursday", "friday"],
  "lookbackHours": 12,
  "target": { "type": "meditation", "itemId": "claude.zazen-25" },
  "why": "Erinnerung an die Meditation Zazen 25." }
```

## Inhalt von `DOCS/vertrag/lieferformat.md`

Überschrift `# Lieferformat der Beschreibungen`, danach ein Absatz mit dem Zweck und den Verweisen (Beispiele unter `Contracts/deliveries/vertrag/`, Feldliste `DOCS/vertrag/felder.json`, ADR 0002). Danach genau sieben Abschnitte mit `## ` in dieser Reihenfolge; Unterabschnitte (`### `) sind erlaubt, weitere `## ` nicht.

### Abschnitt „Regeln“ (Inhalt)

1. Neue Felder gehören zur Formatfassung 2 (`hhhaven.delivery/2`). Der Dienst schreibt heute `/1`; der Prüfer behandelt `/1` und `/2` gleich. Der Vertrag sagt offen: Was hier „neu“ heißt, nimmt der Dienst heute nicht an (siehe Spalte „heute lieferbar“).
2. **Nur Ergänzen:** Bestandsnamen und Bestandsfelder bleiben gültig und unverändert; keine Umbenennung, kein Entfernen.
3. Der Vertrag legt Namen und Bausteine fest. Grenzen, Wertebereiche und Einzelheiten schärft der jeweilige Schritt (S1 bis S11) in seiner Spec und schreibt sie hier fort.
4. Claude liefert eine Beschreibung (die Werkzeug-Eingabe), nie einen Umschlag. Dienst und Prüfer bauen den Umschlag.
5. Neue Namen werden nur hier und in `felder.json` eingeführt, nie zuerst im Code.
6. S11 braucht nichts am Format: Der Sperrbildschirm zeigt jede Meditation, ohne dass die Beschreibung etwas dazu angibt.
7. Die Beispieldateien zeigen je Schritt eine Lieferprobe; der Test im Dienst prüft, ob der Dienst sie heute annimmt (`deliverableToday`).

### Abschnitt „Gemeinsame Begriffe“

Tabelle mit den Spalten `| Begriff | Feldname | Typ | Einheit |` und genau diesen acht Zeilen:

| Begriff | Feldname | Typ | Einheit |
|---|---|---|---|
| Dauer | `seconds` | ganze Zahl | Sekunden (in neuen Abschnitten; Workout-Schritte behalten `workSeconds`) |
| Wiederholungen | `reps` | ganze Zahl | Anzahl, Ende mit „Fertig“ |
| Seitenwechsel | `bothSides` | Wahrheitswert | erst rechts, dann links |
| Name | `name` | Text | höchstens 40 Zeichen |
| Kennung | `itemId` | Text | `claude.` plus Kleinbuchstaben, Ziffern, Bindestrich |
| Text | `text` | Text | ein Satz oder eine Frage, bis 300 Zeichen |
| Erinnerung | `reminder` | Objekt mit `time`, `weekdays` | Uhrzeit `HH:MM`, englische Wochentage |
| Rhythmus | `rhythm` | Objekt mit `unit`, `times` | `unit` ist `day` oder `week`; `times` Anzahl je Woche |

Kein Feldname steht in zwei Zeilen. Darunter `### Bestand`: Liste der weiter gültigen Altnamen, je als Backtick-Wort: `workSeconds`, `restSeconds`, `exerciseId`, `hint`, `inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds`, `rounds`, `steps`, `symbol`, `description`, `title`, `message`, `time`, `weekdays`, `lookbackHours`, `target`, `type`, `breathId`, `programId`, `startDate`, `stages`, `days`, `content`, `impulses`, `moment`, `question`, `goal`, `minutes`, `trackerId`, `mode`, `levels`, `dailyGoal`, `why`, `package`. Zusatz: `reminder` gilt als Name für die Erinnerung, die mit einem Inhalt zusammen geliefert wird; S10 legt fest, an welchen Werkzeugen. Bis dahin gilt für Erinnerungen an einen bestehenden Inhalt `reminder_create` mit `target`.

### Abschnitt „Meditation“

Werkzeug `breath_create` (Bestand: `name`, `symbol`, `description`, die vier Atemzeiten und `rounds`); eine Art, eine Liste „Meditationen“. Eine Meditation ist eine Folge `sections`. Tabelle `| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |` mit genau diesen sieben Bausteinen (Namen wörtlich aus AC-3):

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Abschnitt | `sections` (Liste), je Abschnitt optional `title`, `rounds`; an der ganzen Folge `rounds`, `display` (`circle`) | `breath_create` | S2 | nein |
| Stille | `type` mit `silence` im Abschnitt | `breath_create` | S4 | nein |
| Atem | Abschnitt ohne `type` oder `type` mit `breath`; `inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds` | `breath_create` | S2 | nein (ohne Abschnitte: ja, Bestand) |
| Ende nach Zeit | `seconds` im Abschnitt | `breath_create` | S4 | nein |
| Ende auf Tippen | `untilTap` im Abschnitt | `breath_create` | S2 | nein |
| Glocken | `bell` mit `atStart`, `everyMinutes`, `soft` im Abschnitt; `endGong` an der Folge | `breath_create` | S4 | nein |
| Satz je Abschnitt | `text` im Abschnitt | `breath_create` | S5 | nein |

Namen und Begründung: `type` mit `breath` und `silence` benennt die zwei Arten wie die ADR („Stille oder Atem“) und nutzt das Wort `type`, das Ziel und Erinnerungsziel schon tragen. `untilTap` und `display` mit `circle` übernehmen die Namen der App (`BreathSection.untilTap`, `Preset.display`). `bell.everyMinutes` folgt `bellEveryMinutes` der App. `endGong` ist der Schlussgong der ADR. `seconds` und `text` sind Gemeinsame Begriffe. Der Bestandsname `rounds` bleibt. S11 (Sperrbildschirm) ändert nichts am Format und steht deshalb in keiner Zeile; seine Lieferprobe nutzt die Felder von S2.

### Abschnitt „Workout“

Werkzeug `program_create` (Bestand: `name`, `symbol`, `description`, `rounds`, `steps`). Tabelle mit genau diesen fünf Bausteinen (Namen wörtlich aus AC-3):

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Teil | `parts` (Liste) mit je `name`, `steps` | `program_create` | S1 | nein |
| Rundenzahl | `rounds` je Teil (am ganzen Programm: Bestand) | `program_create` | S1 | je Teil nein, am Programm ja |
| Schritt nach Zeit | `exerciseId`, `workSeconds`, `restSeconds`, `hint` | `program_create` | S1 | ja |
| Schritt nach Wiederholungen | `reps` statt `workSeconds`, Ende mit „Fertig“ | `program_create` | S1 | nein |
| Seitenwechsel | `bothSides` am Schritt | `program_create` | S1 | nein |

Ein Programm hat entweder `rounds` und `steps` (Bestand) oder `parts`; ein Schritt mit `reps` trägt `workSeconds` nicht. Das ist die Schärfung durch S1, hier nur als Richtung vermerkt. Workout-Schritte behalten `workSeconds` und `restSeconds` (Nur Ergänzen); der Gemeinsame Begriff `seconds` gilt für neue Zeitfelder.

### Abschnitt „Gewohnheiten“

Werkzeuge `challenge_create` (mit Stufen, Startdatum) und `tracker_create` (dauerhaft). Tabelle mit genau diesen fünf Bausteinen (Namen wörtlich aus AC-3):

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Antwort | `answer` mit `type`: fünf Arten `check` (Abschließen), `count` (Zahl), `levels` oder `scale` (Stufen oder Skala), `note` (Notiz), `auto` (füllt sich selbst, mit `goal`); Zusatz `note` (freiwillige Notiz); Bestand `mode`, `levels`, `dailyGoal` | `tracker_create` | S6 (`scale`, Notiz), S8 (`auto`) | teilweise (Bestand: Zähler, Ja/Nein, Stufen; Ziel-Stufen der Challenge) |
| Erfüllt-Regel | `fulfilled` mit `rule` (`entered`, `atLeast`, `atMost`) und `value` | `tracker_create` | S6 | nein |
| Rhythmus | `rhythm` mit `unit` (`day`, `week`), `times` | `tracker_create` | S9 | nein |
| Verlauf | dauerhaft (`tracker_create`, ohne `stages`) oder `stages` mit `days`, `content` (`challenge_create`, bis 6, höchstens 90 Tage) | `challenge_create`, `tracker_create` | S7 | ja |
| Text des Tages | keiner, `text` (immer derselbe) oder `impulses` mit `text`, `moment`, `question` (je Tag) | `tracker_create`, `challenge_create` | S6 | teilweise (`impulses` ja, `text` nein) |

Namen und Begründung: `answer` und `fulfilled` benennen die ADR-Bausteine „Antwort“ und „Erfüllt-Regel“ kurz; `scale` und `auto` sind die Antwortarten „Skala“ und „füllt sich selbst“; `auto` nutzt das Bestandsfeld `goal` (Minuten Meditation oder Workout, oder Tracker) weiter. `rhythm` mit `unit` und `times` deckt „täglich“ (`unit: day`) und „N-mal pro Woche“ (`unit: week`, `times: N`). Heute lieferbar ist, was die Beispieldateien S3, S7 und S8 zeigen (Stufen, Impulse, Ziel-Stufen); dass daraus bei S7 und S8 kein eigener App-Schritt nötig sein könnte, meldet dieser Schritt an #175 und #213, entscheidet es aber nicht.

### Abschnitt „Erinnerung“

Werkzeug `reminder_create` (Bestand: `title`, `message`, `time`, `weekdays`, `lookbackHours`, `target`). Neu ist, dass `target` mit `type` `meditation` und `itemId` genau diesen Inhalt öffnet (S10, Beispiel `s10-zazen-25-erinnerung.json`); die Auswahlliste in der App entfällt. Höchstens sechs Erinnerungen von Claude gleichzeitig (Bestand, unverändert). Der Name `reminder` für die mitgelieferte Erinnerung steht in „Gemeinsame Begriffe“.

### Abschnitt „Löschen und Beenden“

Werkzeug `item_withdraw` (Bestand: `itemId` oder `package`, `why`). Claude zieht nur eigene Lieferungen zurück und löscht nie; Löschen und Beenden in der App macht Henning (S3). Kein neues Feld.

## Inhalt von `DOCS/vertrag/felder.json`

Form: ein Objekt `{ "formatVersion": 2, "fields": [ … ] }`; jeder Eintrag `{ "name": <Schlüsselname>, "area": "common" | "meditation" | "workout" | "habits", "step": "S1".."S11" oder null, "status": "bestand" | "neu" }`. `name` kommt höchstens einmal vor. `step` ist der Schritt, der das Feld als Erster nutzt; bei `bestand` ist er `null`. Ein Bestandsname mit neuer Verwendung (`title` im Abschnitt, `type` im Abschnitt, `itemId` in `target`) bleibt `bestand`; die neue Verwendung steht in `newFields` der Beispieldatei und im Dokument.

Einträge `neu`:

| name | area | step |
|---|---|---|
| `seconds` | common | S2 |
| `reps` | common | S1 |
| `bothSides` | common | S1 |
| `text` | common | S5 |
| `reminder` | common | S10 |
| `rhythm` | habits | S9 |
| `unit`, `times` | habits | S9 |
| `parts` | workout | S1 |
| `sections` | meditation | S2 |
| `untilTap` | meditation | S2 |
| `display` | meditation | S2 |
| `bell`, `atStart`, `everyMinutes` | meditation | S4 |
| `endGong` | meditation | S4 |
| `soft` | meditation | S5 |
| `answer`, `note` | habits | S6 |
| `fulfilled`, `rule`, `value` | habits | S6 |

Einträge `bestand` (`step: null`): `name` (common), `itemId` (common), und alle Namen aus der Liste „Bestand“ oben mit passendem `area` (`rounds`, `steps`, `exerciseId`, `workSeconds`, `restSeconds`, `hint` Workout; `inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds` Meditation; `title`, `type`, `startDate`, `stages`, `days`, `content`, `impulses`, `moment`, `question`, `goal`, `minutes`, `trackerId`, `mode`, `levels`, `dailyGoal` Gewohnheiten; `message`, `time`, `weekdays`, `lookbackHours`, `target`, `breathId`, `programId`, `why`, `package`, `symbol`, `description` common). `title` im Abschnitt (S4) bleibt `bestand`.

Zwei Prüfungen (im Test, siehe unten): (a) jeder Schlüssel jedes `input` (rekursiv, durch Objekte und Listen) steht als `name` in `felder.json`; (b) jeder `name` in `felder.json` steht als Backtick-Wort (`` `name` ``) in `lieferformat.md`.

## Test `server/test/vertrag.test.ts`

Muster: `server/test/mcp-challenge.test.ts` (MCP-Client gegen echtes Postgres mit `freshPool`, `migrate`, `connect`, `call`, `json`; Konto `henning`). Je Beispieldatei ein Testfall mit eigenem Schema. Alle Testnamen deutsch und einzeln benannt:

1. **„Beispieldateien: genau die acht Schlüssel, Werte und Formen laut Spec“** (formatVersion 2, step, area, tool, Typen; `input` ohne `kind`, `revision`, ohne `itemId` auf oberster Ebene, mit `why`).
2. **„Lieferproben: S1 bis S11 je genau einmal“** (Dateien `s<N>-*.json`).
3. **„Bereiche: je Bereich mindestens drei Beispiele“** (Meditation, Workout, Gewohnheiten, Zusatzbeispiele eingerechnet).
4. **„Annahme: <Datei> wird angenommen (deliverableToday true)“**: Werkzeug über MCP rufen, `isError` false, Antwort-JSON mit `state` `waiting`.
5. **„Ablehnung: <Datei> wird abgelehnt und nennt jedes neue Feld als nicht vorgesehen (deliverableToday false)“**: `isError` true; für jeden Namen in `newFields` enthält der Text `Feld „<name>“ ist im Format nicht vorgesehen`.
6. **„Ablehnung: nur bekannte neue Felder und ersetzte Pflichtfelder“**: der Ablehnungstext enthält nur Meldungen „nicht vorgesehen“ (Feld ist `newFields` oder `neu` in `felder.json`) und „fehlt, ist aber Pflicht“; keinen Typ-, Längen-, Zeichen- oder Bezugsfehler (Texte „falschen Typ“, „länger als“, „leer“, „Bezug“).
7. **„Feldnamen: jeder Schlüssel jedes input steht in felder.json“** (rekursiv).
8. **„Rückbezug: jeder Eintrag aus felder.json steht als Backtick-Wort in lieferformat.md“**.
9. **„felder.json: Form, eindeutige Namen, gültige area, step und status“**; **„newFields: jeder Name steht in felder.json“**.
10. **„Startdatum: Platzhalter +N wird ersetzt, ein echtes Datum ist ein Fehler“**.
11. **„Ort: keine Beispieldatei liegt in valid/ oder invalid/“** (die Lieferproben stehen in `vertrag/`, Datei-Namen unterscheiden sich von denen in `valid/`).
12. **„Nur Ergänzen: jede Datei unter Contracts/deliveries/valid/ besteht validateDelivery weiter“** (`expected.valid` stimmt, wie bisher).
13. **„Nur Ergänzen: eine Auswahl heutiger Werkzeug-Eingaben wird angenommen“**: aus `valid/` je Werkzeug eine Datei, `input` = `items[0]` ohne `kind`, `itemId`, `revision`, mit `why`: `program-builtin.json` (`program_create`), `breath.json` (`breath_create`), `reminder-meditation.json` (`reminder_create`), `challenge-week.json` (`challenge_create`, `startDate` auf `+1` gesetzt), `tracker-counter.json` (`tracker_create`).

Falls ein Testfall einen Fehler im Dienst findet, wird er nicht angepasst, sondern der Beleg zeigt den Befund; die Beispieldatei wird nicht passend gebogen (Entscheidung 2).

## Prüfskript `Scripts/test-vertrag.sh`

Muster `Scripts/test-konzept-209.sh` (Bash 3.2, `set -u`, `fail`/`ok`, Prüfungen in Subshells, `md_section`, `table_cells`). Der Kopf nennt Spec und AC-Zuordnung.

Schalter:

- `ROOT`: Wurzel der Dateien (Standard Repo-Wurzel), erlaubt Läufe gegen eine Kopie.
- `BASE`: Vergleichsstand für die Git-Prüfungen (Standard `origin/main`).
- `ONLY=AC-n`: nur diese Prüfung.
- `KEEP_GOING=1`: alle Prüfungen durchlaufen, am Ende die Zahl der FAILs; Standard ist Exit 1 beim ersten Fehler.
- Exit 0 nur, wenn alle ausgewählten Prüfungen ok sind. JSON-Prüfungen nutzen `node` (nur lesen, kein Netz); fehlt `node`, ist das ein FAIL mit Grund.

Prüfungen:

- **AC-1:** `lieferformat.md` besteht; die Überschriften `## ` sind genau „Regeln“, „Gemeinsame Begriffe“, „Meditation“, „Workout“, „Gewohnheiten“, „Erinnerung“, „Löschen und Beenden“, in dieser Reihenfolge, je einmal.
- **AC-2:** Im Abschnitt „Gemeinsame Begriffe“ eine Tabelle mit Kopf `Begriff | Feldname | Typ | Einheit` und je genau einer Zeile für Dauer, Wiederholungen, Seitenwechsel, Name, Kennung, Text, Erinnerung, Rhythmus (keine weitere Zeile); die Feldnamen sind `seconds`, `reps`, `bothSides`, `name`, `itemId`, `text`, `reminder`, `rhythm`; kein Feldname steht in zwei Zeilen.
- **AC-3:** In „Meditation“, „Workout“ und „Gewohnheiten“ je eine Tabelle mit Kopf `Baustein | Felder | Werkzeug | Schritt | heute lieferbar`. Erste Zellen genau: Meditation `Abschnitt`, `Stille`, `Atem`, `Ende nach Zeit`, `Ende auf Tippen`, `Glocken`, `Satz je Abschnitt`; Workout `Teil`, `Rundenzahl`, `Schritt nach Zeit`, `Schritt nach Wiederholungen`, `Seitenwechsel`; Gewohnheiten `Antwort`, `Erfüllt-Regel`, `Rhythmus`, `Verlauf`, `Text des Tages`. Jeder der 17 Bausteine steht in genau einer Bereichstabelle (als erste Zelle im ganzen Dokument genau einmal); die Zeile „Antwort“ nennt die fünf Arten (`check`, `count`, `levels`/`scale`, `note`, `auto`); jede Zeile nennt ein Werkzeug (`…_create`) und mindestens einen Schritt `S1` bis `S11`; alle fünf Zellen sind gefüllt.
- **AC-4:** Unter `Contracts/deliveries/vertrag/` liegen mindestens neun `.json`-Dateien; jede ist gültiges JSON mit genau den acht Schlüsseln und Werten laut Form (per `node`), also mit `formatVersion` und `step`; `s1-` bis `s11-` je genau eine mit passendem `step`; je Bereich mindestens drei. `lieferformat.md` nennt den Ort `Contracts/deliveries/vertrag/`.
- **AC-5 (statischer Teil, zusätzlich zum Test):** `server/test/vertrag.test.ts` besteht; `felder.json` ist gültiges JSON mit der Form laut Spec, `name` eindeutig; jeder Eintrag steht als Backtick-Wort in `lieferformat.md`; `.github/workflows/server.yml` enthält `Contracts/deliveries/**` und `DOCS/vertrag/**` je zweimal.
- **AC-6 (Git-Teil):** `git -C "$ROOT" diff --name-status "$BASE"...HEAD` zeigt unter `server/test/` nur Zeilen mit `A`; keine geänderte oder gelöschte Datei. Fehlt `$BASE`: `FAIL` mit Grund, kein stilles Grün.
- **AC-7:** `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` enthält die Überschrift `## Nachtrag 2026-12: Lieferformat und Werkzeuge`; der Abschnitt enthält sechs nummerierte Entscheidungen, die drei verworfenen Alternativen `(a)`, `(b)`, `(c)` und den Pfad `DOCS/vertrag/lieferformat.md`; die Zeile mit „Der Werkzeugzuschnitt im Dienst“ trägt „abgelöst“; die Zeile mit „Die festen Regeln der ADR 0001 gelten weiter“ (A-3) trägt „entschieden“.
- **AC-8:** Der Absatz „Inhaltsmodell“ der `CLAUDE.md` enthält `DOCS/vertrag/lieferformat.md` und die Wörter „im selben Änderungssatz“; gegen `$BASE` kommen in `CLAUDE.md` höchstens zwei Zeilen hinzu.
- **AC-9:** `git -C "$ROOT" diff --name-only "$BASE"...HEAD` enthält keine Datei mit Endung `.swift`, `.xcstrings`, `.plist` oder `.pbxproj` und keine Datei unter `server/src/`; zusätzlich (Schärfung) keine unter `Contracts/schema/`, `Contracts/validator/`, `Contracts/deliveries/valid/`, `Contracts/deliveries/invalid/`. Fehlt `$BASE`: FAIL mit Grund.
- **AC-10:** Das Skript selbst: Exit 0 bei vollständigem Stand; die Gegenprobe läuft über `ROOT` gegen eine Kopie (siehe unten).

Gegenprobe (Ausgabe im Beleg):

1. Kopie des Arbeitsbaums; Lieferprobe `s5-…` entfernt → `ROOT=<Kopie> ONLY=AC-4` endet mit FAIL.
2. Kopie ohne die Zeile `rhythm` in „Gemeinsame Begriffe“ → AC-2 FAIL.
3. Kopie, in der ein Baustein der Meditationstabelle in „Workout“ wiederholt ist → AC-3 FAIL.
4. Kopie ohne ADR-Nachtrag → AC-7 FAIL.
5. Kopie, in der ein Name aus `felder.json` im Dokument fehlt → AC-5 FAIL.
6. `BASE=gibt-es-nicht` → AC-6 und AC-9 enden mit FAIL und Grund.
7. Unveränderter Baum: `KEEP_GOING=1`, Exit 0.

Für die Git-Prüfungen in einer Kopie ohne `.git` gilt: Die Gegenproben 1 bis 5 laufen mit `ONLY=AC-n`, also ohne Git-Teil.

## ADR-Nachtrag (Wortlaut der Aussagen)

Am Ende von `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` neuer Abschnitt mit genau der Überschrift `## Nachtrag 2026-12: Lieferformat und Werkzeuge` (Issue #215). Inhalt:

- die sechs Entscheidungen des Tech Leads als nummerierte Liste 1 bis 6, im Wortlaut wie oben;
- die drei verworfenen Alternativen (a), (b), (c), im Wortlaut wie oben;
- ein Satz zum Beleg für Entscheidung 2: Kein neues Werkzeug nötig (Meditation über `breath_create` mit `sections`, Workout über `program_create` mit `parts`, Gewohnheiten über `challenge_create` und `tracker_create`, Erinnerung über `reminder_create`, Zurückziehen über `item_withdraw`);
- der Verweis: Namen und Bausteine stehen in `DOCS/vertrag/lieferformat.md`, die Feldliste in `DOCS/vertrag/felder.json`, die Beispiele in `Contracts/deliveries/vertrag/`.

Zusätzlich im Abschnitt „Konsequenzen“: Der Satz „Der Werkzeugzuschnitt im Dienst … wird je Schritt in dessen Analyse entschieden.“ (Z. 81) erhält den Zusatz „(abgelöst durch den Nachtrag 2026-12)“; die Annahme A-3 (Z. 82) erhält den Zusatz „(entschieden, siehe Nachtrag 2026-12)“. Sonst bleibt der Text der ADR unverändert.

## `CLAUDE.md` (höchstens zwei Zeilen)

Im Absatz „Inhaltsmodell (ADR 0002, #209)“ anhängen (ein Satz, höchstens zwei Zeilen):

> Die Schreibweise der Beschreibungen steht im Vertrag `DOCS/vertrag/lieferformat.md` (#215, Beispiele `Contracts/deliveries/vertrag/`); jeder Schritt schreibt ihn im selben Änderungssatz fort wie den Code (Prüfung `Scripts/test-vertrag.sh`).

## `.github/workflows/server.yml`

In beiden `paths:`-Listen (`push` und `pull_request`, heute Z. 7 bis 14 und 17 bis 24) je zwei Zeilen ergänzen: `"Contracts/deliveries/**"` und `"DOCS/vertrag/**"`.

## Akzeptanzkriterien

AC-1 bis AC-10 stehen wörtlich im Issue #215 und sind bindend; die Spec schärft, streicht und schwächt nichts ab.

| AC | Inhalt (Issue) | Schärfung | Prüfweg |
|---|---|---|---|
| AC-1 | `DOCS/vertrag/lieferformat.md` existiert mit den Abschnitten „Regeln“, „Gemeinsame Begriffe“, „Meditation“, „Workout“, „Gewohnheiten“, „Erinnerung“, „Löschen und Beenden“ | genau diese sieben `## `, in dieser Reihenfolge | Skript AC-1 |
| AC-2 | Tabelle „Gemeinsame Begriffe“: Spalten Begriff, Feldname, Typ, Einheit; je genau eine Zeile für die acht Begriffe; kein Feldname in zwei Zeilen | Feldnamen festgelegt | Skript AC-2 |
| AC-3 | Jeder Baustein der ADR 0002 in genau einer Bereichstabelle (7, 5, 5); jede Zeile nennt Werkzeug und Schritt | Bausteinnamen wörtlich, Spalte „heute lieferbar“ | Skript AC-3 |
| AC-4 | Mindestens neun `.json`, je Bereich mindestens drei, gültiges JSON, mit Feldern der Formatfassung und des Schritts; Lieferproben aller elf Schritte | Ort `Contracts/deliveries/vertrag/` laut Issue-Zusatz; Felder `formatVersion`, `step`; 13 Dateien | Skript AC-4; Tests 1 bis 3 |
| AC-5 | Test unter `server/test/` liest jede Beispieldatei; heute lieferbare nimmt das Werkzeug an; alle anderen nutzen nur Feldnamen aus `lieferformat.md`; `npm test` grün | zusätzlich: nicht lieferbare werden heute abgelehnt und nennen jedes neue Feld; Feldliste `felder.json` mit Rückbezug ins Dokument | Tests 4 bis 11; `npm test`; Skript AC-5 |
| AC-6 | Derselbe Test belegt „Nur Ergänzen“; keine vorhandene Testdatei unter `server/test/` abgeschwächt | unter `server/test/` nur neue Dateien | Tests 12, 13; Skript AC-6 |
| AC-7 | ADR-Nachtrag mit sechs Entscheidungen, drei Alternativen, Verweis; Satz zum Werkzeugzuschnitt abgelöst; A-3 entschieden | – | Skript AC-7 |
| AC-8 | `CLAUDE.md`, Absatz „Inhaltsmodell“: Vertrag mit Pfad und Regel „jeder Schritt schreibt ihn im selben Änderungssatz fort“, höchstens zwei Zeilen | – | Skript AC-8 |
| AC-9 | Kein App-Code (`.swift`, `.xcstrings`, `.plist`, `.pbxproj`); unter `server/src/` ändert sich nichts | zusätzlich Schema, Prüfer, `valid/`, `invalid/` unverändert | Skript AC-9 |
| AC-10 | `Scripts/test-vertrag.sh` prüft AC-1 bis AC-4 und AC-7 bis AC-9, Exit 0, scheitert nachweislich bei fehlender Beispieldatei oder fehlendem Begriff | zusätzlich statischer Teil von AC-5 und Git-Teil von AC-6; sieben Gegenproben | Skriptlauf und Gegenproben im Beleg |

## Test Plan

- [ ] Unit Test (Dienst): `server/test/vertrag.test.ts`, Testfälle 1 bis 13 oben, lokal mit `server/scripts/test-local.sh`, in der CI über `server.yml`; ein Lauf gilt nur bei `Executed N tests` beziehungsweise sichtbar bestandenen Testfällen mit N ≥ 1.
- [ ] Prüfskript: `Scripts/test-vertrag.sh` (alle Prüfungen, Exit 0) und die sieben Gegenproben über `ROOT`.
- [ ] Erster roter Stand (TDD): vor der Umsetzung schlagen Skript und Test an (Dateien fehlen); grün erst mit Dokument, Feldliste und Beispielen.
- [ ] Kein UI-Test: der Schritt ändert nichts Sichtbares und keinen App-Code; ein Lauf der bestehenden Suiten ist nicht nötig, weil keine Swift-Datei und kein Dienst-Code geändert wird (AC-9 belegt das).

## Nicht im Umfang

- App-Code, `server/src/**`, Schema, Prüfer.
- Entscheidung, ob S7 und S8 überhaupt eigene App-Schritte brauchen (nur Meldung an #175 und #213 mit dem Hinweis, dass der Dienst Stufen und Ziel-Stufen heute schon annimmt).
- Grenzen und Wertebereiche der neuen Felder (Abschnitte pro Meditation, Länge von `text`, Werte von `everyMinutes`, Wertebereich von `value`): je Schritt.
- Umstellung des Dienstes auf Umschlag `/2`.

## Offene Punkte

Keine an den PO. Annahmen:

- A-2 (am Code geprüft): Der Prüfer meldet ein unbekanntes Feld als `Feld „<name>“ ist im Format nicht vorgesehen.` und ein fehlendes als `… fehlt, ist aber Pflicht.` (`Contracts/validator/src/messages.ts`); er prüft bekannte Unterobjekte (Schritt, Ziel, Stufe) auf unbekannte Felder, geht aber nicht in unbekannte Felder hinein.
- A-3: Der Dienst verlangt keine weiteren Bezüge als die Kennung der `builtin.*`-Übungen; fehlende Pflichtfelder der heutigen Form (`rounds`, `steps`, Atemzeiten, `mode`) zählen bei `deliverableToday: false` nicht als anderer Fehler.
- A-4: `reminder` steht als Name der Angabe `{time, weekdays}` am Inhalt in der Feldliste, hat aber keine Beispieldatei; S10 entscheidet, an welchen Werkzeugen. Die Probe S10 nutzt `reminder_create` mit `target.itemId`.
- A-5: `soft`, `atStart`, `everyMinutes`, `note`, `rule`, `value`, `unit`, `times` sind Namensvorschläge dieser Spec; der jeweilige Schritt darf Wertebereiche schärfen, nicht die Namen ändern.
- A-6: Die Bereichszuordnung von S10 ist Meditation (Zielinhalt Zazen 25); die zwei Workout-Zusatzbeispiele „Tabata klassisch“ und „Hüfte öffnen“ stammen von der Entwurfsseite.

## Dependencies

| Richtung | Issue | Art |
|---|---|---|
| Vorgänger | – | S0 hat keinen Vorgänger im Epic #160 |
| Nachfolger | #193 (S1) und alle weiteren Schritte S2 bis S11 | starten erst, wenn dieser Vertrag im Hauptstand liegt; jeder schreibt ihn fort |
| Parallel | #210 (S3) | ändert das Format nicht, keine Abhängigkeit |
| Meldung | #175 (S7), #213 (S8) | Befund „Lieferproben heute schon lieferbar“, keine Entscheidung |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002 (Nachtrag 2026-12 „Lieferformat und Werkzeuge“)

ADR 0002 (`DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`), Nachtrag 2026-12 „Lieferformat und Werkzeuge“. Rationale: Ein gemeinsames Format mit festen Namen verhindert, dass parallele Sitzungen abweichende Schreibweisen erfinden (verworfene Alternative a); die vorhandenen Werkzeuge tragen alle drei Rahmen (Beleg in Entscheidung 5 der Analyse), deshalb kein neues Werkzeug (Alternative b); Einzelheiten bleiben beim jeweiligen Schritt (Alternative c). Annahme A-3 der ADR 0002 wird zur Entscheidung.

## Definition of Done

- [ ] `Scripts/test-vertrag.sh` mit `KEEP_GOING=1` und `BASE=origin/main`: Exit 0, alle Prüfungen AC-1 bis AC-9 ok
- [ ] Sieben Gegenproben laufen wie beschrieben (FAIL bei 1 bis 6, Exit 0 bei 7), Ausgabe im Beleg
- [ ] `server/test/vertrag.test.ts` grün lokal (`server/scripts/test-local.sh`) und in der CI (`server.yml`), Testfälle 1 bis 13 sichtbar bestanden
- [ ] Bestehende Tests des Dienstes unverändert grün (`npm test` in `server/`)
- [ ] Kein App-Code geändert (AC-9 im Skript belegt)
- [ ] ADR-Nachtrag und `CLAUDE.md`-Zeile im Hauptstand; Issue #215 geschlossen
- [ ] Befund S3/S7/S8 als Kommentar an #175 und #213 (erledigt 2026-12-05)

## Changelog

- 2026-12-05: Initial spec created (Workflow feat-215-vertrag, Issue #215)
- 2026-12-05: Nach Spec-Validierung ergänzt: Scope mit Schätzung, Dependencies, ADR, Definition of Done; S11 `newFields` auf `sections`, `display` (Widerspruch zur newFields-Regel behoben)
