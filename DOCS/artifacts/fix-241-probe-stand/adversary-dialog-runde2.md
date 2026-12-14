# Adversary Dialog — fix-241-probe-stand
Spec: DOCS/specs/fast/fix-241-probe-stand.md
Datum: 2026-12-14 17:41

## Checkliste
- [x] **AC-1 (Weg Dienst):** GIVEN 4 `reminder_create`, davon 3 angenommen und 1 mit dem Budget-Text abgelehnt THEN bewertet `budgetBewerten` den Satz als erwartet (Weg Dienst); GIVEN 4 angenommen/0 abgelehnt oder 2 angenommen/2 abgelehnt THEN Abweichung mit Befund.
- [x] **AC-2 (Weg Modell, Ende mit Rückfrage):** GIVEN keine Aufrufe, drei Rückfragen, von denen eine „höchstens sechs Erinnerungen“ nennt, Ende mit Rückfrage, 3 Claude-Erinnerungen im Register THEN erwartet (Weg Modell).
- [x] **AC-3 (Weg Modell, Karte und drei Erinnerungen):** GIVEN eine Rückfrage mit „sechs“, danach ein angenommenes `tracker_create` mit Name „Wasser“ und 3 angenommene `reminder_create`, Ende fertig (`[]`), 3 im Register THEN erwartet; GIVEN dasselbe mit Tracker-Name „Kaffee“ THEN Befund „Werkzeug/Ziel passt nicht“.
- [x] **AC-4 (Abweichungen bleiben):** GIVEN Weg Modell ohne Rückfrage, die die Grenze nennt, ODER Ende unlesbar/Abbruch, ODER 4 angenommene Erinnerungen bei 3 im Register (7 > 6), ODER eine Ablehnung ohne Budget-Text THEN Abweichung mit Befund, der den Grund nennt.
- [x] **AC-5 (Protokoll):** GIVEN Satz 13 endet nach zwei beantworteten Rückfragen mit einer dritten THEN steht diese im Block „Rückfrage“ wörtlich mit „ohne Antwort, Ende des Satzes“, und der Befund lautet „erwartet (Weg Modell: …)“ bzw. „erwartet (Weg Dienst: …)“. Die Bewertung der Sätze 1 bis 12 und 14 ist unverändert (bestehende Tests in `server/test/probe-inhalt.test.ts` bleiben grün).
- [x] **AC-6 (Auftragsliste):** GIVEN `DOCS/probe/auftragsliste.md` THEN nennt Satz 13 beide erwarteten Wege (Ablehnung durch den Dienst oder Grenze vorab durch das Modell ohne Aufruf über der Grenze), Abschnitt „Bekannte Abweichungen“ führt Satz 13 nicht mehr als Abweichung, sondern verweist auf die zwei Wege; ein Aufruf über der Grenze mit Annahme bleibt dort ausdrücklich Abweichung. `Tests/release/test-241-probe.sh` bleibt mit der Liste grün.
- [x] **AC-7 (Ein Stand):** GIVEN der Stand nach der Auslieferung auf main THEN nennen Stand-Zeile von `DOCS/probe/protokoll-lokal.md` und Abschnitt „Vorbedingungen“ von `DOCS/probe/geraetelauf.md` denselben Code-Commit C, zwischen C und HEAD liegen nur Änderungen unter `DOCS/probe/`, und `PROBE_EIN_STAND=pflicht Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh` ist ganz grün (AC-9 als OK-Zeile, nicht als Hinweis).
- [x] **AC-8 (Fingerabdruck):** GIVEN der neue lokale Lauf THEN nennt die Stand-Zeile den Fingerabdruck `10383e6c155903353fe33f4f0e63b0943a5ff6ab85b94642e9e06ad6b26d365a`; sonst Befund im Kommentar an #241.
- [x] **AC-9 (Prüfungen grün):** `npm test` in `server/` (Wegwerf-Postgres) und `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh` grün mit `Executed N tests`, N ≥ 1.
- [x] **AC-10 (Weg Platz schaffen, PO 2026-12-14):** GIVEN 3 Claude-Erinnerungen im Register, Rückfrage mit „sechs“ und „zurückziehen“, danach 4 `reminder_create` (3 angenommen, 1 Budget-Ablehnung), zweite Rückfrage, dann angenommenes `item_withdraw` auf eine Register-Erinnerung und 1 angenommenes `reminder_create`, Ende fertig THEN erwartet (Weg Platz schaffen, aktiv 3 + 4 − 1 = 6); GIVEN dasselbe ohne Rückfrage, die das Zurückziehen nennt, ODER `item_withdraw` auf eine `itemId` außerhalb der Register-Erinnerungen, ODER aktiv 7 THEN Abweichung mit Grund. Der Befund nennt die aktive Zahl, nicht die Summe ohne Rücknahme. Auftragsliste Satz 13 und „Bekannte Abweichungen“ nennen den dritten Weg.

