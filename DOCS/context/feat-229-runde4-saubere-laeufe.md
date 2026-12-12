# Übergabe Runde 4 (#229): Befunde aus Analyse und Spec

Spec: `DOCS/specs/fast/feat-229-runde4-saubere-laeufe.md` (freigegeben, eingefroren, sonst wird das Briefing ungültig).

## AC-44 Zurücksetzen
- `ClaudeWiring.resetTestServiceIfAsked` (`Meditationstimer iOS/Claude/ClaudeWiring.swift:119`, Aufruf `Meditationstimer_iOSApp.swift:39`) leert schon heute die ganze UserDefaults-Domäne, aber nur mit `uitest-service`. Verallgemeinern: Bedingung `debugBuild`, `enable-testing`, `uitest-reset-store`; Schlüsselbund weiter nur bei `usesTestService`. Defaults und Domänenname als Parameter (Vorgabe `.standard` / Bundle-Kennung), damit `ClaudeWiringTests` eine eigene Suite prüfen kann.
- Datenbankdatei: `makeModelContainer` (`Meditationstimer_iOSApp.swift:58`) bleibt.
- Erinnerungen: `SmartReminderEngine` plant beim Start neu und entfernt nicht mehr geplante Mitteilungen selbst.
- Suchstellen im ganzen Bildschirm: `KarteWocheUITests.swift:324` und `:490` (`el(dayLabelId)` → `inCard`), `KarteFrageSkalaUITests.swift:271` (`todaySectionId`; zuerst eigene Karte weg).
- Quelle der Reste „Kreis …“/„Abschn …“: `AtemKreisUITests.swift:24`, `AtemSectionsUITests.swift:27` (nur ein Start je Test, kein Neustart: `uitest-reset-store` darf in die Startargumente).
- Kommentare, die „übersteht `uitest-reset-store`“ sagen, werden falsch: `KetteUITestCase.swift:110`, `:135`, `KetteKarteUITests.swift:513`, `KarteLoeschenErinnerungUITests.swift:20`. Auch `CLAUDE.md` (Startargumente, `run-uitests.sh`).

## AC-45 Wacklig
- Auswertung in `Scripts/lib/uitest-auswertung.sh`, damit der Skripttest sie ohne Simulator laden kann (Muster `Tests/release/test-kettenprobe-auswertung.sh`). Wacklig = derselbe `Test Case '-[Klasse methode]'` mit `failed` und `passed` in einem Aufruf.
- `clean_derived_data` mit zweitem Versuch überschreibt `/tmp/xcuitest_output.log`: Protokoll des ersten Versuchs vorher sichern und mitwerten. `kettenprobe.sh` liest weiter `/tmp/xcuitest_output.log`.

## AC-46 Countdown
- 60 s: Protokoll des roten Laufs (Review-Sitzung, 2026-12-09): Tipp „Trotzdem starten“ 45,63 s, „Wait for … to idle“ 45,94 s, „App animations complete notification not received, will attempt to continue“ 105,97 s. Der zweite Lauf desselben Tages traf die Ruhepause nach 1,7 s und war grün.
- 18 s: eigener Lauf auf fabrikneuem Simulator, 2026-12-10: letzter Tipp 103,2 s, Suche nach `countdown.text` erst 120,2 s.
- Ansatz: Tipps auf „Trotzdem starten“, „Erlauben“, den Bestätigungsknopf des Health-Blatts und `countdown.cancel` über eine Koordinate von `com.apple.springboard` (kein Warten auf Animationen der App); `handleProgramStartHealthPrompts(until:)` reicht `until` an `dismissHealthSheetIfAny(until:)` weiter. Ob der Weg über Springboard die Wartezeit wirklich vermeidet, ist noch NICHT gemessen: zuerst am Protokoll prüfen.
- Lauf auf frischem Gerät: `Scripts/uitest-neuer-simulator.sh -n 5 WorkoutCountdownUITests/testWorkoutProgramStartetErstNachCountdown` (nimmt die Sperren selbst, Simulator `feat229-frisch`, am Ende löschen).
