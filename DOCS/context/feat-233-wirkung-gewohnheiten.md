# Kontext: #233 S12 Schnitt 1, Wirkungsnachweis Gewohnheiten (S3, S6, S7, S8)

Teil von #229 (S12), Epic #160. Maßstab: AC-1 bis AC-6 aus #229, eingeschränkt auf Gewohnheiten, und D1 bis D14 im
Epic #160. Stand des Codes: `origin/main` 791244b (Schnitt 0, PR #236). Grundlage: `DOCS/context/feat-229-wirkungsnachweis.md`
(Bestandsaufnahme und Abschnitt „Analysis“); hier steht nur, was für Schnitt 1 gilt und was seit Schnitt 0 neu ist.

Parallel läuft S10 #178 (Branch `origin/worktree-feat-178-erinnerung`). Nicht anfassen: `server/test/vertrag.test.ts`,
`Scripts/test-vertrag.sh`, `LoeschenRueckfrageUITests.swift`, `ReminderListUITests.swift`, `DeleteConfirmHelper.swift`,
`s10-*.json`, Erinnerungs-Tests. Vor der Auslieferung den Hauptstand einarbeiten.

## Ziel vor Ticket

- **Bereich:** Gewohnheiten. **Bausteine des Rahmens:** Karte unter „Heute“ (Antwort Skala/Notiz, Erfüllt-Regel),
  Stufenplan (Impuls- und Ziel-Stufen), Selbstfüllung aus Meditation, Workout oder Tracker, dazu Beenden und Löschen (S3).
- **Was die App schon kann:** alles davon annehmen, anzeigen und abspielen; Lieferproben, Bestand und Oberfläche stimmen.
- **Echter Unterschied, der bleibt:** kein neuer Baustein. Es fehlt (1) die geschlossene Kette für die Beispiele von
  S3, S6, S7, S8, (2) der Wirkungstest einzelner Angaben, (3) Ablehnungen am Dienst-Aufruf statt nur im Prüfer,
  (4) Ändern, Zurücknehmen und Neustart für Karte, Stufenplan und Ziel-Stufe.
- **Von Claude lieferbar:** ja, alle Beispiele sind Aufrufe von `tracker_create` und `challenge_create`.

## Stand nach Schnitt 0 (was schon da ist)

- **Gerüst Dienst** `server/test/kette.ts`: `pair`, `applyChange`, `normalized`, `trackerInputFrom`,
  `challengeInputFrom`, `chainOf(t, tool, file)`, `day`. Bisher nur von `karte-s9.test.ts` benutzt;
  `kette-geruest.test.ts` prüft nur die Datei selbst.
- **Gerüst App** `LeanHealthTimerUITests/ChainDelivery.swift`: `base()`, `variant(name)`, `update()`, `withdraw()`,
  `variantNames`, `allFiles` (liest den Ordner). Benutzt von `KarteWocheUITests` und `KetteGeruestUITests`.
- **Vorbild** `server/test/karte-s9.test.ts` (Annahme, Ablehnungen, Kette mit Varianten/Update/Withdraw, Fassung,
  Ändern und Zurücknehmen) und `KarteWocheUITests` (23 Tests über `ChainDelivery`).
- **Aus Schnitt 0 wirksam:** Dienst lehnt Antwortart-Wechsel ab (`antwortart-wechsel.test.ts`), Kennungen an Menü und
  Rückfrage der Karte, `UITEST_SEED_DAYS_AGO`, `UITEST_NO_RETRY`/`UITEST_ITERATIONS`, Health-Helfer zweisprachig.

## Paare unter `Contracts/deliveries/vertrag/`

| Datei | Werkzeug | Inhalt | Stand |
|---|---|---|---|
| `s3-handy-beim-essen-weg` | `challenge_create` | 1 Stufe, 7 Impulse, `moment: day` | nur `input` |
| `s6-schlaf-check` | `tracker_create` | Skala, `note: true`, `fulfilled entered`, Frage | nur `input` |
| `zusatz-s6-abendrueckblick` | `challenge_create` | 14 Tage `kind: question`, `moment: evening` | nur `input` |
| `zusatz-s6-dankbarkeit` | `tracker_create` | `answer.type note` | nur `input` |
| `s7-dehnen-einfuehren` | `challenge_create` | 3 Impuls-Stufen (3, 4, 7 Tage) | nur `input` |
| `s8-meditation-einueben` | `challenge_create` | 3 Ziel-Stufen (2, 5, 10 Minuten Meditation) | nur `input` |
| `zusatz-s7-meditation-einueben`, `zusatz-s7-abendroutine` | `challenge_create` | 3 Impuls-Stufen | **fehlt** |
| `zusatz-s8-bewegung-am-tag`, `zusatz-s8-noalc` | `challenge_create` | 1 Ziel-Stufe Workout bzw. Tracker | **fehlt** |