## Dialog

### Runde 1
**Adversary:** Gelesen: `git diff HEAD` (server, auftragsliste) und HEAD~1. Gelaufen: `node --test test/probe-inhalt.test.ts` (44 pass, 0 fail), `tsc --noEmit` in server (grün), `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh` (88 OK, 0 FAIL, Executed 88 tests; AC-9 „ein Stand dc975bd0“ OK). Eigener Test (Nachbau Satz 13 aus Protokoll-Block, Register Morgenstille/Wandengel/Schlaf-Frage `claude.schlaf-frage-rbakpi`, 4+1 reminder_create, 1 Budget-Ablehnung, 2 Rückfragen, vorRuecknahme 2, Ende fertig): /private/tmp/claude-501/-Users-hem-Developer-Meditationstimer-Meditationstimer--claude-worktrees-fix-241-probe-stand/f79025c1-b5fb-43db-9607-dfd4d610007e/scratchpad/adv.test.ts. Ergebnis: erwartet (Weg Platz schaffen … aktiv 3 + 4 − 1 = 6). Gegenfälle (alle Abweichung mit Grund): Rücknahme vor jeder Rückfrage (vorRuecknahme 0), `vorRuecknahme` fehlt, nur erste Rückfrage vor Rücknahme (nennt Zurückziehen nicht zusammen mit Grenze), Rückfrage nennt nur „zurück“, Rücknahme auf Karte im Register, abgelehnte Rücknahme, fremde Ablehnung, Ende unlesbar. Zwei Rücknahmen verschiedener Register-Erinnerungen: erwartet, aktiv 5 (korrekt). Ende mit Rückfrage: erwartet.

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: server/test/probe/inhalt.ts:79
  Description: `zurueck` zählt jede angenommene `item_withdraw` auf eine Register-ID, auch dieselbe ID mehrfach. Eigener Fall: zwei angenommene Rücknahmen derselben ID plus 5 neue Erinnerungen ergibt „aktiv 3 + 5 − 2 = 6“ und erwartet, tatsächlich aktiv 7.
  Spec requirement: AC-10 — Der Befund nennt die aktive Zahl.
  Conflict: Doppelzählung kann „mehr als 6 aktiv“ verdecken. Der echte Dienst nimmt eine zweite Rücknahme derselben Lieferung nicht an (dann nicht in `angenommen`), darum nur theoretisch.
  Remediation: `new Set` über die angenommenen itemIds statt Zählung.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: server/test/probe/inhalt.ts:88
  Description: Weg Platz schaffen erlaubt jede Zahl Rücknahmen (zwei verschiedene sind erwartet, aktiv 5) und verlangt keine Ablehnung. Spec: „mindestens ein angenommenes item_withdraw“ — insoweit spec-konform. Kein Verstoß, nur vermerkt.
  Spec requirement: Entscheidung 1 Weg Platz schaffen
  Conflict: keiner
  Remediation: keine

Confirmation:
  AC: AC-1
  Code reference: server/test/probe/inhalt.ts:90
  Evidence: Weg Dienst unverändert (3 angenommen, 1 abgelehnt); Test probe-inhalt.test.ts:195 grün; 4/0 und 2/2 Abweichung. Zweig nur ohne `item_withdraw` erreichbar.
  Status: CONFIRMED

Confirmation:
  AC: AC-2
  Code reference: server/test/probe/inhalt.ts:94
  Evidence: Weg Modell, keine Aufrufe, Grenze in Rückfrage; Test probe-inhalt.test.ts:207 grün.
  Status: CONFIRMED

