---
entity_id: feature-229-6-wirkung-sprache
type: feature
created: 2026-12-10
updated: 2026-12-10
status: approved
workflow: feat-229-runde3-wirkung-sprache
issue: 229
epic: 160
step: S12/11, Restabschluss Runde 3 (AC-32, AC-19, AC-17, AC-34, AC-35)
parent: wirkungsnachweis
---

# S12 Restabschluss Runde 3: Wirkung von Stufen und Joker, Prüftabelle, Sprache, Ursache F010 (#229, Epic #160)

Von Claude lieferbar: ja, unverändert. Diese Runde baut keine neue Fähigkeit, sie weist die vorhandene nach: Was Claude an Stufen und Joker einer Gewohnheit liefert, wirkt in der App einzeln und messbar.

Problem: Für drei Angaben einer Gewohnheit (Wirkung einer Stufe, Name einer Stufe, Joker-Vorrat) belegt kein Test, dass genau diese Angabe wirkt, und die Prüftabelle merkt fehlende Angaben nicht. Dazu prüft ein Vertragstest nichts mehr, vier Teststellen hängen an festen Texten, und zwei Tests fallen auf einem frischen Simulator um.

Quelle: Issue #229, AC-17, AC-19, AC-32, AC-34, AC-35 (Wortlaut dort), Rundenplan im Issue. Analyse und Entscheidungen: `DOCS/context/feat-229-runde3-wirkung-sprache.md`, Abschnitt „Analysis“.

## Approval

- [x] Approved (Auto-Modus, im Workflow-Stand vermerkt am 2026-12-10)

Keine offene Produktfrage: kein neuer Text, kein neues Design, keine neue Oberfläche. Die Entscheidungen sind technisch und vom Tech Lead getroffen.

## Ziel vor Ticket

- **Bereich:** Gewohnheiten (AC-32, AC-34, AC-35); Prüfmittel für alle drei Bereiche und die Erinnerung (Tabelle, AC-17, AC-19). **Baustein:** Kette Lieferung → Dienst → App.
- **Was die App schon kann:** Stufen mit Wirkung, Stufennamen, Joker mit Obergrenze annehmen und anwenden.
- **Echter Unterschied:** Der Nachweis je einzelner Angabe und eine Prüfung, die eine Angabe ohne Nachweis meldet. Nicht „abgedeckt“: Keine Variante ändert heute genau eine dieser Angaben.

## Purpose

Jede der drei Angaben bekommt zwei Lieferungen, die sich nur in ihr unterscheiden, mit verschiedenem Ergebnis in der App. Eine Tabelle „Angabe → Wirkungstest“ für alle Bereiche wird maschinell gegen den Vertrag geprüft. Die Tests laufen unabhängig von Sprache und vom Zustand des Simulators.

## Source

- Issue #229, Epic #160, ADR 0002, Vertrag `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`
- Serienrechnung `Services/TrackerModels.swift` (StreakCalculator), Annahme `ClaudeDelivery.swift:397-413`, Abbildung `Models/ClaudeTrackerGateway.swift:93-100`
- Beleg AC-34: `DOCS/artifacts/feat-229-runde3-wirkung-sprache/ac34/`, Issue-Kommentar 7570455477

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue ADR (stützt sich auf ADR-0002)
- **Rationale:** Kein neues Feld im Format, kein Schema, keine Abhängigkeit. Es kommen Nachweise und Prüfmittel dazu.

## Entscheidungen (verbindlich)

