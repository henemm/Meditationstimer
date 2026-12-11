# Adversary Dialog — feat-267-d2-ausloeser
Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
Datum: 2026-12-11 08:07

## Checkliste
- [x] **Input:** Antworten in der App auf Gewohnheiten und Stufenpläne von Claude. (nicht Teil von D2, D1 ausgeliefert; nur auf Rückschritt gesehen: Diff berührt TranscriptBuilder nicht)
- [x] **Output:** Abschrift mit `trackers` und `challenges`; `history` zeigt beides. (nicht Teil von D2, D1 ausgeliefert; nur auf Rückschritt gesehen: Diff berührt TranscriptBuilder nicht)
- [x] **Side effects:** mehr Abgleiche (nach Antworten und Sitzungen statt nur beim Öffnen). Keine neue Berechtigung, keine neuen Einstellungen, keine neue Abhängigkeit, keine Änderung der Tracker-Datenbank.
- [x] **AC-4:** (Auslöser, D2) GIVEN die App ist geöffnet und angemeldet WHEN eine Karte beantwortet, ein Zähler oder eine Stufe eingetragen oder eine Sitzung beendet wird THEN steht der Eintrag ohne Neustart und ohne Wechsel in den Hintergrund am Dienst, belegt durch Abfrage mit Frist von 30 Sekunden.
- [x] **AC-9:** (kein Falsch-Grün, D1 bis D3) GIVEN jede Kette aus AC-3 bis AC-5 WHEN derselbe Vergleich gegen einen absichtlich falschen Erwartungswert läuft THEN schlägt er nachweislich fehl; die Läufe haben keine stille Wiederholung, melden eine feste Testzahl ohne Übersprungene, und die Protokolle des letzten grünen Laufs liegen unter `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/`.
- [x] **AC-14:** (kein verlorener Durchlauf, D2) GIVEN ein Abgleich läuft gerade WHEN in dieser Zeit mehrere Antworten gespeichert werden THEN folgt genau ein weiterer Durchlauf mit allen Antworten; zwei Abschriften in derselben Sekunde tragen aufsteigende Zeitpunkte, sodass der Dienst die spätere nicht verwirft; ein Durchlauf ohne neue Lieferung löst keinen weiteren aus.
- [x] **AC-15:** (antworten und App sofort verlassen, D2) GIVEN eine Antwort wird gegeben WHEN die App unmittelbar danach in den Hintergrund geht THEN fordert sie Hintergrundzeit an und die Antwort steht ohne erneutes Öffnen am Dienst.
- [x] **AC-17:** (feste Testzahl, D2) GIVEN eine ganze Testklasse mit hinterlegtem Soll in `Scripts/kettenprobe.sh` (Rückweg-Klasse) WHEN der Lauf mehr oder weniger Tests ausführt als das Soll THEN endet er rot und nennt Soll und Ist, auch wenn alle gelaufenen Tests grün sind; Klassen ohne hinterlegtes Soll und Einzeltests werden gewertet wie bisher.
- [x] **AC-18:** (Ablehnung reißt nichts mit, D2) GIVEN der Dienst lehnt eine Abschrift mit `trackers` mit 400 ab WHEN der Abgleich läuft THEN sendet die App im selben Durchlauf genau einmal dieselbe Abschrift ohne `trackers` nach, sodass Meditation und Workout ankommen; ins Protokoll kommt nur Status und Grund, nie Inhalt; wird auch die zweite abgelehnt oder trägt die erste keine `trackers`, endet der Durchlauf ohne weiteren Versuch, und andere Fehler (401, 5xx, kein Netz) lösen kein Nachsenden aus.

## Nicht Teil dieses Durchgangs (in D2 NICHT bewiesen)

Die Punkteliste oben führt nur die Kriterien von D2 (AC-4, 9, 14, 15, 17, 18), wie bei #260 mit gemeinsamer Spec. Nach der Prüfung von der Umsetzung so aufgeteilt, nicht vom Prüfer; Verdict und Befunde sind unverändert. Der Prüfer sah zu diesen zwölf Kriterien nur, dass der Diff keinen Rückschritt erkennen lässt und die D1-Tests im Unit-Lauf grün sind. D1: geprüft in `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/adversary-dialog.md`. D3 steht aus, das Issue bleibt bis dahin offen.

- AC-1: Durchgang D1 und D3
- AC-2: Durchgang D1 und D3
- AC-3: Durchgang D1 und D3
- AC-5: Durchgang D1
- AC-6: Durchgang D1
- AC-7: Durchgang D1
- AC-8: Durchgang D1
- AC-10: Durchgang D1 und D3
- AC-11: Durchgang D1 und D3
- AC-12: Durchgang D1
- AC-13: Durchgang D1
- AC-16: Durchgang D3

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
