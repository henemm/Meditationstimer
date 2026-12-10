---
entity_id: feat-260-kettenprobe-workout
type: feature
created: 2026-12-10
updated: 2026-12-10
status: draft
workflow: s13-kettenprobe-workout-260
issue: 260
epic: 160
step: S13, Schnitt 2 von 4 (Teil von #230)
---

# S13 Schnitt 2: Kettenprobe Workout (#260, Teil von #230, Epic #160)

Von Claude lieferbar: ja, unverändert; die Probe beweist es für Workouts über die ganze Kette (Werkzeug am laufenden Dienst, Anmeldung, Abholung, Training, Rückblick). Kein neuer Inhalt, kein neuer sichtbarer Text, kein App-Code, kein Dienst-Code geplant.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Workout. **Baustein:** die Lieferkette selbst.
- **Gibt es schon:** Schnitt 1 (#259) mit Prüfdienst, Befehl und App-Weiche; `KetteWorkoutUITests` (Datei direkt in die App).
- **Echter Unterschied:** Kein Test fährt ein Programm und eine eigene Übung vom Werkzeugaufruf am Dienst über die Abholung bis zum Ende des Trainings und zurück in den Rückblick.

## Grundlage

`DOCS/context/s13-kettenprobe-230.md` (Entscheidungen und Auftragsgrenzen gelten weiter), Spec `feature-259-kettenprobe-meditation.md` (Aufbau). Muster: `KettenprobeUITestCase.swift`, `KettenprobeMeditationUITests.swift`, `KetteWorkoutUITests.swift` (Kennungen der Karte und des Trainings).

Paare (nur als `input` und Vergleich): `s1-kraft-zu-hause`, `zusatz-s1-tabata-klassisch` (hat `update` und `withdraw`), `zusatz-s1-uebung-wandengel`, `zusatz-s1-programm-eigene-uebung`.

## Entscheidungen

1. **Kraft zu Hause läuft ungekürzt bis zum Ende** (gut 9 Minuten plus Tipps). Damit sind Teile, Runden, Wiederholungen, Seitenwechsel und Ende an einer Lieferung belegt, genau mit dem `input` des Paars. *Verworfen:* ein neues kurzes Paar (griffe in Vertrag und Wirkungstabelle ein, an denen #229 parallel arbeitet, und spart nur Laufzeit); gekürzte Werte im Test (dann wäre es nicht mehr die Lieferung des Vertrags).
2. **Eigene Übung mit der vom Dienst vergebenen Kennung:** Das Programm-Paar zeigt fest auf `claude.wandengel-s1u0a0`. Der Test ersetzt diese eine Angabe durch die Kennung aus der Antwort von `exercise_define`. Dass die feste Kennung abgelehnt wird, ist mitbelegt.
3. **Ein Befehl für alle Bereiche:** `Scripts/kettenprobe.sh` ohne Angabe fährt jede Klasse `Kettenprobe*UITests` nacheinander; eine ganze Klasse schreibt ihre Belege unter eigenem Namen (`kettenprobe-workout.mp4`), ein Einzeltest weiter unter `kettenprobe-teil`.

Keine ADR kippt.

## Acceptance Criteria

Nummern aus #230, soweit Schnitt 2 sie trägt; AC-27 ist neu.

- **AC-3:** GIVEN ein neues, angemeldetes Konto WHEN `program_create` mit dem `input` von `s1-kraft-zu-hause.json` am laufenden Dienst THEN fehlt die Karte vor dem Abholen, `delivery_status` zeigt `waiting`; nach dem Abholen steht genau eine Karte „Kraft zu Hause“ in den Programmen, sie lässt sich starten, `delivery_status` zeigt `accepted`, und `show` am Dienst kennt das Programm unter der vom Dienst vergebenen Kennung.
- **AC-22:** GIVEN „Kraft zu Hause“ ist über die Kette angekommen WHEN das Training bis zum Ende läuft (Wiederholungen mit „Fertig“ bestätigt) THEN zeigt die Rundenzeile nacheinander alle drei Teile mit ihrer Rundenzahl, jeder Schritt mit Wiederholungen zeigt die Zahl aus dem Paar, der beidseitige Schritt wechselt in jeder Runde sichtbar die Seite, und das Training schließt sich am Ende von selbst.
- **AC-15:** GIVEN das beendete Training aus AC-22 WHEN die App neu startet THEN ist die Karte noch da, und `history` am Dienst zeigt genau eine Einheit der Art `workout` mit der vom Dienst vergebenen Kennung, dem Namen des Programms, `completed` wahr und einer Dauer, die nicht unter der Summe der Zeitschritte und Pausen liegt.
- **AC-11:** GIVEN `exercise_define` mit dem `input` von „Wandengel“ WHEN danach `program_create` für „Schultern kurz“ mit der vergebenen Kennung der Übung geliefert und beides in einem Durchgang abgeholt wird THEN sind beide Lieferungen `accepted`, das Info-Blatt der Übung zeigt die gelieferte Wirkung, im laufenden Training steht der gelieferte Name der Übung, und `history` zeigt danach die beendete Einheit; mit der festen Kennung aus dem Paar lehnt der Dienst vorher mit Feldpfad und Ausweg ab, und nichts wartet.
- **AC-14:** GIVEN „Tabata klassisch“ ist angekommen WHEN `item_update` mit `update.input` und danach `item_withdraw` mit `withdraw.input` (je mit der vergebenen Kennung) THEN zeigt nach dem jeweils nächsten Abholen genau eine Karte das neue Symbol und das Training den geänderten ersten Schritt bzw. steht keine Karte mehr da, während andere Programme bleiben.
- **AC-24:** GIVEN ein voller Lauf der Klasse THEN liegen Video und Protokolle unter `DOCS/artifacts/s13-kettenprobe-230/kettenprobe-workout*` und das Video ist im Issue eingebettet; es gibt keine stillen Wiederholungen (`UITEST_NO_RETRY=1`, „Code=64“ gilt als Fehlschlag) und keine übersprungenen Tests.
- **AC-27:** GIVEN `Scripts/kettenprobe.sh` ohne Angabe THEN laufen alle Klassen `Kettenprobe*UITests` nacheinander und der Befehl meldet nur dann Erfolg, wenn jede bestanden hat; GIVEN `Klasse/` THEN tragen die Belege den Namen des Bereichs und überschreiben keine fremden. Geprüft ohne Simulator in `Tests/release/test-kettenprobe-auswertung.sh`.
- **AC-19:** GIVEN die neue Testdatei THEN erzwingt sie keine Sprache, sucht über Kennungen und enthält `uitest-claude-apply` nicht; `Tests/release/test-234-sprache.sh` prüft sie mit und bleibt ohne neue Ausnahme grün.

## Scope

| File | Change Type | Description |
|------|-------------|-------------|
| `LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift` | CREATE | vier Tests (AC-3, AC-11, AC-14, AC-15/22) |
| `Scripts/kettenprobe.sh` | MODIFY | Belegname je Klasse, ohne Angabe alle Klassen |
| `Tests/release/test-kettenprobe-auswertung.sh` | MODIFY | AC-27 |
| `Tests/release/test-234-sprache.sh` | MODIFY | neue Datei in der Liste |
| `CLAUDE.md` | MODIFY | Zeile zu `kettenprobe.sh` anpassen (höchstens 2 neue Zeilen) |

App-Code: 0 Zeilen geplant (Grenze 250). Zeigt die Probe einen Fehler der App oder des Dienstes, wird er nach Ursachenbeleg in diesem Schnitt behoben oder als Befund mit Nummer geführt.

Tabu: Dateien der Sitzung #229 (`KetteUITestCase*.swift`, `HealthSheetHelper.swift`, `ReminderL*UITests.swift`, `server/test/kette.ts`), Hennings Geräte.

## Test Plan

Reihenfolge: 1. `test-kettenprobe-auswertung.sh` um AC-27 erweitern, rot. 2. UI-Test AC-3 (Lieferprobe) und übrige Tests schreiben. 3. Skript anpassen, grün. 4. Voller Lauf `Scripts/kettenprobe.sh KettenprobeWorkoutUITests/`.

Das geprüfte Verhalten der App gibt es schon; die UI-Tests werden deshalb nicht durch fehlenden Code rot. Ihre Aussagekraft wird durch eine Gegenprobe belegt: Derselbe Test mit verfälschter Lieferung (z. B. andere Zahl der Wiederholungen am Dienst als im Vergleich) muss scheitern.

- [ ] UI AC-3: GIVEN angemeldet WHEN Kraft zu Hause geliefert THEN Karte erst nach dem Abholen, startbar, `accepted`.
- [ ] UI AC-11: GIVEN Übung und Programm geliefert WHEN abgeholt und gespielt THEN Name der eigenen Übung im Training, Einheit im Rückblick; feste Kennung abgelehnt.
- [ ] UI AC-14: GIVEN Tabata WHEN geändert, zurückgenommen THEN neues Symbol und neuer Schritt, danach keine Karte.
- [ ] UI AC-15/22: GIVEN Kraft zu Hause WHEN bis zum Ende gespielt, Neustart THEN alle Teile, Runden, Wiederholungen, Seitenwechsel gesehen, Karte da, Einheit im Rückblick.

## Definition of Done

- [ ] Voller Lauf der Klasse grün auf dem zusammengeführten Stand: `Executed 4 tests`, 0 übersprungen, keine Wiederholung; Video im Issue.
- [ ] D1 bis D14 (Epic #160) einzeln im Abschlusskommentar an #260.
- [ ] `Scripts/test-vertrag.sh`, `Tests/release/*` grün; `CLAUDE.md` höchstens 2 neue Zeilen.

## Nebenwirkungen und Grenzen

Keine neuen Berechtigungen, Schlüssel, Abhängigkeiten oder Audio-Dateien. UI-Teil läuft nicht in der automatischen Prüfung. Gewohnheiten (#261) und Rest (#262) folgen.

## Changelog

- 2026-12-10: Initial spec created