1. **Varianten am Bestandspaar.** `Contracts/deliveries/vertrag/zusatz-s6-bestand-stufen.json` bekommt vier Varianten: `stufe-umbenannt` (nur `levels.1.name`, gegenüber `input`), `mit-joker-mittlere-erfolg` und `mit-joker-mittlere-bricht` (nur `levels.1.effect`, gegenüber `mit-joker`), `mit-joker-vorrat-eins` (nur `joker.maxOnHand` 3 → 1, gegenüber `mit-joker`). Eine Variante darf dafür den Schlüssel `base` mit dem Namen einer anderen Variante tragen; ihr `change` gilt dann gegenüber dieser. Die `delivery` jeder Variante erzeugt der Dienst und der Diensttest vergleicht sie; keine Handlieferung in einem Test.
2. **Eintragsfolgen mit drei verschiedenen Ergebnissen.** Earn 7, letzter Eintrag heute.
   - Wirkung der mittleren Stufe (M), Erfolgsstufe (S): `S, M, S×7, M` ergibt bei Erfolg Serie 10, bei „braucht Gnade“ 8 (erstes M reißt, zweites heilt der Joker), bei „bricht“ 0.
   - Vorrat: `S×14, M, M` ergibt bei Vorrat 3 Serie 16, bei Vorrat 1 Serie 0.
   Ohne Joker wirken „braucht Gnade“ und „bricht“ gleich; deshalb der Vergleich mit Joker.
3. **Eine Tabelle.** `DOCS/vertrag/wirkungstabelle.md` gilt für Meditation, Workout, Gewohnheiten und Erinnerung; die Tabellen in den eingefrorenen Specs bleiben als Historie stehen. `Tests/release/test-wirkungstabelle.sh` leitet das Soll aus dem Vertrag ab, nie aus der Tabelle: (a) jeder Name aus `felder.json`, (b) jeder Pfad je Lieferart, der in `input` oder Varianten eines Paars vorkommt (z. B. `tracker.levels[].effect`). Jeder genannte Test muss als Funktion bzw. Testtitel existieren. Offen bleiben darf nur eine Angabe, die in AC-47 des Issues namentlich steht, mit dem Vermerk „Runde 7“; jede andere offene oder fehlende Zeile ist rot.
4. **Feldliste vervollständigen.** `felder.json` bekommt `joker`, `earnEveryDays`, `maxOnHand`, `dayStartHour` (Bestand, Gewohnheiten). Der Vertragstest „Feldnamen“ prüft zusätzlich die Varianten. `lieferformat.md` beschreibt, was davon dort fehlt.
5. **Vertragstest (AC-19).** Der überspringende Test wird ersetzt: jede Beispieldatei trägt `deliverableToday: true` und leere `newFields`; eine Datei ohne Wahrheitswert fällt auf. Gegenprobe im selben Test: ein erfundenes Feld wird mit „im Format nicht vorgesehen“ abgelehnt. Kein `t.skip` in der Datei.
6. **Sprache (AC-17).** Die vier Textstellen (`ReminderLieferungUITests:341`, `ReminderListUITests:141, 236, 243`) werden Kennungen oder sprachfreie Zählungen; die Zeile in den Einstellungen bekommt die Kennung `settings.smartReminders`. `Tests/release/test-234-sprache.sh` prüft `ChallengeQuelleUITests`, `MeditationSatzUITests`, `MeditationSperrbildschirmUITests`, `ReminderLieferungUITests`, `ReminderListUITests` zusätzlich, auch auf Textsuche. Der Symbolname `gearshape` ist kein sprachabhängiger Text und wird dort namentlich erlaubt.
7. **Runde 3b.** `AtemLieferungUITests`, `LoeschenRueckfrageUITests`, `MeditationLieferungUITests` erzwingen noch Deutsch und brauchen neue Kennungen in der App. Sie folgen direkt nach dieser Runde und stehen bis dahin namentlich mit „Runde 3b“ in der Ausnahmeliste. AC-17 ist mit dieser Runde deshalb nur teilweise erfüllt und wird so gemeldet.
8. **AC-34, nur Testhelfer.** Ursache: das System-Blatt „Health-Zugriff“ legt sich nach dem Reiterwechsel über den Kalender (F010) bzw. verspätet nach dem App-Start über die Karte (F014). `openCalendarToday` und `openCompleteSheet` warten nach dem Tipp auf das Ziel oder das Health-Blatt; kommt das Blatt, wird es abgelehnt und genau einmal neu getippt. Ohne Blatt kein zweiter Tipp. Keine Wartezeit wird angehoben, kein App-Code geändert. F013 (der Kalender rollt nach dem Laden noch einmal, ein Tipp kann danebengehen) ist nicht die Ursache von F010, wird aber im selben Helfer behoben: `openCalendarToday` tippt erst, wenn die Tageszelle antippbar ist und ihre Lage sich zwischen zwei Abfragen nicht mehr ändert, innerhalb der heutigen Wartezeit von 15 Sekunden.
9. **Wiederholbarer Ausgangszustand.** `Scripts/uitest-neuer-simulator.sh` fährt genannte Tests auf einem eigenen, fabrikneuen Simulator, nimmt und löst beide rechnerweiten Sperren selbst und rührt den gemeinsamen Simulator nicht an.
10. **AC-35.** #233 F008 wird behoben: Ist `answer` in einer Aktualisierung vorhanden, aber kein Objekt (Zahl, `null`, Text), nennt der Prüfer den Grund statt „Antwortart lässt sich nicht ändern“. Schnitt 0 F007 bekommt einen UI-Test (Karte mit Erinnerung löschen, danach keine geplante Mitteilung). Die übrigen Befunde werden mit Beleg geschlossen (Tabelle unten). Vier Grün-Protokolle werden neu erzeugt.

