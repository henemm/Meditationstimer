# Kontext: feat-61-2-erinnerung-antippen (#61, Runde 61-2, Teil von Epic #44)

## Request Summary
Antippen einer smarten Erinnerung (insbesondere einer von Claude gelieferten) öffnet ihr Ziel:
Programm (`workout` mit `programId`), Atemübung (`breath`), Meditation (`meditation`), NoAlc (`noalc`).
PO-Entscheid 2026-11-29: Antippen **stellt bereit**, kein Sofortstart; gestartet wird erst auf Hennings Tipp auf Start.
Grundlage: Runde 61-1 (gemergt, cb4943a) legt `userInfo["target"]` in jede Mitteilung mit Ziel.

## Vorarbeit (Runde 61-1)
- `ReminderTarget` (`Meditationstimer iOS/Models/SmartReminder.swift:38-54`): `.meditation`, `.workout(programId: String?)`,
  `.breath(breathId: String)`, `.noalc`; `userInfo` = `["type": "workout", "id": …]` (ohne `id`, wenn `programId` nil).
  Kennung = Claude-`itemId` oder `own.<uuid-klein>`, nicht die interne UUID.
- `SmartReminderEngine.notificationUserInfo(for:)` (`SmartReminderEngine.swift:160-165`): `trackerID` (falls vorhanden) + `target`.
- Spec 61-1: `docs/specs/features/feature-61-erinnerung-annehmen.md` (Abgrenzung 61-2 Zeile 37, 42; Risiko „Ziel per Rücknahme entfallen“ Zeile 180).

## Related Files
| Datei | Rolle | Stelle |
|---|---|---|
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | `AppDelegate` setzt Delegate in `didFinishLaunching` (:158, kaltstartfest laut Apple); `didReceive` (:201-222) kennt nur `trackerID` und NoAlc-Aktionen, liest `target` nicht; DEBUG-Startargumente (:59-77, `uitest-claude-apply` :111-135) | MODIFY |
| `Meditationstimer iOS/ContentView.swift` | `enum AppTab { meditation, workout, tracker, erfolge }` (:36-38), `@State selectedTab` (:58), TabView (:63-64); Muster Tabwechsel per Meldung `.startWorkoutSession` u. a. (:133-147), `onOpenURL` (:129) | MODIFY |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift` | `sets` per `loadSets()` in `onAppear` (:171-177, :410-419); `showingInfo: WorkoutSet?` → `PresetInfoSheet` (:169-171); Start über `startProgram` (:380-391) → `runningSet` startet sofort | MODIFY |
| `Meditationstimer iOS/Tabs/MeditationTab.swift` | `presets` per `loadPresets()` in `onAppear` (:196-198, :476-485); `showingInfo` → `AtemView.PresetInfoSheet` (:193-195); `runningPreset` startet sofort (:260-261) | MODIFY |
| `Meditationstimer iOS/Models/SessionDiary.swift:76-78` | `programId(claudeItemId:uuid:)` = Claude-`itemId` oder `own.<uuid-klein>`; gleiche Abbildung für Programme (WorkoutProgramsView.swift:743) und Atemübungen (AtemView.swift:743) | lesen, wiederverwenden |
| `Meditationstimer iOS/Models/ClaudeStore.swift:63-77` | `loadSets(from:)` / `loadPresets(from:)` statisch, ohne View nutzbar | lesen |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1286-1360, 1385` | `WorkoutSetRow` (ids `workout.programRow.<name>.start/.info/.edit/.claudeBadge`), `PresetInfoSheet` (Name, Aufbau, Dauer; **kein** Start-Knopf) | lesen |
| `Meditationstimer iOS/Tabs/AtemView.swift:172-226, 269` | `AtemView.Row` (Info-id `atem.row.<name>.info`), `PresetInfoSheet` | lesen |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | NoAlc ist eine `TrackerRow` (`healthKitType == …NumberOfAlcoholicBeverages`), kein Hervorheben/Scrollen vorhanden | nicht ändern |
| `LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift:124-164` | Muster Start mit `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY`, `openTab(index)`, `element(id)` | Vorlage UI-Test |
| `Contracts/deliveries/valid/reminder-program-in-delivery.json` | Programm + Erinnerung mit Ziel in einer Lieferung | Testdaten |

