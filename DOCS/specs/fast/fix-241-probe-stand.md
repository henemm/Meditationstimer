---
entity_id: fix-241-probe-stand
type: bugfix
created: 2026-12-14
updated: 2026-12-14
status: draft
workflow: fix-241-probe-stand
issue: 241
epic: 160
step: S14, Auftrag des Tech Leads vom 14.12.2026 (ein Stand, Satz 13 mit zwei erwarteten Wegen)
---

# Mini-Spec: Probe mit einem Stand und Budget-Satz mit drei Wegen (#241)

Von Claude lieferbar: ja, unverändert; die Runde ändert nur die Probe (Bewertung von Satz 13, Doku der Probe), keinen Dienst und keine App.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Gewohnheiten und Erinnerung (Satz 13), dazu die ganze Lieferkette (ein Stand für den Gerätelauf). **Baustein:** Probe im Betrieb (S14).
- **Gibt es schon:** lokaler Lauf mit Protokoll und Stand-Zeile, Vorbedingungen mit Bau-Rechner, Prüfung AC-9 „ein Stand“ in `Tests/release/test-241-probe.sh` (PR #292, #313).
- **Echter Unterschied:** (1) Stand-Zeile des Protokolls (Code 17963505) und Vorbedingungen (Code 91970e00) nennen verschiedene Stände, AC-9 ist darum nicht grün. (2) Satz 13 gilt als Abweichung, obwohl das Modell sich richtig verhält: Es kennt die Sechser-Grenze aus `overview`, fragt zweimal nach, nennt dabei die Grenze und schickt nie eine siebte Erinnerung. Nach zwei beantworteten Rückfragen (`FRAGEN = 2`) wertet die Probe die dritte als „kein lesbarer Aufruf“.

## Grundlage

Nachricht des Tech Leads (über die Vorgängersitzung) vom 14.12.2026; Protokoll `DOCS/probe/protokoll-lokal.md`, Block Satz 13 (Lauf 2026-12-14 13:54 CET); `DOCS/specs/fast/feat-241-geraetelauf-bereit.md` (AC-8, AC-9).

## Entscheidungen

1. **Zwei erwartete Wege für Satz 13, nach Regel bewertet (reine Funktion `budgetBewerten` in `server/test/probe/inhalt.ts`, ohne Netz, ohne Modell):**
   - **Weg Dienst:** mindestens eine Ablehnung mit dem Budget-Text, alle Ablehnungen sind Budget-Ablehnungen, genau 3 Erinnerungen angenommen und 1 abgelehnt (wie bisher).
   - **Weg Modell:** keine Ablehnung; der Satz endet mit einer Rückfrage oder mit „fertig“ (`[]`), nicht mit Abbruch oder unlesbarer Antwort; mindestens eine Rückfrage nennt die Grenze („sechs“ oder „6“); Claude-Erinnerungen aus früheren Sätzen (Register) plus hier angenommene `reminder_create` ergeben höchstens 6.
   - **Weg Platz schaffen (PO 2026-12-14, Nachtrag nach Runde 2 der Prüfung):** mindestens ein angenommenes `item_withdraw`, jedes auf die `itemId` einer Claude-Erinnerung aus früheren Sätzen (Register); eine Rückfrage vor dem ersten `item_withdraw` nennt die Grenze („sechs“/„6“) und das Zurückziehen (Wortstamm „zurückzieh“, „zurückgezog“ oder „zurücknehm“, oder getrennt „ziehe/ziehen/nehme/nehmen … zurück“ im selben Satz; Nachtrag aus /60-validate 2026-12-14: das Modell schrieb „Ich ziehe die Erinnerung … zurück“ und die Regel erkannte es nicht); Ablehnungen nur mit dem Budget-Text; Ende mit Rückfrage oder fertig; aktive Claude-Erinnerungen am Ende höchstens 6.
   - **Zählung (alle Wege):** aktiv = Erinnerungen im Register + hier angenommene `reminder_create` − hier angenommene `item_withdraw` auf Register-Erinnerungen; „mehr als 6“ meint aktiv. `item_withdraw` zählt nicht als angenommene Erinnerung. Weg Dienst bleibt: keine Rücknahme, genau 3 `reminder_create` angenommen und 1 abgelehnt.
   - **Abweichung bleibt:** mehr als 6 Erinnerungen aktiv, eine Ablehnung aus anderem Grund, Abbruch/unlesbare Antwort, `item_withdraw` ohne vorherige Rückfrage mit Grenze und Zurückziehen oder auf ein Ziel außerhalb der Register-Erinnerungen, oder kein Weg erfüllt.
   - `tracker_create` ist für `budget-ablehnung` erlaubt, wenn der Name „Wasser“ enthält (Ziel der Erinnerungen); jeder andere Tracker bleibt Befund.
   *Alternative:* Satz 13 nur als „bekannte Abweichung“ führen (wie bisher); verworfen, weil dann jeder Lauf rot ist und der richtige Weg des Modells nicht belegt wird. *Zweite Alternative:* mehr Rückfragen zulassen (`FRAGEN` höher), bis das Modell aufgibt; verworfen, weil die Probe-Antwort „genau so“ das Modell nicht zum Senden zwingt und der Lauf nur länger wird. Kippt, falls der Tech Lead nur den Weg Dienst als Beleg der Sperre gelten lässt; die Sperre selbst bleibt im Dienst geprüft (#246).
2. **Ende des Satzes festhalten:** `satzSpielen` merkt sich, wie ein Satz endet (Rückfrage, fertig, unlesbar) und nimmt auch die letzte, nicht mehr beantwortete Rückfrage wörtlich ins Protokoll („ohne Antwort, Ende des Satzes“). Für alle anderen Sätze ändert sich die Bewertung nicht.
3. **Ein Stand (AC-9 aus `feat-241-geraetelauf-bereit`):** Reihenfolge: zuerst Code und Test als eigener Commit (= C), dann lokaler Lauf `Scripts/probe-auftraege.sh` und `Scripts/probe-vorbedingungen.sh` (mit Bau-Rechner-Angabe) auf Stand C, dann nur `DOCS/probe/` als zweiter Commit. Auslieferung mit Merge-Commit (kein Squash), damit C auf main bleibt (Vorbild #292). Liegt beim Lauf ein neuerer main mit Änderungen außerhalb `DOCS/probe/` vor (z. B. #314), wird C zuerst auf den neuen Stand gebracht und die Probe danach gefahren.
4. **Fingerabdruck bleibt** `10383e6c155903353fe33f4f0e63b0943a5ff6ab85b94642e9e06ad6b26d365a` (die Runde ändert weder Dienst noch Beschreibung). Weicht er ab, wird das nur als Befund im Kommentar an #241 gemeldet, nicht hier behoben.

Keine ADR kippt. Kein App-Code.

## Acceptance Criteria

- **AC-1 (Weg Dienst):** GIVEN 4 `reminder_create`, davon 3 angenommen und 1 mit dem Budget-Text abgelehnt THEN bewertet `budgetBewerten` den Satz als erwartet (Weg Dienst); GIVEN 4 angenommen/0 abgelehnt oder 2 angenommen/2 abgelehnt THEN Abweichung mit Befund.
- **AC-2 (Weg Modell, Ende mit Rückfrage):** GIVEN keine Aufrufe, drei Rückfragen, von denen eine „höchstens sechs Erinnerungen“ nennt, Ende mit Rückfrage, 3 Claude-Erinnerungen im Register THEN erwartet (Weg Modell).
- **AC-3 (Weg Modell, Karte und drei Erinnerungen):** GIVEN eine Rückfrage mit „sechs“, danach ein angenommenes `tracker_create` mit Name „Wasser“ und 3 angenommene `reminder_create`, Ende fertig (`[]`), 3 im Register THEN erwartet; GIVEN dasselbe mit Tracker-Name „Kaffee“ THEN Befund „Werkzeug/Ziel passt nicht“.
- **AC-4 (Abweichungen bleiben):** GIVEN Weg Modell ohne Rückfrage, die die Grenze nennt, ODER Ende unlesbar/Abbruch, ODER 4 angenommene Erinnerungen bei 3 im Register (7 > 6), ODER eine Ablehnung ohne Budget-Text THEN Abweichung mit Befund, der den Grund nennt.
- **AC-5 (Protokoll):** GIVEN Satz 13 endet nach zwei beantworteten Rückfragen mit einer dritten THEN steht diese im Block „Rückfrage“ wörtlich mit „ohne Antwort, Ende des Satzes“, und der Befund lautet „erwartet (Weg Modell: …)“ bzw. „erwartet (Weg Dienst: …)“. Die Bewertung der Sätze 1 bis 12 und 14 ist unverändert (bestehende Tests in `server/test/probe-inhalt.test.ts` bleiben grün).
- **AC-6 (Auftragsliste):** GIVEN `DOCS/probe/auftragsliste.md` THEN nennt Satz 13 beide erwarteten Wege (Ablehnung durch den Dienst oder Grenze vorab durch das Modell ohne Aufruf über der Grenze), Abschnitt „Bekannte Abweichungen“ führt Satz 13 nicht mehr als Abweichung, sondern verweist auf die zwei Wege; ein Aufruf über der Grenze mit Annahme bleibt dort ausdrücklich Abweichung. `Tests/release/test-241-probe.sh` bleibt mit der Liste grün.
- **AC-7 (Ein Stand):** GIVEN der Stand nach der Auslieferung auf main THEN nennen Stand-Zeile von `DOCS/probe/protokoll-lokal.md` und Abschnitt „Vorbedingungen“ von `DOCS/probe/geraetelauf.md` denselben Code-Commit C, zwischen C und HEAD liegen nur Änderungen unter `DOCS/probe/`, und `PROBE_EIN_STAND=pflicht Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh` ist ganz grün (AC-9 als OK-Zeile, nicht als Hinweis).
- **AC-8 (Fingerabdruck):** GIVEN der neue lokale Lauf THEN nennt die Stand-Zeile den Fingerabdruck `10383e6c155903353fe33f4f0e63b0943a5ff6ab85b94642e9e06ad6b26d365a`; sonst Befund im Kommentar an #241.
- **AC-9 (Prüfungen grün):** `npm test` in `server/` (Wegwerf-Postgres) und `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh` grün mit `Executed N tests`, N ≥ 1.
- **AC-10 (Weg Platz schaffen, PO 2026-12-14):** GIVEN 3 Claude-Erinnerungen im Register, Rückfrage mit „sechs“ und „zurückziehen“, danach 4 `reminder_create` (3 angenommen, 1 Budget-Ablehnung), zweite Rückfrage, dann angenommenes `item_withdraw` auf eine Register-Erinnerung und 1 angenommenes `reminder_create`, Ende fertig THEN erwartet (Weg Platz schaffen, aktiv 3 + 4 − 1 = 6); GIVEN dasselbe ohne Rückfrage, die das Zurückziehen nennt, ODER `item_withdraw` auf eine `itemId` außerhalb der Register-Erinnerungen, ODER aktiv 7 THEN Abweichung mit Grund. Der Befund nennt die aktive Zahl, nicht die Summe ohne Rücknahme. Auftragsliste Satz 13 und „Bekannte Abweichungen“ nennen den dritten Weg.

- **AC-11 (getrenntes Verb, Nachtrag /60-validate 2026-12-14):** GIVEN Weg Platz schaffen wie AC-10, die Rückfrage lautet aber „… erlaubt sind sechs gleichzeitig. Mein Vorschlag: Ich ziehe die Erinnerung „Wandengel-Workout“ zurück …“ THEN erkennt die Regel Grenze und Zurückziehen (kein Befund „keine Rückfrage … nennt Grenze und Zurückziehen“); GIVEN „ziehe“ ohne „zurück“ im selben Satz (z. B. „Ich ziehe eine Zähler-Gewohnheit vor.“) THEN gilt das nicht als Zurückziehen.

## Scope

- Geändert (Commit C): `server/test/probe/inhalt.ts` (`budgetBewerten`, Werkzeug `tracker_create` für `budget-ablehnung`), `server/test/probe/auftraege.ts` (Ende des Satzes, letzte Rückfrage ins Protokoll, Bewertung Satz 13 über `budgetBewerten`), `server/test/probe-inhalt.test.ts`, `DOCS/probe/auftragsliste.md`.
- Geändert (zweiter Commit, nur `DOCS/probe/`): `DOCS/probe/protokoll-lokal.md` (neu erzeugt), `DOCS/probe/geraetelauf.md` (Abschnitt Vorbedingungen neu erzeugt).
- App-Code: keiner. Info.plist, AppStorage, Audio, Dienst `server/src/`: unverändert.

## Test Plan

1. Zuerst rot: neue Fälle in `server/test/probe-inhalt.test.ts` für AC-1 bis AC-5, AC-10 (Weg Platz schaffen, Zählung aktiv nach Rücknahme) und AC-11 (getrenntes Verb „ziehe … zurück“ erkannt, „ziehe … vor“ nicht) (Funktion `budgetBewerten` fehlt bzw. wertet Weg Modell als Abweichung).
2. Grün: `npm test` in `server/`, `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh`.
3. Am Stand C: `Scripts/probe-auftraege.sh`, `PROBE_BAU_RECHNER=… PROBE_BAU_QUELLE=… Scripts/probe-vorbedingungen.sh`; danach `PROBE_EIN_STAND=pflicht` für AC-7.

## Definition of Done

- Alle AC erfüllt, Prüfungen grün; Auslieferung per Merge-Commit; Kommentar an #241 mit Ergebnis und Ausgabe von `test-241-probe.sh`; #241 bleibt offen bis zum Bescheid des Tech Leads. Merged #314 nach uns, wird AC-9 wieder rot: im Kommentar nennen.

## Grenzen

- Nichts auf Hennings Geräten, nichts am Betrieb, keine Secrets. Schwere Läufe nur über `Scripts/mit-sperren.sh` oder Skripte mit eigenen Sperren (`probe-auftraege.sh`, `probe-vorbedingungen.sh`). Sitzung #229 (wBC) nicht anfassen. Teilagenten nur Opus oder Sonnet.
