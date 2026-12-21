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