## Acceptance Criteria

- **AC-1 (Stufenname):** Given die Lieferungen `input` und `stufe-umbenannt` (einziger Unterschied: Name der mittleren Stufe), When die mittlere Stufe heute eingetragen und das Tagesblatt geöffnet wird, Then zeigt es jeweils den gelieferten Namen; Beleg: UI-Test mit beiden Lieferungen.
- **AC-2 (Stufenwirkung am Rechenweg):** Given `mit-joker`, `mit-joker-mittlere-erfolg` und `mit-joker-mittlere-bricht` mit der Eintragsfolge aus Entscheidung 2, When die App die Serie berechnet, Then ist sie 8, 10 und 0; Beleg: Unit-Test über Annahme der Lieferung und echte Serienrechnung.
- **AC-3 (Stufenwirkung sichtbar):** Given eine neue Gewohnheit aus `mit-joker` bzw. `mit-joker-mittlere-erfolg`, When heute die mittlere Stufe angetippt wird, Then zeigt die Zeile die Serie 0 bzw. 1; Beleg: UI-Test an der Kennung der Serie.
- **AC-4 (Joker-Vorrat):** Given `mit-joker` und `mit-joker-vorrat-eins` mit 14 Erfolgstagen und zwei Gnade-Tagen, When die App die Serie berechnet, Then ist sie 16 bzw. 0; Beleg: Unit-Test.
- **AC-5 (Kette der Varianten):** Given die vier neuen Varianten samt `base`, When der Dienst sie aus der Eingabe erzeugt, Then gleicht die gespeicherte Lieferung der `delivery` der Datei und unterscheidet sich von ihrer Basis in genau einer Angabe; Beleg: Diensttest.
- **AC-6 (Prüftabelle vollständig):** Given `felder.json` und alle Paare, When `Tests/release/test-wirkungstabelle.sh` läuft, Then hat jede Angabe aller drei Bereiche und der Erinnerung eine Zeile, jeder genannte Test existiert, und offen sind nur Angaben aus AC-47 mit „Runde 7“; Beleg: Skriptausgabe mit Zahl der geprüften Angaben größer als 67.
- **AC-7 (Prüftabelle schlägt an):** Given eine Wegwerf-Kopie, in der eine Zeile fehlt, ein Testname erfunden ist, ein Feld nur in `felder.json` steht oder eine nicht in AC-47 genannte Angabe offen ist, When das Skript läuft, Then endet es jeweils mit Fehler und nennt die Angabe; Beleg: vier Gegenproben im Skript selbst.
- **AC-8 (Feldliste):** Given die Varianten aller Paare, When der Vertragstest „Feldnamen“ läuft, Then steht jeder ihrer Schlüssel in `felder.json`; Beleg: Diensttest, rot vor der Ergänzung der vier Felder.
- **AC-9 (Vertragstest):** Given alle Beispieldateien, When `server/test/vertrag.test.ts` läuft, Then ist jede als lieferbar ausgewiesen, ein erfundenes Feld wird abgelehnt, und kein Test der Datei ist übersprungen; Beleg: Diensttest-Ausgabe mit 0 übersprungenen Tests für diese Datei.
- **AC-10 (Sprache der fünf Dateien):** Given die fünf in AC-17 genannten Dateien, When das Sprachprüfskript läuft, Then findet es weder erzwungene Sprache noch Textsuche; Beleg: Skript rot vor, grün nach der Umstellung, und `ReminderListUITests` sowie `ReminderLieferungUITests` grün auf Deutsch und Englisch.
- **AC-11 (Anlege-Knopf und Zielwahl bleiben weg):** Given die zwei sprachfreien Negativprüfungen in `ReminderListUITests`, When in einer Wegwerf-Kopie ein Anlege-Knopf bzw. eine Zielwahl eingebaut wird, Then werden sie rot; am echten Stand sind sie grün; Beleg: Protokoll beider Läufe.
- **AC-12 (Ausnahmen namentlich):** Given die drei Dateien aus Entscheidung 7, When das Sprachprüfskript läuft, Then nennt es sie als Ausnahme mit „Runde 3b“, und das Issue führt Runde 3b; Beleg: Skriptausgabe und Rundenplan.
- **AC-13 (F010 und F014 behoben):** Given ein fabrikneuer Simulator, When `testDayDetailShowsQuestionAboveAnswerOnQuestionDay` und `testDayDetailImpulseDayUnchanged` laufen, Then sind beide grün ohne Wiederholung, mit unveränderten Wartezeiten; Beleg: Protokoll vor (rot, liegt vor) und nach der Änderung mit `Executed 2 tests`.
- **AC-14 (kein verdeckter Fehler):** Given kein Health-Blatt erscheint, When das Ziel nach dem Tipp ausbleibt, Then tippt der Helfer nicht erneut und der Test scheitert; Beleg: Quelltextprüfung durch die Gegenprüfung und grüne Regression von `ChallengeHeuteKarteUITests` und `KetteKarteUITests` auf dem gemeinsamen Simulator.
- **AC-18 (F013 behoben):** Given der Kalender rollt nach dem Öffnen noch, When `openCalendarToday` die Tageszelle von heute antippt, Then geschieht das erst nach dem Stillstand der Zelle, und die Wartezeit bleibt bei höchstens 15 Sekunden; kommt die Zelle nicht zur Ruhe, scheitert der Test mit eigener Meldung; Beleg: Quelltextprüfung durch die Gegenprüfung und die zwei Tests aus AC-13 je dreimal hintereinander grün ohne Wiederholung.
- **AC-15 (Grund bei falscher Antwort):** Given eine Gewohnheit mit Antwort, When `item_update` mit `answer` als Zahl, `null` oder Text kommt, Then nennt die Ablehnung den Formfehler an `answer` und nicht „Antwortart lässt sich nicht ändern“, und nichts wird gespeichert; Beleg: Diensttest mit drei Fällen, zuerst rot.
- **AC-16 (Löschen plant neu):** Given eine gelieferte Karte mit Erinnerung und geplanter Mitteilung, When die Karte in der App gelöscht wird, Then ist für sie keine Mitteilung mehr geplant; Beleg: UI-Test über die Diagnose der Erinnerungsliste, Gegenprobe ohne Neuplanung in einer Wegwerf-Kopie rot.
- **AC-17 (Verbleib und Protokolle):** Given die Altbefunde aus AC-35 des Issues, When die Runde endet, Then steht jeder mit Beleg oder Verbleib im Issue, und `green-ui-KetteZielStufe-noalc.txt` sowie die drei `green-ui-Editor-*`-Protokolle sind am Endstand neu erzeugt, je mit `Executed N tests`, N größer gleich 1; Beleg: Dateien und Issue-Kommentar.

