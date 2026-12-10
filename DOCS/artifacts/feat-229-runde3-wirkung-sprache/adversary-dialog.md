# Adversary Dialog — feat-229-runde3-wirkung-sprache
Spec: DOCS/specs/features/feature-229-6-wirkung-sprache.md
Datum: 2026-12-10 05:34

## Checkliste
- [x] **AC-1 (Stufenname):** Given die Lieferungen `input` und `stufe-umbenannt` (einziger Unterschied: Name der mittleren Stufe), When die mittlere Stufe heute eingetragen und das Tagesblatt geöffnet wird, Then zeigt es jeweils den gelieferten Namen; Beleg: UI-Test mit beiden Lieferungen.
- [x] **AC-2 (Stufenwirkung am Rechenweg):** Given `mit-joker`, `mit-joker-mittlere-erfolg` und `mit-joker-mittlere-bricht` mit der Eintragsfolge aus Entscheidung 2, When die App die Serie berechnet, Then ist sie 8, 10 und 0; Beleg: Unit-Test über Annahme der Lieferung und echte Serienrechnung.
- [x] **AC-3 (Stufenwirkung sichtbar):** Given eine neue Gewohnheit aus `mit-joker` bzw. `mit-joker-mittlere-erfolg`, When heute die mittlere Stufe angetippt wird, Then zeigt die Zeile die Serie 0 bzw. 1; Beleg: UI-Test an der Kennung der Serie.
- [x] **AC-4 (Joker-Vorrat):** Given `mit-joker` und `mit-joker-vorrat-eins` mit 14 Erfolgstagen und zwei Gnade-Tagen, When die App die Serie berechnet, Then ist sie 16 bzw. 0; Beleg: Unit-Test.
- [x] **AC-5 (Kette der Varianten):** Given die vier neuen Varianten samt `base`, When der Dienst sie aus der Eingabe erzeugt, Then gleicht die gespeicherte Lieferung der `delivery` der Datei und unterscheidet sich von ihrer Basis in genau einer Angabe; Beleg: Diensttest.
- [x] **AC-6 (Prüftabelle vollständig):** Given `felder.json` und alle Paare, When `Tests/release/test-wirkungstabelle.sh` läuft, Then hat jede Angabe aller drei Bereiche und der Erinnerung eine Zeile, jeder genannte Test existiert, und offen sind nur Angaben aus AC-47 mit „Runde 7“; Beleg: Skriptausgabe mit Zahl der geprüften Angaben größer als 67.
- [x] **AC-7 (Prüftabelle schlägt an):** Given eine Wegwerf-Kopie, in der eine Zeile fehlt, ein Testname erfunden ist, ein Feld nur in `felder.json` steht oder eine nicht in AC-47 genannte Angabe offen ist, When das Skript läuft, Then endet es jeweils mit Fehler und nennt die Angabe; Beleg: vier Gegenproben im Skript selbst.
- [x] **AC-8 (Feldliste):** Given die Varianten aller Paare, When der Vertragstest „Feldnamen“ läuft, Then steht jeder ihrer Schlüssel in `felder.json`; Beleg: Diensttest, rot vor der Ergänzung der vier Felder.
- [x] **AC-9 (Vertragstest):** Given alle Beispieldateien, When `server/test/vertrag.test.ts` läuft, Then ist jede als lieferbar ausgewiesen, ein erfundenes Feld wird abgelehnt, und kein Test der Datei ist übersprungen; Beleg: Diensttest-Ausgabe mit 0 übersprungenen Tests für diese Datei.
- [x] **AC-10 (Sprache der fünf Dateien):** Given die fünf in AC-17 genannten Dateien, When das Sprachprüfskript läuft, Then findet es weder erzwungene Sprache noch Textsuche; Beleg: Skript rot vor, grün nach der Umstellung, und `ReminderListUITests` sowie `ReminderLieferungUITests` grün auf Deutsch und Englisch.
- [x] **AC-11 (Anlege-Knopf und Zielwahl bleiben weg):** Given die zwei sprachfreien Negativprüfungen in `ReminderListUITests`, When in einer Wegwerf-Kopie ein Anlege-Knopf bzw. eine Zielwahl eingebaut wird, Then werden sie rot; am echten Stand sind sie grün; Beleg: Protokoll beider Läufe.
- [x] **AC-12 (Ausnahmen namentlich):** Given die drei Dateien aus Entscheidung 7, When das Sprachprüfskript läuft, Then nennt es sie als Ausnahme mit „Runde 3b“, und das Issue führt Runde 3b; Beleg: Skriptausgabe und Rundenplan.
- [x] **AC-13 (F010 und F014 behoben):** Given ein fabrikneuer Simulator, When `testDayDetailShowsQuestionAboveAnswerOnQuestionDay` und `testDayDetailImpulseDayUnchanged` laufen, Then sind beide grün ohne Wiederholung, mit unveränderten Wartezeiten; Beleg: Protokoll vor (rot, liegt vor) und nach der Änderung mit `Executed 2 tests`.
- [x] **AC-14 (kein verdeckter Fehler):** Given kein Health-Blatt erscheint, When das Ziel nach dem Tipp ausbleibt, Then tippt der Helfer nicht erneut und der Test scheitert; Beleg: Quelltextprüfung durch die Gegenprüfung und grüne Regression von `ChallengeHeuteKarteUITests` und `KetteKarteUITests` auf dem gemeinsamen Simulator.
- [x] **AC-18 (F013 behoben):** Given der Kalender rollt nach dem Öffnen noch, When `openCalendarToday` die Tageszelle von heute antippt, Then geschieht das erst nach dem Stillstand der Zelle, und die Wartezeit bleibt bei höchstens 15 Sekunden; kommt die Zelle nicht zur Ruhe, scheitert der Test mit eigener Meldung; Beleg: Quelltextprüfung durch die Gegenprüfung und die zwei Tests aus AC-13 je dreimal hintereinander grün ohne Wiederholung.
- [x] **AC-15 (Grund bei falscher Antwort):** Given eine Gewohnheit mit Antwort, When `item_update` mit `answer` als Zahl, `null` oder Text kommt, Then nennt die Ablehnung den Formfehler an `answer` und nicht „Antwortart lässt sich nicht ändern“, und nichts wird gespeichert; Beleg: Diensttest mit drei Fällen, zuerst rot.
- [x] **AC-16 (Löschen plant neu):** Given eine gelieferte Karte mit Erinnerung und geplanter Mitteilung, When die Karte in der App gelöscht wird, Then ist für sie keine Mitteilung mehr geplant; Beleg: UI-Test über die Diagnose der Erinnerungsliste, Gegenprobe ohne Neuplanung in einer Wegwerf-Kopie rot.
- [x] **AC-17 (Verbleib und Protokolle):** Given die Altbefunde aus AC-35 des Issues, When die Runde endet, Then steht jeder mit Beleg oder Verbleib im Issue, und `green-ui-KetteZielStufe-noalc.txt` sowie die drei `green-ui-Editor-*`-Protokolle sind am Endstand neu erzeugt, je mit `Executed N tests`, N größer gleich 1; Beleg: Dateien und Issue-Kommentar. (Issue-Kommentar 7581218992)

