# Kontext: fix-15-meditation-hintergrund (Issue #15)

## Request Summary
„Meditation stirbt im Hintergrund": Freie Meditation wird beim Wechsel in den Hintergrund beendet, die Live Activity
(Dynamic Island) bleibt als Zombie ohne Bezug zur App und lässt sich nicht beenden. Im Simulator (120 s) und auf dem
Gerät (iPhone 16 Pro, iOS 27.2.1, 30 s) **nicht reproduziert**. PO-Entscheidung 2026-11-30 12:20 MEZ: „Ohne Nachweis
absichern", kein zweiter Gerätelauf. Umfang (verbindlich):
1. Meditation läuft nach Audio-Unterbrechung (Anruf/Musik/Siri) weiter — Stillton nach Unterbrechungsende neu starten.
2. Verwaiste Live Activities beim App-Start/Öffnen abräumen, wenn keine Sitzung läuft.
3. Hintergrund-Test der freien Meditation reparieren (deutsche Knopftexte „Beenden"/„Erlauben", 10-Themen-Health-Blatt),
   damit er wirklich prüft statt per `XCTSkip` zu überspringen.

## Related Files
- `Meditationstimer iOS/BackgroundAudioKeeper.swift` — Stillton (`.playback` + `.mixWithOthers`, Volume 0, Endlosschleife).
  `start()`/`stop()`, **kein** Beobachter für `AVAudioSession.interruptionNotification`; `start()` ist durch
  `guard player == nil` gegen Doppelstart geschützt → nach Unterbrechung kein Neustart möglich, solange `player` gesetzt ist.
- `Meditationstimer iOS/Tabs/MeditationTab.swift` — einziger Nutzer von `BackgroundAudioKeeper` (`@State bgAudio`, Z. 49);
  Start Z. 361–366 (`liveActivity.requestStart(... ownerId: "OffenTab")` + `bgAudio.start()`), Stopp Z. 434–464,
  `liveActivity.end()` Z. 464.