## Verbleib der Altbefunde

| Befund | Verbleib |
|---|---|
| #233 F006 Prüfwerte in der ausgelieferten App | erledigt durch AC-31 (Runde 1), `TestProbeGateTests` |
| #233 F008 irreführender Grund bei `answer` | hier behoben, AC-15 |
| #233 F013 Nachrollen des Kalenders | hier behoben (Testhelfer wartet auf Stillstand), AC-18; nicht die Ursache von F010 |
| #233 F014 Health-Blatt verdeckt die Karte | hier behoben, AC-13 |
| Schnitt 0 F007 Neuplanung beim Löschen | Code vorhanden, hier Test, AC-16 |
| Schnitt 0 F008 `cardIds` nur höchste Fassung | erledigt durch #238, Test „card target uses only highest revision“ in `server/test/reminder-s10.test.ts` |

## Scope

### Affected Files

| Datei | Änderung | Zeilen ca. |
|---|---|---|
| `Meditationstimer iOS/SettingsSheet.swift` | MODIFY: Kennung `settings.smartReminders` | 1 |
| `server/src/write-tools.ts` | MODIFY: `answerTypeChange` lässt Nicht-Objekte zum Prüfer durch | 5 |

Braucht ein Wirkungstest eine fehlende Kennung, darf höchstens eine weitere App-Datei dazukommen; App-Code insgesamt höchstens 2 Dateien und 20 Zeilen.

