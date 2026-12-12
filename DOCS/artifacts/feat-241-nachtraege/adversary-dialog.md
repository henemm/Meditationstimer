# Adversary Dialog — feat-241-nachtraege
Spec: DOCS/specs/fast/feat-241-nachtraege.md
Datum: 2026-12-12 08:06

## Checkliste
- [x] **AC-1 (Stand-Zeile):** GIVEN ein lokaler Lauf über `Scripts/probe-auftraege.sh` THEN beginnt das Protokoll mit einer Zeile „Stand“: Code-SHA von `HEAD` (mit Vermerk „ungesicherte Änderungen“, wenn der Arbeitsstand abweicht), Code-Stand von `server/` und Fingerabdruck der Beschreibung; `DOCS/probe/protokoll-lokal.md` ist neu auf diesem Stand erzeugt.
- [x] **AC-2 (Fingerabdruck gleich gerechnet):** GIVEN die lokale Beschreibung und dieselbe Beschreibung als JSON-Datei (Form wie `tools/list` + `instructions`) THEN liefert `fingerabdruck.ts` für beide denselben Wert; eine geänderte Beschreibung (ein Zeichen in einer `description`) ergibt einen anderen; die Reihenfolge der Werkzeuge ändert ihn nicht.
- [x] **AC-3 (Eckzahlen):** GIVEN die Aufrufe eines Satzes THEN meldet `inhaltPruefen` einen Befund, wenn eine Eckzahl fehlt oder abweicht: Wim Hof 3 Runden, Wandengel 40 s und 3 Sätze, Skala 1 bis 5, Wochenrhythmus 3 bzw. 2, Uhrzeiten 06:30 (werktags Mo–Fr), 18:00 (Mo und Do), 07:30 (täglich), Änderung auf 07:00, Budget genau 3 angenommen und 1 abgelehnt, Stufenplan 1 bis 6 Stufen.
- [x] **AC-4 (Gegenproben):** GIVEN ein Selbsttest unter `server/test/probe/` mit festen, richtigen Aufrufen je Lieferart THEN ist jeder ohne Befund; GIVEN je eine Verfälschung (falsches Werkzeug, falsche Antwortart, falsches Ziel der Erinnerung, Rücknahme eines fremden Bausteins, falsche Eckzahl) THEN meldet `inhaltPruefen` genau dafür einen Befund. Der Selbsttest läuft in `npm test` ohne Netz und ohne Modell.
- [x] **AC-5 (Geräteplan Handgriffe):** GIVEN `DOCS/probe/geraetelauf.md` THEN nennt er die Handgriffe Hennings als nummerierte Liste (höchstens acht), die Gesamtdauer in Minuten und messbare Kriterien: Mitteilung zur Uhrzeit ± 1 Minute, Sperrbildschirm zeigt Abschnitt und Restzeit, Glocke am Anfang und Schlussgong hörbar; als ersten Schritt des Laufs den Vergleich des Fingerabdrucks im Betrieb mit dem Protokoll, bei Abweichung Abbruch.
- [x] **AC-6 (Vorbedingungen prüfbar):** GIVEN `Scripts/probe-vorbedingungen.sh` THEN prüft es ohne Gerät und ohne Hennings Konto: Archiv für das Gerät auf dem Stand mit D4 baubar und signierbar (oder klare Meldung „Apple-Konto in Xcode fehlt“), Dienst im Betrieb erreichbar (nur `GET /health`, Statuscode), und der Geräteplan beschreibt die Anmeldung an der Verbindung. Ergebnis als Abschnitt „Vorbedingungen“ in `DOCS/probe/geraetelauf.md`.
- [x] **AC-7 (ohne „bereits bestätigt“):** GIVEN die Aufforderung an den Teilagenten THEN enthält sie den Satz „bereits bestätigt“ nicht; GIVEN der Teilagent fragt zurück THEN zählt die Probe einen Zug „Rückfrage“, antwortet mit Bestätigung, führt weiter und vermerkt das im Protokoll; ein Satz mit Rückfrage und danach richtigem Aufruf gilt als „wie erwartet“.
- [x] **AC-8 (Prüfung grün):** `Tests/release/test-241-probe.sh` prüft AC-1, AC-5, AC-6 (Abschnitte vorhanden) und AC-7 (Satz fehlt, Rückfrage-Pfad vorhanden) statisch und ist grün, ebenso `npm test` im Ordner `server/` mit dem Selbsttest aus AC-4.

## Dialog

