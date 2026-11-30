---
entity_id: fix-15-meditation-hintergrund
type: bugfix
created: 2026-11-30
updated: 2026-11-30
status: draft
workflow: fix-15-meditation-hintergrund
---

# Fix 15: Meditation im Hintergrund absichern (#15)

## Approval

- [ ] Approved

## Purpose

Gemeldet war: Die freie Meditation wird beim Wechsel in den Hintergrund beendet, die Live Activity (Dynamic Island)
bleibt als Zombie stehen und lässt sich nicht beenden. Dieser Fehler ist weder im Simulator (120 s) noch auf dem Gerät
(iPhone 16 Pro, iOS 27.2.1, 30 s) reproduziert worden. Diese Spec ist deshalb eine **Absicherung gegen plausible
Ursachen**, kein Fix eines belegten Root Causes. Drei Teile: Der Stillton läuft nach einer Audio-Unterbrechung weiter,
verwaiste Live Activities werden beim Kaltstart abgeräumt, und der Hintergrund-Test wird so repariert, dass er wirklich
prüft statt still zu überspringen.

## Source

| Feld | Wert |
|------|------|
| Entity | `fix-15-meditation-hintergrund` |
| Spec-Datei | `DOCS/specs/bugfix/fix-15-meditation-hintergrund.md` |
| Kontext & Analyse | `DOCS/context/fix-15-meditation-hintergrund.md` |
| Ticket | #15 „Meditation stirbt im Hintergrund" |
| Verwandte Spec | `openspec/specs/bug-7-background-meditation.md` (`scenePhase`-Guard bleibt unverändert) |
| PO-Entscheidung | 2026-11-30 12:20 MEZ: „Ohne Nachweis absichern", kein zweiter Gerätelauf |

## Root Cause (Befund, nicht reproduziert)

Es gibt keinen reproduzierten Fehler. Belegt sind zwei Lücken im Code, die das Symptom erklären könnten:

- `BackgroundAudioKeeper.swift:16` schützt `start()` mit `guard player == nil`. Im ganzen Projekt gibt es keinen
  Beobachter für `AVAudioSession.interruptionNotification`. Nach einer Unterbrechung (Anruf, Musik, Siri) pausiert das
  System den Player, `player` bleibt gesetzt, der Stillton kommt nicht zurück, die App kann suspendiert werden.
  Einziger Nutzer ist `MeditationTab.swift` (`:49`, `:366`).
- `LiveActivityController.swift:165-168` bricht in `end()` ab, wenn die eigene Referenz `nil` ist; die
  Sammelbeendigung (`:181-185`) wird dann nie erreicht. Nach einem Prozess-Neustart ist die Referenz immer `nil`,
  die Live Activity bleibt als Zombie.
- `BackgroundMeditationUITests.swift` sucht englische Texte („Allow" `:120/:152`, „End" `:129/:341`, „Pause"
  `:161/:363`) und überspringt per `XCTSkip` (`:338`, `:360`, `:382`). Im deutschen Simulator wird nichts gefunden,
  der Test prüft nie etwas.

**PO-Entscheidung 2026-11-30 (Rückfrage zum Spec-Briefing):** Verwaiste Live Activities werden **nur beim Neustart der App** (Kaltstart) abgeräumt, nicht beim bloßen Zurückwechseln — so trifft das Aufräumen nie eine laufende Sitzung.

## Umfang (genau drei Teile)

### Teil 1: Stillton nach Ende einer Audio-Unterbrechung neu starten

`BackgroundAudioKeeper`:

- `init(notificationCenter: NotificationCenter = .default)`; Observer für `AVAudioSession.interruptionNotification`
  mit `[weak self]`, Entfernen in `deinit`.
- `.began`: nichts tun.
- `.ended`: nur wenn eine Sitzung läuft (`player != nil`): `AVAudioSession.setActive(true)` in `do/catch`, danach
  `player.play()`. Fehler werden geloggt, nie geworfen.
