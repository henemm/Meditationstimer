# Adversary Dialog — docs-328-geraetelauf
Spec: docs/specs/fast/docs-328-geraetelauf.md
Datum: 2026-12-17 12:55

## Checkliste
- [x] **AC-1:** Given die Anleitung, When man sie liest, Then nennt sie je Bereich einen neuen Inhalt, bei Gewohnheiten Zähler, Karte mit Skala und Notiz und Stufenplan, dazu die Rücknahme am Ende, und jeder Satz ist wortgleich mit der Auftragsliste.
- [x] **AC-2:** Given die Schritte der Anleitung, When man ihnen folgt, Then kommt die Mitteilung vor dem Abspielen der Meditation, und der „Stand vorher“ wird erst gelesen, nachdem die neue Fassung geöffnet wurde und die Abschrift höchstens 10 Minuten alt ist.
- [x] **AC-3:** Given die Anleitung, When der Durchgang beginnt, Then steht davor Hennings Wort „jetzt ist ein Test möglich“, vor jeder Lieferung seine Bestätigung, und jede Vorbedingung (Fassung 3.2.1 (6) verfügbar, Dienst erreichbar, Verbindung in claude.ai) ist als erledigt oder offen gekennzeichnet.
- [x] **AC-4:** Given ein leeres Prüfkonto, When `Scripts/modellprobe.sh durchgang` läuft, Then liefert das Modell alle sechs Inhalte mit erfüllter Prüfregel, nimmt das Paket auf den letzten Satz zurück, und das Protokoll zeigt sieben Arten grün.
- [x] **AC-5:** Given die Lieferungen des Modells, When `Scripts/modellprobe.sh durchgang-app` läuft, Then erscheinen alle Inhalte ohne Zutun in der App, `delivery_status` meldet jede als angenommen, und die Erinnerung ist für heute zur genannten Uhrzeit geplant.
- [x] **AC-6:** Given die App mit allen Inhalten, When Meditation und Workout bis zum Ende laufen und Zähler, Karte und Stufenplan je einen Eintrag bekommen, Then zeigt `history` beide Einheiten und alle drei Einträge mit richtigem Wert, und die Mitteilung von heute entfällt erst nach der Meditation.
- [x] **AC-7:** Given der durchgespielte Ablauf, When das Paket zurückgenommen ist, Then zählt `overview` nichts mehr von Claude, es wartet nichts, und in der App sind Meditation, Workout, Karte, Stufenplan und Erinnerung weg; der Zähler bleibt als eigene Gewohnheit.
- [x] **AC-8:** Given die geänderten Werkzeuge, When die vorhandenen Prüfungen laufen (Server-Tests, `test-241-probe.sh` ohne Ein-Stand-Pflicht, Auswertung der Kettenprobe, Sprachprüfung), Then bleiben sie grün, und kein App-Code ist geändert.

## Dialog

### Runde 1
**Adversary:** Gesamtlauf: Server-Tests (server/scripts/test-local.sh) 1700 bestanden, 0 fehlgeschlagen, 0 übersprungen; Tests/release/test-328-durchgang.sh "ALLE PRÜFUNGEN BESTANDEN"; test-234-sprache grün; test-kettenprobe-auswertung 115/115; test-241-probe nur AC-9 "ein Stand" rot (bekannt, wie angekündigt). Simulator-Log der Klasse: 1 Test, 0 Fehler, 995 s. Das Log (12:36-12:53) liegt nach dem Stand von DurchgangUITests.swift und modell.ts (beide 12:33), gilt also für den heutigen Code. App-Code: `git diff origin/main` nennt keine Datei unter Meditationstimer/, server/src/ oder Contracts/.

Confirmation:
  AC: AC-1
  Code reference: DOCS/probe/auftragsliste.md:75
  Evidence: sieben Sätze, Abschnitt "Sätze des Durchgangs (#328)"; test-328 prüft Blockzitate in geraetelauf.md wortgleich (Selbsttest verfälschter Anleitungen grün). Je Bereich ein neuer Inhalt (Meditation Ankommen, Workout mit Zehenwippen, Zähler, Skala-Karte mit Notiz, Stufenplan), Rücknahme am Ende.
  Status: CONFIRMED

Confirmation:
  AC: AC-2, AC-3
  Code reference: DOCS/probe/geraetelauf.md:43
  Evidence: Schritte 1 Fingerabdruck, 2 Fassung öffnen, 3 Stand vorher (generatedAt, höchstens 10 Minuten, nach dem Öffnen), 5 Mitteilung abwarten vor 6 Meditation; Hennings Wort vor Schritt 1; Vorbedingungen (Zeilen ab 35) je "→ erledigt" oder "→ offen". Reihenfolge und Kennzeichnung prüft test-328 mit Selbsttest.
  Status: CONFIRMED