### Runde 1 (Zweiter Dialog nach BROKEN, Nachprüfung F001, F002, F004)
**Adversary:** Eigene Gegenproben per node-Schnipsel im Scratchpad gegen `inhalt.ts`, `fingerabdruck.ts`, Skripte statisch gelesen (nicht ausgeführt).
Läufe: `node --test test/probe-inhalt.test.ts test/probe-fingerabdruck.test.ts`: 41 bestanden, 0 fehlgeschlagen. `npx tsc --noEmit` in server/: ohne Fehler. `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh`: 68 OK, 0 FAIL, "Executed 68 tests, with 0 failures". Der Gesamtlauf `npm test` aus Dialog 1 (1546 bestanden) liegt vor der letzten Änderung an `inhalt.ts`; die betroffenen Testdateien liefen neu (41 grün).

F001 (Eckzahlen mit `some`): behoben. Gegenproben: zwei Erinnerungen 06:30 und 09:00 gibt Befund "gebaut: 06:30, 09:00"; Runden 3 und 4 in zwei Meditationen gibt Befund; Skala max 10 gibt Befund; Rhythmus 2 plus zusätzlich 3 gibt Befund; Stufenplan mit 7 Stufen gibt Befund; Wandengel ohne workSeconds gibt Befund "fehlt".
Fehlt dem gebauten Baustein die Zahl: Erinnerung ohne time, Atem ohne rounds, karte-auto ohne times, Änderung ohne Uhrzeit, jeweils Befund "gebaut: fehlt" (kein stilles Durchwinken). Fehlt der Baustein ganz, meldet es `formPruefen` (Stufenplan mit 0 Stufen: "kein angenommener Stufenplan mit Stufen").
Falsche Beanstandung richtiger Aufrufe: Erinnerung 06:30 Mo-Fr, Atem rounds 3, Rhythmus 3 bzw. 2, Änderung auf 07:00, Budget 3 angenommen und 1 abgelehnt, Wandengel 40 s mal 3 (rounds 3, drei Schritte, oder über parts), Rücknahme des richtigen Bausteins: alle ohne Befund. `weekdays` ist laut `server/src/mcp.ts:98` Pflicht, "fehlt" ist also kein Fehlalarm.

F002 (Rückfrage mit `[`/`{`): behoben. Text mit "[Stimmung]" und "{A}" ist Rückfrage; `{"rueckfrage": "Soll [x] sein?"}` ist Rückfrage; `[{"name":"a"}]` und `[]` am Anfang sowie Text mit `"arguments":` und kaputtem JSON sind unlesbar; Einzelobjekt statt Array ist unlesbar.
Neue Fehler durch die Behebung gefunden:
- Ein richtiges Aufruf-Array mit Klammern im umgebenden Text (`[...] Hinweis [optional]`, oder `Plan [A/B]: [...]`) ist "unlesbar", weil vom ersten `[` bis zum letzten `]` geparst wird. Das war schon im Stand von HEAD so (`auftraege.ts` HEAD:116), ist also keine Regression, bleibt aber eine falsche Beanstandung (F005).
- Ein Aufrufversuch nach Fließtext ohne `"arguments"` (`Hier: [{"name":"breath_create"}]`) gilt als Rückfrage und bekommt "Ja, so liefern." (F006); begrenzt durch FRAGEN = 2, danach "kein lesbarer Aufruf".
- Eine Frage, die ein vollständiges Aufruf-Array als Beispiel enthält, wird als Aufrufe gesendet (gleiche Wurzel wie F005).
- `"arguments": null` besteht den Formtest (`typeof null === "object"`); nur wenn der Dienst es annähme, stürzte `formPruefen` (`a.args.sections`); der Dienst lehnt es ab, daher nur LOW (in F006 vermerkt).

F004 (Skript): `Scripts/probe-vorbedingungen.sh:115` setzt jetzt "(ungesicherte Änderungen)" und nutzt `pgrep -x xcodebuild` (Zeile 52); `bash -n` für beide Skripte sauber; `stand()` in `Scripts/probe-auftraege.sh:81-86` schließt `.claude` aus und prüft `server/` getrennt. Die Skripte selbst nicht gelaufen (Auftrag).

### Runde 2
**Adversary:** Fingerabdruck und Artefakte.
Fingerabdruck: Reihenfolge der Werkzeuge egal (gleich); zusätzliche Felder wie title/annotations ändern ihn nicht; ein Zeichen in description ändert ihn; `undefined`-description gleich fehlend; `null` ungleich fehlend (gewollt streng). Gleichnamige Werkzeuge sind reihenfolgeabhängig und ein Werkzeug ohne name wird angenommen; MCP-Namen sind eindeutig, daher folgenlos (LOW, nicht gemeldet). Lokal und im Gerätelauf rechnet dieselbe Funktion aus `tools/list` (`auftraege.ts:77`, `fingerabdruck.ts:26`).
Artefakte: `DOCS/probe/protokoll-lokal.md` wurde um 08:04 erzeugt, `server/test/probe/inhalt.ts` danach um 08:11 geändert (F001/F002-Behebung). Die Sätze des Protokolls sind mit der älteren Prüfung bewertet. Der Abschnitt "Vorbedingungen" in `geraetelauf.md` (07:59) steht ohne den Vermerk "ungesicherte Änderungen", obwohl der Arbeitsstand abwich: genau das Symptom aus F004 steht noch im Dokument (F007). Die Stand-Zeile selbst nennt "(ungesicherte Änderungen)" und ist ehrlich; der Fingerabdruck ist von der Behebung nicht betroffen (nur Dienstbeschreibung).
F003 nicht neu bewertet (Entscheidung Tech Lead).

