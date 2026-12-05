# Adversary Dialog — konzept-209-app-nach-umbau
Spec: DOCS/specs/features/konzept-209-app-nach-umbau.md
Datum: 2026-12-05 15:20

## Checkliste
- [x] **AC-1:** ADR 0002 existiert und hat die Überschriften Status, Kontext, Entscheidung, Kriterien, Betrachtete Alternativen, PO-Entscheidungen, Draußen, Konsequenzen, Gekippte frühere Entscheidungen.
- [x] **AC-2:** ADR 0002 nennt die drei Bereiche Meditation, Workout, Gewohnheiten als Überschrift oder Aufzählungspunkt der Entscheidung, ordnet Atemübungen der Meditation zu und beschreibt Plan und Erinnerung als Angaben an einem Inhalt.
- [x] **AC-3:** ADR 0002 führt K1 bis K7.
- [x] **AC-4:** Die Alternativen-Tabelle der ADR 0002 hat Spalte „Grund“ und die Zeilen A bis E; A ist als „gewählt“ markiert, B, C, D und E haben je einen Grund (mindestens drei gefüllte Zellen).
- [x] **AC-5:** ADR 0002 hält die PO-Entscheidungen und die Grenze „Draußen“ fest.
- [x] **AC-6:** ADR 0002 verweist auf #209, #160, #159 und ADR 0001, nennt §15 als weiter gültig und hält fest, dass der Werkzeugzuschnitt je Schritt entschieden wird.
- [x] **AC-7:** ADR 0001 ist abgelöst, bleibt aber lesbar.
- [x] **AC-8:** Verweise im Repo gelten nicht mehr die vier Grundformen als geltend.
- [x] **AC-9:** Epic #160 hat den neuen Text.
- [x] **AC-10:** Je Schritt genau ein offenes Issue.
- [x] **AC-11:** Jedes der elf Issues hat die Pflichtabschnitte.
- [x] **AC-12:** Die Zuordnung alt → neu ist vollzogen.
- [x] **AC-13:** #172 und #176 sind aufgelöst.
- [x] **AC-14:** #209 ist abgeschlossen.
- [x] **AC-15:** Umfang: kein Code.
- [x] **AC-16:** Qualität von Spec und ADR 0002.
- [x] **AC-17:** Die Entwurfsseite als Quelle ist vorhanden.

## Dialog