- `shouldResume` wird bewusst ignoriert: Der Stillton ist unhörbar (Volume 0, `.mixWithOthers`), und das Flag ist bei
  Anruf/Siri oft `false`.
- Kleiner Lesezugriff `isRunning` (liefert, ob der Player läuft), nur damit Tests den Zustand prüfen können.
- `start()`-Semantik bleibt unverändert.

### Teil 2: Verwaiste Live Activities beim Kaltstart abräumen

- `LiveActivityController`: neue statische Funktion, die eine übergebene Liste von
  `Activity<MeditationAttributes>` mit `end(nil, dismissalPolicy: .immediate)` beendet.
- `Meditationstimer_iOSApp.init` erfasst `Activity<MeditationAttributes>.activities` **synchron** (vor jedem Starter und
  vor jedem AppIntent mit `openAppWhenRun`) und beendet nur diese erfasste Liste asynchron. Ein frischer Prozess hat
  keine laufende Sitzung; zwischen Erfassung und Beenden neu gestartete Activities sind nicht in der Liste und bleiben
  unberührt.
- Die ungenutzte Instanz `sharedLiveActivity` (`Meditationstimer_iOSApp.swift:20`) wird **nicht** angefasst.

### Teil 3: Hintergrund-UI-Tests reparieren

`LeanHealthTimerUITests/BackgroundMeditationUITests.swift`:

- Deutsche Knopftexte laut `Localizable.xcstrings`: „Erlauben" (Schlüssel `Allow`), „Beenden" (Schlüssel `End`).
  „Pause" heißt in beiden Sprachen „Pause"; die Analyse nannte es „Pausieren", die Katalogdatei sagt „Pause" und gilt.
- Health-Blätter über `HealthSheetHelper` nach dem Muster `ProgrammFreigabeUITests.swift:105-108`.
- Den überflüssigen zweiten Play-Tipp (`:124-126`) entfernen.
- `XCTSkip` wird zu `XCTFail`, wenn Knöpfe nicht gefunden werden.
- `test_freeMeditation_backgroundForeground_sessionStillRunning` prüft nach der Rückkehr, dass die Sitzung läuft
  **und** die Zeitanzeige weiterläuft (zwei Messungen mit Abstand, Wert ändert sich; Kennung wird in Phase 4 am Code
  ermittelt).
