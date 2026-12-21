---
entity_id: feature-342-2-erinnerung-stufenplan
type: feature
created: 2026-12-21
updated: 2026-12-21
status: draft
workflow: feat-342-2-erinnerung-stufenplan
issue: 342
epic: 326
round: 342-2
parent: openspec/specs/integrations/claude-erinnerung.md
risk: medium
affected_files:
  - Meditationstimer iOS/Models/SmartReminder.swift
  - Meditationstimer iOS/Models/ReminderRoute.swift
  - Meditationstimer iOS/Models/ClaudeDelivery.swift
  - Meditationstimer iOS/Models/ClaudeApply.swift
  - Meditationstimer iOS/Models/ReminderTranscript.swift
  - Meditationstimer iOS/SmartReminderEngine.swift
  - Meditationstimer iOS/SmartRemindersView.swift
  - Contracts/validator/src/reminder.ts
  - Contracts/validator/src/index.ts
  - Contracts/validator/src/messages.ts
  - Contracts/schema/delivery-v1.schema.json
  - Contracts/transcript/transcript-v2.schema.json
  - Contracts/deliveries/valid/reminder-challenge.json
  - Contracts/deliveries/vertrag/reminder-wirkung-ziel-stufenplan.json
  - Contracts/deliveries/invalid/reminder-challenge-unknown.json
  - DOCS/vertrag/lieferformat.md
  - DOCS/vertrag/wirkungstabelle.md
  - DOCS/vertrag/felder.json
  - server/src/write-tools.ts
  - server/src/transcripts.ts
  - server/src/mcp.ts
  - server/src/forms.ts
---

# Stufenplan als Ziel einer Erinnerung (#342, Runde 342-2 von 2)

## Approval

- [ ] Approved

## Purpose

Claude kann eine Erinnerung liefern, die auf einen Stufenplan zeigt (`target {type: "challenge", itemId}`). Heute lehnt der Dienst das ab, und Claude musste Erinnerungen zu einem Plan falsch an die Meditation koppeln.

**Von Claude lieferbar: ja**, mit `reminder_create`, für einen vorhandenen Plan oder zusammen mit einem neuen Plan in derselben Lieferung.

**Was Henning merkt:** Die Erinnerung kommt nur an den Tagen des Plans, vom ersten bis zum letzten Tag. Antippen öffnet „Heute“ mit blauem Rahmen am Plan. Ist der heutige Tag im Plan schon erledigt, kommt sie heute nicht mehr. Beim Bearbeiten zeigt die App für sie keinen Rückblick-Zeitraum. Es gibt keinen neuen Text in der App.

## Ziel vor Ticket

- **Bereich, Baustein:** Gewohnheiten, Baustein Erinnerung.
- **Kann die App schon:** Plan-Karte mit Tagesstand unter „Heute“; Erinnerung an eine Karte mit Rahmen und Entfallen.
- **Echter Unterschied:** Ein Plan ist bisher kein Ziel, und er hat Anfang und Ende.

## Source

- Kontext und Analyse (Variante A, zwölf Entscheidungen): `DOCS/context/feat-342-2-erinnerung-stufenplan.md`
- Vorrunde: `DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md`
- Vertrag: `DOCS/vertrag/lieferformat.md` (Abschnitt „Erinnerung“), `DOCS/vertrag/wirkungstabelle.md`

## Abgrenzung

### Nicht in dieser Runde

