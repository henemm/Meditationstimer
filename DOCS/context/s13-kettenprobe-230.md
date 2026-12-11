# Kontext und Analyse: S13 Kettenprobe am lokalen Dienst (#230), Schnitt 1

Stand 2026-12-10, Hauptstand e5b9b26. Maßstab: Issue #230 (AC-1 bis AC-24), Definition of Done D1 bis D14 im Epic #160, Bericht „Review End-to-End“ (2026-12-09).

## Ziel vor Ticket
- Bereich: alle drei; Baustein: die Lieferkette selbst, kein neuer Inhalt. Was es schon gibt: Dienst-Tests (Werkzeug → Lieferung) und UI-Tests (Datei → App). Echter Unterschied: Kein Test verbindet beide über Anmeldung, Abholung und Rückmeldung (H1 im Bericht).
- Sichtbar ändert sich für Henning nichts; deshalb kein Entwurf.

## Befunde (mit Fundstelle)
1. `start()` in `server/src/main.ts` lässt sich ohne Änderung mit eigener Apple-Attrappe starten (`auth.config`, `auth.fetch`, `auth.allowedSubs`), mit eigenem Prüfer für `/mcp` (`oauth.verifier`) und Zusatzrouten (`extraRoutes`). Am Dienst ist kein Produktcode nötig.
2. Die App läuft unter `enable-testing` gegen feste Antworten: `ClaudeWiring.makeAccount` setzt `UITestTransport` und `InMemorySessionStore`; `ClaudeSync.isSilent` schaltet den Abgleich ab; `ClaudeSettingsView.signInWithStandIn` schickt ein festes Token. An genau diesen Stellen muss die Probe den echten Weg öffnen.
3. `ClaudeWiring.serviceURL` lässt http schon heute nur zu localhost/127.0.0.1 und nur im Debug-Bau zu.
4. **Unverschlüsselte Verbindung zum eigenen Rechner (gemessen 2026-12-10, iOS 27.2, Wegwerf-App ohne Eintrag in der Info.plist):** `http://127.0.0.1` und `http://localhost` antworten 200, `http://example.com` scheitert mit -1022. Die Sperre ist also aktiv und nimmt den eigenen Rechner aus; Info.plist bleibt unverändert. (Im Netz nur uneinheitliche Fallberichte, https://developer.apple.com/forums/thread/6205, deshalb gemessen.)
5. Die App holt beim Start und bei jedem Aktivwerden ab (`Meditationstimer_iOSApp.swift`, `.task` und `onChange(scenePhase)`), höchstens 15 Lieferungen je Durchlauf, danach sendet sie die Abschrift (Grundlage von `history`, `overview`, `catalog`, `show`).
6. `uitest-reset-store` löscht nur `uitest.store`; Lieferungen liegen in den UserDefaults (M3 im Bericht). Die Probe braucht einen wirklich leeren Ausgangszustand.
7. Die App meldet ihre Fassung fest als `1,2` (`ServiceClient.claimDelivery`); für AC-7/AC-16 muss die Probe „1“ melden können.
8. Kurze Einheit für „bis zum Ende“: Paar `zusatz-s4-stille-kurz.json` („Kurze Stille“, 80 s). „Zazen 25“ dauert 27 Minuten und eignet sich nur für Start.
9. `server/scripts/test-local.sh` startet schon ein Wegwerf-Postgres und räumt es auf.
10. `Scripts/run-uitests.sh` wiederholt Fehlschläge, außer mit `UITEST_NO_RETRY=1`. Umgebungswerte erreichen den Testläufer mit Vorsatz `TEST_RUNNER_`.
11. Die Sitzung #229 ändert gerade `KetteUITestCase*.swift`, `HealthSheetHelper.swift`, `ReminderL*UITests.swift`, `server/test/kette.ts`. Diese Dateien bleiben unberührt.

## Entscheidung (AC-18): Wie erreicht die App den lokalen Dienst?
**Gewählt:** Debug-Startargument `uitest-service` mit `UITEST_SERVICE_URL` (nur eigener Rechner, nur Debug-Bau, nur zusammen mit `enable-testing`). Die App nutzt dann den echten Netzweg, den echten Schlüsselbund (eigener Eintrag für die Probe), die echte Anmeldung `/auth/apple` und den echten Abgleich. Nur Apples Anmeldefenster wird ersetzt: Der Prüfknopf holt sein Apple-Token von der Apple-Attrappe des lokalen Dienstes, passend zur Nonce der App; der Dienst prüft Unterschrift, Nonce und Code wie im Betrieb.

**Verworfen:**
- *App ohne `enable-testing` starten, Adresse per Info.plist:* Prüfwerte (`testProbe`) fehlen, Apples Anmeldefenster ist im Simulator ohne Konto nicht bedienbar.
- *Sitzungstoken per Startargument einspeisen:* umgeht die Anmeldung, AC-20 verlangt sie.
- *Nachgebauter Server im Test:* genau das, was es schon gibt (`ClaudeSyncTests`).

Keine Entscheidungsvorlage (ADR) kippt; ADR 0002 bleibt.

## Entscheidung: Teil der Prüfungen vor jeder Auslieferung?
UI-Tests laufen nicht auf den Rechnern der automatischen Prüfung (bekannte Grenze). Der Prüfdienst selbst (Anmeldung → Werkzeug → Abholung → Rückmeldung) bekommt einen Dienst-Test und läuft damit bei jeder Auslieferung mit; die volle Kette mit der App ist ein eigener Befehl (`Scripts/kettenprobe.sh`).

## Zuschnitt: vier Runden
| Schnitt | Inhalt | AC |
|---|---|---|
| 1 (dieser, #259) | Aufbau (Prüfdienst, Befehl, App-Anschluss) und Meditation als durchgehende Kette | 1, 2, 8, 18, 19, 20, 23; für Meditation 6/14, 7/16, 10, 15, 22, 24 |
| 2 (#260) | Workout | 3, 11; für Workout 14, 15, 22, 24 |
| 3 (#261) | Gewohnheiten | 4, 12; für Karten 14, 15, 16, 22, 24 |
| 4 (#262) | Erinnerungen, Lesewerkzeuge, Vollständigkeit aller Paare, Abschluss D1 bis D14 | 5, 9, 13, 16 Rest, 17, 21, 24 |

## Betroffene Dateien in Schnitt 1
App (geschätzt 60 bis 90 Zeilen, Grenze 250): `Claude/ClaudeWiring.swift`, `Claude/ClaudeSettingsView.swift`, `Claude/ServiceClient.swift`, `Claude/KeychainSessionStore.swift`, `Meditationstimer_iOSApp.swift` (dazu `ClaudeSync.isSilent`, falls die Weiche nicht im App-Struct sitzt).
Neu: `server/test/kettendienst.ts`, `server/test/kettendienst.test.ts`, `Scripts/kettenprobe.sh`, `LeanHealthTimerUITests/KettenprobeUITestCase.swift`, `LeanHealthTimerUITests/KettenprobeMeditationUITests.swift`, Unit-Tests zur Weiche. Geändert: `server/scripts/test-local.sh` (Befehl als Argument).

## Risiken
- Die Weiche darf nie in den Betrieb geraten: Debug-Bau, nur eigener Rechner, Unit-Tests für beide Grenzen.
- Health-Fenster beim Start einer Sitzung: vorhandene Helfer nutzen.
- Ohne laufenden Prüfdienst überspringen sich die Tests mit klarer Meldung; der Befehl wertet Übersprungenes als Fehlschlag.

## Auftragsgrenzen (Tech Lead, gelten für jede Übergabe)
- Auto-Modus ohne Halt bis zur Auslieferung; ein Schnitt je Runde; höchstens 250 Zeilen App-Code, nie selbst anheben.
- Kein `uitest-claude-apply` in der Probe; Paare nur als `input` und Vergleich.
- Vor jedem xcodebuild- oder Simulator-Lauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, danach freigeben, auch in Teilagenten; Läufe mit Zeitgrenze, nie zwei zugleich. Nimmt `Scripts/kettenprobe.sh` die Sperren selbst, nimmt der Aufrufer sie nicht.
- Bilder per `recordVideo`; Fehlschläge nicht stillschweigend wiederholen (`UITEST_NO_RETRY=1`).
- Dateien der Sitzung #229 nicht umbauen; vor der Auslieferung Hauptstand nachziehen.
- Hennings Geräte tabu. Keine weitere Sitzung außer der Übergabe an sich selbst im Arbeitsbereich w3S; Teilagenten nur Opus oder Sonnet. Freigaben mit Hennings Wort nie selbst setzen.
- Nach dem letzten Schnitt Abschlusskommentar (D1 bis D14) an #230, danach eigenen Arbeitsbereich schließen.

## Entwurf für die Spec von Schnitt 1
- Prüfdienst `server/test/kettendienst.ts`: `start()` aus `main.ts` mit Apple-Attrappe (Muster `server/test/auth.test.ts`, Zeilen 20 bis 85); Zusatzrouten `/test/neu` (neues Konto je Test), `/test/apple?nonce=` (Token und Code), `/test/tool` (echter MCP-Aufruf über HTTP an `/mcp`). `allowedSubs` mit vorab erzeugten Konten.
- `test-local.sh` führt mit Argumenten deren Befehl statt Typprüfung und Tests aus.
- `Scripts/kettenprobe.sh [Klasse/[test]]`: Sperren, Datenbank, Prüfdienst, `run-uitests.sh` mit `UITEST_NO_RETRY=1` und `TEST_RUNNER_KETTE_URL`, Video, Auswertung `Executed N tests` mit N ≥ 1 und 0 übersprungen, Aufräumen.
- App: `uitest-service` (Debug, nur mit `enable-testing`, nur eigener Rechner), eigener Schlüsselbund-Eintrag, `uitest-reset-store` leert dabei auch UserDefaults und diesen Eintrag, `UITEST_SERVICE_FORMATS` für AC-7.
- Netzfehler (AC-23): App gegen einen toten Port starten, danach gegen den richtigen.

## Analysis (Gegenprüfung am Code, 2026-12-10)
Befunde 1 bis 11 am Stand e5b9b26 nachgelesen und bestätigt. Ergänzungen, die in die Spec gehören:
1. **Zwei Stellen bauen die Verbindung:** `ClaudeWiring.makeAccount` (Anmeldung) und `makeClaudeSync` im App-Struct (Abholung) erzeugen je einen eigenen `ServiceClient`. Die Weiche muss an einer gemeinsamen Stelle in `ClaudeWiring` sitzen, sonst ginge die Anmeldung zum lokalen und die Abholung zum echten Dienst. Ein Unit-Test prüft beide.
2. **Ungültige Probe-Adresse:** Fehlt `UITEST_SERVICE_URL` oder zeigt sie auf einen fremden Rechner, gilt das bisherige Stand-in ohne Netz, nie die Betriebsadresse.
3. **Nach dem Anmelden läuft kein Abgleich von selbst;** Auslöser sind nur Start und Aktivwerden. Die Probe holt deshalb nach Anmeldung oder Werkzeugaufruf durch Neustart oder Aktivieren der App ab (Weg wie beim Nutzer, kein Produktfehler).
4. **Neustart:** Inhalte der Meditation liegen in den UserDefaults, Tracker im Datenspeicher; für AC-15 läuft die Probe mit `uitest-disk-store`. `uitest-reset-store` nur beim ersten Start je Test.
5. **Geräte-Kennung** liegt ebenfalls im Schlüsselbund (`DeviceIdentity`); sie darf über die Läufe gleich bleiben, weil jeder Test ein neues Konto hat.
6. **Versteckte Wiederholung:** `run-uitests.sh` startet bei „Code=64“ auch mit `UITEST_NO_RETRY=1` einen zweiten Versuch und löscht dabei DerivedData. `kettenprobe.sh` meldet diesen Fall ausdrücklich im Ergebnis (AC-24).
7. **Uhr und Schlüssel der Apple-Attrappe:** echte Zeit, `auth.fetch` beantwortet Schlüsselabruf und Code-Einlösung; unbekannte Adresse ist ein Fehler, nie ein Durchgriff ins Netz.

**Alternative:** App-Test ohne Simulator-Oberfläche (Unit-Test der Abholung gegen den lokalen Dienst). Billiger und schneller, belegt aber weder Sichtbarkeit noch Ablauf bis zum Ende (AC-2, AC-22); verworfen. Keine ADR kippt.

**Von Claude lieferbar:** ja, unverändert; die Probe beweist es über die ganze Kette.
**Risiko:** mittel (neue Weiche im Debug-Bau, lange Simulatorläufe), Umfang 60 bis 90 Zeilen App-Code.

## Schnittstelle des Prüfdienstes (Festlegung 2026-12-10, gilt für Dienst-Test, Skript, App und UI-Tests)
- `server/test/kettendienst.ts` exportiert `startKettendienst({ databaseUrl, port?, now? }): Promise<{ url, ready, close }>`; als Programm (`import.meta.main`) liest es `DATABASE_URL` und `PORT` (0 = frei), schreibt nach `ready` genau eine Zeile `KETTE_URL=http://127.0.0.1:<port>` nach stdout, endet auf SIGTERM mit 0.
- `POST /test/neu` → `{"konto":"<sub>"}` (jedes Mal ein anderes aus der vorab erzeugten Menge).
- `GET /test/apple?konto=<sub>&nonce=<SHA-256-Hex, Rückgabe von AccountState.beginSignIn()>` → `{"identityToken":"…","code":"…"}`; unbekanntes Konto 404. Der Code ist an das Konto gebunden und wird nur von der Attrappe eingelöst.
- `GET /test/konto?konto=<sub>` → `{"sitzungen":<n>}` (Beleg der Anmeldung, AC-18).
- `POST /test/tool` `{"konto","name","arguments"}` → `{"isError":bool,"text":"…","data":<JSON oder null>}`; echter MCP-Client über HTTP an `/mcp` mit Prüf-Token; unbekanntes oder nie angemeldetes Konto 404.
- App-Start: Argumente `enable-testing`, `uitest-service`, `uitest-disk-store`, beim ersten Start `uitest-reset-store`; Umgebung `UITEST_SERVICE_URL`, `UITEST_SERVICE_ACCOUNT`, `UITEST_SERVICE_FORMATS` (Vorgabe `1,2`).
- Testläufer: `KETTE_URL` (gesetzt über `TEST_RUNNER_KETTE_URL`).
- App-Namen für die Unit-Tests: `ClaudeWiring.usesTestService(arguments:environment:debugBuild:) -> Bool` (wahr nur mit beiden Argumenten, Debug-Bau und gültiger Adresse), `ClaudeWiring.makeClient(info:arguments:environment:debugBuild:) -> ServiceClient`, `ServiceClient.formats: String` (Vorgabe `"1,2"`), `KeychainSessionStore.probeEntry` und `init(operations:entry:)`, `ClaudeWiring.makeSync(account:arguments:environment:…) -> ClaudeSync?` nur, falls der Bau des Abgleichs sonst nicht prüfbar ist.
- Zusätzliche Signaturen aus `ClaudeWiringTests.swift`: `makeAccount(info:arguments:environment:defaults:debugBuild:)` (`environment` mit Vorgabe), `makeSync(account:info:arguments:environment:debugBuild:) -> ClaudeSync?` (`@MainActor`, `trackerGateway` mit Vorgabe; der App-Struct nutzt genau diese Funktion), `ServiceClient(baseURL:transport:formats:)`; `AccountState`, `ClaudeSync` und `KeychainSessionStore` behalten Client bzw. Eintrag als gespeicherte Eigenschaft (Tests lesen per `Mirror`); `enable-testing` mit ungültiger Adresse oder `debugBuild: false` → `UITestTransport`.
- Offen nach dem roten Lauf prüfen: AC-7-Test verlangt in `note` nur „Fassung 2“ (der volle Wortlaut steht im Dienst-Test).

## Stand nach der roten Phase (2026-12-10, 09:15 Uhr MEZ)
- Rot: 3 Dienst-Tests (`note`), `ClaudeWiringTests` (übersetzt nicht, Weiche fehlt), alle 10 UI-Tests (`sitzungen` = 0: Anmeldung erreicht den Prüfdienst nicht). Nachweise `docs/artifacts/s13-kettenprobe-230/test-red-*.txt`.
- `Scripts/kettenprobe.sh` lief echt durch (Aufbau, Video, Auswertung, Aufräumen). Offen: Das Video ist zu groß (171 MB für 11 Minuten, Grenze der Ablage 100 MB); das Skript muss es nach dem Lauf verkleinern (ffmpeg, wenn vorhanden, sonst `avconvert`) oder auf je Test einen kurzen Teil begrenzen.
- Der Lauf braucht etwa 60 s je App-Start mit Health-Abfrage; für den grünen Lauf Zeitgrenze prüfen (90 Minuten Vorgabe).

## Schnitt 2 (#260): Stand für die Umsetzung (2026-12-10)
Spec `docs/specs/fast/feat-260-kettenprobe-workout.md` ist automatisch freigegeben, Workflow `s13-kettenprobe-workout-260`, Fast Track. Noch nichts umgesetzt. Auftragsgrenzen oben gelten; Arbeitsbereich ist jetzt der von #260 statt w3S.
- **Hilfen:** `KettenprobeUITestCase` (anmelden, liefere, holeAb, gelesen, werkzeug, pruefeWartet, warteAufAngenommen, starte). `roundLabel` der Basis gehört zur Meditation (`atem.session.roundLabel`); für Workout eigene Elemente. Muster für Karte, Info-Blatt, Start und Ende: `KetteWorkoutUITests.swift` (private Funktionen, dort nicht ändern).
- **Kennungen:** Karte `workout.programRow.<Name>.(start|info|symbol|edit)`; Training `workout.training.(roundLabel|exerciseCounter|exerciseName|repsCount|doneButton|sideLabel|switchLabel|close)`; Übungsblatt `workout.programInfo.exerciseInfo.0`, `exerciseDetail.effect`; `workout.effort.skip`. Workout ist Reiter 1. Rundenzeile bei Teilen: enthält den Teilnamen und endet auf „r / n“.
- **Ablauf:** „Fertig“ ist 1 s gesperrt; Seitenwechsel 5 s; nach dem Ende Schlussgong, dann ggf. Hinweis „Nicht in Health gespeichert“ (`acknowledgeWriteFailedAlertIfAny`) oder Anstrengungsblatt. Einheiten ab mehr als 3 s zählen fürs Tagebuch.
- **Start:** `handleProgramStartHealthPrompts()`, danach `dismissHealthSheetIfAny(until: Rundenzeile)`. „Schultern kurz“ dauert nur 4 s + 2 s: der erste Durchgang kann hinter der Health-Abfrage ungesehen enden (`startShortProgram` startet dann ein zweites Mal); die Zahl der Einheiten im Rückblick danach richten, nicht fest auf 1.
- **Eigene Übung:** `exercise_define` und `program_create` bei beendeter App nacheinander, dann einmal abholen; der Dienst kennt auch wartende Übungen.
- **Skript:** `STANDARD_NAME`/`STANDARD_FILTER` in `kettenprobe.sh` je Klasse ableiten; Muster für Prüfungen ohne Simulator: `Tests/release/test-kettenprobe-auswertung.sh` (lädt das Skript per `.`).

## Nachträge aus der Gegenprüfung von #259 (Tech Lead, 2026-12-10)
Quelle: Kommentar 7582854580 an #259, Urteil „bestanden mit Nachträgen“.
1. (#260, #261) Je Bereich mindestens ein Lauf bis zum Schluss mit Bild **nach** dem Ende.
2. (#260) Protokolle des letzten grünen Laufs liegen im Repo, der Kommentar verweist darauf.
3. (#262) Der Abschluss nennt alle Abkürzungen der Probe (Apples Anmeldefenster, Anmeldung von Claude an `/mcp`, https und Betriebsadresse, Sperrbildschirm nur über Konsolenkennung) mit Verbleib je Punkt in #241.
4. (#262) Zwei volle Läufe hintereinander als Beleg der Wiederholbarkeit (AC-9).
5. (#262, #241) `note` für ältere Apps wirkt im Betrieb erst nach dem Ausrollen des Dienstes; beim Ausrollen prüfen.

## Schnitt 2 (#260): Stand für Validierung und Auslieferung (2026-12-10, 13:10 Uhr MEZ)
- **Fertig:** 4 Tests in `KettenprobeWorkoutUITests`; `kettenprobe.sh` ohne Angabe fährt alle Klassen; Lauf 1 4/4, Lauf 2 auf 4629831 über alle Bereiche 10/10 und 4/4 (`docs/artifacts/s13-kettenprobe-workout-260/lauf2-alle.txt`); Gegenprobe (13 statt 12) rot wie erwartet (`gegenprobe*.`); Unit-Suite 1212, 0 Fehler, 1 übersprungen; Adversary VERIFIED, 2 Runden. Hauptstand war bei der Fahrt enthalten; nur bei neuem App- oder Dienst-Code im Hauptstand neu fahren.
- **App-Fund, behoben:** Pause im Programm zeigte „Up next“ statt „Als Nächstes“ (`Text` mit String-Variable); Test `WorkoutPauseTextUITests` rot, dann grün. Verwandter Fund (angehaltenes Training, fest deutscher Text) steht als Kommentar an #91.
- **Adversary F001 bis F006** (alle LOW/INFO): belassen, im Abschlusskommentar mit Verbleib nennen. F001/F004 bei nächster Änderung am Skript mitnehmen.
- **Abschlusskommentar #260:** D1 bis D14 einzeln (Muster: Kommentar 7582714088 an #259), Bilder `docs/artifacts/s13-kettenprobe-230/kettenprobe-workout-bilder.png` (Karte, Übung, 12×, Pause, Seitenwechsel, Hinweis nach dem Ende, Liste nach dem Schließen, nach dem Neustart) und Video über feste Commit-Adresse. Grenze nennen: Im Simulator ohne Health-Freigabe erscheint „Nicht in Health gespeichert“, der Rückblick kommt aus dem Tagebuch der App.
- **Für #261:** Vor dem Bild nach dem Ende kurz warten; im Lauf 2 ist es mitten im Übergang aufgenommen (unscharf).

## Nachträge aus der Gegenprüfung von #260 (Tech Lead, 2026-12-10)
1. (#261) Vor jedem Bild auf den ruhenden Zustand warten; das Schlussbild von #260 war im Übergang.
2. (#261) Auch für Gewohnheiten eine Einheit bis zum Ende mit Bild danach und Rückweg: Ändern, Zurücknehmen, Ablehnung.
3. (#262) Ältere App mit Workout-Lieferung; Abholversuch bei nicht erreichbarem Dienst; Restfelder der Übung und zwei Zusatz-Paare; feste Mindestzahl an Tests je Klasse.

## Schnitt 3 (#261): Befunde am Code (2026-12-10, Stand 3de4b7e)
1. **Lücke im Rückblick:** `TranscriptBuilder.build` sendet weder Gewohnheiten noch Challenges. `history.challenges` ist in der echten Kette immer leer, `show`/`catalog` kennen Karten nicht; für Antworten gibt es im Schema kein Feld. AC-15 „history zeigt die gefüllte Karte“ ist heute nicht erfüllbar (geplante Runde „63-7 Abschrift“, #63 offen). In #261 nicht gebaut, als Befund geführt. PO-Entscheidung 2026-12-10: eigener Schritt #267 (läuft auf dem iMac, eigene Testdateien); #261 baut es nicht ein, verweist im Abschluss darauf und wertet diesen Teil von AC-15/AC-22 nicht als erfüllt. Spec von Henning am 2026-12-10 freigegeben.
2. **App-Uhr:** Antworten auf Skala, Notiz, Frage-Tag, Haken und Zähler tragen die echte Zeit, nur Impuls-Tage (Blatt) und Stufen-Knöpfe die App-Uhr. Mehrtägige Verläufe also nur über Impuls-Stufenplan oder eingespielte Sitzungen.
3. **startDate:** „+1“ ist ein Platzhalter der Paare; der Dienst nimmt nur `JJJJ-MM-TT` (UTC-Tag der Lieferung −1 bis +30). Der Test ersetzt genau diese Angabe, auch in `update.input.fields`.
4. **Ziel meditation/workout** füllt sich nur über Health; `starte()` lehnt Health ab. Für diese Fälle Freigabe zurücksetzen, erlauben, danach wieder zurücksetzen (Muster `KetteUITestCase.start`).
5. **Fassung 1** bleiben die fünf `zusatz-s6-bestand-*` und `s3`; alles andere verlangt Fassung 2.
6. **Vermeiden:** Der Rückfall steht nur im Kalender-Tagesblatt (`dayDetail.habitValue.<uuid>` = `filled`), nicht in der Zeile.
7. Erreicht heißt `challengeWeekLine_card-<itemId>` = `n/n`; das Ende einer Challenge zeigt `challengeClosingText` am Tag danach, zwei Tage danach ist die Karte weg.
8. **App-Fehler gefunden und behoben:** `TrackerManager.logEntry` speicherte nicht; ein Eintrag aus der Gewohnheiten-Liste ging verloren, wenn die App im Vordergrund endete. Jetzt speichert `logEntry` sofort (Ausnahme `save: false` für `CardAnswerWriter`, das selbst speichert und zurücknimmt).
9. **Nebenbefund, nicht behoben:** Im Tagesblatt heißt die mitgelieferte Gewohnheit „Mood“ statt „Stimmung“ (`DayDetailSheet.swift:457` zeigt den Namen unübersetzt).
10. **Für #262:** `kettenprobe.sh` soll vor dem Lauf die Größe von `PRBPosterExtensionDataStore` prüfen (am 2026-12-10 7,8 GB, PosterBoard-Absturzschleife) und den Simulator ab etwa 2 GB leeren.
11. **Hauptstand e2762eb (#267 D1):** Der Dienst nimmt jetzt Antworten und Stände der Gewohnheiten an und zeigt sie im Rückblick; die App schickt sie noch nicht. Die Probe prüft weiter nur die Sitzung in `history`.

## Schnitt 3 (#261): Ergebnis und Übergabe an Schnitt 4 (2026-12-11)
- **Fertig:** 9 Tests in `KettenprobeGewohnheitenUITests` (die Spec nennt 8, dazu kam `testAC22_TageswechselUmMitternacht`); Gewohnheiten 9, Workout 4, Meditation 10 auf e257182 ohne Wiederholung grün.
- **Uhr:** Alle Gewohnheiten-Tests laufen mit gestellter App-Uhr, nur `testAC04_15_22` mit echter (Health-Sitzung). Der Tageswechsel bei offener App ist nicht abgedeckt, nur über einen Neustart.
- **Rückblick der Karten** (AC-15/AC-22 für Gewohnheiten) gehört zu #267.
- **Rücknahme:** `item_withdraw` nimmt die Karte aus „Heute“, die Gewohnheit bleibt mit ihrem Verlauf (Vertrag, „Ändern und Zurücknehmen“).
- **Für #262:** #267 baut in `Scripts/kettenprobe.sh` eine feste Testzahl je Klasse ein (Zweig `feat/267-d2-ausloeser`); vor eigenen Änderungen am Skript den Hauptstand nachziehen und sich abstimmen. Bilder direkt nach dem Klassenlauf exportieren, Xcode räumt alte xcresult-Bündel schnell weg. Zwischen den Klassen eine Lücke lassen, der Rechner wird geteilt. `Tests/release/test-*-umfang.sh` früherer Tickets sind auf fremden Zweigen erwartbar rot.

## Schnitt 4 (#262): Befunde und Plan (2026-12-11, Stand 9cf33b1)
Workflow `s13-kettenprobe-abschluss-262`, Fast Track. Auftragsgrenzen oben gelten; nach dem Abschluss #230 schließen, S14 #241 nicht starten, Tech Lead (rippling-doodling-badger-f1) eine Zeile schicken, eigenen Arbeitsbereich schließen.
1. **Offen waren 34 von 58 Paaren** (19 Erinnerungen, 15 Inhalte). Vollständigkeit wird zur Laufzeit belegt: Der Test liest das Verzeichnis `Contracts/deliveries/vertrag/` und liefert jedes Paar; ein neues Paar fährt ohne Änderung mit, ein unbekanntes Werkzeug ist rot.
2. **Grenzen des Dienstes:** höchstens sechs Erinnerungen von Claude und zwei neue Gewohnheiten zugleich, die App holt höchstens 15 Lieferungen je Durchlauf. Deshalb Gruppen mit je neuem Konto.
3. **Ziele ohne eigenes Paar:** „Eine Minute atmen“, „Abendruhe 12“ und „Abendruhe 6“ stehen nur als `delivery.items[0]` in Erinnerungs-Paaren. Der Test liefert sie mit `breath_create` aus genau diesen Feldern (ohne `kind`, `itemId`, `revision`).
4. **M2:** `forms` für Erinnerungen und der Vertrag sagen nicht, woher die Zielkennung kommt (nur die Feldbeschreibung von `reminder_create`). Wird ergänzt (Dienst-Text, erst roter Dienst-Test).
5. **Erinnerung antippen:** einmal als echte Mitteilung des Systems (Uhrzeit kurz nach dem Start, Tipp auf das Banner), sonst mit `uitest-reminder-tap` und dem Ziel, das die App beim System angemeldet hat (`reminder.diag.pending`).
6. **Feste Testzahl:** mit der Sitzung #267 abgestimmt (2026-12-11, „einverstanden“): #262 baut `soll_tests` samt Auswertung und Prüfung, #267 ergänzt danach nur die Zeile für `RueckwegGewohnheitenUITests`. Als eigenen kleinen Schritt zuerst ausliefern.
7. **Laufzeiten bisher:** Meditation 28, Gewohnheiten 39, Workout 25 Minuten; zwei volle Läufe brauchen mit den neuen Klassen gut vier Stunden.
8. **Nachträge aus der Gegenprüfung von #261 (Kommentar an #262, 2026-12-11), als Kriterien übernommen:** N1 Wächter als Prüfskript, der die Paare des Vertrags mit den geprobten vergleicht; N2 feste Sollzahl je Klasse samt Gegenprobe „eine Prüfung weniger → rot“; N3 Verfahren der Gegenproben im Repo, auf alle Proben ausgedehnt; N4 Löschen und Anlegen überstehen sofortiges Beenden (`Services/TrackerManager.swift:26-33`, `CustomTrackerSheet.swift:400`), App-Änderung nur bei roter Probe.
9. **Verfahren für N3:** Der Prüfdienst verfälscht auf Wunsch (`KETTE_GEGENPROBE=1`) jeden Werkzeugaufruf vor dem Dienst (Texte, Sekunden, Wiederholungen, Minuten, Uhrzeit; nie Namen und Kennungen). Jede Probe, die gelieferte Inhalte vergleicht, muss dann rot sein; was grün bleibt, braucht einen Grund in der Liste.

### Übergabe an die Umsetzung von #262 (2026-12-11)
Spec `docs/specs/fast/feat-262-kettenprobe-abschluss.md` automatisch freigegeben, noch kein Code. Nachgelesen am Stand 9cf33b1:
- **Erinnerungen in der Probe starten:** Argumente `uitest-notifications-diag` (fragt das Mitteilungsrecht an und plant), `uitest-reminders-list`, `-smartRemindersEnabled YES`; Abfrage im Systemfenster: `springboard.alerts`, zweiter Knopf. Der Schalter in den Einstellungen ist gesperrt, bis Mitteilungen, Hintergrundaktualisierung und Health erlaubt sind (AC-5: `app.allowAllHealthSheets` wie `erlaubeHealth()` in der Gewohnheiten-Probe, dann Schalter antippen). Ohne Schalter plant die App gelieferte Erinnerungen nicht; als Grenze im Abschluss nennen.
- **Diagnose:** Einstellungen → `settings.smartReminders` → Element `reminder.diag.pending`; Zeilenform in CLAUDE.md. Ziel `meditation` wird als `target=breath:<id>` angemeldet. Rahmen: `reminder.highlight.<rowId>`, rowId = Kennung, bei Karten `card-<Kennung>`. Muster zum Lesen (Datei tabu, nur abschreiben): `ReminderLieferungUITests.swift` Zeilen 224 bis 375 und 447 bis 480.
- **Erledigt:** Atem und Programm: Sitzung im Fenster Auslösezeit minus `lookbackHours` bis Auslösezeit; Karte: Eintrag am Kalendertag. Heute erledigt → `next` liegt sieben Tage später. Alles nach Geräteuhr, keine gestellte App-Uhr.
- **Grenzen des Dienstes:** höchstens sechs aktive Erinnerungen (wartende Rücknahme zählt nicht mit); „zwei Gewohnheiten“ ist nur ein Hinweis in `overview.messages`, keine Sperre.
- **Lesewerkzeuge:** `overview` → `counts` je Art `{builtin, own, claude}`, `waiting`, `activeClaudeReminders`; `catalog` → `items`; `show` → `kind`, `item`, `pending`; `forms` → `forms.<art>.{note, fields}`, Arten exercise, program, breath, reminder, challenge, tracker, withdrawal; `wish_report` → `wishId`, steht nur in der Tabelle `wishes`.
- **Übungsfelder:** `exerciseDetail.(category|effect|instructions|notes)`, Hinweis `workout.training.hint`; `nameEn` ersetzt `name` nur bei englischer Sprache (`workout.training.exerciseName`).
- **Löschen:** `atem.editor.delete|deleteConfirm`, `workout.setEditor.delete|deleteConfirm`, Karte `challengeMenuDelete_<id>` und `challengeDeleteConfirm_<id>`, Gewohnheit über `trackerEditButton` (dort noch ohne Kennung am Löschen-Knopf). Beide Löschwege der App rufen schon `modelContext.save()` auf (`TrackerEditorSheet.swift:497`, `ChallengeTodayCard.swift:321`); offen ist nur `CustomTrackerSheet.swift:400` (Anlegen). N4 also zuerst prüfen, nicht vorab ändern.
- **Simulator-Speicher:** `~/Library/Developer/CoreSimulator/Devices/<UDID>/data/Library/Application Support/PRBPosterExtensionDataStore`, am 2026-12-11 1,5 GB.
- **`Tests/release/*.sh` laufen nicht in der automatischen Prüfung**, nur von Hand; neue Testdateien in die Liste von `test-234-sprache.sh` eintragen. Dort darf das Wort für den Einspeiseweg auch in Kommentaren nicht stehen.
- **An den Tech Lead:** Feste Testzahl möglichst früh ausliefern, weil #267 (iMac, w6F) darauf aufsetzt.

### Funde der Proben Erinnerungen und Paare (2026-12-11, nicht behoben, Entscheidung beim PO)
1. **Erinnerungsschalter auf frischem Gerät gesperrt:** `SmartRemindersView.swift:58` sperrt den Schalter, bis alle Rechte da sind; die App fragt nach Mitteilungen aber erst nach dem Umlegen (`:60-63`, `:295`). Am Code belegt, nicht nachgestellt. Die Probe löst die Frage über `uitest-notifications-diag` aus; AC-5 belegt den Weg nach einer Neuinstallation also nicht (Abkürzung, gehört in den Abschlusskommentar).
2. **30-Tage-Plan macht „Heute“ breiter als der Bildschirm:** Die Punktereihe (`ChallengeTodayCard.swift:390-395`) bricht nicht um. Beleg: `kettenprobe-paare-bilder.png`, obere Reihe, 6. Bild.
3. **Falscher Text bei Erinnerungen an eine Karte:** „Schlaf-Check“ zeigt „… keine Meditation“ (`SmartReminder.description` kennt nur Meditation, Workout, NoAlc). Beleg: dieselbe Tafel, 3. Bild.
4. **AC-17, Erinnerungen fehlen in der Abschrift:** Die Form ist freigegeben (`openspec/specs/integrations/claude-erinnerung.md`, Abschnitt 3), der Dienst nimmt sie an, die App schickte sie nie. #267 hatte sie ausdrücklich hierher verwiesen; in #262 ergänzt (`ReminderTranscript.swift`). Stufenpläne meldet die App seit #267 D3 (932e7cd); die Probe prüft sie in `show` und `overview` (Lesen-Klasse, 63094035). Selbstfüllende Karten folgen mit #267 D4.

### Vorgabe Tech Lead (2026-12-11, nach 11:47 MEZ)
- #267 D2 ist auf main (0a2602d), D3 folgt. Die zwei vollen Läufe auf 0017996 nicht neu beginnen, zu Ende bringen, im Abschluss den Stand nennen, ausliefern.
- #230 bleibt offen, bis ein vollständiger Lauf aller Klassen (heute sieben) auf dem gemeinsamen Endstand nach #262 und #267 D3 grün ist; Bescheid kommt vom Tech Lead. Derselbe Lauf ist Eingangsbedingung von S14 (#241).

### Volle Läufe auf 0017996 (2026-12-11): Lauf 1 grün (40/40), Lauf 2 rot (39/40)
- Rot: `KettenprobePaareUITests/testAC09_Meditationen`, „s4-zazen-25.json: Info-Knopf fehlt“. Kein App-Fehler: Das Video zeigt „Zazen 25“ ganz unten, der Info-Knopf liegt unter der Reiterleiste. `scrollTo` (`KetteMeditationHilfe.swift:273`) wischt dann mit vollem Schwung nach oben, überspringt die Zeile und sucht nur in eine Richtung weiter bis zum Listenende. Ob es trifft, hängt vom Schwung ab, deshalb nur im zweiten Lauf.
- Folge: Helfer der Probe robust machen, Hauptstand (#267 D2) zusammenführen, danach zwei neue volle Läufe hintereinander (AC-9b).
- Absprache mit dem Tech Lead (2026-12-11, gegen 17 Uhr MEZ): Mit den zwei neuen Durchgängen auf #267 D3 warten, längstens bis 19:30 Uhr MEZ, sonst ohne D3 starten. Laufen beide auf dem Stand mit D3 über alle Klassen einschließlich Rückweg (`RueckwegGewohnheitenUITests`), zählen sie zugleich als Abschlusslauf von #230. Zwischen den Klassen Sperren kurz freigeben (Restock).


### Reparatur und D3 (2026-12-11, gegen 19 Uhr MEZ)
- Roll-Helfer: `override func scrollTo` in `KettenprobeUITestCase.swift` (cd620ce0), dosierte Schritte mit `.slow`, sucht in beide Richtungen; rot/grün in `docs/artifacts/s13-kettenprobe-abschluss-262/test-red-scroll.txt` und `green-scroll.txt`; `testAC09_Meditationen` dreimal grün.
- #267 D3 zusammengeführt (6b09100c): `reminders` geht auch ohne Gewohnheiten und in der Nachsendung nach 400 mit; bei Platzmangel fallen zuerst Gewohnheiten und Pläne (mit `shortened`), erst danach die Erinnerungen.
- `kettenprobe.sh` wartet `KETTE_LUECKE_S` (60 s) zwischen zwei Klassen, damit andere Projekte die Sperren bekommen (9f6b53aa). `RueckwegGewohnheitenUITests` (8) läuft nur mit Angabe; die vollen Durchgänge hängen sie ausdrücklich an.
- Tech Lead: #267 bekommt noch D4 (selbstfüllende Karten, ändert App-Code). Die zwei Durchgänge gelten für #262; ob sie zugleich Abschlusslauf von #230 sind, entscheidet der Tech Lead nach D4. #230 nur auf seinen Bescheid schließen.
- Geänderte Erinnerungen lösen kein eigenes Senden aus, sie gehen beim nächsten Anlass mit (App-Start, Vordergrund). Nicht gebaut.
