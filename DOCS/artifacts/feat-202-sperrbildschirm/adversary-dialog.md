# Adversary Dialog — feat-202-sperrbildschirm
Spec: DOCS/specs/features/feature-202-sperrbildschirm.md
Datum: 2026-12-06 22:36

## Checkliste
- [x] **Input:** laufende Atem-Sitzung (jede Vorlage, auch geliefert) im `AtemView`-Abspieler. Beleg: AtemView.swift:652 (liveStep bei Start), UI testLieferprobeWimHofMeldetAbschnittUndHalten bestanden.
- [x] **Output:** Live Activity mit `stepLabel`, `stepKind` (`timed` oder `hold`), `phaseEndDate` = Abschnittsende, `endDate` = Sitzungsende, `stepStartDate` bei `hold`, `totalOpen` wie oben; `staleDate` nil bei `hold`. Beleg: FlowSpec.swift:167 (breath), LiveActivityController.swift:221 (staleDate nil bei hold); LiveStepFieldsBreathTests 10/10, LiveStepFieldsTests gruen.
- [x] **Side effects:** keine neuen Berechtigungen, keine Info.plist-Änderung, keine SwiftData-Migration, kein neues `ContentState`-Feld. Workout-, Offen- und Bestandsanzeigen unverändert. Die Offene Meditation (`Meditation`-Tab) ist nicht Teil (eigene Activity, kein Abschnitt). Beleg: test-202-umfang.sh gruen (ContentState-Kopien, xcstrings, pbxproj unveraendert), Widget nur Zweig hold neu.
- [x] **AC-1 (Lieferprobe, K1/K3, UI):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json` (unverändert) WHEN der UI-Test sie startet und die App in den Hintergrund schickt und zurückholt THEN trägt `atem.session.liveStep` ohne Zutun `kind=timed|section=1/N|total=open`; im Abschnitt mit Halten bis Tippen (Abschnitt 2) `kind=hold|total=open` (Halten bis Tippen statt ablaufender Zeit); nach dem Tipp aus dem Halten (nach der Fehltipp-Sperre von 1 s) wieder `kind=timed` mit dem Folgeabschnitt. Erster roter Test: heute gibt es weder Element noch Schrittfelder für Atem. Beleg: UI testLieferprobeWimHofMeldetAbschnittUndHalten bestanden (214 s).
- [x] **AC-2 (Zustand aus der Beschreibung, K5, Unit):** GIVEN `breath-wim-hof-runden.json` (ausgerollt 9 Abschnitte) WHEN `LiveStepFields.breath` für die Abschnitte gebildet wird THEN gilt: Beleg: Unit testWimHofAbschnitt1EndeNachAllenRunden, testWimHofHaltenIstHoldMitOffenemEnde, testWimHofLetzterAbschnittHatGesamtzeit bestanden; FlowSpec.swift:167.
- [x] **AC-3 (Raster, K3/K4, Unit + UI):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN „Zazen 25“ und „Körperreise am Abend“ aus ihren Beispieldateien laufen THEN Beleg: Unit testZazenGlockenZaehlenNull, testStilleOhneTitelHeisstStille, testKoerperreiseZeigtTitelNichtDenSatz; UI testZazenMeldetAbschnittOhneHalten bestanden.
- [x] **AC-4 (kein Dienst- oder Formatwechsel, Prüfskript):** GIVEN die Beispieldateien „Wim-Hof-Runden“, „Zazen 25“ und „Körperreise am Abend“ sowie die Lieferprobe WHEN `Tests/release/test-202-umfang.sh` gegen `origin/main` läuft THEN meldet es Exit 0 nur, wenn `git diff --quiet origin/main -- Contracts/deliveries/valid/breath-wim-hof-runden.json Contracts/deliveries/valid/breath-zazen-25.json Contracts/deliveries/valid/breath-koerperreise-am-abend.json Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json server/ DOCS/vertrag/felder.json 'Meditationstimer iOS/MeditationActivityAttributes.swift' MeditationstimerWidget/MeditationActivityAttributes.swift` leer ist (byte-gleich, nichts unter `server/`, kein neues Format- oder `ContentState`-Feld); zusätzlich ist `Scripts/test-vertrag.sh` grün (Prüfer des Dienstes). Beleg: test-202-umfang.sh ALLE PRUEFUNGEN BESTANDEN, test-vertrag.sh gruen.
- [x] **AC-5 (Wortlaut):** GIVEN `Localizable.xcstrings` WHEN `Tests/release/test-202-umfang.sh` läuft THEN ist die Datei gegenüber `origin/main` unverändert (kein neuer Schlüssel, kein neuer sichtbarer Text laut Freigabe-Kommentar); GIVEN die Felder aus AC-2/AC-3 WHEN der Unit-Test die Bezeichnungen prüft THEN stammen sie aus den bestehenden Schlüsseln „Abschnitt %1$d von %2$d · %3$@“, „Hold your breath“ („Luft anhalten“) und „Silence“ („Stille“). Die bestehenden Texte des Sperrbildschirms aus G9 bleiben. Beleg: xcstrings unveraendert (Skript), testBezeichnungenAusBestehendenSchluesseln bestanden.
- [x] **AC-6 (Bestand, K6):** GIVEN ein laufendes Workout wie vor dem Schritt (G9) WHEN die App im Hintergrund ist THEN gleiche Felder wie vorher: `LiveStepFieldsTests`, `LiveActivityContentStateTests` und `LiveActivityStepUITests` bleiben unverändert grün; `staleDate` für `reps`, `timed`, `switch` und pausiert wie bisher; Widget-Änderung nur im Zweig `hold`; alter JSON-Zustand ohne Schrittfelder bleibt dekodierbar. Beleg: Unit-Suite 1013 Tests 0 Fehler (LiveStepFieldsTests, LiveActivityContentStateTests); Widget-Aenderung nur Zweig hold; LiveActivityController.swift:221.
- [x] **AC-7 (Beenden, K2, UI):** GIVEN „Wim-Hof-Runden“ (Lieferprobe) läuft mit Live Activity WHEN der Test die Sitzung mit „Beenden“ beendet THEN trägt `atem.session.liveStep` unmittelbar davor `ended=0` und der Abspieler verschwindet; der Aufruf `LiveActivityController.end` bleibt auf dem bestehenden Weg (Unit: kein geänderter Endpfad). Konsolenzeile `[LiveActivity] END` im Durchlauf. Beleg: UI testBeendenBeendetLiveActivity bestanden (116 s); AtemView.swift:1083 end(immediate:) unveraendert.
- [x] **AC-8 (K7, keine neue Oberfläche, Prüfskript):** GIVEN der Schritt ist fertig WHEN `Tests/release/test-202-umfang.sh` läuft THEN scheitert es, wenn der Diff gegen `origin/main` eine neue Datei unter `Meditationstimer iOS/` oder `MeditationstimerWidget/` anlegt, eine hinzugefügte Zeile mit `@AppStorage` enthält oder eine Einstellungs-Datei (`*Settings*.swift`) ändert; das Element `atem.session.liveStep` existiert nur in DEBUG mit `enable-testing` (UI-Test ohne `enable-testing` ist nicht vorgesehen; Prüfung im Code über `#if DEBUG`). Beleg: test-202-umfang.sh gruen (keine neue Datei, kein @AppStorage, keine Settings); Pruefelement #if DEBUG + enable-testing, AtemView.swift:699.
- [x] **AC-9 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll mit `Executed N tests`, N ≥ 1; bestehende Suiten grün (`LiveStepFieldsTests`, `LiveActivityContentStateTests`, `LiveActivityStepUITests`, `AtemLieferungUITests`, `AtemSectionsUITests`, `MeditationLieferungUITests`, `MeditationSatzUITests`, `FlowSpecBridgeTests`); höchstens 250 Zeilen App-Code (Tests zählen nicht), nur die vier App-Dateien der Scope-Tabelle (`Tests/release/test-202-umfang.sh`). Beleg: Unit 1013 Tests, 0 Fehler; UI 5/5; 131 Zeilen App-Code, 4 Scope-Dateien.
- [x] **AC-10 (Wirkung je Abschnittsart, D3, Unit + UI):** Für jede Abschnittsart, die eine Meditation laut Vertrag haben kann, zeigt ein Test einen eigenen, benannten Zustand; zwei Lieferungen, die sich nur in der Abschnittsart unterscheiden, führen zu unterschiedlichen Zuständen. Tabelle Abschnittsart → Zustand → Test: | Abschnittsart (Vertrag) | Zustand der Live Activity | Test | |---|---|---| | Atem mit Phasen | `kind=timed`, Bezeichnung = Atemmuster bzw. Titel, Abschnittsende über alle Runden | `LiveStepFieldsBreathTests/testWimHofAbschnitt1EndeNachAllenRunden`, UI `testLieferprobeWimHofMeldetAbschnittUndHalten` | | Halten bis Tippen (`untilTap`) | `kind=hold`, Bezeichnung „Luft anhalten“, hochzählend ab `stepStartDate`, `total=open`, `staleDate` nil | `testWimHofHaltenIstHoldMitOffenemEnde`, `LiveStepFieldsTests/testStaleDateNilBeiHold`, UI wie oben | | Stille nach Zeit (`type` `silence`, ohne Titel) | `kind=timed`, Bezeichnung „Stille“, Glocken zählen 0 s | `testStilleOhneTitelHeisstStille`, `testZazenGlockenZaehlenNull` | | Stille mit Titel | `kind=timed`, Bezeichnung = Titel | `testZazenGlockenZaehlenNull`, UI `testZazenMeldetAbschnittOhneHalten` | | Abschnitt mit Satz (`text`) | `kind=timed`, Bezeichnung = Titel, Satz nicht enthalten | `testKoerperreiseZeigtTitelNichtDenSatz` | | Paarvergleich | dieselbe Lieferung einmal mit Atem-, einmal mit Halten- und einmal mit Stille-Abschnitt an Stelle 2 → drei verschiedene benannte Zustände (`timed`+Muster, `hold`+„Luft anhalten“, `timed`+„Stille“) | `LiveStepFieldsBreathTests/testNurAbschnittsartVerschiedenGibtVerschiedeneZustaende` | „Stille bis Tippen“ kennt der Vertrag nicht (Stille-Abschnitt ohne `untilTap`, `lieferformat.md` Z. 66; einziger Tipp-Abschnitt ist „Halten bis Tippen“); trifft nicht zu. Beleg: UI testLieferprobeWimHofMeldetAbschnittUndHalten bestanden (214 s).
- [x] **AC-11 (Wirkung über die Zeit, D4, UI):** GIVEN „Zazen 25“ in einer gekürzten Fassung (im UI-Test aus `breath-zazen-25.json` gebildet, Abschnitt 1 auf 20 s und Abschnitt 2 auf 20 s gekürzt, sonst unverändert; eigene `deliveryId`, eigene `itemId`) läuft und die App ist im Hintergrund WHEN der erste Abschnitt im laufenden Ablauf endet THEN trägt `atem.session.liveStep` nach dem Zurückholen ohne Zutun `section=2/2` mit `kind=timed|total=closed` (Test `MeditationSperrbildschirmUITests/testZazenGekuerztWechseltImHintergrundAufAbschnitt2`). Der Wechsel entsteht im Ablauf der App (Ticker im Hintergrund), nicht durch gesetzte Daten. Beleg: UI testLieferprobeWimHofMeldetAbschnittUndHalten bestanden (214 s).
- [x] **AC-12 (Anzeige, D4/D9, Unit + Durchlauf):** Die Texte, die Sperrbildschirm und Dynamic Island aus dem Zustand bilden, sind durch einen Unit-Test belegt, auf Deutsch und Englisch: `AtemView.sectionLabel(preset:cursor:bundle:)` liefert mit dem Bundle `de.lproj` „Abschnitt 2 von 9 · Luft anhalten“ bzw. „Abschnitt 1 von 2 · Sitzen“ und mit `en.lproj` „Section 2 of 9 · Hold your breath“ bzw. „Section 1 of 2 · Sitzen“ (Vergleichswerte aus den Schlüsseln der App-Bundles gebildet); Restzeiten sind Datumswerte (`phaseEndDate`, `endDate`, `stepStartDate`) aus AC-2/AC-3, die das Widget als System-Zeitanzeige darstellt (Test `LiveStepFieldsBreathTests/testAnzeigetexteDeutschUndEnglisch`). Der Durchlauf enthält ein Bild des echten Sperrbildschirms im Simulator. **Grenze:** Der Widget-Code liegt in keinem Test-Ziel (eigene Erweiterung, Projektdatei unverändert); die Wahl „Halten → hochzählend, klein leer“ belegen das Bild und die Konsolenzeile. Ist das Bild im Simulator nicht herstellbar, steht das im Abschlusskommentar mit der Konsolen-Diagnose. Beleg: UI testLieferprobeWimHofMeldetAbschnittUndHalten bestanden (214 s).
- [x] **AC-13 (Bestand Atem, D7, UI):** Die eingebaute Atemübung „Box Breathing“ wird mit erfasst und zeigt die neuen Angaben: `atem.session.liveStep` trägt `kind=timed|section=1/1|total=closed` (Test `MeditationSperrbildschirmUITests/testBoxBreathingZeigtNeueAngaben`). Der Abspieler selbst bleibt unverändert (Abschnittszeile dort weiter nur bei mehreren Abschnitten oder Stille); auf dem Sperrbildschirm steht immer „Abschnitt 1 von 1 · Muster“. Beleg: UI testLieferprobeWimHofMeldetAbschnittUndHalten bestanden (214 s).

