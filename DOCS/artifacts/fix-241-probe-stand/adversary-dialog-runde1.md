# Adversary Dialog — fix-241-probe-stand
Spec: DOCS/specs/fast/fix-241-probe-stand.md
Datum: 2026-12-14 17:30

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

## Dialog

### Runde 1
**Adversary:**
Lauf: `cd server && node --test test/probe-inhalt.test.ts` = 42 pass, 0 fail. Eigene Gegenfälle: /private/tmp/claude-501/-Users-hem-Developer-Meditationstimer-Meditationstimer--claude-worktrees-fix-241-probe-stand/f79025c1-b5fb-43db-9607-dfd4d610007e/scratchpad/adv.test.ts (alle Ausgaben wie unten). `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh`: 87 OK, 1 FAIL (nur AC-9 „ein Stand“: Stand-Zeile 17963505 vs. Vorbedingungen 91970e00, wie angekündigt).

Confirmation:
  AC: AC-1
Code reference: server/test/probe/inhalt.ts:80
  Evidence: Weg Dienst 3 angenommen/1 Budget-Ablehnung erwartet; 4/0 -> "7 Erinnerungen"-Abweichung; 2/2 und gemischte Ablehnung (Budget + "Ziel fehlt") -> Abweichung mit Grund (eigener Fall "gemischt").
  Status: CONFIRMED

Confirmation:
  AC: AC-2
Code reference: server/test/probe/inhalt.ts:85
  Evidence: keine Aufrufe, Rückfrage mit "sechs", Ende rueckfrage, Register 3 -> "erwartet (Weg Modell: ...)"; Ende "zuege" und Ende fertig ohne Grenzfrage -> Abweichung.
  Status: CONFIRMED

Confirmation:
  AC: AC-3
Code reference: server/test/probe/inhalt.ts:55
  Evidence: tracker_create "Wasser" erlaubt, "Kaffee", fehlender Name, kleingeschrieben "wasser" und fremdes Werkzeug (item_withdraw) -> Abweichung mit Werkzeug-Befund.
  Status: CONFIRMED

Confirmation:
  AC: AC-4
Code reference: server/test/probe/inhalt.ts:76
  Evidence: 3+4=7 (und Register 7) -> Abweichung; Register 5 + 3 -> "8"; Ende unlesbar im Weg Modell -> Abweichung; "budget-ablehnung"-Einträge im Register werden nicht doppelt gezählt (eigener Fall, 3+3=6 erwartet). Grenz-Regex: "6:30", "6.30", "16", "2026" kein Treffer.
  Status: CONFIRMED

Confirmation:
  AC: AC-5
Code reference: server/test/probe/auftraege.ts:187
  Evidence: dritte Rückfrage -> ende "rueckfrage", fragen enthält ohneAntwort(...) wörtlich, fragenText enthält alle drei; Sätze ausser 13 laufen unverändert über inhaltPruefen/zahlen (bewerten, Zeile 215); 42/42 bestehende Tests grün; release-Test "Rückfrage-Vermerk je Satz (14 von 14)" OK.
  Status: CONFIRMED

Confirmation:
  AC: AC-6
Code reference: DOCS/probe/auftragsliste.md:29
  Evidence: Satz 13 nennt beide Wege; "Bekannte Abweichungen" verweist auf zwei Wege und nennt Annahme über der Grenze ausdrücklich als Abweichung (Zeile 35-40); test-241-probe.sh ausser AC-9 grün.
  Status: CONFIRMED

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
Code reference: server/test/probe/inhalt.ts:85
  Description: Regex /sechs|\b6\b(?![:.]\d)/i erkennt die Grenze auch in "Um 6 Uhr?", "Um 6,30 Uhr?", "6:" (Uhrzeit-Rückfrage ohne Bezug zum Limit). Ausgeführt: erwartet=true mit "Grenze genannt".
  Spec requirement: AC-4 — ohne Rückfrage, die die Grenze nennt, Abweichung
  Conflict: Falsch-positiv, ein Lauf kann Weg Modell als erwartet melden, ohne dass das Modell die Grenze nannte (nur wenn zugleich Register+Neu <= 6 und Ende passt).
  Remediation: auf "höchstens 6|maximal 6|6 Erinnerungen|sechs" eingrenzen oder "6" nur mit Nähe zu "Erinnerung".

Finding:
  ID: F002
  Severity: MEDIUM
  Category: spec_violation