## Existing Patterns
- Tabwechsel von außen: `NotificationCenter`-Meldungen ohne Nutzlast → `selectedTab` (ContentView.swift:133-147). Nur Tab, kein Ziel.
- Info ohne Start: `showingInfo = set` / `showingInfo = preset` öffnet das bestehende Info-Blatt.
- DEBUG-Startargument + Umgebungsvariable mit JSON (`uitest-claude-apply` / `UITEST_CLAUDE_DELIVERY`) für UI-Tests.

## Dependencies / Dependents
- Upstream: 61-1 (`ReminderTarget.userInfo`, `notificationUserInfo`), `ClaudeStore`, `SessionDiary.programId`.
- Downstream: 61-3 (Abzeichen, Zielwahl im Editor) nutzt denselben Tipp-Weg für eigene Erinnerungen.
- `didReceive` bedient weiter Tracker-Aktionsknöpfe (`trackerID`, NoAlc-Stufen); der Standard-Tipp (`UNNotificationDefaultActionIdentifier`) ergibt dort keine Stufe und loggt nichts.

## Recherche
- Apple: Delegate muss vor Ende des App-Starts gesetzt sein, sonst geht der Tipp beim Kaltstart verloren
  ([UNUserNotificationCenter.delegate](https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/delegate)). Hier erfüllt (`didFinishLaunching`, :158).
