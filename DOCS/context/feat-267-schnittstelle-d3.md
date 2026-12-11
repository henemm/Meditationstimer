# #267 Durchgang 3: feste Schnittstelle (für Tests und Umsetzung)

Grundlage: Spec `DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md` (nur D3). Hier steht nur, was sie offen lässt. Was in `feat-267-schnittstelle-d1.md` steht, gilt weiter.

## Grenzen (für jeden Agenten)

- Nur D3. Nicht D4: selbstfüllende Karten, Anstoß nach Health und „Challenge beenden“, AC-20, AC-21.
- `LeanHealthTimerUITests/Kettenprobe*.swift` nicht ändern; in `Scripts/kettenprobe.sh` nur die feste Testzahl der Rückweg-Klasse. Hennings Geräte tabu. Kein `uitest-claude-apply` in der Kettenprobe.
- Vor jedem einzelnen `xcodebuild`- oder Simulatorlauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen (belegt = im Sekundentakt warten, fremde nie löschen), danach sofort `rmdir`. `Scripts/kettenprobe.sh` nimmt sie selbst, dort NICHT vorher nehmen.
- Kein Commit durch Agenten. Befehlsausgaben filtern. Keine Wiederholung bei Fehlern; es zählt nur „Executed N tests“ mit N >= 1.

## Vertrag `shortened` (Wurzel der Abschrift, nur Fassung 2, freiwillig)

`{ "trackersFrom"?: "JJJJ-MM-TT", "omitted"?: [ "trackerDays" | "trackers" | "challenges" ] }`, keine weiteren Felder, mindestens eines, `omitted` mindestens ein Eintrag und ohne Doppelte.

Abgelehnt wird (Pfad, nie Inhalt):

| Fall | Pfad |
|---|---|
| leeres Objekt, unbekanntes Feld, unbekannter oder doppelter Name, leere Liste | `/shortened…` |
| `trackersFrom` ohne Liste `trackers`, kein echtes Datum, oder nach dem UTC-Tag von `generatedAt` + 1 | `/shortened/trackersFrom` |
| `trackers` genannt und Liste `trackers`, `trackerDays` oder `trackersFrom` daneben | `/shortened…` |
| `trackerDays` genannt ohne Liste `trackers`, neben `trackersFrom`, oder mit einer Gewohnheit, die Tage trägt | `/shortened…` |
| `challenges` genannt und Liste `challenges` daneben | `/shortened…` |

Ein Tag vor `trackersFrom` ist erlaubt (Gewohnheiten mit eigenem Tagesbeginn).

Beispiele unter `Contracts/transcript/v2/valid|invalid`, Dateinamen `shortened-….json`, Form wie die vorhandenen.

## Rückblick (`historyDoc`)

- `shortened` unverändert aus der Abschrift; fehlt es dort, fehlt der Schlüssel.
- Gewohnheit ohne `progress`: Schlüssel `days` fehlt in der Zeile. Mit `progress.days: []` steht `days: []`.
- Die Beschreibung des Werkzeugs `history` nennt `shortened`, `trackersFrom`, `omitted` und sagt sinngemäß: Tage davor und genannte Listen sind unbekannt, nicht unerledigt; fehlt `days`, ist der Stand unbekannt.

## App-Schnittstelle (Swift)

`Meditationstimer iOS/Services/HabitSourceLoader.swift` (neu):

```swift
struct HabitSourceLoader {
    typealias Minutes = [Date: ChallengeSource.DayMinutes]          // Schlüssel = Tagesbeginn
    typealias Fetch = (_ from: Date, _ to: Date) async throws -> Minutes   // [from, to)
    struct StageSum: Equatable { let stage: Int; let met: Int; let of: Int }

    init()                    // echte Abfrage (HealthKitManager.fetchDailyMinutesFiltered, ChallengeSource.wholeMinutes)
    init(fetch: @escaping Fetch)

    /// Starttag des frühesten schon begonnenen Plans mit Minuten-Ziel (meditation/workout); nil = keine Abfrage nötig.
    static func firstMinuteDay(_ plans: [ClaudeStoredChallenge], today: Date, calendar: Calendar) -> Date?
    /// Minuten von `from` bis einschließlich heute (to = Beginn des Folgetags). nil = nicht lesbar, leer = nichts getan.
    func minutes(from: Date, today: Date, calendar: Calendar) async -> Minutes?
    /// Ziel-Gewohnheit zur Kennung (builtin.noalc, own.<uuid>, claude.<id>).
    static func goalTracker(_ id: String, in trackers: [Tracker]) -> Tracker?
    /// Für den Reiter: alle erfüllten Ziel-Tage des Plans; nicht Lesbares und gelöschte Ziele = offen.
    static func fulfilledDays(_ plan: ClaudeStoredChallenge, minutes: Minutes?, trackers: [Tracker], today: Date, calendar: Calendar) -> Set<Date>
    /// Für den Rückweg: je begonnener Ziel-Stufe `met`/`of`, nach `stage` (0-basiert) aufsteigend. Kein Eintrag: nicht begonnen, Minuten nil bei
    /// Minuten-Ziel, Ziel-Gewohnheit gelöscht. `met` = Tage aus `fulfilledDays` in dieser Stufe, `of` = vergangene Tage der Stufe einschließlich heute.
    static func stageSums(_ plan: ClaudeStoredChallenge, minutes: Minutes?, trackers: [Tracker], today: Date, calendar: Calendar) -> [StageSum]
}
```