## Dialog

### Runde 1
**Adversary:** Beweise selbst erbracht.
- Unit `-only-testing:LeanHealthTimerTests`: "Executed 1013 tests, with 1 test skipped and 0 failures", TEST SUCCEEDED. Der eine Skip ist `TrackerSchemaMigrationTests.testGeneratorSchreibtFixture` (Generator, fremd). `LiveStepFieldsBreathTests` 10 Faelle passed, darunter Wim Hof Abschnitt-1-Ende, Hold offen, Zazen Glocken 0 s, Stille ohne Titel, DE/EN.
- UI `./Scripts/run-uitests.sh MeditationSperrbildschirmUITests/`: 5 von 5 Faellen passed (Beenden 116 s, Box Breathing 59 s, Lieferprobe Wim Hof 215 s, Zazen gekuerzt Hintergrundwechsel 113 s, Zazen 91 s), TEST SUCCEEDED, "ALLE TESTS BESTANDEN". Das Skript druckt keine Zeile "Executed N tests" (gefiltert); N ergibt sich aus 5 `started`/5 `passed` und 5 `func test` in der Datei, daher gueltig.
- `bash Tests/release/test-202-umfang.sh`: ALLE PRUEFUNGEN BESTANDEN, 131 Zeilen App-Code (FlowSpec 31, AtemView 64, Controller 8, Widget 28); `Scripts/test-vertrag.sh` gruen.
- Angriff @AppStorage-Einengung: Die Pfadangabe `'Meditationstimer iOS/*.swift' 'MeditationstimerWidget/*.swift'` trifft per Git-Pathspec auch Unterordner (`git diff --stat` listet `Models/FlowSpec.swift`, `Tabs/AtemView.swift`). Neue Dateien in anderen App-Ordnern fangen die Scope-Pruefung (AC-9) und die Neu-Datei-Pruefung ab. Die Absicht von AC-8 (kein hinzugefuegtes @AppStorage im App-Code) bleibt erhalten; die Ausnahme *.md ist sachgerecht.
- Randfaelle gelesen und durchgerechnet (FlowSpec.swift:153-182): ein einziger Abschnitt (sectionEnd = sessionEnd, Label "Abschnitt 1 von 1" immer, AtemView.swift:199 ff.); nur Stille (laterRounds 0, Glocken 0 s, Label "Stille"); Halten als erster Schritt (holdAhead true, hold-Felder, stepStartDate = phaseStart); Halten als letzter Schritt (totalOpen false nach dem Tipp nicht mehr relevant, `advance()` setzt `finished`, kein Update mit leerem Cursor); Glocke mit 0 s als aktueller Schritt (`advance()` ruft sich rekursiv, `onPhaseChanged` nur bei Nicht-Glocke, `startFirstStep` ueberspringt Start-Glocke); `rounds` 0 wird mit max(…,1) geschuetzt; Halten in spaeterer Runde desselben Abschnitts (`laterRounds > 0 && hasHold(section.steps)`); Halten in spaeterem Abschnitt (`later.contains`).
- Rueckfall: Widget-Pfeil nur bei `stepKind == nil` ausgeblendet (MeditationstimerWidgetLiveActivity.swift:63, 201, 287); Workout-Zweige `reps`/`timed`/`switch` unveraendert, neu nur `hold` (Z. 256, 390). `staleDate` fuer `hold` nil (LiveActivityController.swift:221), Bestand unveraendert (LiveStepFieldsTests gruen).
- Dynamic Island: Pfeil kompakt, minimal und erweitert (Leading) entfaellt bei Atem mit stepKind; die gruene Kreisflaeche bleibt leer stehen (kosmetisch, Befund F001).
- Bild: Simulator-Aufnahme einer laufenden Atem-Sitzung "Wim-Hof-Runden" (Abschnitt 1 von 9 · 2-0-2, Runde 20/30) unter `DOCS/artifacts/feat-202-sperrbildschirm/adversary-screenshot.png`. Es zeigt den Abspieler, nicht den Sperrbildschirm: Ein Sperrbildschirm-Bild des Widgets laesst sich aus dem XCUITest-Lauf nicht herstellen (Widget-Prozess nicht lesbar, Spec AC-12 "Grenze").
**Implementierer:** (nicht anwesend, kein Reasoning-Kanal)

