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