Confirmation:
  AC: AC-4
  Code reference: server/test/probe/modell.ts:277
  Evidence: durchgangBewerten wertet je Art; Protokoll Modus durchgang: 7 grün (Ruecknahme grün). Eigener Gegenversuch mit verfälschten Aufrufen: endGong false, falsches Paket, falsches Datum, 7. Wochentag fehlt, Atem-Summe falsch werden rot; ein Strukturfeld als Text wird rot (textGruende).
  Status: CONFIRMED

Confirmation:
  AC: AC-5, AC-6, AC-7
  Code reference: LeanHealthTimerUITests/DurchgangUITests.swift:76
  Evidence: Jeder Schritt läuft über schritt(...), der Fehler als XCTFail meldet (kein try?, kein stilles Schlucken); Fehler vor der Anmeldung enden den Test. continueAfterFailure ist erst nach der Anmeldung true. Vorher/nachher-Prüfung der Mitteilung gegen das System (KettenprobeErinnerungenHilfe.pruefeAnmeldung: heute vor der Meditation, +7 Tage danach), Gegenproben für history (RueckwegVergleich) und für overview (Summe vor der Rücknahme > 0, danach 0, waiting 0). Log: passed, 0 failures.
  Status: CONFIRMED

Confirmation:
  AC: AC-8
  Code reference: Scripts/modellprobe.sh:9
  Evidence: dienst/gegenprobe/app unverändert im Ablauf (nur Fallunterscheidung erweitert, bash -n ok); alle #324-Server-Tests grün; kettenprobe.sh soll_tests nur um eine Zeile ergänzt; keine App-Datei im Diff.
  Status: CONFIRMED

Code reference: Scripts/kettenprobe.sh:54
Code reference: Scripts/probe-vorbedingungen.sh:131
Code reference: LeanHealthTimerUITests/KettenprobeUITestCase.swift:753
Code reference: Tests/release/test-328-durchgang.sh:1
Code reference: Tests/release/test-229-8-abschluss.sh:85
Code reference: Tests/release/test-234-sprache.sh:57
Code reference: server/test/modellprobe.test.ts:1
Code reference: DOCS/specs/fast/docs-328-geraetelauf.md:1
Code reference: DOCS/context/docs-328-geraetelauf.md:1
Code reference: DOCS/probe/protokoll-durchgang.md:1
Code reference: DOCS/abschluss/229-gesamtabschluss.md:450
Code reference: CLAUDE.md:230

**Implementierer:** (nicht beteiligt, Prüfung ohne Rückfragen)

### Runde 2
**Adversary:** Eigene Befunde nachgebohrt, Grenzfälle gegen durchgangBewerten (Skript im Scratchpad, ohne Änderung am Repo):
- Skala mit min 1 / max 10 wird von der Prüfregel grün gewertet. Der Satz verlangt 1 bis 5. Entschärft: der Dienst lehnt min/max außer 1 und 5 ab (DOCS/vertrag/lieferformat.md, Regeln S6), die Lieferung käme nie als angenommen an. Kein Befund.
- Stufenplan mit leerer Impulsliste wird grün gewertet (Prüfregel nennt nur Typ und Tage). Der UI-Test fängt es (impuls() wirft "Heute steht kein Impuls an"). LOW.
- Erinnerung: ohne target.type grün; Dienst-/App-Seite prüft das Ziel (show: type breath). Kein Befund.
- Uhrzeit: Beginn +55 Minuten (Abweichung von 90 laut Spec, begründet in docs/context, Abschnitt Abweichungen); Grenze 23:30 und Tagesgrenze von modellprobe.test.ts abgedeckt. Anleitung nennt Beginn spätestens 21:30 (strenger als 22:35), keine Falle.
- Rücknahme: Prüfung in durchgangBewerten arbeitet an den Aufrufen; der Dienstzustand wird erst vom UI-Test (overview, history, App) belegt. Ausreichend, beides zusammen deckt AC-7.
- Zwei zurückbleibende Gewohnheiten: Vorabliste, Rücknahme Satz 1 und Vergleich "own +2" sagen es; UI-Test prüft beide Zeilen sichtbar. "own +2" selbst ist nur über lieferformat.md/HabitTranscriptTests belegt, nicht im UI-Test. LOW.