- `Meditationstimer iOS/LiveActivityController.swift` (204 Z.) — `end()` (Z. 157ff) bricht ab, wenn eigene Referenz
  `activity == nil` („NO ACTIVE ACTIVITY (ignored)"); erst danach würde Z. 180–186 alle
  `Activity<MeditationAttributes>.activities` beenden. Nach Prozess-Neustart ist `activity` immer nil → Zombie bleibt.
- `Meditationstimer iOS/Meditationstimer_iOSApp.swift` — `scenePhase`-Handler (Z. 99) nur für Claude-Sync;
  Kommentar Z. 107 „Live Activity background cleanup removed" → kein Aufräumen beim Start.
  Hat eigene `sharedLiveActivity` (Z. 20) — **zweite Instanz** neben `ContentView.liveActivity` (Z. 51).
- `Meditationstimer iOS/ContentView.swift` — `@StateObject liveActivity`, reicht sie an Tabs weiter.
- `Services/SessionManager.swift` — Live-Activity-Hilfen (request/update/endImmediate) für andere Abläufe.
- Weitere Live-Activity-Nutzer (Owner-Konflikt beachten): `WorkoutTab.swift`, `WorkoutProgramsView.swift`, `AtemView.swift`.
- `LeanHealthTimerUITests/BackgroundMeditationUITests.swift` — `test_freeMeditation_backgroundForeground_sessionStillRunning`
  (Z. 335) sucht `"End"`/`"Allow"` (Z. 120, 129, 152, 341) → im deutschen Simulator nie gefunden → `XCTSkip`.
- `LeanHealthTimerUITests/HealthSheetHelper.swift` — Pflicht-Helfer für Health-Blätter
  (`dismissStartHealthSheetIfAny`, `handleProgramStartHealthPrompts`).

## Existing Patterns
- Spec `openspec/specs/bug-7-background-meditation.md` (Bug #7, 2026-04-22, Revision 2026-09-23): `scenePhase`-Guard
  gegen `onDisappear`-Kills bleibt im Code (PO-Entscheidung); Ursachenannahme dort teilweise widerlegt.
- Live Activity Ownership per `ownerId` ("OffenTab" etc.), `forceStart`/`requestStart` mit Konflikterkennung.
- Memory „UI-Test: Meditation starten": „Erlauben"/„Beenden" + 10-Themen-Blatt; alter Hintergrund-Test skippt still.

## Dependencies / Dependents
- AVFoundation (`AVAudioSession.interruptionNotification`, `AVAudioSessionInterruptionTypeKey`, `...OptionKey.shouldResume`).
- ActivityKit (`Activity<MeditationAttributes>.activities`, `end(_:dismissalPolicy:)`).
- Gong/Ambient-Player in `MeditationTab` teilen dieselbe `AVAudioSession` (Kategorie `.playback`, `.mixWithOthers`).

## Research (Intake, mit Quellen)
- Apple: Stille abspielen ist „not a supported technique" — https://developer.apple.com/forums/thread/111288
- Verwaiste Live Activities beim Start über `Activity<…>.activities` beenden —
  https://developer.apple.com/forums/thread/718966, https://developer.apple.com/forums/thread/729651

## Risks
- Aufräumen beim Start darf keine **laufende** Sitzung (Meditation, Workout, Atem) treffen: nach Prozess-Neustart gibt es
  keine Sitzung im Speicher, beim bloßen Zurückkehren (`scenePhase == .active`) aber schon → Bedingung „keine Sitzung
  läuft" muss sauber prüfbar sein; zwei `LiveActivityController`-Instanzen erschweren das.
- Unterbrechungs-Handler: nur neu starten, wenn eine Sitzung läuft (sonst Stillton nach Sitzungsende).
- Nicht reproduzierter Fehler → Fix ist Absicherung, kein belegter Root Cause (PO hat das bewusst so entschieden).
- Testbarkeit: Audio-Unterbrechung im UI-Test nicht auslösbar → Unit-Test über injizierbare Notification nötig.
- Nebenbefund (nicht im Umfang): tägliche `cpu_resource`-Berichte (20-Hz-Neuzeichnen) — nur notiert.

## Analysis

**Type:** Bug (Absicherung ohne Reproduktion, PO-Entscheidung 2026-11-30 12:20 MEZ)

### Befunde (belegt, Datei:Zeile)
- `BackgroundAudioKeeper.swift:16` `guard player == nil`; kein Beobachter für `AVAudioSession.interruptionNotification`
  im ganzen Projekt. Nach Unterbrechung pausiert das System den Player, `player` bleibt gesetzt → Stillton kommt nicht
  zurück; App kann suspendiert werden. Einziger Nutzer `MeditationTab.swift:49/366`; Stopps `:435` (Gong-Completion,
  0,5 s verzögert), `:443`, `:460`. `stop()` setzt `player = nil` → `player != nil` ⇔ Sitzung läuft.
- `LiveActivityController.swift:165-168` bricht bei eigener Referenz `nil` ab, Sammelbeendigung `:181-185` nie erreicht →
  nach Prozess-Neustart Zombie. Nur ein ActivityAttributes-Typ (`MeditationAttributes`) für Meditation/Atem/Workout.
  Genutzte Controller-Instanz `ContentView.swift:51`; `Meditationstimer_iOSApp.swift:20/91` ungenutzt (nicht anfassen).
  Starter: `MeditationTab:361`, `AtemView:455`, `WorkoutTab:598`, `WorkoutProgramsView:744`; AppIntents mit
  `openAppWhenRun` können direkt nach Start Sitzungen anstoßen.
- `BackgroundMeditationUITests.swift`: englische Texte „Allow" `:120/:152`, „End" `:129/:341`, „Pause" `:161/:363`;
  überflüssiger zweiter Play-Tipp `:124-126`; still per `XCTSkip` `:338`, `:360`, `:382`.
  Muster: `ProgrammFreigabeUITests.swift:105-108` + `HealthSheetHelper.swift` (`healthAccessAlert`, `allowHealthSheetCompletely()`).

### Recherche
- Apple „Handling audio interruptions": `interruptionNotification` beobachten, bei `.ended` Session reaktivieren, `play()`.
  https://developer.apple.com/documentation/avfaudio/handling-audio-interruptions.md
- `setActive(true)` kann im Hintergrund nach Anruf scheitern → Fehler abfangen.
  https://developer.apple.com/forums/thread/813278, https://developer.apple.com/forums/thread/652395
- Verwaiste Live Activities: beim Start `Activity<…>.activities` holen und `end(nil, dismissalPolicy: .immediate)`;
  gespeicherte Referenz hilft nach Force-Quit nicht. https://developer.apple.com/forums/thread/729651,
  https://developer.apple.com/forums/thread/718966

### Varianten
| Variante | Dateien | LoC App | Abdeckung | Risiko |
|---|---|---|---|---|
| **V1 (Empfehlung)** Observer im Keeper + Kaltstart-Aufräumen im App-init | 3 | ~45–60 | 1+2 | niedrig |
| V2 Aufräumen bei `scenePhase .active` | 3 | ~60–80 | 1+2, auch ohne Neustart | mittel: kann laufende Sitzung treffen, „keine Sitzung" nicht zentral prüfbar |
| V3 V1 + `shouldResume` + Re-Start in `start()` | 3 | ~60–75 | wie V1 | gering, ändert `start()`-Semantik |
| V4 AlarmKit/lokale Mitteilung statt Stillton (kippt Stillton-Ansatz aus Bug #7) | 5+ | ~200–300 | Sitzungsende bei totem Prozess | hoch: Architekturwechsel, Berechtigung, löst Zombie nicht |

### Technical Approach (V1)
1. `BackgroundAudioKeeper`: `init(notificationCenter: NotificationCenter = .default)`, Observer für
   `interruptionNotification`. `.began` → nichts. `.ended` → nur wenn `player != nil`: `setActive(true)` in do/catch,
   `player.play()`, Fehler loggen. `shouldResume` bewusst ignoriert (Stillton unhörbar, `.mixWithOthers`; Flag bei
   Anruf/Siri oft false). Observer in `deinit` entfernen, `[weak self]`. Kleiner Lesezugriff `isRunning` für Tests.
2. `LiveActivityController`: statische Funktion, die eine übergebene Liste beendet; `Meditationstimer_iOSApp.init`
   erfasst `Activity<MeditationAttributes>.activities` **synchron** (vor jedem Starter/AppIntent) und beendet nur diese
   async mit `.immediate`. Frischer Prozess ⇒ keine laufende Sitzung.
3. UI-Test: deutsche Texte, HealthSheetHelper-Muster, kein zweiter Play-Tipp, `XCTSkip` → `XCTFail`; zusätzlich prüfen,
   dass die Zeitanzeige nach Rückkehr weiterläuft (Kennung in Phase 4 ermitteln).

### Affected Files
- MODIFY `Meditationstimer iOS/BackgroundAudioKeeper.swift` (~+25)
- MODIFY `Meditationstimer iOS/LiveActivityController.swift` (~+15)
- MODIFY `Meditationstimer iOS/Meditationstimer_iOSApp.swift` (~+5)
- MODIFY `LeanHealthTimerUITests/BackgroundMeditationUITests.swift` (Test)
- CREATE Unit-Test für Keeper (Test, injiziertes NotificationCenter)

### Scope / Risk
3 App-Dateien, ~45–60 LoC — im Limit. Risiko niedrig. Fix bleibt unbewiesen (PO-akzeptiert).

### Bewusste Grenzen (in Spec festhalten)
- Zombie bei bloßer Rückkehr ohne Prozessneustart wird nicht abgeräumt (V2 nur bei Nachweis).
- Randfall Gong unterbrochen → Completion feuert nie → Stillton läuft weiter: nicht im Umfang (GongPlayer-Delegate).
- Aufräumen ohne Unit-Test (ActivityKit im Test unzuverlässig); Nachweis per Simulator-Durchlauf.
- Freies-Workout- und Atem-Hintergrundtests skippen ebenfalls (`:360`, `:382`): Workout scheitert am selben „Allow" —
  wird mit repariert, da gleicher Helfer; Atem nur, wenn gleiche Ursache.

### Open Questions
Keine PO-Fragen; Umfang am 2026-11-30 festgelegt.