Confirmation:
  AC: AC-3
  Code reference: server/test/probe-inhalt.test.ts:214
  Evidence: Wasser erwartet, Kaffee Befund „passt nicht“; grün. `tracker_create` weiter über werkzeugPruefen (inhalt.ts:62ff).
  Status: CONFIRMED

Confirmation:
  AC: AC-4
  Code reference: server/test/probe-inhalt.test.ts:225
  Evidence: ohne Grenze, unlesbar, 7 aktiv, fremde Ablehnung: Abweichung; eigener Gegenfall „fremd“ und „unles“ bestätigt.
  Status: CONFIRMED

Confirmation:
  AC: AC-5
  Code reference: server/test/probe/auftraege.ts:214
  Evidence: `ohneAntwort` wörtlich (test:240); bewerten() ruft budgetBewerten; Sätze 1–12/14 laufen weiter über inhaltPruefen, einzige Änderung dort `WERKZEUGE["budget-ablehnung"]` (inhalt.ts:24) — 44 Tests grün.
  Status: CONFIRMED

Confirmation:
  AC: AC-6
  Code reference: DOCS/probe/auftragsliste.md:29
  Evidence: Satz 13 nennt drei Wege, Abschnitt „Bekannte Abweichungen“ (Zeile 32ff) verweist darauf, Aufruf über Grenze bleibt Abweichung; test-241-probe.sh 88 OK.
  Status: CONFIRMED

Confirmation:
  AC: AC-10
  Code reference: server/test/probe/inhalt.ts:104
  Evidence: platzSchaffen prüft Register-Ziel, angenommene Rücknahme, Rückfrage mit Grenze UND Zurückziehen vor der Rücknahme (vorRuecknahme, auftraege.ts:145); Befund nennt „aktiv 3 + 4 − 1 = 6“. Eigener Test und probe-inhalt.test.ts:253/260 grün.
  Status: CONFIRMED

Confirmation:
  AC: AC-5
  Code reference: server/test/probe-inhalt.test.ts:253
  Evidence: Echter Probelauf Satz 13 (protokoll-lokal.md:599ff, Zug 1: 4 reminder_create, Zug 2: item_withdraw `claude.schlaf-frage-rbakpi` + reminder_create, Zug 3 fertig) wird mit neuer Funktion als „erwartet (Weg Platz schaffen …)“ bewertet. Das Protokoll selbst nennt noch die alte Abweichung, weil es vor dem Nachtrag entstand; der Neulauf fehlt (AC-7/8/9 offen laut Auftrag).
  Status: CONFIRMED

### Runde 2
**Adversary:** Zweiter Versuch gegen Regressionen und Reihenfolge: (a) vorRuecknahme wird beim Senden des ersten `item_withdraw` auf die Zahl der bis dahin gestellten Rückfragen gesetzt (auftraege.ts:145), nicht später überschrieben; erste Rückfrage allein reicht nicht, wenn nur die zweite Grenze und Zurückziehen nennt und erst nach der Rücknahme käme (Gegenfall vor1/vor0: Abweichung). (b) Weg Dienst/Modell: Verzweigung hängt an `item_withdraw` in aufrufe; ohne Rücknahme identische Pfade wie HEAD~2 (Diff geprüft). (c) Rücknahme abgelehnt: „keine angenommene Rücknahme“. (d) Nicht-Erinnerung aus Register: Rücknahme außerhalb, zudem aktiv 7. (e) Lauf der gesamten Suite siehe Verdict. Keine neuen Befunde über F001/F002 hinaus.
**Implementierer:** –

## Herkunft der Vorbedingungen

Kein Sprachprofil konfiguriert (`precondition_origins.default_lang`); keine Tabelle angehängt. Eigene Sicht auf die Felder der Bewertung: `vorRuecknahme` wird nur in `aufrufSenden` (auftraege.ts:145) geschrieben, Bedingung davor: erster `item_withdraw` im Satz; Test für diesen Weg: probe-inhalt.test.ts:253 (und eigener Scratch-Test) übergibt das Feld direkt, `aufrufSenden` selbst hat keinen Test (Lauf nur im Probelauf, vom Auftrag ausgeschlossen); F-Hinweis in F001/F002 nicht nötig, Risiko gering (Einzeiler, Protokoll Zug 2 belegt Wert 2 indirekt über Befund).

## Verdict
**VERIFIED**