### Runde 1
**Adversary:** Skript `KEEP_GOING=1 Scripts/test-konzept-209.sh` gelaufen: 17 ok, Checks: 17 passed (Ausgabe in `adversary-test-output.txt`). Danach je AC Belege gegen Spec, Dateien und GitHub (nur lesend), siehe unten.
Code reference: DOCS/adr/0002-inhaltsmodell-drei-bereiche.md:3
Code reference: DOCS/adr/0001-inhaltsmodell-grundformen.md:7
Code reference: CLAUDE.md:18
Code reference: CLAUDE.md:192
Code reference: Meditationstimer iOS/CLAUDE.md:5
Code reference: DOCS/konzept-claude-verbindung.md:87
Code reference: DOCS/konzept-claude-verbindung.md:243
Code reference: DOCS/arbeitsweise.md:28
Code reference: Scripts/test-konzept-209.sh:109
Code reference: DOCS/specs/features/konzept-209-app-nach-umbau.md:126
- AC-1: Behauptung: ADR 0002 hat die neun Überschriften. Beleg: `grep -n '^## ' DOCS/adr/0002-…md` zeigt Status, Kontext, Entscheidung, Kriterien K1 bis K7, Betrachtete Alternativen, PO-Entscheidungen, Draußen, Konsequenzen, Gekippte frühere Entscheidungen. Skript AC-1 ok. Ergebnis: PROVEN.
- AC-2: Behauptung: Drei Bereiche als Aufzählung, Atem bei Meditation, Plan/Erinnerung als Angaben. Beleg: ADR Zeilen 26 bis 28 (Meditation mit „Atemübungen gehören dazu“), Satz „Plan und Erinnerung (Anstoß) sind … Angaben an einem Inhalt“. Skript ok. Runde 2: Skript prüft nur Muster; Gegenprobe G3 (Gewohnheiten-Zeile durch Unsinn ersetzt) besteht weiter. Inhaltlich weicht die Klammer der Gewohnheiten-Zeile von der Entwurfsseite ab (F001). Ergebnis: PROVEN mit Hinweis.
- AC-3: Behauptung: K1 bis K7 stehen in der ADR. Beleg: Runde 2: `diff` der sieben K-Zeilen gegen den #209-Kommentar „Schritt 1: Verständnis des Ziels“ ergibt keinen Unterschied (wörtlich). K4 enthält „drei“. Gegenprobe G2: Skript würde auch falsch formulierte K-Zeilen durchlassen (Skript blind für Wortlaut, Inhalt aber korrekt). Ergebnis: PROVEN.
- AC-4: Behauptung: Tabelle A bis E mit Grund, A gewählt. Beleg: ADR Tabelle „Betrachtete Alternativen“: Zeile A „(gewählt)“; Gründe aus der Entwurfsseite Zeilen 378 bis 382 belegt (B vier Schritte; C von Hand eingestellt; D vierzehn offene Schritte; E kein Eintrag in Health). Gegenprobe G4: Skript besteht auch bei Zeilen „| D x | y | z |“ (blind für Inhalt). Ergebnis: PROVEN.
- AC-5: Behauptung: PO-Entscheidungen und Draußen festgehalten. Beleg: ADR Abschnitte PO-Entscheidungen (Weg A, einfrieren, Liste „Meditationen“) und Draußen decken sich mit den Kommentaren „PO-Entscheidungen zu Schritt 3“ und „Schritt 3 freigegeben: Weg A“ sowie Entwurfsseite Zeilen 182 bis 286. Gegenprobe G7 (Musik entfernt) schlägt an. Ergebnis: PROVEN.
- AC-6: Behauptung: Verweise #209, #160, #159, ADR 0001, §15 gültig, Werkzeugzuschnitt je Schritt. Beleg: ADR Status und Konsequenzen; „Konzept §15 bleibt gültig“ im letzten Abschnitt. Gegenprobe G6 (§15 entfernt) schlägt an. Hinweis: Zahl „zehn gebauten Schritte G1 bis G10 und G19“ (ADR Zeile 9) ist elf Schritte; Quelle sagt „elf gebauten Schritte“ (F002). Ergebnis: PROVEN mit Hinweis.
- AC-7: Behauptung: ADR 0001 abgelöst, lesbar, ADR 0002 verlinkt sie. Beleg: `git diff origin/main -- DOCS/adr/0001-…md`: genau eine eingefügte Absatzzeile (Zeile 7), keine entfernte Zeile; sieben Pflichtüberschriften vorhanden (`grep '^## '`). Gegenprobe G1 und G11 schlagen an. Spec nennt Status „in Überarbeitung“, die Datei hatte „Angenommen“; kein Informationsverlust. Ergebnis: PROVEN.
- AC-8: Behauptung: Verweise nachgezogen. Beleg: `git diff origin/main` der vier Dateien gelesen: CLAUDE.md Zeilen 18 und 192, iOS-CLAUDE.md Zeilen 5 und Tageskarte, Konzept §6 und §10 (Zeilen 87, 243), arbeitsweise Zeilen 26 bis 29. `grep Grundform` in den vier Dateien: nur Zeile 192 (mit „abgelöst“). Gegenprobe G5 schlägt an. Repo-weit keine weitere geltende Stelle außerhalb historischer Dokumente. Ergebnis: PROVEN.
- AC-9: Behauptung: Epic #160 neuer Text, Tabelle, alter Text gesichert. Beleg: `gh issue view 160`: Tabelle Nr, Issue, Ort, Was, Abhängig stimmt mit Tabelle 1 überein (S3 und S11 „Mac“, übrige „Mac und Cloud“; Abhängigkeiten S2→S1, S4→S2,S3, S5→S4, S6→S1, S7→S6, S8→S7, S9→S7,S8, S10→S4,S6, S11→S2,S4). Runde 2: Edit-Verlauf per GraphQL; die Vorversion (12:29Z, 3375 Zeichen) steht vollständig im Kommentar „Epic-Text bis 2026-12-05“. K1 bis K7 im Epic gekürzt, aber dort nicht als wörtlich verlangt. Ergebnis: PROVEN.
- AC-10: Behauptung: Je Schritt genau ein offenes Issue. Beleg: `gh issue list --state open`: elf Treffer S1/11 bis S11/11 mit #193 #180 #210 #211 #212 #173 #175 #213 #177 #178 #202; keine weiteren `S<n>/11`. Gegenprobe G9 (STEP_TOTAL=12) schlägt an. Ergebnis: PROVEN.
- AC-11: Behauptung: Pflichtabschnitte je Issue. Beleg: Alle elf Texte gelesen: Kopfzeile „Teil von #160 · Schritt N von 11“, sieben Pflichtüberschriften, mindestens drei Beispiele, Ort mit Mac (und Cloud außer S3 und S11). Inhalt gegen Tabellen 1 und 2 und Textliste verglichen: Grundfähigkeit, Beispiele, Lieferprobe, Texte, Abhängigkeiten, Ort stimmen; Offenes (S3, S6, S10, S11) steht als „offen“, nicht als fest. Hinweis: in jedem Issue steht unter „Abhängigkeiten“ ein Standardabsatz zur Herkunft der Abhängigkeiten, auch bei „keine“ (S1, S3) (F003). Skript prüft Inhalt nicht (blind). Ergebnis: PROVEN mit Hinweis.
- AC-12: Behauptung: Zuordnung alt→neu vollzogen. Beleg: Titel der sieben offenen stimmen mit der Zuordnung; #181 bis #187 CLOSED NOT_PLANNED, letzter Kommentar nennt das Ziel laut Tabelle (#183 und #185 nennen #173, #175, #213, #177). Runde 2: Früherer-Text-Kommentar in allen sieben Issues; Vergleich mit dem ursprünglichen Text per Edit-Verlauf: in allen sieben enthalten, nichts gekürzt. #171 und #174 weiter CLOSED, unverändert (updatedAt 11:43Z und 11:25Z). Ergebnis: PROVEN.
- AC-13: Behauptung: #172 und #176 aufgelöst. Beleg: Beide CLOSED NOT_PLANNED, Kommentar 2026-12-05T14:16Z nennt #213; #213-Text nennt #172 und #176. Ergebnis: PROVEN.
- AC-14: Behauptung: #209 abgeschlossen. Beleg: `gh issue view 209`: CLOSED COMPLETED, letzter Kommentar nennt ADR 0002, #160 und alle elf Nummern. Hinweis: #209 wurde um 14:18Z geschlossen, vor Adversary-Prüfung und vor dem Commit der ADR 0002 (Datei noch unversioniert); der Kommentar behauptet „ADR 0002 gilt“ (F004). Ergebnis: PROVEN mit Hinweis.
- AC-15: Behauptung: Kein Code. Beleg: `git diff origin/main --name-only` plus unversionierte Dateien: nur Dateien im Umfang, kein `.swift`, nichts unter Contracts/, LeanHealthTimer*, xcstrings, Info.plist; Scripts/test-adr-0001.sh und FlowSpec.swift nicht geändert; historische Dokumente nicht geändert; Zweig feat/63-4-heute-karte unverändert (lokal gleich origin). #207 zuletzt 13:56Z, also vor den Änderungen. Ergebnis: PROVEN.
- AC-16: Behauptung: Qualität Spec und ADR. Beleg: Skript AC-16 ok; ADR enthält keine Platzhalter; Spec enthält die Lieferbar-Zeile. Gegenprobe G8 schlägt an. Ergebnis: PROVEN.
- AC-17: Behauptung: Entwurfsseite vorhanden. Beleg: `ls DOCS/artifacts/konzept-160-app-nach-umbau/index.html` vorhanden (484 Zeilen in `git diff --stat`). Ergebnis: PROVEN.
**Implementierer:** (keine Rückmeldung; Prüfung ohne Änderungen am Arbeitsstand)