Tests, Vertrag, Skripte (zählen nicht zur Grenze): `zusatz-s6-bestand-stufen.json`, `felder.json`, `lieferformat.md`, `wirkungstabelle.md` (neu), `Tests/release/test-wirkungstabelle.sh` (neu), `Tests/release/test-234-sprache.sh`, `Scripts/uitest-neuer-simulator.sh` (neu), `server/test/kette-gewohnheiten.test.ts`, `server/test/vertrag.test.ts`, ein Diensttest für AC-15, `ClaudeTrackerWirkungTests.swift`, ein UI-Test für AC-1 und AC-3, ein UI-Test für AC-16, `KetteUITestCase.swift`, `HealthSheetHelper.swift`, `ReminderListUITests.swift`, `ReminderLieferungUITests.swift`.

### Estimated Changes

- App: 1 bis 2 Dateien, unter 20 Zeilen. Dienst: 1 Datei, etwa 5 Zeilen. Rest Tests, Vertrag, Skripte.

## Nicht anfassen

- Erinnerungs-Dateien aus #246: nur die vier Textstellen in den zwei UI-Testdateien, kein App-Code der Erinnerung.
- `CalendarView.swift`, `ChallengeCompleteSheet`, `TrackerManager.swift`, `TrackerModels.swift`: kein Diff.
- Eingefrorene Specs der Schnitte; Runden 4 bis 8 (AC-36 bis AC-50, außer `vertrag.test.ts:284`).
- Hennings Geräte; gemeinsamer Simulator wird nie gelöscht oder zurückgesetzt.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| Runde 1 und 2 (Prüfwerte, feste Uhr) | Vorgänger | ausgeliefert |
| #238, #243, #246, #247 | Vorgänger | ausgeliefert |
| eigener Simulator `feat229-frisch` | Prüfmittel | vorhanden, wird am Ende gelöscht |

## Alternativen

- **Tabelle je Bereich in den Specs lassen** und nur das Skript verallgemeinern: verworfen, weil drei Specs eingefroren sind und vier Formate zu lesen wären.
- **Soll aus den Werkzeugbeschreibungen ableiten:** verworfen, dort stehen Unterfelder nur als Fließtext. Käme ein strukturiertes Schema, wäre das die bessere Quelle.
- **Health-Blatt durch längeres Warten umgehen:** verworfen, verdeckt die Ursache. Keine ADR wird berührt.