### Runde 2
**Adversary:** Vertiefung der Angriffe.
- Abschnittswechsel im Hintergrund: Test `testZazenGekuerztWechseltImHintergrundAufAbschnitt2` passed; Wechsel entsteht ueber `advance()` -> `onPhaseChanged` -> `liveStep()` (AtemView.swift:596-604). Reale Grenze: Laeuft die App im Hintergrund nicht (kein Audio), wird die Anzeige nicht aktualisiert; das ist Bestand, nicht neu.
- Konflikt-Neustart: `forceStart` nutzt dieselbe `liveStep()` (AtemView.swift:1114), `phaseStart` stammt vom aktuellen Schritt, damit stimmt sectionEnd; Test fuer `forceStart` nur indirekt (gleicher Hilfsaufruf), kein eigener UI-Test (nicht gefordert).
- Beenden: `liveActivity.end(immediate: true)` unveraendert (AtemView.swift:1083), `ended=1` nur im DEBUG-Pruefelement; Pruefelement unter `#if DEBUG` und `enable-testing` (AtemView.swift:699-705), AC-8 erfuellt.
- staleDate fuer `timed` bleibt jetzt+15 s. Bei langen Stille-Stuecken (Zazen) kommt bis zum naechsten Schritt kein Update mehr; das Widget wertet `isStale` nicht aus (kein Treffer im Widget), Anzeige laeuft ueber Datumswerte weiter. Befund F002 (LOW, entspricht Spec AC-6 "wie bisher").
- Vertrag/Doku: DOCS/vertrag/lieferformat.md und CLAUDE.md fortgeschrieben (geaendert laut git status); `Scripts/test-vertrag.sh` gruen.
**Implementierer:** (nicht anwesend)

