# Adversary Dialog — feat-267-d2-ausloeser
Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
Datum: 2026-12-11 08:07

## Checkliste
- [x] **Input:** Antworten in der App auf Gewohnheiten und Stufenpläne von Claude. (nicht Teil von D2, D1 ausgeliefert; nur auf Rückschritt gesehen: Diff berührt TranscriptBuilder nicht)
- [x] **Output:** Abschrift mit `trackers` und `challenges`; `history` zeigt beides. (nicht Teil von D2, D1 ausgeliefert; nur auf Rückschritt gesehen: Diff berührt TranscriptBuilder nicht)
- [x] **Side effects:** mehr Abgleiche (nach Antworten und Sitzungen statt nur beim Öffnen). Keine neue Berechtigung, keine neuen Einstellungen, keine neue Abhängigkeit, keine Änderung der Tracker-Datenbank.
- [ ] **AC-1:** (Abschrift, D1 und D3) GIVEN Gewohnheiten und Stufenpläne von Claude in der App WHEN die App ihre Abschrift baut THEN enthält sie je Gewohnheit Kennung, Name, Herkunft und die Tage nach der Tabelle oben, je Stufenplan Stufen, Starttag, Tagesstatus und Notizen, für Ziel-Stufen und Wochenrhythmus „x von y“; die von der App erzeugten Beispieldateien bestehen die Prüfung des Dienstes, und der Dienst prüft jede neue Regel mit je einem gültigen und einem ungültigen Beispiel. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [ ] **AC-2:** (jede Antwortart, D1 und D3) GIVEN die im Liefer-Schema erlaubten Arten (Skala, Notiz, selbstfüllend, Zähler, Ja/Nein, Stufen, Wahrnehmen, Vermeiden, Impuls, Frage, Ziel) WHEN die Vollständigkeitsprüfung läuft THEN gibt es je Art ein Paar aus Lieferung, Antwort, erwartetem Ausschnitt der Abschrift und erwarteter Zeile im Rückblick, gelesen von App-Test und Dienst-Test; die Liste der Arten kommt aus `felder.json` und dem Liefer-Schema, eine neue Art ohne Paar macht die Prüfung rot. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [ ] **AC-3:** (Kette, D1 und D3) GIVEN der lokal gestartete echte Dienst WHEN Claude über das Werkzeug eine Karte liefert, die App sie abholt und sie in der App beantwortet wird THEN zeigt `history` genau diese Antwort mit Notiz; ebenso zeigt `history` nach drei beantworteten Tagen einer Woche 3 von 3 (D1) und bei einem Stufenplan nach dem letzten Tag alle Tage und `completed` wahr (D3). (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [x] **AC-4:** (Auslöser, D2) GIVEN die App ist geöffnet und angemeldet WHEN eine Karte beantwortet, ein Zähler oder eine Stufe eingetragen oder eine Sitzung beendet wird THEN steht der Eintrag ohne Neustart und ohne Wechsel in den Hintergrund am Dienst, belegt durch Abfrage mit Frist von 30 Sekunden.
- [ ] **AC-5:** (Zurücknehmen und Ändern, D1) GIVEN eine beantwortete Gewohnheit von Claude WHEN Claude sie zurücknimmt THEN fehlen ihr Eintrag und ihre Antworten in der nächsten Abschrift und im Rückblick, die Gewohnheit selbst bleibt in der App und geht als eigener Baustein ohne Antworten mit; WHEN Claude sie stattdessen ändert THEN bleiben alle bisherigen Tage erhalten und der neue Name steht dabei. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [ ] **AC-6:** (nur Antworten auf Claudes Gewohnheiten, D1) GIVEN eigene und eingebaute Gewohnheiten mit Einträgen WHEN die App ihre Abschrift baut THEN stehen dort nur Kennung, Name, Symbol, Art und Einstellungen, nie Einträge; der Dienst lehnt `card` oder `progress` an `own` und `builtin` ab; die versteckten Hilfs-Gewohnheiten der Stufenpläne tauchen nie auf. Begründung: gleiche Regel wie bei Programmen und Meditationen, und Claude braucht die Kennung, um ein Ziel darauf zu setzen. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [ ] **AC-7:** (ältere App und Grenzen, D1) GIVEN eine Abschrift ohne `trackers` und `challenges` WHEN sie am Dienst ankommt THEN wird sie angenommen und alle Antworten bleiben wie bisher, mit leerer Liste `trackers` im Rückblick; mehr als 50 Gewohnheiten, 20 Stufenpläne oder 90 Tage lehnt der Dienst ab, und jede Ablehnung nennt nur den Pfad, nie den Inhalt. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [ ] **AC-8:** (Datum, D1) GIVEN die feste Uhr der App steht auf einem anderen Tag als die echte WHEN eine Karte, ein Stufenplan-Tag oder ein Zähler beantwortet wird THEN tragen Eintrag, Abschrift und Rückblick den Tag der festen Uhr; bei Gewohnheiten mit eigenem Tagesbeginn gehört ein Eintrag vor dieser Stunde zum Vortag. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [x] **AC-9:** (kein Falsch-Grün, D1 bis D3) GIVEN jede Kette aus AC-3 bis AC-5 WHEN derselbe Vergleich gegen einen absichtlich falschen Erwartungswert läuft THEN schlägt er nachweislich fehl; die Läufe haben keine stille Wiederholung, melden eine feste Testzahl ohne Übersprungene, und die Protokolle des letzten grünen Laufs liegen unter `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/`.
- [ ] **AC-10:** (Datenschutz, D1 und D3) GIVEN Einträge mit Auslöser, Ort, Uhrzeit und Notiz an einer Gewohnheit, die keine Karte ist, sowie Minuten aus Health WHEN die App ihre Abschrift baut THEN kommt nichts davon darin vor; hinaus geht nur, was im Abschnitt „Was hinausgeht“ steht, und die Zustimmungsseite sagt das wörtlich wie oben. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [ ] **AC-11:** (eine Einzelheit verdirbt nie alles, D1 und D3) GIVEN ein Name, Symbol, eine Stufe oder ein Stufenplan, den der Dienst ablehnen würde WHEN die App ihre Abschrift baut THEN bereinigt sie diese Einzelheit, ersetzt ein unzulässiges Symbol durch ein neutrales oder lässt nur diesen Eintrag weg; die Abschrift bleibt gültig und Meditation und Workout kommen an. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [ ] **AC-12:** (Größe, D1) GIVEN der größtmögliche Inhalt (50 Gewohnheiten, je 90 Tage mit längster Notiz, dazu 1000 Sitzungen) WHEN die App ihre Abschrift baut THEN bleibt sie unter der Grenze des Dienstes von 256 KiB, indem sie das Tagefenster der Gewohnheiten von 90 auf 30, 7 und zuletzt 0 Tage verkürzt; Sitzungen werden dafür nie gekürzt. Reicht auch das nicht, fehlt `trackers` in dieser Abschrift ganz, damit Meditation und Workout ankommen. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [ ] **AC-13:** (nach Mitternacht, D1) GIVEN es ist in Deutschland 00:30 Uhr und der UTC-Tag noch der Vortag WHEN eine Karte beantwortet und die Abschrift gesendet wird THEN nimmt der Dienst sie an, und der Rückblick ohne Zeitraumangabe zeigt die Antwort unter dem deutschen Tag; ein Tag, der zwei Tage nach dem UTC-Tag liegt, wird abgelehnt. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [x] **AC-14:** (kein verlorener Durchlauf, D2) GIVEN ein Abgleich läuft gerade WHEN in dieser Zeit mehrere Antworten gespeichert werden THEN folgt genau ein weiterer Durchlauf mit allen Antworten; zwei Abschriften in derselben Sekunde tragen aufsteigende Zeitpunkte, sodass der Dienst die spätere nicht verwirft; ein Durchlauf ohne neue Lieferung löst keinen weiteren aus.
- [x] **AC-15:** (antworten und App sofort verlassen, D2) GIVEN eine Antwort wird gegeben WHEN die App unmittelbar danach in den Hintergrund geht THEN fordert sie Hintergrundzeit an und die Antwort steht ohne erneutes Öffnen am Dienst.
- [ ] **AC-16:** (Health nicht lesbar, D3) GIVEN die Minuten aus Health lassen sich nicht lesen WHEN die App ihre Abschrift baut THEN fehlen die betroffenen Summen und der Wochenstand dieser Karte, statt 0 zu melden; alles Übrige kommt an. (nicht Teil von D2, D1/D3; kein Rückschritt im Diff erkennbar, D1-Tests im Unit-Lauf grün)
- [x] **AC-17:** (feste Testzahl, D2) GIVEN eine ganze Testklasse mit hinterlegtem Soll in `Scripts/kettenprobe.sh` (Rückweg-Klasse) WHEN der Lauf mehr oder weniger Tests ausführt als das Soll THEN endet er rot und nennt Soll und Ist, auch wenn alle gelaufenen Tests grün sind; Klassen ohne hinterlegtes Soll und Einzeltests werden gewertet wie bisher.
- [x] **AC-18:** (Ablehnung reißt nichts mit, D2) GIVEN der Dienst lehnt eine Abschrift mit `trackers` mit 400 ab WHEN der Abgleich läuft THEN sendet die App im selben Durchlauf genau einmal dieselbe Abschrift ohne `trackers` nach, sodass Meditation und Workout ankommen; ins Protokoll kommt nur Status und Grund, nie Inhalt; wird auch die zweite abgelehnt oder trägt die erste keine `trackers`, endet der Durchlauf ohne weiteren Versuch, und andere Fehler (401, 5xx, kein Netz) lösen kein Nachsenden aus.

## Dialog

### Runde 1
**Adversary:**
Geprüft gegen Diff und Tests, ohne Lauf (Sperre). Angriffe: Zwei-Läufe-Rennen, verlorener Anstoß während Durchlauf, Stempel-Abschneiden auf ganze Sekunden, Schleife durch eigene Speicherungen, Nachsenden bei 401/5xx/Größe, Testmodus, neue Berechtigungen.
Code reference: Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift:39 (request setzt pending, startet höchstens eine Schleife; drain setzt pending=false vor run, ein Anstoß im Durchlauf ergibt genau einen weiteren; zwischen `while pending` und `loop = nil` kein Suspensionspunkt, also kein verlorener Anstoß) AC-14, AC-4.
Code reference: Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift:50 (enterBackground speichert Offenes und sendet ohne Rest der Sammelpause; Hintergrundzeit beginnt schon in request, nicht erst beim Verlassen) AC-15.
Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:89 (nextStamp: mindestens letzter Stempel plus 1 s, also auch nach Abschneiden auf ganze Sekunden strikt aufsteigend; Zukunftsstempel über 60 s fällt auf die Uhr zurück) AC-14.
Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:77 (nur `rejected(400)` wird gefangen; 401/5xx/kein Netz laufen durch; `bare != first` verhindert Nachsenden, wenn die erste keine trackers trug, auch bei Größenverkürzung; zweite Ablehnung wird weitergeworfen; Protokoll nennt nur Status) AC-18.
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:105 (alle Anstöße über claudeTrigger; ohne uitest-service ist sync nil, also trigger nil, Testmodus still; keine Änderung an Info.plist, Projektdatei oder Tracker-Modell im Diff) Side effects, Implementation Details 6.
Code reference: Scripts/kettenprobe.sh:37 (Soll 7 für RueckwegGewohnheitenUITests; `bash Tests/release/test-kettenprobe-auswertung.sh` lokal: 61 von 61 grün, darunter Soll gleich Zahl der func test in der Datei und Rot bei Ist minus 1 mit Soll und Ist in der Meldung) AC-17.
Ergebnis Runde 1: keine Verletzung gefunden. Skepsis: erste Runde ohne Befund, daher Runde 2 gezielt auf Beleglage und Lücken.
**Implementierer:** (nicht beteiligt, Prüfer liest nur Spec, Diff, Belege)

### Runde 2
**Adversary:**
Belege: green-targeted.txt (Unit 1261 Tests, 1 übersprungen = bekannter TrackerSchemaMigrationTests.testGeneratorSchreibtFixture, 0 Fehler; ClaudeSyncTests 32 grün; Kettenprobe Rückweg „Executed 7 tests, 0 übersprungen, 0 fehlgeschlagen, Code=64 nein, BESTANDEN“). Rot-Belege red-d2-* liegen vor (Test zuerst rot). Die UI-Datei hat genau 7 `func test`, Soll 7 stimmt.
Code reference: LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift:354 (Karte ohne Neustart: leerer Vorzustand geprüft, Frist 30 s in warteAufZeile, App bleibt im Vordergrund, Gegenprobe mit falschem Wert) AC-4, AC-9.
Code reference: LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift:435 (Antworten, Home, `app.state != runningForeground`, danach Abfrage am Dienst ohne Reaktivieren; Zähler und Karte getrennt) AC-15.
Code reference: LeanHealthTimerTests/ClaudeSyncTriggerTests.swift:130 (drei Anstöße im Durchlauf ergeben genau einen weiteren; testKeineSchleife Z.148; Hintergrundzeit Z.165 und vorzeitiges Ablaufen Z.177) AC-14.
Code reference: LeanHealthTimerTests/ClaudeSyncTests.swift:892 (Zeitpunkte steigen in derselben Sekunde; Nachsenden-Tests Z.1002 und Z.1023) AC-14, AC-18.
Code reference: Tests/release/test-kettenprobe-auswertung.sh:148 (Soll und Rot bei Abweichung) AC-17.
F001 und F002 sind die gefundenen Schwächen, keine verletzt ein AC.

Befunde:
Finding F001: Severity LOW, Category anti_pattern. Code reference: LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift:405 und :435 (Sitzungs- und Verlassen-Kette ohne Gegenprobe gegen falschen Erwartungswert; Z.354, :372 haben eine). Spec AC-9 verlangt die Gegenprobe für Ketten aus AC-3 bis AC-5; AC-4/AC-15-Ketten sind wörtlich nicht erfasst, die Sitzungskette vergleicht aber echt (count 1, completed false), die Verlassen-Kette über warteAufZeile mit Frist, die bei falschem Wert rot würde. Abhilfe: je eine XCTAssertNotNil(RueckwegVergleich.abweichung(...)) mit falschem Wert ergänzen.
Finding F002: Severity LOW, Category edge_case. Code reference: Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift:62 (feste Sammelpause von 1 s ab erstem Anstoß, kein Entprellen, kein Mindestabstand). Bei dauerhaft häufigem Speichern liefe etwa jede Sekunde ein Abgleich (claim plus Abschrift). Kein AC verlangt Drosselung, „Side effects“ nennt mehr Abgleiche. Abhilfe: Mindestabstand oder längere Pause, falls Messung Dauerspeichern zeigt (nur 9 `.save()`-Stellen im App-Code, keine offensichtliche Dauerschleife).
Finding F003: Severity LOW, Category edge_case. Code reference: Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift:75 (läuft die Hintergrundzeit mitten im Durchlauf ab, beendet expired die Aufgabe, der Durchlauf läuft weiter ohne Schutz; Antwort kommt dann beim nächsten Öffnen). Nicht testbar ohne Gerät, vom Spec nicht ausgeschlossen.

Confirmations:
Confirmation: AC: AC-4, Code reference: Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift:33, Evidence: didSave des eigenen Containers und SessionDiary.didChange lösen aus; Kette Karte, Zähler und Stufe, Sitzung im grünen UI-Lauf. Status: CONFIRMED
Confirmation: AC: AC-17, Code reference: Scripts/kettenprobe.sh:37, Evidence: Soll 7, Skriptprüfung 61/61. Status: CONFIRMED
**Implementierer:** (nicht beteiligt)

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Befunde F001 bis F003, alle LOW.

Nachtrag der Umsetzung (nicht vom Prüfer): F001 behoben in 5840dcf (Gegenproben für Sitzung und Verlassen). Die geforderte frische Kettenprobe auf 5840dcf: 7 Tests, 0 übersprungen, 0 fehlgeschlagen (`DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/d2-gruen/`).

## Geprüfte Dateien

- sha256:ca18c195f461fcfb58035d3ee180fe38a6b2d6915455bda46f16a4f8f25b5172  LeanHealthTimerTests/ClaudeSyncTests.swift
- sha256:7fd8fc792c5124a23ff0b8af21aff00dc36b25889a6f70f2e1605c3b655b1bb9  LeanHealthTimerTests/ClaudeSyncTriggerTests.swift
- sha256:8d545edfcc1617c053d2f0f19e5fc4677aa381e8ad60f9f70cfcc51082160d63  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- sha256:e28eb8232cb157d25da1976850d92fd1ee4503434b25d792b8bc9f8d93d7c6bd  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:a3d8122f0d42e5de769f0c5414e1a4e0618502bfb3894fad7c46875406818562  Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift
- sha256:9daba9037b4ef882566bcc7ca508dac5ce9abb6c24f75c7c4e1009c16f348153  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:e71c0770cdbb6026d200ef2e8533f6200c1e28789326df8651e4d0ad95911885  Scripts/kettenprobe.sh
- sha256:a2e8140db1a268f0289e94f4edd6edcd98b9989165690bdacbf1bdadee9a91bf  Tests/release/test-kettenprobe-auswertung.sh

## Prüfbasis

- base: ed2c454b8044133a2c883b9e4ce35ba1bcadd265
- blob:ab5e7f836d8f24f764229f0b2946fba00bba5818  LeanHealthTimerTests/ClaudeSyncTests.swift
- blob:54cfe0ae44b5e626352b971cadb28e32c621370c  LeanHealthTimerTests/ClaudeSyncTriggerTests.swift
- blob:06cdde66367866f41a08f5ad059ae343a2802cf1  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- blob:977c7a6aa1ce02daef86ae7ebddd7543b9e6b9fc  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:72f3a516cdff2d862f98708139bb5968625a1f9e  Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift
- blob:d6820b5a96c388859365fcf89c7a328fd42ef89a  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:504613919c4bcb636c01f1217bd789dca4484e95  Scripts/kettenprobe.sh
- blob:c43fee89f6eaef4b93132a343311984f1fe7772c  Tests/release/test-kettenprobe-auswertung.sh
- fp:9e627499586f1e11fe95c8c7bdb7434753e5f722e131e38b8596f31dda0faf00  LeanHealthTimerTests/ClaudeSyncTests.swift
- fp:a5587c64a79050aec69aca719219df85d5e4c85a94f9c5cb2172be4186bd44cd  LeanHealthTimerTests/ClaudeSyncTriggerTests.swift
- fp:946962cc4f43b877ac9f1a65320284e9105b292431f680a5241d321d179f5e14  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- fp:8eed29a384a17f3b765e2516995f09cf55317deaa3a9399e49338732acae2566  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:5da0038b60c93545671fc4eda22b0e100e81bf0de4bf782ffed7dc5673e49cd5  Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift
- fp:a3d1d2fe98def55cfb660a5a12dbe54bbb7fca6196d2999271a45d626349e3b0  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:dbea416703c308942ff5d3ec60858a7b114f366de13e630b255b2ff873d421c0  Scripts/kettenprobe.sh
- fp:7478e77d385298a3eb046a85eb46064fc2784ad1247df30b69dee345023934c3  Tests/release/test-kettenprobe-auswertung.sh

## Geprüfte Dateien

- sha256:ca18c195f461fcfb58035d3ee180fe38a6b2d6915455bda46f16a4f8f25b5172  LeanHealthTimerTests/ClaudeSyncTests.swift
- sha256:7fd8fc792c5124a23ff0b8af21aff00dc36b25889a6f70f2e1605c3b655b1bb9  LeanHealthTimerTests/ClaudeSyncTriggerTests.swift
- sha256:d0bb51c3461ea99d2ccf979aee4e43920a03cd68394a2ed750e079c5f115d8f5  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- sha256:e28eb8232cb157d25da1976850d92fd1ee4503434b25d792b8bc9f8d93d7c6bd  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:a3d8122f0d42e5de769f0c5414e1a4e0618502bfb3894fad7c46875406818562  Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift
- sha256:9daba9037b4ef882566bcc7ca508dac5ce9abb6c24f75c7c4e1009c16f348153  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:e71c0770cdbb6026d200ef2e8533f6200c1e28789326df8651e4d0ad95911885  Scripts/kettenprobe.sh
- sha256:a2e8140db1a268f0289e94f4edd6edcd98b9989165690bdacbf1bdadee9a91bf  Tests/release/test-kettenprobe-auswertung.sh

## Prüfbasis

- base: ed2c454b8044133a2c883b9e4ce35ba1bcadd265
- blob:ab5e7f836d8f24f764229f0b2946fba00bba5818  LeanHealthTimerTests/ClaudeSyncTests.swift
- blob:54cfe0ae44b5e626352b971cadb28e32c621370c  LeanHealthTimerTests/ClaudeSyncTriggerTests.swift
- blob:8f97375a6da814f79ebdc6834b78326f3e04948b  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- blob:977c7a6aa1ce02daef86ae7ebddd7543b9e6b9fc  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:72f3a516cdff2d862f98708139bb5968625a1f9e  Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift
- blob:d6820b5a96c388859365fcf89c7a328fd42ef89a  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:504613919c4bcb636c01f1217bd789dca4484e95  Scripts/kettenprobe.sh
- blob:c43fee89f6eaef4b93132a343311984f1fe7772c  Tests/release/test-kettenprobe-auswertung.sh
- fp:9e627499586f1e11fe95c8c7bdb7434753e5f722e131e38b8596f31dda0faf00  LeanHealthTimerTests/ClaudeSyncTests.swift
- fp:a5587c64a79050aec69aca719219df85d5e4c85a94f9c5cb2172be4186bd44cd  LeanHealthTimerTests/ClaudeSyncTriggerTests.swift
- fp:b88632e67b42a88137045b07694d044243a6a0e816db78f10dc3e356a6c33954  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- fp:8eed29a384a17f3b765e2516995f09cf55317deaa3a9399e49338732acae2566  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:5da0038b60c93545671fc4eda22b0e100e81bf0de4bf782ffed7dc5673e49cd5  Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift
- fp:a3d1d2fe98def55cfb660a5a12dbe54bbb7fca6196d2999271a45d626349e3b0  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:dbea416703c308942ff5d3ec60858a7b114f366de13e630b255b2ff873d421c0  Scripts/kettenprobe.sh
- fp:7478e77d385298a3eb046a85eb46064fc2784ad1247df30b69dee345023934c3  Tests/release/test-kettenprobe-auswertung.sh
