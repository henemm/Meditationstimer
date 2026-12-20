# Spec: Rückblick für Claude – Abschrift Fassung 2 und Werkzeug `history` (B3a)

**Issue:** #58 (Teil von Epic #44) · **Konzept:** `DOCS/konzept-claude-verbindung.md` Abschnitte 2 (Nachtrag 13.11.), 7, 10
**Baut auf:** `openspec/specs/integrations/claude-dienst.md` (Abschrift Fassung 1, Abschnitt 4) · **App-Seite:** B3b (#59)
**Stand:** 13.11.2026

## 1. Zweck

Claude soll Programme an den tatsächlichen Verlauf anpassen können (Konzept 8, Beispiel „Anpassen“). Dafür schickt die App in der
Abschrift zusätzlich ihr Tagebuch der Einheiten der letzten 90 Tage, die Rückmeldung nach dem Training und die Serien.
Serien, Minuten und selbstfüllende Karten rechnet die App aus ihrem eigenen Tagebuch der letzten 90 Tage (Tagebuch der App), nicht aus Apple Health; laufende und längste Serie sind darum höchstens 90 Tage. Auf der Apple Watch gestartete Meditationen fehlen dort und damit auch in Serien und Minuten.

## 2. Abschrift Fassung 2

Fassung 2 = Fassung 1 mit `version: 2` und einem zusätzlichen Pflichtfeld `history`:

```json
"history": {
  "sessions": [
    { "startedAt": "2026-11-12T17:05:00Z", "kind": "workout", "programId": "claude.ruecken-a-7hq2mz",
      "durationSeconds": 720, "completed": false,
      "feedback": { "rating": "too_hard", "note": "Nach der Planke war Schluss." } },
    { "startedAt": "2026-11-12T06:30:00Z", "kind": "meditation", "durationSeconds": 900, "completed": true },
    { "startedAt": "2026-11-11T21:00:00Z", "kind": "breath", "programId": "own.…", "durationSeconds": 160, "completed": true }
  ],
  "streaks": { "meditation": { "current": 4, "longest": 21 }, "workout": { "current": 0, "longest": 9 } }
}
```

| Feld | Regel |
|---|---|
| `sessions` | höchstens 1 000 Einträge; nur Einheiten mit `startedAt` höchstens 90 Tage vor `generatedAt` und nicht nach `generatedAt` |
| `startedAt` | UTC-Zeitpunkt wie `generatedAt` |
| `kind` | `meditation`, `workout` oder `breath` |
| `programId` | bei `workout` Pflicht (Kennung eines Programms), bei `breath` Pflicht (Kennung einer Atemübung), bei `meditation` verboten; Muster wie im Lieferformat (`builtin.*`, `own.*`, `claude.*`) |
| `durationSeconds` | ganze Zahl 0–86 400 (tatsächlich gelaufen) |
| `completed` | `true` = zu Ende geführt, `false` = abgebrochen |
| `feedback` | nur bei `workout`, optional: `rating` `too_easy`/`right`/`too_hard`, optional `note` einzeilig 1–200 Zeichen (Textregeln des Lieferformats) |
| `streaks` | Pflicht; `meditation` und `workout` je `{current, longest}`, ganze Zahlen 0–10 000, `current ≤ longest` |

**Datenschutzgrenze (Konzept 7):** Keine weiteren Felder, auf keiner Ebene. Insbesondere kein Puls, keine Kalorien, keine
Herzfrequenz, keine Einträge eigener oder eingebauter Gewohnheiten (Alkohol, Stimmung, Gefühle, Dankbarkeit, Saboteure), keine Notizen
außer der Rückmeldungs-Notiz und denen zu Gewohnheiten und Stufenplänen, die Claude geliefert hat (seit #267, Abschnitt 3a),
keine Rohdaten aus Apple Health. Der Dienst prüft das im Schema **und** in der Datenbank (CHECK: oberste Schlüssel; in Fassung 2 ist
`history` zusätzlich erlaubt).

**Verträge:** `Contracts/transcript/transcript-v2.schema.json` mit Beispielen `Contracts/transcript/v2/{valid,invalid}/*.json`
(gleiche Form wie Fassung 1: `expected.accepted`, `schemaRejects`). Der Dienst nimmt Fassung 1 und Fassung 2 an (die App kann älter
sein); was nur das Schema nicht prüfen kann (Zeitfenster 90 Tage, Kennung von `programId` existiert in `programs` bzw. `breaths`,
`current ≤ longest`), prüft der Dienst zusätzlich.

## 3. Werkzeug `history`

Eingabe: `from?`, `to?` (Datum `JJJJ-MM-TT`, UTC-Tage, beide einschließlich; Vorgabe: letzte 30 Tage bis „heute“, Abschnitt 3a), `kind?`,
`programId?`. Lesewerkzeug (`readOnlyHint: true`), ohne Konto „kein Konto“.

Antwort (JSON):

```json
{
  "generatedAt": "…", "range": { "from": "2026-10-14", "to": "2026-11-13" },
  "count": 12,
  "sessions": [ { "startedAt": "…", "kind": "workout", "programId": "…", "programName": "Rücken A", "durationSeconds": 720,
                  "completed": false, "feedback": { "rating": "too_hard", "note": "…" } } ],
  "summary": {
    "byKind": { "meditation": { "count": 5, "completed": 5, "minutes": 75 }, "workout": { … }, "breath": { … } },
    "byProgram": [ { "programId": "…", "name": "Rücken A", "kind": "workout", "count": 4, "completed": 1, "aborted": 3,
                     "averageMinutes": 11.5, "feedback": { "too_easy": 0, "right": 1, "too_hard": 2 } } ]
  },
  "streaks": { "meditation": { "current": 4, "longest": 21 }, "workout": { "current": 0, "longest": 9 } },
  "challenges": [ … ], "trackers": [ … ],
  "shortened": { "trackersFrom": "2026-11-07" }
}
```

- `challenges`, `trackers` und `shortened` (nur bei gekürzter Abschrift): Abschnitt 3a.
- `sessions`: im Zeitraum und Filter, neueste zuerst, höchstens 200 (`count` = alle Treffer). `programName` aus der Abschrift
  (fehlt der Baustein dort, z. B. gelöscht: ohne `programName`).
- `minutes` und `averageMinutes`: aus `durationSeconds`, auf eine Nachkommastelle gerundet; `byProgram` nach `count` absteigend, dann Name.
- Ohne Abschrift: Ablehnung „noch keine Abschrift“. Abschrift in Fassung 1: Ablehnung „Die App schickt noch keinen Verlauf; bitte
  Healthy Habits aktualisieren und öffnen“.
- Ungültige Eingaben (Datum, `from` nach `to`, Zeitraum über 90 Tage, unbekannte `kind`): Ablehnung mit Ausweg.
- Festlegungen: `summary` (byKind, byProgram) zählt **alle** Treffer, nicht nur die gelieferten 200. `byProgram` enthält nur Einheiten
  mit `programId`; fehlt der Baustein in der Abschrift, ist `name` die Kennung. Zeitraum: Zahl der Tage `to − from + 1` höchstens 90;
  fehlt eine Seite, gilt für sie die Vorgabe (`to` = „heute“ nach Abschnitt 3a, `from` = `to − 30`). Ausweg bei ungültigem Datum nennt
  „JJJJ-MM-TT“. `history_missing` steht immer als letzte Meldung.
- Die Antwort enthält nichts, was nicht in `history`, `challenges`, `trackers` (nur von Claude), `shortened` und den Namen der Bausteine steht.
- Härtung (Nachtrag Adversary): `history` kopiert je Einheit, Rückmeldung und Serie nur die in Abschnitt 2 genannten Felder, auch wenn
  ein Dokument an der Prüfung vorbei in die Datenbank käme.
- Kalenderdatum (Nachtrag Adversary, gilt für Fassung 1 und 2): `generatedAt`, `startedAt` und `deliveredAt` müssen echte Kalenderdaten
  sein (kein 30. Februar); sonst lehnt `checkTranscript` ab, und `/app/transcript` antwortet 400, nie 500.

`overview` meldet zusätzlich `history_missing`, wenn die Abschrift Fassung 1 ist (Meldung nach den bisherigen).
Die Server-Anweisung nennt `history` bei den Lesewerkzeugen. Die Zustimmungsseite (B2b) nennt zusätzlich „deinen Verlauf der
letzten 90 Tage lesen: Einheiten, Dauer, Rückmeldung nach dem Training und Serien“, seit #267 außerdem „deine Gewohnheiten lesen: Name, Symbol, Art und Einstellungen; bei Gewohnheiten und
Stufenplänen, die <Antragsteller> geliefert hat, auch deine Antworten, Notizen und den Stand“ und unter „Nicht möglich“: „Einträge in
deinen eigenen Gewohnheiten, deine Stimmung und Daten aus Apple Health kann <Antragsteller> nicht lesen.“

## 3a. Gewohnheiten und Stufenpläne im Rückblick (#267)

Form in der Abschrift: `claude-gewohnheit-stufenplan.md` Abschnitt 3. Beispiele je Art (Lieferung, Antwort, Abschrift, Rückblick):
`Contracts/transcript/rueckweg/`.

- **„Heute“** ist der spätere von UTC-Tag von `generatedAt` und letztem gemeldetem Tag (Gewohnheiten und Stufenpläne): Kurz nach
  Mitternacht ist in Deutschland schon der nächste Tag. Es gilt für die Vorgabe von `to`, `day`, `completed` und in `overview` für
  endende Stufenpläne und „im Aufbau“. `generatedAt` selbst bleibt UTC.
- **`trackers`**: nur Gewohnheiten mit `origin: "claude"`, in der Reihenfolge der Abschrift, je
  `{id, name, text?, mode | answer, rhythm?, days, week?}`. `answer` ist das Objekt der Karte, `days` sind die gemeldeten Tage im
  Zeitraum (`from` und `to` eingeschlossen), `week` ist der gemeldete Stand der laufenden Woche, unabhängig vom Zeitraum. Eine Gewohnheit
  ohne Tage im Zeitraum erscheint mit leerer Liste; hat sie in der Abschrift kein `progress`, fehlt `days` (Stand unbekannt). Ohne `trackers` in der Abschrift ist die Liste leer. Die Filter `kind` und
  `programId` wirken nur auf Einheiten.
- **`challenges[].completed`**: wahr, wenn „heute“ nach dem letzten Tag (Dauer plus `extendedBy`) liegt, oder der letzte Tag heute ist
  und `done` oder `made_up` trägt. Endet der Plan mit einer Ziel-Stufe (nur
  Summen), gilt der letzte Tag als erledigt, wenn `met` und `of` der letzten Stufe gleich ihrer Tageszahl sind und der Plan nicht
  verlängert ist; sonst ist `completed` erst am Folgetag wahr.
- **`challenges[].goals` und `goalsMissing`** (AC-24): `goals` sind die Summen der Ziel-Stufen `{stage, met, of}`, unverändert aus der
  Abschrift; `stage` zählt ab 0, `of` sind die vergangenen Tage der Stufe mit heute. Hat eine Ziel-Stufe dort keinen Eintrag, nennt
  `goalsMissing` sie aufsteigend als `{stage, reason}`: `notStarted`, wenn ihr erster Tag nach demselben „heute“ liegt, mit dem `day`
  und `completed` rechnen, sonst `unknown` (Tagebuch der App nicht lesbar oder voll, Beginn der Stufe vor den letzten 90 Tagen oder Ziel gelöscht), nie „nicht geschafft“. Fehlt keine, fehlt der Schlüssel.
- **`challenges[].ended`** (AC-23, D5): Tag, an dem Henning den Plan vorzeitig beendet hat (JJJJ-MM-TT), unverändert aus der
  Abschrift; fehlt bei laufenden Plänen. `day`, `completed` und `goalsMissing` rechnen dann mit dem früheren von „heute“ und `ended`;
  der Stand ändert sich danach nicht mehr. Die Prüfung lehnt ab: `ended` vor `startDate`, nach dem UTC-Tag von `generatedAt` + 1,
  kein echtes Datum, und gemeldete Tage nach `ended` (jeweils mit Pfad). Die App meldet einen beendeten Plan mit derselben Frist
  und Höchstzahl wie laufende; liefert Claude denselben Plan neu, steht nur der neue da.
- **`challenges[].notes`**: zu einem Impuls `{date, impulse, note}`, zu einer Frage (`kind: "question"`) `{date, question, note}`.
- **`shortened`** (Vermerk bei Kürzung, AC-19): Die App kürzt ihre Abschrift wegen der Größe oder sendet nach einer Ablehnung ohne
  Gewohnheiten und Stufenpläne nach. Dann trägt die Abschrift (nur Fassung 2) an der Wurzel `shortened`, sonst fehlt der Schlüssel. Er
  steht unverändert im Rückblick. Mindestens eines der Felder, keine weiteren:

| Feld | Bedeutung | Regel |
|---|---|---|
| `trackersFrom` | ab diesem Tag sind die Antworten der Gewohnheiten vollständig | echtes Datum, nur mit der Liste `trackers`, höchstens der UTC-Tag von `generatedAt` + 1; einzelne frühere Tage sind erlaubt |
| `omitted`: `trackerDays` | alle Tage der Gewohnheiten fehlen | nur mit der Liste `trackers`, nicht neben `trackersFrom`, keine Gewohnheit trägt Tage |
| `omitted`: `trackers` | alle Gewohnheiten fehlen | nicht neben der Liste `trackers`, `trackerDays` oder `trackersFrom` |
| `omitted`: `challenges` | alle Stufenpläne fehlen | nicht neben der Liste `challenges` |

  `omitted` hat mindestens einen Eintrag und keine Doppelten. Verstöße lehnt der Dienst mit Pfad (`/shortened…`) ab, nie mit Inhalt; die
  Datenbank-Wand erlaubt den Schlüssel nur in Fassung 2. Die Beschreibung des Werkzeugs sagt Claude: Tage vor `trackersFrom` und genannte
  Listen sind unbekannt, nicht unerledigt. Beispiele: `Contracts/transcript/v2/{valid,invalid}/shortened-*.json`.

## 4. Fertig, wenn

Schema Fassung 2 und Beispiele im Repo; Dienst nimmt Fassung 1 und 2 an und lehnt Fassung 2 mit verbotenen Feldern auf jeder Ebene ab
(Test je Ebene: oberste, `history`, Einheit, Rückmeldung, Serie); `history` mit Tests für Filter, Zeitraum, Zusammenfassung, Grenzen,
Konten-Trennung; alle Tests grün.