## Dialog

Prüfer: `implementation-validator` (Agent a2d66816129cf81c5). Implementierer: Orchestrator mit Developer-Agent.

### Runde 1
**Adversary:** Alle 18 Punkte geprüft, Skripte und Dienst-Suite (1307/1307) selbst gefahren, Prüftabelle mutiert, `item_update` mit zehn Fehlformen von `answer` beschossen: nichts rutscht durch, nichts wird gespeichert. AC-2 und AC-4 von Hand nachgerechnet. AC-10 offen. Urteil der Runde: AMBIGUOUS.

- F001 (MEDIUM): `tapWhenStill` konnte seine Frist endlos verlängern.
- F002 (MEDIUM): Die Prüftabelle nannte zwölf Angaben „belegt“, deren Test sie nur zusammen mit anderen ändert.
- F003 (MEDIUM): kein deutscher Komplettlauf von `ReminderLieferungUITests`.
- F004 (LOW): Joker-Regel im Vertrag ungenau.
- F005 (LOW): zwei Schwächen der Simulator-Skripte (Wartezeit, Gerätename).
- F006 (LOW): Fehlmeldung, wenn das Health-Blatt stehen bleibt.
- F007 (LOW): Spec-Kopf noch „draft“.

**Implementierer:** F001/F006: Frist höchstens zweimal verlängert und nur, wenn das Blatt weg ist; eigener Abbruch bei stehendem Blatt. F002: zwölf Angaben auf „offen, Runde 7“, AC-47 im Issue ergänzt, jetzt 36 offen. F003: Lauf nachgeholt. F004, F005, F007 berichtigt. Danach alle Klassen, die die Helfer nutzen und in dieser Runde betroffen sind, neu gefahren (08:00 bis 10:14, ohne Wiederholung).

### Runde 2
**Adversary:** F001 bis F007 am Quelltext und an den Protokollen behoben. Antrag: Lauf von `KetteStufenWirkungUITests` am Endstand fehle; Urteil zunächst AMBIGUOUS.

**Implementierer:** Verweis auf `gruen/ui-deutsch.txt` Zeilen 15 bis 21 und das Originalprotokoll (Start 08:00:58, letzte Helferänderung 07:43:50).

**Adversary:** Nachgesehen, Antrag zurückgezogen (Zuordnungsfehler). AC-1 bis AC-16 und AC-18 bestanden. Bedingung: Issue-Kommentar zu AC-17, Zeile „3b“ im Rundenplan (steht, Kommentar 7569172343) und ein grüner Unit-Lauf im QA-Gate folgen noch; fehlt eines davon, gilt AC-17 bzw. AC-12 als nicht belegt.

Restrisiko (LOW, hingenommen): Die Prüftabelle prüft, dass ein genannter Test existiert, nicht, dass er einschlägig ist (so in AC-6 festgelegt).

