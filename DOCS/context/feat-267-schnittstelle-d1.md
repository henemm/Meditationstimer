# #267 Durchgang 1: feste Schnittstelle (für Tests und Umsetzung)

Grundlage ist die Spec `DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md`; hier steht nur, was sie offen lässt.

## Grenzen (gelten für jeden Agenten)
- Nur D1. Nicht D2 (Auslöser) und nicht D3 (App: Stufenpläne, selbstfüllende Karten). Der Dienst wird in D1 vollständig, auch für Stufenpläne.
- `LeanHealthTimerUITests/Kettenprobe*.swift` und `Scripts/kettenprobe.sh` nicht ändern. Hennings Geräte tabu. Kein `uitest-claude-apply` in der Kettenprobe.
- Vor jedem `xcodebuild`/Simulator-Lauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen (belegt = warten, nie fremde löschen), danach `rmdir`. `Scripts/kettenprobe.sh` nimmt sie selbst, dort NICHT vorher nehmen.
- Kein Commit durch Agenten. Befehlsausgaben filtern.

## Vertrag `trackers[]`
- `card` = `{text, answer:{type, note?|goal?}, rhythm?:{unit:"week",times}, fulfilled?:{rule,value?}}`. `answer.note` nur bei `scale` (Wahrheitswert), `answer.goal` Pflicht bei `auto`. Wert bei Skala 1 bis 5.
- `progress` = `{days:[…], week?:{start,met,of}}`; bei `origin: claude` freiwillig, sonst verboten. `week` nur bei `card.rhythm`.
- Je Tag `date`, `fulfilled` plus genau die Werte der Art (Tabelle der Spec). Überzählige oder fehlende Pflichtwerte = Ablehnung. `level` muss ein Name aus `levels` sein. Zählwerte: ganze Zahl 0 bis 100000. `auto`: nur Tage mit `fulfilled: true`.
- Notiz 1 bis 300 Zeichen, gleiche Zeichenregel wie `challenges.progress.days[].note`.
- Tage: echtes Datum, aufsteigend, eindeutig, höchstens UTC-Tag von `generatedAt` + 1, frühestens UTC-Tag − 90, höchstens 90 Stück. Gleiches +1 bei `challenges`.
- Ablehnungspfade wie bisher, z. B. `/trackers/0/progress/days/2/date: …`, nie Inhalt.
- Impuls: freiwillig `kind: "question"`; dann ist `question` daneben verboten.
- `trackerId` ohne Eintrag in `trackers` ist gültig: Beispiel `goal-tracker-unknown.json` wandert nach `v2/valid` (`expected.accepted: true`).

## Rückblick (`historyDoc`)
- `trackers: [{id, name, text?, mode? | answer?, rhythm?, days, week?}]`, nur `origin: claude`, nach Reihenfolge der Abschrift; `answer` = Objekt `card.answer` unverändert, `days` unverändert, auf den Zeitraum gefiltert (einschließlich `from` und `to`). Ohne `trackers`: `[]`.
- `challenges[].completed`: wahr, wenn „heute“ nach dem letzten Tag (Dauer + Verlängerung) liegt, oder „heute“ der letzte Tag ist und er erledigt ist (`done`/`made_up`, bei Ziel-Stufe ohne Verlängerung: `met` = `of` = Stufentage der letzten Stufe; sonst erst am Folgetag).
- Notiz zu einer Frage: `{date, question, note}` statt `{date, impulse, note}`.
- „Heute“ = späterer von UTC-Tag von `generatedAt` und letztem gemeldetem Tag (Gewohnheiten und Stufenpläne); gilt für `day`, `completed` und das vorgegebene `to`.

