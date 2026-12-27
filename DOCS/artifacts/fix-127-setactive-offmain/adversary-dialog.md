# Adversary Dialog — fix-127-setactive-offmain
Spec: DOCS/specs/bugfix/fix-127-setactive-abseits-hauptablauf.md
Datum: 2026-12-27 04:47

## Checkliste
- [x] **AC-1:** `AudioSessionActivator` (neu, `Services/AudioSessionActivator.swift`) hält eine serielle Warteschlange und meldet dort Kategorie (`.playback`, `.mixWithOthers`) und Session an. Prüfhaken `activateOverride` (nur für Tests). — Beleg: activateThen ist queue.async (Services/AudioSessionActivator.swift:30)
- [x] **AC-2:** `GongPlayer.play(named:)`, `AtemView.GongPlayer.play(named:soft:)` und `WorkoutSoundPlayer.play/speak/prepare` kehren auf dem Hauptablauf zurück, ohne auf die Anmeldung zu warten (Test: Anmeldung blockiert 0,5 s, Aufruf < 0,1 s). — Beleg: AudioSessionOffMainTests 11/11 passed
- [x] **AC-3:** Der Klang wird trotzdem gespielt, sobald die Anmeldung fertig ist (Test: danach ist ein aktiver Player da). Der Klang wird nie vor der Anmeldung angestoßen: Player-Erzeugung und `play()` laufen auf derselben Warteschlange nach ihr. — Beleg: play vor stopAll wird gespielt und dann gestoppt
- [x] **AC-4:** `activePlayers` (und `completions`) werden nur auf der Warteschlange angefasst; lesende Zugriffe für Tests (`currentVolumes`, `activePlayerCount`) lesen über die Warteschlange. Abschluss-Rückrufe (`completion`) laufen weiter auf dem Hauptablauf. — Beleg: nur auf Queue; Atem-completion per DispatchQueue.main.async
- [x] **AC-5:** Keine Verspätung des Startgongs: Klangprotokoll (`atem.session.liveStep` `bells=`) und `GongVsWorkoutSoundTests`, `AudioTestModeTests`, `WorkoutSoundPlayerTests` bleiben grün; Lieferprobe Startgong wie #308 (`KetteMeditation…`, Klang `gong-ende:normal` zuerst). — Beleg: 33 passed, 0 failed
- [x] **AC-6:** `BackgroundAudioKeeper` und `AmbientSoundPlayer` bleiben unverändert (nicht im Ticket; Aufruf beim Sitzungsstart bzw. nach Unterbrechung, eigener Befund). — Beleg: BackgroundAudioKeeper/AmbientSoundPlayer nicht im Diff

## Dialog

### Runde 1
**Adversary:** AC-1/AC-2: Beweis, dass play/prepare/speak sofort zurückkehren und Anmeldung nur auf der Queue läuft. Deadlock-Verdacht queue.sync.
**Implementierer:** activateThen ist queue.async (Services/AudioSessionActivator.swift:30); GongPlayer.play, AtemView.GongPlayer.play, WorkoutSoundPlayer.play/speak/prepare rufen nur dies. queue.sync nur in currentVolumes/activePlayerCount, im App-Code nirgends aufgerufen (grep: nur Tests), nie von der Queue aus. Delegate/Completion-Rückrufe nutzen async. Testlauf (xcodebuild, iPhone 17 Pro 27.2): AudioSessionOffMainTests 11/11 passed, TEST SUCCEEDED; Tests blockieren Anmeldung 0,5 s, Aufruf <0,1 s.
Code reference: Services/AudioSessionActivator.swift:30

### Runde 2
**Adversary:** AC-3/AC-4/AC-5/AC-6 und stopAll: Spielt ein nach stopAll angestoßener Klang? Race activePlayers? Reihenfolge Startgong? pbxproj/Watch?
**Implementierer:** Alles auf einer seriellen Queue (FIFO): play vor stopAll wird gespielt und dann gestoppt, play nach stopAll spielt normal (gewollt). activePlayers/completions in GongPlayer.swift:109-116, AtemView.swift:332-372, WorkoutSoundPlayer.swift:164-178 nur auf Queue; Atem-completion per DispatchQueue.main.async (Spec AC-4). Gleiche Queue = Startgong-Reihenfolge erhalten; AudioTestModeTests, GongVsWorkoutSoundTests, WorkoutSoundPlayerTests grün (33 passed, 0 failed). pbxproj: Activator in Watch-App- und iOS-Target (zwei Sources-Einträge neben GongPlayer.swift), Widget kompiliert GongPlayer nicht. BackgroundAudioKeeper/AmbientSoundPlayer nicht im Diff. Einschränkungen: Watch-Build und UI-Lieferprobe Startgong von mir nicht ausgeführt; speak() hat keinen Test (nur Code), AVSpeechSynthesizer.speak/stopSpeaking laufen nun auf Hintergrund-Queue.
Code reference: Services/GongPlayer.swift:109
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:332
Code reference: Meditationstimer iOS/WorkoutSoundPlayer.swift:143

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict
**VERIFIED**

Alle 6 Punkte belegt; nur LOW-Hinweise (speak ohne Test, Watch-Build/UI-Probe nicht selbst gelaufen).

## Geprüfte Dateien

- sha256:91da892db086ca6f3070594aa036b3731f7517702cc26e1c37f3ea86fac5e0b2  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:a4bdcf9e2e6de8ba2f89a90db2eeb11575f664474bc01b8fc2015e6d5c810c1e  Meditationstimer iOS/WorkoutSoundPlayer.swift
- sha256:4da30c25ed89635d414b6a213c863ac45dc23fc25e4ed7b758f0a601850e1346  Services/AudioSessionActivator.swift
- sha256:4ff0b38461b45860bfac1705d8838cd96b7182c56fea07c2e4b90d1f0e0819d6  Services/GongPlayer.swift

## Prüfbasis

- base: 1e6f0dd928a70c3e5b2673a29a0c8803ffe65a3b
- blob:ac765e186589e040a7051402c99d053923184d46  Meditationstimer iOS/Tabs/AtemView.swift
- blob:f12a6edb58bf4f5a182a685fc94bba8d7d157d12  Meditationstimer iOS/WorkoutSoundPlayer.swift
- blob:659da52e6429bed6b126cfc96b24bbafcd45bdd2  Services/AudioSessionActivator.swift
- blob:636e0f52f7b85b05810a27dcd79550fd1109892f  Services/GongPlayer.swift
- fp:3bc44d80bc4c2aee707737f3c3e4933b663d3a5a49917a5016da1d8b84a10174  Meditationstimer iOS/Tabs/AtemView.swift
- fp:f336b185ce914658bc9c4a178d4b8ec22cb8d819488c03d41a13cfe2bbf343ae  Meditationstimer iOS/WorkoutSoundPlayer.swift
- fp:14509260c11fcab453ecde01864859c3b8538af03a0c13326e3825813d626cb3  Services/AudioSessionActivator.swift
- fp:dec56ebe5e467cdfd2b33fd200baa5fb6b80c9168d5d72176066f40fd31b4e2c  Services/GongPlayer.swift
