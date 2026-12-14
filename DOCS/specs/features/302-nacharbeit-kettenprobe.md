---
entity_id: feature-302-nacharbeit-kettenprobe
type: bugfix
created: 2026-12-14
updated: 2026-12-14
status: draft
workflow: feat-302-nacharbeit-kettenprobe
issue: 302
epic: 160
---

# Nacharbeiten Kettenprobe: ehrliches Speichern, gestufte Nachsendung, gegengeprüfter Rückweg (#302, Teil von Epic #160)

Von Claude lieferbar: nicht berührt (keine neue Lieferform). Es geht um die Ehrlichkeit der Rückmeldung in der Kette „Claude liefert, App spielt ab, App meldet zurück“. In der App ändert sich nichts Sichtbares.

Grundlage: `DOCS/context/feat-302-nacharbeit-kettenprobe.md`, Abschnitte „Auftragsgrenzen“ und „Analysis“. Empfehlung 1A + 3A + 2A in einem Durchgang.

## Approval

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Gewohnheiten (Punkt 1) und der Rückweg App, Dienst, Claude (Punkte 2 und 3), bereichsübergreifend.
- **Baustein:** Verlässlichkeit der Kette. Herkunft: Gegenprüfung #262 (Tech Lead, „Später:“-Zeile), Adversary-Befund F002 (`DOCS/artifacts/s13-kettenprobe-abschluss-262/adversary-dialog.md`), Abschlusskommentar #230. Die Wartebedingung (Gerätelauf S14, #241) ist laut Orchestrator am 13.12.2026 erfüllt.
- **Echter Unterschied:** Heute meldet die App Zustände an den Dienst, die nie gespeichert wurden, ein Erinnerungsfehler blockiert die ganze Abschrift, und eine Verfälschung auf dem Rückweg würde keine Probe bemerken.

## Purpose

Die App meldet an Claude nur, was wirklich gespeichert ist. Lehnt der Dienst eine Abschrift ab, kommt so viel wie möglich trotzdem an. Und die Kettenprobe beweist durch eine Gegenprobe, dass sie eine Verfälschung auf dem Rückweg auch bemerkt.

## Source

- App (nur diese zwei Dateien): `Services/TrackerManager.swift` (`createTracker`, `deleteTracker`, `logEntry`, `removeLastLogToday`), `Meditationstimer iOS/Claude/ClaudeSync.swift` (Nachsendung nach 400, ca. Zeilen 72-86).
- Vorbild: `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift` (`performReportingFailure`: `createTracker(..., save: false)`, einspeisbares `save`, bei Fehler `rollback()`).
- Prüfwerkzeug: `server/test/kettendienst.ts`, `Scripts/kettenprobe.sh` (`auswerten_gegenprobe`), `DOCS/vertrag/kettenprobe-tabelle.md`.
- Dienst (nur lesen): `server/src/transcripts.ts` (`reminderProblem`), `server/src/read-tools.ts`.

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| `ClaudeTrackerGateway` | module | Vorbild für einspeisbares Speichern; nur lesen |
| `TranscriptBuilder.build` | module | setzt `reminders` vor dem Gewohnheiten-Teil; nur lesen |
| `ClaudeSync`, `ClaudeSyncTests` | module/test | Nachsendung; Test mit Dienst-Attrappe |
| `RueckwegGewohnheitenUITests` (12 Tests), `KettenprobeErinnerungenUITests` | test | Läufe der Kettenprobe; nur nutzen |
| `Scripts/mit-sperren.sh`, `Scripts/kettenprobe.sh` | script | Sperren für schwere Läufe |
| `Logger` (os) | module | Protokollzeile bei Speicherfehler |

## Scope

### Affected Files