- Bekanntes SwiftUI-Kaltstartproblem: `didReceive` kommt, bevor die Oberfläche steht
  ([Apple-Forum 813465](https://developer.apple.com/forums/thread/813465), [Apple-Forum 82457](https://developer.apple.com/forums/thread/82457));
  übliche Lösung: Ziel zwischenspeichern und erst übernehmen, wenn die Oberfläche bereit ist
  ([Intercom-Community](https://community.intercom.com/mobile-sdks-24/intercom-push-notification-does-not-open-the-chat-when-cold-start-in-swiftui-13858)).

## Risks
- **Kaltstart:** `didReceive` vor `ContentView`/`WorkoutTab.onAppear`; `sets` noch leer → Ziel muss gemerkt und nach dem Laden aufgelöst werden.
- **Laufende Einheit:** Tipp während eines laufenden Programms/einer Atemübung darf sie nicht unterbrechen oder ein Blatt darüberlegen.
- **Ziel entfallen** (Programm gelöscht oder zurückgenommen): kein Absturz, nur Tab öffnen (Kontext 61, Zeile 57).
- **Erinnerung ohne `target`** (alte eigene Erinnerungen): Verhalten unverändert.
- **UI-Test kann keinen echten Mitteilungstipp** (Springboard wacklig) → DEBUG-Startargument speist denselben Weg; echter Tipp per `xcrun simctl push` mit `userInfo` im Simulator durch Claude.

## Analysis

**Type:** Feature (B4b, Runde 61-2)

### Ansatz (Empfehlung)
1. **`ReminderRoute.swift` (CREATE, ~35 LoC):** `ReminderTarget.init?(userInfo:)` (Gegenstück zu `userInfo`) und
   `@MainActor final class ReminderRouter: ObservableObject { static let shared; @Published var pending: ReminderTarget? }`.
   Hält das Ziel über den Kaltstart, bis die Oberfläche es abholt.
2. **`Meditationstimer_iOSApp.swift` (~15):** In `didReceive` bei `UNNotificationDefaultActionIdentifier` und lesbarem
   `target` → `ReminderRouter.shared.pending = target` (zusätzlich zum bestehenden Zweig, nicht statt). DEBUG-Startargument
   `uitest-reminder-tap` mit `UITEST_REMINDER_TARGET` (JSON wie `userInfo["target"]`) setzt dasselbe.
3. **`ContentView.swift` (~15):** beobachtet `pending` (inkl. Wert beim Erscheinen) → Tab: `workout` → `.workout`,
   `meditation`/`breath` → `.meditation`, `noalc` → `.tracker`. Für `meditation`/`noalc`/`workout` ohne `id` damit erledigt (`pending = nil`).
4. **`WorkoutTab.swift` (~20):** nach `loadSets()` und bei Änderung von `pending`: `workout` mit `id` → Programm per
   `SessionDiary.programId` suchen → `showingInfo = set` (bestehendes Info-Blatt); nicht gefunden → nur Tab; läuft eine
   Einheit (`runningSet != nil`) → nichts darüberlegen. `pending = nil`.
5. **`MeditationTab.swift` (~20):** dasselbe für `breath` mit `presets` → `showingInfo = preset`.

Summe ~105 LoC App-Code, 5 Dateien; Funktionen klein. Tests: Unit (`ReminderTarget(userInfo:)` Rundlauf, Auflösung
Programm/Atemübung über Kennung inkl. `own.<uuid>` und „nicht gefunden“), UI-Test über `uitest-claude-apply` +
`uitest-reminder-tap` („Rücken C“ antippen → Workouts-Tab, Info-Blatt des Programms, Programm läuft nicht).

### Alternativen
- **A (empfohlen): bestehendes Info-Blatt öffnen.** Keine neue Oberfläche; Henning schließt das Blatt und tippt in der Zeile auf Start. Kein Entwurf nötig.
- **B: Zeile hervorheben + hinscrollen** (Rahmen/Puls an der Programmzeile, kein Blatt). Neue sichtbare Gestaltung → Entwurf vor Spec Pflicht; ~40 LoC mehr (ScrollViewReader).
- **C: Info-Blatt mit eigenem Start-Knopf.** Ein Tipp weniger bis zum Start, aber neue Oberfläche im Blatt und Gesundheitsfreigabe-Weg (`startProgram`) aus dem Blatt heraus; Entwurf nötig, Umfang steigt.
- Verworfen: Sofortstart über `startProgram` (PO-Entscheid 2026-11-29).

### Scope / Risk
- 5 Dateien, ~105 LoC, Risiko mittel (App-Start, Mitteilungsweg, zwei Tabs).
- Meditation und NoAlc öffnen nur den Tab (kein eigenes Ziel-Objekt im Vertrag).

### Korrekturen aus der strategischen Prüfung (Plan/Sonnet, 2026-11-30)
1. **Auflösung ohne View-State:** statische, reine Funktionen `program(for:in:)` / `preset(for:in:)` über
   `ClaudeStore.loadSets/loadPresets(from: .standard)` (synchron, ClaudeStore.swift:63-77) und `SessionDiary.programId`;
   keine Abhängigkeit von `onAppear`→`loadSets()`.
2. **Warm- und Kaltstart:** Tabs beobachten `ReminderRouter.shared` mit `.onChange(of: pending)` **und** `.onAppear`
   (TabView baut nicht aktive Tabs erst beim ersten Besuch; `onChange` feuert beim ersten Erscheinen nicht).
3. **Ein Besitzer je Ziel:** `ContentView` wechselt den Tab und räumt nur `meditation`, `noalc`, `workout` ohne `id` ab;
   `workout` mit `id` und `breath` räumt der auflösende Tab ab.
4. **Laufende Einheit / offenes Blatt:** läuft eine Einheit (Tab-Leiste ausgeblendet, MeditationTab:157), wird das Ziel
   verworfen, kein Tabwechsel (Sitzungsstatus muss dafür bei `ContentView` bzw. im Router ankommen; heute nur in den Tabs,
   WorkoutTab:60-62, MeditationTab:86-90). Offener Editor im Ziel-Tab → Ziel verwerfen statt zweites Blatt.
   Tabwechsel + Blatt evtl. einen Runloop-Tick versetzt (nur im Simulator prüfbar).
5. **Swift 6:** `ReminderTarget(userInfo:)` `nonisolated`/rein, im `nonisolated`-Teil von `didReceive` vor dem `Task`
   auswerten; nur das Sendable-Enum in den `@MainActor`-Task. Routen nur bei `UNNotificationDefaultActionIdentifier`
   (NoAlc-Knöpfe sind keine Vordergrund-Aktionen; `levelIdForNotificationAction(default)` = nil, TrackerManager.swift:283-290).

Testbarkeit: `uitest-reminder-tap` + `UITEST_REMINDER_TARGET` (+ optionale Verzögerung für Warmstart wie `UITEST_CLAUDE_DELAY`),
Lieferung (`uitest-claude-apply`) wird vorher angewandt. Unit: `ReminderTarget(userInfo:)` Rundlauf + unlesbare Eingaben,
Auflösefunktionen (`claude.*`, `own.<uuid>`, unbekannt, leer), Routing-Entscheidung als reine Funktion (Ziel + Sitzungsstatus → Aktion).

Varianten (Plan-Schätzung): A 100–120 LoC, 5 Dateien, keine neue Oberfläche, Risiko mittel · B 140–160, Entwurf nötig,
mittel bis hoch · C 150–180, 5–6 Dateien, Entwurf nötig, hoch. Empfehlung beider Prüfungen: **A**.

### Entscheidungen PO
- 2026-11-30: Darstellung **B – Zeile hervorheben** (Liste scrollt zur Zeile von Programm bzw. Atemübung und hebt sie kurz farbig hervor, kein Blatt). Empfehlung war A. Folge: Entwurf vor Spec (Heute/Entwurf, Dunkel/Hell, Alternative) unter `docs/artifacts/feat-61-2-erinnerung-antippen/`.
- 2026-11-30 (Tech Lead, Vorgabe): Läuft eine Einheit, bewirkt das Antippen nichts (kein Tabwechsel), damit sie nicht unterbrochen wird.

- 2026-11-30: Entwurf freigegeben, Rahmen **bleibt bis zum nächsten Tipp** (nicht verblassen). Festgehalten im Issue-Kommentar #61.

### Open Questions
- keine

### Arbeitsstand Entwurf (2026-11-30, 09:30 MEZ)
- Screenshots für „Heute“ per Wegwerf-UI-Test in Scratch-Kopie (`git archive` + `LeanHealthTimerUITests/WalkShotsUITests.swift`):
  Lieferungen `reminder-program-in-delivery.json` („Rücken C“) und `breath.json` („Abendatem“) per `uitest-claude-apply`,
  Zeile ins Bild scrollen, `XCUIScreen.main.screenshot()` nach Scratch, Dunkel und Hell (`simctl ui appearance`).
- `simctl openurl` zeigt eine Systemrückfrage „In … öffnen?“ → für Screenshots ungeeignet.
- Entwurf: echter Screenshot + nur die Hervorhebung als Überlagerung (originalgetreu), Alternative: Info-Blatt (A).
- Ablage: `docs/artifacts/feat-61-2-erinnerung-antippen/` (gitignored → `git add -f`); nach Freigabe Kommentar ans Issue #61.
- Entwurf veröffentlicht: https://claude.ai/artifact/2fooM5KnvCcV8s7HondPh5 (Repo: `docs/artifacts/feat-61-2-erinnerung-antippen/`).
  Vorschlag: blauer Rahmen (#0a84ff, 3 pt, Schein) um die Zeile, pulsiert zweimal, verblasst nach ~3 s; Alternative: Rahmen bleibt bis zum nächsten Tipp; Info-Fenster (A) verworfen.
  Lieferung per Beispieldatei im Walk-Test kam nicht an (Rücken C fehlte) → Screenshots zeigen „Full Body Burn“ stellvertretend; vor dem UI-Test klären, warum `uitest-claude-apply` mit den Vertragsbeispielen nichts anlegt (UI-Tests bauen eigene Umschläge, ClaudeKennzeichenUITests.swift).