AC-1 bis AC-8 erneut kurz: AC-1 Stand-Zeile vorhanden, Nachweis siehe unten, Protokoll aber veraltet (F007). AC-2 bewiesen. AC-3 bewiesen (Gegenproben). AC-4 bewiesen (41 Tests grün). AC-5 bewiesen (8 Handgriffe, 35 Minuten, Kriterien, Fingerabdruck als Schritt 1). AC-6 bewiesen im Skript, Abschnitt aber vor F004 geschrieben (F007). AC-7 bewiesen ("bereits bestätigt" 0 Treffer in `auftraege.ts`). AC-8 bewiesen (68 OK, 41 Tests).

## Findings

Finding:
  ID: F005
  Severity: LOW
  Category: edge_case
  Code reference: server/test/probe/inhalt.ts:191
  Description: aufrufeLesen parst vom ersten `[` bis zum letzten `]` des ganzen Textes. Ein richtiges Aufruf-Array mit Klammern im Begleittext ("[...] Hinweis [optional]") scheitert und gilt über VERSUCH (inhalt.ts:177) als unlesbar.
  Spec requirement: AC-7 — lesbare Aufrufe zählen als Aufruf, Rückfrage nur bei Text ohne Aufruf
  Conflict: richtiger Aufruf wird als "kein lesbarer Aufruf" beanstandet; bestand schon vor der Behebung (HEAD), keine Regression
  Remediation: Array klammerbewusst ab dem ersten `[{` lesen oder Codeblock zuerst versuchen

Finding:
  ID: F006
  Severity: LOW
  Category: edge_case
  Code reference: server/test/probe/inhalt.ts:186
  Description: Ein Aufrufversuch nach Fließtext ohne das Wort "arguments" (`Hier: [{"name":"x"}]`) fällt durch VERSUCH (inhalt.ts:177, nur Anfang oder `"arguments":`) und wird Rückfrage; die Probe antwortet "Ja, so liefern.". Außerdem besteht `"arguments": null` den Test in inhalt.ts:194.
  Spec requirement: AC-7 — nur eine Rückfrage zählt als Zug "Rückfrage"
  Conflict: echter, kaputter Aufrufversuch wird als Rückfrage durchgewunken; begrenzt durch FRAGEN = 2 (auftraege.ts:88), danach Abweichung
  Remediation: VERSUCH um `"name"\s*:` ergänzen und arguments auf Nicht-null prüfen

Finding:
  ID: F007
  Severity: MEDIUM
  Category: spec_violation
  Code reference: DOCS/probe/geraetelauf.md:27
  Description: Der Abschnitt "Vorbedingungen" nennt "Code 055aad25..." ohne "(ungesicherte Änderungen)" (Stand 07:59, vor der Behebung F004). `DOCS/probe/protokoll-lokal.md` (08:04) ist vor der letzten Änderung an `inhalt.ts` (08:11) erzeugt, seine Satzbewertungen stammen von der Prüfung vor F001/F002.
  Spec requirement: AC-1 — Protokoll neu auf diesem Stand erzeugt; AC-6 — Ergebnis als Abschnitt in geraetelauf.md
  Conflict: die abgelegten Ergebnisse stammen vom Stand vor den Behebungen; F004-Symptom steht noch im Dokument
  Remediation: nach dem Einfrieren des Codes `Scripts/probe-vorbedingungen.sh` und `Scripts/probe-auftraege.sh` unter beiden Sperren neu laufen lassen (Testplan 3 und 4), Dateien neu ablegen

## Confirmations

Confirmation:
  AC: AC-3
  Code reference: server/test/probe/inhalt.ts:112
  Evidence: eckzahlenPruefen verlangt `every` statt `some`; 23 Gegenproben (richtig und verfälscht) wie erwartet
  Status: CONFIRMED

Confirmation:
  AC: AC-4
  Code reference: server/test/probe-inhalt.test.ts:72
  Evidence: 41 Tests grün ohne Netz und Modell, tsc sauber
  Status: CONFIRMED