| File | Change Type | Description |
|------|-------------|-------------|
| `Services/TrackerManager.swift` | MODIFY | einspeisbares Speichern, `rollback()` und Logger-Zeile bei Fehler, Folgen nur nach Erfolg (ca. 25 Zeilen) |
| `Meditationstimer iOS/Claude/ClaudeSync.swift` | MODIFY | gestufte Nachsendung (ca. 15 Zeilen) |
| `LeanHealthTimerTests/TrackerManagerSaveFailureTests.swift` | CREATE | Unit-Test mit scheiterndem Speichern, zuerst rot |
| `LeanHealthTimerTests/ClaudeSyncTests.swift` | MODIFY | Tests der Stufen mit Dienst-Attrappe |
| `server/test/transcripts-v2.test.ts` | MODIFY | Dienst-Test: abgelehnte Erinnerung 400, Abschrift ohne `reminders` angenommen |
| `server/test/kettendienst.ts` | MODIFY | Gegenprobe-Art `KETTE_GEGENPROBE=rueckweg` am Vorsatz |
| `Scripts/kettenprobe.sh` | MODIFY | Auswertung der neuen Gegenprobe-Art über `auswerten_gegenprobe` |
| `DOCS/vertrag/kettenprobe-tabelle.md` | MODIFY | Gründe für Rückweg-Proben, die grün bleiben |
| `DOCS/artifacts/302-nacharbeit-kettenprobe/` | CREATE | Rohprotokolle mit Stand (Läufe normal und Gegenprobe) |

### Estimated Changes

- Dateien: 9; App-Code 2 Dateien, ca. 40 Zeilen.
- LoC: ca. +260/-10 (mit Tests und Protokollen).

## Punkt 1: Speichern scheitert still (Befund F002)

`createTracker` (L29, `if save { try? context.save() }`), `deleteTracker` (L35), `logEntry` (L82) und `removeLastLogToday` (L192) schlucken Fehler. Der Kontext behält dann die nicht gespeicherte Änderung (eingefügt bzw. gelöscht). Die Abschrift (`ClaudeSync` liest `trackers()` per Fetch aus dem Hauptkontext) meldet einen Zustand, der nach einem Neustart weg ist; es gibt kein Protokoll. Nach gescheitertem `logEntry` laufen HealthKit-Schreiben und Abbruch passender Smart Reminders trotzdem.

**Festlegung (1A):** Die APIs bleiben nicht werfend, die rund 12 Aufrufer in 9 Dateien ändern sich nicht. Das Speichern ist einspeisbar (Muster `ClaudeTrackerGateway`). Bei Fehler: `rollback()` des Kontexts und eine Logger-Zeile mit Status, ohne Inhalt (kein Name, keine Notiz, keine Werte). HealthKit-Schreiben und Abbruch passender Smart Reminders erfolgen nur nach erfolgreichem Speichern. Kein Fehler in der Oberfläche. Ungespeicherter Zustand bleibt nicht im Kontext und taucht nicht in der nächsten Abschrift auf.

Zu prüfen beim Bau (Gegenlesen): `TrackerRow` (L391, L503), `ChallengeTodayCard` (L158, L320) und `AddTrackerSheet` (eigenes `save` nach `createFromPreset`), weil `rollback()` auf dem geteilten Hauptkontext wirkt. Alle vier Pfade speichern sofort, ausstehend ist nur die eigene Änderung.

## Punkt 3: Nachsendung nach 400