- Der Test des freien Workouts (gleiche Ursache „Allow") wird mit repariert.

## Affected Files

App-Code (zählt gegen das Limit, gesamt ca. 45–60 LoC in 3 Dateien):

| Datei | Change | LoC (Schätzung) |
|-------|--------|-----------------|
| `Meditationstimer iOS/BackgroundAudioKeeper.swift` | MODIFY | ca. +25 |
| `Meditationstimer iOS/LiveActivityController.swift` | MODIFY | ca. +15 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY | ca. +5 |

Tests (zählen nicht gegen das Limit, werden voll geprüft):

| Datei | Change |
|-------|--------|
| `LeanHealthTimerTests/BackgroundAudioKeeperTests.swift` | CREATE (Unit-Test, eigenes `NotificationCenter`) |
| `LeanHealthTimerUITests/BackgroundMeditationUITests.swift` | MODIFY |

## Acceptance Criteria

| AC | Given / When / Then | Nachweis |
|----|---------------------|----------|
| AC-1 | Given ein laufender Keeper (`start()` aufgerufen), When `interruptionNotification` mit Typ `.began`, dann `.ended` auf dem injizierten `NotificationCenter` gepostet wird, Then ist `isRunning` danach `true`. | Unit-Test (RED: Observer fehlt, Player bleibt pausiert) |
| AC-2 | Given ein Keeper, der nie gestartet wurde, When `.ended` gepostet wird, Then bleibt `isRunning` `false` (kein Stillton ohne Sitzung). | Unit-Test |
| AC-3 | Given ein Keeper, der gestartet und dann mit `stop()` beendet wurde, When `.ended` gepostet wird, Then bleibt `isRunning` `false`. | Unit-Test |
| AC-4 | Given ein laufender Keeper, When `.ended` ohne `shouldResume` (und mit einer Notification ohne Nutzdaten) gepostet wird, Then crasht nichts, ein Fehler von `setActive` wird abgefangen und geloggt, und der Keeper bleibt gestartet (Player bleibt vorhanden, `stop()` beendet ihn wie gewohnt), sodass ein späteres `.ended` erneut den Neustart versucht. Ohne Fehler ist `isRunning` danach `true`. | Unit-Test |
| AC-5 | Given eine Live Activity eines früheren Prozesses (laufende Meditation, App per Prozess-Kill beendet), When die App neu gestartet wird, Then ist die Live Activity nach dem Start nicht mehr zu sehen. | Simulator-Durchlauf (siehe unten), kein Unit-Test |
| AC-6 | Given die freie Meditation läuft, When die App in den Hintergrund und wieder nach vorn geht, Then läuft die Sitzung noch („Beenden" sichtbar) und die Zeitanzeige hat sich zwischen zwei Messungen verändert. | UI-Test `test_freeMeditation_backgroundForeground_sessionStillRunning` |
| AC-7 | Given das freie Workout läuft, When die App in den Hintergrund und wieder nach vorn geht, Then läuft die Sitzung noch. | UI-Test des freien Workouts in `BackgroundMeditationUITests` |
| AC-8 | Given die Test-Voraussetzungen fehlen (Knopf nicht gefunden), When der Hintergrund-Test läuft, Then schlägt er mit `XCTFail` fehl statt per `XCTSkip` zu überspringen. | Code-Prüfung: kein `XCTSkip` in den drei Tests, die zur Reparatur gehören |

### Nachweis AC-5 (ehrlich: kein Unit-Test)

ActivityKit ist im Unit-Test-Prozess unzuverlässig, deshalb gibt es für das Kaltstart-Aufräumen keinen Unit-Test. Der
Nachweis ist ein Simulator-Durchlauf mit dem Stand, der ausgeliefert wird:

1. Frische Installation im Simulator (iPhone 17 Pro, iOS 27.2), App starten, freie Meditation starten (Live Activity
   erscheint).
2. App-Prozess hart beenden (`xcrun simctl terminate`), Live Activity bleibt als Zombie stehen (Vorher-Zustand,
   per Screenshot belegt).
3. App neu starten (ohne Sitzung zu starten): Die Live Activity ist verschwunden (Nachher-Zustand, Screenshot).
4. Gegenprobe: Meditation starten, App nur in den Hintergrund und zurück: Live Activity bleibt (es wird nur beim
   Kaltstart geräumt).

Der Durchlauf läuft ausschließlich im Simulator; auf Hennings Geräten findet nichts statt.

## Test Plan

- [ ] Unit-Test (neu, `BackgroundAudioKeeperTests`): AC-1 bis AC-4, RED vor der Implementierung (Test kompiliert gegen
      neues `init(notificationCenter:)` und `isRunning`, schlägt bei AC-1 fehl).
- [ ] UI-Test: AC-6 und AC-7 über `./Scripts/run-uitests.sh BackgroundMeditationUITests/<Methode>`; gültig nur mit
      `Executed N tests`, N ≥ 1.
- [ ] Simulator-Durchlauf AC-5 (Schritte oben), Screenshots im Validierungsbericht.
- [ ] Bestehende Unit- und UI-Suiten bleiben grün (Regression).

## Bewusste Grenzen / Out of Scope

- Aufräumen nur beim Kaltstart, nicht bei `scenePhase == .active` (V2). Ein Zombie bei bloßer Rückkehr ohne
  Prozess-Neustart wird nicht abgeräumt; V2 nur bei späterem Nachweis, weil „keine Sitzung läuft" dort nicht zentral
  prüfbar ist.
- Randfall Gong unterbrochen: Die Completion feuert nie, der Stillton läuft weiter (GongPlayer-Delegate). Nicht im Umfang.
- `AmbientSoundPlayer` bekommt keinen Unterbrechungs-Handler.
- Der Atem-Hintergrundtest (`:382`) wird nur repariert, wenn die Ursache dieselbe ist wie beim Workout; sonst bleibt er
  unverändert und wird notiert.
- Nebenbefund tägliche `cpu_resource`-Berichte (20-Hz-Neuzeichnen) bleibt unbearbeitet.
- Kein AlarmKit, keine lokale Mitteilung als Ersatz für den Stillton (V4, kippt den Ansatz aus Bug #7).
- Der Fix bleibt unbewiesen im Sinne einer Reproduktion; das ist vom PO so entschieden.

## Alternativen

| Variante | Dateien | LoC App | Abdeckung | Risiko |
|---|---|---|---|---|
| **V1 (gewählt)** Observer im Keeper + Kaltstart-Aufräumen im App-init | 3 | ca. 45–60 | Teile 1 + 2 | niedrig |
| V2 Aufräumen bei `scenePhase .active` | 3 | ca. 60–80 | Teile 1 + 2, auch ohne Neustart | mittel: kann laufende Sitzung treffen, „keine Sitzung" nicht zentral prüfbar |
| V3 V1 + `shouldResume` + Neustart in `start()` | 3 | ca. 60–75 | wie V1 | gering, ändert `start()`-Semantik |
| V4 AlarmKit/lokale Mitteilung statt Stillton | 5+ | ca. 200–300 | Sitzungsende bei totem Prozess | hoch: Architekturwechsel, Berechtigung, löst Zombie nicht |

Begründung V1: kleinster Eingriff, niedrigstes Risiko, deckt beide plausiblen Ursachen ab. V2 und V3 kämen erst bei einem
Nachweis in Frage; V4 würde die Entscheidung aus Bug #7 (Stillton-Ansatz) kippen.

## Quellen

- Apple, Handling audio interruptions: https://developer.apple.com/documentation/avfaudio/handling-audio-interruptions.md
- Stille abspielen ist „not a supported technique": https://developer.apple.com/forums/thread/111288
- `setActive(true)` kann im Hintergrund nach Anruf scheitern: https://developer.apple.com/forums/thread/813278,
  https://developer.apple.com/forums/thread/652395
- Verwaiste Live Activities beim Start beenden: https://developer.apple.com/forums/thread/729651,
  https://developer.apple.com/forums/thread/718966

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| AVFoundation (`AVAudioSession.interruptionNotification`) | Apple-Framework | bereits eingebunden |
| ActivityKit (`Activity<MeditationAttributes>.activities`, `end(_:dismissalPolicy:)`) | Apple-Framework | bereits eingebunden |
| `LeanHealthTimerUITests/HealthSheetHelper.swift` | Test-Helfer | unverändert genutzt |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine. Der Stillton-Ansatz aus Bug #7 bleibt bestehen und wird nur um einen Unterbrechungs-Beobachter ergänzt;
das Aufräumen verwaister Live Activities ist eine lokale Ergänzung ohne Architekturwechsel. Die Alternative AlarmKit
(V4) würde den Stillton-Ansatz kippen und ist bewusst nicht gewählt (siehe Alternativen).

## Definition of Done

- [ ] Build `Lean Health Timer` ohne Fehler.
- [ ] Unit-Tests AC-1 bis AC-4 grün, alle bestehenden Unit-Tests grün (`Executed N tests`, N ≥ 1).
- [ ] UI-Tests AC-6 und AC-7 grün, nicht übersprungen (`Executed N tests`, N ≥ 1, kein Skip).
- [ ] AC-8: kein `XCTSkip` in den reparierten Hintergrund-Tests.
- [ ] AC-5: Simulator-Durchlauf dokumentiert (Screenshots vor Kill / nach Neustart).
- [ ] App-Code ≤ 250 LoC, ≤ 5 Dateien; Adversary-Verdict VERIFIED.

## Changelog

- 2026-11-30: Initial spec created (PO-Entscheidung „Ohne Nachweis absichern", Variante V1)