### Runde 2
**Adversary:** Nachbohren dort, wo Runde 1 dem Skript glaubte. Gegenproben in Kopien unter `scratchpad/adv/c<n>` (Ausgabe `adversary-gegenproben.txt`): G1, G5, G6, G7, G8, G9, G10, G11 schlagen wie erwartet an; G2 (K-Zeilen verfälscht), G3 (Gewohnheiten-Zeile Unsinn), G4 (Alternativen D und E Unsinn) bestehen fälschlich, also ist das Skript für Wortlaut und Begründungen blind. Die Gegenstücke habe ich von Hand geprüft (K1 bis K7 per `diff` wörtlich identisch mit dem Kommentar in #209; Alternativen gegen Entwurfsseite Zeilen 378 bis 382). Issue-Inhalte (Beispiele, Lieferprobe, Abhängigkeiten, Orte) prüft das Skript ebenfalls nicht; von Hand gegen Tabelle 1 und 2 verglichen, keine Abweichung. Früherer Text aller sieben Issues und des Epics per GraphQL-Verlauf mit dem Original verglichen: vollständig.
Code reference: Scripts/test-konzept-209.sh:253
Code reference: DOCS/artifacts/konzept-160-app-nach-umbau/index.html:289
**Implementierer:** (keine Rückmeldung)

### Runde 2 (Nachprüfung nach Behebung)
**Adversary:** F001 behoben: ADR 0002 Zeile 28 nennt die Bausteine jetzt wörtlich wie die Entwurfsseite (index.html:292-296: Antwort, wann der Tag zählt, Rhythmus, Verlauf, Text des Tages); „Frage“ steht nur noch beim Text des Tages. F002 behoben: Zeile 9 „elf gebaute Schritte (G1 bis G10 und G19)“, passt zur Quelle (Kontext:75). F003 behoben: #193 und #210 haben unter „## Abhängigkeiten“ nur noch „keine“; in #177 bleibt der Absatz bei abgeleiteten Abhängigkeiten, kein Verstoß. F004: #209 steht auf CLOSED COMPLETED; der letzte Kommentar ist weiterhin der von 14:18Z (ein Wiederöffnen ist über Kommentare nicht sichtbar, der Endzustand stimmt mit AC-14). ADR 0002 ist noch unversioniert (offen bis zum Commit, kein inhaltlicher Mangel). F005 bleibt Hinweis ohne Spec-Verstoß.
Regressionsprüfung: K1 bis K7 weiterhin wörtlich identisch mit dem #209-Kommentar (`diff`), neun Pflichtüberschriften unverändert, elf Issues `S1/11` bis `S11/11` weiterhin vorhanden, kein `.swift` und nichts unter Contracts/ im Diff, Skript `KEEP_GOING=1`: Checks: 17 passed (neu in `adversary-test-output.txt`).
Code reference: DOCS/adr/0002-inhaltsmodell-drei-bereiche.md:9
Code reference: DOCS/adr/0002-inhaltsmodell-drei-bereiche.md:28
Code reference: DOCS/artifacts/konzept-160-app-nach-umbau/index.html:292
Code reference: Scripts/test-konzept-209.sh:253
**Implementierer:** Befunde F001 bis F003 behoben.

### Befunde
- F001 [BEHOBEN] (MEDIUM, spec_violation): ADR 0002 Zeile 28 gibt als Bausteine der Gewohnheiten-Karte „Antwort (keine, Notiz, Frage, Skala 1 bis 5), Erfüllt-Regel (von Hand oder füllt sich selbst)“ an. Die Entwurfsseite (index.html:292-293) nennt „Antwort: Abschließen, Zahl, Stufen oder Skala, Notiz, oder sie füllt sich selbst“ und „Wann der Tag zählt: eingetragen, mindestens N oder höchstens N“; „Frage“ gehört dort zum Text des Tages. Die Spec verlangt „nichts über die Quellen hinaus“; die Klammer ist eine Umdeutung. Abhilfe: Klammer an die Entwurfsseite anpassen oder streichen.
- F002 [BEHOBEN] (LOW, spec_violation): ADR 0002 Zeile 9 nennt „zehn gebaute Schritte G1 bis G10 und G19“; das sind elf, und die Quelle (DOCS/context/konzept-209-app-nach-umbau.md:75) sagt „elf gebauten Schritten“. Die Spec selbst enthält denselben Zahlenfehler.
- F003 [BEHOBEN] (LOW, anti_pattern): In allen elf Schritt-Issues steht im Abschnitt „Abhängigkeiten“ ein Standardabsatz über „S8 und S9 hängen an S7“ samt Verweis auf „Annahme A-4 der Spec“, auch bei „keine“ (#193, #210). Verwirrend, kein Spec-Verstoß.
- F004 [BEHOBEN, Zustand CLOSED COMPLETED] (LOW, anti_pattern): #209 ist schon geschlossen (2026-12-05T14:18Z) und behauptet „ADR 0002 gilt“, obwohl ADR 0002 noch unversioniert ist und die Prüfung noch lief; Spec-Ablauf Schritt 9 setzt das Schließen ans Ende nach grünem Skript, der Adversary-Lauf steht davor aus. Kein inhaltlicher Fehler; bei BROKEN wäre erneutes Öffnen nötig.
- F005 [Hinweis, offen ohne Spec-Verstoß] (LOW, edge_case): Prüfskript blind für Wortlaut der K-Zeilen, Inhalt der Gewohnheiten-Zeile, Gründe der Alternativen, Issue-Inhalte jenseits der Struktur und die Orte/Abhängigkeiten in der Epic-Tabelle (AC-9 prüft nur `| N | #Nr`). Keine Spec-Forderung verletzt; Spec verlangt nur Muster.

## Herkunft der Vorbedingungen

Keine Vorbedingungen aus Code; alle Aussagen stammen aus Spec, Dateien im Arbeitsordner und `gh issue view` (nur lesend). Belege: `adversary-test-output.txt`, `adversary-gegenproben.txt`.

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:edb0dc30e3f61a0efb134b5bc796fadd5cb38607f141b407b1d02ee7220e959b  CLAUDE.md
- sha256:7bcf9f3032eefaa4be85d349dc5245f8a959460039169b8eff040b7ff7529ec0  DOCS/adr/0001-inhaltsmodell-grundformen.md
- sha256:2dc955d726ee505b4f6f77d07014715e30a203cbffddb6be445b3c2271c1f298  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- sha256:8bb8d4e2a8e5fa1204870254830ad4ec10e0bc6c7fb715abc45e8d210e14d820  DOCS/arbeitsweise.md
- sha256:a444837d0147da28b7778728608ea9b4571bb937f0b539151e48baac46122a55  DOCS/artifacts/konzept-160-app-nach-umbau/index.html
- sha256:13adc7b495d061af93cfc640bbb3ed16a97d51938febb9160a4b04ae02e9ef9c  DOCS/konzept-claude-verbindung.md
- sha256:1631c52423f1f349d5f7f1eb21b87e8718d45cbb41adf52584d1362fd386340f  DOCS/specs/features/konzept-209-app-nach-umbau.md
- sha256:43de1c45a8571f65bc5dd74a09d8fddde01fc2531f9cda0569797f53e68fdde4  Meditationstimer iOS/CLAUDE.md
- sha256:42ee0ee2f2098bb2f211a2e5a5bff4a495848d2511cf4fa44a58f85bbdceb8fd  Scripts/test-konzept-209.sh

## Prüfbasis

- base: 9d3f845fe7b2569857a43e5fc750f8b46eb40f72
- blob:d1c01a030607392a5c6f2bfd1808ba1eb66c0557  CLAUDE.md
- blob:ba4799aba1185e96a5f059cefe3f13b4b4d1af30  DOCS/adr/0001-inhaltsmodell-grundformen.md
- blob:91ab06c2ad4a26b10d83c4bf2cd2d96c7c2cfca6  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- blob:46d58a625926e63130c2286c28c6993c5c5980a4  DOCS/arbeitsweise.md
- blob:f85ef59c7611e34fba9fc2a7ab0cf39769908bc9  DOCS/artifacts/konzept-160-app-nach-umbau/index.html
- blob:16589c39424b8e72ecb6986f43adce755ff747a9  DOCS/konzept-claude-verbindung.md
- blob:f05b3c7ad3e8ede6b5100f1221d279e86266d8fd  DOCS/specs/features/konzept-209-app-nach-umbau.md
- blob:7918ab253bb6a38fc864528e23f457eae199ebd9  Meditationstimer iOS/CLAUDE.md
- blob:ba85689e19ad4ac4f0a1c5541ae19ca57a5b52d6  Scripts/test-konzept-209.sh
- fp:85e1460ad91141134bdbd770b475577b858c06b48e512829c383f74c41f9dfe2  CLAUDE.md
- fp:927695580861b8e8558bce5ed79083ed793cda8f98a41cf8b447103d98fd26fe  DOCS/adr/0001-inhaltsmodell-grundformen.md
- fp:35b3149e0ce9a0a57d9a26cf50210f5e7b5c2e8edb7b92fc756fb7978cacf24c  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- fp:fa78f49457aff5388b9548f1c689f03e46421d4e79aec0fc419718b3d7063206  DOCS/arbeitsweise.md
- fp:fcbc118a354cbd029a02596edf482cac5f6fbecef80082455dbbf4749674e574  DOCS/artifacts/konzept-160-app-nach-umbau/index.html
- fp:f88c5374972f8f376cf4acf9e2e2339b19eb09bed88b28fe920d0aab4be00165  DOCS/konzept-claude-verbindung.md
- fp:caaa579669943bde6266b34d7a206653d4998b9862b5cae09c9c4ce5a505a500  DOCS/specs/features/konzept-209-app-nach-umbau.md
- fp:e8f97ba578b1a01e5f26481a3432d2cf12b12b9bc0f16e9e88588e0b45dc0bcd  Meditationstimer iOS/CLAUDE.md
- fp:98eb2c990d250b6b29470de4df84298ce63530ca35013a84428f5a0b440e773e  Scripts/test-konzept-209.sh