Das sind sechs vorhandene Dateien ohne `delivery` (das Issue nennt fünf; `s3-…` zählt dazu) und vier neue.
Die Dateien unter `valid/` bleiben unverändert (Prüfer-Bestand, D7). Bekannte Abweichungen `valid/` gegen Dienst:
Fassung `/1` statt `/2` bei Stufenplänen, `challenge-goal-meditation-einueben` mit einer statt drei Stufen,
`challenge-handy-essen` mit anderem Text.

## Bestehende Tests im Bereich

**UI (`LeanHealthTimerUITests/`), Quelle der Lieferung:**
- `KarteFrageSkalaUITests` (14): `valid/tracker-schlaf-check`, `tracker-dankbarkeit`, `challenge-abendrueckblick`.
- `ChallengeHeuteKarteUITests` (19): von Hand gebautes JSON, `kind: question` mit Fassung `/1`.
- `ChallengeStufenUITests` (4): `valid/challenge-dehnen-einfuehren`, `challenge-meditation-einueben`.
- `ChallengeQuelleUITests` (7): `valid/challenge-goal-*`.
- `ChallengeBeendenUITests` (5): `valid/challenge-handy-essen`.
- `ClaudeGewohnheitUITests` (2): von Hand gebautes JSON (Zähler von `tracker_create`).

**Dienst (`server/test/`):** `karte-s6` (10: Skala, Notiz, `answer.max`, unbekannte Art `slider`, `mode` mit `answer`),
`karte-s7` (5), `karte-s8` (4: Grenze 181 Minuten, unbekannter Tracker), `mcp-habit` (36: Arten von `tracker_create`,
sieben Stufen abgelehnt), `mcp-challenge` (27), `antwortart-wechsel` (6), `mcp-write` (allgemeines Ändern und
Zurückziehen).

**Unit (`LeanHealthTimerTests/`):** `ChallengeTodayStateTests` (30), `ChallengeStagesTests` (10), `ChallengeSourceTests`
(13), `ClaudeChallengeAnnahmeTests` (47), `ClaudeTrackerAnnahmeTests` (34), `CardAnswerWriterTests` (19).

## Lücken für Schnitt 1 (aus der Bestandsaufnahme, am Stand geprüft)

- **Kette (AC-3):** zehn Paare ohne geschlossene Kette (Tabelle oben); UI-Tests der Lieferproben hängen an `valid/`
  oder an Hand-JSON.
- **Wirkung (AC-1, AC-2):** `answer.note: false` bei Skala (`ChallengeTodayCard.swift:89`, Kennung
  `challengeInlineNote`); `type: saboteur` mit Skala (keine Anzeige an der Karte gefunden: in der Analyse klären, ob
  Wirkung im Verhalten oder Ablehnung); `moment: evening` (`challengeMoment`, nur bei Impuls-Challenges);
  Stufenzahl ungleich drei (`challengeDayLabel`); `goal.trackerId` `own.<uuid>` und `claude.<id>` am Bildschirm
  (`challengeGoalLine_<itemId>`); gemischte Stufen; Symbol der Karte (`ChallengeTodayCard.swift:252`, keine Kennung);
  Beschreibung (`challengeDescription`); `fulfilled.rule entered` an täglicher Karte; Bestand `tracker_create`
  (Ja/Nein, Stufen, Bewusstsein, Vermeiden, `levels`, `joker`, `dayStartHour`) am Bildschirm.
- **Ablehnung am Dienst-Aufruf (D6):** `answer.type` `check`/`count`/`levels`, `answer.min`, `fulfilled.value`
  außerhalb 1 bis 5, `atMost`/`atLeast` an täglicher Karte (`atLeast` hat S9 schon), `saboteur` + `note`,
  `answer` zusammen mit `levels`/`dailyGoal`/`joker`/`dayStartHour`.
- **Ältere App (AC-5):** vorhanden für Skala, Stufenplan, Ziel-Stufe; fehlt einzeln für `answer.type note`,
  `fulfilled` allein, `kind: question`.
- **Neustart (AC-4):** für S7 (Stufenplan) und S8 (Ziel-Stufe) fehlt je ein Test aus der Kette.
- **Ändern und Zurücknehmen (AC-6):** für Karte S6, Stufenplan und Ziel-Stufe fehlen Dienst-Test und UI-Test;
  „nichts bleibt geplant“ nach Rücknahme.