Confirmation:
  AC: AC-2
  Code reference: server/test/probe/fingerabdruck.ts:26
  Evidence: gleiche Funktion für beide Quellen; Reihenfolge ohne Wirkung, ein Zeichen ändert den Wert
  Status: CONFIRMED

Confirmation:
  AC: AC-7
  Code reference: server/test/probe/auftraege.ts:176
  Evidence: Rückfrage-Pfad zählt, bestätigt mit BESTAETIGUNG, Protokoll vermerkt "Rückfrage"; Satz "bereits bestätigt" fehlt
  Status: CONFIRMED

Confirmation:
  AC: AC-1
  Code reference: Scripts/probe-auftraege.sh:81
  Evidence: stand() mit Vermerk, ohne .claude, server/ getrennt; Stand-Zeile in auftraege.ts:229
  Status: CONFIRMED

Confirmation:
  AC: AC-6
  Code reference: Scripts/probe-vorbedingungen.sh:115
  Evidence: Vermerk "ungesicherte Änderungen" und `pgrep -x` (Zeile 52); nur GET /health; Konto-Fehlen als offene Vorbedingung
  Status: CONFIRMED

Confirmation:
  AC: AC-8
  Code reference: Tests/release/test-241-probe.sh:395
  Evidence: Release-Prüfung 68 OK, 0 FAIL, Executed 68 tests
  Status: CONFIRMED

Confirmation:
  AC: AC-5
  Code reference: DOCS/probe/geraetelauf.md:67
  Evidence: 8 nummerierte Handgriffe, Gesamtdauer 35 Minuten, messbare Kriterien, Fingerabdruck-Vergleich als Schritt 1
  Status: CONFIRMED

Code reference: server/test/probe/auftraege.ts:224
Code reference: server/test/probe/inhalt.ts:112
Code reference: server/test/probe/fingerabdruck.ts:26
Code reference: Scripts/probe-auftraege.sh:81
Code reference: Scripts/probe-vorbedingungen.sh:115
Code reference: Tests/release/test-241-probe.sh:395
Code reference: server/test/probe-inhalt.test.ts:72
Code reference: server/test/probe-fingerabdruck.test.ts:26
Code reference: DOCS/probe/geraetelauf.md:27
Code reference: DOCS/probe/protokoll-lokal.md:3
Code reference: DOCS/probe/protokoll-vorlage.md:10

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**AMBIGUOUS**

F001, F002, F004 sind behoben, die Gegenproben fanden keinen Fehlalarm bei richtigen Aufrufen und keinen übersehenen Fehler bei fehlenden Zahlen. Offen: F007 (abgelegtes Protokoll und Abschnitt Vorbedingungen stammen vor den Behebungen; nach dem Einfrieren beide Skripte neu laufen lassen), F005 und F006 sind LOW. Tests: 41 + 68 bestanden, 0 fehlgeschlagen, 0 übersprungen.

## Geprüfte Dateien

- sha256:90293f7659cfe0d538f4087d00cdfc7e656e76e4e20440200fe27afe0dbd5242  DOCS/probe/geraetelauf.md
- sha256:b33e8e1fca02b630c4d85262b1f74ebe1aade4251856e5ad7dd075e715cba4e6  DOCS/probe/protokoll-lokal.md
- sha256:50632a8db200f113c133ce3a4aa15bf8f8fdb0ef8fe3be9f7bf8872ce4aa018f  DOCS/probe/protokoll-vorlage.md
- sha256:db0c7a49922753d81fbba8c88a981b1b0d25d4256c466aea059dee2572968ace  Scripts/probe-auftraege.sh
- sha256:07461d92cedc87ae5c2b328aed3bc7a92118fa88cf5394beb83fb4f47c2eee4b  Scripts/probe-vorbedingungen.sh
- sha256:a11dfa7e2300f92ac80f994eadbbbf31725e4eebabf84efd1b37151f4be40f8f  Tests/release/test-241-probe.sh
- sha256:b3afdc2406469af5d2d4cd8a158bbdd3fe8312c46283b0ad4971a0e0db5a954d  server/test/probe-fingerabdruck.test.ts
- sha256:2c80fa8edfa56c237f804b1d6ce493ef3ef7b81dc3793a1ba6b644521ead901c  server/test/probe-inhalt.test.ts
- sha256:e3335b0eecfe6255de0f923e5cf40cbabc4c073c60db8a58fcc401097b97f3cf  server/test/probe/auftraege.ts
- sha256:9362939d43f4e6922264ef665969de49212d06b88158b998dcff500e15b418fc  server/test/probe/fingerabdruck.ts
- sha256:ee6a3160f46154d7d1d0046aaac1dafb8890c0660ad0aea8afdc0d3db5c0b56a  server/test/probe/inhalt.ts

## Prüfbasis