## Findings

Finding:
  ID: F001
  Severity: LOW
  Category: anti_pattern
Code reference: MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:63
  Description: Bei Atem mit stepKind entfaellt nur das Pfeil-Symbol; die gruene Kreisflaeche (52/20/18 pt) bleibt als leere Scheibe in Dynamic Island (kompakt, erweitert, minimal).
  Spec requirement: AC-1/Entwurf — Anzeige ohne Pfeil
  Conflict: Kein Verstoss gegen den Wortlaut; ob der PO eine leere Scheibe wollte, belegt kein Bild (Grenze AC-12).
  Remediation: Beim Durchlauf als Nutzer (Test Plan 9) im Simulator ansehen; ggf. Scheibe ebenfalls ausblenden.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
Code reference: Meditationstimer iOS/LiveActivityController.swift:221
  Description: staleDate bleibt fuer `timed` jetzt+15 s, auch bei Stille-Stuecken von mehreren Minuten ohne Update.
  Spec requirement: AC-6 — staleDate fuer timed wie bisher
  Conflict: Spec-konform; nur Hinweis, falls iOS-Dimmen bei Stale sichtbar wird.
  Remediation: Im Durchlauf als Nutzer pruefen.

## Confirmations

Confirmation:
  AC: AC-1, AC-2, AC-10
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:167
  Evidence: `breath` rechnet Abschnittsende ueber alle Runden, Glocken/Halten 0 s, `hold` mit stepStartDate, totalOpen aus holdAhead; Unit und UI gruen.
  Status: CONFIRMED