Finding:
  ID: F001
  Severity: MEDIUM
  Category: security
  Code reference: DOCS/artifacts/docs-328-geraetelauf/durchgang.log:1
  Description: Die eingecheckte Datei enthält in Zeile 1 den absoluten Heim-Pfad des Rechners samt Benutzername und Worktree-Ordner (ebenso Zeile 2 den Temp-Ordner). Das Protokoll selbst ist bereinigt (protokollOhneGeheimnisse), das Log nicht.
  Spec requirement: Schwerpunkt des Auftrags und Feste Grenzen der Anleitung: keine Kennungen und Heim-Pfade in committeten Dateien
  Conflict: git diff origin/main führt die Datei als geändert; sie gehört zu den committeten Belegen.
  Remediation: Pfad in durchgang.log durch "<repo>" ersetzen (oder Datei nur ungetrackt lassen), vor dem Zusammenführen.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: DOCS/probe/protokoll-durchgang.md:8
  Description: Der Abschnitt "Modus durchgang" (AC-4, Beleg 7 grün) stammt von 12:09 auf Stand e5185d83, also mit der alten Uhrzeit Beginn +90; seither änderte sich durchgangUhrzeit (55 Minuten) und die Ausgabe des Vorlaufs. Die Prüfregeln selbst blieben gleich (Diff e5185d83..HEAD berührt nur Uhrzeit und vorlaufEintrag). Der Abschnitt durchgang-vorlauf trägt "ungesicherte Änderungen".
  Spec requirement: AC-4 — Protokoll zeigt sieben Arten grün (mit der Uhrzeit der Spec/Abweichung)
  Conflict: Beleg zeigt nicht den endgültigen Stand; die Erinnerungsuhrzeit im Protokoll passt nicht zu 55 Minuten.
  Remediation: Nach dem letzten Commit `Scripts/modellprobe.sh durchgang` einmal neu fahren (keine Änderung der Aussage zu erwarten).

Finding:
  ID: F003
  Severity: LOW
  Category: spec_violation
  Code reference: DOCS/probe/geraetelauf.md:43
  Description: Eingangsprüfung 1 verlangt, dass alle Vorbedingungen des Durchgangs erledigt sind (nur die Testfassung darf offen sein), bevor Claude Henning ruft; die Zeile "Verbindung in claude.ai" steht aber auf offen und lässt sich ohne Hennings Konto (vor seinem Wort verboten) nicht schließen.
  Spec requirement: AC-3 — jede Vorbedingung als erledigt oder offen gekennzeichnet
  Conflict: AC-3 ist erfüllt (Kennzeichnung da), die Eingangsprüfung ist aber so nicht abschließbar; ein Mensch müsste sie selbst lockern.
  Remediation: In Eingangsprüfung 1 die Verbindung in claude.ai neben der Testfassung als erst beim Durchgang zu belegen führen (Handgriff 4).

Finding:
  ID: F004
  Severity: LOW
  Category: edge_case
  Code reference: DOCS/probe/geraetelauf.md:62
  Description: Vorabliste und Ansage nennen das Workout "anderthalb Minuten"; zwei Runden à 30 s Arbeit und 15 s Pause ergeben 75 s (der UI-Test erlaubt 75 s als Untergrenze, DurchgangUITests.swift pruefeRueckblick). Henning erwartet in Apple Health 90 s und sieht evtl. 75 s.
  Spec requirement: AC-1 — Anleitung beschreibt die Inhalte
  Conflict: Zahl in der Anleitung passt nicht zum Satz; Zusatzprüfung "richtige Dauer" ist damit zweideutig.
  Remediation: "etwa anderthalb Minuten" oder "75 Sekunden (mit der letzten Pause 90)" schreiben, je nachdem was die App wirklich zählt.

Early-Agreement-Skepsis: Runde 1 bestätigte alle acht Punkte mit Lauf und Code, Runde 2 fand die vier Befunde oben; keiner bricht einen AC.

**Implementierer:** (nicht beteiligt)

### Runde 3 (Nachprüfung nach Commit dce35f80)
**Adversary:** git diff 0fc5f305 geprüft. F001: durchgang.log trägt jetzt `<repo>` und `<temp>`; im ganzen Diff gegen origin/main stehen keine neuen Heim-Pfade (Treffer nur CLAUDE.md:178, schon vorher da, und die Bereinigungsregel in modell.ts:599, kein Pfad). F003: Verbindung in claude.ai wird in Schritt 3 vor dem ersten Satz belegt, Vorbedingungszeile, Eingangsprüfung 1 (Schritte 2 und 3) und Handgriff 4 sind dazu stimmig; kein neuer Widerspruch gefunden. F004: Vorabliste und Ansage nennen 75 Sekunden, "anderthalb" kommt in DOCS/probe nicht mehr vor. F002: Protokollabschnitt durchgang neu (13:00, Stand dce35f80, 7 grün); der Abschnitt durchgang-vorlauf ist unverändert und trägt weiter den älteren Stand, ohne Auswirkung auf die Aussage. test-328: 0 FAIL, "ALLE PRÜFUNGEN BESTANDEN".

