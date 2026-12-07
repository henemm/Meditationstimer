## TDD RED abgeschlossen (2026-12-06), Hinweise für die Umsetzung

Belege unter `DOCS/artifacts/feat-177-karte-woche/`: `test-red-ui-output.txt` (Lieferprobe `testKraftDreimalDieWocheZeigtNullVonDrei` rot: Karte fehlt), `test-red-unit.txt` (22 Übersetzungsfehler, nur fehlende S9-Teile), `test-red-pruefer.txt` (42 von 918 rot), `test-red-dienst.txt` (29 von 61 rot).

**Was die Tests voraussetzen (über die Spec hinaus):**
- `cardItems` heißt im Code `ChallengeTodayState.cardItems(trackers:today:calendar:)`; Name bleibt.
- `WeekRhythm.Mark` ist `Equatable`; Tage in `fulfilledDays`, `minutes`, `trackerSuccessDays` sind `startOfDay` des übergebenen Kalenders; `sourceDays` liefert nur Tage der laufenden Woche.
- `ClaudeCard.rhythm.times`, `ClaudeCard.Answer.goal` (`ClaudeChallenge.Impulse.Goal`, `source`, `minutes`), `Answer.Kind.auto`, `ChallengeTodayItem.week`; Karte ohne Rhythmus: `week == nil`.
- Leser wirft für alle zehn `invalid/`-Dateien `ClaudeDeliveryError` mit `APP_CANNOT_READ`.
- Prüfer: Codes und Pfade genau wie in den `invalid/`-Dateien (`OUT_OF_RANGE` `/items/0/rhythm/times`, `VALUE_NOT_ALLOWED` `/items/0/rhythm/unit`, `FIELD_UNKNOWN` `/items/0/rhythm` ohne `answer`, `FIELD_MISSING` `/items/0/rhythm` bzw. `/items/0/answer/goal` bei `auto`, `FIELD_UNKNOWN` `/items/0/fulfilled` bei `auto`, `VALUE_NOT_ALLOWED` `/items/0/answer/goal/type`, `OUT_OF_RANGE` `/items/0/answer/goal/minutes`, `VALUE_NOT_ALLOWED` `/items/0/fulfilled/rule`). Dienst-Texte in Punktschreibweise (`rhythm.times`) mit dem Wort „Ausweg“; Ausweg bei `auto` ohne `rhythm` nennt `rhythm`; Meldung zu `check`/`count`/`levels` nennt `scale`, `note`, `auto`.
- `schemaRejects` ist `true` bei den Einzelfeld-Fällen (times-0, times-8, unit-day, goal-type-unknown, goal-minutes-0), `false` bei den Zusammenhangsregeln.
- `variants[].change.path` in Punktschreibweise; `testStufenplanNurAnAppsMitFassung2` nutzt `challenge-dehnen-einfuehren.json` (die in der Spec genannte `challenge-stages-plan.json` ist kein Stufenplan).
- UI: `ChainDelivery` vergibt je Aufruf eine frische `deliveryId`; `update.delivery` (Revision 2) wird in einem Fall in leeren Speicher gespielt und muss als Neuanlage angenommen werden; Punkte exakt `x`/`o`/`-` nach `Calendar.current.firstWeekday`.

**Zu prüfen, sobald der Dienst die Lieferungen annimmt:** Fassung der Rücknahme (`withdraw.delivery` steht als `/1`, geraten); `delivery` der Paare gegen die echte Dienst-Ausgabe (Ketten-Tests); Feldnamen der neuen `input` in `felder.json`.

**Werkzeug:** Der UI-Lauf übersetzt auch die Unit-Tests; solange diese nicht übersetzen, läuft kein UI-Test. Dienst-Tests brauchen `npm ci` in `Contracts/validator` und `server` und ein lokales Postgres.

