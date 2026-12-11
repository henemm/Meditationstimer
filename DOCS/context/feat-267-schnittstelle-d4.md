# #267 Durchgang 4: feste Schnittstelle (für Tests und Umsetzung)

Grundlage: Spec `DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md` (nur D4). Hier steht nur, was sie offen lässt. `feat-267-schnittstelle-d1.md` und `-d3.md` gelten weiter.

## Grenzen (für jeden Agenten)

- Nur D4. Nicht D5: beendete Stufenpläne (`ended`, AC-23), Anstoß nach „Challenge beenden“, `PhoneMindfulnessReceiver`.
- App-Code nur: `Meditationstimer iOS/Models/HabitTranscript.swift`, `Meditationstimer iOS/Models/TranscriptBuilder.swift`, `Meditationstimer iOS/Claude/ClaudeSync.swift`, `Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift`, `Services/HealthKitManager.swift`. `TrackerTab` und `HabitSourceLoader` bleiben unverändert.
- `LeanHealthTimerUITests/Kettenprobe*.swift` nicht ändern; in `Scripts/kettenprobe.sh` nur die feste Testzahl der Rückweg-Klasse (8 → 10). Hennings Geräte tabu. Kein `uitest-claude-apply` in der Kettenprobe.
- Vor jedem einzelnen `xcodebuild`- oder Simulatorlauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen (belegt = im Sekundentakt warten, fremde nie löschen), danach sofort `rmdir`. `Scripts/kettenprobe.sh` nimmt sie selbst, dort NICHT vorher nehmen.
- Kein Commit durch Agenten. Befehlsausgaben filtern. Keine Wiederholung bei Fehlern; es zählt nur „Executed N tests“ mit N >= 1.

## Dienst (`server/src/history.ts`, `server/src/mcp.ts`)

Zeile eines Stufenplans bekommt `goalsMissing: [{ "stage": <0-basiert>, "reason": "notStarted" | "unknown" }]`, aufsteigend nach `stage`, nur wenn eine Ziel-Stufe keinen Eintrag in `goals` hat; sonst fehlt der Schlüssel. `notStarted`: erster Tag der Stufe (Start plus Tage der Stufen davor) liegt nach dem „heute“, mit dem auch `day` und `completed` rechnen. `goals` bleibt, wie es ist.

Beschreibung von `history` (wörtlich anhängen, hinter dem Satz zu `challenges`): „Ziel-Stufen stehen in `goals`: `stage` zählt ab 0, `of` sind die vergangenen Tage der Stufe mit heute, `met` die geschafften. Fehlt dort eine Stufe, nennt `goalsMissing` den Grund: `notStarted` heißt noch nicht begonnen, `unknown` heißt unbekannt (Health nicht lesbar oder Ziel gelöscht), nie nicht geschafft.“

Keine Änderung an Vertrag, Prüfung und Datenbank.

## App-Schnittstelle (Swift)

```swift
// HabitTranscript
static func items(_ trackers: [Tracker], plans: [ClaudeStoredChallenge] = [], minutes: HabitSourceLoader.Minutes? = nil,
                  now: Date, calendar: Calendar, window: Int) -> [[String: Any]]
/// Frühester Tag, ab dem selbstfüllende Karten Minuten brauchen; nil = keine Karte mit Minuten-Ziel. Beginn der Woche ihres ersten gezeigten Tages
/// (Ankunft, höchstens 90 Tage zurück). Nur aktive Karten von Claude mit Ziel meditation oder workout.
static func firstMinuteDay(_ trackers: [Tracker], now: Date, calendar: Calendar) -> Date?

// Services/HealthKitManager.swift
extension Notification.Name { static let healthSessionSaved = Notification.Name("HealthKitManager.sessionSaved") }
// gesendet genau einmal nach jedem erfolgreichen Schreiben in logMindfulness und logWorkout, nie bei Fehler

// Einziger Weg der Meldung: führt write aus und meldet danach genau einmal; wirft write, keine Meldung. logMindfulness und logWorkout nutzen ihn.
extension HealthKitManager { static func announcing<T>(_ write: () async throws -> T) async rethrows -> T }

// ClaudeSyncTrigger beobachtet .healthSessionSaved wie SessionDiary.didChange (auch von fremden Threads)
```

- `TranscriptBuilder.build` behält seine Signatur; `minutes` gilt nun auch für die Karten.
- `ClaudeSync.loadMinutes`: frühester Tag aus Stufenplänen und Karten, eine Abfrage; keine ohne Minuten-Ziel; auch ohne gespeicherten Stufenplan. Kein `Tracker` über das `await` halten.
- `auto`-Baustein: `card = {answer: {type: "auto", goal: {type, minutes | trackerId}}, rhythm}`, kein `text`, kein `fulfilled`; `progress` wie in `Contracts/transcript/rueckweg/auto.json`.
- Erster gezeigter Tag: Ankunft (früher aus `deliveredAt` und `createdAt`), höchstens heute minus 89. `met` ist auf `of` gedeckelt. Stillgelegte Ziel-Gewohnheit: wie der Reiter sie wertet.
- Tag erfüllt genau dann, wenn `WeekRhythm.sourceDays(goal:…, today: tag, …)` ihn enthält.

## Tests

- `HabitTranscriptTests`: `offenBisD4` entfällt (alle elf Arten); der alte Test „auto entfällt in D1“ (Zeile 742) wird durch die neue Erwartung ersetzt. Im Paar `auto.json` werden `answers` mit `kind: meditation` zu Minuten des Tages.
- Goldendateien unter `Contracts/transcript/app-generated/`: `habits-gekuerzt-ab-tag.json` (mit `trackersFrom`) und `habits-gekuerzt-ohne-tage.json` (`omitted: ["trackerDays"]`), von `TranscriptBuilder.build` erzeugt (Byte-Vergleich im App-Test, wie die vorhandenen), nur erfundene Inhalte. Am Dienst zusätzlich über die echte Route senden und im Rückblick den Vermerk lesen.
- Kettenprobe, zwei neue Tests in `RueckwegGewohnheitenUITests`:
  1. `testSelbstfuellendeKarteStehtOhneNeustartImRueckblick`: echte Uhr. Karte über `tracker_create` mit Ziel Meditation 1 Minute, dreimal pro Woche, dazu über `breath_create` eine Stille von 120 s. Vorher ein Start mit `uitest-seed-session`, `UITEST_SEED_RESET=1` und ohne Minuten (erlaubt Health und löscht die Einheiten der Woche), dann Neustart ohne dieses Argument; „leer“ (0 von 3, keine Tage) zählt erst an einer Abschrift, die jünger ist als dieser Neustart. Einheit rund 70 s, dann beenden; App bleibt offen; binnen 30 s heutiger Tag und 1 von 3. Gegenprobe. `logMeditationAsYogaWorkout` aus.
  2. `testAbschlussMitZielStufeAmEndeUndOhneErledigung`: feste Uhr je Tag, gleicher Speicher (Muster `testStufenplanBisZumLetztenTag…`). Plan A: Tag 1 Impuls, Tag 2 Ziel auf einen Zähler: am Tag 2 vor dem Ziel `completed` falsch, danach wahr; am Tag 1 `goalsMissing` `notStarted` für Stufe 1. Plan B: zwei Impuls-Tage, nichts erledigt: am Tag 2 falsch, am Tag 3 wahr mit `done` 0. Gegenprobe.
