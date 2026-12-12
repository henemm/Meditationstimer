# Kontext: #267 D5b – Anstoß nach Einheiten von der Uhr, Abschluss von #267

Workflow `feat-267-d5b-uhr`, Zweig `feat/267-d5b-uhr` von main fb4a94d (D5 = PR #280). Letzter Durchgang von #267.

## Ziel vor Ticket (ADR 0002)

- **Bereich:** Gewohnheiten (selbstfüllende Karten mit Minuten-Ziel), Quelle Meditation auf der Uhr.
- **Baustein:** Rückweg (Abschrift der App an den Dienst), Auslöser des Abgleichs.
- **Was die App schon kann:** Der Auslöser `ClaudeSyncTrigger` startet einen Abgleich nach `.healthSessionSaved`. Die App sendet diese Meldung über `HealthKitManager.announcing` nach jedem Schreiben einer eigenen Einheit (D4). Seit D5 kommt sie auch nach `.claudeStoreDidChange` („Challenge beenden“).
- **Was fehlt:** Einheiten von der Uhr schreibt `PhoneMindfulnessReceiver.saveMindful` direkt per `HKHealthStore.save`, ohne Meldung. Eine Stille-Einheit auf der Uhr füllt eine selbstfüllende Karte, aber der Rückblick erfährt es erst beim nächsten anderen Anstoß. Das ist ein echter Unterschied, keine Kosmetik: Spec AC-21, Implementation Details 7 („Die Uhr meldet `.healthSessionSaved` nach erfolgreichem Speichern einer Einheit, nur bei Erfolg“).
- **Von Claude lieferbar:** ja. Die selbstfüllende Karte kommt als Lieferung (D4), D5b ändert nur den Anstoß.

## Betroffene Stellen

| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/PhoneMindfulnessReceiver.swift` | einzige App-Datei: Schreiber per Protokoll `MindfulSampleSaving` einspeisen, Meldung nach Erfolg auf `center`, `activate: false` für Tests |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift:17` | `let receiver = PhoneMindfulnessReceiver()`. Mit Vorgabewerten bleibt der Aufruf unverändert |
| `Services/HealthKitManager.swift:41-52` | Name `.healthSessionSaved` und der Helfer `announcing` (Muster: erst schreiben, dann genau einmal melden) |
| `Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift:33` | beobachtet die Meldung schon auf `NotificationCenter.default`, auch von fremden Threads (`onMain`) |
| `LeanHealthTimerTests/` | neue Testdatei aus den geparkten Tests `DOCS/artifacts/feat-267-d5-abgebrochen/uhr-tests-d5b.swift.txt` (3 Tests). Helfer `warte`/`ruhe` sind in den Nachbardateien privat und müssen in die neue Datei. Der `deinit` der Zählhilfe entfernt den Beobachter vom falschen Center und muss `center` nutzen |

Schnittstelle aus den geparkten Tests: `protocol MindfulSampleSaving { func save(_:withCompletion:) }`, `extension HKHealthStore: MindfulSampleSaving {}`, `init(saver:center:activate:)`, `saveMindful(start:end:)` nicht mehr privat.

## Risiken

- Health antwortet auf einem fremden Thread. Die Meldung kommt dann von dort, und der Auslöser verlagert sie selbst auf den Hauptthread (in D4 belegt). Der Fremd-Thread-Test für `.claudeStoreDidChange` wurde in D5 entfernt, weil er in CI die Test-Host-App blockierte. Die neuen Tests posten auf ein **eigenes** `NotificationCenter`, nicht auf `.default`. Damit erreicht die Meldung die Reiter der Test-Host-App nicht, und der CI-Befund wiederholt sich nicht.
- Mit `activate: false` darf weder `WCSession` noch die Health-Freigabe berührt werden, sonst würden Unit-Tests Systemdialoge oder die Uhr-Verbindung auslösen.
- Kettenprobe: Die Uhr ist im Simulator nicht koppelbar. Der Anstoß nach der Uhr ist nur durch Unit-Tests belegt, und der Abschlusskommentar nennt das als Grenze.

## Abschlussaufgaben nach D5b (Tech Lead, Gegenprüfung D5a)

1. Voller Lauf auf dem Endstand: ganze App-Unit-Suite und Dienst-Suite mit „Executed N“, Zahl der Übersprungenen und Stand-Zeile mit SHA in jedem Protokoll. Dazu alle Kettenprobe-Klassen, die Rückweg-Klasse mit der neuen Sollzahl (12). Rohprotokolle per `git add -f` ins Repo.
2. Abschlusskommentar an #267 mit Beleg je AC-1 bis AC-26 und den Grenzen: F004, F005, Health verweigert, entfernter Fremd-Thread-Test (die Annahme „Hauptthread“ stützt sich nur auf D4), Beenden offline nicht in der Kette, Reihenfolge Dienst vor App (eine neue App an einem alten Dienst zeigt keine Stufenpläne im Rückblick), Uhr nur Unit-belegt.
3. Testzahl: Der Commit von D5 nennt 1368, das Protokoll `test-run-output.txt` sagt „Executed 1366 tests, with 1 test skipped“. Einer der zwei fehlenden Tests ist der entfernte Fremd-Thread-Test (4a63cae, nach dem Lauf mit 1368). Der zweite wird im vollen Lauf über die Testlisten geklärt.
4. Offene Haken der Spec-Testliste (Zeilen 253–281, alle `[ ]`) nach den Belegen auf `[x]` setzen.
5. Zusatz, kein Hindernis: `ClaudeStore.endChallenge` (`Models/ClaudeStore.swift:149-160`) schreibt `ended` = heute, sobald heute ≥ `startDate` ist, ohne Prüfung auf den letzten Tag des Plans. Ist der Plan regulär abgelaufen und die Karte noch zu beenden, käme ein `ended` nach dem letzten Tag. Der Werkzeugtext (`server/src/mcp.ts:151`) sagt „vorzeitig“, und der Dienst lehnt nur `ended` > `generatedAt` + 1 ab. In der Analyse wird geprüft, ob die Karte nach dem letzten Tag noch ein „Beenden“ anbietet und was der Dienst dann zeigt.

## Analysis

Analyse 2026-12-12 (frische Sitzung nach Übergabe von w7K). Alle betroffenen Stellen gelesen, kein weiterer Abhängiger: `PhoneMindfulnessReceiver` wird nur in `Meditationstimer_iOSApp.swift:17` mit `()` gebaut, nicht im Uhr-Target, `MindfulSampleSaving` gibt es noch nicht.

### Art und Umfang

Feature-Rest (AC-21, Spec-Tabelle Zeile D5b). Die Spec deckt D5b schon ab („Die Uhr meldet `.healthSessionSaved` nach erfolgreichem Speichern, nur bei Erfolg“); in Phase 3 kommen nur die drei Unit-Tests in die Testliste, keine neue Anforderung.

### Ansatz (Empfehlung)

In `PhoneMindfulnessReceiver.swift`:
1. `protocol MindfulSampleSaving { func save(_:withCompletion:) }` plus `extension HKHealthStore: MindfulSampleSaving {}`.
2. `init(saver: MindfulSampleSaving = HKHealthStore(), center: NotificationCenter = .default, activate: Bool = true)`; `activate: false` überspringt `activateWCSession()` und `requestHealthAuthorization()`. Die Freigabe-Anfrage braucht `HKHealthStore`; sie läuft über einen eigenen `HKHealthStore()` nur bei `activate`, damit der Schreiber nur `save` kennen muss.
3. `saveMindful(start:end:)` intern statt privat; im Abschluss `if success { center.post(name: .healthSessionSaved, object: nil) }`. Nur bei `success == true`, unabhängig vom Fehlerobjekt.
Aufruf in der App bleibt unverändert (Vorgabewerte). Geschätzt +20/-5 Zeilen App-Code.

Tests: neue Datei `LeanHealthTimerTests/PhoneMindfulnessReceiverD5bTests.swift` aus den geparkten Tests, mit zwei Korrekturen: `deinit` entfernt den Beobachter von `center` (nicht `.default`), und eigene private Helfer `warte`/`ruhe`. Alle drei posten auf ein eigenes `NotificationCenter` (CI-Befund D5).

### Alternativen

- **Über `HealthKitManager.announcing` schreiben:** gleiche Meldung über den einen gemeinsamen Weg aus D4. Verworfen: `announcing` ist async und postet immer auf `.default`; die Tests müssten dann auf `.default` posten, genau das blockierte in D5 die Test-Host-App in CI. Würde kippen, wenn `announcing` ein Center annimmt (dann zwei Dateien statt einer).
- **Uhr schreibt selbst nach Health, iPhone liest per Beobachter-Abfrage (`HKObserverQuery`):** würde alle fremden Einheiten (auch anderer Apps) erfassen. Verworfen: neue Berechtigungen/Hintergrund-Lieferung, weit über den Umfang; ADR 0002 verlangt das nicht.

### Risiken

- Health antwortet auf fremdem Thread; `ClaudeSyncTrigger` verlagert selbst auf den Hauptthread (in D4 belegt). In den Tests erreicht die Meldung über ein eigenes Center die App nicht.
- Uhr im Simulator nicht koppelbar → Anstoß nach Uhr nur Unit-belegt (Grenze im Abschluss).
- Risiko gesamt: niedrig (eine Datei, Aufruf unverändert, Verhalten nur um eine Meldung erweitert).

### Zusatzfrage `ClaudeStore.endChallenge` bei abgelaufenem Plan

Geprüft am Code: Einziger Aufrufer ist der Bestätigungsdialog in `ChallengeTodayCard.swift:306`. Das Menü `endMenu` steht nur bei `phase != .closing` (Zeile 257); nach dem letzten Tag liefert `ChallengeTodayItem` nur noch am Folgetag `.closing` (ohne Menü), danach gar keine Karte (Zeile 71). „Beenden“ ist also nur bis einschließlich zum letzten Tag erreichbar, `ended` liegt nie nach dem letzten Tag. Vor Beginn (`.upcoming`) speichert `endChallenge` nichts (`ended >= startDate`). Grenzfall: Beenden am letzten Tag selbst ergibt `ended` = letzter Tag; das ist vorzeitig im Sinne des Werkzeugtexts (Tag nicht abgeschlossen). Kein Befund, kein Code nötig; Ergebnis kommt in den Abschlusskommentar.

### Abschluss nach D5b

Wie oben unter „Abschlussaufgaben“ (voller Lauf, Grenzen-Kommentar, 1366/1368, Haken der Testliste), danach Zeile an den Tech Lead (wC:p3Q) und #267 schließen.
