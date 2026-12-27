---
entity_id: fix-127-setactive-offmain
type: bugfix
created: 2026-12-27
updated: 2026-12-27
status: draft
workflow: fix-127-setactive-offmain
---

# Fix 127: Tonanmeldung abseits des Hauptablaufs (#127)

## Approval

- [ ] Approved

## Purpose

`AVAudioSession.setActive(true)` kann blockieren (Simulator: bis ~22 s im geführten Workout, #35 S2; iOS meldet
`AVAudioSession Hang Risk`). Drei Klangspieler rufen es noch auf dem Hauptablauf auf: `GongPlayer`
(`Services/GongPlayer.swift`, Meditation, Einstellungen), der lokale `GongPlayer` in `AtemView` und `WorkoutSoundPlayer`
(freies Workout). Nach dem Fix melden sie die Session auf einer seriellen Warteschlange an; die Oberfläche stockt nicht.

## Source

| Feld | Wert |
|------|------|
| Entity | `fix-127-setactive-offmain` |
| Ticket | #127 |
| Recherche | Apple-Forum: synchrone `AVAudioSession`-Aufrufe können Sekunden blockieren (https://developer.apple.com/forums/thread/697861, https://developer.apple.com/forums/thread/655326); Muster der App: `SoundPlayer` in `WorkoutProgramsView` (`audioQueue`, #35 AC-16) |
| Bereich | reine Tontechnik; kein neuer Text, keine neue Berechtigung, keine neuen Schlüssel |

## Acceptance Criteria

- **AC-1:** `AudioSessionActivator` (neu, `Services/AudioSessionActivator.swift`) hält eine serielle Warteschlange und
  meldet dort Kategorie (`.playback`, `.mixWithOthers`) und Session an. Prüfhaken `activateOverride` (nur für Tests).
- **AC-2:** `GongPlayer.play(named:)`, `AtemView.GongPlayer.play(named:soft:)` und `WorkoutSoundPlayer.play/speak/prepare`
  kehren auf dem Hauptablauf zurück, ohne auf die Anmeldung zu warten (Test: Anmeldung blockiert 0,5 s, Aufruf < 0,1 s).
- **AC-3:** Der Klang wird trotzdem gespielt, sobald die Anmeldung fertig ist (Test: danach ist ein aktiver Player da).
  Der Klang wird nie vor der Anmeldung angestoßen: Player-Erzeugung und `play()` laufen auf derselben Warteschlange nach ihr.
- **AC-4:** `activePlayers` (und `completions`) werden nur auf der Warteschlange angefasst; lesende Zugriffe für Tests
  (`currentVolumes`, `activePlayerCount`) lesen über die Warteschlange. Abschluss-Rückrufe (`completion`) laufen weiter auf dem Hauptablauf.
- **AC-5:** Keine Verspätung des Startgongs: Klangprotokoll (`atem.session.liveStep` `bells=`) und `GongVsWorkoutSoundTests`,
  `AudioTestModeTests`, `WorkoutSoundPlayerTests` bleiben grün; Lieferprobe Startgong wie #308 (`KetteMeditation…`, Klang `gong-ende:normal` zuerst).
- **AC-6:** `BackgroundAudioKeeper` und `AmbientSoundPlayer` bleiben unverändert (nicht im Ticket; Aufruf beim Sitzungsstart bzw. nach Unterbrechung, eigener Befund).

## Nebenwirkungen

Geänderte Dateien: 3 App-Dateien + 1 neue, Tests. Keine Info.plist-, AppStorage-, Audio-Datei-Änderung, keine neue Abhängigkeit.
Alternative: `AVAudioSession.activate(options:completionHandler:)` – verworfen, weil Player-Erzeugung ohnehin
nach der Anmeldung laufen muss und die App ab iOS 18.5 läuft und die Verfügbarkeit nicht belegt ist; bei neuer Mindestversion neu bewerten.

## Scope

In: `Services/AudioSessionActivator.swift` (neu), `Services/GongPlayer.swift`, `Meditationstimer iOS/Tabs/AtemView.swift`
(lokaler `GongPlayer`), `Meditationstimer iOS/WorkoutSoundPlayer.swift`; Tests `LeanHealthTimerTests/AudioSessionOffMainTests.swift`.
Out: `BackgroundAudioKeeper`, `AmbientSoundPlayer`, `SoundPlayer` in `WorkoutProgramsView` (schon auf Warteschlange).

## Definition of Done

Build grün; neue Tests erst rot, dann grün; betroffene Unit-Tests (`AudioSessionOffMainTests`, `AudioTestModeTests`,
`GongVsWorkoutSoundTests`, `WorkoutSoundPlayerTests`, `WorkoutSwitchCueTests`) grün; Startgong-Lieferprobe (UI) grün;
Messung vorher/nachher im Issue; im Hauptstand, Issue geschlossen.

## Test Plan

Unit (zuerst rot): Aufruf `play` mit blockierender Anmeldung (`activateOverride` schläft 0,5 s) kehrt in < 0,1 s zurück
(alle drei Spieler); danach erscheint ein aktiver Player; Reihenfolge Anmeldung vor Wiedergabe. UI: Startgong-Lieferprobe
wie #308 (`bells=` beginnt mit `gong-ende:normal`).