Code reference: DOCS/probe/geraetelauf.md:134
Code reference: DOCS/artifacts/docs-328-geraetelauf/durchgang.log:1

**Implementierer:** (nicht beteiligt)

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Alle acht Punkte bewiesen; Tests: 1700 Server-Tests bestanden, 0 fehlgeschlagen, 0 übersprungen; DurchgangUITests 1 bestanden. Offen zur Behebung vor dem Zusammenführen: F001 (MEDIUM, Heim-Pfad in durchgang.log), danach F002 bis F004 (LOW).

## Geprüfte Dateien

- sha256:d01ef8054717a4a428c14a0659047f336094648f18421fcdae12ca2b23d22ac8  CLAUDE.md
- sha256:3bff087ac08de540b87d358e4d69cf0f457a36b307351122a180e511bd08cffe  DOCS/abschluss/229-gesamtabschluss.md
- sha256:7149b982cc699584526a3b8bbfb125ae782d24c6b6954050a3acf0157098609f  DOCS/artifacts/docs-328-geraetelauf/durchgang.log
- sha256:e8f0df7a7f0fb3955c7d15a8346d5a3481172577edf73c9d7486a554b2b938fd  DOCS/context/docs-328-geraetelauf.md
- sha256:47d079ad0d604ec0fad364ab5096b5d298d8edb612edb4569241ad96eb0611ca  DOCS/probe/auftragsliste.md
- sha256:fd821fe76205ba22173f5971f180d45be1ad7ab50aa3f9349b800af0685a0b91  DOCS/probe/geraetelauf.md
- sha256:7119d7f9e5e58b8e12dace1b9dd346685eee28b6c4be6cd349df97126c8031e6  DOCS/probe/protokoll-durchgang.md
- sha256:7b1f284a1c7a8377de58eba2661c8d51660fea95f0864b5cbd5e88280bd296c7  DOCS/specs/fast/docs-328-geraetelauf.md
- sha256:edfec30126c88b86f149e25f4cb51d4301d97125c4a866db45b223ac86a60339  LeanHealthTimerUITests/DurchgangUITests.swift
- sha256:eef957591a1bda1a88bc930d0762c5fba86a36b72c9293d58b06c8d229d203fb  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- sha256:1c30ce3dbda6662baa7dc634a5da5d3c565f2148daa5b6cf58eb3aaa7885cfa2  Scripts/kettenprobe.sh
- sha256:c154fa2364db9a389b2283f617c5695f5738ca6defcbf4d7b8629848fe4abc0e  Scripts/modellprobe.sh
- sha256:2e81e371d56e74a427a4c1bafff4333f75d35c9f482af9ffdaca5299d45f2f6d  Scripts/probe-vorbedingungen.sh
- sha256:05bbd803209870956213c204ba0af93240eadd981c8a40a71cf638086ef3d19e  Tests/release/test-229-8-abschluss.sh
- sha256:e6459571cb5004821c1d4dcdd111077031315f12308d5ec6287216457dc847a0  Tests/release/test-234-sprache.sh
- sha256:26705e05aa134a78c3535eec92d0fdc76bd829ae8b90a9731d004b7df61828f3  Tests/release/test-328-durchgang.sh
- sha256:c30726ae6dd304af4880a8ea947a231dc8087cd2433604aab96d2ad8f0817622  server/test/modellprobe.test.ts
- sha256:e52045435c17bb0a5f07cdcbdb1e624101a0ac0904fd397281ad2d4ad87ea83e  server/test/probe/modell.ts

## Prüfbasis