- base: 5839d47267be3f5dfca67e95067a66bb9957c297
- blob:2f84cf6aee6ca6de3ea7bbdc19a0e2ceca1b3e89  DOCS/probe/geraetelauf.md
- blob:bd1bf61f385f89198a0b891662739d7a39d17dac  DOCS/probe/protokoll-lokal.md
- blob:1679879cb428247959f6790f15658d2b3615d6e3  DOCS/probe/protokoll-vorlage.md
- blob:73a34905741fada31fa002b9005e77f691bbbb6d  Scripts/probe-auftraege.sh
- blob:9d40a104e551d098751e75763632ec78db76c52d  Scripts/probe-vorbedingungen.sh
- blob:6949cb635ca31b7d63a7ab7c6b9a39bf5e9c61e2  Tests/release/test-241-probe.sh
- blob:ae5e83d51b119caa340bd5317f9d0d5ad722b9a1  server/test/probe-fingerabdruck.test.ts
- blob:0363a8226505b203907bf8c2ab938e198a8e668b  server/test/probe-inhalt.test.ts
- blob:b21ac9dee2512214c21efa5742748a6f72e158fd  server/test/probe/auftraege.ts
- blob:7182ee651965de08941d16195ef85da61e899647  server/test/probe/fingerabdruck.ts
- blob:d97d77d0e882360836c27fdbea430a641bb7ef99  server/test/probe/inhalt.ts
- fp:68a968d62ac0e07ce5c8efc71f684537d0052a948edb3499333e97fc58174f58  DOCS/probe/geraetelauf.md
- fp:46efc35d3f0eb21e29411026c82f5f1bbad3fccbfb317ffad43460f9a222f557  DOCS/probe/protokoll-lokal.md
- fp:096b1163a08ff17ce6a3f6c38da1f51b209aefd9861f5b80d2af3889363e6a15  DOCS/probe/protokoll-vorlage.md
- fp:9ee185156008f22318020a0329eecbbd268bf933e604a1573cddf0a70ec02a53  Scripts/probe-auftraege.sh
- fp:4cc20b13405b8a2b48b3b2c718c0911701c148516e9b6e71306ae2898e691fee  Scripts/probe-vorbedingungen.sh
- fp:b071115be2319a2330e5242fbb9a82a57420a4d294ec889023fcbc5c81627113  Tests/release/test-241-probe.sh
- fp:ccd2a6aee0ced77e2131572182bb96f9cae414c99d729cba7dcc347207971012  server/test/probe-fingerabdruck.test.ts
- fp:a256a3c1741fa17d1cdc2b620fe85ea72972b0291a3bf2d674ea4b03d67c6b72  server/test/probe-inhalt.test.ts
- fp:d23a19e47f676ef123c25ac693eeaf1cce6ace6c421c7be32fd755f702782f20  server/test/probe/auftraege.ts
- fp:561f12a00498c3380d323754370a862a56c37cdca3daebab65f88f07256d411c  server/test/probe/fingerabdruck.ts
- fp:2721b9543d7b2717f5934f86b1498a1a3ca76a0ae3bda9e742e9348e03ddef6d  server/test/probe/inhalt.ts

## Nachtrag Orchestrator (F007)

F007 erledigt: Code eingefroren (57324f4), danach `Scripts/probe-auftraege.sh` (Stand-Zeile ohne Vermerk, 11/14 wie erwartet, Abweichungen Satz 4, 11, 13 = Modellverhalten, siehe F003) und `Scripts/probe-vorbedingungen.sh` (Stand ohne Vermerk; Apple-Konto fehlt, Archiv nicht signierbar, /health 200) neu gelaufen. Läufe: `DOCS/artifacts/feat-241-nachtraege/probe-lauf.txt`, `vorbedingungen-lauf.txt`.

## Geprüfte Dateien