- **Teil (c), Tagesimpuls im Mitteilungstext:** wird nicht gebaut; der Text wäre beim Vorausplanen eingefroren.
- Neue Texte, neue Oberfläche, neue Rechte. `ContentView.swift` und `Localizable.xcstrings` bleiben unberührt (#350).
- Bestandsziele `meditation`, `breath`, `workout`, `noalc`, `card` und Erinnerungen ohne Ziel: unverändert.
- Nebenbefund: Der Editor zeigt bei Karten-Erinnerungen den unzutreffenden Rückblick-Satz. Nur notiert.

### Fachliche Festlegungen

1. **Plantage:** Eine Mitteilung gibt es nur an Tagen vom ersten bis einschließlich letzten Plantag, an den gewählten Wochentagen, wenn die Uhrzeit noch bevorsteht. Es sind Einmal-Anfragen, keine wiederholenden: So kommt der erste Tag auch ohne Öffnen der App, und nach dem letzten Tag bleibt es still.
2. **Erledigt:** Der heutige Plantag gilt als erledigt, wenn er einen Eintrag hat (Impuls, Frage) oder sein Ziel erreicht ist (Minuten laut Tagebuch der App, oder Gewohnheit gelungen). Ein Eintrag an einem anderen Tag zählt nicht für heute.
3. **Keine Mitteilung,** wenn der Plan unbekannt, beendet, zurückgenommen oder vorbei ist oder sein Startdatum ungültig ist. Die Erinnerung selbst bleibt in der Liste.
4. **Antippen:** immer Reiter „Heute“ mit Rahmenkennung gleich der Plan-Kennung (ohne Vorsatz `card-`). Ist keine Plan-Karte da, erscheint kein Rahmen. Während einer laufenden Einheit passiert nichts, wie bisher.
5. **Nach einem Eintrag** wird sofort neu geplant. Der Motor hört dafür auf das Speichern der Gewohnheiten, aber nur, solange eine Erinnerung auf einen Stufenplan zeigt.
6. **`lookbackHours`** bleibt Pflicht wie bei `card` und hat keine Wirkung; der Bauplan sagt das.
7. **Editor:** Rückblick-Auswahl und -Satz sind ausgeblendet, solange das Ziel der Stufenplan ist und die Art nicht umgestellt wurde. Umstellen löst das Ziel wie heute.
8. **Fassung 3:** Eine Lieferung mit einem Stufenplan-Ziel wird als `hhhaven.delivery/3` abgelegt. Es gibt keinen App-Bau vor Ende dieser Runde, darum genügt Fassung 3; kommt doch einer, braucht `challenge` eine eigene Fassung.
9. **Bekannte Pläne im Dienst:** Pläne aus Abschrift und Lieferungen, dazu die aus derselben Lieferung. Beendete (`ended`) und zurückgenommene Pläne gelten als unbekannt.
10. **Abschrift:** meldet `target {type: "challenge", itemId}` ohne Nachschlagen, auch wenn der Plan beendet ist. So bleibt die Erinnerung für Claude sichtbar und rücknehmbar.
11. **Platz:** Die Erinnerung belegt nach Planende weiter einen der sechs Plätze, bis Claude sie zurücknimmt; der Bauplan sagt das.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine; ADR 0002 deckt die Zielart als Erweiterung des Bausteins Erinnerung.
- **Verworfen:** B, wie eine Karte behandeln (wiederholende Mitteilungen auch vor Beginn und nach Ende des Plans); C, in zwei Teile schneiden (erster Teil mahnt an erledigten Tagen).

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `ChallengeProgress.compute`, `HabitSourceLoader.fulfilledDays`, `diarySeconds` | Bestand | Tagesstand, synchron nutzbar |
| `expandedRequests`, `cappedRequests` | Bestand | Leiter und Budget 60 (#243, #246) |
| `ChallengeTodayCard` | Bestand | trägt schon den Rahmen mit der Plan-Kennung |
| Fassung 3 und `X-Delivery-Formats` | Runde 342-1 | im Betrieb |

## Scope

Grenze dieser Runde: 7 App-Dateien (PO 21.12.2026, einmalig), höchstens 250 Zeilen App-Code. Pfade unter `Meditationstimer iOS/`.

| Datei | Inhalt | ca. Zeilen |
|---|---|---|
| `Models/SmartReminder.swift` | Zielart `.challenge(itemId:)` samt `userInfo` | 5 |
| `Models/ReminderRoute.swift` | Lesen aus `userInfo`, Sprung „Heute“ mit Rahmen | 6 |
| `Models/ClaudeDelivery.swift` | `challenge` mit Pflicht-`itemId` lesen | 5 |
| `Models/ClaudeApply.swift` | Plan aus Bestand oder derselben Lieferung auflösen | 8 |
| `Models/ReminderTranscript.swift` | Ziel melden | 3 |
| `SmartReminderEngine.swift` | Planung an Plantagen, Tagesstand, Neuplanung nach Speichern | 80 |
| `SmartRemindersView.swift` | Rückblick ausblenden | 3 |

**Dienst und Vertrag (zählen nicht zum App-Budget):** Prüfer (`reminder.ts`, `index.ts`, `messages.ts`: Zielart, `knownChallenges`, Meldung), beide Schemata, drei neue Beispiele, `lieferformat.md`, `wirkungstabelle.md`, `felder.json`, `write-tools.ts` (bekannte Pläne, Fassung), `transcripts.ts` (Annahme), `mcp.ts` und `forms.ts` (Texte). Alles im selben Änderungssatz.

## Implementation Details

- `PlannedReminderRequest` bekommt ein Merkmal für Einmal-Anfragen mit festem Ende. `expandedRequests` verlängert sie nicht, zählt sie aber vom Budget ab; `cappedRequests` kappt wie bisher die fernsten.
- Kennung je Mitteilung: Wochentag plus fortlaufende Woche (`week` 1, 2, …), damit keine zwei Anfragen dieselbe Kennung tragen.
- `ReminderPlanContext` bekommt die Pläne samt Tagesstand; `plannedRequests` bleibt rein. `liveContext` füllt sie synchron aus Ablage, Gewohnheiten und Tagebuch.
- `targetItemId` liefert die Plan-Kennung, damit das Streichen nach Art (`cancelMatchingReminders`) sie auslässt. Die Prüfung gegen `knownItemIds` darf Pläne nicht als gelöscht werten.
- Neuplanung: `ModelContext.didSave` mit demselben Container (Vorbild `ClaudeSyncTrigger`). Die Planung schreibt nichts, daher keine Schleife.

## Expected Behavior

- **Input:** Lieferung (Fassung 3) mit einer Erinnerung, `target {type: "challenge", itemId: "claude.…"}` und `lookbackHours`.
- **Output:** Dienst und App nehmen sie an; je bevorstehendem Plantag eine Mitteilung; Antippen öffnet den Plan.
- **Side effects:** Neuplanung nach Einträgen; Abschrift meldet das Ziel. Keine neuen Schlüssel in UserDefaults oder `Info.plist`.
- **Alte App** (meldet nur `1,2`): Die Lieferung bleibt liegen, `delivery_status` nennt den Grund.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests`, „Server“ = `server/test/`. UI-Tests suchen über Kennungen; tagesabhängige Prüfungen laufen mit fester App-Uhr. Ein Lauf zählt nur mit `Executed N tests`, N ≥ 1.

**Lieferprobe zuerst (erster roter Test)**

- **AC-1:** (UI, `uitest-claude-apply`) Given eine Lieferung der Fassung 3 mit einem neuen Stufenplan und einer Erinnerung darauf / When die App sie anwendet / Then steht die Erinnerung in der Liste, und die Diagnose zeigt je bevorstehendem Plantag eine Mitteilung mit `target=challenge:<Kennung>`.
- **AC-2:** (UI) Given diese Erinnerung / When die Mitteilung angetippt wird, bei Kaltstart und bei laufender App / Then ist der Reiter „Heute“ gewählt, die Plan-Karte trägt den Rahmen, und nichts startet.
- **AC-3:** (UI) Given diese Erinnerung mit einer Uhrzeit später am Tag und ein offener Plantag / When der Tagesimpuls in der App abgeschlossen wird / Then ist für heute ohne Neustart keine Mitteilung mehr geplant, die für die folgenden Plantage bleiben.

**Vertrag**

- **AC-4:** (Vertragstest) Given `valid/reminder-challenge.json` (bekannter Plan) und das Paar `vertrag/reminder-wirkung-ziel-stufenplan.json` (Plan in derselben Lieferung) / When Prüfer und Schema laufen / Then sind beide gültig.
- **AC-5:** (Vertragstest) Given ein Ziel `challenge` mit unbekannter Kennung (`invalid/reminder-challenge-unknown.json`), ohne `itemId`, mit fremdem Feld oder mit der Kennung einer Karte / When der Prüfer läuft / Then lehnt er jeweils ab, und die Meldung nennt den Stufenplan. Ebenso ist ein Stufenplan als Ziel `card` weiter ungültig.

**Dienst**

- **AC-6:** (Server) Given ein laufender Plan in der Abschrift oder in einer wartenden Lieferung / When `reminder_create` mit Ziel `challenge` aufgerufen wird / Then liegt die Lieferung als `hhhaven.delivery/3` bereit; Bestandsziele behalten ihre Fassung.
- **AC-7:** (Server) Given ein beendeter oder zurückgenommener Plan / When `reminder_create` oder `item_update` darauf zeigt / Then lehnt der Dienst mit verständlichem Grund ab, und nichts wird abgelegt.
- **AC-8:** (Server) Given eine Abschrift mit einer Erinnerung auf einen Stufenplan, auch einen beendeten / When die App sie sendet / Then nimmt der Dienst sie an und `show` nennt das Ziel; ohne `itemId` lehnt er sie ab.
- **AC-9:** (Server) Given die Texte von `reminder_create`, `forms` und der Grundtext / When sie gelesen werden / Then nennen sie `challenge`, das Entfallen an erledigten Tagen, die Stille nach dem letzten Plantag, den weiter belegten Platz und den wirkungslosen `lookbackHours`.

**App-Logik**

- **AC-10:** (Unit) Given eine Lieferung mit Ziel `challenge` / When sie gelesen und angewendet wird / Then trägt die Erinnerung das Ziel, für Pläne aus dem Bestand und aus derselben Lieferung in beliebiger Reihenfolge; ein unbekannter Plan ergibt `TARGET_UNKNOWN` und ändert nichts; Speichern und Laden erhält das Ziel.
- **AC-11:** (Unit) Given ein Plan über 14 Tage ab morgen und eine tägliche Erinnerung / When geplant wird / Then entstehen genau 14 Einmal-Anfragen mit verschiedenen Kennungen, die erste am Starttag, die letzte am letzten Plantag, keine wiederholende.
- **AC-12:** (Unit) Given ein laufender Plan und nur einzelne Wochentage bzw. eine heute schon vergangene Uhrzeit / When geplant wird / Then gibt es Anfragen nur an diesen Wochentagen innerhalb der Plantage und keine für heute.
- **AC-13:** (Unit) Given ein vorbei liegender, beendeter, unbekannter Plan oder einer mit ungültigem Startdatum / When geplant wird / Then gibt es keine Anfrage, und die Erinnerung bleibt in der Liste.
- **AC-14:** (Unit) Given heute erledigt durch Eintrag, durch Minuten-Ziel laut Tagebuch oder durch gelungene Ziel-Gewohnheit / When geplant wird / Then fehlt nur die Anfrage für heute; ein Eintrag von gestern oder zu wenige Minuten ändern nichts.
- **AC-15:** (Unit) Given eine Plan-Erinnerung über 90 Tage und weitere Erinnerungen, wiederholende und Einmal-Anfragen / When Leiter und Kappung laufen / Then sind es höchstens 60 Anfragen, keine liegt nach dem Planende, die nächsten bleiben erhalten und wiederholende fallen nicht weg.
- **AC-16:** (Unit) Given der Motor / When Gewohnheiten gespeichert werden / Then plant er genau dann neu, wenn eine Erinnerung auf einen Stufenplan zeigt; die Planung löst kein weiteres Speichern aus.
- **AC-17:** (Unit) Given eine Plan-Erinnerung / When eine Meditation gespeichert wird und `cancelMatchingReminders` läuft / Then wird die Erinnerung nicht gestrichen.
- **AC-18:** (Unit) Given eine Plan-Erinnerung, auch auf einen beendeten Plan / When die Abschrift gebaut wird / Then enthält sie `target {type: challenge, itemId}` und besteht das Schema.
- **AC-19:** (UI) Given die Plan-Erinnerung im Editor / When er geöffnet wird / Then fehlen `reminder.editor.lookback` und `reminder.editor.lookbackHint`; nach Umstellen auf Workout sind beide da.

**Kette**

- **AC-20:** (UI-Kettenprobe) Given Plan und Erinnerung über die echten Werkzeuge am lokalen Dienst, App mit Fassungen `1,2,3` / When die App abgleicht / Then ist die Erinnerung geplant, und `delivery_status` meldet sie als angekommen.
- **AC-21:** (UI-Gegenprobe) Given dieselbe Erinnerung, App mit `1,2` / When die App abgleicht / Then erscheint sie nicht und bleibt mit Hinweis wartend, nicht abgelehnt.

**Bestand und Betrieb**

- **AC-22:** (Unit, UI, Server) Given Bestandsziele und Erinnerungen ohne Ziel / When die vorhandenen Erinnerungstests laufen / Then sind sie ohne Änderung ihrer Erwartungen grün.
- **AC-23:** (Vertrag) Given der Änderungssatz / When `Scripts/test-vertrag.sh` und `Tests/release/test-wirkungstabelle.sh` laufen / Then sind beide grün, und jede neue Angabe hat eine Zeile mit Stand `belegt`.
- **AC-24 (nachgelagert):** (Betrieb) Given der Dienst ist vor der App ausgerollt / When Zustand und Werkzeugtext im Betrieb geprüft werden / Then ist der neue Stand belegt, ohne etwas in Hennings Konto anzulegen.
- **AC-25:** (Umfang) Given der Diff / When er geprüft wird / Then sind es höchstens die 7 genannten App-Dateien und 250 Zeilen App-Code, keine Funktion über 50 Zeilen, `ContentView.swift` und `Localizable.xcstrings` unverändert.

## Test Plan

- **Rot zuerst:** AC-1, danach AC-4 bis AC-19.
- Reihenfolge: Lieferprobe → Vertrag und Prüfer → Dienst → App → Kette → Dienst ausrollen → App ausliefern.
- UI- und App-Läufe nur über `Scripts/mit-sperren.sh`, Kette über `Scripts/kettenprobe.sh`.

## Risiken

- **Budget 60:** Ein langer Plan mit zwei Erinnerungen reicht rund 30 Tage, ohne die App zu öffnen; jedes Öffnen füllt nach.
- **Meditation von der Uhr:** steht nur in Health, nicht im Tagebuch der App. Bei Minuten-Zielen kommt die Erinnerung dann trotzdem. Hingenommen.
- **Speicher-Meldung** kommt im Thread des Speicherns; die Planung liest mit eigenem Kontext (AC-16).
- **Dienst vor App:** Sonst lehnt der Dienst die Abschrift einer neuen App ab.

## Definition of Done

- [ ] AC-1 bis AC-25 belegt, Lieferprobe AC-1 war der erste rote Test.
- [ ] Vertrag und Wirkungstabelle im selben Änderungssatz.
- [ ] Dienst im Betrieb belegt, dann App ausgeliefert.
- [ ] Gegenprüfung VERIFIED.
- [ ] Meldung an den Leitstand; erst dann #342 schließen.
- [ ] Hennings Geräte: keine Aktion.

## Changelog

- 2026-12-21: Erste Fassung. PO-Entscheidung: ein Zug, einmalig 7 App-Dateien.
