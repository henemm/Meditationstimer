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

## Analysis

**Art:** Feature (Durchgang 2 von 3). Bereich Gewohnheiten, Baustein Rückweg. Von Claude lieferbar: ja, unverändert; neu ist nur, dass Antworten ohne Neustart ankommen. Nichts Sichtbares, keine Produktfrage.

**Grundlage:** Kontext oben, Spec D2, selbst gelesener Code (ClaudeSync, ClaudeWiring, App-Struct, SessionDiary, HealthKitManager, TrackerManager, Kettenprobe, Dienst `putTranscript`). Keine weiteren Teilagenten, weil der Suchraum damit vollständig ist.

### Ursache
Ein Abgleich beginnt nur beim Start und bei `scenePhase == .active`. Fällt ein Anstoß in einen laufenden Durchlauf, verfällt er (`.busy`). Zwei Abschriften derselben Sekunde: der Dienst verwirft die zweite still (`generated_at <`), die App merkt es nicht (204).

### Empfehlung
1. **`Claude/ClaudeSyncTrigger.swift` (neu):** einziger Weg, auf dem die App einen Abgleich anstößt (auch Start und Vordergrund). Beobachtet `ModelContext.didSave` (nur der eigene Container) und `SessionDiary.didChange`. `request(after:)` setzt „offen“; eine Schleife wartet die Sammelpause (1 s, beim Start 0) ab, löscht „offen“, ruft `run()` auf und wiederholt, solange inzwischen ein neuer Anstoß kam. So folgt auf beliebig viele Anstöße genau ein weiterer Durchlauf, und `.busy` kann aus diesem Weg nicht entstehen.
2. **Hintergrundzeit:** Begin beim Anstoß (nicht erst beim Wechsel), genau ein End nach der Schleife oder im Ablauf-Handler. Begin und End werden in den Initialisierer gereicht, damit Tests sie zählen.
3. **Aufsteigende Zeit (`ClaudeSync`):** `generatedAt` = jetzt, mindestens aber eine Sekunde nach der letzten gesendeten Abschrift; gemerkt im Speicher neben `lastSnapshotAt`. `lastSnapshotAt` bleibt die echte Uhrzeit, sonst gälte eine Änderung im selben Augenblick fälschlich als schon gemeldet. Liegt die letzte Abschrift mehr als eine Minute in der Zukunft (Uhr war verstellt), gilt die echte Uhr.
4. **N3 (`ClaudeSync`):** Antwortet der Dienst mit 400 auf eine Abschrift mit `trackers`, im selben Durchlauf genau einmal ohne `trackers` nachsenden; im Log nur Status und Grund, kein Inhalt. Andere Fehler (401, 5xx, offline) bleiben wie heute.
5. **N2 (`Scripts/kettenprobe.sh`):** Soll je Klasse (`soll_tests`: Rückweg 3, mit D2 die neue Zahl); Abweichung ist rot, auch bei sonst grünem Lauf. Klassen ohne Eintrag bleiben wie heute (gehören #261/#262).

### Alternativen (verworfen)
- **Aufruf an jeder Schreibstelle:** leicht zu vergessen, vier bis sechs Dateien; kippt die Festlegung „ein zentraler Auslöser“ der Spec. Rückfall nur, falls die Kettenprobe zeigt, dass Zähler oder Stufen den Beobachter nicht erreichen.
- **Takt alle 30 Sekunden:** einfacher, aber unnötiger Verkehr und kein Schutz beim sofortigen Verlassen.
- **`BGTaskScheduler`:** Zeitpunkt bestimmt das System, hält 30 s nicht ein, neue Berechtigung.

### Abweichung von der Spec
Der „zweite Anstoß nach dem Schreiben nach Health“ (Implementation Details 4) wandert nach D3: In D2 steht nichts in der Abschrift, was davon abhängt; erst die selbstfüllenden Karten und Ziel-Stufen lesen Minuten.

### Umfang und Risiko
| Datei | Art | Zeilen |
|---|---|---|
| `Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift` | CREATE | ca. 75 |
| `Meditationstimer iOS/Claude/ClaudeSync.swift` | MODIFY | ca. 30 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY | ca. 8 |
| `LeanHealthTimerTests/ClaudeSyncTriggerTests.swift` (neu), `ClaudeSyncTests.swift`, `LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift`, `Scripts/kettenprobe.sh`, `Tests/release/test-kettenprobe-auswertung.sh` | Test/Werkzeug | zählt nicht |

Risiko mittel: Endlosschleife (ein Durchlauf, der eine Lieferung anwendet, speichert selbst und stößt einmal nach; danach wird nichts mehr gespeichert, Test dafür) und das selbsttätige Speichern von Zählern und Stufen (Beleg in der Kettenprobe). Kein Dienst-Code, also kein Ausrollen des Dienstes.

### Reihenfolge
N1 (läuft im Hintergrund, App-Code bis dahin unberührt) → Spec fortschreiben → rote Tests → N2, N3, Auslöser → Kettenprobe.

### Stand N1 (10.12.2026, Übergabe)
Läuft losgelöst auf dem iMac: `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/n1-warten.sh RueckwegGewohnheitenUITests/` wartet im Sekundentakt (höchstens 6 h) auf die Sperren von feat-229 und startet dann die Kettenprobe. Ergebnis mit Commit und `EXIT=` in `n1-lauf.txt` daneben; Prozess: `pgrep -fl n1-warten`. Nicht doppelt starten. Bis dahin Tests, App-Code und `Scripts/kettenprobe.sh` nicht ändern (der Lauf baut aus diesem Worktree). Danach die Protokolle aus `DOCS/artifacts/s13-kettenprobe-230/klasse-RueckwegGewohnheitenUITests*` in denselben Ordner verschieben und versionieren (`git add -f`).

## Stand bei der Übergabe an Phase 4 (10.12.2026, 23:45 Uhr MEZ)

- Spec für D2 fortgeschrieben und freigegeben (Auto-Modus, Ampel grün): AC-4, AC-9, AC-14, AC-15, dazu AC-17 (= N2) und AC-18 (= N3). Zweiter Anstoß nach Health gehört zu D3.
- N1 wartet losgelöst auf die Sperren von feat-229 (`n1-warten.sh`, höchstens 6 Stunden ab 23:42 Uhr), Ergebnis in `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/n1-lauf.txt`. Nicht doppelt starten. Bis dort `EXIT=` steht: keine Tests, keinen App-Code und `Scripts/kettenprobe.sh` nicht ändern; Lesen und Planen der Tests ist frei.
- Danach die N1-Belege aus `DOCS/artifacts/s13-kettenprobe-230/klasse-RueckwegGewohnheitenUITests-*` in den eigenen Ordner verschieben und mit dem Commit aus `n1-lauf.txt` nennen.
