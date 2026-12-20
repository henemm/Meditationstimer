# Kontext: #342 Erinnerung ohne Kopplung und mit Stufenplan als Ziel

Workflow `feat-342-erinnerung-stufenplan`, Teil von Epic #326 (vor dem Einreichen #329).

## Ziel vor Ticket (PO-Regel 05.12.2026)

- **Bereich:** Gewohnheiten (Stufenplan = Challenge) und der gemeinsame Baustein Erinnerung.
- **Baustein:** Erinnerung (`reminder_create`, Schritt S10 #178) mit ihrem Ziel (`target`).
- **Was die App schon kann:** Eigene Erinnerungen ohne Ziel (`SmartReminder.target == nil`) planen und zeigen; Stufenpläne unter „Heute“ mit Tagesstand (`ChallengeTodayState.items`, `isDone`).
- **Echter Unterschied:** Claude kann keine Erinnerung ohne Ziel liefern, und ein Stufenplan ist kein Ziel. Das ist eine neue Fähigkeit des Bausteins (zwei Zielarten), kein Einzelfall.

## Betroffene Stellen

### Vertrag und Prüfer (gemeinsam für App-Tests und Dienst)
- `Contracts/validator/src/reminder.ts:9` `TARGET_TYPES`; `:70-89` `checkTarget` (fehlendes `target` = Fehler); `:14` `TargetIds` (programs, breaths, cards; keine challenges); `:63` `itemIdKnown`.
- `Contracts/validator/src/index.ts:381` Prüfkontext `knownCards` usw.; neu nötig: `knownChallenges`.
- `Contracts/validator/src/messages.ts:106-111` Meldungen zu unbekannten Zielen.
- Schemata `Contracts/schema/delivery-v1.schema.json` (~:784, :834), `Contracts/transcript/transcript-v2.schema.json` (~:1226, :1272).
- Beispiele `Contracts/deliveries/valid/reminder-*.json`, `invalid/reminder-target-type-missing.json` (wird mit der Änderung gültig → umbenennen/verschieben), Challenge-Beispiele `valid/challenge-*.json`.
- `DOCS/vertrag/lieferformat.md:192-212` Abschnitt „Erinnerung“; `DOCS/vertrag/wirkungstabelle.md:156-177` (Zeile target: „ohne target lehnt der Dienst ab“); `DOCS/vertrag/felder.json`.

### Dienst (`server/`)
- `server/src/mcp.ts:97-103` `REMINDER_FIELDS` (target als Pflicht beschrieben), `:181-183` Werkzeug, `:29-31` Grundtext.
- `server/src/forms.ts:81-87` Bauplan-Notiz Erinnerung.
- `server/src/write-tools.ts:90-99,155` Prüfkontext aus Abschrift und Lieferungen; Challenges kennt der Dienst als Lieferart `challenge` und in der Abschrift (`server/src/transcripts.ts:42`).
- Tests: `server/test/mcp-reminder.test.ts`, `reminder-s10.test.ts`, `mcp-challenge.test.ts`.

### App (`Meditationstimer iOS/`)
- `Models/ClaudeDelivery.swift:57-62` `ClaudeReminder.Target`; `:358-377` `target` Pflicht, `readReminderTarget` ohne challenge.
- `Models/SmartReminder.swift:39-55` `ReminderTarget` (kein `.challenge`); `target: ReminderTarget?` (nil schon erlaubt).
- `SmartReminderEngine.swift:694` `isDoneToday` (Karte: Eintrag am Tag; sonst Tagebuch im Rückblick); `:581` `ReminderPlanContext` (`cardEntries`, `knownItemIds`); `:717` `cardEntries()`; `plannedRequests` ~:620 überspringt unbekannte Ziele.
- `Models/ReminderRoute.swift:14-72` Tipp → Ziel (card → Reiter Tracker mit Hervorhebung `card-<id>`).
- Stufenplan-Stand: `Tracker/ChallengeTodayCard.swift:39-70` (`isDone` = letzter Tag `.done`/`.madeUp`), `Services/ChallengeProgress.swift`, `Models/ClaudeStore.swift:142` `loadChallenges`; Anzeige `Tabs/TrackerTab.swift:33-49,127-184`.

### Tests (Bestand)
- Unit: `ClaudeDeliveryDecodingTests`, `ReminderRouteTests`, `ReminderCenterTests`, `ReminderDoneTests`, `ClaudeReminderApplyTests`, `ReminderWirkungRunde7Tests`.
- UI: `ReminderTapUITests` (u. a. `testKartenZielKaltstart`, `testOhneZielBleibtAlles`), `ReminderLieferungUITests`, Kettenprobe-Klassen.

## Ähnliche Lösung
Zielart `card` (#178): Prüfer kennt `knownCards`, App routet auf „Heute“ mit Hervorhebung und lässt die Erinnerung entfallen, wenn am Tag ein Eintrag existiert. `challenge` folgt genau diesem Muster.

## Risiken
- Sichtbar für Nutzer und Schnittstelle ändert sich → Vertrag, Dienst und App müssen gleichzeitig ausgeliefert werden (Dienst darf `challenge`/ohne Ziel erst annehmen, wenn die App es kann; sonst kann die alte App die Lieferung nicht lesen). Fassungsregel `lieferformat.md:7,150` prüfen (ggf. neue Fassung melden, `UITEST_SERVICE_FORMATS`).
- Ohne Ziel: `lookbackHours` ist heute Pflicht; ohne Ziel bedeutungslos → optional machen.
- Teil c) des Tickets (Tagesimpuls im Mitteilungstext) ist optional und vergrößert den Umfang.

## Analysis

### Verständnis in zwei Sätzen
Claude kann heute keine Erinnerung ohne Kopplung liefern, und ein Stufenplan ist kein zulässiges Ziel; die App kann ungekoppelte Erinnerungen und Stufenpläne mit Tagesstand schon. Neu ist also eine Fähigkeit des Bausteins Erinnerung (zwei weitere Zielformen), durchgängig über Vertrag, Prüfer, Dienst und App.

### Befunde (belegt)
- **Alte App lehnt die ganze Lieferung ab**, wenn `target` fehlt (`ClaudeDelivery.swift:358`) oder die Zielart unbekannt ist (`:378`). Unbekannte Ziel-Kennung lehnt nur die einzelne Erinnerung ab (`ClaudeApply.swift:316`).
- **Fassungssperre vorhanden:** App meldet `X-Delivery-Formats: 1,2` (`ServiceClient.swift:34`, `ClaudeWiring.swift:66`); `server/src/app-routes.ts:128-133` kennt nur 1 und 2; `claimDelivery` (`deliveries.ts:33-50`) liefert nur passende Fassungen. `usesV2` (`write-tools.ts:134-144`) würde `{type:"challenge", itemId}` heute als `/2` schreiben → die TestFlight-App holte sie ab und lehnte die ganze Lieferung ab. Daher **Fassung 3**.
- **Abschrift (App → Dienst):** `transcript-v2.schema.json:1106-1115,1217-1230` kennt weder „ohne Ziel“ noch `challenge`; `ReminderTranscript.swift:30-59` verwirft bzw. meldet eine ungekoppelte Erinnerung falsch (fällt auf `activityType` zurück). `server/src/transcripts.ts:41,71-82` muss die neuen Formen vor der App annehmen.
- Ungültiges Beispiel `invalid/reminder-target-type-unknown.json` nutzt ausgerechnet `"challenge"` als unbekannte Art → auf eine andere Art umstellen; `invalid/reminder-target-type-missing.json` prüfen (bleibt ungültig: `target` ohne `type`).
- Erschöpfende `switch` über `ReminderTarget`: `SmartReminder.swift:47-54`, `ReminderRoute.swift:47-61`, `ReminderTranscript.swift:43-51`, `ClaudeApply.swift:326-330`.
- Tagesstand Stufenplan: `ChallengeProgress.compute` (`Services/ChallengeProgress.swift:51-73`) ist rein; `ChallengeTodayCard.swift:44-67` rechnet `isDone` = letzter Tag `.done`/`.madeUp`. `ReminderPlanContext` (`SmartReminderEngine.swift:~590`) kennt keine Stufenpläne; `isDoneToday` (`:692-705`) hat das Karten-Muster.

### Varianten

| Variante | Inhalt | App-Zeilen | App-Dateien | Risiko |
|---|---|---|---|---|
| **V1 (gewählt)** | Fassung 3: Dienst schreibt `/3`, wenn `target` fehlt oder `challenge` ist; App meldet `1,2,3` | a ≈ 90, b ≈ 140 | a 4, b 5 | gering, alte App bekommt es nie (bleibt „wartet“ mit Hinweis) |
| V2 | bei `/2` bleiben | a ≈ 70, b ≈ 120 | 3 / 5 | TestFlight-App lehnt ganze Lieferung ab |
| V3 | nur Dienst: ohne Ziel auf vorhandenes Ziel abbilden | 0 | 0 | fachlich falsch (genau das Problem des Tickets), Stufenplan ungelöst |

Zuschnitt: eine Runde (a)+(b) ≈ 230 Zeilen in 8 App-Dateien → über der Grenze (4–5 Dateien). **Zwei Runden** im selben Workflow-Strang, je eigene Runde (Regel „Runde je Schnitt“):
- **Runde 1 (a): Erinnerung ohne Ziel** — Vertrag/Prüfer (`target` und `lookbackHours` optional, Fassung 3), Dienst (`/3`, Annahme `"3"` im Kopf, Hinweis bei wartender `/3`, Werkzeugtext, Bauplan, Abschrift `none`), App (`ClaudeDelivery`, `ClaudeApply`, Fassungskopf, `ReminderTranscript`). Für sich auslieferbar.
- **Runde 2 (b): Stufenplan als Ziel** — Vertrag/Prüfer (`challenge`, `knownChallenges`), Dienst (Prüfkontext aus Abschrift und Lieferungen, Abschrift `challenge`), App (`SmartReminder`, `ClaudeDelivery`, `ReminderRoute`, `SmartReminderEngine`, `ClaudeApply`; gemeinsame Hilfsfunktion „Stufenplan heute erledigt“ für Karte und Planung).
- **(c) Tagesimpuls im Mitteilungstext: nicht gebaut.** Mitteilungen werden für bis zu einer Woche vorab geplant; der Text würde beim Planen eingefroren und passte an späteren Tagen nicht. Claude schreibt den Text der Erinnerung ohnehin selbst. Im Ticket als optional markiert; Entscheidung des Tech Leads, im Abschluss dem PO genannt.

### Fachliche Festlegungen für die Spec
- **Ohne Ziel:** verhält sich wie eine eigene ungekoppelte Erinnerung der App: kein Rückblick, Antippen öffnet die App ohne Sprungziel, entfällt nie von selbst. `lookbackHours` wird ohne Ziel ignoriert bzw. nicht verlangt; Standardwert setzt die App, nicht Claude.
- **Stufenplan als Ziel:** `itemId` muss ein Stufenplan aus derselben Lieferung oder der Abschrift sein (sonst `TARGET_UNKNOWN`). Antippen öffnet „Heute“ im Tracker mit Hervorhebung des Stufenplans. Entfällt heute, wenn der heutige Tag erledigt ist: Impuls-Stufe = Eintrag (Antwort/Notiz) für heute; Ziel-Stufe = Tagesziel erreicht; nachgeholt zählt wie erledigt. Künftige Tage gelten nie als erledigt; Neuplanung bei Start, Vordergrund und nach jedem Eintrag. Stufenplan beendet, noch nicht gestartet oder gelöscht → Erinnerung wird nicht geplant (wie gelöschtes Ziel heute).
- `lookbackHours` bei `challenge` ebenfalls bedeutungslos (Erledigt kommt aus dem Stufenplan).
- Bestandsziele und deren Fassung (`/1`, `/2`) bleiben unverändert.

### Lieferprobe zuerst (je Runde)
1. Erster roter Test: Lieferung von Claude mit neuem Inhalt (`Contracts/deliveries/vertrag/` bzw. `valid/`, Fassung 3) per `uitest-claude-apply` → erscheint in der Erinnerungsliste (Runde 1: ungekoppelt; Runde 2: Antippen öffnet Stufenplan, entfällt nach Eintrag).
2. Kettenprobe Werkzeug → lokaler Dienst → App mit `UITEST_SERVICE_FORMATS=1,2,3`; Gegenprobe mit `1,2`: Lieferung bleibt wartend.
3. Auslieferung des Dienstes im Betrieb mit Beleg (`delivery_status`/Werkzeugtext), Dienst vor App (Abschrift-Annahme).

### Risiko
Mittel: Schnittstelle, Dienst und App ändern sich gemeinsam; durch Fassung 3 kann keine alte App eine neue Lieferung falsch lesen. Kein Gerätetest an Hennings Geräten; alles im Simulator und lokal.

### Alternative und kippende Entscheidung
Alternative V2 (bei Fassung 2 bleiben) wäre nur vertretbar, wenn es keine installierte ältere App gäbe; die Regel „Nur Ergänzen“ in `lieferformat.md:7` und die Fassungsregel aus #178 sprechen dagegen. Kippen würde das, wenn der PO die TestFlight-Fassung vor dem Einreichen ohnehin ersetzt und auf Rückwärtssicherheit verzichtet.