**Implementierer (nach dem Urteil):** Bedingungen erfüllt: Issue-Kommentar 7581218992 mit Verbleib je Altbefund, Zeile „3b“ im Rundenplan-Kommentar 7569172343, Unit-Suite am Endstand 1197 Tests, 0 Fehler (10:18). Die Issue-Teile hat der Orchestrator eingetragen, nicht der Prüfer.

## Codestellen

Code reference: Meditationstimer iOS/SettingsSheet.swift:200
Code reference: server/src/write-tools.ts:242
Code reference: LeanHealthTimerUITests/KetteUITestCase.swift:299
Code reference: Tests/release/test-wirkungstabelle.sh:96

## Herkunft der Vorbedingungen

Kein Sprachprofil eingerichtet (`precondition_origins.default_lang`). App-Code: nur eine Kennung in `SettingsSheet.swift`, ohne Vorbedingung. Dienst: `answerTypeChange` schreibt nichts; die Vorbedingung „`answer` vorhanden, aber kein Objekt“ entsteht aus der Eingabe des Werkzeugs und ist mit drei Fällen in `server/test/antwortart-wechsel.test.ts` belegt.

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:5b2339ed093c6fbc8b5487a9afcf5d0a644a2b2cd5c895200fea5d42cf685919  LeanHealthTimerUITests/KetteUITestCase.swift
- sha256:7ba4c3a2cd586ebed5860828a2def67d5c41bc48ee89dc11770a4caafff3151b  Meditationstimer iOS/SettingsSheet.swift
- sha256:a77fbc8d24ed48cddcc44d90df4c032e85c049a40f68a1b2d72e06c6ee2d005d  Tests/release/test-wirkungstabelle.sh
- sha256:21631a329a774b6299af3ee3a62c3bf08fd85db56e08318690c51734ff65c11c  server/src/write-tools.ts

## Prüfbasis

- base: e5b9b26ddc92a37d7347249395d215c58e6c1cce
- blob:c2d51196e023c5a8a3de0d49f5e5e0f3c1acd87f  LeanHealthTimerUITests/KetteUITestCase.swift
- blob:f19fb569e6168c6a003b9dc3b2cea98ab4fb8725  Meditationstimer iOS/SettingsSheet.swift
- blob:1b021e1b978d4ff84cd1b907c431d8faafc74330  Tests/release/test-wirkungstabelle.sh
- blob:4e23cf96bbca30fe4bf37bbb66676b1870e33365  server/src/write-tools.ts
- fp:c0b386bef504d86e7887aa2ddc89ea73c4fa2f3b62d8227f93c0c27751b7f180  LeanHealthTimerUITests/KetteUITestCase.swift
- fp:a8d368a50564b3eb735a4dd0b5cdec32e6bd95e556358ffce26b63960fc1b391  Meditationstimer iOS/SettingsSheet.swift
- fp:255aea647c221170482fffd2c135b75923a335a21033673ab041d6a72aba7c9b  Tests/release/test-wirkungstabelle.sh
- fp:ec255e777b08f4b613e935a08dc9ca4004529c2383d8c4623ab68b414d5bf194  server/src/write-tools.ts

## Geprüfte Dateien

- sha256:5b2339ed093c6fbc8b5487a9afcf5d0a644a2b2cd5c895200fea5d42cf685919  LeanHealthTimerUITests/KetteUITestCase.swift
- sha256:7ba4c3a2cd586ebed5860828a2def67d5c41bc48ee89dc11770a4caafff3151b  Meditationstimer iOS/SettingsSheet.swift
- sha256:a77fbc8d24ed48cddcc44d90df4c032e85c049a40f68a1b2d72e06c6ee2d005d  Tests/release/test-wirkungstabelle.sh
- sha256:21631a329a774b6299af3ee3a62c3bf08fd85db56e08318690c51734ff65c11c  server/src/write-tools.ts

## Prüfbasis

- base: e5b9b26ddc92a37d7347249395d215c58e6c1cce
- blob:c2d51196e023c5a8a3de0d49f5e5e0f3c1acd87f  LeanHealthTimerUITests/KetteUITestCase.swift
- blob:f19fb569e6168c6a003b9dc3b2cea98ab4fb8725  Meditationstimer iOS/SettingsSheet.swift
- blob:1b021e1b978d4ff84cd1b907c431d8faafc74330  Tests/release/test-wirkungstabelle.sh
- blob:4e23cf96bbca30fe4bf37bbb66676b1870e33365  server/src/write-tools.ts
- fp:c0b386bef504d86e7887aa2ddc89ea73c4fa2f3b62d8227f93c0c27751b7f180  LeanHealthTimerUITests/KetteUITestCase.swift
- fp:a8d368a50564b3eb735a4dd0b5cdec32e6bd95e556358ffce26b63960fc1b391  Meditationstimer iOS/SettingsSheet.swift
- fp:255aea647c221170482fffd2c135b75923a335a21033673ab041d6a72aba7c9b  Tests/release/test-wirkungstabelle.sh
- fp:ec255e777b08f4b613e935a08dc9ca4004529c2383d8c4623ab68b414d5bf194  server/src/write-tools.ts
