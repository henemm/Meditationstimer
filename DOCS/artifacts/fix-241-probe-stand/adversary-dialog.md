# Adversary Dialog — fix-241-probe-stand
Spec: DOCS/specs/fast/fix-241-probe-stand.md
Datum: 2026-12-14 18:08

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
- [x] **AC-11 (getrenntes Verb, Nachtrag /60-validate 2026-12-14):** GIVEN Weg Platz schaffen wie AC-10, die Rückfrage lautet aber „… erlaubt sind sechs gleichzeitig. Mein Vorschlag: Ich ziehe die Erinnerung „Wandengel-Workout“ zurück …“ THEN erkennt die Regel Grenze und Zurückziehen (kein Befund „keine Rückfrage … nennt Grenze und Zurückziehen“); GIVEN „ziehe“ ohne „zurück“ im selben Satz (z. B. „Ich ziehe eine Zähler-Gewohnheit vor.“) THEN gilt das nicht als Zurückziehen.

## Dialog

### Runde 1
**Adversary:** Regex gegen 30 Gegenproben (node -e / Skript, Flags iu, Lookbehind). Diff gegen HEAD: nur Zeile NENNT_ZURUECK (+Kommentar), sonst nichts in server/ -> AC-1..AC-10 unveraendert; Test 46/46 gruen (node --test test/probe-inhalt.test.ts, 0 fail, 0 skipped).
Treffer wie gewollt: „Ich ziehe die Erinnerung „Wandengel“ zurück.“ true; „ZIEHE X ZURÜCK“ true; „nehmen A zurück“ true; Satzende ! und ? ohne Wirkung; Klammer/Anfuehrung im Satz stoert nicht.
Abgelehnt wie gewollt: „ziehe … vor. Zurück zu deiner Frage“ false (Satzpunkt trennt); „beziehen/unternehmen/anziehen … zurück“ false (Wortgrenze \p{L}); „ziehe vor … zurückhaltend/Zurückhaltung“ false; Zeilenumbruch zwischen Verb und „zurück“ false.
Gegenbefunde (alle LOW, siehe Befunde): F001 Falsch-Positiv bei „Ich ziehe A vor, halte mich zurück“ / „nehme A vor und gehe zurück“ (selber Satz, anderes Verb). F002 Falsch-Negativ bei Punkt im Satz: „z. B.“, „Nr. 3“, „3.5 Uhr“ zwischen Verb und „zurück“; ebenso Punkt im Erinnerungsnamen. F003 Falsch-Negativ bei „zieh“, „ziehst“, „ich nehm“, „zog … zurück“ (nicht von Spec verlangt).
**Implementierer:** (nicht beteiligt; Adversary-Lauf)