- sha256:a69090c8abd35c2abed8c2c8b7c755f2b2979c132c87db446cd1a124b88443ad  DOCS/probe/geraetelauf.md
- sha256:5bac5710db43bc69affb710e21905188e75230022148716e9eacad5d71eee377  DOCS/probe/protokoll-lokal.md
- sha256:50632a8db200f113c133ce3a4aa15bf8f8fdb0ef8fe3be9f7bf8872ce4aa018f  DOCS/probe/protokoll-vorlage.md
- sha256:db0c7a49922753d81fbba8c88a981b1b0d25d4256c466aea059dee2572968ace  Scripts/probe-auftraege.sh
- sha256:07461d92cedc87ae5c2b328aed3bc7a92118fa88cf5394beb83fb4f47c2eee4b  Scripts/probe-vorbedingungen.sh
- sha256:a11dfa7e2300f92ac80f994eadbbbf31725e4eebabf84efd1b37151f4be40f8f  Tests/release/test-241-probe.sh
- sha256:b3afdc2406469af5d2d4cd8a158bbdd3fe8312c46283b0ad4971a0e0db5a954d  server/test/probe-fingerabdruck.test.ts
- sha256:2c80fa8edfa56c237f804b1d6ce493ef3ef7b81dc3793a1ba6b644521ead901c  server/test/probe-inhalt.test.ts
- sha256:e3335b0eecfe6255de0f923e5cf40cbabc4c073c60db8a58fcc401097b97f3cf  server/test/probe/auftraege.ts
- sha256:9362939d43f4e6922264ef665969de49212d06b88158b998dcff500e15b418fc  server/test/probe/fingerabdruck.ts
- sha256:ee6a3160f46154d7d1d0046aaac1dafb8890c0660ad0aea8afdc0d3db5c0b56a  server/test/probe/inhalt.ts

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:1d6a220f3734976d307022ad4b76e3cb9d791d36  DOCS/probe/geraetelauf.md
- blob:75f2a8c5d9659f8f41ce6f472c1087e61ec336ba  DOCS/probe/protokoll-lokal.md
- blob:1679879cb428247959f6790f15658d2b3615d6e3  DOCS/probe/protokoll-vorlage.md
- blob:73a34905741fada31fa002b9005e77f691bbbb6d  Scripts/probe-auftraege.sh
- blob:9d40a104e551d098751e75763632ec78db76c52d  Scripts/probe-vorbedingungen.sh
- blob:6949cb635ca31b7d63a7ab7c6b9a39bf5e9c61e2  Tests/release/test-241-probe.sh
- blob:ae5e83d51b119caa340bd5317f9d0d5ad722b9a1  server/test/probe-fingerabdruck.test.ts
- blob:0363a8226505b203907bf8c2ab938e198a8e668b  server/test/probe-inhalt.test.ts
- blob:b21ac9dee2512214c21efa5742748a6f72e158fd  server/test/probe/auftraege.ts
- blob:7182ee651965de08941d16195ef85da61e899647  server/test/probe/fingerabdruck.ts
- blob:d97d77d0e882360836c27fdbea430a641bb7ef99  server/test/probe/inhalt.ts
- fp:da936bc9d177058da37aa208e07b7495fdf67e9f2c58af1f8cff9ab9d83e5a09  DOCS/probe/geraetelauf.md
- fp:4d462b8ba9845399a24a95828f66f02ad5e740044833bea1fe093549963343c0  DOCS/probe/protokoll-lokal.md
- fp:096b1163a08ff17ce6a3f6c38da1f51b209aefd9861f5b80d2af3889363e6a15  DOCS/probe/protokoll-vorlage.md
- fp:9ee185156008f22318020a0329eecbbd268bf933e604a1573cddf0a70ec02a53  Scripts/probe-auftraege.sh
- fp:4cc20b13405b8a2b48b3b2c718c0911701c148516e9b6e71306ae2898e691fee  Scripts/probe-vorbedingungen.sh
- fp:b071115be2319a2330e5242fbb9a82a57420a4d294ec889023fcbc5c81627113  Tests/release/test-241-probe.sh
- fp:ccd2a6aee0ced77e2131572182bb96f9cae414c99d729cba7dcc347207971012  server/test/probe-fingerabdruck.test.ts
- fp:a256a3c1741fa17d1cdc2b620fe85ea72972b0291a3bf2d674ea4b03d67c6b72  server/test/probe-inhalt.test.ts
- fp:d23a19e47f676ef123c25ac693eeaf1cce6ace6c421c7be32fd755f702782f20  server/test/probe/auftraege.ts
- fp:561f12a00498c3380d323754370a862a56c37cdca3daebab65f88f07256d411c  server/test/probe/fingerabdruck.ts
- fp:2721b9543d7b2717f5934f86b1498a1a3ca76a0ae3bda9e742e9348e03ddef6d  server/test/probe/inhalt.ts

## Geprüfte Dateien