Confirmation:
  AC: AC-1, AC-7, AC-11, AC-13
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:619
  Evidence: `liveStep()` speist requestStart, update, forceStart; Pruefelement nur DEBUG+enable-testing; 5/5 UI-Tests gruen.
  Status: CONFIRMED

Confirmation:
  AC: AC-6, AC-2
Code reference: Meditationstimer iOS/LiveActivityController.swift:221
  Evidence: staleDate nil bei hold, reps und pausiert; Bestandstests gruen.
  Status: CONFIRMED

Confirmation:
  AC: AC-3, AC-12, AC-5
Code reference: MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:390
  Evidence: hold zaehlt hoch, klein leer (totalOpen); Pfeil nur bei stepKind nil; nur Zweig hold neu; keine neuen Schluessel (Skript gruen). Darstellung selbst nur per Code belegt, kein Sperrbildschirm-Bild.
  Status: CONFIRMED

Confirmation:
  AC: AC-4, AC-8, AC-9
Code reference: Tests/release/test-202-umfang.sh:77
  Evidence: Skript gruen, 131 Zeilen, vier Scope-Dateien, @AppStorage-Pruefung auf *.swift erhaelt die Absicht.
  Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict
**VERIFIED**
Basis: base_commit 36f28072d720a6b4398f2dc83767f0f77ccd4ad6