## Vermutlich echter App-Code (Grenze 250 Zeilen)

Eine Kennung am Symbol der Karte (1 bis 2 Zeilen). Alles Weitere nur, falls ein Wirkungstest einen echten Fehler zeigt
(wie `fulfilled` in S9). Dienst-Code, Tests und `Contracts/` zählen nicht zur Grenze.

## Abhängigkeiten und Risiken

- **Dienst-Tests** brauchen Postgres (`pg_ctl -D /opt/homebrew/var/postgresql@18 start`,
  `DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/postgres`, danach stoppen).
- **Rechnerweite Sperren** vor jedem `xcodebuild`-/Simulator-Lauf: `mkdir /tmp/heavy-build.lock`,
  `mkdir /tmp/loose-ends-testlauf.lock`, `touch /tmp/meditationstimer-uitest.lock`; danach wieder entfernen. Gilt
  auch in Aufträgen an Agenten.
- **Bilder** nur per `simctl recordVideo` plus `ffmpeg`. Nichts auf Hennings Geräten.
- **UI-Laufzeit:** rund 20 neue UI-Tests; Ziel-Stufen brauchen echte Einheiten (`uitest-seed-session`).
- **Tests ohne festen deutschen Text** (CI läuft englisch): nur Kennungen.
- **Tageswechsel im Stufenplan:** bestehende Tests stellen spätere Tage über das Startdatum der Lieferung her; ob das
  mit unveränderter Ketten-Lieferung geht, klärt die Analyse (Variante mit `startDate`).
- **`vertrag.test.ts`** prüft neue `delivery` ohne Änderung mit und verlangt `sN-` je genau einmal: neue Beispiele
  heißen `zusatz-sN-…`.
- **F001 bis F006** aus Schnitt 0 (alle LOW) bleiben offen für den Abschluss von #229; F004 (Ausweg im App-Test)
  berührt den Bereich und wird in der Analyse eingeordnet.

## Quellen

Issue #233, Issue #229 samt Kommentar zu Schnitt 0 (2026-12-07), Epic #160 (D1 bis D14),
`DOCS/context/feat-229-wirkungsnachweis.md`, `DOCS/vertrag/lieferformat.md` (Z. 116 bis 161),
`DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md`.

## Analysis

Stand 2026-12-07. Art: Feature (Nachweis, überwiegend Tests). Von Claude lieferbar: ja. Kein neuer sichtbarer Text, kein
neues Design, keine offene Produktfrage.

### Korrekturen am Kontext oben

- **„Ablehnung am Dienst-Aufruf“ ist keine Codelücke.** Der Dienst prüft über denselben Prüfer
  (`server/src/write-tools.ts` `check()` → `validateDelivery`); die Schemas in `mcp.ts` sind offen. Es fehlen nur
  Dienst-Tests: `answer.type` `check`/`count`/`levels`, `answer.min` 0/2, `fulfilled.value` 0/6, `atMost` täglich,
  `saboteur` + `answer.type note`, `answer` mit `levels`/`dailyGoal`/`joker`/`dayStartHour`, `moment` an Ziel-Stufe,
  0 Stufen. Die `invalid/`-Dateien für Tracker und Challenge laufen bisher nicht über den Dienst
  (`mcp-write.test.ts:274` `KINDS` = exercise, program, breath).
- **`saboteur` mit Skala wirkt nirgends.** Dienst und App nehmen an (`ClaudeDelivery.swift:374–383` → Modus `levels`),
  aber Karte, Tagesblatt, Streak, Erfüllt-Regel und Abschrift lesen den Typ nicht; Karten-Tracker stehen nicht in der
  Tracker-Liste (`ChallengeTodayCard.swift:102`), das Blatt mit der Typ-Anzeige ist für sie nicht erreichbar.
- **`challengeDescription`** erscheint nur vor dem Starttag (Phase `upcoming`, `ChallengeTodayCard.swift:234–236`); die
  Paare starten mit „+1“, also passt die unveränderte Kette dafür.
- **`builtin.noalc` als Ziel einer Stufe** kennt der Prüfer nur mit Prüfkontext (`challenge.ts:52–58`,
  `rules.test.ts:883`); bei `tracker_create` (`tracker.ts:107`) und in der App gilt er immer als bekannt.
  `vertrag.test.ts` prüft Paare ohne Kontext, ein Paar `zusatz-s8-noalc` fiele dort durch.