## Test Plan

Vor jedem `xcodebuild`- und Simulator-Lauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, Besitzer als Unterordner `feat-229.<pid>`, danach freigeben, fremde nie anfassen. UI-Läufe `UITEST_NO_RETRY=1 ./Scripts/run-uitests.sh Klasse/Methode`; gültig nur mit `Executed N tests`, N größer gleich 1.

### Automated Tests (TDD RED)

- [ ] Test 1 (Dienst, rot): vier Varianten mit `base` erzeugen die Lieferung der Datei (AC-5)
- [ ] Test 2 (Unit, rot): Serien 8/10/0 und 16/0 aus den Varianten (AC-2, AC-4); rot, solange die Varianten fehlen
- [ ] Test 3 (UI, rot): gelieferter Stufenname im Tagesblatt, Serie 0 gegen 1 nach dem Antippen (AC-1, AC-3)
- [ ] Test 4 (Skript, rot): `test-wirkungstabelle.sh` ohne Tabelle und ohne Feldliste; danach vier Gegenproben (AC-6, AC-7)
- [ ] Test 5 (Dienst, rot): Feldnamen auch aus Varianten; Beispiele alle lieferbar, erfundenes Feld abgelehnt (AC-8, AC-9)
- [ ] Test 6 (Skript, rot): Sprachprüfung der fünf Dateien (AC-10, AC-12)
- [ ] Test 7 (UI, rot liegt vor): zwei Tagesblatt-Tests auf fabrikneuem Simulator (AC-13)
- [ ] Test 8 (Dienst, rot): `answer` als Zahl, `null`, Text (AC-15)
- [ ] Test 9 (UI): Karte mit Erinnerung löschen; Gegenprobe in Wegwerf-Kopie rot (AC-16)

Ein Wirkungstest, der mit den neuen Varianten sofort grün ist, belegt vorhandenes Verhalten. Sein Wert wird dann über eine Gegenprobe gezeigt: In einer Wegwerf-Kopie ignoriert die App die Angabe, der Test muss rot werden.

## Definition of Done

- [ ] AC-1 bis AC-18 einzeln belegt im Kommentar an #229
- [ ] Unit-Suite und Dienst-Suite grün; neue und geänderte UI-Tests grün ohne Wiederholung; Englischlauf der zwei Erinnerungs-Klassen grün
- [ ] Durchlauf im Simulator als Nutzer: gelieferte Stufen-Gewohnheit antippen, Tagesblatt ansehen, Bilder im Issue
- [ ] Eigener Simulator gelöscht, Sperren frei; PR „Teil von #229“, #229 bleibt offen

## Nicht Teil

- Runde 3b (drei Dateien, die noch Deutsch erzwingen), Runden 4 bis 8, Bewertung der übrigen Angaben (AC-47, Runde 7).

## Seiteneffekte

- Keine neue Berechtigung, keine AppStorage- oder Datenbankänderung, keine Abhängigkeit, kein sichtbarer Text.
- Eine fehlerhafte `answer` in einer Aktualisierung bekommt einen anderen, zutreffenden Ablehnungsgrund.

## Risiken

- **F010 am 08.12.:** Vom damaligen Lauf gibt es kein Bild; die Gleichheit ist aus derselben Meldung an derselben Stelle geschlossen. Das wird so gemeldet.
- **Serientests:** Tagesgrenze und letzter Eintrag heute; die Einträge liegen mittags, damit die 18-Uhr-Grenze nicht hineinspielt.
- **Englischlauf:** stellt die Sprache des gemeinsamen Simulators um; danach zurückstellen, beide Sperren halten.

## Changelog

- 2026-12-10: Erstfassung (Restabschluss Runde 3)