Tests: Unit 1013 ausgefuehrt, 0 Fehler, 1 uebersprungen (fremder Generator-Test); UI 5 von 5 bestanden.
Edge cases: geprueft, nichts gebrochen. Offen nur LOW F001/F002 und das fehlende Sperrbildschirm-Bild (Durchlauf als Nutzer, Test Plan 9).

## Geprüfte Dateien

- sha256:0a812903271df84eaac595b21f029cdd7a8250113ba21789a12aa0f5148242fa  Meditationstimer iOS/LiveActivityController.swift
- sha256:ec2bf453446a02f6a37914161f4e9702eba94c19484dd0c408ff8f635c0df408  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:502b1970ad4743f2f54949a77734f551e20fee97cd266063cfaf3093dde26fd5  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:a67b1e3b54b82aa3ee8fc54bd30cadbb43614f88fdede77eb9f699c521760ecd  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- sha256:8a554c535cea92bad56eda8e5b58ebc8c29f36d14f488ffab151422ae33d12e5  Tests/release/test-202-umfang.sh

## Prüfbasis

- base: 36f28072d720a6b4398f2dc83767f0f77ccd4ad6
- blob:3930610959146665de92b9c6ebf3c9df030b1979  Meditationstimer iOS/LiveActivityController.swift
- blob:f38b5c73fdf31a99cf2433f760a14316bb2f6a64  Meditationstimer iOS/Models/FlowSpec.swift
- blob:50c69bc1e51eb28d22816c54c629be8d3a02db42  Meditationstimer iOS/Tabs/AtemView.swift
- blob:63ba7edebf745f55d7a0736ecb172716fcf16b59  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- blob:9d32d525188009a3b34f3efa1c27b872b761b4da  Tests/release/test-202-umfang.sh
- fp:9ae14027965c19d1c7d18448b4e828a42251f07da9096009f908d6199534a591  Meditationstimer iOS/LiveActivityController.swift
- fp:2c3ce94a2826403b093356d78f91503b499b501e11ed350b5faf7e1ebc8c5349  Meditationstimer iOS/Models/FlowSpec.swift
- fp:5655d87b63075d2d16372e7249e223b5687b818f100cc409e3340df5a0ca9ff1  Meditationstimer iOS/Tabs/AtemView.swift
- fp:ec59a5b1d09fbc3f47af1bfeb23ad31d07ede4cafbf6a08d343195a9b300504d  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:a99b0db10e9448b985e9ed21066da3177010114aa065ff59866edb3073ab0cd7  Tests/release/test-202-umfang.sh

## Geprüfte Dateien