**Originalhinweis des Tech Leads (#262, Kommentar):** „Lehnt der Dienst wegen `reminders` ab, hilft das Nachsenden ohne `trackers` nicht. Soll die Schutzregel auch für `reminders` gelten, müsste die Nachsendung beide Felder weglassen.“ Dazu die „Später:“-Zeile: „Nachsendung nach 400 auch ohne `reminders`.“

**Der Ticket-Text war verkürzt.** Er sagt „enthält die Nachsendung die Erinnerungen nicht“. Gemeint und tatsächlich offen ist: Eine vom Dienst abgelehnte Erinnerung (`reminderProblem`, `server/src/transcripts.ts` L70-84: doppelte Kennung, unbekanntes Programm oder unbekannte Atemübung) blockiert heute die ganze Abschrift, auch Meditation und Workout. Der umgekehrte Fall, Gewohnheiten verursachen die 400, trägt die Erinnerungen heute schon weiter (AC-18 aus #267, `ClaudeSyncTests` L1021-1032) und bleibt so.

**Festlegung (3A), gestufte Nachsendung in `ClaudeSync`:** Erster Versuch mit allem. Bei 400: erneut ohne Gewohnheiten (Erinnerungen bleiben drin, wie heute). Bei erneutem 400: zusätzlich ohne `reminders`. Der Dienst nimmt eine Abschrift ohne `reminders` an und liest sie als „keine Erinnerungen“ (`server/src/read-tools.ts` L26).

**Bekannte Grenze:** Nach der dritten Stufe sieht Claude bis zur nächsten gültigen Abschrift keine Erinnerungen. Das ist weniger als heute (da kommt gar keine neue Abschrift an). Ein Kennzeichner (z. B. `shortened`) wäre eine Schemaänderung und gehört nicht in diese Runde.

## Punkt 2: Gegenprobe für den Rückweg

Die bestehende Gegenprobe (`KETTE_GEGENPROBE=1`, `kettendienst.ts` L110-142) verfälscht jeden Aufruf eines schreibenden Werkzeugs, also den Hinweg. Eine Verfälschung auf dem Rückweg wird nie geprüft.

**Festlegung (2A):** Neue Art `KETTE_GEGENPROBE=rueckweg`. Der Vorsatz im Prüfdienst (`stoerungVorsatz`, vor `POST /app/transcript`) verfälscht den Body der Abschrift: Tage, Werte, Notizen, Antworten, Ziele, `completed`, Sitzungen. `generatedAt` bleibt unverändert. Schreibwerkzeuge bleiben echt, damit jedes Rot dem Rückweg zuzuordnen ist. Die Auswertung läuft über `auswerten_gegenprobe` in `Scripts/kettenprobe.sh`: Jeder der 12 Tests aus `RueckwegGewohnheitenUITests` ist rot oder hat einen Grund in `DOCS/vertrag/kettenprobe-tabelle.md`. Erwartet grün mit Grund: `testAntwortWaehrendStoerungWirdNachgeholt` (prüft das Nachholen nach 503); das zeigt erst der Lauf. Das Rohprotokoll mit Stand kommt ins Repo. Nur Prüfwerkzeug, kein App-Code, kein Betrieb.

## Alternativen (verworfen) und was sie kippen würde

| Punkt | Alternative | Warum verworfen / was sie kippen würde |
|---|---|---|
| 1 | 1B: APIs werfend, alle Aufrufer ändern (ca. 12 Dateien, 120+ Zeilen) | sprengt die Grenze; die Oberfläche hat keinen Fehlerweg, Aufrufer schrieben wieder `try?`. Würde gelten, wenn der PO künftig eine sichtbare Fehlermeldung beim Speichern will; dagegen sprechen die Entscheidung „Lieferungen ohne App-Entscheidung“ und die Einfachheitsregel des PO vom 13.11.2026. |
| 3 | 3B: einmal nachsenden, beides weglassen (ca. 6 Zeilen) | verschlechtert den heutigen Schutz: Erinnerungen fehlen auch dann, wenn die Gewohnheiten schuld waren. Wäre nur richtig, wenn der Dienst `reminders` getrennt prüft und den Rest annimmt (Teilannahme im Dienst statt Nachsendung in der App). |
| 2 | 2B: Ausgabe von `history` verfälschen | prüft nur das Lesewerkzeug, nicht die Abschrift der App |

## Nebenwirkungen

Keine neuen Berechtigungen, keine neuen AppStorage-Schlüssel, keine neuen Abhängigkeiten, nichts Sichtbares (kein Entwurf nötig).

## Auftragsgrenzen

- Schwere Läufe (Bau, Simulator, Kettenprobe) nur über `Scripts/mit-sperren.sh` bzw. `Scripts/kettenprobe.sh` (nimmt die Sperren selbst). Auf dem iMac läuft immer nur ein großer Lauf.
- Parallel laufen #241, #229 und eine zweite Nacharbeit: deren Bereiche nicht anfassen.
- Kein Gerät von Henning, nichts am Betrieb des Dienstes, keine Secrets.
- Teilagenten und Nachfolgerinnen nur Opus oder Sonnet. Freigaben mit Hennings Wort nie selbst geben, keinen Hook umgehen.
- Reihenfolge: Spec, rote Tests (Unit Punkt 1 und 3, Dienst-Test `reminderProblem`), App-Code, Prüfdienst-Gegenprobe, Läufe `kettenprobe.sh RueckwegGewohnheitenUITests/` mit `KETTE_GEGENPROBE=rueckweg` und normal, Lauf `KettenprobeErinnerungenUITests/`.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Nacharbeit innerhalb bestehender Muster (Gateway-Speichern, Nachsendung, Gegenprobe); keine neue Struktur, kein Schema, keine neue Abhängigkeit.

## Test Plan

### Automated Tests (TDD RED)

- [ ] Test 1: GIVEN ein `TrackerManager` mit scheiterndem Speichern WHEN `logEntry` aufgerufen wird THEN ist der Eintrag nach `rollback()` nicht im Kontext, HealthKit wird nicht geschrieben und kein Smart Reminder abgebrochen (zuerst rot).
- [ ] Test 2: GIVEN scheiterndes Speichern WHEN `createTracker`, `deleteTracker` und `removeLastLogToday` laufen THEN bleibt der Kontext im gespeicherten Zustand und die nächste Abschrift enthält die Änderung nicht.
- [ ] Test 3: GIVEN eine Dienst-Attrappe antwortet erst 400 und dann 200 WHEN `ClaudeSync` sendet THEN enthält die zweite Sendung keine Gewohnheiten, aber die Erinnerungen.
- [ ] Test 4: GIVEN die Attrappe antwortet zweimal 400 WHEN `ClaudeSync` sendet THEN enthält die dritte Sendung weder Gewohnheiten noch `reminders` und Meditation und Workout sind enthalten.
- [ ] Test 5: GIVEN eine Abschrift mit doppelter Erinnerungskennung WHEN sie am Dienst eingeht THEN antwortet er 400, und dieselbe Abschrift ohne `reminders` wird angenommen.
- [ ] Test 6: GIVEN `KETTE_GEGENPROBE=rueckweg` WHEN `kettenprobe.sh RueckwegGewohnheitenUITests/` läuft THEN ist jeder der 12 Tests rot oder in der Tabelle mit Grund aufgeführt.

## Acceptance Criteria

- **AC-1 (Speichern scheitert, kein Zustand bleibt):** GIVEN `logEntry`, `createTracker`, `deleteTracker` oder `removeLastLogToday` mit scheiterndem Speichern WHEN die Methode aufgerufen wird THEN macht sie `rollback()`, wirft nicht und lässt keine ungespeicherte Änderung im Kontext. Beleg: `TrackerManagerSaveFailureTests` (zuerst rot gelaufen).
- **AC-2 (Folgen nur nach Erfolg):** GIVEN scheiterndes Speichern in `logEntry` WHEN der Aufruf endet THEN wurde weder nach HealthKit geschrieben noch ein passender Smart Reminder abgebrochen; bei erfolgreichem Speichern geschieht beides wie bisher. Beleg: `TrackerManagerSaveFailureTests`.
- **AC-3 (Protokoll ohne Inhalt, keine Oberfläche):** GIVEN ein Speicherfehler WHEN er behandelt wird THEN steht genau eine Logger-Zeile mit Status ohne Namen, Notizen oder Werte im Protokoll, und es erscheint kein Fehler in der Oberfläche. Beleg: `TrackerManagerSaveFailureTests` (Protokollzeile über einspeisbare Senke) und Durchsicht der Diffs.
- **AC-4 (Abschrift ohne Ungespeichertes):** GIVEN ein gescheitertes Speichern WHEN die nächste Abschrift an den Dienst gebaut wird THEN enthält sie die nicht gespeicherte Änderung nicht. Beleg: `TrackerManagerSaveFailureTests` (Abschrift nach Fehlschlag).
- **AC-5 (Aufrufer unverändert):** GIVEN die APIs von `TrackerManager` WHEN der Diff geprüft wird THEN sind Signaturen nicht werfend wie zuvor und außer `TrackerManager.swift` und `ClaudeSync.swift` ist kein App-Code geändert. Beleg: `git diff --stat` im Qualitätstor-Protokoll und bestehende Unit-Läufe grün.
- **AC-6 (Stufe 2 bleibt wie heute):** GIVEN der Dienst lehnt die erste Abschrift mit 400 ab und nimmt die zweite an WHEN `ClaudeSync` sendet THEN enthält die zweite Sendung keine Gewohnheiten, aber die Erinnerungen (AC-18 aus #267 bleibt erfüllt). Beleg: `ClaudeSyncTests` (bestehender Test L1021-1032 plus Stufentest).
- **AC-7 (Stufe 3 rettet Meditation und Workout):** GIVEN der Dienst lehnt die ersten beiden Sendungen mit 400 ab WHEN `ClaudeSync` sendet THEN geht eine dritte Sendung ohne Gewohnheiten und ohne `reminders` hinaus, die Meditation und Workout enthält. Beleg: `ClaudeSyncTests` (Test mit Dienst-Attrappe).
- **AC-8 (kein Endlosschleife):** GIVEN der Dienst antwortet auf alle drei Sendungen mit 400 WHEN `ClaudeSync` sendet THEN endet der Ablauf nach genau drei Sendungen ohne weiteren Versuch. Beleg: `ClaudeSyncTests` (Zähler der Attrappe gleich 3).
- **AC-9 (Dienst-Seite):** GIVEN eine Abschrift mit abgelehnter Erinnerung (`reminderProblem`, z. B. doppelte Kennung) WHEN sie am Dienst eingeht THEN antwortet er 400, und dieselbe Abschrift ohne `reminders` wird angenommen. Beleg: `server/test/transcripts-v2.test.ts`.
- **AC-10 (Lauf Erinnerungen):** GIVEN der geänderte `ClaudeSync` WHEN `kettenprobe.sh KettenprobeErinnerungenUITests/` läuft THEN sind alle Tests der Klasse grün. Beleg: Rohprotokoll in `DOCS/artifacts/302-nacharbeit-kettenprobe/`.
- **AC-11 (Rückweg-Gegenprobe verfälscht nur die Abschrift):** GIVEN `KETTE_GEGENPROBE=rueckweg` WHEN der Prüfdienst `POST /app/transcript` empfängt THEN sind Tage, Werte, Notizen, Antworten, Ziele, `completed` und Sitzungen im Body verfälscht, `generatedAt` ist unverändert und Schreibwerkzeuge laufen echt. Beleg: Test oder Selbstprüfung in `server/test/kettendienst.ts` und Lauf mit der Gegenprobe.
- **AC-12 (jede Rückweg-Probe bewertet):** GIVEN der Lauf `kettenprobe.sh RueckwegGewohnheitenUITests/` mit `KETTE_GEGENPROBE=rueckweg` WHEN `auswerten_gegenprobe` auswertet THEN ist jeder der 12 Tests rot oder mit Grund in `DOCS/vertrag/kettenprobe-tabelle.md` geführt, und der Lauf meldet 12 von 12 bewertet. Beleg: Rohprotokoll der Gegenprobe und die Tabelle.
- **AC-13 (Normallauf grün):** GIVEN derselbe Lauf ohne Gegenprobe WHEN `kettenprobe.sh RueckwegGewohnheitenUITests/` läuft THEN sind alle 12 Tests grün. Beleg: Rohprotokoll mit Stand im Repo.
- **AC-14 (Ticket-Text und Grenze festgehalten):** GIVEN diese Spec WHEN sie gelesen wird THEN zitiert sie den Originalhinweis des Tech Leads aus #262, erklärt, was tatsächlich offen ist, und nennt die bekannte Grenze (keine Erinnerungen bis zur nächsten gültigen Abschrift, kein Kennzeichner). Beleg: Abschnitt „Punkt 3“ dieser Spec, im Issue-Kommentar verlinkt.
- **AC-15 (Grenzen eingehalten):** GIVEN alle Läufe der Nacharbeit WHEN die Protokolle geprüft werden THEN liefen schwere Läufe nur über `mit-sperren.sh` bzw. `kettenprobe.sh`, es gab nie zwei große Läufe gleichzeitig, und es wurden weder Hennings Geräte, der Betrieb des Dienstes noch Secrets berührt. Beleg: Sperrprotokolle der Läufe und Qualitätstor-Protokoll.

## Definition of Done

- [ ] AC-1 bis AC-15 erfüllt; Unit-, Dienst- und Kettenläufe grün mit `Executed N tests`, N ≥ 1.
- [ ] Gegenprobe Rückweg gelaufen, je Test rot oder mit Grund in `DOCS/vertrag/kettenprobe-tabelle.md`, Rohprotokoll mit Stand im Repo.
- [ ] Lauf `KettenprobeErinnerungenUITests/` grün.
- [ ] Ausgeliefert (selbst zusammengeführt bei grüner Prüfung), Belegkommentar mit Gegenprüfung Tech Lead (D14) am Issue #302, Issue geschlossen.
- [ ] Kein Gerät von Henning, nichts am Betrieb des Dienstes, keine Secrets.

## Changelog

- 2026-12-14: Initial spec created
