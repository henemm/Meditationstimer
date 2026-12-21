# Kontext: #342 Runde 342-2, Stufenplan als Ziel einer Erinnerung

Workflow `feat-342-2-erinnerung-stufenplan`, Epic #326. Stand 4f7b3e3c. Grundlage: Analyse aus Runde 1
(`DOCS/context/feat-342-erinnerung-stufenplan.md`, Variante V1, Fassung 3). Zeilenangaben hier am Stand 4f7b3e3c geprüft.

## Ziel vor Ticket
- **Bereich / Baustein:** Gewohnheiten, Baustein Erinnerung, neue Zielart `challenge`.
- **Kann die App schon:** Stufenplan-Karte unter „Heute“ mit Tagesstand; Erinnerung an eine Karte (`card`) rahmt sie und entfällt, wenn heute erledigt.
- **Echter Unterschied:** Ein Stufenplan ist kein Ziel; er hat außerdem Anfang und Ende, eine Karte nicht.
- **Von Claude lieferbar (nach der Runde):** ja, `reminder_create` mit `target {type: "challenge", itemId}`.

## Betroffene Stellen: App
- `Models/SmartReminder.swift:40-56` `ReminderTarget`: neuer Fall `.challenge(itemId:)` samt `userInfo`.
- `Models/ReminderRoute.swift:16-29,50-66` Lesen aus `userInfo`, `plan(for:)`; Rahmenkennung ist die rohe `itemId` (die Karte trägt schon `.reminderHighlight(rowId: item.itemId, tab: .tracker)`, `Tracker/ChallengeTodayCard.swift:247`), nicht `card-…`.
- `ContentView.swift:161-173` `routePendingReminder` übergibt bekannte Kennungen; Stufenpläne aus `ClaudeStore.loadChallenges`. **Achtung:** `ContentView.swift` ist durch #350 (t7w) belegt; Alternative ohne Eingriff dort suchen oder nach deren Auslieferung main hereinholen.
- `Models/ClaudeDelivery.swift:370-384` `readReminderTarget`: `challenge` mit `itemId`.
- `Models/ClaudeApply.swift:283-306` `resolveReminderTarget` (Plan aus Bestand oder derselben Lieferung), `:328-332` Art `mindfulness`.
- `Models/ReminderTranscript.swift:42-52` Abschrift; `Known` braucht die Stufenpläne, die selbst in der Abschrift stehen.
- `SmartReminderEngine.swift`: `ReminderPlanContext` `:584`, `targetItemId` `:612`, `plannedRequests` `:623`, `isDoneToday` `:697`, `liveContext` `:710`.
- Erschöpfende `switch` über `ReminderTarget`: die vier Stellen oben.

## Betroffene Stellen: Vertrag und Dienst
- `Contracts/validator/src/reminder.ts`: `TARGET_TYPES`, `TargetIds`, `collectTargetIds`, `itemIdKnown`, `checkTarget` (itemId Pflicht wie `card`; `lookbackHours` siehe offene Punkte); `index.ts:19,381` `knownChallenges`; `messages.ts` `itemTargetUnknown` und Wertliste.
- Schemata: `delivery-v1` `reminderTarget` (enum plus Zweig), `transcript-v2` `reminderTarget` (enum plus Zweig mit Kennung).
- `server/src/write-tools.ts`: Snapshot `challenges`, Prüfkontext, `usesV3` (sonst schreibt `usesV2` wegen `itemId` im Ziel `/2` und ältere Apps lehnen die ganze Lieferung ab).
- `server/src/transcripts.ts:71-82` Zielprüfung der Abschrift; `mcp.ts:30,97-103`, `forms.ts:81-87` Texte; `read-tools.ts:156` reicht `target` nur durch.
- `DOCS/vertrag/lieferformat.md:7,192-213`, `wirkungstabelle.md:156-177`, `felder.json`; Beispielpaare `Contracts/deliveries/vertrag/` plus `valid/`, `invalid/reminder-challenge-unknown.json`.