- sha256:0a812903271df84eaac595b21f029cdd7a8250113ba21789a12aa0f5148242fa  Meditationstimer iOS/LiveActivityController.swift
- sha256:ec2bf453446a02f6a37914161f4e9702eba94c19484dd0c408ff8f635c0df408  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:502b1970ad4743f2f54949a77734f551e20fee97cd266063cfaf3093dde26fd5  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:a67b1e3b54b82aa3ee8fc54bd30cadbb43614f88fdede77eb9f699c521760ecd  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- sha256:8a554c535cea92bad56eda8e5b58ebc8c29f36d14f488ffab151422ae33d12e5  Tests/release/test-202-umfang.sh

## Prüfbasis

- base: 36f28072d720a6b4398f2dc83767f0f77ccd4ad6
- blob:3930610959146665de92b9c6ebf3c9df030b1979  Meditationstimer iOS/LiveActivityController.swift
- blob:f38b5c73fdf31a99cf2433f760a14316bb2f6a64  Meditationstimer iOS/Models/FlowSpec.swift
- blob:50c69bc1e51eb28d22816c54c629be8d3a02db42  Meditationstimer iOS/Tabs/AtemView.swift
- blob:63ba7edebf745f55d7a0736ecb172716fcf16b59  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- blob:9d32d525188009a3b34f3efa1c27b872b761b4da  Tests/release/test-202-umfang.sh
- fp:9ae14027965c19d1c7d18448b4e828a42251f07da9096009f908d6199534a591  Meditationstimer iOS/LiveActivityController.swift
- fp:2c3ce94a2826403b093356d78f91503b499b501e11ed350b5faf7e1ebc8c5349  Meditationstimer iOS/Models/FlowSpec.swift
- fp:5655d87b63075d2d16372e7249e223b5687b818f100cc409e3340df5a0ca9ff1  Meditationstimer iOS/Tabs/AtemView.swift
- fp:ec59a5b1d09fbc3f47af1bfeb23ad31d07ede4cafbf6a08d343195a9b300504d  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:a99b0db10e9448b985e9ed21066da3177010114aa065ff59866edb3073ab0cd7  Tests/release/test-202-umfang.sh

## Geprüfte Dateien

- sha256:0a812903271df84eaac595b21f029cdd7a8250113ba21789a12aa0f5148242fa  Meditationstimer iOS/LiveActivityController.swift
- sha256:ec2bf453446a02f6a37914161f4e9702eba94c19484dd0c408ff8f635c0df408  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:502b1970ad4743f2f54949a77734f551e20fee97cd266063cfaf3093dde26fd5  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:a67b1e3b54b82aa3ee8fc54bd30cadbb43614f88fdede77eb9f699c521760ecd  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- sha256:8a554c535cea92bad56eda8e5b58ebc8c29f36d14f488ffab151422ae33d12e5  Tests/release/test-202-umfang.sh

## Prüfbasis

- base: 36f28072d720a6b4398f2dc83767f0f77ccd4ad6
- blob:3930610959146665de92b9c6ebf3c9df030b1979  Meditationstimer iOS/LiveActivityController.swift
- blob:f38b5c73fdf31a99cf2433f760a14316bb2f6a64  Meditationstimer iOS/Models/FlowSpec.swift
- blob:50c69bc1e51eb28d22816c54c629be8d3a02db42  Meditationstimer iOS/Tabs/AtemView.swift
- blob:63ba7edebf745f55d7a0736ecb172716fcf16b59  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- blob:9d32d525188009a3b34f3efa1c27b872b761b4da  Tests/release/test-202-umfang.sh
- fp:9ae14027965c19d1c7d18448b4e828a42251f07da9096009f908d6199534a591  Meditationstimer iOS/LiveActivityController.swift
- fp:2c3ce94a2826403b093356d78f91503b499b501e11ed350b5faf7e1ebc8c5349  Meditationstimer iOS/Models/FlowSpec.swift
- fp:5655d87b63075d2d16372e7249e223b5687b818f100cc409e3340df5a0ca9ff1  Meditationstimer iOS/Tabs/AtemView.swift
- fp:ec59a5b1d09fbc3f47af1bfeb23ad31d07ede4cafbf6a08d343195a9b300504d  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:a99b0db10e9448b985e9ed21066da3177010114aa065ff59866edb3073ab0cd7  Tests/release/test-202-umfang.sh

## Geprüfte Dateien