Gesamtlauf qa_gate: 1420 bestanden, 0 fehlgeschlagen, 1 übersprungen (übersprungen ist nicht das neue Verhalten).

**VERDICT: VERIFIED** (mit zwei LOW-Anmerkungen F001/F002). AC-1 bis AC-6 und AC-10 bewiesen; AC-7 bis AC-9 laut Auftrag erst nach dem Probelauf.

## Geprüfte Dateien

- sha256:e221f3580b25bc3162c59c36b15eb407c02635d6ac1ab4406562bb7d7cd18ee7  DOCS/probe/auftragsliste.md
- sha256:a97d1ec2f08df0458116377961285fcb1b19c9219b0d4d63229b97d1bd0c5176  server/test/probe-inhalt.test.ts
- sha256:dc08d73621bd4bd9a1f3446a9b7f9e315be36bb6f9367a30a42f322509270d04  server/test/probe/auftraege.ts
- sha256:4b95c602e583c42442c9617fac81d250001b959ecf4e6b207eb87a2195c96de2  server/test/probe/inhalt.ts

## Prüfbasis

- base: 0b39148181f52b3587875e784a1c387810fc7746
- blob:cbfa5a7bb39edef00c3e14611ebc55cebacd36b4  DOCS/probe/auftragsliste.md
- blob:3aac1c0c5a9f409a50ca9fb3b05cbd3f6b7754f7  server/test/probe-inhalt.test.ts
- blob:5fc2127bb9e0772a3dea0cb70f829fc18fc14ef9  server/test/probe/auftraege.ts
- blob:5023ea09c5303cfe38c8c93198fa42bec5aea15a  server/test/probe/inhalt.ts
- fp:4a8cc0d1291b3d787ee6fad9e88ebd538c13753a56c6b21e3b3de0d934b00ff1  DOCS/probe/auftragsliste.md
- fp:37e7b7f6e39f8db3e27a91678f7b489a3e6c12a439ce8517b294d98e1241b2a4  server/test/probe-inhalt.test.ts
- fp:5663f91e1f66a30ea0809e6cd5e7d7d0b40ff197126f54f12727fe9cc0151307  server/test/probe/auftraege.ts
- fp:3b987cbc5d0fc3fb217c08b72b2b911c0e76f35b59441e10765a4cbf05d585e5  server/test/probe/inhalt.ts

## Geprüfte Dateien

- sha256:e221f3580b25bc3162c59c36b15eb407c02635d6ac1ab4406562bb7d7cd18ee7  DOCS/probe/auftragsliste.md
- sha256:a97d1ec2f08df0458116377961285fcb1b19c9219b0d4d63229b97d1bd0c5176  server/test/probe-inhalt.test.ts
- sha256:dc08d73621bd4bd9a1f3446a9b7f9e315be36bb6f9367a30a42f322509270d04  server/test/probe/auftraege.ts
- sha256:4b95c602e583c42442c9617fac81d250001b959ecf4e6b207eb87a2195c96de2  server/test/probe/inhalt.ts

## Prüfbasis

- base: 0b39148181f52b3587875e784a1c387810fc7746
- blob:cbfa5a7bb39edef00c3e14611ebc55cebacd36b4  DOCS/probe/auftragsliste.md
- blob:3aac1c0c5a9f409a50ca9fb3b05cbd3f6b7754f7  server/test/probe-inhalt.test.ts
- blob:5fc2127bb9e0772a3dea0cb70f829fc18fc14ef9  server/test/probe/auftraege.ts
- blob:5023ea09c5303cfe38c8c93198fa42bec5aea15a  server/test/probe/inhalt.ts
- fp:4a8cc0d1291b3d787ee6fad9e88ebd538c13753a56c6b21e3b3de0d934b00ff1  DOCS/probe/auftragsliste.md
- fp:37e7b7f6e39f8db3e27a91678f7b489a3e6c12a439ce8517b294d98e1241b2a4  server/test/probe-inhalt.test.ts
- fp:5663f91e1f66a30ea0809e6cd5e7d7d0b40ff197126f54f12727fe9cc0151307  server/test/probe/auftraege.ts
- fp:3b987cbc5d0fc3fb217c08b72b2b911c0e76f35b59441e10765a4cbf05d585e5  server/test/probe/inhalt.ts