## App-Schnittstelle (Swift)
- `TranscriptBuilder.build(sets:presets:claudeExercises:log:diary:streaks:trackers:calendar:now:)` mit `trackers: [Tracker]? = nil` (nil = Schlüssel `trackers` fehlt, so bleiben die alten Goldendateien gleich) und `calendar: Calendar = .current`.
- `HabitTranscript.items(_ trackers: [Tracker], now: Date, calendar: Calendar, window: Int) -> [[String: Any]]` (rein; `window` = Tage einschließlich heute, 0 = kein `days`-Eintrag, aber `progress.days: []`). Datei `Meditationstimer iOS/Models/HabitTranscript.swift`.
- `ClaudeSync` liest die Gewohnheiten selbst über das vorhandene `trackerGateway`; ohne Gateway fehlt `trackers`. Die Vorgabe seiner Uhr ist `AppClock.now`. Aufruf von `ClaudeSync(...)` bleibt unverändert.
- `TrackerManager.logEntry` nimmt ohne Angabe `AppClock.now`; `submitCard`/`submitInline` nutzen `AppClock.now`.
- Auswahl: nur `challengeItemId == nil` und `isActive`. Kennung: `claude.<…>` aus `claudeOrigin.itemId`, NoAlc-Standard = `builtin.noalc` (gleiche Erkennung wie beim Ziel-Tracker), sonst `own.<uuid klein>`.
- Höchstens 50: von Claude, dann NoAlc, dann Rest nach `displayOrder` (Ziel-Gewohnheiten von Stufenplänen kommen in D3 dazwischen). Ausgabe in genau dieser Reihenfolge.
- Selbstfüllende Karten (`answer.type == auto`) entfallen in D1 ganz.
- `fulfilled`: Karte mit Rhythmus = `WeekRhythm.isFulfilled` mit der Regel (fehlt sie: `entered`), Karte ohne Rhythmus = wahr; sonst `Tracker.successDays`-Regel. Karten: Kalendertag; übrige: `effectiveDayAssignment`. „Heute“ der Nicht-Karten ist der zugeordnete Tag von `now`.
- `week.met` = `WeekRhythm.progress(...).done`, `week.start` = erster Tag von `WeekRhythm.weekDays`.
- Unzulässiges Symbol (auch Stufen-Symbol) wird `⭐️`. Leerer Name nach Bereinigung, ungültige Claude-Kennung oder Stufenzahl außerhalb 2 bis 5 bei `levels`: dieser Eintrag entfällt. Name 40, Stufenname 20, Kartentext 300, Notiz 300 Zeichen; Zahlen geklemmt.
- Größe: `build` versucht Fenster 90, 30, 7, 0, bis die Daten unter 256 KiB (262144 Byte) liegen; Sitzungen bleiben vollständig.

## Beispielpaare `Contracts/transcript/rueckweg/<art>.json`
Arten: `scale note auto counter yesNo levels awareness avoidance impulse question goal` (Dateiname = Art). Form:
```
{ "art": "scale", "note": "…", "now": "2026-12-09T20:00:00+01:00", "timeZone": "Europe/Berlin",
  "delivery": { vollständige Lieferung wie in Contracts/deliveries/vertrag/*.json unter delivery },
  "answers": [ {"at": "2026-12-07T21:00:00+01:00", "value"?: 4, "note"?: "…"} ],
  "transcript": { "trackers"|"challenges": [ genau der erwartete Eintrag ] },
  "history": { "trackers"|"challenges": [ genau die erwartete Zeile ] } }
```
`deliveredAt` im erwarteten Eintrag = `createdAt` der Lieferung (Regel seit #51); dafür `"deliveredAt"` im Paar (ISO) angeben. Der Dienst-Test nimmt alle 11 Arten. Der App-Test nimmt in D1 alle außer der ausdrücklichen Liste `offenBisD3 = [auto, impulse, question, goal]`.
Die Liste der Arten leitet der Vollständigkeitstest aus `felder.json` und dem Liefer-Schema ab (Enums der Arten), nie aus einer Handliste.

## Goldendatei
`Contracts/transcript/app-generated/habits.json`: Abschrift der App aus einem festen Bestand (alle sieben D1-Arten von Claude, eine eigene mit Einträgen, NoAlc, Fremdsymbol, kurz nach Mitternacht deutscher Zeit). Von Hand geschrieben; App-Test vergleicht als JSON (nicht byteweise), `server/test/app-generated.test.ts` lässt sie durch `checkTranscript`.