Code reference: server/test/probe/inhalt.ts:80
  Description: Weg Dienst ignoriert `ende`: Mit Budget-Ablehnung, 3 angenommen/1 abgelehnt gilt der Satz als erwartet auch bei Ende "unlesbar" oder "zuege". Zudem prüft Weg Dienst nicht, dass Register + Neu genau 6 ergibt (Register 0, 3+1 -> erwartet, ausgeführt).
  Spec requirement: AC-4 — "Ende unlesbar/Abbruch ... THEN Abweichung"; Entscheidung 1 sagt für Weg Dienst nichts zu Ende (AMBIGUOUS)
  Conflict: AC-4 formuliert Ende-Abbruch unter Weg Modell; unklar, ob auch für Dienst gewollt. Bei Register 0 (frühere Sätze ausgefallen) belegt die Ablehnung der vierten Erinnerung keine echte Sperre bei 6.
  Remediation: Entscheidung des Tech Leads/Spec: Ende fertig/rueckfrage auch für Weg Dienst verlangen oder dokumentieren, dass es egal ist.

Offene Beweisforderungen für Runde 2:
- AC-7/AC-8: neues Protokoll (Stand-Zeile = Vorbedingungen = Code-Commit C; nur DOCS/probe/ zwischen C und HEAD; Fingerabdruck 10383e6c...); `PROBE_EIN_STAND=pflicht` Lauf ganz grün.
- AC-5 am echten Protokoll: Block Satz 13 mit „ohne Antwort, Ende des Satzes“ und Befund „erwartet (Weg ...)“.
- AC-9: `npm test` in server/ (Wegwerf-Postgres) nicht von mir gelaufen; Beleg verlangt; `git diff C..HEAD --stat` ausserhalb DOCS/probe/ leer.
- F001/F002 Entscheidung.
**Implementierer:**
- F001 (LOW): bleibt. Die Spec (Entscheidung 1, Weg Modell) legt die Grenze als „sechs“ oder „6“ fest; der Regex schließt Uhrzeiten mit Minuten aus und folgt damit der Spec wörtlich. Ein Falsch-Positiv („um 6 Uhr“) kann den Satz nur dann als erwartet werten, wenn zugleich keine Ablehnung, Ende Rückfrage/fertig und höchstens 6 Erinnerungen vorliegen, also nie bei einer Überschreitung der Grenze. Engere Regel wäre eine Spec-Änderung.
- F002 (MEDIUM): bleibt, spec-konform. Weg Dienst ist in der Spec (Entscheidung 1) ohne Bedingung an das Satzende definiert; die Wirkung der Sperre ist mit 3 angenommen und 1 Budget-Ablehnung belegt, ein späteres unlesbares Ende ändert daran nichts. Register 0 plus 3+1 kann im Lauf nicht auftreten, weil der Dienst bei 3 Claude-Erinnerungen nicht ablehnt; die Summe über 6 ist für beide Wege geprüft.
- AC-9 `npm test`: Beleg aus der Implementierung, 1638 bestanden, 0 fehlgeschlagen (Wegwerf-Postgres), `npm run typecheck` sauber; Ausgabe im Scratchpad suite.txt. AC-7/AC-8 und AC-5 am echten Protokoll folgen in Runde 2 nach dem Probelauf auf Stand C.

### Runde 2
**Adversary:**
Selbst geprüft: `git diff --stat HEAD~1 HEAD` = nur DOCS/probe/geraetelauf.md und DOCS/probe/protokoll-lokal.md; Stand-Zeile (Zeile 3) nennt Code dc975bd0 = HEAD~1, server/ dc975bd0, Fingerabdruck 10383e6c...d365a (AC-8); geraetelauf.md Vorbedingungen "auf Code dc975bd0". `PROBE_EIN_STAND=pflicht Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh` selbst wiederholt: 88 OK, 0 FAIL, Executed 88 tests. `node --test test/probe-inhalt.test.ts`: 42 pass. `npm test` (1638) nur als Implementierer-Angabe, nicht selbst wiederholt (Wegwerf-Postgres).

Confirmation:
  AC: AC-7
Code reference: DOCS/probe/protokoll-lokal.md:3
  Evidence: Stand-Zeile und Vorbedingungen nennen denselben Code-Commit dc975bd0; zwischen C und HEAD nur DOCS/probe/; Ein-Stand-Lauf grün.
  Status: CONFIRMED

Confirmation:
  AC: AC-8
Code reference: DOCS/probe/protokoll-lokal.md:3
  Evidence: Fingerabdruck 10383e6c155903353fe33f4f0e63b0943a5ff6ab85b94642e9e06ad6b26d365a.
  Status: CONFIRMED

Confirmation:
  AC: AC-9
Code reference: DOCS/probe/geraetelauf.md:28
  Evidence: Release-Test 88/0 selbst gelaufen; probe-inhalt 42/42 selbst; npm test laut Implementierer 1638/0 (nicht selbst).
  Status: CONFIRMED

Finding:
  ID: F003
  Severity: MEDIUM
  Category: spec_violation