- **Startdatum:** `input.startDate` ist der Platzhalter „+1“; `chainOf` ersetzt ihn nicht (`withStartDates` liegt privat
  in `vertrag.test.ts`), `normalized` kennt kein Datum. Der Prüfer misst `startDate` an `delivery.createdAt` der Datei,
  nicht an der Uhr: ein festes Datumspaar in der Datei bleibt gültig.
- **Bestand `tracker_create` am Bildschirm:** `ClaudeGewohnheitUITests` findet die Gewohnheit nur über den Namen; Modus
  und Tagesziel prüft kein UI-Test. `TrackerRow.swift` hat Kennungen nur für Stufen (`generic_<icon>`) und
  `trackerStreak`.

### Entscheidungen (Tech Lead)

| Nr | Thema | Entscheidung | verworfen |
|---|---|---|---|
| E1 | `saboteur` mit `answer` | Prüfer lehnt ab (Pfad `type`, Ausweg „good“), wie schon bei `auto`; `invalid/tracker-saboteur-scale.json`, Satz im Vertrag und in `forms.ts`; Prüfer-Test `karte-s6.test.ts:28–30` umgedreht (D3) | Wirkung bauen (Typ-Anzeige an der Karte): neue Oberfläche ohne Nutzen |
| E2 | Startdatum in der Kette, Dienst | `kette.ts`: eigener `withStartDates` für `input`; `normalized` ersetzt `items[].startDate` durch den Versatz „+N“ zu `createdAt` (vor dem Überschreiben von `createdAt`); Datei trägt festes `createdAt` und festes `startDate`; Gerüst-Test prüft Versatz 0 bis 30 je Paar | `vertrag.test.ts` exportieren lassen (gesperrt, S10) |
| E3 | Startdatum in der Kette, App | `ChainDelivery(file, startDaysAgo:)`: gilt für `base`, `variant`, `update`, `withdraw`; ohne Angabe bleibt der Versatz der Datei ab heute erhalten; einzige Änderungen an der Lieferung: `deliveryId` und `startDate` (Gerätezeit, AC-3 bleibt erfüllt) | Test-Uhr im App-Code; je Tag eine eigene Paar-Datei |
| E4 | `builtin.noalc` als Stufen-Ziel | Prüfer: immer bekannt, wie bei `tracker_create` und in der App; `rules.test.ts:883` umgedreht; Satz im Vertrag | Abschrift als Vorbedingung in `chainOf` (hilft nicht gegen `vertrag.test.ts`); Rückfall: Paar entfällt, Grenze mit Beleg an `valid/` |
| E5 | `goal.trackerId` `own.<uuid>` / `claude.<id>` am Bildschirm | Grenze (D4): kein Weg, im UI-Test einen eigenen Tracker mit bekannter Kennung anzulegen; Dienst vergibt `claude.<id>` zufällig. Beleg: Unit `ClaudeTrackerAnnahmeTests:852`, `ClaudeChallengeAnnahmeTests:484`, Dienst `mcp-habit:236–252` | Startargument zum Anlegen eigener Tracker (App-Code nur für einen Test) |
| E6 | `joker`, `dayStartHour`, `fulfilled.rule entered` | Wirkung im Verhalten per Unit-Test (gleiche Einträge, anderer Streak bzw. anderer Tag; `entered` gleich fehlend) | UI-Test (Einträge über mehrere Tage sind am Bildschirm nicht herstellbar) |
| E7 | UI-Tests an `valid/` | bleiben stehen; die Kette kommt als eigene Tests dazu | rund 49 grüne Tests umhängen: Risiko ohne Beleggewinn |
| E8 | Bestand `tracker_create` am Bildschirm | bleibt in dieser Runde (das Issue verlangt „keine Zeile fehlt“): eine Kennung `trackerStatus_<mode>` an der Statusanzeige, Zahlen aus dem Label gelesen | eigener Schnitt 1b: neues Issue für 6 Tests und 3 Zeilen; Rückfall nur, wenn die Runde reißt |

### Varianten

| Variante | Dienst | Unit | UI neu | UI-Laufzeit dazu | App-Zeilen / Dateien | Bewertung |
|---|---|---|---|---|---|---|
| V1 alles, Bestandstests umgehängt | ca. 36 | 4–5 | ca. 32 + 20 umgehängt | ca. 19 min | 6–8 / 2 | Umbau an 49 grünen Tests |
| V2 Bestand als Schnitt 1b | ca. 36 | 3 | 26 | ca. 15 min | 1 / 1 | zusätzliche Runde für wenig Inhalt |
| **V3 alles, ohne Umhängen (gewählt)** | ca. 36 | 4–5 | ca. 32 | ca. 19 min | 4–5 / 2 | ein Schnitt, kein Umbau; Issue vollständig |