`HabitTranscript`:

```swift
static func items(_ trackers: [Tracker], plans: [ClaudeStoredChallenge] = [], now: Date, calendar: Calendar, window: Int) -> [[String: Any]]
static func challenges(_ plans: [ClaudeStoredChallenge], trackers: [Tracker], minutes: HabitSourceLoader.Minutes?, now: Date, calendar: Calendar) -> [[String: Any]]
/// Pläne, die gemeldet werden (letzter Tag höchstens 90 Tage her, höchstens 20 mit dem spätesten Starttag); auch der Bedarf an Minuten richtet sich danach.
static func reportable(_ plans: [ClaudeStoredChallenge], now: Date, calendar: Calendar) -> [ClaudeStoredChallenge]
```

- `plans` in `items` dient nur der Auswahl über 50: von Claude, dann Ziel-Gewohnheiten dieser Pläne, dann NoAlc, dann der Rest.
- Eintrag eines Plans: `id, title, symbol, description?, startDate, stages, origin: "claude", revision, state: "active", packageId?, packageName?, deliveredAt, progress {days, goals?, extendedBy: 0}`, ohne `why` (wie die Paare `impulse`, `question`, `goal`). Reihenfolge: Starttag aufsteigend, dann Kennung; jede Kennung einmal.
- Impuls: `text`, `moment`, `question?`; `kind` steht nur bei `question`, dann entfällt ein Feld `question`. Ziel: `type`, `minutes?`, `trackerId?`, nie `trackerName`.
- `goals` fehlt, wenn es keinen Eintrag gibt. Noch nicht begonnener Plan: `days: []`.
- Antworten und Notizen aus dem versteckten Tracker mit `challengeItemId`; bei mehreren Einträgen am Tag zählt der späteste.
- Ungültig (nur dieser Plan entfällt): Summe aus `stageDays` (oder `days` bei einer Stufe) ungleich `impulses.count`, gemischte Stufe, uneinheitliches oder fehlendes Ziel, leerer Text, leerer Titel, ungültige Kennung oder ungültiges Startdatum, mehr als 6 Stufen. Symbol unzulässig → `⭐️`; zu lange Texte werden gekürzt; leere Nebentexte entfallen.

`TranscriptBuilder.build(sets:presets:claudeExercises:log:diary:streaks:trackers:challenges:minutes:withoutHabits:calendar:now:)`:

- neu `challenges: [ClaudeStoredChallenge]? = nil`, `minutes: HabitSourceLoader.Minutes? = nil`, `withoutHabits: Bool = false`.
- Schlüssel `challenges` steht nur da, wenn mindestens ein Plan gemeldet wird (alte Goldendateien bleiben gleich). Ist `trackers` nil, werden auch keine Pläne gemeldet (ohne Zugang zu den Antworten wären alle Tage fälschlich ausgelassen).
- Verkleinern: mit Plänen 90, 30, 7, 0; ohne Pläne 90, 30, 7, 0; ohne beides.
- `shortened`: Fenster 30 oder 7 → `trackersFrom` = heute − (Fenster − 1) nach Kalendertag; Fenster 0 → `omitted` mit `trackerDays`; weggelassene Pläne → `challenges`; weggelassene Gewohnheiten → `trackers`. Genannt wird nur, was es gab (leere Liste = nichts fehlt). Reihenfolge in `omitted`: `trackerDays`, `trackers`, `challenges`. Sonst fehlt der Schlüssel.
- `withoutHabits: true` = Nachsenden nach 400: dieselbe Abschrift ohne `trackers` und `challenges`, mit Vermerk nach derselben Regel.

`ClaudeSync.init(account:client:defaults:device:clock:trackerGateway:habitSource:)`, neu `habitSource: HabitSourceLoader = HabitSourceLoader()`:

- Ablauf: Lieferungen → Pläne lesen (`ClaudeStore.loadChallenges(from: defaults)`), Bedarf bestimmen → Minuten laden → Pläne und Gewohnheiten neu holen, Zeitpunkt nehmen, ohne weitere Pause bauen. Was während des Ladens geändert wurde, steht also schon in dieser Abschrift.
- Ohne Minuten-Ziel keine Abfrage. Lesefehler bricht den Durchlauf nicht ab.
- Bei 400 genau einmal `withoutHabits`, nur wenn sich die Abschrift dadurch ändert.

`TrackerTab` nutzt `HabitSourceLoader` für `reloadSources`, `reloadWeekSources` und `goalTracker`; sichtbares Verhalten unverändert.

## Tests

- `HabitTranscriptTests`: `offenBisD3` wird zu „offen bis D4“ und enthält nur noch `auto`.
- Goldendateien `Contracts/transcript/app-generated/habits-stufenplaene.json` und `habits-gekuerzt.json` (klein gehalten: Nachsenden mit `withoutHabits`), geprüft vom App-Test (Vergleich als JSON) und von `server/test/app-generated.test.ts`.
- Kettenprobe: neue Testmethoden in `RueckwegGewohnheitenUITests`, dazu die feste Testzahl in `Scripts/kettenprobe.sh`.
