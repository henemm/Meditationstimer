---
entity_id: feat-261-kettenprobe-gewohnheiten
type: feature
created: 2026-12-10
updated: 2026-12-10
status: draft
workflow: s13-kettenprobe-gewohnheiten-261
issue: 261
epic: 160
step: S13, Schnitt 3 von 4 (Teil von #230)
---

# S13 Schnitt 3: Kettenprobe Gewohnheiten (#261, Teil von #230, Epic #160)

Von Claude lieferbar: ja, unverändert; die Probe beweist es für Gewohnheiten über die ganze Kette (Werkzeug am laufenden Dienst, Anmeldung, Abholung, Antwort bzw. Sitzung, Neustart). Kein neuer Inhalt, kein neuer sichtbarer Text, kein App-Code, kein Dienst-Code geplant.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Gewohnheiten. **Baustein:** die Lieferkette selbst.
- **Gibt es schon:** Prüfdienst, Befehl und App-Weiche (#259), Probe für Workout (#260); `KetteKarteUITests`, `KetteStufenplanUITests`, `KetteZielStufeUITests`, `KarteWocheUITests` (Datei direkt in die App).
- **Echter Unterschied:** Kein Test fährt eine Gewohnheit vom Werkzeugaufruf am Dienst über die Abholung bis zur Antwort, zum erreichten Ziel oder zum Ende des Plans.

## Grundlage

`DOCS/context/s13-kettenprobe-230.md` (Entscheidungen, Auftragsgrenzen, Abschnitt „Schnitt 3“), Spec `feat-260-kettenprobe-workout.md` (Muster).

Paare, nur als `input` und Vergleich: `s6-schlaf-check`, `zusatz-s6-dankbarkeit`, `zusatz-s9-wochenrueckblick-sonntag`, `zusatz-s6-bestand-*` (fünf), `zusatz-s8-tracker-claude`, `s8-meditation-einueben`, `zusatz-s2-abendatem-kreis`, `s9-kraft-dreimal-die-woche`, `zusatz-s7-abendroutine`, `s7-dehnen-einfuehren`, `s3-handy-beim-essen-weg`.

## Entscheidungen

1. **Startdatum:** „+1“ in den Paaren ist ein Platzhalter; der Dienst nimmt nur ein Datum. Der Test ersetzt genau diese Angabe (heute), ebenso vergebene Kennungen. Sonst bleibt der `input` unverändert.
2. **Das Ende wird am Stufenplan gezeigt:** „Abendroutine aufbauen“ (sechs Tage, drei Stufen) läuft mit vorgestellter App-Uhr Tag für Tag bis zum Abschlusstext. Diese Tage tragen die App-Uhr, ihre Einträge sind also echt an ihrem Tag. *Verworfen:* Tage über das Startdatum überspringen (der Dienst lehnt Vergangenes ab, und der Verlauf wäre nicht erlebt).
3. **„Erreicht“ mit drei verschiedenen Tagen** über eingespielte Health-Einheiten (`uitest-seed-session`) an „Kraft dreimal die Woche“. Die Lieferung selbst kommt über die Kette; drei Trainings zu je 15 Minuten in Echtzeit wären unverhältnismäßig. Die **echte** Sitzung belegt „Meditation einüben“ mit einer gelieferten Meditation von gut zwei Minuten.
4. **Rückblick:** Die App sendet Gewohnheiten, Antworten und Stufenpläne heute nicht in ihrer Abschrift (geplante Runde von #63, nie gebaut). AC-15 „history zeigt die gefüllte Karte“ bleibt deshalb offen und wird im Abschluss als nicht erfüllt genannt, nicht umgangen. *Alternative:* die Abschrift in diesem Schnitt erweitern; verworfen, weil Schema, Dienst und App betroffen sind und #261 nur die Probe verlangt.

Keine ADR kippt.

## Acceptance Criteria

Nummern aus #230, soweit Schnitt 3 sie trägt; AC-28 ist neu.

- **AC-4a (Lieferprobe, Frage):** GIVEN ein neues, angemeldetes Konto WHEN `tracker_create` mit dem `input` von `s6-schlaf-check.json` THEN fehlt die Karte vor dem Abholen, `delivery_status` zeigt `waiting`; nach dem Abholen steht genau eine Karte mit der gelieferten Frage unter „Heute“, der Status ist `accepted`, und Zahl und Notiz stehen nach „Abschließen“ an der Karte, auch nach einem Neustart.
- **AC-4b (füllt sich selbst, echte Sitzung):** GIVEN „Meditation einüben“ (Stufe 1: 2 Minuten) und „Ruhiger Abendatem mit Kreis“ sind über die Kette angekommen und die Karte ist offen WHEN die gelieferte Meditation bis zum Ende läuft THEN zeigt die Karte den erfüllten Stand ohne Eintragen, auch nach einem Neustart.
- **AC-12a (Antwortarten):** GIVEN je eine gelieferte Gewohnheit mit Haken, Zähler, Stufen, Bemerken, Vermeiden, Skala mit Notiz und Notiz WHEN jede in der App einmal beantwortet wird THEN zeigt jede ihren Eintrag (Zähler 1 von 6, gewählte Stufe mit gelieferten Namen, Rückfall bei Vermeiden im Tagesblatt des Kalenders), und alle Einträge überstehen einen Neustart.
- **AC-12b (Wochenrhythmus):** GIVEN „Kraft dreimal die Woche“ ist angekommen und steht auf 0 von 3 WHEN an drei Tagen der Woche je eine passende Einheit vorliegt THEN zeigt die Karte 3 von 3 und gilt als erreicht; „Wochenrückblick“ ist nach einer Notiz mit 1 von 1 erreicht.
- **AC-12c (Ziel-Stufe auf eine gelieferte Gewohnheit):** GIVEN „Gemüse jeden Abend“ mit der vom Dienst vergebenen Kennung von „Gemüse zum Abendessen“ WHEN der Haken in der Gewohnheit gesetzt wird THEN füllt sich die Karte von selbst, und ihre Zielzeile nennt die gelieferte Gewohnheit.
- **AC-8 (Ablehnung):** GIVEN dieselbe Lieferung mit der festen Kennung aus dem Paar, die der Dienst nicht kennt THEN lehnt er mit Feldpfad und Ausweg ab, und nichts wartet.
- **AC-22 (bis zum Ende):** GIVEN „Abendroutine aufbauen“ ist angekommen WHEN jeder der sechs Tage in der App abgeschlossen wird THEN zeigt die Karte an jedem Tag die Stufe, den Tag und den Impuls aus dem Paar, am Tag danach den Abschluss mit sechs Tagen ohne Knopf und am übernächsten Tag keine Karte mehr.
- **AC-14 (Ändern und Zurücknehmen):** GIVEN „Schlaf-Check“ und „Dehnen einführen“ sind angekommen WHEN `item_update` mit `update.input` und danach `item_withdraw` mit `withdraw.input` THEN zeigt nach dem jeweils nächsten Abholen genau eine Karte je Lieferung die neue Frage bzw. den neuen Impuls und danach steht keine der beiden mehr da.
- **AC-15 (Neustart und Rückblick):** GIVEN die echte Sitzung aus AC-4b WHEN die App neu startet THEN sind beide Lieferungen noch da, und `history` am Dienst zeigt genau diese eine Sitzung mit vergebener Kennung, Namen und `completed` wahr. Der Stand der Karte selbst im Rückblick ist nicht Teil dieses Schnitts (Entscheidung 4).
- **AC-16 (ältere App):** GIVEN die App meldet Fassung 1 WHEN Karte mit Frage, Wochenrhythmus, Stufenplan, Ziel-Stufe und „Handy beim Essen weg“ bereitliegen THEN kommt nur die letzte an, die übrigen vier warten mit einem Hinweis auf Fassung 2; mit Fassung 2 kommen alle an, und der Hinweis entfällt.
- **AC-24 (Beleg):** GIVEN ein voller Lauf der Klasse THEN liegen Video und Protokolle unter `DOCS/artifacts/s13-kettenprobe-230/kettenprobe-gewohnheiten*` und Bilder und Video sind im Issue eingebettet; keine stillen Wiederholungen, keine übersprungenen Tests.
- **AC-28 (ruhige Bilder):** GIVEN die Probe nimmt ein Bild auf THEN wartet sie vorher, bis zwei aufeinanderfolgende Aufnahmen gleich sind (höchstens 10 Sekunden); das gilt auch für die Bilder der Workout-Probe.
- **AC-19 (Sprache):** GIVEN die neue Testdatei THEN erzwingt sie keine Sprache, sucht über Kennungen, Prüfwerte und gelieferte Namen und enthält `uitest-claude-apply` nicht; `Tests/release/test-234-sprache.sh` prüft sie mit.

## Scope

| File | Change Type | Description |
|------|-------------|-------------|
| `LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift` | CREATE | acht Tests |
| `LeanHealthTimerUITests/KettenprobeUITestCase.swift` | MODIFY | Start mit fester Uhr, Health-Freigabe, Einheiten; ruhiges Bild |
| `LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift` | MODIFY | nutzt das ruhige Bild |
| `Tests/release/test-234-sprache.sh` | MODIFY | neue Datei in der Liste |

App-Code: 0 Zeilen geplant (Grenze 250). Zeigt die Probe einen Fehler der App oder des Dienstes, wird er nach Ursachenbeleg in diesem Schnitt behoben oder als Befund geführt.

Tabu: Dateien der Sitzung #229 (`KetteUITestCase*.swift`, `HealthSheetHelper.swift`, `ReminderL*UITests.swift`, `server/test/kette.ts`), Hennings Geräte.

## Test Plan

Das geprüfte Verhalten gibt es schon; die Tests werden nicht durch fehlenden Code rot. Die Aussagekraft belegt eine Gegenprobe: Derselbe Test mit verfälschter Lieferung (am Dienst ein anderer Impuls als im Vergleich) muss scheitern.

- [ ] `testAC04_FrageKommtAnUndWirdBeantwortet`
- [ ] `testAC12_JedeAntwortartWirdEingetragen`
- [ ] `testAC04_15_22_EchteSitzungFuelltKarte`
- [ ] `testAC12_WochenrhythmusWirdErreicht`
- [ ] `testAC08_12_ZielStufeAufGelieferteGewohnheit`
- [ ] `testAC12_22_StufenplanBisZumEnde`
- [ ] `testAC14_AendernUndZuruecknehmen`
- [ ] `testAC16_AeltereAppBekommtNurFassungEins`

## Definition of Done

- [ ] Voller Lauf der Klasse grün: `Executed 8 tests`, 0 übersprungen, keine Wiederholung; Video im Issue; Meditation und Workout auf demselben Stand weiter grün.
- [ ] D1 bis D14 (Epic #160) einzeln im Abschlusskommentar an #261.
- [ ] `Scripts/test-vertrag.sh`, `Tests/release/*` grün; `CLAUDE.md` unverändert oder höchstens 2 neue Zeilen.

## Nebenwirkungen und Grenzen

Keine neuen Berechtigungen, Schlüssel, Abhängigkeiten oder Audio-Dateien. Die Probe setzt die Health-Freigabe der App **im Simulator** zurück und löscht dort eigene Einheiten der laufenden Woche. UI-Teil läuft nicht in der automatischen Prüfung. Rest (#262) folgt.

## Changelog

- 2026-12-10: Initial spec created
