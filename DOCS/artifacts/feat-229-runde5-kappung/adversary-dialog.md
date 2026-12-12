# Adversary Dialog — feat-229-runde5-kappung
Spec: DOCS/specs/features/feature-229-7-kappung-poster.md
Datum: 2026-12-12 03:40

## Checkliste
- [x] **AC-1 (Issue AC-37, Spec #243):** Given Spec #243, When Z. 129 und 144 gelesen werden, Then steht dort „höchstens 60 (Sicherheitsabstand zur Grenze 64)“, und „4 Reserve“ sowie „höchstens 64 mit Reserve“ gelten nirgends mehr als Aussage zur Kappung; Beleg: grep-Prüfung in `Tests/release/test-229-5-poster.sh` (Abschnitt Doku), rot vor der Änderung.
- [x] **AC-2 (Issue AC-51, groß):** Given ein Wegwerf-Geräteordner, dessen Poster-Ordner über der Grenze liegt, When `poster-speicher.sh` läuft, Then folgen `simctl shutdown` und `simctl erase` für genau dieses Gerät und genau eine Protokollzeile mit Größe und „erase“; Beleg: `Tests/release/test-229-5-poster.sh`, Fall „groß“ mit Attrappe `xcrun` im PATH.
- [x] **AC-3 (Issue AC-51, klein):** Given ein Poster-Ordner unter der Grenze, When die Funktion läuft, Then gibt es weder `shutdown` noch `erase` und genau eine Zeile „unter Grenze“; Beleg: Prüfskript, Fall „klein“.
- [x] **AC-4 (Issue AC-51, fehlend):** Given ein Gerät ohne Poster-Ordner, When die Funktion läuft, Then gibt es keine Löschung, keinen Abbruch und genau eine Zeile „Ordner fehlt“; Beleg: Prüfskript, Fall „fehlend“.
- [x] **AC-5 (Issue AC-51, Name überschreibbar):** Given `SIMULATOR_NAME=feat229-runde5` und `POSTER_GRENZE_KB` kleiner als die Ordnergröße, When `run-uitests.sh` bzw. `kettenprobe.sh` die Prüfung aufruft, Then wird das Gerät dieses Namens aufgelöst und geprüft, nie das mit der Vorgabe „iPhone 17 Pro“; Beleg: Prüfskript, Fall „überschriebener Name“ (Attrappe liefert beide Geräte, nur das benannte darf erase sehen).
- [x] **AC-6 (Issue AC-51, Einbau und Schutz):** Given `run-uitests.sh` und `kettenprobe.sh`, When ihr Quelltext geprüft wird, Then ruft `run-uitests.sh` die Prüfung vor dem Booten auf, `kettenprobe.sh` einmal vor der ersten Klasse, und `erase` steht nur hinter einer erfolgreichen Auflösung per Name (ohne UDID kein `erase`, Abbruch mit Meldung); Beleg: Quelltextprüfung und Fall „Gerät nicht gefunden“ im Prüfskript.
- [x] **AC-7 (Issue AC-51, Ursache und Doku):** Given Spec und `CLAUDE.md`, When der Abschnitt Simulator/Skripte gelesen wird, Then steht dort die Ursache in einem Satz (siehe Purpose), außerdem `SIMULATOR_NAME`, `POSTER_GRENZE_KB` und die Poster-Prüfung; Beleg: grep im Prüfskript auf beide Dateien.
- [x] **AC-8 (Issue AC-38, Fake-Center):** Given die Schnittstelle `ReminderNotificationCenter` und ein Fake-Center, das jeden echten `add`-Aufruf zählt, When sechs Claude-Erinnerungen plus eigene tägliche, alle erledigt, geplant werden, Then sind es höchstens 60 `add`-Aufrufe und der Endbestand des Fakes liegt bei höchstens 60; Beleg: `LeanHealthTimerTests/ReminderCenterTests.swift` (neu), zählt am Center statt an `lastScheduledRequests`.
- [x] **AC-9 (Issue AC-38, Standard bleibt echt):** Given die Engine ohne eingespeistes Center, When sie angelegt wird, Then nutzt sie `UNUserNotificationCenter.current()`; `UNUserNotificationCenter` erfüllt die Schnittstelle ohne Umweg; Beleg: Übersetzung der App und Test mit Standard-`init` in `ReminderCenterTests`.
- [x] **AC-10 (Issue AC-39, Zeitrennen):** Given ein Fake-Center, das die Rückmeldung „anstehende Kennungen“ des ersten Laufs zurückhält, When ein zweiter Lauf mit anderer Planung dazwischen kommt und die Rückmeldung danach freigegeben wird, Then stehen nie mehr als 60 an, und der Endbestand entspricht genau dem neuesten Plan; Beleg: Test in `ReminderCenterTests`, mit Höchststand am Fake.
- [x] **AC-11 (Issue AC-39, Folgelauf und Fehler):** Given ein laufendes Anwenden und drei weitere Anstöße, When sie eintreffen, Then wird genau ein Folgelauf mit dem dann neuesten Plan gemerkt, und ein `add`-Fehler beendet den Lauf trotzdem (der nächste Lauf startet); Beleg: zwei Tests in `ReminderCenterTests`.
- [x] **AC-12 (Issue AC-39, Gegenprobe):** Given eine Wegwerf-Kopie von `SmartReminderEngine.swift` ohne Serialisierung (jeder Anstoß wendet sofort an), When der Test aus AC-10 läuft, Then ist er rot; am echten Stand grün; Beleg: Protokoll beider Läufe im Issue-Kommentar.
- [x] **AC-13 (Issue AC-36, Test):** Given eine Einmal-Anfrage der Woche 1 und eine ferne wiederholende Anfrage mit späterer Auslösung, When gekappt wird, Then bleibt die Einmal-Anfrage vor der fernen wiederholenden; bei Gleichstand der Auslösung steht die wiederholende vor der einmaligen; Beleg: neuer Test in `LeanHealthTimerTests/ReminderCapTests.swift`.
- [x] **AC-14 (Issue AC-36, Vermerk):** Given Spec #246 (Z. 26 Anmerkung, Z. 93) und `lieferformat.md` (~Z. 206), When sie gelesen werden, Then steht dort die Abweichung vom Wortlaut „wiederholende vor Leiter-Stufen“ mit Begründung und der Hinweis auf die Alternative; Beleg: grep-Prüfung im Prüfskript (Abschnitt Doku).
- [x] **AC-15 (Grenzen und Regression, Issue AC-36 bis AC-39):** Given der Endstand, When die Unit-Suite, `ReminderCapTests`, `ReminderLeiterTests`, `Tests/release/test-229-4-wacklig.sh` und `ReminderListUITests` auf `feat229-runde5` laufen, Then sind alle grün mit `Executed N tests` (N größer gleich 1); App-Code ist nur `SmartReminderEngine.swift` mit 70 bis 90 Zeilen (höchstens 250), keine neue Berechtigung, kein AppStorage-Schlüssel, kein sichtbarer Text; Beleg: Protokolle und `git diff --stat`.

## Dialog

### Runde 1
**Adversary:** Prüfung nur aus Spec, Diff (gegen 5839d47) und Tests (bfd3604). Selbst ausgeführt: `test-229-5-poster.sh` 58/58, `test-229-4-wacklig.sh` 57/57, `test-vertrag.sh` 8 grün. Protokolle: green-targeted 26 Tests/0 Fehler, green-unit-suite 1347 Tests/1 übersprungen/0 Fehler. Brechversuche Serialisierung: `enqueueApply` springt auf main, `latestPlan`/`applyRunning`/`applyFollowUp` nur dort; genau ein Folgelauf; leerer Plan beendet sofort; `group.leave()` auch bei add-Fehler; kein `sync`, kein Deadlock.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:459
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:470
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:493
Code reference: Scripts/lib/poster-speicher.sh:28
Code reference: Scripts/run-uitests.sh:64
Code reference: Scripts/kettenprobe.sh:274
Befunde:
- F001 MEDIUM edge_case: `Scripts/lib/poster-speicher.sh:28` `[ "$kb" -le "$grenze" ]` liefert bei nicht numerischem `POSTER_GRENZE_KB` Exit 2 und fällt in den Löschzweig (Probe mit Attrappe: `POSTER_GRENZE_KB=abc`, 0-KB-Ordner → `simctl erase U1`). Fail-open bei destruktivem Schritt; Abhilfe: Zahlen prüfen, sonst ohne erase abbrechen.
- F002 LOW: Anstoß aus Hintergrundthread könnte `latestPlan` in vertauschter Reihenfolge schreiben (theoretisch, Aufrufer laufen auf main); Hinweis, kein Blocker.
Offen: AC-12 (Gegenprobe rot/grün), AC-15 UI-Lauf `ReminderListUITests`.
Verdict Runde 1: BROKEN (F001, AC-12/AC-15 offen).
**Implementierer:** F001 behoben: `case "$grenze$kb" in *[!0-9]*)` vor dem Vergleich, eine Zeile „ungültige Grenze/Größe … keine Löschung“, Rückgabe 3; Attrappenprobe `f001-probe.txt` („abc“, „1e3“, „-5“, „10 KB“: je 0 xcrun-Aufrufe). Nebenbei `${SIMULATOR_NAME}` in `kettenprobe.sh` Z. 272 (UTF-8-Anführungszeichen). Prüfskript erneut 58/58.
AC-12: Wegwerf-Kopie ohne Serialisierung rot (`Executed 1 test, with 2 failures`, Höchststand 120), echter Stand grün (`ac12-gegenprobe-rot.txt`, `ac12-gegenprobe-gruen.txt`).
AC-15: `ReminderListUITests` auf `feat229-runde5` grün, `Executed 5 tests, with 0 failures`, Poster-Zeile „Poster-Speicher 0711EA04-…: 185832 KB, unter Grenze (1048576 KB)“ (`ac15-reminderlist-ui.txt`).
F002: Aufrufer überwiegend SwiftUI/`MainActor.run`; `enqueueApply` springt bei `!Thread.isMainThread` auf main, Planung wie vor der Änderung im Aufruferthread.

### Runde 2
**Adversary:** Nachweise geprüft: AC-12 rot (Höchststand 120, `Executed 1 test, with 2 failures`) und grün; AC-15 `Executed 5 tests, with 0 failures`, Poster-Zeile vorhanden; `green-poster.txt` 58/58; `f001-probe.txt` belegt. F002 nachvollziehbar, LOW. Brechversuche am F001-Fix: Leerzeichen → Rückgabe 3; `0008`, `0` → „unter Grenze“; `99999999999999999999` (über int64) → „integer expression expected“, dann `simctl erase` (fail-open).
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:459
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:470
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:493
Code reference: Scripts/lib/poster-speicher.sh:34
Code reference: Scripts/kettenprobe.sh:274
Code reference: Scripts/run-uitests.sh:64
Befund F003 MEDIUM edge_case: `Scripts/lib/poster-speicher.sh:34` Vergleich scheitert bei Überlauf und fällt in den Löschzweig. Alle AC-1 bis AC-15 PROVEN bis auf diesen Randwert.
Verdict Runde 2: BROKEN (F003).
**Implementierer:** F003 behoben (fail-closed): überlange Ziffernfolgen (> 15) ungültig; Löschzweig nur, wenn `[ "$kb" -gt "$grenze" ]` ausdrücklich Exit 0 liefert, Exit 1 = „unter Grenze“, alles andere = „keine Löschung“, Rückgabe 3. Attrappenprobe `f001-probe.txt` 9/9 (Überlauf, Leerzeichen, abc, 1e3, -5, „10 KB“ ohne xcrun; 0008/0 unter Grenze; Grenze 1 bei 300 KB → shutdown + erase). `test-229-5-poster.sh` 58/58, `test-kettenprobe-auswertung.sh` 61/61.
Code reference: Scripts/lib/poster-speicher.sh:28
Stand: zweites BROKEN; PO-Entscheidung 2026-12-12: override (eine letzte Nachprüfung nur des F003-Fixes).

### Runde 3
**Adversary:** Nur F003 nachgeprüft (Attrappe `xcrun`, Geräte U1 0 KB, U2 ~2932 KB). 20 Ziffern, 16 Ziffern, „ 5“, „5 “ → Rückgabe 3, 0 xcrun-Aufrufe; 15 Ziffern, leer (Vorgabe), `1048576` → „unter Grenze“; `000000000000001`, `0`, `2` bei U2 → echtes shutdown + erase, bei U1 „unter Grenze“. Kein Weg in den Löschzweig ohne echtes `kb > grenze`. `test-229-5-poster.sh` selbst 58/58.
Code reference: Scripts/lib/poster-speicher.sh:30
Code reference: Scripts/lib/poster-speicher.sh:34
Code reference: Scripts/lib/poster-speicher.sh:41
Code reference: Scripts/lib/poster-speicher.sh:45
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:459
Checkliste: AC-1 bis AC-15 PROVEN (AC-12 rot 120/grün, AC-15 UI 5 grün, Unit 1347 grün, App-Code +77). F001, F003 behoben; F002 LOW, Hinweis.
**Implementierer:** Keine weiteren Änderungen.

### Nachtrag nach Runde 3 (Abschlusslauf, 2026-12-12 ~08:00 MEZ)
**Befund F004 (qa_gate, gemeinsames Gerät):** volle Unit-Suite 2/2 rot, nur `SessionDurationTests.test_sessionEndIsFixedAtStart_notShiftedByElapsedTime` (Timeout von `main.asyncAfter`); auf `feat229-runde5` 10/10 grün (`sessionduration-wiederholung.txt`). Teilläufe SessionDiary+SessionDuration jetzt/Basis 5839d47 auf beiden Geräten grün (`f004-*.txt`), Hypothese „Center-Aufrufe auf main“ nicht belegt.
**Befund F005 MEDIUM (aus `f004-jetzt-gemeinsam.txt`):** auf dem gemeinsamen Gerät kam die Rückmeldung von `pendingIdentifiers` nie (0 Läufe fertig) → `applyRunning` bliebe dauerhaft true, bis zum Neustart nie wieder Erinnerungen angemeldet.
**Implementierer:** F005 behoben: Wachhund `applyTimeout` (Vorgabe 10 s, init-Parameter), Laufnummer `applyGeneration`, `activeGeneration` hinter `NSLock`; späte Rückmeldungen werden verworfen; Center-Aufrufe (`removePending`, `add`) wieder im Rückmelde-Thread wie vor der Änderung, Zustand nur auf main. Neuer Test `test_hangingPendingQuery_runEndsAfterTimeout_nextTriggerAppliesNewest_lateAnswerIgnored`: rot gegen Stand ohne Wirkung (`f005-rot.txt`, 3 failures), grün (`f005-gruen.txt`); gezielt 27 Tests grün. App-Diff +97/−15.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:470
Stand: Nachprüfung des F005-Fixes durch den Adversary und erneuter Abschlusslauf stehen aus.

### Runde 4 (Nachprüfung F005-Fix, statisch, 2026-12-12)
**Adversary:** Belege `f005-rot.txt` (`Executed 1 test, with 3 failures`) und `f005-gruen.txt` (`Executed 1 test, with 0 failures`) geprüft. Kern hält: späte Rückmeldung scheitert an `activeGeneration == generation` unter dem Lock; nachgeholter Folgelauf nimmt `latestPlan`; Wachhund eines beendeten Laufs wirkungslos.
Befund F006 MEDIUM: `write` hält `activeLock` während `removePending` und aller `add`; `finishApply`/`applyPlan` nehmen denselben Lock auf main → stockt das Center synchron, blockiert main.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:496
Befund F007 MEDIUM: Wachhund deckt auch die `add`-Rückmeldungen ab; ein langsamer, gesunder Lauf wird beendet, obwohl seine `add` abgesetzt sind → Folgelauf rechnet `stale` aus sich änderndem Bestand, Budget 60 kann überschritten werden (Zeitrennen AC-37/38, seltener).
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:499
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:485
Befund F008 LOW: Lauf per Wachhund beendet ohne vorgemerkten Folgelauf → Plan wird nicht erneut versucht, bis zum nächsten Auslöser.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:513
Befund F009 LOW: Test deckt nur die hängende Bestandsabfrage ab, nicht langsames `add`, nicht Wachhund ohne Folgelauf.
Code reference: LeanHealthTimerTests/ReminderCenterTests.swift:304
Verdict Runde 4: BROKEN (F006, F007).
**Implementierer:** PO-Entscheidung 2026-12-12 09:30 MEZ: override. F006: `activeLock` nur für Laufnummer und Merker `activeWriting`, Center-Aufrufe ohne Lock. F007: `applyWatchdog` beendet nur Läufe mit ausstehender Bestandsabfrage; Schreibphase hat eigene Grenze 6× `applyTimeout` (Restfall defektes Center im Kommentar). F008: genau ein Wiederholversuch desselben Plans nach Wachhund ohne Folgelauf (`applyIsRetry`). F009: `ThreadedFakeReminderCenter` + vier Tests (langsame add, blockierendes add, Wiederholversuch zweifach). Rot `f006-rot.txt` (`Executed 10 tests, with 8 failures`: Überschneidung 1, Höchststand 120, main 4,2 s blockiert, kein Wiederholversuch), grün `f006-gruen.txt` (`Executed 10 tests, with 0 failures`), gezielt `f006-gezielt.txt` (`Executed 36 tests, with 0 failures`). App-Diff Engine +130/−15.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:496
Stand: drittes BROKEN, PO-override, Nachprüfung F006–F009 folgt.

### Runde 5 (Nachprüfung F006–F009, statisch, 2026-12-12)
**Adversary:** F006 behoben: Lock nur für Prüfen/Setzen von `activeWriting`, Center-Aufrufe ohne Lock. F007 behoben: Wachhund bricht schreibenden Lauf nicht ab, Entscheidung atomar unter dem Lock; nie zwei Schreiber im Normalfall, Budget ≤ 60. F008 behoben: genau ein Wiederholversuch, keine Endlosschleife, Auslöser während des Laufs wird nachgeholt. F009 behoben: vier Tests, rot `Executed 10 tests, with 8 failures`, grün `Executed 10 tests, with 0 failures`. Restfall (dauerhaft hängendes add, Überlappung nach 6× `applyTimeout`) nur bei defektem Center, vertretbar.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:495
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:512
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:543
Befund F010 LOW: neue Tests mit `applyTimeout` 0,3 s und Fristen 2 s könnten auf stark belastetem Rechner wackeln; kein Blocker.
Code reference: LeanHealthTimerTests/ReminderCenterTests.swift:425
Verdict Runde 5: VERIFIED.
**Implementierer:** Keine weiteren Änderungen; F010 als Hinweis vermerkt (Abschlusslauf zeigt, ob die Fristen tragen).
Abschlusslauf danach (qa_gate --run, gemeinsames Gerät, PO-frei): `Executed 1352 tests, with 1 test skipped and 0 failures` — F010 trat nicht auf.

### Runde 6 (Einarbeitung Hauptstand #262, Merge a5aa756, 2026-12-12)
**Implementierer:** Konflikt in `Scripts/kettenprobe.sh`: main brachte `simulator_speicher` (2 GB), diese Runde `poster_speicher_pruefen` (1 GB); beide behalten, main-Prüfung zuerst. Danach `test-229-5-poster.sh` 58/58, `test-kettenprobe-auswertung.sh` 103/103, `test-229-4-wacklig.sh` 57/57, `bash -n` ok.
Code reference: Scripts/kettenprobe.sh:362
**Adversary:** Nichts aus main und nichts aus der Runde verloren; doppeltes `erase` ausgeschlossen (nach Leeren meldet die Poster-Prüfung „Ordner fehlt“/„unter Grenze“), beide fail-closed, `poster_geprueft` erst nach Erfolg. Doppelung zweier Grenzen nur Schönheitsfehler (später zusammenlegen). Kein Befund.
Code reference: Scripts/kettenprobe.sh:32
Code reference: Scripts/kettenprobe.sh:363
Verdict Runde 6: VERIFIED.

## Herkunft der Vorbedingungen

Kein Sprachprofil konfiguriert (`precondition_origins.default_lang`); keine verdächtigen Zeilen.

## Verdict

**VERIFIED**

Runde 1 BROKEN (F001, AC-12/AC-15 offen), Runde 2 BROKEN (F003), Runde 3 nach PO-override VERIFIED; Nachtrag F005 aus dem Abschlusslauf, Runde 4 BROKEN (F006, F007), nach PO-override Runde 5 VERIFIED (F010 LOW). Tests: gezielt 36 grün (`f006-gezielt.txt`), vorher Unit 1347 bestanden/0 fehlgeschlagen/1 übersprungen, ReminderListUITests 5 grün auf `feat229-runde5`, Poster-Prüfskript 58/58, wacklig 57/57, Vertrag 8 grün.

## Geprüfte Dateien

- sha256:06797fb3061ed34998f0bd0020922702af3509872d346bd7762dacbedbe243df  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:167283f47eed663e9aedcd0b9877b0c7b4cb5c57dac56d137702333050d95fdd  Scripts/kettenprobe.sh
- sha256:4e55ecbe7931810a4345526ec7387dcff7b1a2b3c13e9ab7ddc4d42b069f5efe  Scripts/lib/poster-speicher.sh
- sha256:9c7f8e251e201dda1da7fef8fcbb34e205d83cc77242d3e14149cbda30683839  Scripts/run-uitests.sh

## Prüfbasis

- base: 5839d47267be3f5dfca67e95067a66bb9957c297
- blob:d46ec04ee085ce2002c3f01fdbd702ce9edf8100  Meditationstimer iOS/SmartReminderEngine.swift
- blob:2c53d1c26eddac168b78195390b8dc78cd646f83  Scripts/kettenprobe.sh
- blob:f202c5391e7920e849295de24dd21cdc52a4d3a2  Scripts/lib/poster-speicher.sh
- blob:001729cb944c1d5f72eaf14c4934531639eff62e  Scripts/run-uitests.sh
- fp:5bbe6600d46735304c0104bf45d5a07e2f8bb317f43126ad7aa088a3ea99f102  Meditationstimer iOS/SmartReminderEngine.swift
- fp:c9324ec930fa9917052bdd0979eb8629ba09f803ce341adc3e0fef8bf397444c  Scripts/kettenprobe.sh
- fp:03e1f5fd912c44d4829df8406b0c10c833ffce8863d2a78ee2793581bfe327be  Scripts/lib/poster-speicher.sh
- fp:e8acc720e9a10e8b6079959107b4972292ec2b8508a593d08b5ad93d8451bdc4  Scripts/run-uitests.sh

## Geprüfte Dateien

- sha256:1ea9d823afca61d2a4af23d11303c1758b30244d339cebe015b4e4cddf4b01b6  LeanHealthTimerTests/ReminderCenterTests.swift
- sha256:8104d42990b29340ac8eb60ef6dfef3c1668d668ebc4f04a1a974de7ed639dca  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:167283f47eed663e9aedcd0b9877b0c7b4cb5c57dac56d137702333050d95fdd  Scripts/kettenprobe.sh
- sha256:4e55ecbe7931810a4345526ec7387dcff7b1a2b3c13e9ab7ddc4d42b069f5efe  Scripts/lib/poster-speicher.sh
- sha256:9c7f8e251e201dda1da7fef8fcbb34e205d83cc77242d3e14149cbda30683839  Scripts/run-uitests.sh

## Prüfbasis

- base: 5839d47267be3f5dfca67e95067a66bb9957c297
- blob:3b1ade6cad6aca7d2e8da7629a91815759cf3d67  LeanHealthTimerTests/ReminderCenterTests.swift
- blob:f9b746ff50567e42755c05db2c7d95262fd398cf  Meditationstimer iOS/SmartReminderEngine.swift
- blob:2c53d1c26eddac168b78195390b8dc78cd646f83  Scripts/kettenprobe.sh
- blob:f202c5391e7920e849295de24dd21cdc52a4d3a2  Scripts/lib/poster-speicher.sh
- blob:001729cb944c1d5f72eaf14c4934531639eff62e  Scripts/run-uitests.sh
- fp:b64b7961a2d7ca95da5f5af26fab671dab836faa0bd69b2ae935eb09b81bfb30  LeanHealthTimerTests/ReminderCenterTests.swift
- fp:a56e01e3b5f7b2d3f61631b09f7107fc0f09fae67a2fccd27135d89dba353cf7  Meditationstimer iOS/SmartReminderEngine.swift
- fp:c9324ec930fa9917052bdd0979eb8629ba09f803ce341adc3e0fef8bf397444c  Scripts/kettenprobe.sh
- fp:03e1f5fd912c44d4829df8406b0c10c833ffce8863d2a78ee2793581bfe327be  Scripts/lib/poster-speicher.sh
- fp:e8acc720e9a10e8b6079959107b4972292ec2b8508a593d08b5ad93d8451bdc4  Scripts/run-uitests.sh

## Geprüfte Dateien

- sha256:1ea9d823afca61d2a4af23d11303c1758b30244d339cebe015b4e4cddf4b01b6  LeanHealthTimerTests/ReminderCenterTests.swift
- sha256:8104d42990b29340ac8eb60ef6dfef3c1668d668ebc4f04a1a974de7ed639dca  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:a0a0bdd1baea95aa59864f7a2018460c37eabcd2de4bd3d5088b8f6a9c2e2e79  Scripts/kettenprobe.sh
- sha256:4e55ecbe7931810a4345526ec7387dcff7b1a2b3c13e9ab7ddc4d42b069f5efe  Scripts/lib/poster-speicher.sh
- sha256:9c7f8e251e201dda1da7fef8fcbb34e205d83cc77242d3e14149cbda30683839  Scripts/run-uitests.sh

## Prüfbasis

- base: 5c4df8f02a47f038e8201586d95addb5d1bd370f
- blob:3b1ade6cad6aca7d2e8da7629a91815759cf3d67  LeanHealthTimerTests/ReminderCenterTests.swift
- blob:f9b746ff50567e42755c05db2c7d95262fd398cf  Meditationstimer iOS/SmartReminderEngine.swift
- blob:c6c5fef2140c0ccc041880d7f1eac843d802338a  Scripts/kettenprobe.sh
- blob:f202c5391e7920e849295de24dd21cdc52a4d3a2  Scripts/lib/poster-speicher.sh
- blob:001729cb944c1d5f72eaf14c4934531639eff62e  Scripts/run-uitests.sh
- fp:b64b7961a2d7ca95da5f5af26fab671dab836faa0bd69b2ae935eb09b81bfb30  LeanHealthTimerTests/ReminderCenterTests.swift
- fp:a56e01e3b5f7b2d3f61631b09f7107fc0f09fae67a2fccd27135d89dba353cf7  Meditationstimer iOS/SmartReminderEngine.swift
- fp:c9324ec930fa9917052bdd0979eb8629ba09f803ce341adc3e0fef8bf397444c  Scripts/kettenprobe.sh
- fp:03e1f5fd912c44d4829df8406b0c10c833ffce8863d2a78ee2793581bfe327be  Scripts/lib/poster-speicher.sh
- fp:e8acc720e9a10e8b6079959107b4972292ec2b8508a593d08b5ad93d8451bdc4  Scripts/run-uitests.sh