- sha256:a69090c8abd35c2abed8c2c8b7c755f2b2979c132c87db446cd1a124b88443ad  DOCS/probe/geraetelauf.md
- sha256:5bac5710db43bc69affb710e21905188e75230022148716e9eacad5d71eee377  DOCS/probe/protokoll-lokal.md
- sha256:50632a8db200f113c133ce3a4aa15bf8f8fdb0ef8fe3be9f7bf8872ce4aa018f  DOCS/probe/protokoll-vorlage.md
- sha256:db0c7a49922753d81fbba8c88a981b1b0d25d4256c466aea059dee2572968ace  Scripts/probe-auftraege.sh
- sha256:07461d92cedc87ae5c2b328aed3bc7a92118fa88cf5394beb83fb4f47c2eee4b  Scripts/probe-vorbedingungen.sh
- sha256:a11dfa7e2300f92ac80f994eadbbbf31725e4eebabf84efd1b37151f4be40f8f  Tests/release/test-241-probe.sh
- sha256:b3afdc2406469af5d2d4cd8a158bbdd3fe8312c46283b0ad4971a0e0db5a954d  server/test/probe-fingerabdruck.test.ts
- sha256:2c80fa8edfa56c237f804b1d6ce493ef3ef7b81dc3793a1ba6b644521ead901c  server/test/probe-inhalt.test.ts
- sha256:e3335b0eecfe6255de0f923e5cf40cbabc4c073c60db8a58fcc401097b97f3cf  server/test/probe/auftraege.ts
- sha256:9362939d43f4e6922264ef665969de49212d06b88158b998dcff500e15b418fc  server/test/probe/fingerabdruck.ts
- sha256:ee6a3160f46154d7d1d0046aaac1dafb8890c0660ad0aea8afdc0d3db5c0b56a  server/test/probe/inhalt.ts

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:1d6a220f3734976d307022ad4b76e3cb9d791d36  DOCS/probe/geraetelauf.md
- blob:75f2a8c5d9659f8f41ce6f472c1087e61ec336ba  DOCS/probe/protokoll-lokal.md
- blob:1679879cb428247959f6790f15658d2b3615d6e3  DOCS/probe/protokoll-vorlage.md
- blob:73a34905741fada31fa002b9005e77f691bbbb6d  Scripts/probe-auftraege.sh
- blob:9d40a104e551d098751e75763632ec78db76c52d  Scripts/probe-vorbedingungen.sh
- blob:6949cb635ca31b7d63a7ab7c6b9a39bf5e9c61e2  Tests/release/test-241-probe.sh
- blob:ae5e83d51b119caa340bd5317f9d0d5ad722b9a1  server/test/probe-fingerabdruck.test.ts
- blob:0363a8226505b203907bf8c2ab938e198a8e668b  server/test/probe-inhalt.test.ts
- blob:b21ac9dee2512214c21efa5742748a6f72e158fd  server/test/probe/auftraege.ts
- blob:7182ee651965de08941d16195ef85da61e899647  server/test/probe/fingerabdruck.ts
- blob:d97d77d0e882360836c27fdbea430a641bb7ef99  server/test/probe/inhalt.ts
- fp:da936bc9d177058da37aa208e07b7495fdf67e9f2c58af1f8cff9ab9d83e5a09  DOCS/probe/geraetelauf.md
- fp:4d462b8ba9845399a24a95828f66f02ad5e740044833bea1fe093549963343c0  DOCS/probe/protokoll-lokal.md
- fp:096b1163a08ff17ce6a3f6c38da1f51b209aefd9861f5b80d2af3889363e6a15  DOCS/probe/protokoll-vorlage.md
- fp:9ee185156008f22318020a0329eecbbd268bf933e604a1573cddf0a70ec02a53  Scripts/probe-auftraege.sh
- fp:4cc20b13405b8a2b48b3b2c718c0911701c148516e9b6e71306ae2898e691fee  Scripts/probe-vorbedingungen.sh
- fp:b071115be2319a2330e5242fbb9a82a57420a4d294ec889023fcbc5c81627113  Tests/release/test-241-probe.sh
- fp:ccd2a6aee0ced77e2131572182bb96f9cae414c99d729cba7dcc347207971012  server/test/probe-fingerabdruck.test.ts
- fp:a256a3c1741fa17d1cdc2b620fe85ea72972b0291a3bf2d674ea4b03d67c6b72  server/test/probe-inhalt.test.ts
- fp:d23a19e47f676ef123c25ac693eeaf1cce6ace6c421c7be32fd755f702782f20  server/test/probe/auftraege.ts
- fp:561f12a00498c3380d323754370a862a56c37cdca3daebab65f88f07256d411c  server/test/probe/fingerabdruck.ts
- fp:2721b9543d7b2717f5934f86b1498a1a3ca76a0ae3bda9e742e9348e03ddef6d  server/test/probe/inhalt.ts

## Freigabe trotz AMBIGUOUS

PO-Freigabe go 2026-12-12: F007 durch Neuerzeugen auf gesichertem Stand erledigt; F005/F006 LOW, nicht blockierend, ins Issue; F003 Probe-Befund ins Issue

(workflow.py override-ambiguous, 2026-12-12T08:31:01)

## Geprüfte Dateien