### Umfang

- **Paare:** sechs bekommen `delivery`, `variants`, `update`, `withdraw` (`s3-handy-beim-essen-weg`, `s6-schlaf-check`,
  `zusatz-s6-abendrueckblick`, `zusatz-s6-dankbarkeit`, `s7-dehnen-einfuehren`, `s8-meditation-einueben`); vier neu
  (`zusatz-s7-meditation-einueben`, `zusatz-s7-abendroutine`, `zusatz-s8-bewegung-am-tag`, `zusatz-s8-noalc`).
  Varianten: `note: false` (S6), `moment: evening` (S3), Stufenzahl (S7), `minutes` und gemischte Stufen (S8), Symbol.
- **Dienst** `server/test/kette-gewohnheiten.test.ts` (neu): 10 Ketten, Varianten je Paar, 6 Ändern/Zurücknehmen
  (S6, S7, S8), rund 10 Ablehnungen, 5 Fassungstests (`answer.type note`, `kind: question`, `fulfilled` allein, Paar S7,
  Paar S8); `kette.ts` und `kette-geruest.test.ts` erweitert (E2).
- **Prüfer:** `tracker.ts` (E1), `challenge.ts` (E4), zwei Prüfer-Tests umgedreht, eine `invalid/`-Datei.
- **App-Code:** `ChallengeTodayCard.swift` Kennung `challengeSymbol` (1 Zeile), `TrackerRow.swift` Kennung
  `trackerStatus_<mode>` (ca. 3 Zeilen). Zwei Dateien, unter 10 Zeilen.
- **UI-Tests (neu):** `KetteKarteUITests` (S3, S6, Symbol, Notiz, Moment, Beschreibung, Neustart, Ändern,
  Zurücknehmen), `KetteStufenplanUITests` (S7: Stufe 1, Stufe 2, letzter Tag, Neustart, Ändern, Zurücknehmen),
  `KetteZielStufeUITests` (S8: Sitzung füllt Tag, Neustart, Varianten, NoAlc, Ändern, Zurücknehmen),
  `ClaudeGewohnheitUITests` um sechs Bestandsfälle; `ChainDelivery.swift` (E3).
- **Unit (neu):** `ClaudeTrackerWirkungTests` (E6).
- **Doku:** `DOCS/vertrag/lieferformat.md` (E1, E4, Grenzen E5), `server/src/forms.ts` (ein Satz),
  `Meditationstimer iOS/CLAUDE.md` (Kennungen).

### Reihenfolge der roten Tests

1. Dienst: `chainOf` für `s7-dehnen-einfuehren` (Lieferprobe über die Kette; rot, weil `delivery` fehlt und das Datum
   nicht normalisiert ist), dazu der Versatz-Test im Gerüst.
2. UI: S7 „Stufe 1 von 3“ aus `ChainDelivery` (rot: Paar ohne `delivery`).
3. Dienst: übrige Ketten und Varianten; `zusatz-s8-noalc` (rot bis E4); Ablehnungen (`saboteur` mit Skala rot bis E1);
   Ändern/Zurücknehmen; Fassung.
4. UI: S3/S6 mit Symbol (rot bis zur Kennung), S7 spätere Tage, S8 mit echter Sitzung, Bestand.
5. Unit: `joker`, `dayStartHour`, `entered`.

### Risiken

- **Mittel.** Rund 19 Minuten mehr UI-Laufzeit; Ziel-Stufen brauchen Health-Freigabe und echte Sitzungen (wackligste
  Stelle, Muster `ChallengeQuelleUITests`).
- Wirkungstests können echte App-Fehler zeigen (wie `fulfilled` in S9); Platz bis 250 Zeilen ist da, sonst Schnitt.
- E1 und E4 ändern den Vertrag (eine Verengung, eine Erweiterung): im selben Änderungssatz wie `lieferformat.md`.
  `Scripts/test-vertrag.sh` muss ohne Änderung grün bleiben (Prüfung AC-9 dort vergleicht gegen `origin/main`; Vorgehen
  wie in Schnitt 0, in der Spec klären).
- `item_update` an Challenges hält das Startdatum fest (`write-tools.ts:254`); ob `update.input.fields` ein `startDate`
  braucht, zeigt der erste Update-Test.
- S10 berührt im Prüfer nur `Contracts/validator/test/reminder-s10.test.ts`; keine Überschneidung mit diesem Schnitt.
  Vor der Auslieferung Hauptstand einarbeiten.
- F004 aus Schnitt 0 (Ausweg im App-Test) berührt den Bereich nicht; F001 bis F006 bleiben für den Abschluss von #229.