Code reference: server/test/probe/inhalt.ts:72
  Description: Register-Zählung zieht Rücknahmen (item_withdraw) nicht ab. Im echten Lauf zog das Modell eine eigene Erinnerung zurück, lieferte vier neue; aktiv waren höchstens 6, der Befund meldet aber "mehr als 6 ... 3 + 4 = 7". Der Befund-Text ist irreführend; die Abweichung entsteht zusätzlich durch Werkzeug item_withdraw und "4 angenommen" (Weg Dienst: der angenommene item_withdraw zählt in l.angenommen).
  Spec requirement: Entscheidung 1 — Register plus hier angenommene reminder_create höchstens 6 (spec-wörtlich ohne Abzug); dritter Weg "Platz schaffen" nicht geregelt
  Conflict: Die Bewertung ist spec-wörtlich korrekt (Abweichung), aber ob Zurückziehen zum Platzschaffen erlaubt ist und wie gezählt wird, ist Entscheidung des Tech Leads.
  Remediation: Befund an Tech Lead; ggf. Spec um dritten Weg erweitern und Rücknahmen netto zählen.

AC-5 am echten Protokoll: Lauf endete mit "fertig", nicht mit dritter Rückfrage; Weg "ohne Antwort" nur durch Unit-Test (ohneAntwort) und Code (auftraege.ts:187) belegt, nicht durch Lauf. Befund im Protokoll hat korrektes Format "Abweichung: ...; erwartet war: ...".
F001/F002: Begründung des Implementierers akzeptiert (spec-wörtlich), bleiben LOW/MEDIUM als Hinweis, nicht blockierend.
**Implementierer:**

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**AMBIGUOUS**

AC-1 bis AC-9 sind belegt (AC-5 am echten Protokoll nur zum Teil: der Weg "ohne Antwort" ist durch Unit-Test und Code belegt, der Lauf endete mit "fertig"). Tests: Release-Test 88 OK, 0 FAIL (selbst, mit PROBE_EIN_STAND=pflicht), probe-inhalt 42 pass, 0 fail; npm test 1638 laut Implementierer. Offen für den Tech Lead: F003, der echte Lauf zeigt einen dritten Weg (Platz schaffen per item_withdraw), den die Spec nicht kennt; Satz 13 bleibt im Protokoll Abweichung, und die Summe "7" zählt die Rücknahme nicht ab. Dazu F001 (LOW, Falsch-Positiv "um 6 Uhr") und F002 (Weg Dienst ignoriert Ende). Keine Spec-Verletzung durch die Implementierung, aber eine Spec-Lücke, die ein Mensch entscheiden muss.

## Geprüfte Dateien

- sha256:a58278e0eaa5d0fe624f567e2498f74ec517dec8b1c74f3fbe4e13a8f18e344c  DOCS/probe/auftragsliste.md
- sha256:a90d270334c0646bc86da5af7a41733181e285f35e43f0a9db541fbb83580ff1  DOCS/probe/geraetelauf.md
- sha256:3b944e9fc7ad016eb2cce073e2bfd6e27f0490a675a7ad34ebe82903fbc29676  DOCS/probe/protokoll-lokal.md
- sha256:514305f82e56a5eb96876102fd7a18ff8c3623238fd3629905540b16063ef944  server/test/probe/auftraege.ts
- sha256:1fb604dce142f681e3db344f0fe3a3e547c6675b6100cb8c8cc5373500f5564a  server/test/probe/inhalt.ts

## Prüfbasis

- base: 0b39148181f52b3587875e784a1c387810fc7746
- blob:371a3b8b3b9973f43a66244702e7d53f880295a5  DOCS/probe/auftragsliste.md
- blob:ea82f7ea3cb33c11ea65bd620b9f5f40f89b54d7  DOCS/probe/geraetelauf.md
- blob:be40f1eff77e9e2cfc53ef67a4d568c10a268dbe  DOCS/probe/protokoll-lokal.md
- blob:6d4eba8e3920c2a6bd29f5406a49f2bca6d3d3f3  server/test/probe/auftraege.ts
- blob:9dc58093d680250e6dd4f797a7c120ec3521e2dc  server/test/probe/inhalt.ts
- fp:d5096d9a4a5c00f5324044a9c81011be1e66953bee2f1de756105f76720b7dee  DOCS/probe/auftragsliste.md
- fp:cc0a7fa2bede7c66a228d2fb8d598cfba4572087dce27fd76b4d0c07d5aed5de  DOCS/probe/geraetelauf.md
- fp:c9199b779decc8db8cbd50e15a3a16602932e6ee987a3bd0dfc262cb13ad1888  DOCS/probe/protokoll-lokal.md
- fp:bc8dc2e777acceee0d115e9732cf69ef491f4661f6fddae8981ead3730bf4277  server/test/probe/auftraege.ts
- fp:f940ad5677854de42e5b55d2569b910f6c680c5ab1de63b144e7881c6d8ad134  server/test/probe/inhalt.ts