- base: 0649640358781b3d366c1ede1c2798333b06c29b
- blob:3af6e9036e9bfcb9b1dec9ad572e91ced2b6a409  CLAUDE.md
- blob:53db27cdf32ef7e3eecfcbf0e2ae173beff22bb8  DOCS/abschluss/229-gesamtabschluss.md
- blob:6e4c86b7dbe93f0fca731d935e0f8dd2c66aeee6  DOCS/artifacts/docs-328-geraetelauf/durchgang.log
- blob:c78215641fac063ee07f5727554d351df38447e6  DOCS/context/docs-328-geraetelauf.md
- blob:eea7bebbdba3c25aebe8329b31a704e0ca6240a6  DOCS/probe/auftragsliste.md
- blob:a6b184036a64ddf3fc6248b57116285ddb68c74c  DOCS/probe/geraetelauf.md
- blob:418c6595d83175fa8de6e66ee8ea15532e555432  DOCS/probe/protokoll-durchgang.md
- blob:b4dd8fc8054efb31ce777e6e0e26e762bd69f23c  DOCS/specs/fast/docs-328-geraetelauf.md
- blob:220655e97f655e34eb0403dcd8368e29aad8a5a0  LeanHealthTimerUITests/DurchgangUITests.swift
- blob:ca1fa7a953e9925ec11da9057e25a1cd816a06c3  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- blob:111f8db690877c097a00458eb06ae793f3db3daa  Scripts/kettenprobe.sh
- blob:10b576accda9f4831a10b0f34aa9cc298e2bd0a4  Scripts/modellprobe.sh
- blob:92e42095801386c3c0739876a0d8e1f7b83d6d1a  Scripts/probe-vorbedingungen.sh
- blob:0beef94fe636f6b6765b0dd2639f742d60133b14  Tests/release/test-229-8-abschluss.sh
- blob:bddd03a25061a2bdcb726486047569fc37ba7fa9  Tests/release/test-234-sprache.sh
- blob:70817bebebda44fa3ebe23bc4170ca307033989c  Tests/release/test-328-durchgang.sh
- blob:5a8841716a5993a134f4b51c2d386eb59e6bbea8  server/test/modellprobe.test.ts
- blob:3e3ab413b3fec73c02287787da0c2e595de83da3  server/test/probe/modell.ts
- fp:cc6f3d9eff5075cd7f89bbe2a25b000f2dfc291ca8ae636e6b5e4a221d9c80e8  CLAUDE.md
- fp:58300d5517b339bea116a6e01046c0c3298aa2b8ec0c719d2825ef5dc30d0bbe  DOCS/abschluss/229-gesamtabschluss.md
- fp:98363a709e7e51587e244597cfa935090fb4becb97a4f9e5506260bced420d9a  DOCS/artifacts/docs-328-geraetelauf/durchgang.log
- fp:66e3e19a6ef6824fb853bbe3d13e63a749e3875b93c57046d7a2bda66ce249a1  DOCS/context/docs-328-geraetelauf.md
- fp:59be6a0da163cf6c42c5838512aca8efe959d0c91ed2482c5a7beca817597777  DOCS/probe/auftragsliste.md
- fp:451722f71b94c71117d927a26bf070a8b0a8ac11de3644141e7818cfc0a1e355  DOCS/probe/geraetelauf.md
- fp:2b5e0a80b0263837bf78f20382bdb8b5fafb54e2f9e8f18db1cbc0775e7da0ba  DOCS/probe/protokoll-durchgang.md
- fp:449f6a56d2308e25f90792bb056d2a48a0f9126a0170947f5b892b289291ec07  DOCS/specs/fast/docs-328-geraetelauf.md
- fp:26b850e01b34c579618c1d947279176d1501658ec3a2139a9396071767d27250  LeanHealthTimerUITests/DurchgangUITests.swift
- fp:9ff07194147fae424d3da332eedfcd2b1bf9048bc39bbc95efd131b1ef269734  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- fp:d768f2b284ddd85b82d77b616221b5c559d0dc49adf456a6062c0099aafc07b1  Scripts/kettenprobe.sh
- fp:26d010bc6b6e453b81dd53bcdbc7a82a034198c15c6b2e457cf3a6a17d8112f2  Scripts/modellprobe.sh
- fp:66afb1c7db5331c72b1227bfce37ac8781421fe39fdaddff2703415dda3cd028  Scripts/probe-vorbedingungen.sh
- fp:7d267280234c2d10e9db9707c80946a52c339e970f3f5913e87c38c1248f55be  Tests/release/test-229-8-abschluss.sh
- fp:1c014b57738e6c91c45295ff282221b8a4a1b2a374424757e60b899b2dae5dd3  Tests/release/test-234-sprache.sh
- fp:a5d0dcae86c1250ff6a9dbd9a6e035d86bf0e7903ce27d69c619420b66e06be1  Tests/release/test-328-durchgang.sh
- fp:dc9ab6bbf2c8ca1dc63af0583467585eda3ab755c6804bc1596ccde5730cfa7e  server/test/modellprobe.test.ts
- fp:9baee784e169cc6a25da626c60e25b19133280ca8e4a1ede49000863b79633a6  server/test/probe/modell.ts