- sha256:0a812903271df84eaac595b21f029cdd7a8250113ba21789a12aa0f5148242fa  Meditationstimer iOS/LiveActivityController.swift
- sha256:ec2bf453446a02f6a37914161f4e9702eba94c19484dd0c408ff8f635c0df408  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:502b1970ad4743f2f54949a77734f551e20fee97cd266063cfaf3093dde26fd5  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:a67b1e3b54b82aa3ee8fc54bd30cadbb43614f88fdede77eb9f699c521760ecd  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- sha256:8a554c535cea92bad56eda8e5b58ebc8c29f36d14f488ffab151422ae33d12e5  Tests/release/test-202-umfang.sh

## Prüfbasis

- base: 36f28072d720a6b4398f2dc83767f0f77ccd4ad6
- blob:3930610959146665de92b9c6ebf3c9df030b1979  Meditationstimer iOS/LiveActivityController.swift
- blob:f38b5c73fdf31a99cf2433f760a14316bb2f6a64  Meditationstimer iOS/Models/FlowSpec.swift
- blob:50c69bc1e51eb28d22816c54c629be8d3a02db42  Meditationstimer iOS/Tabs/AtemView.swift
- blob:63ba7edebf745f55d7a0736ecb172716fcf16b59  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- blob:9d32d525188009a3b34f3efa1c27b872b761b4da  Tests/release/test-202-umfang.sh
- fp:9ae14027965c19d1c7d18448b4e828a42251f07da9096009f908d6199534a591  Meditationstimer iOS/LiveActivityController.swift
- fp:2c3ce94a2826403b093356d78f91503b499b501e11ed350b5faf7e1ebc8c5349  Meditationstimer iOS/Models/FlowSpec.swift
- fp:5655d87b63075d2d16372e7249e223b5687b818f100cc409e3340df5a0ca9ff1  Meditationstimer iOS/Tabs/AtemView.swift
- fp:ec59a5b1d09fbc3f47af1bfeb23ad31d07ede4cafbf6a08d343195a9b300504d  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:a99b0db10e9448b985e9ed21066da3177010114aa065ff59866edb3073ab0cd7  Tests/release/test-202-umfang.sh

## Geprüfte Dateien

- sha256:0a812903271df84eaac595b21f029cdd7a8250113ba21789a12aa0f5148242fa  Meditationstimer iOS/LiveActivityController.swift
- sha256:ec2bf453446a02f6a37914161f4e9702eba94c19484dd0c408ff8f635c0df408  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:502b1970ad4743f2f54949a77734f551e20fee97cd266063cfaf3093dde26fd5  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:a67b1e3b54b82aa3ee8fc54bd30cadbb43614f88fdede77eb9f699c521760ecd  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- sha256:8a554c535cea92bad56eda8e5b58ebc8c29f36d14f488ffab151422ae33d12e5  Tests/release/test-202-umfang.sh

## Prüfbasis

- base: 36f28072d720a6b4398f2dc83767f0f77ccd4ad6
- blob:3930610959146665de92b9c6ebf3c9df030b1979  Meditationstimer iOS/LiveActivityController.swift
- blob:f38b5c73fdf31a99cf2433f760a14316bb2f6a64  Meditationstimer iOS/Models/FlowSpec.swift
- blob:50c69bc1e51eb28d22816c54c629be8d3a02db42  Meditationstimer iOS/Tabs/AtemView.swift
- blob:63ba7edebf745f55d7a0736ecb172716fcf16b59  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- blob:9d32d525188009a3b34f3efa1c27b872b761b4da  Tests/release/test-202-umfang.sh
- fp:9ae14027965c19d1c7d18448b4e828a42251f07da9096009f908d6199534a591  Meditationstimer iOS/LiveActivityController.swift
- fp:2c3ce94a2826403b093356d78f91503b499b501e11ed350b5faf7e1ebc8c5349  Meditationstimer iOS/Models/FlowSpec.swift
- fp:5655d87b63075d2d16372e7249e223b5687b818f100cc409e3340df5a0ca9ff1  Meditationstimer iOS/Tabs/AtemView.swift
- fp:ec59a5b1d09fbc3f47af1bfeb23ad31d07ede4cafbf6a08d343195a9b300504d  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:a99b0db10e9448b985e9ed21066da3177010114aa065ff59866edb3073ab0cd7  Tests/release/test-202-umfang.sh