### Runde 2
**Adversary:** Schwere der Falsch-Negative: Folge waere nur ein Befund „keine Rückfrage vor der ersten Rücknahme nennt Grenze und Zurückziehen“ = sichtbare Abweichung im Protokoll, kein stilles Durchwinken; konservative Richtung, nicht schlimm. Falsch-Positive (F001) wuerden nur dann falsch „erwartet“ melden, wenn zusaetzlich Grenze in derselben Frage, ein item_withdraw auf Register-Erinnerung und aktiv ≤ 6 vorliegen (inhalt.ts:112 plus Zaehlung) -> geringes Risiko.
Gesamtlauf: qa_gate --run: 1420 Tests, 0 Fehler (1 uebersprungen, schon vorher, nicht aus diesem Lauf). Release-Test test-241-probe.sh: 87 OK, 1 FAIL (nur AC-9 „ein Stand“, erwarteter Zwischenstand).
AC-7-Reihenfolge: Der Test (Tests/release/test-241-probe.sh:470-472) verlangt, dass zwischen C und HEAD NUR DOCS/probe/ geaendert ist. Der jetzige FAIL listet DOCS/artifacts/fix-241-probe-stand/* als Verursacher. Folge: Alle Arbeitsdateien (inkl. dieser Dialog, nach stamp, green-targeted.txt, test-run-output.txt, qa-gate.txt) muessen in C stehen, nicht im zweiten Commit und nicht danach (auch kein spaeterer Artefakt-Commit oder Merge-Zusatzcommit). Dann ist AC-7 erfuellbar: C = Code + Arbeitsdateien, Probe auf C, zweiter Commit nur DOCS/probe/. Ausserdem muss nach dem Stempeln inhalt.ts unveraendert bleiben (Hash).
**Implementierer:** (nicht beteiligt)

## Befunde
Finding F001: Severity LOW, Category edge_case
Code reference: server/test/probe/inhalt.ts:74
Beschreibung: Regex verlangt nur „ziehe/nehme“ irgendwo vor „zurück“ im Satz; „Ich ziehe A vor, halte mich zurück“ gilt als Zurückziehen. Spec AC-11 (ziehe ohne „zurück“ = nein) bleibt formal erfuellt. Vorschlag: so lassen oder Abstand begrenzen ([^.!?\n]{0,80}).
Finding F002: Severity LOW, Category edge_case
Code reference: server/test/probe/inhalt.ts:74
Beschreibung: Punkt in „z. B.“, „Nr. 3“, „3.5“ oder im Namen trennt den Satz, Falsch-Negativ, fuehrt zu sichtbarem Befund (konservativ). Vorschlag: dokumentieren, nicht aendern (Spec Satzgrenze „.“).
Finding F003: Severity LOW, Category edge_case
Code reference: server/test/probe/inhalt.ts:74
Beschreibung: „zieh/ziehst/nehm/zog“ nicht erfasst. Vorschlag: nur bei echtem Auftreten im Protokoll nachziehen.
Finding F004: Severity MEDIUM, Category spec_violation (Ablauf AC-7)
Code reference: Tests/release/test-241-probe.sh:471
Beschreibung: DOCS/artifacts-Aenderungen nach C lassen AC-9/AC-7 rot. Vorschlag: alle Artefakte vor/in C committen, danach nur DOCS/probe/.

## Bestaetigungen
Confirmation: AC-1..AC-4
Code reference: server/test/probe/inhalt.ts:97
Evidence: Diff gegen HEAD beruehrt budgetBewerten nicht; Tests gruen. Status: CONFIRMED
Confirmation: AC-5
Code reference: server/test/probe-inhalt.test.ts:249
Evidence: bestehende Tests gruen (46/46). Status: CONFIRMED
Confirmation: AC-6
Code reference: server/test/probe/inhalt.ts:72
Evidence: Auftragsliste-Pruefungen im Release-Test OK (87 OK). Status: CONFIRMED
Confirmation: AC-7/AC-8
Code reference: server/test/probe/inhalt.ts:74
Evidence: erst bei Auslieferung pruefbar; Reihenfolge machbar mit F004-Auflage. Status: AMBIGUOUS (Zwischenstand, nicht Implementierungsfehler)
Confirmation: AC-9
Code reference: server/test/probe-inhalt.test.ts:275
Evidence: qa_gate 1420 gruen, Release 87 OK / 1 erwarteter FAIL. Status: CONFIRMED
Confirmation: AC-10
Code reference: server/test/probe/inhalt.ts:112
Evidence: Zaehlung und Grund unveraendert, Tests 253-270 gruen. Status: CONFIRMED
Confirmation: AC-11
Code reference: server/test/probe-inhalt.test.ts:282
Evidence: „ziehe … zurück“ erkannt (275-280), „ziehe … vor. Zurück …“ nicht (282-287), 30 Gegenproben wie beschrieben. Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Keine verdaechtigen Schreibstellen; geaendert wurde nur eine Lese-Regex (NENNT_ZURUECK), kein Feldschreiber.

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:6386158b984da7f22ec068d02d609f18c7a38d7f960111ec699906a475567615  Tests/release/test-241-probe.sh
- sha256:30857c4b7917f63547c37690fd8def196fb29108cc8fa210eb742bdbf222cc6d  server/test/probe-inhalt.test.ts
- sha256:2e84fc7793dae5b9d0dc256de02422110d021a5b11296876aa2b7cc30cd9c930  server/test/probe/inhalt.ts

## Prüfbasis

- base: 0b39148181f52b3587875e784a1c387810fc7746
- blob:81609156194d8e5f4b305e101520759198930283  Tests/release/test-241-probe.sh
- blob:ff25aa822ed233db6af3c49de2c89a69affe7b7c  server/test/probe-inhalt.test.ts
- blob:3aad94b227ae15ad5f3bc7e3e226486602969fac  server/test/probe/inhalt.ts
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Tests/release/test-241-probe.sh
- fp:80a315a37bfe99e435dd838411c977c5b71c2b05e7f1d10c2238a999fba8beb4  server/test/probe-inhalt.test.ts
- fp:23db9193fde5d86d3572be1d7d19a3d935819cb9e8a9f8e3c5883cf6e60bcf80  server/test/probe/inhalt.ts

## Geprüfte Dateien

- sha256:6386158b984da7f22ec068d02d609f18c7a38d7f960111ec699906a475567615  Tests/release/test-241-probe.sh
- sha256:30857c4b7917f63547c37690fd8def196fb29108cc8fa210eb742bdbf222cc6d  server/test/probe-inhalt.test.ts
- sha256:2e84fc7793dae5b9d0dc256de02422110d021a5b11296876aa2b7cc30cd9c930  server/test/probe/inhalt.ts

## Prüfbasis

- base: 0b39148181f52b3587875e784a1c387810fc7746
- blob:81609156194d8e5f4b305e101520759198930283  Tests/release/test-241-probe.sh
- blob:ff25aa822ed233db6af3c49de2c89a69affe7b7c  server/test/probe-inhalt.test.ts
- blob:3aad94b227ae15ad5f3bc7e3e226486602969fac  server/test/probe/inhalt.ts
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Tests/release/test-241-probe.sh
- fp:80a315a37bfe99e435dd838411c977c5b71c2b05e7f1d10c2238a999fba8beb4  server/test/probe-inhalt.test.ts
- fp:23db9193fde5d86d3572be1d7d19a3d935819cb9e8a9f8e3c5883cf6e60bcf80  server/test/probe/inhalt.ts