- sha256:a69090c8abd35c2abed8c2c8b7c755f2b2979c132c87db446cd1a124b88443ad  DOCS/probe/geraetelauf.md
- sha256:5bac5710db43bc69affb710e21905188e75230022148716e9eacad5d71eee377  DOCS/probe/protokoll-lokal.md
- sha256:50632a8db200f113c133ce3a4aa15bf8f8fdb0ef8fe3be9f7bf8872ce4aa018f  DOCS/probe/protokoll-vorlage.md
- sha256:db0c7a49922753d81fbba8c88a981b1b0d25d4256c466aea059dee2572968ace  Scripts/probe-auftraege.sh
- sha256:07461d92cedc87ae5c2b328aed3bc7a92118fa88cf5394beb83fb4f47c2eee4b  Scripts/probe-vorbedingungen.sh
- sha256:a11dfa7e2300f92ac80f994eadbbbf31725e4eebabf84efd1b37151f4be40f8f  Tests/release/test-241-probe.sh
- sha256:b3afdc2406469af5d2d4cd8a158bbdd3fe8312c46283b0ad4971a0e0db5a954d  server/test/probe-fingerabdruck.test.ts
- sha256:2c80fa8edfa56c237f804b1d6ce493ef3ef7b81dc3793a1ba6b644521ead901c  server/test/probe-inhalt.test.ts
- sha256:e3335b0eecfe6255de0f923e5cf40cbabc4c073c60db8a58fcc401097b97f3cf  server/test/probe/auftraege.ts
- sha256:9362939d43f4e6922264ef665969de49212d06b88158b998dcff500e15b418fc  server/test/probe/fingerabdruck.ts
- sha256:ee6a3160f46154d7d1d0046aaac1dafb8890c0660ad0aea8afdc0d3db5c0b56a  server/test/probe/inhalt.ts

## Prüfbasis

- base: fb4a94d541de3b571e866ec0280c5b275451ba84
- blob:1d6a220f3734976d307022ad4b76e3cb9d791d36  DOCS/probe/geraetelauf.md
- blob:75f2a8c5d9659f8f41ce6f472c1087e61ec336ba  DOCS/probe/protokoll-lokal.md
- blob:1679879cb428247959f6790f15658d2b3615d6e3  DOCS/probe/protokoll-vorlage.md
- blob:73a34905741fada31fa002b9005e77f691bbbb6d  Scripts/probe-auftraege.sh
- blob:9d40a104e551d098751e75763632ec78db76c52d  Scripts/probe-vorbedingungen.sh
- blob:6949cb635ca31b7d63a7ab7c6b9a39bf5e9c61e2  Tests/release/test-241-probe.sh
- blob:ae5e83d51b119caa340bd5317f9d0d5ad722b9a1  server/test/probe-fingerabdruck.test.ts
- blob:0363a8226505b203907bf8c2ab938e198a8e668b  server/test/probe-inhalt.test.ts
- blob:b21ac9dee2512214c21efa5742748a6f72e158fd  server/test/probe/auftraege.ts
- blob:7182ee651965de08941d16195ef85da61e899647  server/test/probe/fingerabdruck.ts
- blob:d97d77d0e882360836c27fdbea430a641bb7ef99  server/test/probe/inhalt.ts
- fp:da936bc9d177058da37aa208e07b7495fdf67e9f2c58af1f8cff9ab9d83e5a09  DOCS/probe/geraetelauf.md
- fp:4d462b8ba9845399a24a95828f66f02ad5e740044833bea1fe093549963343c0  DOCS/probe/protokoll-lokal.md
- fp:096b1163a08ff17ce6a3f6c38da1f51b209aefd9861f5b80d2af3889363e6a15  DOCS/probe/protokoll-vorlage.md
- fp:9ee185156008f22318020a0329eecbbd268bf933e604a1573cddf0a70ec02a53  Scripts/probe-auftraege.sh
- fp:4cc20b13405b8a2b48b3b2c718c0911701c148516e9b6e71306ae2898e691fee  Scripts/probe-vorbedingungen.sh
- fp:b071115be2319a2330e5242fbb9a82a57420a4d294ec889023fcbc5c81627113  Tests/release/test-241-probe.sh
- fp:ccd2a6aee0ced77e2131572182bb96f9cae414c99d729cba7dcc347207971012  server/test/probe-fingerabdruck.test.ts
- fp:a256a3c1741fa17d1cdc2b620fe85ea72972b0291a3bf2d674ea4b03d67c6b72  server/test/probe-inhalt.test.ts
- fp:d23a19e47f676ef123c25ac693eeaf1cce6ace6c421c7be32fd755f702782f20  server/test/probe/auftraege.ts
- fp:561f12a00498c3380d323754370a862a56c37cdca3daebab65f88f07256d411c  server/test/probe/fingerabdruck.ts
- fp:2721b9543d7b2717f5934f86b1498a1a3ca76a0ae3bda9e742e9348e03ddef6d  server/test/probe/inhalt.ts
