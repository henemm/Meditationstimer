# #267 Durchgang 2: Auslöser (Auftrag für den Workflow `feat-267-d2-ausloeser`)

Spec (freigegeben, gilt weiter): `DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md`, Durchgang D2. Stand: main af85567, D1 ausgeliefert, Dienst im Betrieb auf e2762eb.

## Zuerst (Pflicht aus der Gegenprüfung des App-Teils, Kommentar vom 10.12.2026 an #267)

1. **N1 Kettenprobe auf dem Hauptstand:** `Scripts/kettenprobe.sh RueckwegGewohnheitenUITests/` auf af85567 oder jünger, bevor App-Code geändert wird. Protokoll mit Commit und `Executed 3 tests, 0 übersprungen, 0 fehlgeschlagen` nach `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/` verschieben (das Skript legt unter `s13-kettenprobe-230/` ab). Es nimmt die Sperren selbst; `KETTE_WARTEN_MIN` hochsetzen, #229 belegt den iMac oft lange.
   Auch die Unit-Reihe auf diesem Rechner steht für den Endstand von D1 aus (bei GitHub auf d0c3683 grün, hier nie gelaufen).
2. **N2 feste Testzahl:** Soll je Klasse in `Scripts/kettenprobe.sh` (RueckwegGewohnheitenUITests genau 3, wächst mit D2 und D3); Abweichung oder Übersprungene = rot; Test in der vorhandenen Prüfung `kettenprobe-auswertung` unter `Tests/release/`. Die eine übersprungene Unit-Prüfung ist laut D1-Prüfung `TrackerSchemaMigrationTests` (Fixture-Erzeuger, `XCTSkip` ohne `TRACKER_FIXTURE_GENERATE`, Bestand vor #267): prüfen und im Issue benennen.
   `Scripts/kettenprobe.sh` gehörte bisher #261 (Workflow `s13-kettenprobe-gewohnheiten-261` auf dem MacBook Pro). Der Tech Lead hat diese Änderung hier ausdrücklich beauftragt: klein halten; an #261 ist sie angesagt, Antwort dort prüfen. Die Bestandsdateien `Kettenprobe*.swift` bleiben tabu.
3. **N3 = neues AC-15 des Tech Lead** (nicht mit Spec-AC-15 verwechseln): Lehnt der Dienst eine Abschrift mit `trackers` ab (400), kommen Meditation und Workout trotzdem an. Vorschlag: im selben Durchlauf einmal ohne `trackers` nachsenden, Grund ins Log (nur Pfad, nie Inhalt), Test in `ClaudeSyncTests`. Stelle: `Meditationstimer iOS/Claude/ClaudeSync.swift`, `run` und Aufruf von `sendTranscript`.

## Danach D2 laut Spec

- Spec-AC-4 (Antwort, Zähler, Stufe, Sitzung stehen binnen 30 s ohne Neustart am Dienst), Spec-AC-14 (genau ein Folgedurchlauf, aufsteigende Zeitpunkte, keine Endlosschleife), Spec-AC-15 (Antwort und sofort verlassen: Hintergrundzeit), AC-9 je Kette.
- Dateien: neu `Claude/ClaudeSyncTrigger.swift`, dazu `ClaudeSync.swift`, `Meditationstimer_iOSApp.swift`. Höchstens 250 Zeilen App-Code.
- Erster roter Test: Kettenprobe mit neuem Inhalt. Erledigt ist ein Punkt erst mit frischem Protokoll, nie mit einer alten `test-run-output.txt`.

## Grenzen (Auftrag des Tech Lead, bei jeder Übergabe weitergeben)

Auto-Modus bis zur Auslieferung. Nur #267, nicht #241. Keine zusätzliche Sitzung außer einer Übergabe. Hennings Geräte nicht anfassen. Beide Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` vor jedem xcodebuild- oder Simulator-Lauf. #267 bleibt nach D2 offen, erst D3 schließt es (Abschlusskommentar je Kriterium, danach eigenen Arbeitsbereich schließen). N4 gehört zu #44, N5 zu #229.

## Kontext (Phase 1, Stand ff42700)

- **Auslöser heute:** nur `.task` beim Start und `scenePhase == .active` (`Meditationstimer_iOSApp.swift:100-104`). Ein Anstoß während eines Durchlaufs endet mit `.busy` und verfällt (`ClaudeSync.run`); `testDoppellaufLiefertBusy` hält das für einfache Aufrufe fest und bleibt gültig.
- **Schreibstellen:** Karten speichern ausdrücklich (`ChallengeTodayCard`), `TrackerManager.logEntry` (Zähler, Stufen, Ja/Nein, Wahrnehmen) verlässt sich auf das selbsttätige Speichern des Hauptkontexts. In D1 überstand ein Stufen-Tipp das Beenden nach gut 1 s, das Speichern läuft also im Testmodus.
- **`ModelContext.didSave`:** laut Apple-DTS ab iOS 18 zuverlässig (App-Mindestversion 18.5), Objekt der Meldung ist der Kontext. Berichte zu iOS 26 widersprüchlich, darum Beleg in Unit-Test und Kettenprobe. Quellen: developer.apple.com/documentation/swiftdata/modelcontext/didsave, developer.apple.com/forums/thread/731378
- **Hintergrundzeit:** `beginBackgroundTask(withName:expirationHandler:)` möglichst vor dem Wechsel in den Hintergrund aufrufen, jedes Begin genau ein End, auch im Ablauf-Handler. Quelle: developer.apple.com/documentation/uikit/extending-your-app-s-background-execution-time
- **Sitzung:** alle vier Arten enden in `SessionDiary.save` → `SessionDiary.didChange`, vor dem Schreiben nach Health (`Services/HealthKitManager.swift`, `logMindfulness`, `logWorkout`).
- **Zeitpunkt:** `generatedAt` hat ganze Sekunden, der Dienst verwirft still alles, was nicht jünger ist (`server/src/transcripts.ts:262-264`, Antwort trotzdem 204).
- **Ablehnung (N3):** der Dienst antwortet auf eine ungültige Abschrift mit 400 ohne Körper; die App kennt den Pfad nicht. Ins Log kommt daher nur „400, ohne trackers nachgesendet“.
- **Risiken:** Schleife, falls ein Durchlauf selbst speichert (nur bei angewendeter Lieferung); zwei Starts beim Öffnen; Tests ohne `uitest-service` müssen still bleiben (`claudeSync` ist dort nil).

## Vorarbeit für die Analyse (Entwurf der Vorgängersitzung, zu prüfen)

- `ClaudeSync.run()` bleibt für einfache Aufrufe wie heute. Neu ein Merker „noch einmal“: Kommt ein Anstoß vom Auslöser während eines Durchlaufs, folgt nach dessen Ende genau einer mehr.
- `generatedAt` = Uhr, mindestens 1 s nach dem letzten gesendeten Wert (nur im Speicher gemerkt). `lastSnapshotAt` behält die echte Uhr, sonst gälte eine Änderung in dieser Sekunde als schon bekannt.
- Neu `ClaudeSyncTrigger`: beobachtet `ModelContext.didSave` (nur Hauptkontext) und `SessionDiary.didChange`, Sammelpause etwa 2 s. Hintergrundzeit schon beim Anstoß anfordern und bis zum Ende des Durchlaufs halten. Start und Rückkehr in den Vordergrund laufen über denselben Weg, damit auch ihr Durchlauf Hintergrundzeit hat. Beim Wechsel in den Hintergrund den Hauptkontext ausdrücklich speichern.
- Zweiter Anstoß nach Health: Meldung aus `Services/HealthKitManager.swift` (vierte Datei, erlaubt) oder nach D3 verschieben, weil in D2 nichts in der Abschrift davon abhängt; in der Analyse entscheiden.
- N3: bei 400 und vorhandenen `trackers` einmal ohne sie neu bauen und senden.
- N2 und N3 als AC-17 und AC-18 in die Spec aufnehmen (Weg phase3_spec, neues Briefing).
- Solange die Kettenprobe N1 läuft oder wartet: `Scripts/kettenprobe.sh` und App-Code nicht ändern.