## Befunde für die Analyse
1. **Fassung 3 genügt.** Der Leitstand bestätigt: kein App-Bau vor Ende dieser Runde (Fassung 9 wartet). Kommt doch einer, braucht `challenge` eine eigene Fassung.
2. **Anfang und Ende des Plans.** Runde 1 notierte „nicht gestartet → nicht geplant“. Das verlöre den ersten Tag: Plan heute Abend geliefert, Start morgen, App morgens nicht geöffnet → keine Mitteilung um 07:00. Ebenso liefen wiederholende Mitteilungen nach dem letzten Tag weiter, wenn die App zu bleibt. Vorschlag: bei Stufenplan-Zielen nur Einmal-Anfragen (`oneShotDate`, Leiter `expandedRequests` ab `:654` besteht schon) für Termine vom ersten bis zum letzten Plantag.
3. **Tagesstand synchron.** Die Planung läuft synchron, die Karte liest Minuten asynchron aus Health. `HabitSourceLoader.fulfilledDays` ist rein; Minuten synchron aus dem Tagebuch über `diaryEntries`/`diarySeconds` (`Services/HabitSourceLoader.swift:53-77`, Quelle der Abschrift seit #337). Impuls-Tag = Eintrag im Challenge-Tracker (`challengeItemId`), Berechnung `ChallengeProgress.compute`.
4. **Neuplanung nach Eintrag:** `CardAnswerWriter` plant neu (`ChallengeTodayCard.swift:162`), für `ChallengeEntryWriter` (`Services/ChallengeProgress.swift:181`, Aufrufe `ChallengeTodayCard.swift:454`, `ChallengeCompleteSheet.swift:44`) ist das zu prüfen. Tagebuch, Vordergrund, Tageswechsel und Claude-Lieferungen lösen schon aus (`SmartReminderEngine.swift:91`). `endChallenge` prüfen (`ClaudeStore.swift:149`).
5. **Zeilen- und Dateigrenze:** 7 App-Dateien (`SmartReminder`, `ReminderRoute`, `ContentView`, `ClaudeDelivery`, `ClaudeApply`, `ReminderTranscript`, `SmartReminderEngine`), geschätzt 100 bis 150 Zeilen. Über der Dateigrenze (4–5): in der Analyse einen kleineren Schnitt suchen, sonst dem PO mit Schätzung vorlegen.

## Offene Punkte (Analyse klärt)
- `lookbackHours` bei `challenge`: bedeutungslos. Empfehlung: nicht verlangen, wie ohne Ziel ignorieren.
- Welche Stufenpläne führt der Dienst als bekannt (beendet, zurückgenommen)? Vorbild `cardIds` und `isLive` in `write-tools.ts`.
- Text der Erinnerungsliste und Editor für `challenge` (Rückblick-Satz wäre falsch, vgl. PO-Entscheidungen Runde 1 zu `isUncoupled`). Wäre das eine sichtbare Änderung, gilt die Entwurfsregel; `Localizable.xcstrings` ist durch #350 belegt.
- Umstellen einer solchen Erinnerung im Editor (`merging`, `SmartReminderEngine.swift:228-236`).

## Lieferprobe zuerst
Erster roter Test: Lieferung (Fassung 3) mit neuem Stufenplan und Erinnerung darauf per `uitest-claude-apply` → Erinnerung geplant, Antippen öffnet „Heute“ mit Rahmen am Stufenplan, nach dem Eintrag entfällt sie heute. Vorbild `ReminderTapUITests.testKartenZielKaltstart` (`:239`). Dazu Kettenprobe mit `UITEST_SERVICE_FORMATS=1,2,3`, Gegenprobe `1,2` bleibt wartend.

## Randbedingungen
- Teil (c) Tagesimpuls im Mitteilungstext wird nicht gebaut.
- Dienst vor App ausrollen (henemm-infra `scripts/deploy-habits.sh`, `HH_COMMIT`).
- #350 in t7w: `ContentView.swift`, `Localizable.xcstrings` und neue Tests belegt; liefert voraussichtlich zuerst.
- Schwere Läufe nur über `Scripts/mit-sperren.sh`; nichts Fremdes beenden; keine Aktion an Hennings Geräten.
- Nach Auslieferung samt Dienst Meldung an den Leitstand (`hc send t1t`), #342 erst dann schließen.

## Analysis

**Art:** Feature. **Empfehlung:** Variante A, Fassung 3, eine Runde. Stand am Code 4f7b3e3c geprüft (main unverändert, #350 noch nicht ausgeliefert).

### Varianten
| Variante | Inhalt | App-Dateien / Zeilen | Folge |
|---|---|---|---|
| **A (empfohlen)** | eigene Zielart `challenge`, Einmal-Anfragen nur an Plantagen | 7 / ca. 110 | erster Tag sicher, nach dem letzten Tag still |
| B | wie Karte behandeln, wiederholende Anfragen | 6 / ca. 70 | Mitteilungen vor Beginn und nach Ende des Plans, solange die App zu bleibt |
| C | Aufteilen: erst Annahme, dann Planung | 5 + 3 | erster Teil allein ohne Nutzen, mahnt an erledigten Tagen |

Kein ADR kippt (ADR 0002 deckt die Zielart als Erweiterung des Bausteins Erinnerung).

### Entscheidungen (technisch)
1. **Sprung:** `ReminderRouting.plan` gibt für `.challenge(id)` immer Tab „Heute“ mit Rahmenkennung `id`; ob ein Rahmen erscheint, entscheidet die vorhandene Karte. Gespeicherte, längst beendete Pläne haben ohnehin keine Karte, eine Prüfung gegen die Ablage nützt nichts. **`ContentView.swift` bleibt unberührt** (keine Überschneidung mit #350).
2. **Planung:** je Plantag (ab heute bis letzter Tag, gewählter Wochentag, Auslösung nach `now`) eine Einmal-Anfrage; heute erledigt → heute keine; Plan unbekannt, beendet, vorbei oder Startdatum ungültig → keine. Kennung über `week` (1, 2, …) je Wochentag. Neues Merkmal an `PlannedReminderRequest` (Einmal-Anfrage mit Ende): `expandedRequests` verlängert und zählt sie nicht (sonst liefe die Leiter über das Planende und `repeating` würde falsch gezählt); `cappedRequests` kappt wie bisher die fernsten.
3. **Tagesstand:** `ReminderPlanContext` bekommt Pläne samt erfüllten Tagen; `liveContext` füllt sie synchron: Einträge des Challenge-Trackers (`challengeItemId`) plus `HabitSourceLoader.fulfilledDays` mit Minuten aus `diaryEntries`/`diarySeconds`. Bewertung über `ChallengeProgress.compute` (letzter Tag `.done`/`.madeUp`).
4. **Neuplanung nach Eintrag:** Der Motor hört zusätzlich auf `ModelContext.didSave` (Vorbild `ClaudeSyncTrigger.swift:29`), aber nur, wenn eine Erinnerung auf einen Stufenplan zeigt. Deckt Impuls, Frage und Tracker-Ziele ab, ohne Änderung an den Schreibern. `endChallenge` meldet `claudeStoreDidChange`, das plant schon neu.
5. **`targetItemId`** liefert die Plan-Kennung, damit der Abgleich nach Art (`cancelMatchingReminders`) sie auslässt.
6. **`lookbackHours`:** Pflicht wie bei `card` und wirkungslos. Keine Sonderregel in Prüfer, Schema, App und Abschrift; im Bauplan benennen.
7. **Liste:** vorhandener Satz „there is no entry for that day yet“ gilt auch für `challenge`, kein neuer Text, `Localizable.xcstrings` unberührt.
8. **Editor:** Rückblick-Angabe und -Satz ausblenden wie bei „ohne Ziel“ (PO-Entscheidung 21.12.2026, dieselbe Behandlung), eine Zeile in `SmartRemindersView.showsLookback`. Kein neuer Entwurf nötig. Umstellen im Editor löst das Ziel wie heute (`targetAfterEdit`).
9. **Abschrift:** `target {type: challenge, itemId}` ohne Nachschlagen in App und Dienst. So bleibt die Erinnerung für Claude sichtbar und rücknehmbar, wenn der Plan beendet ist, und keine Abschrift wird deshalb abgelehnt. `TranscriptBuilder` bleibt unberührt.
10. **Dienst, bekannte Pläne:** Kennungen der Art `challenge` aus Abschrift und Lieferungen; nicht, wenn die Abschrift den Plan als `withdrawn` oder mit `ended` führt. Pläne aus derselben Lieferung gelten.
11. **Fassung:** `usesV3` auch bei Ziel `challenge` (hat Vorrang vor `usesV2`).
12. **Bauplan-Text:** Nach dem letzten Plantag kommt nichts mehr; die Erinnerung belegt weiter einen der sechs Plätze, bis Claude sie zurücknimmt.

### App-Dateien (7)
`SmartReminder.swift`, `ReminderRoute.swift`, `ClaudeDelivery.swift`, `ClaudeApply.swift`, `ReminderTranscript.swift`, `SmartReminderEngine.swift`, `SmartRemindersView.swift`. Die ersten sechs sind zwingend (eine neue Zielart muss an jeder dieser Stellen bekannt sein, sonst übersetzt die App nicht oder die Lieferung wird abgelehnt).

### Risiken
- Höchstens 60 angemeldete Mitteilungen: ein langer Plan mit zwei Erinnerungen reicht rund 30 Tage ohne Öffnen der App; jedes Öffnen füllt nach.
- Minuten-Ziele: Planung liest das Tagebuch der App, die Karte liest Health. Eine Meditation von der Uhr steht nur in Health (`PhoneMindfulnessReceiver`), die Erinnerung käme dann trotzdem. Hingenommen, in der Spec nennen.
- `ModelContext.didSave` meldet im Thread des Speicherns; Planung liest nur (eigener Kontext), schreibt nicht, daher keine Schleife. Test dafür vorsehen.
- Umstellung `invalid/`-Beispiel und Paare: Wirkungstabelle und `felder.json` im selben Satz.

### Nebenbefund (nicht Teil der Runde)
Bei Karten-Erinnerungen zeigt der Editor weiter den unzutreffenden Rückblick-Satz.

### Reihenfolge
Lieferprobe rot → Vertrag und Prüfer → Dienst → App → Kettenprobe (`1,2,3` und Gegenprobe `1,2`) → Dienst ausrollen → App ausliefern.

### PO-Entscheidung 21.12.2026
Dateigrenze für diese Runde einmalig 7 App-Dateien (ca. 110 Zeilen, Zeilengrenze 250 bleibt). Verworfen: zwei Teile.
