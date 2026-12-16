# Adversary Dialog — feat-324-modellprobe
Spec: docs/specs/fast/feat-324-modellprobe.md
Datum: 2026-12-16 09:55

## Checkliste
- [x] **AC-1:** Given ein leeres Prüfkonto am Prüfdienst / When das Modell je einen Satz für die zehn Arten der Tabelle bekommt und die Werkzeuge nativ aufruft / Then nimmt der Dienst je Art genau eine Lieferung an, die ihre Prüfregel erfüllt, und das Protokoll nennt je Satz jeden gesendeten Lieferaufruf wörtlich.
- [x] **AC-2:** Given die zehn Lieferungen aus demselben Modell-Lauf liegen bereit / When sich die App im Simulator an diesem Konto anmeldet und öffnet / Then erscheint jede Gewohnheit ohne weiteres Zutun unter ihrem gelieferten Namen und nimmt je Art den Eintrag aus der Tabelle an, mit einem Bild je Art.
- [x] **AC-3:** Given je Art ein Eintrag in der App / When `history` und `overview` gelesen und danach das Paket per `item_withdraw` zurückgenommen wird / Then zeigt `history` jeden Eintrag mit richtigem Wert, und nach dem nächsten Öffnen ist in App und `overview` keine Gewohnheit und kein Stufenplan von Claude mehr aktiv.
- [x] **AC-4:** Given das Eingabeschema von `tracker_create` ohne `answer` (Zustand vor #306) / When derselbe Skala-Satz läuft / Then ist die Probe rot, und der Befund nennt als Grund, dass `answer` als Text ankam; bleibt sie grün oder wird sie aus anderem Grund rot, gilt die Gegenprobe als nicht bestanden.
- [x] **AC-5:** Given ein Satz ist im ersten Lauf rot / When die Probe ihn wiederholt / Then geschieht das höchstens einmal, das Protokoll führt beide Läufe mit Aufrufen und Befund, und die Übersicht unterscheidet „grün“, „grün im zweiten Lauf“ und „rot“.
- [x] **AC-6:** Given der Modell-Lauf startet / When der Client seine Verbindungen meldet / Then ist der Prüfdienst auf 127.0.0.1 die einzige, sonst bricht die Probe ab; im ganzen Änderungssatz sind App-Code, `server/src/` und `Contracts/` unverändert (0 Zeilen).
- [x] **AC-7:** Given die Auswertung mit festen Mitschriften ohne Modell / When sie eine richtige Lieferung, ein Objekt als Text, falsche Werte, keine Lieferung und eine doppelte Lieferung bewertet / Then ist nur die richtige grün, und jeder andere Befund nennt seinen Grund.

## Dialog

Gelesen und geprüft: Spec und Festlegungen, `git diff 6c7f714c...HEAD` (19 Dateien), Protokoll, Bilder, lokale Rohprotokolle. Nicht gestartet: xcodebuild, Simulator, claude, Scripts/modellprobe.sh und Scripts/kettenprobe.sh. Die QA-Gate-Suite (`qa_gate.py --run`, Unit-Tests per xcodebuild) lief deshalb nicht; gelaufen sind nur die erlaubten Prüfungen (Zahlen unten).

Ausgeführt: `server/scripts/test-local.sh node --test 'test/*.test.ts'`: 1673 bestanden, 0 fehlgeschlagen, 0 übersprungen. Shell-Prüfungen: test-kettenprobe-auswertung 115 von 115, test-241-probe 92 OK und 0 FAIL, test-234-sprache, test-281-sperren, test-202-umfang, test-kettenprobe-vollstaendig (59 Paare, 40 Proben, 0 Befunde) grün. test-229-8-abschluss: 403 von 405, die zwei FAIL betreffen ChallengeBreiteUITests und ErinnerungSchalterNeuinstallationUITests (Zeile „Ergebnis aus dem Gesamtlauf“ fehlt); beide Klassen und die gelesene Ergebnisdatei (unter dem ignorierten Ordner DOCS/artifacts) liegen außerhalb des Änderungssatzes, die Ausnahme für ModellGewohnheitenUITests selbst ist OK. Dasselbe Skript steht schon im Artefakt `release-alle.txt` der Umsetzung rot, mit gleichem Befund (nicht Teil des Änderungssatzes). Eigene Wertungsfälle (21 feste Mitschriften) und Mutationen von `modell.ts` auf einer Kopie im Temp-Ordner (10 Mutationen, 8 von den Tests entdeckt; zwei Überlebende: F004).

### Runde 1
**Adversary:** AC-1, falsches Grün: Kann ein Satz grün werden, ohne dass das Modell nativ lieferte, mit fremder Verbindung oder bei gescheitertem Client?
**Beweis:** Aufrufe entstehen nur im Vorsatz (`vorsatzStarten`, hört auf 127.0.0.1), das Modell hat `--tools ""`. `verbindungenPruefen` bricht bei jeder anderen Verbindung oder einem fremden Werkzeug ab; `mangel()` macht Exit ≠ 0, kein Ergebnis, `is_error`, Zeitgrenze und `permission_denials` zu einem Abbruch (Exit 2), nie zu „keine Lieferung“. Ein Lauf ohne Aufruf ist rot („keine angenommene Lieferung (0 abgelehnt)“). Eigene Mitschriften: Lieferung plus `overview` grün; Lieferung plus angenommenes `item_update` und plus angenommenes `item_withdraw` rot („2 angenommene Lieferungen“); Lieferung plus abgelehntes `item_withdraw` grün (die Rücknahme ist nicht erfolgt, die Lieferung bleibt); falsches Werkzeug rot; `answer` als Text, abgelehnt und danach richtig angenommen: rot; `stages` als Text, `joker` als Text, `answer.goal` als Text, `levels` als Objekt mit `length: 3`: alle rot; `minutes: "10"` rot; zwei angenommene `tracker_create` rot; `arguments: null` rot ohne Absturz. Protokoll: 10 Lieferaufrufe im Abschnitt dienst, je Art grün im ersten Lauf, Verbindungen „healthy-habits (connected), 15 Werkzeuge“.
**Ergebnis:** AC-1 PROVEN. Gegenprobe zu AC-1: Ein roter Satz aus „Objekt als Text in verschachteltem Feld“ (`stages.0.content` als Text) trägt nur die Folgegründe („nicht gesetzt“), nicht „kam als Text an“; rot bleibt er (F005).

**Adversary:** AC-4 und AC-5: Besteht die Gegenprobe auch aus falschem Grund? Wiederholt `satzFahren` mehr als einmal oder nimmt zu viel/zu wenig zurück?
**Beweis:** `gegenprobeBestanden` verlangt „`answer` kam als Text an“ und lehnt Grün und fremde Gründe ab (3 eigene Fälle: bestanden nur mit dem Textgrund; ein Lauf mit richtigem `answer` Objekt, aber anderem Rotgrund, ist „bestanden“ nur, weil zusätzlich der Textgrund da ist, nicht umgekehrt). Mutation „Prüfung des Textgrunds entfernt“ wird vom Test entdeckt. Mutation „zweiter Lauf doppelt“ und „Rücknahme entfernt“ werden entdeckt. Eigene Fälle für `satzFahren`: Lauf 1 mit angenommenem A (mit späterem `item_update`) und B (vom Modell selbst per `itemId` zurückgenommen): nur A wird zurückgenommen, Ergebnis „grün im zweiten Lauf“; zweimal rot: „rot“, genau 2 Läufe. Die Gegenprobe im Protokoll: „2 abgelehnt“, `answer` als Text.
**Ergebnis:** AC-4 und AC-5 PROVEN. Rest: Rücknahme durch das Modell mit `package` statt `itemId` kennt `satzFahren` nicht; die Probe würde die Kennung erneut zurücknehmen, der Dienst lehnt ab, Abbruch Exit 2, kein falsches Grün (F005, Randfall).

**Adversary:** AC-6 und AC-7: Ist die Aussage „Prüfdienst auf 127.0.0.1 einzige Verbindung“ und „0 Zeilen“ belegt?
**Beweis:** `git diff 6c7f714c...HEAD` auf `Meditationstimer iOS/`, `Meditationstimer Watch App/`, `MeditationstimerWidget/`, `Services/`, `Meditationstimer.xcodeproj/`, `Localizable.xcstrings`, `Meditationstimer-iOS-Info.plist`, `server/src/`, `Contracts/`: 0 Zeilen (leere Ausgabe der Statistik). `/test/token` steht nur in `server/test/kettendienst.ts`. Suche in den `+`-Zeilen des Diffs nach Rechnerpfaden, Bearer-Werten, UUIDs, Mailadressen, Personennamen: nur zwei Treffer, beide synthetische Eingaben des Schwärzers in `modellprobe.test.ts` bzw. dessen Muster. Das Protokoll hat keine Pfade und keine Token. `docs/artifacts/…/release-alle.txt` nennt einen Temp-Pfad, liegt aber unter dem ignorierten Ordner und ist nicht versioniert. Der Vorsatz leitet im Modus vorlauf an `KETTE_URL` weiter, ohne dass `modell.ts` prüft, dass dort 127.0.0.1 steht (F002); `kettenprobe.sh` setzt die Adresse selbst und der UI-Test prüft sie.
**Ergebnis:** AC-6 PROVEN für den Aufruf über die Skripte; F002 für den direkten Aufruf. AC-7 PROVEN: die Tests in `modellprobe.test.ts` (alle zehn Arten richtig grün, falsche Werte, keine, doppelte, Text statt Objekt) laufen grün, jeder Befund nennt seinen Grund.

### Runde 2
**Adversary:** AC-2: Prüft der UI-Test je Art wirklich, was die Tabelle verlangt, und gibt es ein Bild je Art?
**Beweis:** Bilder angesehen (vermeiden, selbstfuellend, nach der Rücknahme, stufenplan, tagesblatt): Selbstfüllend zeigt „1 von 4 diese Woche“ ohne Knopf; Stufenplan „Erledigt“ mit Notiz „Probe 324 stufenplan“; Skala „4 von 5“ mit Notiz; Tagesblatt nennt „Treppe statt Aufzug 1 / 5“, „Bett machen“, „Süßes Nichts“, „Griff zum Handy“ unter gelieferten Namen. Namen, Kennungen und Werte kommen aus `KETTE_VORLAUF` und `show`, nie aus der Datei. Je Art läuft eine eigene Aktivität (`xcuitest.log`: je Art Aktivitäten „sichtbar“, „eintragen“, „Tagesblatt“, „Rückblick“), 12 Bilder liegen vor. `Executed 1 test, with 0 failures`, `Executed 1 tests, 0 übersprungen, 0 fehlgeschlagen`. Der Lauf sagt „Stand: ee4b33ad+lokal“; seitdem änderten sich Swift und Skripte nicht (`git diff --stat ee4b33ad HEAD`: nur Protokoll, Spec 241, test-241).
**Ergebnis:** AC-2 PROVEN mit Einschränkung: Das Bild `modell-vermeiden.jpg` zeigt den Eintrag nicht (die Zeile ändert sich nicht, „0 Tage“ vor und nach dem Tipp); der Eintrag ist nur über Tagesblatt und `history` belegt (F003, LOW).

**Adversary:** AC-3 und die Regel aus DOCS/vertrag/lieferformat.md Zeile 149 (zurückgenommene Gewohnheit bleibt mit Verlauf): Ist die Auslegung des Tests mit dem Wortlaut von AC-3 vereinbar?
**Beweis:** AC-3 sagt „keine Gewohnheit und kein Stufenplan von Claude mehr aktiv“. Der Test prüft nach der Rücknahme: keine Karte unter „Heute“, `overview` zählt 0 Gewohnheiten und 0 Stufenpläne von Claude, `building` leer, `waiting` 0, `history` nennt keine der zehn Kennungen; zusätzlich bleiben die Zeilen der fünf Nicht-Karten-Arten als eigene stehen (Bild `modell-nach-der-ruecknahme.jpg`: „Bett machen“, „Süßes“, „Griff zum Handy“, „Abends naschen“, und die Skala-Gewohnheit „Schlafqualität“ als Zeile). Das deckt sich mit Zeile 149 („item_withdraw nimmt die Karte aus ‚Heute‘, die Gewohnheit bleibt mit ihrem Verlauf“) und mit der Regel, dass die App nichts als „von Claude“ kennzeichnet. Wörtlich gelesen könnte „keine Gewohnheit mehr aktiv“ auch heißen, dass die Zeilen verschwinden; dann widerspräche der Vertrag der Spec.
**Ergebnis:** AC-3 PROVEN unter der Auslegung „von Claude“ = Herkunft Claude (Dienst und Vertrag); die Gegenlesart ist mit dem Vertrag nicht vereinbar, also kein Befund, aber dem Tech Lead mitzuteilen (F006, ohne Schwere). `history` mit richtigem Wert: `warteAufZeile` vergleicht je Art mit Gegenprobe gegen den Stand ohne Eintrag (die Gegenprobe ist im Test selbst, Mutation nicht möglich: nur Code gelesen).

**Adversary:** Vorlauf in `Scripts/kettenprobe.sh`: Ändert sich ohne `KETTE_VORLAUF` etwas, und kann der Vorlauf rote Sätze verdecken?
**Beweis:** Alle neuen Zweige sind mit `[ -n "${KETTE_VORLAUF:-}" ]` bewacht; `vorlauf_beenden` tut bei leerem `vorlauf_pid` und leerer Datei nichts; die Prüfung `test-kettenprobe-auswertung.sh` (115 Prüfungen, darunter Verhalten mit und ohne Vorlauf, Exit 2 bei scheiterndem Vorlauf, ohne Filter, Aufräumen) ist grün. `soll_tests` ModellGewohnheitenUITests=1. Aber: In `alleFahren` (Modus vorlauf) ist der Exit-Code `lieferungen.length === 10`, nicht die Wertung. Ein Satz, der nach beiden Läufen „rot“ ist, aber eine angenommene Lieferung hat (zum Beispiel falscher `dailyGoal`), ergibt trotzdem Exit 0; der UI-Test läuft, und `Scripts/modellprobe.sh app` meldet „BESTANDEN“. Das Protokoll nennt den Satz rot, der Gesamtlauf nicht (F001).
**Ergebnis:** Verhalten ohne Vorlauf PROVEN unverändert; F001 MEDIUM.

**Adversary:** Verschobene Helfer: im Verhalten gleich?
**Beweis:** Diff `KettenprobeUITestCase.swift` gegen die entfernten Helfer in `RueckwegGewohnheitenUITests.swift`: nicht Zeichen für Zeichen gleich. `tippePlus`/`tippeStufe` finden die Zeile über `zeile(name)` (Zelle mit `staticText` gleicher Kennung) statt über `label == name`; Scrollen über `scrollTo` statt `swipeUp`-Schleife; `beantworte` mit `wert: Int?`, Karte über `waitForExistence || scrollTo`, `isHittable`-Fall mit `scrollTo` statt `swipeUp`; `schliesseImpulsAb`/`beantworteFrage` ebenso; `private` wurde zu intern. `pruefeEintragImTagesblatt` hat nur den neuen Parameter `nurName` (Vorgabe false), `status` und `oeffneTagesblatt` sind wörtlich gleich. Ob `RueckwegGewohnheitenUITests` (12 Tests) und `KettenprobeGewohnheitenUITests` damit grün bleiben, belegt erst der nachlaufende Lauf (offen, kein Befund).
**Ergebnis:** AMBIGUOUS bis zum Rückweg-Lauf (F007, LOW, Verweis auf den offenen Lauf).

**Adversary:** Tests: überleben Mutationen?
**Beweis:** Auf einer Kopie im Temp-Ordner: Entfernen der Textprüfung, der Doppelprüfung, der Werkzeugprüfung, der Lesewerkzeug-Liste, der Textgrund-Prüfung der Gegenprobe, der Annahme-Auswertung im Vorsatz, der Rücknahme in `satzFahren` und der Wiederholungsgrenze: jeweils mindestens ein Test rot. Überlebt haben (a) die Liste-Prüfung `LISTEN` (ein Feld als Objekt statt als Text oder Liste), (b) `!==` gegen `!=` (Zahl als Text `"5"`). Beides ist an anderer Stelle abgesichert (Text-Prüfung bzw. `JSON.stringify`-Vergleich bleibt rot), die Lücke im Test bleibt (F004).
**Ergebnis:** F004 LOW.

### Runde 3 (Behebung, Commit 220ab40b)
**Adversary:** Sind F001, F002, F004, F005 wirklich behoben, und bringt die Änderung neue Fehler (Abbruch bei fremder Rücknahme)?
**Beweis:** Server-Suite 1681 bestanden, 0 fehlgeschlagen, 0 übersprungen; 0 Zeilen in App-Code, `server/src/`, `Contracts/` bleiben. Mutationen auf Kopie im Temp-Ordner, jede von mindestens 2 Tests entdeckt: Rücknahme per `itemId` entfernt, Rücknahme per Paket entfernt, `vorlaufUrteil` ohne Rot, Loopback-Prüfung entfernt, `item_update` im Bestand mitgezählt, Bestandsfortschreibung in `alleFahren` entfernt, `stages.N.content` aus den Strukturfeldern, Listenprüfung `LISTEN`, strenge Gleichheit (die beiden letzten waren in Runde 2 überlebt, jetzt tot). Eigene Fälle: Rücknahme eines früheren Satzes per `itemId` oder per Paket `Probe` bricht ab; eigene Rücknahme im selben Lauf und abgelehnte Rücknahme fremder Lieferung brechen nicht ab; `pruefdienstAdresse` nimmt nur `http://127.0.0.1[:port]` an, lehnt `127.0.0.1.evil.com`, `https`, `localhost`, `127.0.0.1@evil.com`, leer ab; `vorlaufUrteil` Exit 1 bei jedem roten oder ungelieferten Satz; `stages.1.content.goal` als Text trägt den Grund „kam als Text an“.
**Ergebnis:** F001, F002, F004, F005 behoben. Neu: Ein angenommenes `item_update` auf eine frühere Lieferung bricht nicht ab (der Satz wird wegen „2 angenommene Lieferungen“ rot), beeinflusst früheren Satz aber nicht seine Wertung; als Grenze akzeptiert. F003 und F006 bleiben als genannte Grenzen, F007 hängt am eingereihten Lauf.

**Stand der Befunde nach Runde 3:** F001 behoben, F002 behoben, F003 offen (Grenze, LOW), F004 behoben, F005 behoben, F006 offen (Grenze, LOW), F007 offen (Nachweis durch den Lauf der Klassen Rueckweg und KettenprobeGewohnheiten).

**Implementierer:** keine Rückfrage; Befunde gehen an den Tech Lead.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Code- und Testdateien des Änderungssatzes

Code reference: server/test/probe/modell.ts:97
Code reference: server/test/probe/modell.ts:132
Code reference: server/test/probe/modell.ts:393
Code reference: server/test/kettendienst.ts:223
Code reference: server/test/modellprobe.test.ts:305
Code reference: Scripts/modellprobe.sh:73
Code reference: Scripts/kettenprobe.sh:307
Code reference: LeanHealthTimerUITests/ModellGewohnheitenUITests.swift:360
Code reference: LeanHealthTimerUITests/KettenprobeUITestCase.swift:842
Code reference: LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift:130
Code reference: LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift:151
Code reference: Tests/release/test-241-probe.sh:503
Code reference: Tests/release/test-234-sprache.sh:55
Code reference: Tests/release/test-229-8-abschluss.sh:287
Code reference: Tests/release/test-kettenprobe-auswertung.sh:247

## Befunde

Finding F001
ID: F001
Severity: MEDIUM
Category: spec_violation
Description: Im Modus app (vorlauf) hängt der Exit-Code nur an der Zahl angenommener Lieferungen. Ein Satz, der rot gewertet ist (Prüfregel verletzt, auch „grün im zweiten Lauf“ nicht erreicht), aber angenommen wurde, gelangt mit in die App; `Scripts/modellprobe.sh app` endet bei grünem UI-Test mit „BESTANDEN“. Die Spec (AC-1, „Ein Fehler ... ist ein Ergebnis“) verlangt keinen Abbruch dafür, doch ein Gesamtgrün trotz rotem Satz ist ein falsches Grün des Skriptergebnisses.
Evidence (alter Stand, behoben in 220ab40b, jetzt vorlaufUrteil in server/test/probe/modell.ts:132): server/test/probe/modell.ts (`return lieferungen.length === ARTEN.length ? 0 : 1;`), Dokumentation im Kopf: „vorlauf je Art eine angenommene Lieferung“; nicht durch einen Test in `modellprobe.test.ts` abgedeckt.
Remediation: Im Modus vorlauf zusätzlich `zahl("rot") === 0` verlangen (Exit 1, UI-Test läuft trotzdem nicht, oder Exit-Code getrennt melden), oder im Skript und in der Spec ausdrücklich festhalten, dass `app` nur AC-2 und AC-3 belegt und AC-1 allein vom Modus dienst kommt.

Finding F002
ID: F002
Severity: LOW
Category: edge_case
Description: Im Modus vorlauf wird `KETTE_URL` ungeprüft als Ziel des Vorsatzes und für `/test/neu`, `/test/token` genommen; Spec AC-6 nennt den Prüfdienst auf 127.0.0.1 als einzige Verbindung. Über `kettenprobe.sh` ist die Adresse immer lokal (der UI-Test prüft `host() == 127.0.0.1`), beim direkten Aufruf von `node test/probe/modell.ts vorlauf` nicht.
Evidence (alter Stand, behoben, jetzt pruefdienstAdresse in server/test/probe/modell.ts:393): server/test/probe/modell.ts
Remediation: Im Modus vorlauf `new URL(KETTE_URL).hostname === "127.0.0.1"` verlangen, sonst Exit 2.

Finding F003
ID: F003
Severity: LOW
Category: edge_case
Description: Bild `modell-vermeiden.jpg` zeigt den Eintrag nicht (Zeile unverändert, „0 Tage“); AC-2 verlangt „ein Bild je Art“. Der Eintrag ist über Tagesblatt-Prüfung und `history` belegt, aber das Bild belegt ihn nicht.
Evidence: docs/artifacts/feat-324-modellprobe/bilder/modell-vermeiden.jpg; LeanHealthTimerUITests/ModellGewohnheitenUITests.swift (Fall `vermeiden` in `trageEin`: „Der Eintrag aendert die Zeile nicht“).
Remediation: Bild nach dem Tipp aus dem Tagesblatt (Zeile „Abends naschen“) aufnehmen oder im Protokoll sagen, dass das Bild der Art den Stand der Liste zeigt.

Finding F004
ID: F004
Severity: LOW
Category: anti_pattern
Description: Zwei Mutationen von `bewerten` überleben die Tests: die Listen-Prüfung (`levels`/`stages` als Objekt mit `length`) und die strenge Gleichheit (Zahl als Text, `"5"` statt 5).
Evidence: server/test/probe/modell.ts:94 (`LISTEN`) und :97; server/test/modellprobe.test.ts:305 prüft nur Text, kein Objekt.
Remediation: Je ein Test mit `levels: {length: 3}` und `dailyGoal: "5"`.

Finding F005
ID: F005
Severity: LOW
Category: edge_case
Description: (a) Ein Strukturfeld unterhalb eines Textes (`stages.0.content` als Text) ist rot, aber nur mit Folgegründen, ohne „kam als Text an“. (b) Nimmt das Modell im ersten Lauf per `package` statt `itemId` zurück, nimmt `satzFahren` dieselbe Kennung erneut zurück; der Dienst lehnt ab, die Probe bricht mit Exit 2 ab (kein falsches Grün).
Evidence: server/test/probe/modell.ts:69 (jetzt `strukturfelder`; früher STRUKTURFELDER ohne `stages.N.content`) und satzFahren (`schonZurueck` nur über `arguments.itemId`).
Remediation: `stages.0.content`, `stages.1.content` in STRUKTURFELDER; Rücknahme per `package` in `schonZurueck` berücksichtigen oder die Ablehnung „bereits zurückgenommen“ als Erfolg zählen.

Finding F006
ID: F006
Severity: LOW
Category: spec_violation
Description: Wörtlich gelesen verlangt AC-3 „keine Gewohnheit ... mehr aktiv“; der Test und der Vertrag (DOCS/vertrag/lieferformat.md Zeile 149) lassen die Gewohnheiten als eigene Zeilen stehen. Vereinbar nur mit „von Claude“ = Herkunft. Kein Fehler der Umsetzung, sondern eine Unschärfe des Wortlauts.
Evidence: LeanHealthTimerUITests/ModellGewohnheitenUITests.swift:360 (`nimmPaketZurueck`), docs/artifacts/feat-324-modellprobe/bilder/modell-nach-der-ruecknahme.jpg
Remediation: Wortlaut von AC-3 im Spec angleichen („keine Gewohnheit gilt noch als von Claude geliefert“).

Finding F007
ID: F007
Severity: LOW
Category: regression
Description: Die in die Basis verschobenen Helfer sind nicht verhaltensgleich zu den entfernten (Zeilensuche, Scrollen, `private` entfällt). Ein Nachweis für `RueckwegGewohnheitenUITests` und `KettenprobeGewohnheitenUITests` steht noch aus.
Evidence: LeanHealthTimerUITests/KettenprobeUITestCase.swift:842 und :873 gegen die entfernten Helfer in LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift (Diff).
Remediation: Den nachlaufenden Lauf von RueckwegGewohnheitenUITests (12 Tests) und KettenprobeGewohnheitenUITests abwarten; erst dann gilt der Punkt als erledigt.

## Verdict

**VERIFIED**

Alle sieben Kriterien belegt (AC-1 bis AC-7), kein Befund ist CRITICAL oder HIGH. F001 (MEDIUM) ist in 220ab40b behoben; F007 hängt am offenen Lauf der Klasse RueckwegGewohnheitenUITests.

Tests (Runde 3: 1681 bestanden): 1673 bestanden, 0 fehlgeschlagen, 0 übersprungen (Server-Suite); Release-Prüfungen bis auf die zwei vorbestehenden FAIL in test-229-8-abschluss (Klassen außerhalb des Änderungssatzes) grün.

## Geprüfte Dateien

- sha256:6c27af60776afb897835e04793fe3d1fbd150ac76ccd439ffb534a623f91e541  LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift
- sha256:c915320544ff4ae1dffae3a604ff4ed7aec0667368da94abb4023534a59cad36  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- sha256:3cc38a1f0bbfc689da6e69b6eec07b2725c142a6b97d1034064585fec2264a54  LeanHealthTimerUITests/ModellGewohnheitenUITests.swift
- sha256:5c2f5453258f97da4cb832c4cdb7ae4542147df2c19a84f448debe3d93630fb8  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- sha256:0e22062d1faf0b4f18f31a814a5dc7740efaba40977039cf2d5581884b7852a5  Scripts/kettenprobe.sh
- sha256:19cd5baa6153bd848b6475edf9730374348f1053fbc4c2c2ff3a19b9d5147f5e  Scripts/modellprobe.sh
- sha256:f838b5575e91d966302d135a3d949d466a7e9e428254385800031d818c0cd669  Tests/release/test-229-8-abschluss.sh
- sha256:b3c8297f4e489102701643ea48994f6e09b046bb68d41081152e66683bce34b1  Tests/release/test-234-sprache.sh
- sha256:b0f7f05ba9ed9d785c2a4a73535eb26a7779be59259ab59c4fb5df8cb42dd5d5  Tests/release/test-241-probe.sh
- sha256:648353efc5c432515dba29bcdc0071e2f7165ca691833e4cb4e27299bb538d10  Tests/release/test-kettenprobe-auswertung.sh
- sha256:fae7742e74d81803b2080d32fd56d6e055dcdc67e9957b3b0d937ee397e64c68  server/test/kettendienst.ts
- sha256:d3d53b3f050848218d878463b9a24366be19dca5a5c42dba0e1cc2463408ef8a  server/test/modellprobe.test.ts
- sha256:bdac668c7d985f5d87bfc255bde93546066c92ac8cb0ad546d6c7f66841eb6ff  server/test/probe/modell.ts

## Prüfbasis

- base: 6c7f714c43b750fc687d8c03f17adf09b97370dc
- blob:1bc783cb5e932f271f3027b57f25f8bd136d533f  LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift
- blob:047cde82c1b3c444036b5644b90e19ba9e000c42  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- blob:4b141ce482994c796dd00fb9361b8a0b251f7a3b  LeanHealthTimerUITests/ModellGewohnheitenUITests.swift
- blob:52e8086a693f191d3b72a9b30b5a91eceb47e65a  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- blob:e2f030b82609b7d19d1807dba710d3fd123fe3c5  Scripts/kettenprobe.sh
- blob:3ee08e3f6d0fdaf8a66c196548db54a889be97f7  Scripts/modellprobe.sh
- blob:1b022def4bcef542000db5e24bf114397ae2c347  Tests/release/test-229-8-abschluss.sh
- blob:2fee2865565158cf4ec909d85f1cf89b7c01ee59  Tests/release/test-234-sprache.sh
- blob:93738209ccbd083e832b4be33840c29ba32e4a99  Tests/release/test-241-probe.sh
- blob:8e6215ab1612227de57489658e2986340d6c36be  Tests/release/test-kettenprobe-auswertung.sh
- blob:3e5220ba443ae4b74fb568025dde8abeb03994c9  server/test/kettendienst.ts
- blob:f6024eeca346e732c2a4fa4999fce178dd2f55dd  server/test/modellprobe.test.ts
- blob:497f44303b681fc976eee695b66306b0f5c5c0c8  server/test/probe/modell.ts
- fp:0637492f4c79b4e69546a84ab428764fbcfd27725ba183203013bddb0c19d30b  LeanHealthTimerUITests/KettenprobeGewohnheitenUITests.swift
- fp:dc5f912935a8eec42f40d9490a55ca7047078e834ad3b96a8734822e599ee2d5  LeanHealthTimerUITests/KettenprobeUITestCase.swift
- fp:0cedc01f25a9ffc0c14ca7a33a4d98748b440833178cb9f423e0c21b83439321  LeanHealthTimerUITests/ModellGewohnheitenUITests.swift
- fp:02a8e93f1b0985f82594efa563c0771081a29402f1298f21cdb6a495efa2a8da  LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift
- fp:ada137b7f0ee196b8a3293f1d72b2f77a4e221cf430907f0cefcfc7d87424b3c  Scripts/kettenprobe.sh
- fp:eb8f60ef3d5ade4ed9dd2af7cea17e90a2b9938484b1a09c9004220f18e03fe8  Scripts/modellprobe.sh
- fp:d342ea1a0b0dda883c07bf45c7cb699b2202d13119bf69d5e5a582f09c1a7f59  Tests/release/test-229-8-abschluss.sh
- fp:c3f7f1defdc4cd6fa27f2179179e3ab6ed740ec3f646c54f7e1594f5f4a0033a  Tests/release/test-234-sprache.sh
- fp:eabcf6c99e13682215bc7e0c84f71e34c76e1ec62b69ccf45a3d55992d1d457b  Tests/release/test-241-probe.sh
- fp:b24c75bd5faaa74b018fca16bc4b8e34f6884820bcef5cff3737bca8d33c21f8  Tests/release/test-kettenprobe-auswertung.sh
- fp:8a7ec0fc6029b071e073088d4770ecb58eaf1f207b1daf83094559928c89fba9  server/test/kettendienst.ts
- fp:43fca18279ef8759989ec0f7915448594c924deb6c327a74a40ffcdc8178d11f  server/test/modellprobe.test.ts
- fp:0e4bd1c7c28a77e78c1ee67da18cae10eac70b8972db69d2d0536e51cc8dde77  server/test/probe/modell.ts
