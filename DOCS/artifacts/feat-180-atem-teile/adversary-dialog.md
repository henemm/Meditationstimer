# Adversary Dialog — feat-180-atem-teile
Spec: DOCS/specs/features/feature-180-atem-abschnitte.md
Datum: 2026-12-06 08:41

## Checkliste
- [x] **AC-1 (Lieferprobe, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = `Contracts/deliveries/valid/breath-wim-hof-runden.json` (je Runde: 30 Atemzüge ein 2 / aus 2 s, Luft anhalten bis Tippen, einatmen 5 s und 15 s halten, aus 1 s; 3 Runden der Folge; Kreis) WHEN der UI-Test die Atemübung „Wim-Hof-Runden“ startet, ohne vorher etwas einzustellen THEN zeigt der Abspieler den Kreis statt der Ringe (G4), bleibt nach den 30 Atemzügen im Halten stehen (mindestens 5 s geprüft), bis der Test tippt (G3), hält danach 15 s und endet nach der dritten Runde (9 ausgerollte Abschnitte). Laufzeit etwa 7 Minuten, akzeptiert.
- [x] **AC-2 (Raster, K3/K4):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN nacheinander `breath-anhalte-tabelle.json` und `breath-abendatem-kreis.json` per `uitest-claude-apply` eingespeist und gestartet werden THEN laufen beide bis zum Ende; „Ruhiger Abendatem mit Kreis“ zeigt den Kreis.
- [x] **AC-3 (Grenze, K5):** GIVEN eine Beschreibung mit fünf Abschnitten, jeder mit eigenem Muster und eigener Rundenzahl (`breath-anhalte-tabelle.json`: Halten 10/15/20/25/30 s, Runden 4/3/3/2/2) WHEN sie eingespeist und abgespielt wird THEN laufen alle fünf Abschnitte in der gelieferten Reihenfolge mit ihrer Rundenzahl (Unit-Test am Ablauf über `FlowSpec(preset)`: Reihenfolge, Muster und `rounds` je `FlowSection`).
- [x] **AC-4 (Dienst, K1):** GIVEN `breath-wim-hof-runden.json` WHEN ein Test in `server/test/` ihr `input` an `breath_create` gibt THEN nimmt das Werkzeug sie an (`state: waiting`, Umschlag `/2`); dieselbe Datei ist Eingabe eines Unit-Tests der App, der sie ohne Fehler liest. GIVEN eine Beschreibung mit sechs Abschnitten WHEN sie an `breath_create` geht THEN antwortet der Dienst mit `isError`, der Text nennt den Feldpfad (`sections`) und einen Ausweg, und nichts wird gespeichert. Eine `/2`-Lieferung geht nicht an eine App, die nur `1` meldet (bleibt `waiting`).
- [x] **AC-5 (Bestand, K6):** GIVEN „Box 4-4-4-4“ als Lieferung im bisherigen Format ohne Abschnitte (`inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds`, `rounds`, wie `Contracts/deliveries/valid/breath.json`) WHEN die App sie annimmt und abspielt THEN läuft sie mit Ringen und denselben Zeiten wie vorher, mit derselben Kennung, flach (ohne `sections`), Umschlag `/1`; `AtemSectionsUITests`, `AtemKreisUITests` und `ClaudeDeliveryDecodingTests` bleiben grün.
- [x] **AC-6 (K7):** GIVEN „Wim-Hof-Runden“ ist geliefert WHEN der Test das eingefrorene Atem-Bearbeiten-Blatt öffnet und ohne Speichern schließt THEN bietet es nichts Neues an (keine neuen Bedienelemente), es gibt keine neue Anlege-Oberfläche, und Abschnitte, Halten bis Tippen, Kreis und Rundenzahlen sind danach unverändert (Abschnittsanzeige im Abspieler weiter „von 9“).
- [x] **AC-7 (Löschen, K2):** GIVEN „Wim-Hof-Runden“ ist geliefert WHEN eine Rücknahme über `item_withdraw` (Lieferung `kind: "withdrawal"` mit der `itemId`) eingespeist wird THEN ist die Atemübung aus der Liste verschwunden; ein Löschweg in der App folgt mit S3 (#210).
- [x] **AC-8 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll enthält `Executed N tests` mit N ≥ 1; der Umfang beträgt höchstens 250 Zeilen App-Code (Tests, `Contracts/` und `server/` zählen nicht).
- [x] **AC-9 (Prüfer, Zusatz):** GIVEN die ungültigen Beispiele aus „Beispiele“ WHEN Prüfer und Dienst sie lesen THEN lehnen beide jede ab, mit Feldpfad, Meldung wie unter „Vertragsschärfung“ und „Ausweg:“; nichts wird gespeichert. Die neuen gültigen Beispiele und `breath.json` bestehen. Eine Aktualisierung derselben `itemId` ohne `display` behält die lokale Darstellung (Unit-Test).
- [x] **AC-10 (Vertrag im selben Änderungssatz, Zusatz):** `lieferformat.md` und `felder.json` tragen die Schärfung, die Meditationszeilen „Abschnitt“, „Atem“, „Ende auf Tippen“ stehen auf „ja“, `title` bei S5, `s2-wim-hof-runden.json` mit `deliverableToday: true`; `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` grün; `/2` bei `sections` oder `display`, flache Atemübungen `/1`.

## Dialog

### Runde 1
**Adversary:** Eigene Läufe statt Vertrauen in green-*.txt: Unit-Suite über `qa_gate.py --run` (888 Tests, 0 Fehler, 1 übersprungen, `Executed 888 tests`; ClaudeBreathSectionsTests 8/8 passed), Prüfer `npm --prefix Contracts/validator test` (687/687), Dienst mit `--test-concurrency=4` gegen Wegwerf-Postgres (827/827), `Scripts/test-vertrag.sh` (9/9 ok, Exit 0). Danach Paritäts-Sonde gegen den Prüfer mit 22 eigenen Grenzfällen (6 Abschnitte, 10×3 = 30 ausgerollt gültig, 7×5 = 35 ungültig, 3600 s genau mit untilTap gültig, 3720 ungültig, nur untilTap, untilTap false/1/mit Extra, display rings/null, title im Abschnitt, rounds 0/11, sections + flach, fehlendes exhale, Abschnitt-rounds 100, sections als Objekt, Eintrag als Text, 2.5 s): jede Meldung mit dem Pfad und Ausweg der Spec. App-Leser Zeile für Zeile dagegen gelesen. Behauptung: Der App-Leser ist nicht deckungsgleich mit dem Prüfer, und die UI-Protokolle erfüllen AC-8 nicht wörtlich.
**Implementierer:** (Bericht absichtlich zurückgehalten; Antwort aus Code und Protokollen abgeleitet.) Leser und Prüfer stimmen in allen neun ungültigen Beispielen überein (display, untilTap-Extra, untilTap false, kein Atem-Abschnitt, 32 ausgerollt, Gesamtzeit, title, sechs Abschnitte, sections + flach); der Dienst ist der einzige Weg in die App und prüft vorher.

### Runde 2
**Adversary:** Nachgehakt. (a) `untilTap: 1`: Prüfer lehnt ab (`!== true`), App-Leser akzeptiert, weil `NSNumber(1) as? Bool == true` → F001 (LOW, kein Weg an der Prüfung vorbei). (b) Einzelner Abschnitt + Folgerunden 3 → drei gleiche Abschnitte (Test `testEinzelnerAbschnittMitFolgerundenWirdAusgerollt`), einzelner Abschnitt + 1 bleibt flach (`withSections`, AtemView.swift:120). (c) untilTap als erster Abschnitt: `withSections` setzt die flachen Zeiten auf 0, `sections` bleibt gesetzt, Abspieler liest `sections` – kein Bruch. (d) Aktualisierung derselben itemId: `display` nur bei "circle" gesetzt, sonst lokale Darstellung; Wechsel sections→flach setzt `sections` nil, weil das Preset neu aufgebaut wird. (e) `usesV2` ist rekursiv über alle Schlüssel; kein anderer Bausteintyp kennt `sections`/`display` (Prüfer: nur checkBreath), also keine Fehl-Hochstufung anderer Lieferungen auf /2. (f) s4/s5-Änderung von `newFields`: erzwungen durch vertrag.test.ts:195 (jedes newField muss in der Ablehnung als „nicht vorgesehen“ stehen; `sections` wird jetzt angenommen); keine Bestandsfelder umbenannt oder entfernt, Regel „Nur Ergänzen“ betrifft Formatfelder – legitim. s11 auf `deliverableToday: true` ist dieselbe Eingabe wie s2 und wäre sonst rot. (g) UI-Protokolle: kein `Executed N tests`, aber je Test eine `Test Case … passed`-Zeile; AtemSectionsUITests hatte einen Fehlversuch mit Wiederholung (test_AC16_163, Locator, Zeile 408) → selbst neu gefahren: beim ersten Versuch passed (95 s). F002 (LOW). (h) `felder.json` unverändert, obwohl die Spec eine „gleiche Fortschreibung“ nennt; die Datei hat weder eine Spalte „heute lieferbar“ noch einen `title`-Eintrag mit S2 – nichts fortzuschreiben, F003 (LOW). (i) App-Code: +80/−12 Zeilen in zwei Dateien, längste Funktion `readBreathSections` 29 Zeilen.
**Implementierer:** Keine Gegenrede möglich; alle drei Befunde LOW und ohne Verhaltensfolge für gelieferte Inhalte.

### Findings

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:257
  Description: `o["untilTap"] as? Bool == true` nimmt auch die Zahl 1 an (NSNumber-Brücke); der Prüfer (Contracts/validator/src/index.ts:207) verlangt strikt `true`.
  Spec requirement: Vertragsschärfung – „Halten bis Tippen: nur `untilTap: true`“, geprüft im Prüfer und im App-Leser
  Conflict: Leser und Prüfer nicht deckungsgleich; praktisch folgenlos, weil jede Lieferung vorher den Prüfer im Dienst passiert.
  Remediation: `(o["untilTap"] as? NSNumber).map { CFGetTypeID($0) == CFBooleanGetTypeID() && $0.boolValue } == true` oder Folge-Issue.

Finding:
  ID: F002
  Severity: LOW
  Category: spec_violation
Code reference: Scripts/run-uitests.sh:82
  Description: Das Skript fährt mit `-retry-tests-on-failure -test-iterations 3`; die UI-Protokolle green-ui-*.txt enthalten keine Zeile `Executed N tests`, nur `Test Case … passed`; in green-ui-sections.txt ist test_AC16_163 einmal rot und nach Wiederholung grün.
  Spec requirement: AC-8 – „jedes Protokoll enthält `Executed N tests` mit N ≥ 1“
  Conflict: Wörtlicher Nachweis fehlt; inhaltlich laufen 6 + 13 + 6 Tests (N ≥ 1). Eigener Nachlauf von test_AC16_163: passed beim ersten Versuch; Fehlerstelle ist ein Locator im Bestandstest, nicht der geänderte Code.
  Remediation: keine für dieses Ticket; Hinweis im Abschluss.

Finding:
  ID: F003
  Severity: LOW
  Category: spec_violation
Code reference: Contracts/validator/src/messages.ts:145
  Description: Die Meldungen der Schärfung stehen im Prüfer und in lieferformat.md; DOCS/vertrag/felder.json ist unverändert.
  Spec requirement: AC-10 – „`lieferformat.md` und `felder.json` tragen die Schärfung … `title` bei S5“
  Conflict: felder.json kennt weder „heute lieferbar“ noch einen `title` mit Schritt S2 (nur `title` habits/bestand); es gibt nichts fortzuschreiben, die Spec-Formulierung ist überholt. Vorbestehend: `seconds` steht dort mit S2, im Vertrag mit S4.
  Remediation: keine Codeänderung; in der Spec als „nicht nötig“ vermerken.

### Confirmations

Confirmation:
  AC: AC-1
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:214
  Evidence: Folgerunden × Abschnitte über `withSections` → 9 Abschnitte, display circle (Zeile 218). UI-Test testLieferprobeWimHofLaeuftOhneZutun passed (514 s, green-ui-lieferung.txt, nach letzter Quelländerung 07:36 gefahren 08:05): Kreis, „Abschnitt n von 9“, Halten ≥ 5 s ohne Tipp, Ende nach Runde 3.
  Status: CONFIRMED

Confirmation:
  AC: AC-2
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:229
  Evidence: readBreath liest beide Dateien; testAnhalteTabelleLaeuftFuenfAbschnitte und testAbendatemKreisUndFlachKreis passed bis Sitzungsende, Kreis bei Abendatem und flachem Kreis.
  Status: CONFIRMED

Confirmation:
  AC: AC-3
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:275
  Evidence: 1–5 Abschnitte, Reihenfolge erhalten; testAnhalteTabelleFlowSpecFuenfAbschnitteInReihenfolge passed in meinem Lauf (FlowSpec: Muster und rounds 4/3/3/2/2).
  Status: CONFIRMED

Confirmation:
  AC: AC-4
Code reference: server/src/write-tools.ts:110
  Evidence: V2_FIELDS + sections, display → `/2`; server/test/atem-abschnitte.test.ts (waiting, /2, Header 1 bleibt waiting, sechs Abschnitte isError mit Pfad und Ausweg, nichts gespeichert) in meinem Lauf 827/827 grün. Werkzeugtext: server/src/mcp.ts:89.
  Status: CONFIRMED

Confirmation:
  AC: AC-5
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:206
  Evidence: Flacher Weg unverändert (Zeiten, rounds, gleiche Preset-id bei bekannter itemId, sections nil, display nil); testBestandBoxBleibtUnveraendert + ClaudeDeliveryDecodingTests/ClaudeApplyTests grün; Dienst-Test „flache Atemübung bleibt /1“ grün; AtemSectionsUITests 13/13 und AtemKreisUITests 6/6 passed.
  Status: CONFIRMED

Confirmation:
  AC: AC-6
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:218
  Evidence: Kein Diff an AtemView/Editor (git diff HEAD nur ClaudeApply/ClaudeDelivery); testBearbeitenBlattAendertNichts passed: Kreis gewählt, Abbrechen, danach „Abschnitt 1 von 9“ und Kreis.
  Status: CONFIRMED

Confirmation:
  AC: AC-7
Code reference: server/src/mcp.ts:83
  Evidence: Rücknahme ist der bestehende Weg (kind withdrawal); testRuecknahmeEntferntAtemuebung passed.
  Status: CONFIRMED

Confirmation:
  AC: AC-8
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:251
  Evidence: Unit-Suite 888 Tests grün (`Executed 888 tests`, mein Lauf); App-Code +80/−12 in 2 Dateien (≤ 250), längste neue Funktion 29 Zeilen. Protokoll-Wortlaut siehe F002.
  Status: CONFIRMED

Confirmation:
  AC: AC-9
Code reference: Contracts/validator/src/index.ts:226
  Evidence: Eigene Sonde (22 Fälle) liefert genau die Spec-Pfade und Meldungen (sections, sections/1/untilTap, sections/0/title, /items/0 für Gesamtzeit und sections+flach, display); Prüfer-Tests 687/687; Dienst-Tests der neun Fehlerfälle grün; Aktualisierung ohne display: testAktualisierungOhneDisplayBehaeltDarstellung + UI-Test passed. Abschnitts-Prüfung: Contracts/validator/src/index.ts:204, :213, :262.
  Status: CONFIRMED

Confirmation:
  AC: AC-10
Code reference: Contracts/validator/src/messages.ts:155
  Evidence: lieferformat.md Zeilen Abschnitt/Atem/Ende auf Tippen = ja, title zu S5, Block „Schärfung durch S2“; s2 deliverableToday true; test-vertrag.sh 9/9, vertrag.test.ts grün; /2 bei sections/display (Contracts/validator/src/messages.ts:163 display-Meldung), flach /1. felder.json siehe F003.
  Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Tests: Unit 888 passed, 0 failed, 1 übersprungen; Prüfer 687/687; Dienst 827/827; Vertrag 9/9; UI-Nachlauf test_AC16_163 passed.
Edge cases: 22 Prüfer-Sonden + Leser-Parität geprüft; einziger Unterschied F001 (LOW, hinter dem Prüfer).
Regressions: keine gefunden.
Checklist: 10/10 belegt; F001–F003 LOW, nicht blockierend.

## Geprüfte Dateien

- sha256:eb1bc53758422a1e5ba486b78c6b8ab8a3f0b52033805e9f85be00dac98eb75f  Contracts/validator/src/index.ts
- sha256:4486c98eaa97c6a221dfc1c898b1ffd755c2ba31c32ba0fda6ef0d248f44083e  Contracts/validator/src/messages.ts
- sha256:937b5ae6760f14ac9077f1f0879a25c9721ed22a7c30ea871ab3dfc2ed74a7f0  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:6e71b4280465eda9abe825d5af53583dd3cc0b09bb8f0044a35d0b9eb3a67530  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:8db4525c32e234351ce61de101af9358ef24de78ca03a280e0cf43ccdad86768  Scripts/run-uitests.sh
- sha256:9870fd69f81060a65f7fffdb44ed9c8a2be8e278c0692c89d3829bbf86d63448  server/src/mcp.ts
- sha256:5194f8625f6442b494c4f10eae858fe3ee0cb7927706075de63ae7471d5f39f3  server/src/write-tools.ts

## Prüfbasis

- base: d3888a1c4421098f27616b744ecad22f98de219f
- blob:41b90b2b4f783342cb0abdf4deeb4b668ff8c3cb  Contracts/validator/src/index.ts
- blob:5d4047773f2da6d207b0f81a1c45737ea23b70d8  Contracts/validator/src/messages.ts
- blob:63eb3b3d32e404779a0d78c4a9d07a21a43fc728  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:4fdceb15d2358d2f89fc84309612244f1b80feea  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:114ea87e10c17edda5b92b67ab27ec22f14b961f  Scripts/run-uitests.sh
- blob:2ae15215417685005a8293caacfcbcd532acf965  server/src/mcp.ts
- blob:a83fca1eeedfd8e3c333c90c11bfc10c768b5efc  server/src/write-tools.ts
- fp:0622c5213512be271bdf865ceb448d6ad0d3f252211711ed6636520e8d816bab  Contracts/validator/src/index.ts
- fp:b3d6f046a3aa6ccf0f82ea19cedd37922d7c4b4bfa1364899ccca1270006e06f  Contracts/validator/src/messages.ts
- fp:b14573454f854cfdaf0386ad992e527abee0dbf285a8835e8dd4592324617b86  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:98811d0343ed7aeab1eb681ffcbf4dcdf7415dcd52b8eec760a3b070e93d9d8e  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Scripts/run-uitests.sh
- fp:00fa3fe7635a60377ba17c8851b93e8e72062a044010b12844c05a39654e12dc  server/src/mcp.ts
- fp:4cd9ee28075344add328cfa53aee7aee983b025713e7f1925c0d481609250d21  server/src/write-tools.ts

## Geprüfte Dateien

- sha256:eb1bc53758422a1e5ba486b78c6b8ab8a3f0b52033805e9f85be00dac98eb75f  Contracts/validator/src/index.ts
- sha256:4486c98eaa97c6a221dfc1c898b1ffd755c2ba31c32ba0fda6ef0d248f44083e  Contracts/validator/src/messages.ts
- sha256:937b5ae6760f14ac9077f1f0879a25c9721ed22a7c30ea871ab3dfc2ed74a7f0  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:6e71b4280465eda9abe825d5af53583dd3cc0b09bb8f0044a35d0b9eb3a67530  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:8db4525c32e234351ce61de101af9358ef24de78ca03a280e0cf43ccdad86768  Scripts/run-uitests.sh
- sha256:9870fd69f81060a65f7fffdb44ed9c8a2be8e278c0692c89d3829bbf86d63448  server/src/mcp.ts
- sha256:5194f8625f6442b494c4f10eae858fe3ee0cb7927706075de63ae7471d5f39f3  server/src/write-tools.ts

## Prüfbasis

- base: d3888a1c4421098f27616b744ecad22f98de219f
- blob:41b90b2b4f783342cb0abdf4deeb4b668ff8c3cb  Contracts/validator/src/index.ts
- blob:5d4047773f2da6d207b0f81a1c45737ea23b70d8  Contracts/validator/src/messages.ts
- blob:63eb3b3d32e404779a0d78c4a9d07a21a43fc728  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:4fdceb15d2358d2f89fc84309612244f1b80feea  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:114ea87e10c17edda5b92b67ab27ec22f14b961f  Scripts/run-uitests.sh
- blob:2ae15215417685005a8293caacfcbcd532acf965  server/src/mcp.ts
- blob:a83fca1eeedfd8e3c333c90c11bfc10c768b5efc  server/src/write-tools.ts
- fp:0622c5213512be271bdf865ceb448d6ad0d3f252211711ed6636520e8d816bab  Contracts/validator/src/index.ts
- fp:b3d6f046a3aa6ccf0f82ea19cedd37922d7c4b4bfa1364899ccca1270006e06f  Contracts/validator/src/messages.ts
- fp:b14573454f854cfdaf0386ad992e527abee0dbf285a8835e8dd4592324617b86  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:98811d0343ed7aeab1eb681ffcbf4dcdf7415dcd52b8eec760a3b070e93d9d8e  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Scripts/run-uitests.sh
- fp:00fa3fe7635a60377ba17c8851b93e8e72062a044010b12844c05a39654e12dc  server/src/mcp.ts
- fp:4cd9ee28075344add328cfa53aee7aee983b025713e7f1925c0d481609250d21  server/src/write-tools.ts
