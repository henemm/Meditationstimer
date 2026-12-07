---
entity_id: feature-233-wirkung-gewohnheiten
type: feature
created: 2026-12-07
updated: 2026-12-07
status: draft
workflow: feat-233-wirkung-gewohnheiten
issue: 233
epic: 160
step: S12/11, Schnitt 1 von 4
parent: wirkungsnachweis (#229)
---

# S12 Wirkungsnachweis, Schnitt 1: Gewohnheiten (S3, S6, S7, S8) (#233, Teil von #229, Epic #160)

Von Claude lieferbar: ja. Alle Beispiele dieses Schnitts sind Aufrufe von `tracker_create` und `challenge_create`. Der Schnitt führt keine neue Inhaltsart, kein neues Feld, keinen neuen sichtbaren Text, kein neues Design und keine neue Oberfläche ein. Er weist nach, dass das, was Claude für Gewohnheiten liefern kann, in der App wirkt (Kette Eingabe → Dienst → Lieferung → App, Wirkung je Angabe, Neustart, ältere App, Ändern und Zurücknehmen) oder mit Grund abgelehnt wird oder als Grenze belegt ist. Zwei kleine Vertragsänderungen (E1 Verengung, E4 Erweiterung) und einige Kennungen in der App gehören dazu.

**Lieferprobe dieses Schnitts (Projektregel „Lieferprobe zuerst“).** Die Lieferprobe ist ein Paar aus derselben Datei `s7-dehnen-einfuehren.json` (Stufenplan „Dehnen einführen“ mit drei Impuls-Stufen, ein Inhalt, der über die Kette noch nie lief) und bildet gemeinsam Schritt 1 der roten Tests: (a) UI `KetteStufenplanUITests/testStufe1Von3AusDerKette` speist das `delivery` der Datei über `ChainDelivery` ein und ist rot, weil das Paar noch kein `delivery` trägt; (b) Dienst `kette-gewohnheiten.test.ts/testKetteDehnenEinfuehrenInputErzeugtDelivery` erzeugt aus `input` genau dieses `delivery` (`chainOf(t, "challenge_create", "s7-dehnen-einfuehren.json")`) und ist rot, weil `delivery` fehlt und das Startdatum nicht normalisiert wird. Grün heißt: Die Lieferung läuft ohne Zutun in der Karte unter „Heute“ (Stufe 1 von 3), und der Dienst erzeugt sie aus der Eingabe.

Maßstab: AC-1 bis AC-16 aus Issue #229 und D1 bis D14 aus Epic #160 (Zuordnung je Kriterium im Abschnitt „Maßstab #229“). Grundlage und verbindlich: `DOCS/context/feat-233-wirkung-gewohnheiten.md` (Kontext und Abschnitt „Analysis“ mit E1 bis E8 und Variante V3). Die Entscheidungen sind getroffen und werden hier nicht neu verhandelt; wo diese Spec am Code etwas genauer festlegt (Pfadregel E1, Kennungswerte), steht es bei der Entscheidung. Vorgänger-Schnitt: `feature-229-0-ketten-geruest-nebenbefunde.md`.

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO. Eine Produktfrage ist nicht offen: kein neues Design, kein neuer sichtbarer Text, keine neue Oberfläche. Alle Entscheidungen sind technisch und vom Tech Lead getroffen.

## Ziel vor Ticket

- **Bereich:** Gewohnheiten.
- **Bausteine des Rahmens:** Karte unter „Heute“ (Antwort Skala oder Notiz, Erfüllt-Regel), Stufenplan (Impuls-Stufen und Ziel-Stufen), Selbstfüllung aus Meditation, Workout oder Tracker, dazu Beenden und Löschen (S3). Bestand `tracker_create` (Zähler, Ja/Nein, Stufen, Bewusstsein, Vermeiden) gehört nach der Vorgabe des Issues („keine Zeile fehlt“) in die Tabelle.
- **Was die App schon kann:** alles davon annehmen, anzeigen und abspielen; Lieferproben, Bestand und Oberfläche stimmen (Gegenprüfung 2026-12-06).
- **Echter Unterschied, der bleibt:** kein neuer Baustein. Es fehlen (1) die geschlossene Kette für die Beispiele von S3, S6, S7, S8 (zehn Paare), (2) der Wirkungstest einzelner Angaben, (3) Ablehnungen am Dienst-Aufruf statt nur im Prüfer, (4) Ändern, Zurücknehmen und Neustart für Karte, Stufenplan und Ziel-Stufe. Kein „abgedeckt“: Jede Zeile hat einen Befund mit Beleg (Kontext, Abschnitte „Lücken für Schnitt 1“ und „Analysis“).

## Purpose

Die zehn Paare unter `Contracts/deliveries/vertrag/` zum Bereich Gewohnheiten werden zu geschlossenen Ketten ausgebaut, und für jede lieferbare Angabe von `tracker_create` und `challenge_create` gibt es einen Wirkungstest, eine Ablehnung mit Grund oder eine dokumentierte Grenze. Die Tabelle „Angabe → Wirkungstest“ unten ist das Abnahmekriterium des Issues #233; sie wird maschinell geprüft (AC-G-9) und in den Abschlusskommentar von #233 und nach #229 übernommen. Nicht in diesem Schnitt: Workout (#234), Meditation und Sperrbildschirm (#235), Erinnerungen (S10 #178), siehe „Nicht-Ziele“.

## Source

- Issue #233, Issue #229 samt Kommentar zu Schnitt 0, Epic #160 (D1 bis D14), ADR 0002 `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`
- `DOCS/context/feat-233-wirkung-gewohnheiten.md` (Kontext und Analysis), `DOCS/context/feat-229-wirkungsnachweis.md`
- `DOCS/vertrag/lieferformat.md` (Abschnitt „Gewohnheiten“, S6-, S8-, S9-Regeln und Tabelle „Wirkt oder wird abgelehnt“)
- Vorbilder: `server/test/karte-s9.test.ts`, `LeanHealthTimerUITests/KarteWocheUITests.swift`
- Code (gelesen, tatsächliche Stellen):
  - `server/test/kette.ts` (Gerüst: `pair`, `applyChange`, `normalized`, `trackerInputFrom`, `challengeInputFrom` mit `startDate: day(1)`, `chainOf`, `day`)
  - `LeanHealthTimerUITests/ChainDelivery.swift` (`base()`, `variant(name)`, `update()`, `withdraw()`, `variantNames`, `allFiles`; ändert heute nur `deliveryId`, Z. 108)
  - `server/src/write-tools.ts` Z. 111 bis 122 (`V2_FIELDS`, `usesV2`), Z. 219 bis 256 (`answerTypeChange`, `updateLocked`, `keep`)
  - `Contracts/validator/src/challenge.ts` Z. 19 bis 27 (`checkStart`), Z. 62 bis 72 (`checkGoal`), Z. 85 bis 116 (Stufen, Gesamtdauer), `Contracts/validator/src/tracker.ts` Z. 16 (`MODE_KEYS`), Z. 108, 141, 158 bis 159
  - `Contracts/validator/test/karte-s6.test.ts` Z. 26 (`saboteur mit Antwort note wird abgelehnt`), Z. 28 bis 33 (`saboteur mit Skala sowie good mit Skala oder Notiz sind gültig`)
  - `Contracts/validator/test/rules.test.ts` Z. 882 bis 888 (`knownTrackers fehlt: builtin.noalc ist unbekannt`)
  - `server/test/vertrag.test.ts` Z. 88 bis 102 (`withStartDates`), Z. 163 bis 173 (Paare gegen `validateDelivery` ohne Kontext), Z. 188 bis 196 (je `sN-` genau eine Datei)
  - `Scripts/test-vertrag.sh` Z. 415 bis 422 (Prüfliste), Z. 343 bis 351 (`ac_9`)
  - `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` (Kennungen `challengeDescription` Z. 236, `challengeDayLabel` Z. 259 mit Text aus `dayLabel` Z. 267 bis 273, `challengeInlineNote` Z. 329 und 406, `challengeGoalLine_<itemId>` Z. 382, `challengeAutoLabel_<itemId>` Z. 384, `challengeMoment` Z. 391 (steht bei `day` und `evening`, Text „Tagsüber“/„Abends“), `challengeDoneState` Z. 398; Symbol Z. 252 ohne Kennung)
  - `Meditationstimer iOS/Tracker/TrackerRow.swift` (Kennungen nur für Stufen `generic_<icon>` und `trackerStreak`)

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002 (keine neue ADR). Keine Schemaänderung der Tracker-Datenbank (kein `TrackerSchemaVn`), keine neue Abhängigkeit, kein neuer Berechtigungsbedarf. Die Entscheidung „Dateien unter `valid/` bleiben, wie sie sind“ (D7) gilt weiter. Gekippt wird keine frühere Entscheidung; E1 und E4 verengen bzw. erweitern eine Regel des Vertrags (Entscheidung 5).

## Entscheidungen (verbindlich, aus der Analysis)

| Nr | Thema | Entscheidung |
|---|---|---|
| E1 | `saboteur` mit `answer` | Der Prüfer lehnt `type: saboteur` zusammen mit `answer` ab. **Pfadregel (Tech Lead):** `saboteur` mit `answer.type note` bleibt wie heute bei Pfad `/items/0/answer/type` (Prüfer-Test `Contracts/validator/test/karte-s6.test.ts` Z. 26 bleibt unverändert); `saboteur` mit `answer.type scale` wird neu abgelehnt mit Pfad `/items/0/type`, Ausweg „`good` setzen oder `answer` weglassen“. Neue Datei `Contracts/deliveries/invalid/tracker-saboteur-scale.json`; der Prüfer-Test `Contracts/validator/test/karte-s6.test.ts` Z. 28 bis 33 (`saboteur mit Skala sowie good mit Skala oder Notiz sind gültig`) wird umgedreht: die Zeile `ok(card({ type: 'saboteur' }))` (Z. 30) entfällt, ein neuer Test `saboteur mit Skala wird abgelehnt` erwartet `/items/0/type`, der Rest (`good` mit Skala oder Notiz gültig) bleibt als `good mit Skala oder Notiz sind gültig`. Satz im Vertrag (ersetzt den heutigen Satz, siehe Geklärte Frage 1) und in `server/src/forms.ts`. Verworfen: Wirkung bauen (Typ-Anzeige an der Karte): neue Oberfläche ohne Nutzen. |
| E2 | Startdatum in der Kette, Dienst | `server/test/kette.ts` bekommt einen eigenen `withStartDates` für `input` und `update.input.fields`; `normalized` ersetzt `items[].startDate` durch den Versatz „+N“ zu `createdAt` (vor dem Überschreiben von `createdAt`). Die Datei trägt festes `createdAt` und festes `startDate`. Verworfen: `vertrag.test.ts` exportieren lassen (gesperrt, S10). |
| E3 | Startdatum in der Kette, App | `ChainDelivery(file, startDaysAgo:)` gilt für `base`, `variant`, `update`, `withdraw`; ohne Angabe bleibt der Versatz der Datei ab heute erhalten; einzige Änderungen an der Lieferung: `deliveryId` und `startDate` (Gerätezeit). Verworfen: Test-Uhr im App-Code; je Tag eine eigene Paar-Datei. |
| E4 | `builtin.noalc` als Stufen-Ziel | Der Prüfer kennt `builtin.noalc` als Ziel einer Stufe immer, wie bei `tracker_create` (`tracker.ts` Z. 108) und in der App (Änderung in `challenge.ts`, `trackerRef`/`checkGoal`). `rules.test.ts` Z. 883 wird umgedreht und heißt danach `knownTrackers fehlt: builtin.noalc ist immer bekannt`; Satz im Vertrag. Rückfall: Das Paar `zusatz-s8-noalc` entfällt, die Grenze steht mit Beleg an `valid/challenge-goal-noalc`. |
| E5 | `goal.trackerId` `own.<uuid>` und `claude.<id>` am Bildschirm | Grenze (D4): Es gibt keinen Weg, im UI-Test einen eigenen Tracker mit bekannter Kennung anzulegen; der Dienst vergibt `claude.<id>` zufällig. Beleg: Unit `ClaudeTrackerAnnahmeTests` Z. 852, `ClaudeChallengeAnnahmeTests` Z. 484, Dienst `mcp-habit.test.ts` Z. 236 bis 252. Verworfen: Startargument zum Anlegen eigener Tracker (App-Code nur für einen Test). |
| E6 | `joker`, `dayStartHour`, `fulfilled.rule entered` | Wirkung im Verhalten per Unit-Test (gleiche Einträge, anderer Streak bzw. anderer Tag; `entered` gleich fehlend). Verworfen: UI-Test (Einträge über mehrere Tage am Bildschirm nicht herstellbar). |
| E7 | UI-Tests an `valid/` | bleiben unverändert stehen; die Kette kommt als eigene Tests dazu. Verworfen: rund 49 grüne Tests umhängen. |
| E8 | Bestand `tracker_create` am Bildschirm | bleibt in dieser Runde: eine Kennung `trackerStatus_<mode>` an der Statusanzeige in `TrackerRow.swift`, Zahlen aus dem Label gelesen. Verworfen: eigener Schnitt 1b (Rückfall nur, wenn die Runde reißt). |

**Kennungswerte (Festlegung am Code, Ergänzung zu E8).** `challengeMoment` steht an der Karte bei `day` wie bei `evening` (Z. 391); nur der Text wechselt („Tagsüber“/„Abends“). Damit der Test nicht an deutschem Text hängt, bekommt die Kennung `challengeMoment` einen `accessibilityValue` `day` bzw. `evening` (1 Zeile). Ebenso bekommt `challengeDayLabel` einen `accessibilityValue` aus den Zahlen, die `dayLabel` schon benutzt: mit Stufenplan `<stage>/<count> <dayInStage>/<stageLength>` (Stufe 1 von 3, Tag 1 von 3 → `1/3 1/3`), ohne Stufenplan `<day>/<totalDays>` (ca. 3 Zeilen). Beide Werte sind nur für die Tests; kein neuer sichtbarer Text.

**Variante V3 (gewählt):** alles in einem Schnitt, ohne Umhängen der Bestandstests. **Abweichung von der Analysis (V3 nennt „Dienst ca. 36, UI neu ca. 32, App-Code 4 bis 5 Zeilen“):** nach Ausschreiben der Liste sind es rund 48 Dienst-Tests (dazu 3 im Gerüst), 41 neue UI-Tests (3 + 8 + 14 + 10 + 6), 3 Unit-Tests und rund 10 App-Zeilen (zwei Kennungen, zwei Werte). Die UI-Laufzeit wächst entsprechend (Schätzung rund 24 statt 19 Minuten, proportional). Die Grenze von 250 Zeilen ist davon nicht berührt (nur App-Code zählt). Verworfen V1 (Bestandstests umgehängt, Umbau an 49 grünen Tests) und V2 (Bestand als eigener Schnitt 1b, eine zusätzliche Runde für wenig Inhalt).

## Geklärte Fragen

### 1. `Scripts/test-vertrag.sh` bleibt grün trotz E1 und E4

**Befund (Belegstellen).**

- Die Prüfung AC-9 vergleicht gegen `BASE` (Standard `origin/main`) und verbietet Änderungen an `^Contracts/validator/`, `^Contracts/deliveries/invalid/`, `^Contracts/deliveries/valid/`, `^server/src/`, `*.swift` (`Scripts/test-vertrag.sh` Z. 348). E1 und E4 ändern `Contracts/validator/src/tracker.ts` und `challenge.ts`, E1 legt eine Datei unter `invalid/` an, die Kennungen ändern Swift: AC-9 würde also fehlschlagen, **wenn sie liefe**.
- AC-9 läuft aber nicht im Standardlauf. Der Kopfkommentar (Z. 7 bis 8) sagt es ausdrücklich: AC-9 war die einmalige Zusicherung von #215 (Schritt 0 ohne Code) und läuft ab Schritt 1 nur noch per `ONLY=AC-9`. Die Liste im Ablauf (Z. 415 bis 422) ist `1 2 3 4 5 7 8 10` im Standardlauf und `1 2 3 4 5 7 8` in der inneren Gegenprobe 7. Dasselbe gilt für AC-6 (server/test nur neue Dateien).
- **Gewähltes Vorgehen von Schnitt 0** (`feature-229-0-ketten-geruest-nebenbefunde.md`, Entscheidung 13 und Abschnitt „Nicht anfassen“): `Scripts/test-vertrag.sh` wird nicht angefasst; Prüfer-Meldung, `invalid/`-Datei, App-Code und Dienst wurden trotzdem geändert, ohne dass das Skript rot wurde; der Vertrag wird im selben Änderungssatz fortgeschrieben, `felder.json` ändert sich nur bei neuen Feldern. Dasselbe gilt hier: nichts am Skript, AC-9 und AC-6 bleiben außerhalb des Standardlaufs, und keiner der Schritte ruft sie auf.

**Anwendung in diesem Schnitt: Was im selben Änderungssatz mitgehen muss, damit die Prüfungen 1, 2, 3, 4, 5, 7, 8 und 10 grün bleiben.**

1. **AC-1 bis AC-3, AC-5 (lieferformat.md):** `DOCS/vertrag/lieferformat.md` behält genau die sieben `##`-Abschnitte und die Tabellen mit ihren Köpfen und Zeilenzahlen (Gewohnheiten: fünf Bausteinzeilen, Zeile „Antwort“ nennt `check`, `count`, `note`, `auto` und `levels`/`scale`). Vier Änderungen in „Gewohnheiten“, alle im selben Änderungssatz:
   - **(a) Ersetzen, nicht ergänzen (E1):** Der heutige Satz in den S6-Regeln (Z. 128) „Bei Typ `saboteur` ist nur `scale` erlaubt (Fehler bei `answer.type`); `note` gehört zu `good`.“ stimmt nach E1 nicht mehr und wird **ersetzt** durch: „Bei Typ `saboteur` ist `answer` nicht erlaubt: `scale` wird bei `type` abgelehnt (Ausweg: `good` setzen oder `answer` weglassen), `note` bei `answer.type`; `answer` gehört zu `good`.“ Dazu eine neue Zeile in der Tabelle „Wirkt oder wird abgelehnt“ (Spalten Feld, Wirkt, Wird abgelehnt) für `answer` bei `type` `saboteur`.
   - **(b) Ergänzen (E4):** in den S8-Regeln (Z. 132): „`builtin.noalc` gilt als Ziel einer Stufe immer als bekannt, auch ohne Prüfkontext.“
   - **(c) Beschreibung der Fassungsregel (Z. 140):** Der Satz „Der Dienst schreibt `hhhaven.delivery/2`, sobald `rhythm` oder `goal` vorkommt oder `stages` mehr als eine Stufe hat“ beschreibt nur einen Teil dessen, was `write-tools.ts` `usesV2` (Z. 115 bis 122) tut. Er wird beschrieben als: Fassung 2 auch bei `answer`, `fulfilled` und bei einem Impuls mit `kind` (`question` oder `impulse`); die Regel selbst ändert sich nicht, nur die Beschreibung. Eine Challenge mit einer Impuls-Stufe ohne `kind` bleibt `/1`.
   - **(d)** Kein Tabellenzeilen-Verlust in der Bausteintabelle; kein in `DOCS/vertrag/felder.json` geführter Name verliert sein Backtick-Wort im Dokument (AC-5, Z. 284 bis 286). `felder.json` bleibt unverändert (kein neues Feld).
2. **AC-4 (Beispieldateien):** Jede der vier neuen Dateien trägt genau die acht Schlüssel (`area`, `deliverableToday`, `description`, `formatVersion`, `input`, `newFields`, `step`, `tool`) plus erlaubt `delivery`, `variants`, `update`, `withdraw`; `formatVersion` 2; `step` passt zum Dateinamen (`zusatz-s7-…` → `S7`, `zusatz-s8-…` → `S8`); `input.why` 1 bis 300 Zeichen; `description` nicht leer. Die Dateinamen beginnen mit `zusatz-`, damit `sN-` je genau einmal bleibt (Z. 217, 220).
3. **AC-7 (ADR-Nachtrag) und AC-8 (CLAUDE.md):** `DOCS/adr/0002-…md` bleibt unberührt. Die Wurzel-`CLAUDE.md` bekommt höchstens 2 Zeilen mehr gegen `BASE` (Z. 338 bis 339); die Kennungen kommen nach `Meditationstimer iOS/CLAUDE.md`, nicht in die Wurzel-`CLAUDE.md`. Erwartet: 0 Zeilen in der Wurzel-`CLAUDE.md`.
4. **AC-10 (Gegenproben):** läuft über eine Kopie von `DOCS/vertrag`, `DOCS/adr`, `Contracts/deliveries/vertrag`, `server/test/vertrag.test.ts`, `server.yml`, `CLAUDE.md`; Gegenprobe 1 verlangt `s5-*.json`, Gegenprobe 7 den unveränderten Baum (Exit 0). Beide bleiben erfüllt, solange die obigen Punkte gelten.
5. **Mit dem Vertrag gehen mit (selber Änderungssatz):** `Contracts/validator/src/tracker.ts` (E1), `Contracts/validator/src/challenge.ts` (E4), `Contracts/validator/test/karte-s6.test.ts` (E1, Z. 26 unverändert, Z. 28 bis 33 umgedreht), `Contracts/validator/test/rules.test.ts` (E4, Z. 883), `Contracts/deliveries/invalid/tracker-saboteur-scale.json`, `server/src/forms.ts` (ein Satz zu E1 und E4), `DOCS/vertrag/lieferformat.md` (Punkte (a) bis (c)). Der Dienst ruft für die Prüfung denselben Prüfer (`server/src/write-tools.ts` `check()` → `validateDelivery`), ein Dienst-Test deckt beides ab. Die Dienst-Tests unter `server/test/karte-s6.test.ts` (Bestand, 10 Tests) bleiben unverändert (Annahme O10: sie berühren `saboteur` mit Skala nicht; zeigt es der Lauf anders, wird der Test mit umgedreht).
6. **Nicht anfassen:** `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` (S10). `vertrag.test.ts` läuft unverändert mit den neuen Dateien mit: Es prüft jede `delivery`, jede Variante, `update.delivery` und `withdraw.delivery` mit `validateDelivery` ohne Prüfkontext (Z. 163 bis 173); deshalb ist E4 nötig (sonst fiele `zusatz-s8-noalc` dort durch) und deshalb müssen feste Datumswerte in den `delivery`-Blöcken zu einem festen `createdAt` passen (Fenster `createdTag − 1` bis `createdTag + START_LEAD`, `challenge.ts` Z. 25 bis 26).
7. **Abschlussprüfung:** `./Scripts/test-vertrag.sh` im Standardlauf mit `Checks: N passed`, Exit 0. `ONLY=AC-9` und `ONLY=AC-6` werden nicht gefahren und im Abschlusskommentar als „bewusst nicht Teil des Standardlaufs (Kopfkommentar Z. 7 bis 10)“ vermerkt.

**Offene Annahme dazu (O2):** Ob ein anderer Test (z. B. eine Zählung aller Dateien unter `invalid/`, wie sie `server/test/meditation-stille.test.ts` Z. 160 bis 162 für `breath-silence-*` kennt) die neue Datei `tracker-saboteur-scale.json` zählt, ist nicht geprüft. Der Dateiname beginnt bewusst mit `tracker-`; der Prüfer-Lauf (`Contracts/validator`) und die Dienst-Suite zeigen es (AC-G-5).

### 2. `item_update` an Challenges: braucht `update.input.fields` ein `startDate`?

**Befund aus dem Code.**

- `fields` ist die **vollständige neue Fassung** („wie bei der Erstellung, ohne why und package“, `server/src/write-tools.ts` Z. 246). Aus `fields` entsteht ein Eintrag `{ ...fields, kind, itemId, revision }` (Z. 252), der als Challenge von `validateDelivery` geprüft wird.
- Der Prüfer verlangt `startDate` an jeder Challenge: `field(st, item, 'startDate', base, true, checkDay)` mit `true` = Pflichtfeld (`Contracts/validator/src/challenge.ts` Z. 21). Fehlt es in `fields`, lehnt der Dienst mit Pfad `/items/0/startDate` ab.
- Das Fenster: ein Start vor `createdTag − 1` ist verboten **außer** er ist gleich `keepStartDate` (Z. 25); `keepStartDate` ist das Startdatum der höchsten bekannten Fassung (`write-tools.ts` Z. 253 bis 254: `keep = latest.kind === "challenge" ? latest.startDate : undefined`). Ein Start später als `createdTag + START_LEAD` ist verboten (Z. 26).

**Entscheidung.** Ja: `update.input.fields` jeder Challenge-Paar-Datei, die ein `update` trägt, enthält ein `startDate`, und zwar denselben Platzhalter wie `input.startDate` („+1“), also nach dem Ersetzen das Startdatum der ersten Fassung. Ein anderes Startdatum wäre nur im Fenster erlaubt und würde eine laufende Challenge verschieben; das ist nicht Ziel dieses Schnitts. (Die vorhandenen Dienst-Tests in `mcp-challenge.test.ts` belegen beide Seiten: `item_update einer laufenden Challenge (Start vor 5 Tagen) mit unverändertem startDate: Revision 2` und `item_update einer laufenden Challenge mit anderem vergangenen startDate: Fehler START_IN_PAST`.)

**Folge für die Paar-Dateien.**

- `update.input.fields.startDate` = `"+1"` (Platzhalter wie in `input`); `update.delivery.items[0].startDate` = dasselbe feste Datum wie `delivery.items[0].startDate`; `update.delivery.createdAt` = `delivery.createdAt` (Datei mit festem `createdAt`, wie bei S9).
- Die Dateien bleiben für `vertrag.test.ts` unverändert prüfbar: Es ersetzt Platzhalter nur im `input` (`withStartDates`, Z. 88 bis 102); `update.input` liest es nicht (Annahme O11, der Lauf zeigt es).

**Folge für `normalized` und `kette.ts`.**

- `normalized` setzt `items[].startDate` auf den Versatz „+N“ zu `createdAt` (E2); das gilt gleich für `delivery`, `variants[].delivery`, `update.delivery`. Beim Vergleich der Kette ist N bei Erstellung wie bei Update derselbe (+1), weil beide Lieferungen am selben Tag entstehen und `update.delivery.createdAt` dem der Datei gleicht. Tracker-Lieferungen ohne `startDate` bleiben unverändert.
- `kette.ts` bekommt einen Helfer, der in `update.input.fields` den Platzhalter `startDate` durch `day(N)` ersetzt (analog `withStartDates` für `input`), damit der Update-Aufruf ein echtes Datum trägt. Der Helfer für die Kette von Update und Withdraw wird ergänzt, falls `karte-s9.test.ts` sie nur inline führt (Annahme O8).
- Der Test, der es zeigt: `testUpdateOhneStartdatumWirdAbgelehnt` (Pfad `/items/0/startDate`, AC-G-19) und `testUpdateStufenplanDehnen` (Update mit „+1“ wird angenommen, `update.delivery` gleicht der Datei, AC-G-22). Ein weiterer Name wird nicht geführt.

**Offene Annahmen dazu:** (a) ob `update.input.fields.startDate` am Tag der Ausführung nach Mitternacht (UTC) im Fenster bleibt, ergibt sich aus `day()` (UTC, `kette.ts` Z. 18) und `createdDay` (UTC-Tag von `createdAt`); beides UTC, kein Befund; (b) ob die App ein geändertes `startDate` an `item_update` ablehnt oder übernimmt, ist nicht Ziel und nicht geprüft; die Kette ändert es nie.

## Acceptance Criteria

Eigene Nummern AC-G-1 bis AC-G-26 (in Tests, Skripten und Protokollen der roten Phase ohne zweiten Bindestrich geschrieben, „AC-G1“ ist dasselbe Kriterium wie „AC-G-1“). „Ebene“: Dienst = `server/test/` (Node, `npm run test:local` in `server/`), Prüfer = `Contracts/validator/test/`, Unit = `LeanHealthTimerTests`, UI = `LeanHealthTimerUITests`, Skript = `Tests/release/`. Testnamen sind die vorgesehenen Namen; die Umsetzung benutzt sie wörtlich, damit das Skript aus AC-G-9 sie findet.

**Kette (AC-3, D1, D2)**

- **AC-G-1 (Lieferprobe, Schritt 1 der roten Tests):** Die zehn Paare der Tabelle „Paare“ tragen `delivery`, und der Dienst erzeugt aus `input` genau diese Lieferung (nach `normalized`). Die Lieferprobe ist das Paar `s7-dehnen-einfuehren.json` auf zwei Ebenen: Dienst `server/test/kette-gewohnheiten.test.ts/testKetteDehnenEinfuehrenInputErzeugtDelivery` (zuerst) **und** UI `KetteStufenplanUITests/testStufe1Von3AusDerKette` (siehe AC-G-14); beide rot am selben Grund (Paar ohne `delivery`). Danach ein Dienst-Test je übrigem Paar: `testKetteHandyBeimEssenWegInputErzeugtDelivery`, `testKetteSchlafCheckInputErzeugtDelivery`, `testKetteAbendrueckblickInputErzeugtDelivery`, `testKetteDankbarkeitInputErzeugtDelivery`, `testKetteMeditationEinuebenS7InputErzeugtDelivery`, `testKetteAbendroutineInputErzeugtDelivery`, `testKetteMeditationEinuebenS8InputErzeugtDelivery`, `testKetteBewegungAmTagInputErzeugtDelivery`, `testKetteNoalcInputErzeugtDelivery`.
- **AC-G-2 (Funktionstest von `normalized`):** `normalized` ersetzt `items[].startDate` durch den Versatz „+N“ zu `createdAt`; `kette.ts` hat `withStartDates` für `input` und `update.input.fields`. Dienst, `kette-geruest.test.ts`: `testNormalizedSetztStartdatumAlsVersatz` (an Beispiel-Lieferungen mit festem `createdAt`, `startDate` = Tag von `createdAt` plus 0, 1 und 30: erwartet „+0“, „+1“, „+30“), `testNormalizedLaesstTrackerOhneStartdatumUnveraendert`, `testWithStartDatesErsetztNurPlatzhalter` (festes Datum im `input` ist ein Fehler, wie in `vertrag.test.ts` Z. 95).
- **AC-G-3:** `ChainDelivery(file, startDaysAgo:)` setzt in `base`, `variant`, `update`, `withdraw` das Startdatum auf heute minus n Tage und ändert sonst nur `deliveryId` (E3); ohne Angabe bleibt der Versatz der Datei ab heute erhalten. UI ohne App-Start, `KetteGeruestUITests`: `testStartDaysAgoSetztNurStartdatumUndDeliveryId`, `testOhneStartDaysAgoBleibtVersatzDerDatei`.
- **AC-G-4:** `ChainDelivery.allFiles` enthält genau die Paare mit `delivery`; nach diesem Schnitt gehören dazu die zehn Gewohnheiten-Paare (sechs erweiterte und vier neue). UI ohne App-Start, `KetteGeruestUITests`: `testAllFilesEnthaeltDieZehnGewohnheitenPaare` (zusätzlich zum Test aus Schnitt 0).
- **AC-G-5:** `vertrag.test.ts` (nicht geändert) besteht mit den zehn Paaren: jede `delivery`, `variants[].delivery`, `update.delivery`, `withdraw.delivery` besteht `validateDelivery` ohne Kontext; `sN-` je genau einmal; alle Dateien erfüllen die Form. Dienst, `server/test/vertrag.test.ts`: bestehende Tests grün, `Executed N tests`, N ≥ 1.

**Prüfer und Vertrag (D3, D6, D10)**

- **AC-G-6 (E1, Pfadregel):** `saboteur` mit `answer.type scale` wird abgelehnt mit Pfad `/items/0/type`, Grund und Ausweg („`good` setzen oder `answer` weglassen“), nichts gespeichert; `saboteur` mit `answer.type note` bleibt abgelehnt bei `/items/0/answer/type` (unverändert). Prüfer, `Contracts/validator/test/karte-s6.test.ts`: `saboteur mit Skala wird abgelehnt` (neu, plus `invalid/tracker-saboteur-scale.json`), `saboteur mit Antwort note wird abgelehnt` (Z. 26, unverändert), `good mit Skala oder Notiz sind gültig` (Rest des umgedrehten Tests); Dienst, `kette-gewohnheiten.test.ts`: `testSaboteurMitSkalaWirdAbgelehnt` (Pfad `/items/0/type`), `testSaboteurMitNotizWirdAbgelehnt` (Pfad `/items/0/answer/type`).
- **AC-G-7 (E4):** `builtin.noalc` als `goal.trackerId` einer Stufe ist ohne Prüfkontext bekannt; die Kette `zusatz-s8-noalc` besteht. Prüfer, `rules.test.ts`: `knownTrackers fehlt: builtin.noalc ist immer bekannt` (umgedreht, vorher `… ist unbekannt`); Dienst: `testKetteNoalcInputErzeugtDelivery` (rot bis E4), `testUnbekannterTrackerBleibtAbgelehnt` (`own.…` ohne Lieferung weiter `/items/0/stages/0/content/goal/trackerId`).
- **AC-G-8 (D10, Geklärte Frage 1):** E1 und E4 stehen im selben Änderungssatz in `DOCS/vertrag/lieferformat.md` (Z. 128 **ersetzt**, Z. 126 Spalte Werkzeug berichtigt: `impulses` nur an `challenge_create`, neue Zeile in „Wirkt oder wird abgelehnt“, Satz zu `builtin.noalc` in den S8-Regeln, Beschreibung der Fassungsregel Z. 140 um `answer`, `fulfilled` und `kind` erweitert) und in `server/src/forms.ts` (ein Satz); `./Scripts/test-vertrag.sh` ist grün ohne Änderung des Skripts (Prüfungen 1, 2, 3, 4, 5, 7, 8, 10 im Standardlauf); AC-9 und AC-6 laufen nicht im Standardlauf (Z. 7 bis 10, 415 bis 422 des Skripts) und werden nicht gefahren; `felder.json` unverändert; die Wurzel-`CLAUDE.md` hat höchstens 2 Zeilen mehr gegen `BASE`. Skript `./Scripts/test-vertrag.sh`: `Checks: N passed`, Exit 0.

**Wirkung je Angabe (AC-1, AC-2, D3)**

- **AC-G-9 (maschinell prüfbar):** Jede lieferbare Angabe von `tracker_create` und `challenge_create` im Bereich hat in der Tabelle „Angabe → Wirkungstest“ eine Zeile mit Wirkung, Ablehnung oder Grenze. Ebene Skript: `Tests/release/test-233-umfang.sh` prüft die Tabelle in dieser Spec: keine Zeile enthält das Wort „fehlt“ in der Wirkungsspalte, keine Zeile hat eine leere Spalte, und jeder in der Spalte „Ebene und Test“ in Backticks genannte Testname kommt wörtlich in den Testdateien vor (`server/test/`, `Contracts/validator/test/`, `LeanHealthTimerUITests/`, `LeanHealthTimerTests/`). Zusätzlich im Abschlusskommentar von #233 (Gegenlesen gegen `DOCS/vertrag/lieferformat.md`, Abschnitt „Gewohnheiten“).
- **AC-G-10:** Karte S6 und Notiz: Skala mit `note: false` zeigt kein Notizfeld (`challengeInlineNote` fehlt), mit `note: true` (Paar `s6-schlaf-check`) ist es da; `answer.type note` (Paar `zusatz-s6-dankbarkeit`) zeigt die Notiz-Karte. UI, `KetteKarteUITests`: `testSchlafCheckZeigtNotizfeld`, `testVarianteNoteFalseZeigtKeinNotizfeld`, `testDankbarkeitKarteMitNotiz`.
- **AC-G-11:** Das Symbol der Karte hat die Kennung `challengeSymbol` (1 Zeile in `ChallengeTodayCard.swift`) und zeigt das gelieferte Symbol; die Variante `symbol` an `s3-handy-beim-essen-weg` zeigt das andere. UI, `KetteKarteUITests`: `testKarteZeigtGeliefertesSymbol` (Paar `s6-schlaf-check`, Lieferung von `tracker_create`; rot bis zur Kennung), `testVarianteSymbolAendertDieAnzeige` (Paar `s3-handy-beim-essen-weg`, Lieferung von `challenge_create`, Grundfassung gegen Variante); damit ist das Symbol für beide Werkzeuge belegt; verglichen wird der Wert der Kennung (das Symbol selbst), kein deutscher Text.
- **AC-G-12 (festgelegt am Code):** `challengeMoment` steht bei `day` und bei `evening` (Z. 391); es fehlt bei keinem von beiden. Der Wert der Kennung (`accessibilityValue`, siehe „Kennungswerte“) ist `day` bzw. `evening`. UI, `KetteKarteUITests`: `testHandyBeimEssenWegZeigtMomentTag` (Wert `day`), `testAbendrueckblickZeigtMomentAbend` (Wert `evening`), `testVarianteMomentEveningAnS3` (Variante `moment-evening` an `s3-handy-beim-essen-weg`: Wert wechselt von `day` auf `evening`). Fehlen von `challengeMoment` ist nur bei Frage-Tagen im Kartenmodus erwartet (Bestand `testQuestionDayShowsHeaderQuestionNoteField`).
- **AC-G-13:** `description` erscheint vor dem Starttag (Phase `upcoming`, `challengeDescription`); die Paare starten mit „+1“, die unveränderte Kette genügt. UI, `KetteKarteUITests`: `testBeschreibungErscheintVorDemStarttag`; ab dem Starttag (`startDaysAgo: 0`) ist sie weg: `testBeschreibungVerschwindetAmStarttag`.
- **AC-G-14 (Lieferprobe UI):** Stufenzahl und Tagesanzeige: `challengeDayLabel` trägt den Wert `<stage>/<count> <dayInStage>/<stageLength>` (siehe „Kennungswerte“). `s7-dehnen-einfuehren` hat Stufen von 3, 4 und 7 Tagen: am ersten Tag (`startDaysAgo: 0`) `1/3 1/3`, nach `startDaysAgo: 3` `2/3 1/4`, am letzten Tag (`startDaysAgo: 13`) `3/3 7/7`; die Variante `stufen-zwei` (zwei Stufen) zeigt `1/2 1/3`; die zwei neuen S7-Paare zeigen am ersten Tag `1/3 …` (Zähler der Stufen). UI, `KetteStufenplanUITests`: `testStufe1Von3AusDerKette` (erster roter UI-Test, Teil der Lieferprobe), `testStufe2NachDreiTagen`, `testLetzterTagDerLetztenStufe`, `testVarianteStufenzahlZwei`, `testZusatzPaareS7ZeigenStufe1Von3`.
- **AC-G-15 (Zahlen festgelegt):** Ziel-Stufen (S8), Erwartung über Kennungen und ihre Existenz (`challengeDoneState`, `challengeAutoLabel_<itemId>`, `challengeGoalLine_<itemId>`), nie über deutschen Text. Das Paar `s8-meditation-einueben` hat Stufen mit 2, 5 und 10 Minuten Meditation; am ersten Tag (`startDaysAgo: 0`) gilt 2 Minuten. Eine Sitzung von genau 2 Minuten (`uitest-seed-session`, Art `meditation`, `UITEST_SEED_MINUTES=2`) füllt den Tag (`challengeDoneState` da, kein Eintragen-Knopf, `challengeAutoLabel_<itemId>` da); eine Sitzung von 1 Minute füllt ihn nicht (`challengeDoneState` fehlt). Die Variante `minutes-andere` setzt das Stufenziel auf 3 Minuten: 2 Minuten füllen nicht, 3 füllen. `zusatz-s8-bewegung-am-tag` (Workout, 20 Minuten, 14 Tage, Annahme O10) wird von 20 Minuten Workout gefüllt, 19 Minuten Workout füllen nicht, 20 Minuten Meditation zählen nicht. `zusatz-s8-noalc` (Tracker `builtin.noalc`) zeigt `challengeGoalLine_<itemId>` und `challengeAutoLabel_<itemId>` ohne Eintragen-Knopf. Gemischte Stufen (Variante `stufen-gemischt`: Impuls-Stufe, dann Ziel-Stufe) zeigen am Impuls-Tag `challengeImpulseText`, am Ziel-Tag `challengeGoalLine_<itemId>`. UI, `KetteZielStufeUITests`: `testSitzungFuelltTagDerZielStufe` (2 Minuten), `testZuWenigMinutenFuelltNicht` (1 Minute), `testVarianteMinutesAendertSchwelle`, `testGemischteStufenZeigenJeTagDieRichtigeZeile`, `testBewegungAmTagFuelltNachWorkout`, `testBewegungAmTagMeditationZaehltNicht`, `testNoalcKarteIstQuelleTracker`.
- **AC-G-16 (E8):** Bestand `tracker_create` am Bildschirm: die Statusanzeige trägt die Kennung `trackerStatus_<mode>` (ca. 3 Zeilen in `TrackerRow.swift`); je Modus (Ja/Nein, Stufen, Bewusstsein, Vermeiden und die Felder `levels`, `dailyGoal`) zeigt der Bildschirm den gelieferten Wert. UI, `ClaudeGewohnheitUITests`: sechs neue Fälle `testBestandJaNeinZeigtStatus`, `testBestandStufenZeigtStatus`, `testBestandBewusstseinZeigtStatus`, `testBestandVermeidenZeigtStatus`, `testBestandTagesZielZeigtZaehlerStand`, `testBestandStufenZahlZeigtAnzahl` (Auswahl der sechs: Annahme O6). Lesen der Zahlen aus dem Label, kein fester deutscher Text.
- **AC-G-17 (E6):** `joker`, `dayStartHour` und `fulfilled.rule entered` wirken im Verhalten. Unit, `LeanHealthTimerTests/ClaudeTrackerWirkungTests`: `testJokerAendertStreakBeiGleichenEintraegen`, `testDayStartHourVerschiebtDenTag`, `testEnteredGleichFehlendeFulfilledRegel`.
- **AC-G-18 (E5):** Grenze `goal.trackerId` `own.<uuid>` und `claude.<id>` am Bildschirm ist mit den Belegstellen der Entscheidung E5 in der Tabelle und im Abschlusskommentar benannt; Unit `ClaudeTrackerAnnahmeTests` Z. 852, `ClaudeChallengeAnnahmeTests` Z. 484 und Dienst `mcp-habit.test.ts` Z. 236 bis 252 laufen grün (`Executed N tests`, N ≥ 1).

**Ablehnung am Dienst-Aufruf (D6)**

- **AC-G-19:** Der Dienst lehnt ab mit Feldpfad, Grund und Ausweg, nichts wird gespeichert (Anzahl Lieferungen unverändert). Dienst, `kette-gewohnheiten.test.ts`, je Fall ein Test; Pfade aus dem Prüfer (`tracker.ts`, `challenge.ts`):

| Test | Fall | Pfad |
|---|---|---|
| `testAnswerTypeCheckWirdAbgelehnt`, `testAnswerTypeCountWirdAbgelehnt`, `testAnswerTypeLevelsWirdAbgelehnt` | `answer.type` `check`, `count`, `levels` | `/items/0/answer/type` |
| `testAnswerMinNullWirdAbgelehnt`, `testAnswerMinZweiWirdAbgelehnt` | `answer.min` 0 und 2 | `/items/0/answer/min` |
| `testFulfilledValueNullWirdAbgelehnt`, `testFulfilledValueSechsWirdAbgelehnt` | `fulfilled.value` 0 und 6 | `/items/0/fulfilled/value` |
| `testAtMostAnTaeglicherKarteWirdAbgelehnt` | `fulfilled.rule atMost` ohne `rhythm` | `/items/0/fulfilled/rule` |
| `testSaboteurMitSkalaWirdAbgelehnt`, `testSaboteurMitNotizWirdAbgelehnt` | `saboteur` mit Skala bzw. Notiz (E1) | `/items/0/type` bzw. `/items/0/answer/type` |
| `testAnswerMitLevelsWirdAbgelehnt`, `testAnswerMitDailyGoalWirdAbgelehnt`, `testAnswerMitJokerWirdAbgelehnt`, `testAnswerMitDayStartHourWirdAbgelehnt` | `answer` zusammen mit `levels`, `dailyGoal`, `joker`, `dayStartHour` (`mode` mit `answer`: Bestand Prüfer `answer mit mode wird abgelehnt`) | `/items/0/levels`, `/items/0/dailyGoal`, `/items/0/joker`, `/items/0/dayStartHour` |
| `testMomentAnZielStufeWirdAbgelehnt` | `moment` im Inhalt einer Ziel-Stufe | `/items/0/stages/0/content/moment` |
| `testNullStufenWerdenAbgelehnt` | `stages` leer (0 Stufen; sieben Stufen: Bestand `challenge_create: sechs Stufen gültig, sieben abgelehnt mit Pfad /items/0/stages`) | `/items/0/stages` |
| `testStufeUeberNeunzigTageWirdAbgelehnt` | eine Stufe mit `days` 91 (Regel `checkInt 1..CHALLENGE_MAX_DAYS`, `challenge.ts` Z. 95) | `/items/0/stages/0/days` |
| `testGesamtdauerUeberNeunzigTageWirdAbgelehnt` | zwei Ziel-Stufen mit 50 und 41 Tagen, zusammen 91 (Regel `totalDays`, `challenge.ts` Z. 116) | `/items/0` |
| `testUpdateOhneStartdatumWirdAbgelehnt` | `item_update` einer Challenge ohne `startDate` in `fields` (Geklärte Frage 2) | `/items/0/startDate` |
| `testUnbekannterTrackerBleibtAbgelehnt` | `goal.trackerId` `own.…` ohne Lieferung | `/items/0/stages/0/content/goal/trackerId` |
| `testImpulsesAnTrackerCreateWirdAbgelehnt` | `impulses` an `tracker_create` (der Prüfer führt das Feld für Tracker nicht, `tracker.ts` Z. 12 `ALLOWED`); Ausweg: immer dieselbe Frage als `text` oder ein Stufenplan mit `challenge_create` | `/items/0/impulses` (abgeleitet, O12) |

  Die vorhandene Ablehnung des Antwortart-Wechsels (`antwortart-wechsel.test.ts`) bleibt unverändert grün. Die genauen Pfade der Zeilen „`answer` mit …“ und „`moment`“ folgen `noUnknown`/`M.unknown(ptr(base, key))` des Prüfers (`tracker.ts` Z. 164, `challenge.ts` Z. 85); zeigt der erste Lauf einen anderen Pfad, gilt der des Prüfers und die Tabelle wird angepasst (Annahme O12).

**Fassung und ältere App (AC-5, D5)**

- **AC-G-20:** Fassung: Der Dienst schreibt `hhhaven.delivery/2` für `answer.type note`, einen Impuls mit `kind: question`, einen Impuls mit `kind: impulse` (`usesV2`: Impuls mit `moment` und `kind`), Stufenplan (Paar S7) und Ziel-Stufe (Paar S8) und liefert es nicht an eine App, die nur `1` meldet (Lieferung bleibt `waiting`). Dienst, `kette-gewohnheiten.test.ts`: `testFassungNotizIstZwei`, `testFassungKindQuestionIstZwei`, `testFassungKindImpulseIstZwei`, `testFassungStufenplanS7IstZweiUndWartetBeiAlterApp`, `testFassungZielStufeS8IstZweiUndWartetBeiAlterApp`. `fulfilled` ist nie allein lieferbar (Prüfer: `fulfilled ohne answer wird abgelehnt`, Bestand), seine Fassung folgt der von `answer`. Die UI-seitige Annahme je Angabe (Skala, Stufenplan, Ziel-Stufe) besteht schon im Bestand; kein neuer App-Test.

**Neustart, Ändern, Zurücknehmen (AC-4, AC-6, D4, D8)**

- **AC-G-21:** Neustart (AC-4): Karte S6, Stufenplan S7 und Ziel-Stufe S8 aus der Kette überstehen einen Neustart der App (`uitest-disk-store`, `uitest-reset-store` nur im ersten Start). UI: `KetteKarteUITests/testKarteUeberstehtNeustart`, `KetteStufenplanUITests/testStufenplanUeberstehtNeustart`, `KetteZielStufeUITests/testZielStufeUeberstehtNeustart`.
- **AC-G-22:** Ändern (AC-6): `item_update` je S6, S7, S8 erzeugt `update.delivery` (Revision 2) wie in der Datei; Dienst-Test mit Startdatum (Geklärte Frage 2) und UI-Test „geänderte Angabe sichtbar“. Dienst, `kette-gewohnheiten.test.ts`: `testUpdateKarteSchlafCheck`, `testUpdateStufenplanDehnen` (Update mit `startDate` „+1“ wird angenommen und gleicht der Datei), `testUpdateZielStufeMeditation`, je `update.delivery` gleich der Datei und Revision 2; UI: `KetteKarteUITests/testUpdateAendertKarte`, `KetteStufenplanUITests/testUpdateAendertStufenplan`, `KetteZielStufeUITests/testUpdateAendertZielStufe`. Nur diese drei Paare tragen `update` und `withdraw`.
- **AC-G-23:** Zurücknehmen (AC-6): `item_withdraw` je S6, S7, S8 erzeugt `withdraw.delivery` (Fassung `/1`, `kind: withdrawal`); die Karte verschwindet aus „Heute“, nichts bleibt geplant (kein Punkt, keine Karte, keine Stufe), die Gewohnheit bleibt mit ihrem Verlauf. Dienst: `testWithdrawKarteSchlafCheck`, `testWithdrawStufenplanDehnen`, `testWithdrawZielStufeMeditation`; UI: `KetteKarteUITests/testWithdrawNimmtKarteAusHeute`, `KetteStufenplanUITests/testWithdrawNimmtStufenplanAusHeute`, `KetteZielStufeUITests/testWithdrawNimmtZielStufeAusHeute`, jeweils mit Prüfung „nichts bleibt geplant“.

**Umfang, Oberfläche, Durchlauf (D7, D9, D11, D12)**

- **AC-G-24 (Umfang):** App-Code höchstens 250 Zeilen (erwartet rund 10 in zwei Dateien: `ChallengeTodayCard.swift` und `TrackerRow.swift`); keine Funktion über 50 Zeilen; die Dateien aus „Nicht anfassen“ ohne Diff gegen `origin/main`. Skript `Tests/release/test-233-umfang.sh`.
- **AC-G-25 (D9):** Kein neuer sichtbarer Text, kein neues Design, keine neue Oberfläche, kein Hinweis „von Claude“. Ausnahmen, ausdrücklich: (1) die Kennungen `challengeSymbol` und `trackerStatus_<mode>`; (2) die zwei `accessibilityValue` an `challengeMoment` und `challengeDayLabel` (nur für Tests, keine sichtbare Änderung); (3) eine Korrektur an der betreffenden App-Stelle, falls ein Wirkungstest einen echten Fehler zeigt (wie `fulfilled` in S9); dann benennt der Abschlusskommentar den Fehler, die Stelle und die Zeilen. Prüfung: Diff der Swift-Dateien zeigt außer (3) nur `accessibilityIdentifier`-/`accessibilityValue`-Zeilen; `Localizable.xcstrings` unverändert.
- **AC-G-26 (D7, D11, D12):** Bestand und Durchlauf: Unit-Suite, die UI-Klassen `KarteFrageSkalaUITests`, `ChallengeHeuteKarteUITests`, `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `ChallengeBeendenUITests`, `ClaudeGewohnheitUITests`, `KarteWocheUITests`, `KetteGeruestUITests`, die drei neuen Klassen, Dienst-Suite, Prüfer-Suite und `Scripts/test-vertrag.sh` sind grün, jeweils mit `Executed N tests`, N ≥ 1. Durchlauf im Simulator als Nutzer mit dem Stand, der ausgeliefert wird (iPhone 17 Pro, iOS 27.2): Lieferung `s7-dehnen-einfuehren` einspeisen, Karte „Stufe 1 von 3“, späterer Tag, Neustart, Aktualisieren, Zurücknehmen; Bilder über `simctl recordVideo` und `ffmpeg`; nichts auf Hennings Geräten.

Dieselben Kriterien als Liste (Wortlaut kurz, für die Werkzeuge des Workflows):

- **AC-G-1:** Die zehn Paare tragen `delivery`; der Dienst erzeugt aus `input` genau diese Lieferung; Lieferprobe = Paar `s7-dehnen-einfuehren` (Dienst und UI, beide zuerst rot).
- **AC-G-2:** `normalized` ersetzt `items[].startDate` durch „+N“ zu `createdAt` (Funktionstest Versatz 0, 1, 30); `kette.ts` hat `withStartDates` für `input` und `update.input.fields`.
- **AC-G-3:** `ChainDelivery(file, startDaysAgo:)` ändert nur `deliveryId` und `startDate`.
- **AC-G-4:** `ChainDelivery.allFiles` enthält die zehn Gewohnheiten-Paare.
- **AC-G-5:** `vertrag.test.ts` besteht unverändert mit den zehn Paaren.
- **AC-G-6:** `saboteur` mit Skala wird bei `/items/0/type` abgelehnt, mit Notiz weiter bei `/items/0/answer/type` (E1).
- **AC-G-7:** `builtin.noalc` als Stufen-Ziel ist immer bekannt (E4).
- **AC-G-8:** Vertrag im selben Änderungssatz (Z. 128 ersetzt, Z. 140 beschrieben); `Scripts/test-vertrag.sh` ohne Änderung grün im Standardlauf.
- **AC-G-9:** Die Tabelle „Angabe → Wirkungstest“ ist vollständig und maschinell geprüft (Skript).
- **AC-G-10:** Notiz an der Karte wirkt (`note: false`, `note: true`, `answer.type note`).
- **AC-G-11:** Symbol der Karte hat die Kennung `challengeSymbol` und wirkt.
- **AC-G-12:** `challengeMoment` trägt den Wert `day` bzw. `evening` und wirkt.
- **AC-G-13:** `description` erscheint vor dem Starttag (`challengeDescription`).
- **AC-G-14:** Stufenzahl und Tagesanzeige wirken (`challengeDayLabel`, Wert `stage/count day/length`).
- **AC-G-15:** Ziel-Stufen füllen sich aus echter Sitzung (genau Stufenziel füllt, eine Minute weniger nicht), gemischte Stufen, Workout, Tracker.
- **AC-G-16:** Bestand `tracker_create` am Bildschirm über `trackerStatus_<mode>`.
- **AC-G-17:** `joker`, `dayStartHour`, `entered` wirken im Verhalten (Unit).
- **AC-G-18:** Grenze E5 mit Belegstellen benannt.
- **AC-G-19:** Ablehnungen am Dienst-Aufruf mit Pfad, Grund, Ausweg; nichts gespeichert.
- **AC-G-20:** Fassungsregeln `/2` je Angabe belegt.
- **AC-G-21:** Neustart für Karte, Stufenplan, Ziel-Stufe.
- **AC-G-22:** Ändern für Karte, Stufenplan, Ziel-Stufe.
- **AC-G-23:** Zurücknehmen für Karte, Stufenplan, Ziel-Stufe; nichts bleibt geplant.
- **AC-G-24:** App-Code unter 250 Zeilen (erwartet rund 10 in zwei Dateien); „Nicht anfassen“ ohne Diff.
- **AC-G-25:** Kein neuer sichtbarer Text; Ausnahmen: zwei Kennungen, zwei `accessibilityValue`, Korrektur bei echtem Fehler (im Abschlusskommentar benannt).
- **AC-G-26:** Bestand grün mit `Executed N tests`, N ≥ 1; Durchlauf im Simulator.

## Maßstab #229 (AC-1 bis AC-16) und Epic #160 (D1 bis D14)

Der Abschlusskommentar von #233 nennt jedes Kriterium einzeln mit Beleg; diese Spec sagt, ob es den Schnitt betrifft. Der Wortlaut der AC steht im Issue #229; hier steht die Zuordnung (am 2026-12-07 gegen den Wortlaut im Issue #229 abgeglichen, siehe O1).

| Kriterium | Gegenstand | Betrifft diesen Schnitt | Beleg |
|---|---|---|---|
| AC-1 | Tabelle Angabe → Wirkung (Bestand eingeschlossen) | ja, Bereich Gewohnheiten | AC-G-9, Tabelle unten |
| AC-2 | Wirkung je Angabe | ja | AC-G-10 bis AC-G-18 |
| AC-3 | geschlossene Kette | ja, zehn Paare | AC-G-1 bis AC-G-5 |
| AC-4 | Neustart | ja, S6, S7, S8 | AC-G-21 |
| AC-5 | ältere App | ja | AC-G-20 |
| AC-6 | Ändern und Zurücknehmen | ja | AC-G-22, AC-G-23 |
| AC-7a bis AC-7d | Nebenbefunde | nein (Schnitt 0, erledigt) | Abschlusskommentar #229 |
| AC-8 | Abschluss, Tabellen für #229 | Zuarbeit: Tabelle und Belege aus diesem Schnitt kommen in den Abschlusskommentar von #233 und nach #229; #229 bleibt offen bis nach Schnitt 3 | Definition of Done |
| AC-9 bis AC-12 | Live Activity und Sperrbildschirm (Meditation) | nein (#235; die Abweisung „Stille bis Tippen“ kam in Schnitt 0) | – |
| AC-13 bis AC-16 | Nachträge zu den Wochenkarten | nein (Schnitt 0) | – |
| D1 | Lieferprobe zuerst | ja | AC-G-1 (`s7`, Dienst und UI) |
| D2 | Kette geschlossen | ja | AC-G-1 bis AC-G-5 |
| D3 | Wirkung je Angabe | ja | AC-G-6 bis AC-G-18 |
| D4 | echter Weg | ja | AC-G-15, AC-G-21 |
| D5 | ältere App | ja | AC-G-20 |
| D6 | Ablehnung | ja | AC-G-6, AC-G-19 |
| D7 | Bestand | ja | AC-G-26 |
| D8 | Ändern und Zurücknehmen | ja | AC-G-22, AC-G-23 |
| D9 | Oberfläche | ja (nur Kennungen und Werte) | AC-G-25 |
| D10 | Vertrag | ja | AC-G-8 |
| D11 | Tests | ja | AC-G-24, AC-G-26 |
| D12 | Durchlauf | ja | AC-G-26 |
| D13 | Nebenbefunde | nein (Schnitt 0) | – |
| D14 | Gegenprüfung | nein (nach Auslieferung durch den Tech Lead) | – |

## Paare unter `Contracts/deliveries/vertrag/`

Zehn Paare. Jedes trägt `input` und `delivery` (festes `createdAt`, festes `startDate` bei Challenges, `itemId` im Muster `claude.<name>-<kennung>`). `variants` trägt ein Paar nur, wenn jede Variante einen eigenen Belegwert hat; `update` (mit `startDate` bei Challenges, Revision 2) und `withdraw` (Fassung `/1`, `kind: withdrawal`) tragen nur die drei Paare, die AC-G-22 und AC-G-23 belegen. Abweichung vom Auftrag („sechs erweitert um `delivery`, `variants`, `update`, `withdraw`“): Varianten, `update` und `withdraw` ohne Test würden nur mitgeschleppt und entfallen; es bleiben `delivery` für alle zehn. Die Dateien unter `valid/` bleiben unverändert (D7). Bekannte Abweichungen `valid/` gegen Dienst, die dadurch im Bestand stehen bleiben: Fassung `/1` statt `/2` bei Stufenplänen, `challenge-goal-meditation-einueben` mit einer statt drei Stufen, `challenge-handy-essen` mit anderem Text. Kein Paar erhält einen Text „von Claude“.

| Datei | Werkzeug | Inhalt | Stand |
|---|---|---|---|
| `s3-handy-beim-essen-weg` | `challenge_create` | 1 Stufe, 7 Impulse, `moment: day` | erweitern: `delivery`, Varianten |
| `s6-schlaf-check` | `tracker_create` | Skala, `note: true`, `fulfilled entered`, Frage | erweitern: `delivery`, Variante, `update`, `withdraw` |
| `zusatz-s6-abendrueckblick` | `challenge_create` | 14 Tage `kind: question`, `moment: evening` | erweitern: `delivery`, Variante |
| `zusatz-s6-dankbarkeit` | `tracker_create` | `answer.type note` | erweitern: `delivery` |
| `s7-dehnen-einfuehren` | `challenge_create` | 3 Impuls-Stufen (3, 4, 7 Tage) | erweitern: `delivery`, Varianten, `update`, `withdraw` |
| `s8-meditation-einueben` | `challenge_create` | 3 Ziel-Stufen (2, 5, 10 Minuten Meditation) | erweitern: `delivery`, Varianten, `update`, `withdraw` |
| `zusatz-s7-meditation-einueben` | `challenge_create` | 3 Impuls-Stufen | neu: `delivery` |
| `zusatz-s7-abendroutine` | `challenge_create` | 3 Impuls-Stufen | neu: `delivery` |
| `zusatz-s8-bewegung-am-tag` | `challenge_create` | 1 Ziel-Stufe Workout (20 Minuten, 14 Tage, Annahme O10) | neu: `delivery`, Variante |
| `zusatz-s8-noalc` | `challenge_create` | 1 Ziel-Stufe Tracker `builtin.noalc` | neu: `delivery`, Variante |

Varianten (Name, geänderte Angabe, Beleg; jede Variante hat mindestens einen Test in der Spalte „Test“, der Dienst-Test je Paar ist eine Schleife über alle Varianten des Paares wie `testKetteVariantenErzeugenDelivery` in `karte-s9.test.ts`):

| Paar | Variante | Geänderte Angabe | Test |
|---|---|---|---|
| `s3-handy-beim-essen-weg` | `moment-evening` | `stages.0.content.impulses.0.moment` → `evening` | UI `testVarianteMomentEveningAnS3` (AC-G-12); Dienst `testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg` |
| `s3-handy-beim-essen-weg` | `symbol` | `symbol` → anderes Symbol | UI `testVarianteSymbolAendertDieAnzeige` (AC-G-11); Dienst wie oben |
| `s6-schlaf-check` | `note-false` | `answer.note` → `false` | UI `testVarianteNoteFalseZeigtKeinNotizfeld` (AC-G-10); Dienst `testKetteVariantenErzeugenDeliverySchlafCheck` |
| `zusatz-s6-abendrueckblick` | `kind-impulse` | `stages.0.content.impulses.0.kind` → `impulse` | UI `testVarianteKindImpulseZeigtImpulsText` (`challengeImpulseText` statt `challengeQuestionText`, AC-G-10); Dienst `testFassungKindImpulseIstZwei` |
| `s7-dehnen-einfuehren` | `stufen-zwei` | `stages` auf die ersten zwei Stufen | UI `testVarianteStufenzahlZwei` (AC-G-14); Dienst `testKetteVariantenErzeugenDeliveryDehnenEinfuehren` |
| `s7-dehnen-einfuehren` | `stufen-sechs` | `stages` auf sechs Stufen (Obergrenze) | nur Dienst `testKetteVariantenErzeugenDeliveryDehnenEinfuehren`; die Anzeige „von N“ ist durch `stufen-zwei` belegt, die Obergrenze ist die Wirkung dieser Variante (Annahme O13: Impuls-Anzahl je Stufe muss `days` entsprechen) |
| `s8-meditation-einueben` | `minutes-andere` | `stages.0.content.goal.minutes` 2 → 3 | UI `testVarianteMinutesAendertSchwelle` (AC-G-15); Dienst `testKetteVariantenErzeugenDeliveryMeditationEinuebenS8` |
| `s8-meditation-einueben` | `stufen-gemischt` | erste Stufe wird Impuls-Stufe | UI `testGemischteStufenZeigenJeTagDieRichtigeZeile` (AC-G-15); Dienst `testKetteVariantenErzeugenDeliveryMeditationEinuebenS8` |
| `zusatz-s8-bewegung-am-tag` | `minutes-andere` | `stages.0.content.goal.minutes` 20 → 30 | nur Dienst `testKetteVariantenErzeugenDeliveryBewegungAmTag`; die Anzeige der Schwelle ist durch `minutes-andere` an `s8-meditation-einueben` belegt (gleiche Angabe `goal.minutes`) |
| `zusatz-s8-noalc` | `quelle-meditation` | `stages.0.content.goal` → Meditation mit Minuten | nur Dienst `testKetteVariantenErzeugenDeliveryNoalc`; die Anzeige der Quelle Meditation ist durch `s8-meditation-einueben` belegt |

Die Dienst-Tests der Varianten heißen je Paar: `testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg`, `testKetteVariantenErzeugenDeliverySchlafCheck`, `testKetteVariantenErzeugenDeliveryDehnenEinfuehren`, `testKetteVariantenErzeugenDeliveryMeditationEinuebenS8`, `testKetteVariantenErzeugenDeliveryBewegungAmTag`, `testKetteVariantenErzeugenDeliveryNoalc`; die Abendrückblick-Variante prüft `testFassungKindImpulseIstZwei` (AC-G-20). Die Zeile `s6-schlaf-check` verweist auf `testKetteVariantenErzeugenDeliverySchlafCheck`. Die Namen der Varianten sind Dateinamen-Schlüssel in `variants[].name`. Inhalte der vier neuen Paare orientieren sich an `valid/challenge-meditation-einueben.json`, `challenge-abendroutine.json`, `challenge-goal-bewegung-am-tag.json` und `challenge-goal-noalc.json`; sie werden vom Dienst aus der Eingabe erzeugt, nicht von Hand geschrieben (Pflege der Datei von Hand ohne Schalter zum Neuschreiben, wie bei S9). Die genauen Texte legt die Umsetzung mit dem ersten roten Test fest (Annahme O3).

## Angabe → Wirkungstest (Abnahmekriterium des Issues)

Je Zeile: Wirkung in der App, Ablehnung mit Grund, oder dokumentierte Grenze. Kein Eintrag „fehlt“. „Bestand“ = Test aus dem Kontext (Stand `origin/main` 791244b), bleibt gültig. Testnamen stehen in Backticks und kommen wörtlich in den Testdateien vor (Prüfung durch das Skript, AC-G-9); Bestandstests heißen genau wie dort.

**`tracker_create`**

| Angabe | Wirkung / Ablehnung / Grenze | Ebene und Test |
|---|---|---|
| `name` | Titel der Karte bzw. Zeile | UI `testSchlafCheckZeigtNotizfeld` (Karte über den gelieferten Namen gefunden), Bestand `testSchlafCheckErscheintAlsKarteUnterHeute`, Bestand `testGelieferteGewohnheitErscheintOhneKennzeichen` |
| `symbol` | Symbol der Karte | UI `testKarteZeigtGeliefertesSymbol` (Paar `s6-schlaf-check`, also `tracker_create`); für `challenge_create` `testVarianteSymbolAendertDieAnzeige` an S3 (`challengeSymbol`, AC-G-11) |
| `type` `good` | Wirkung: Gewohnheit wie vorgesehen | UI `testSchlafCheckZeigtNotizfeld`, Bestand `testGelieferteGewohnheitErscheintOhneKennzeichen` |
| `type` `saboteur` mit `answer` Skala | **Ablehnung** `/items/0/type` (E1) | Prüfer `saboteur mit Skala wird abgelehnt`, Dienst `testSaboteurMitSkalaWirdAbgelehnt` |
| `type` `saboteur` mit `answer` Notiz | **Ablehnung** `/items/0/answer/type` (unverändert) | Prüfer `saboteur mit Antwort note wird abgelehnt`, Dienst `testSaboteurMitNotizWirdAbgelehnt` |
| `type` `saboteur` ohne `answer` (Bewusstsein, Vermeiden) | Wirkung: Statusanzeige | UI `testBestandBewusstseinZeigtStatus`, `testBestandVermeidenZeigtStatus` (`trackerStatus_<mode>`, E8) |
| `answer.type` `scale` | Wirkung: Skala 1 bis 5 an der Karte | UI `testSchlafCheckZeigtNotizfeld`; Bestand `testAntwortVierOhneNotizUndNotizSpaeter` |
| `answer.type` `note` | Wirkung: Notiz-Karte | UI `testDankbarkeitKarteMitNotiz`; Dienst `testFassungNotizIstZwei`; Bestand `testDankbarkeitMitNotizSchliesstAb` |
| `answer.type` `check`, `count`, `levels` | **Ablehnung** `/items/0/answer/type` | Dienst `testAnswerTypeCheckWirdAbgelehnt`, `testAnswerTypeCountWirdAbgelehnt`, `testAnswerTypeLevelsWirdAbgelehnt` |
| `impulses` an `tracker_create` | Ablehnung: Text des Tages je Tag gibt es nur am Stufenplan (`challenge_create`); der Vertrag (`lieferformat.md` Z. 126, Spalte Werkzeug) nennt heute fälschlich beide Werkzeuge und wird im selben Änderungssatz berichtigt | Dienst `testImpulsesAnTrackerCreateWirdAbgelehnt` (AC-G-19) |
| `answer.goal` (`type`, `minutes`, `trackerId`) | Wirkung und Ablehnungen seit S9 (nur bei `answer.type` `auto`, Wochenkarte); belegt in S9/Schnitt 0, nicht Gegenstand dieses Schnitts | Bestand Dienst `testKraftWirdAngenommen`, `testKarteQuelleTrackerWirdAngenommen`, `testAutoZielUnbekannterTypWirdAbgelehnt` (`karte-s9.test.ts`); Bestand UI `testQuelleWorkoutGegenMeditation` |
| `answer.type` `auto` | Wirkung seit S9 (Karte mit Quelle, Wochenstand); belegt in S9/Schnitt 0 | Bestand UI `testKraftDreimalDieWocheZeigtNullVonDrei`, `testQuelleWorkoutGegenMeditation`; Bestand Dienst `testKraftWirdAngenommen` |
| `answer.note` (Skala) | Notizfeld an/aus | UI `testVarianteNoteFalseZeigtKeinNotizfeld` (`challengeInlineNote`) |
| `answer.min`, `answer.max` | nur 1 und 5 erlaubt, sonst Ablehnung | Dienst `testAnswerMinNullWirdAbgelehnt`, `testAnswerMinZweiWirdAbgelehnt`; Bestand Prüfer `answer.max 7 wird abgelehnt` |
| `text` | die Frage der Karte | UI `testSchlafCheckZeigtNotizfeld`; Bestand `testWortlautKarteSkala` |
| `fulfilled.rule entered` | Wirkung im Verhalten (gleich fehlend; ohne `rhythm` die Vorgabe) | Unit `testEnteredGleichFehlendeFulfilledRegel` (E6) |
| `fulfilled.rule atLeast` | nur mit `rhythm`; Wirkung seit S9 | Bestand UI `testErfuelltRegelBeiEintragDrei`; Bestand Dienst `testAtLeastAnTaeglicherKarteWirdAbgelehnt` |
| `fulfilled.rule atMost` täglich | **Ablehnung** `/items/0/fulfilled/rule` | Dienst `testAtMostAnTaeglicherKarteWirdAbgelehnt` |
| `fulfilled.rule` `atMost` mit `rhythm` (`value` 1 bis 5) | Wirkung seit S9: der Tag zählt, wenn der Skalenwert höchstens `value` ist; belegt in S9/Schnitt 0 | Bestand Unit `testScaleAtMostRule`, `testAtLeastAtMostBoundary` (`LeanHealthTimerTests/WeekRhythmTests.swift`) |
| `fulfilled` ohne `answer` | **Ablehnung** (nie allein lieferbar) | Bestand Prüfer `fulfilled ohne answer wird abgelehnt` |
| `fulfilled.value` 0 und 6 | **Ablehnung** `/items/0/fulfilled/value` | Dienst `testFulfilledValueNullWirdAbgelehnt`, `testFulfilledValueSechsWirdAbgelehnt` |
| `fulfilled.value` 1 bis 5 bei `atLeast`/`atMost` mit Skala | Wirkung seit S9: Grenzwert der Erfüllung; belegt in S9/Schnitt 0 | Bestand Unit `testScaleAtLeastThreeRule`, `testAtLeastAtMostBoundary` (`LeanHealthTimerTests/WeekRhythmTests.swift`) |
| `mode` Ja/Nein, Stufen, Bewusstsein, Vermeiden | Statusanzeige je Modus | UI `testBestandJaNeinZeigtStatus`, `testBestandStufenZeigtStatus`, `testBestandBewusstseinZeigtStatus`, `testBestandVermeidenZeigtStatus` (`trackerStatus_<mode>`, E8) |
| `levels` | Anzahl der Stufen | UI `testBestandStufenZahlZeigtAnzahl` |
| `dailyGoal` | Tagesziel am Zähler | UI `testBestandTagesZielZeigtZaehlerStand` |
| `joker` | Wirkung im Streak | Unit `testJokerAendertStreakBeiGleichenEintraegen` (E6) |
| `dayStartHour` | Tagesgrenze | Unit `testDayStartHourVerschiebtDenTag` (E6) |
| `answer` zusammen mit `mode` | **Ablehnung** `/items/0/mode` | Bestand Prüfer `answer mit mode wird abgelehnt` |
| `answer` zusammen mit `levels`, `dailyGoal`, `joker`, `dayStartHour` | **Ablehnung** (Pfad = das Feld) | Dienst `testAnswerMitLevelsWirdAbgelehnt`, `testAnswerMitDailyGoalWirdAbgelehnt`, `testAnswerMitJokerWirdAbgelehnt`, `testAnswerMitDayStartHourWirdAbgelehnt` |
| `rhythm` | Wirkung seit S9 (Wochenstand, Wochenzeile); belegt in S9/Schnitt 0 | Bestand UI `testZweiGegenDreiMalZeigtVonZweiGegenVonDrei`, `testWochenzeileGegenTaeglich`; Bestand Dienst `testRhythmNullMalWirdAbgelehntMitFeldpfadUndAusweg` |
| `why` | nur Vermerk der Lieferung, keine Anzeige | Grenze: `delivery.why` wird geprüft (1 bis 300 Zeichen), nicht angezeigt; Dienst `testKetteSchlafCheckInputErzeugtDelivery` (das `why` steht in der verglichenen Lieferung) |

**`challenge_create`**

| Angabe | Wirkung / Ablehnung / Grenze | Ebene und Test |
|---|---|---|
| `title` | Titel der Karte | Bestand UI `testDehnenEinfuehrenZeigtStufeEinsVonDrei`, UI `testStufe1Von3AusDerKette` |
| `symbol` | Symbol der Karte | UI `testVarianteSymbolAendertDieAnzeige` (Paar `s3-handy-beim-essen-weg`, also `challenge_create`; `challengeSymbol`, AC-G-11) |
| `description` | Text vor dem Starttag | UI `testBeschreibungErscheintVorDemStarttag`, `testBeschreibungVerschwindetAmStarttag` (AC-G-13) |
| `startDate` | Starttag; Fenster am Dienst | UI `testBeschreibungVerschwindetAmStarttag` (`startDaysAgo: 0`), `testStufe2NachDreiTagen`; Dienst `testUpdateOhneStartdatumWirdAbgelehnt`; Bestand Dienst `item_update einer laufenden Challenge mit anderem vergangenen startDate: Fehler START_IN_PAST` |
| `stages[].days`, Stufenzahl | Anzeige „Stufe x von y · Tag x von y“ (Wert der Kennung) | UI `testStufe1Von3AusDerKette`, `testStufe2NachDreiTagen`, `testLetzterTagDerLetztenStufe`, `testVarianteStufenzahlZwei` (AC-G-14) |
| 0 oder 7 Stufen | **Ablehnung** `/items/0/stages` | Dienst `testNullStufenWerdenAbgelehnt`; Bestand Dienst `challenge_create: sechs Stufen gültig, sieben abgelehnt mit Pfad /items/0/stages` |
| Stufe über 90 Tage, Gesamtdauer über 90 Tage | **Ablehnung** `/items/0/stages/0/days` bzw. `/items/0` | Dienst `testStufeUeberNeunzigTageWirdAbgelehnt`, `testGesamtdauerUeberNeunzigTageWirdAbgelehnt` |
| `content.type impulses`, `impulses[].text` | Impuls des Tages | Bestand UI `testCardShowsDayImpulseAndMoment`; UI `testStufe1Von3AusDerKette` |
| `impulses[].moment` `day` / `evening` | `challengeMoment` mit Wert `day` bzw. `evening` | UI `testHandyBeimEssenWegZeigtMomentTag`, `testAbendrueckblickZeigtMomentAbend`, `testVarianteMomentEveningAnS3` (AC-G-12) |
| `impulses[].kind` `question` | Frage des Tages (`challengeQuestionText`), Fassung `/2` | UI `testAbendrueckblickZeigtMomentAbend` (Paar mit `kind: question`); Dienst `testFassungKindQuestionIstZwei`; Bestand UI `testQuestionDayShowsHeaderQuestionNoteField` |
| `impulses[].kind` `impulse` | Impuls des Tages (`challengeImpulseText`), Fassung `/2` | UI `testVarianteKindImpulseZeigtImpulsText`; Dienst `testFassungKindImpulseIstZwei` |
| `impulses[].question` | Frage zusätzlich zum Impuls | Bestand UI `testSheetShowsQuestionAsHeading` |
| `content.type goal`, `goal.type` `meditation`, `workout` | füllt sich aus Sitzung | UI `testSitzungFuelltTagDerZielStufe`, `testBewegungAmTagFuelltNachWorkout`, `testBewegungAmTagMeditationZaehltNicht` (AC-G-15); Bestand `testMeditationEinuebenFuelltSichVonSelbst` |
| `goal.minutes` | Schwelle der Sitzung | UI `testZuWenigMinutenFuelltNicht`, `testVarianteMinutesAendertSchwelle` |
| `goal.type tracker`, `trackerId` `builtin.noalc` | Tracker NoAlc als Quelle; im Prüfer immer bekannt (E4) | UI `testNoalcKarteIstQuelleTracker`; Dienst `testKetteNoalcInputErzeugtDelivery`; Prüfer `knownTrackers fehlt: builtin.noalc ist immer bekannt` |
| `goal.trackerId` `own.<uuid>`, `claude.<id>` | **Grenze** (E5): am Bildschirm nicht herstellbar | Unit `ClaudeTrackerAnnahmeTests` Z. 852, `ClaudeChallengeAnnahmeTests` Z. 484, Dienst `mcp-habit.test.ts` Z. 236 bis 252 (Bestand `challenge_create: Ziel-Stufe auf Tracker aus der Abschrift (Claude, eigen, builtin.noalc)`) |
| unbekannte `trackerId` | **Ablehnung** `/items/0/stages/0/content/goal/trackerId` | Dienst `testUnbekannterTrackerBleibtAbgelehnt`; Bestand `challenge_create: Ziel-Stufe auf unbekannten Tracker -> isError mit Pfad, nichts gespeichert` |
| gemischte Stufen | je Tag die passende Zeile | UI `testGemischteStufenZeigenJeTagDieRichtigeZeile` |
| `moment` an Ziel-Stufe | **Ablehnung** `/items/0/stages/0/content/moment` | Dienst `testMomentAnZielStufeWirdAbgelehnt` |
| `why` | nur Vermerk, keine Anzeige | Grenze wie bei `tracker_create`; Dienst `testKetteDehnenEinfuehrenInputErzeugtDelivery` |

## Scope

Grenze: App-Code höchstens 250 Zeilen (erwartet rund 10); Tests, `Contracts/`, `server/`, `Scripts/`, Katalog und `DOCS/` zählen nicht; Funktionen höchstens 50 Zeilen; höchstens 5 App-Dateien (erwartet 2).

**Summe:** App-Code 2 Dateien, rund 10 Zeilen; Dienst 4 Dateien (3 Test, `forms.ts`); Prüfer 5 Dateien (2 Quell-, 2 Test-, 1 `invalid/`-Datei); Tests App 8 Dateien (davon 3 neue UI-Klassen, 1 neue Unit-Klasse, 1 Skript); Contracts 10 Paare; Doku 3 Dateien (`lieferformat.md`, `Meditationstimer iOS/CLAUDE.md`, diese Spec). Gesamt 32 Dateien, davon nur 2 zählen zur Grenze.

### App-Code (zählt zur Grenze von 250 Zeilen)

| Datei | Änderung | Zeilen ca. |
|---|---|---|
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: Kennung `challengeSymbol` (Z. 252), `accessibilityValue` an `challengeMoment` (Z. 391) und an `challengeDayLabel` (Z. 259, mit kleiner Hilfsvariable) | 6 |
| `Meditationstimer iOS/Tracker/TrackerRow.swift` | MODIFY: Kennung `trackerStatus_<mode>` an der Statusanzeige (E8) | 3 |

Zusätzlich möglich, nur wenn ein Wirkungstest einen echten Fehler zeigt (wie `fulfilled` in S9): Korrektur an der betreffenden App-Stelle (AC-G-25 (3)). Platz bis 250 Zeilen ist da; reißt die Grenze, wird geschnitten, nicht gedehnt.

### Dienst (zählt nicht)

| Datei | Änderung |
|---|---|
| `server/test/kette.ts` | MODIFY: `withStartDates` für `input` und `update.input.fields`, `normalized` mit Startdatum-Versatz, Helfer für Update und Withdraw falls nötig |
| `server/test/kette-geruest.test.ts` | MODIFY: Funktionstest `normalized`, Platzhalter-Test |
| `server/test/kette-gewohnheiten.test.ts` | CREATE: 10 Ketten, 6 Varianten-Tests, 3 Update, 3 Withdraw, 21 Ablehnungen, 5 Fassungstests (48) |
| `server/src/forms.ts` | MODIFY: ein Satz (E1, E4) |

### Prüfer (zählt nicht)

| Datei | Änderung |
|---|---|
| `Contracts/validator/src/tracker.ts` | MODIFY: `saboteur` mit `answer` `scale` bei `type` ablehnen (E1) |
| `Contracts/validator/src/challenge.ts` | MODIFY: `builtin.noalc` als Stufen-Ziel immer bekannt (E4) |
| `Contracts/validator/test/karte-s6.test.ts` | MODIFY: Z. 28 bis 33 umdrehen (neuer Test `saboteur mit Skala wird abgelehnt`, Rest `good mit Skala oder Notiz sind gültig`); Z. 26 unverändert |
| `Contracts/validator/test/rules.test.ts` | MODIFY: Z. 883 umdrehen (`knownTrackers fehlt: builtin.noalc ist immer bekannt`) |
| `Contracts/deliveries/invalid/tracker-saboteur-scale.json` | CREATE |

### Tests App (zählt nicht)

| Datei | Änderung |
|---|---|
| `LeanHealthTimerUITests/ChainDelivery.swift` | MODIFY: `init(_:startDaysAgo:)`, Startdatum in `base`, `variant`, `update`, `withdraw` |
| `LeanHealthTimerUITests/KetteGeruestUITests.swift` | MODIFY: 3 Tests (AC-G-3, AC-G-4) |
| `LeanHealthTimerUITests/KetteKarteUITests.swift` | CREATE: 14 Tests (S3, S6, Symbol, Notiz, Moment, Beschreibung, Neustart, Ändern, Zurücknehmen) |
| `LeanHealthTimerUITests/KetteStufenplanUITests.swift` | CREATE: 8 Tests (S7) |
| `LeanHealthTimerUITests/KetteZielStufeUITests.swift` | CREATE: 10 Tests (S8) |
| `LeanHealthTimerUITests/ClaudeGewohnheitUITests.swift` | MODIFY: 6 Bestandsfälle |
| `LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift` | CREATE: 3 Tests (E6) |
| `Tests/release/test-233-umfang.sh` | CREATE: Umfang, „Nicht anfassen“, Tabellenprüfung (AC-G-9) |

### Contracts

Sechs Dateien erweitert (`s3-handy-beim-essen-weg.json`, `s6-schlaf-check.json`, `zusatz-s6-abendrueckblick.json`, `zusatz-s6-dankbarkeit.json`, `s7-dehnen-einfuehren.json`, `s8-meditation-einueben.json`); vier neu (`zusatz-s7-meditation-einueben.json`, `zusatz-s7-abendroutine.json`, `zusatz-s8-bewegung-am-tag.json`, `zusatz-s8-noalc.json`); dazu die `invalid/`-Datei oben.

### Doku

`DOCS/vertrag/lieferformat.md` (E1: Z. 128 ersetzen und Zeile in „Wirkt oder wird abgelehnt“; E4: Satz in den S8-Regeln; Z. 140 Beschreibung der Fassungsregel um `answer`, `fulfilled`, `kind` erweitern; Grenze E5 als Satz), `Meditationstimer iOS/CLAUDE.md` (Kennungen `challengeSymbol`, `trackerStatus_<mode>` und die zwei Werte unter „Tageskarte“, kein neuer Abschnitt), diese Spec; im Abschluss Bilder unter `DOCS/artifacts/feat-233-wirkung-gewohnheiten/` (`git add -f`, Ordner ist ignoriert).

## Nicht anfassen

Parallel läuft S10 #178 (Erinnerungen, Branch `origin/worktree-feat-178-erinnerung`). Diese Dateien bleiben ohne Diff:

- `server/test/vertrag.test.ts`
- `Scripts/test-vertrag.sh`
- `LeanHealthTimerUITests/LoeschenRueckfrageUITests.swift`
- `LeanHealthTimerUITests/ReminderListUITests.swift`
- `LeanHealthTimerUITests/DeleteConfirmHelper.swift`
- `Contracts/deliveries/vertrag/s10-*.json`
- alle Erinnerungs-Tests (`ReminderTap*`, `SmartReminderEngine*`, `server/test/mcp-reminder.test.ts`)

`lieferformat.md` wird nur in „Gewohnheiten“ geändert; der Abschnitt „Erinnerung“ bleibt unberührt (Kollisionsgefahr mit S10). Vor der Auslieferung wird der Hauptstand eingearbeitet. Außerdem unverändert: die Dateien unter `Contracts/deliveries/valid/` (D7) und alle Teile des Meditations- und Workout-Bereichs.

## Test Plan

Ein Lauf zählt nur mit `Executed N tests`, N ≥ 1 (`TEST SUCCEEDED` allein beweist nichts). UI-Läufe immer als `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`. UI-Tests prüfen nie festen deutschen Text (CI läuft englisch): nur Kennungen, ihre Werte und ihre Existenz. Dienst-Tests brauchen Postgres (`pg_ctl -D /opt/homebrew/var/postgresql@18 start`, `DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/postgres`, danach stoppen) und `npm run test:local` in `server/`. Vor jedem `xcodebuild`- oder Simulator-Lauf die rechnerweiten Sperren nehmen (`mkdir /tmp/heavy-build.lock`, `mkdir /tmp/loose-ends-testlauf.lock`, `touch /tmp/meditationstimer-uitest.lock`) und danach entfernen; das gilt auch in Aufträgen an Agenten. Nichts auf Hennings Geräten.

### Reihenfolge der roten Tests

1. **Lieferprobe, ein Paar (`s7-dehnen-einfuehren.json`) auf zwei Ebenen, gemeinsam Schritt 1:** UI `KetteStufenplanUITests/testStufe1Von3AusDerKette` (speist `delivery` über `ChainDelivery` ein; rot, weil das Paar kein `delivery` trägt) und Dienst `kette-gewohnheiten.test.ts/testKetteDehnenEinfuehrenInputErzeugtDelivery` (erzeugt genau dieses `delivery` aus `input`; rot aus demselben Grund). Grün heißt: Die Lieferung läuft ohne Zutun in der Karte unter „Heute“. Rot-Protokolle sichern (AC-G-1, AC-G-14).
2. **Gerüst:** `kette-geruest.test.ts/testNormalizedSetztStartdatumAlsVersatz` und `KetteGeruestUITests/testStartDaysAgoSetztNurStartdatumUndDeliveryId` (AC-G-2, AC-G-3).
3. **Dienst:** übrige Ketten und Varianten; `testKetteNoalcInputErzeugtDelivery` (rot bis E4); Ablehnungen (`testSaboteurMitSkalaWirdAbgelehnt` rot bis E1); Ändern und Zurücknehmen; Fassung (AC-G-1, AC-G-6 bis AC-G-8, AC-G-19 bis AC-G-23).
4. **UI:** S3/S6 mit Symbol (rot bis zur Kennung) und Moment (rot bis zum Wert), S7 spätere Tage, S8 mit echter Sitzung, Bestand (AC-G-10 bis AC-G-16, AC-G-21 bis AC-G-23).
5. **Unit:** `joker`, `dayStartHour`, `entered` (AC-G-17).
6. Grün machen in der Reihenfolge: `kette.ts` und `ChainDelivery`; Paar-Dateien; Prüfer (E1, E4) samt Vertrag im selben Änderungssatz; Kennungen und Werte; Skript `test-233-umfang.sh`; Abschlussläufe.

### Automated Tests (TDD RED)

- [ ] Dienst `server/test/kette-gewohnheiten.test.ts`: zehn Ketten (AC-G-1), sechs Varianten-Tests, `testUpdate…`/`testWithdraw…` für S6, S7, S8, die 21 Ablehnungen der Tabelle in AC-G-19, fünf Fassungstests (AC-G-20)
- [ ] Dienst `kette-geruest.test.ts`: `testNormalizedSetztStartdatumAlsVersatz`, `testNormalizedLaesstTrackerOhneStartdatumUnveraendert`, `testWithStartDatesErsetztNurPlatzhalter`
- [ ] Prüfer: `saboteur mit Skala wird abgelehnt` (mit `invalid/tracker-saboteur-scale.json`), `good mit Skala oder Notiz sind gültig`, `knownTrackers fehlt: builtin.noalc ist immer bekannt`; unverändert: `saboteur mit Antwort note wird abgelehnt`
- [ ] Dienst: `vertrag.test.ts` unverändert grün
- [ ] Unit `ClaudeTrackerWirkungTests`: `testJokerAendertStreakBeiGleichenEintraegen`, `testDayStartHourVerschiebtDenTag`, `testEnteredGleichFehlendeFulfilledRegel`
- [ ] UI `KetteGeruestUITests`: `testStartDaysAgoSetztNurStartdatumUndDeliveryId`, `testOhneStartDaysAgoBleibtVersatzDerDatei`, `testAllFilesEnthaeltDieZehnGewohnheitenPaare`
- [ ] UI `KetteStufenplanUITests` (8): `testStufe1Von3AusDerKette`, `testStufe2NachDreiTagen`, `testLetzterTagDerLetztenStufe`, `testVarianteStufenzahlZwei`, `testZusatzPaareS7ZeigenStufe1Von3`, `testStufenplanUeberstehtNeustart`, `testUpdateAendertStufenplan`, `testWithdrawNimmtStufenplanAusHeute`
- [ ] UI `KetteKarteUITests` (14): `testSchlafCheckZeigtNotizfeld`, `testVarianteNoteFalseZeigtKeinNotizfeld`, `testDankbarkeitKarteMitNotiz`, `testKarteZeigtGeliefertesSymbol`, `testVarianteSymbolAendertDieAnzeige`, `testHandyBeimEssenWegZeigtMomentTag`, `testAbendrueckblickZeigtMomentAbend`, `testVarianteMomentEveningAnS3`, `testVarianteKindImpulseZeigtImpulsText`, `testBeschreibungErscheintVorDemStarttag`, `testBeschreibungVerschwindetAmStarttag`, `testKarteUeberstehtNeustart`, `testUpdateAendertKarte`, `testWithdrawNimmtKarteAusHeute`
- [ ] UI `KetteZielStufeUITests` (10): `testSitzungFuelltTagDerZielStufe`, `testZuWenigMinutenFuelltNicht`, `testVarianteMinutesAendertSchwelle`, `testGemischteStufenZeigenJeTagDieRichtigeZeile`, `testBewegungAmTagFuelltNachWorkout`, `testBewegungAmTagMeditationZaehltNicht`, `testNoalcKarteIstQuelleTracker`, `testZielStufeUeberstehtNeustart`, `testUpdateAendertZielStufe`, `testWithdrawNimmtZielStufeAusHeute`
- [ ] UI `ClaudeGewohnheitUITests` (6): `testBestandJaNeinZeigtStatus`, `testBestandStufenZeigtStatus`, `testBestandBewusstseinZeigtStatus`, `testBestandVermeidenZeigtStatus`, `testBestandTagesZielZeigtZaehlerStand`, `testBestandStufenZahlZeigtAnzahl`
- [ ] Skript: `Tests/release/test-233-umfang.sh` (Umfang, „Nicht anfassen“, Tabelle „Angabe → Wirkungstest“: keine Zeile „fehlt“, keine leere Spalte, jeder genannte Testname in den Testdateien); `Scripts/test-vertrag.sh` unverändert grün
- [ ] RED-Beleg: Protokolle der roten Läufe im Issue #233; ausdrücklich benannt, welche Tests schon grün starten und warum

## Seiteneffekte

- Keine neuen Berechtigungen, keine AppStorage-Änderung, keine Datenbankänderung, keine Audio-Dateien, keine neue Abhängigkeit, keine neue Übersetzung (nur Kennungen und Werte).
- Dienst und Prüfer: `saboteur` mit `answer` Skala wird jetzt abgelehnt (vorher angenommen, E1; die App liest ältere Lieferungen weiter wie bisher, kein Eingriff im Leser, Annahme O4). `builtin.noalc` als Stufen-Ziel wird auch ohne Prüfkontext angenommen (vorher abgelehnt, E4).
- Beispieldateien: sechs erweitert, vier neu; `vertrag.test.ts` und `Scripts/test-vertrag.sh` prüfen sie ohne Änderung mit.

## Nicht-Ziele

- Workout (#234), Meditation, Sperrbildschirm (#235), Erinnerungen (S10 #178); Rhythmus und `auto` an `tracker_create` (S9, ausgeliefert).
- Neue Inhaltsarten, neue Felder, Änderung der Fassungsregeln (nur ihre Beschreibung im Vertrag), Schemaänderung der Tracker-Datenbank.
- Neues Design, neuer sichtbarer Text, neue Anlege- oder Bearbeiten-Oberfläche, Hinweis „von Claude“ (PO 2026-11-30).
- Typ-Anzeige für `saboteur` an der Karte (E1 verworfen), Test-Uhr in der App, Startargument zum Anlegen eigener Tracker, Umhängen der Bestandstests (E7), eigener Schnitt 1b (E8).
- Die Nebenbefunde F001 bis F006 aus Schnitt 0 (alle LOW): F004 (Ausweg im App-Test) berührt den Bereich nicht; sie bleiben für den Abschluss von #229.
- Änderungen an den Dateien aus „Nicht anfassen“.

## Risiken und Rückfälle

- **Mittel.** Rund 24 Minuten mehr UI-Laufzeit (Schätzung); Ziel-Stufen brauchen Health-Freigabe und echte Sitzungen (wackligste Stelle, Muster `ChallengeQuelleUITests`). Rückfall: Läufe mit `UITEST_NO_RETRY=1` und `UITEST_ITERATIONS=<n>`; Wiederholungen verdecken wackliges Grün.
- **Wirkungstests können echte App-Fehler zeigen** (wie `fulfilled` in S9). Platz bis 250 Zeilen ist da; reißt die Grenze, wird geschnitten (nie die Grenze anheben).
- **E4:** Rückfall, falls die Erweiterung sich nicht halten lässt: das Paar `zusatz-s8-noalc` entfällt, die Grenze steht mit Beleg an `valid/challenge-goal-noalc`.
- **E8:** Rückfall nur, wenn die Runde reißt: Bestandsfälle als eigenes Issue (Schnitt 1b: 6 Tests, 3 Zeilen).
- **E1 und E4 ändern den Vertrag** (eine Verengung, eine Erweiterung): im selben Änderungssatz wie `lieferformat.md`; `Scripts/test-vertrag.sh` bleibt ohne Änderung grün (Geklärte Frage 1).
- **Startdatum:** `item_update` an Challenges hält das Startdatum fest (`write-tools.ts` Z. 253 bis 254); `update.input.fields.startDate` ist Pflicht (Geklärte Frage 2).
- **Hauptstand:** S10 berührt im Prüfer nur `Contracts/validator/test/reminder-s10.test.ts`; keine Überschneidung. Vor der Auslieferung den Hauptstand einarbeiten.
- **Dienst-Suite:** `npm run test:local` braucht wegwerfbares Postgres und Node ≥ 26. Keine zwei UI-Läufe auf einem Simulator; Sperrdatei prüfen. UI-Läufe sind stumm; den Mac nie selbst stumm schalten.

## Alternativen

- **Umfang:** V3 gewählt (ein Schnitt). V1 (Bestandstests umhängen) verworfen: Umbau an 49 grünen Tests ohne Beleggewinn. V2 (Bestand als Schnitt 1b) verworfen: zusätzliche Runde für wenig Inhalt; das Issue verlangt „keine Zeile fehlt“.
- **`saboteur` mit Skala (E1):** Ablehnen statt Wirkung bauen; die Typ-Anzeige an der Karte wäre eine neue Oberfläche, die nirgends erreichbar ist (Karten-Tracker stehen nicht in der Tracker-Liste, `ChallengeTodayCard.swift` Z. 102). Alternative „so lassen“ verworfen: D3 verlangt Wirkung oder Ablehnung, nicht Schweigen.
- **Startdatum (E2, E3):** Datum in der Datei fest und im Test normalisieren, statt `vertrag.test.ts` zu ändern (gesperrt) oder eine stellbare Uhr in die App zu bauen (direkter Zustand, kein echter Weg, D4).
- **Werte für `challengeMoment` und `challengeDayLabel`:** `accessibilityValue` statt Texte zu vergleichen (CI läuft englisch). Alternative: Test an Sprache binden (verworfen: wackelt mit der Simulatorsprache).
- **Regeln statt Modell:** Alle Prüfungen sind deterministisch (Regeln und Vergleiche); kein Sprachmodell nötig.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S12 Schnitt 0 (#229, PR #236): Gerüst `kette.ts`, `ChainDelivery`, Antwortart-Wechsel, Kennungen, `UITEST_SEED_DAYS_AGO` | Vorgänger, ausgeliefert | `origin/main` 791244b |
| S10 #178 (Erinnerungen) | läuft parallel, keine gemeinsame Datei (Abschnitt „Nicht anfassen“) | in Arbeit |
| #234, #235 (Schnitte 2 und 3) | Nachfolger, bauen auf dem Gerüst auf | offen |

Keine neue Bibliothek, kein neues Werkzeug.

## Definition of Done

- [ ] AC-G-1 bis AC-G-26 einzeln belegt (Testname und Protokollzeile bzw. Bild), im Abschlusskommentar von #233
- [ ] Die Tabelle „Angabe → Wirkungstest“ vollständig (Skript grün), im Abschlusskommentar von #233 und von dort nach #229 übernommen; AC-1 bis AC-16 und D1 bis D14 einzeln mit Beleg oder „betrifft diesen Schnitt nicht“ (Abschnitt „Maßstab #229“)
- [ ] Build ohne Fehler; Unit-Suite, die UI-Klassen aus AC-G-26, Dienst-Suite, Prüfer-Suite und `Scripts/test-vertrag.sh` grün, jeweils mit `Executed N tests`, N ≥ 1
- [ ] `Tests/release/test-233-umfang.sh` grün (App-Code ≤ 250 Zeilen, „Nicht anfassen“ ohne Diff, Tabelle geprüft)
- [ ] Rot-Protokolle vor der Umsetzung gesichert; benannt, welche Tests schon grün starten
- [ ] `DOCS/vertrag/lieferformat.md` (Z. 128 ersetzt, Z. 140 beschrieben), `server/src/forms.ts` und `Meditationstimer iOS/CLAUDE.md` im selben Änderungssatz fortgeschrieben
- [ ] Durchlauf im Simulator mit dem ausgelieferten Stand, Belege im Issue (D12)
- [ ] Hauptstand vor der Auslieferung eingearbeitet; im PR steht „Teil von #229“, nicht „Closes“; #229 bleibt offen bis nach Schnitt 3, #233 wird erst geschlossen, wenn es end-to-end erledigt ist

## Offene Annahmen

- **O1 (erledigt 2026-12-07):** Die Zuordnung im Abschnitt „Maßstab #229“ ist gegen den Wortlaut von AC-1 bis AC-16 im Issue #229 abgeglichen: AC-1 bis AC-6 betreffen diesen Schnitt, AC-7 Nebenbefunde, AC-8 Abschluss, AC-9 bis AC-12 Live Activity und Sperrbildschirm, AC-13 bis AC-16 Nachträge zu den Wochenkarten. Keine Abweichung.
- **O2:** Ob ein weiterer Test alle Dateien unter `invalid/` zählt oder durch den App-Leser schickt (Folge für `tracker-saboteur-scale.json`); zeigt es der erste Lauf der Prüfer-, Dienst- und Unit-Suite.
- **O3:** Texte und `variants[].name` der vier neuen und der erweiterten Paare sind Arbeitsstand; die Umsetzung legt sie mit dem ersten roten Test fest, die Aussage je Variante steht in der Variantentabelle.
- **O4:** Der App-Leser (`ClaudeDelivery.swift` Z. 374 bis 383) nimmt `saboteur` mit Skala weiter an (ältere Lieferungen); eine Änderung dort ist nicht vorgesehen.
- **O5:** Dass `item.stagePosition` (`stage`, `count`, `dayInStage`, `stageLength`) und `item.day`/`item.totalDays` die Werte für `challengeDayLabel` liefern, steht im Code (`dayLabel`, Z. 267 bis 273); das Wertformat ist Entscheidung dieser Spec. Offen ist nur, ob ein `accessibilityValue` an einem `Text` mit `LocalizedStringKey` im Zugriffsbaum ankommt; der erste rote Test zeigt es.
- **O6:** Die genaue Auswahl der sechs Bestandsfälle von `ClaudeGewohnheitUITests` (Ja/Nein, Stufen, Bewusstsein, Vermeiden, Tagesziel, Stufenzahl) ist abgeleitet aus der Kontext-Liste „Bestand `tracker_create` (Ja/Nein, Stufen, Bewusstsein, Vermeiden, `levels`, `joker`, `dayStartHour`)“; `joker` und `dayStartHour` laufen als Unit (E6).
- **O7:** Wie `Tests/release/test-233-umfang.sh` die Tabelle liest (Spalte „Ebene und Test“, Namen in Backticks, Namen wörtlich per `grep -F` in den Testdateien) ist Annahme zur Umsetzung; Zeilen mit „Z. 852“-Verweisen enthalten keinen Backtick-Testnamen und werden nur auf nichtleere Spalten geprüft.
- **O8:** Ob `karte-s9.test.ts` Update und Withdraw nur inline führt oder `kette.ts` dafür schon einen Helfer hat, ist nicht geprüft; davon hängt ab, ob `kette.ts` einen Helfer dazubekommt.
- **O9:** Titel und Namen der Karte werden über den gelieferten Text gefunden (kein fester deutscher Text); eine Kennung für den Titel im Kartenmodus (`challengeQuestionText`) und für Challenges (`challengeTitle`) ist im Code vorhanden (Z. 253).
- **O10:** `zusatz-s8-bewegung-am-tag` mit 20 Minuten Workout und 14 Tagen folgt `valid/challenge-goal-bewegung-am-tag.json` (laut Vertrag Z. 132); `server/test/karte-s6.test.ts` (Dienst, Bestand) berührt `saboteur` mit Skala nicht (Lauf zeigt es).
- **O11:** `vertrag.test.ts` liest `update.input` nicht; der Lauf der unveränderten Datei zeigt es.
- **O12 (ergänzt):** Auch der Pfad `/items/0/impulses` für `impulses` an `tracker_create` ist aus `ALLOWED` in `tracker.ts` Z. 12 abgeleitet; nimmt der Dienst das Feld wider Erwarten an, wird die Ablehnung im Prüfer ergänzt (Verengung, im Vertrag vermerkt). Der Lauf von `testImpulsesAnTrackerCreateWirdAbgelehnt` klärt es. Weiter: Die Pfade der Ablehnungen „`answer` mit `levels`/`dailyGoal`/`joker`/`dayStartHour`“ und „`moment` an Ziel-Stufe“ sind aus dem Prüfer-Code abgeleitet (`noUnknown`, `M.unknown(ptr(base, key))`); der Lauf bestätigt sie.
- **O13:** Variante `stufen-sechs` muss je Stufe so viele Impulse tragen wie `days`; die Umsetzung baut sie entsprechend (Prüfer `impulseCount`, `challenge.ts` Z. 98).

## Changelog

- 2026-12-07: Initial spec created (Issue #233, Teil von #229, Epic #160, Schnitt 1 von 4: Wirkungsnachweis Gewohnheiten S3, S6, S7, S8)
- 2026-12-07: Dritte Prüfung eingearbeitet: Zeilen `atMost` mit `rhythm` und `fulfilled.value` 1 bis 5 (Bestand S9), Symbol für `tracker_create` (S6) und `challenge_create` (S3) getrennt belegt.
- 2026-12-07: Zweite Prüfung eingearbeitet: 21 Ablehnungen (48 Dienst-Tests), Zeilen `impulses` an `tracker_create` (Ablehnung, Vertrag Z. 126 berichtigt) und `answer.goal` (Bestand S9); Dienst-Tests der Varianten in der Variantentabelle.
- 2026-12-07: Prüfung INVALID eingearbeitet: Scope-Überschrift mit Summenzeile; E1-Test im Prüfer (`Contracts/validator/test/karte-s6.test.ts`) statt im Dienst; Pfadregel E1 (`/items/0/type` bei Skala, `/items/0/answer/type` bei Notiz unverändert); `lieferformat.md` Z. 128 ersetzen und Z. 140 beschreiben; Lieferprobe als Paar Dienst und UI; AC-G-9 maschinell prüfbar; Varianten mit Testnamen, Tabelle ohne Platzhalter; `challengeMoment`/`challengeDayLabel` mit Werten; Zahlen in AC-G-15; Testzahlen als Abweichung von der Analysis
