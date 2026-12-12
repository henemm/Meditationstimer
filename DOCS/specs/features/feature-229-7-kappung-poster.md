---
entity_id: feature-229-7-kappung-poster
type: feature
created: 2026-12-12
updated: 2026-12-12
status: draft
workflow: feat-229-runde5-kappung
issue: 229
epic: 160
step: S12/11, Restabschluss Runde 5 (AC-36, AC-37, AC-38, AC-39, AC-51)
parent: erinnerung
---

# S12 Restabschluss Runde 5: Kappung der Erinnerungen nachgewiesen, Zeitrennen geschlossen, Poster-Speicher geschützt (#229, Epic #160)

Von Claude lieferbar: ja, unverändert. Das Lieferformat ändert sich nicht; diese Runde weist die Kappung auf 60 am Center nach, schließt ein mögliches Zeitrennen zweier Planläufe und schützt die UI-Läufe vor dem aufgeblähten Poster-Speicher des Simulators.

Quelle: Issue #229, AC-36, AC-37, AC-38, AC-39, AC-51 (Wortlaut dort und in `DOCS/context/feat-229-runde5-kappung.md`). Analyse und Entscheidungen des Tech Leads: dasselbe Dokument, Abschnitt „Analysis“. Die Spec stützt sich darauf, ohne eigene Neuinterpretation.

## Approval

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** Gewohnheiten/Erinnerungen (Baustein „Erinnerung“ aus S10, #178/#238/#243/#246) und Test-Werkzeug (AC-51).
- **Was die App schon kann:** je Erinnerung und Wochentag planen, Leiter bis 52 Wochen, Kappung auf 60 (#246).
- **Echter Unterschied:** Die Kappung wird heute nur an `lastScheduledRequests` gezählt, nicht an dem, was das Center wirklich bekommt; zwei schnelle Planläufe können beide Planungen zugleich anstehen lassen; die UI-Läufe laufen auf einem Simulator, dessen Poster-Speicher ungeprüft wächst.

## Purpose

Die Obergrenze von 60 anstehenden Mitteilungen wird am Center selbst belegt, auch wenn zwei Planläufe kurz hintereinander kommen. Das Test-Werkzeug erkennt und räumt einen aufgeblähten Poster-Speicher, bevor er die UI-Läufe in eine Absturzschleife treibt.

Ursache des Anwachsens (ein Satz): Der PosterBoard-Dienst des Simulators legt unter `PRBPosterExtensionDataStore` bei jedem Start neue Poster-Beschreibungen ab und räumt sie nie weg, sodass Hunderte Neustarts durch UI-Läufe den Ordner in zwei Tagen auf 7,8 GB treiben (nach `erase` 184 MB), bis PosterBoard beim Laden in einer Absturzschleife hängt.

## Source

- Issue #229, Epic #160, ADR 0002, Vertrag `DOCS/vertrag/lieferformat.md` (Z. 206)
- Code: `Meditationstimer iOS/SmartReminderEngine.swift` (`scheduleNotifications` Z. 402-440, `schedule(_:for:)` Z. 443-459, `expandedRequests`, `cappedRequests` Z. 557-569)
- Skripte: `Scripts/run-uitests.sh`, `Scripts/kettenprobe.sh`, Vorbild Prüfskript `Tests/release/test-229-4-wacklig.sh`
- Specs: `feature-243-s10c-erinnerung-dauerhaft.md` (Z. 129, 144), `feature-246-s12d-erinnerung-systemgrenze.md` (Z. 26, 93)
- Messung Poster-Speicher (2026-12-12): gemeinsamer Simulator 1,5 GB, andere bis 10,9 GB

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue ADR (stützt sich auf ADR 0002 und Spec #246)
- **Rationale:** Kein neues Feld im Format, keine neue Abhängigkeit, keine neue Berechtigung. Eine schmale Schnittstelle für das Center und ein Serialisieren des Anwendens bleiben innerhalb der Erinnerungs-Engine.

## Entscheidungen (verbindlich)

1. **AC-39 Variante A.** Schnittstelle `ReminderNotificationCenter` (anstehende Kennungen, entfernen, hinzufügen mit Rückmeldung); `UNUserNotificationCenter` erfüllt sie; Einspeisung per `init` mit Vorgabe `.current()` wie `nowProvider`/`contextProvider`. Die Planung bleibt synchron (`lastScheduledRequests`, `planRunCount` unverändert). Das Anwenden läuft serialisiert auf dem Hauptthread über `latestPlan`: Läuft schon ein Anwenden, wird genau ein Folgelauf vorgemerkt, der den dann neuesten Plan nimmt. Ein Lauf endet erst, wenn alle `add`-Rückmeldungen da sind, auch bei Fehler. Eigene Funktion `applyPlan`, jede Funktion höchstens 50 Zeilen.
   Verworfen: B (Folgelauf plant neu, asynchron; Tests lesen `lastScheduledRequests` sofort), C (Generationsmarke ohne Serialisierung, Lücke bleibt), D (`removeAll` vor `add`, Fenster ohne Erinnerungen, Verdopplung bleibt).
2. **AC-36: bestehende Regel bleibt:** nächste Auslösung zuerst, bei Gleichstand wiederholend vor einmalig. Eine Einmal-Anfrage der Woche 1 (heute erledigt, gleicher Wochentag der Folgewoche, frühere Uhrzeit) kann dadurch vor einer wiederholenden desselben Wochentags mit späterer Uhrzeit liegen. Das weicht vom Wortlaut „wiederholende vor Leiter-Stufen“ ab und wird in Spec #246 und im Vertrag vermerkt. Begründung: Die nähere Mitteilung ist für den Nutzer mehr wert; kein Verhaltenswechsel. **Alternative:** echte Stufung „alle wiederholenden zuerst“. **Was die Entscheidung kippt:** der PO will die Wortlaut-Regel ausdrücklich.
3. **AC-37** ist reine Doku in Spec #243 Z. 129 und 144.
4. **AC-51** gemeinsame Funktion in `Scripts/lib/poster-speicher.sh`: Größe per `du -sk` auf `data/Library/Application Support/PRBPosterExtensionDataStore` des per Name und OS aufgelösten Zielgeräts, Schwelle 1 GB (`POSTER_GRENZE_KB` überschreibbar). Darüber `simctl shutdown` und `simctl erase`. Je Lauf genau eine Protokollzeile, auch bei „unter Grenze“ und „Ordner fehlt“. Aufruf in `run-uitests.sh` vor dem Booten (jeder Lauf) und in `kettenprobe.sh` einmal vor der ersten Klasse. `SIMULATOR_NAME` ist in beiden per Umgebung überschreibbar (Vorgabe „iPhone 17 Pro“). `erase` läuft nie auf einem Gerät, das nicht über den Namen aufgelöst wurde.
5. **Eigene Läufe** dieser Runde nur auf `SIMULATOR_NAME=feat229-runde5`, am Ende gelöscht; der gemeinsame Simulator wird nie geleert (die neue Prüfung würde ihn mit 1,5 GB löschen).

## Acceptance Criteria

Given/When/Then-Lesart; in Klammern die Issue-AC, am Ende der belegende Test.

- **AC-1 (Issue AC-37, Spec #243):** Given Spec #243, When Z. 129 und 144 gelesen werden, Then steht dort „höchstens 60 (Sicherheitsabstand zur Grenze 64)“, und „4 Reserve“ sowie „höchstens 64 mit Reserve“ gelten nirgends mehr als Aussage zur Kappung; Beleg: grep-Prüfung in `Tests/release/test-229-5-poster.sh` (Abschnitt Doku), rot vor der Änderung.
- **AC-2 (Issue AC-51, groß):** Given ein Wegwerf-Geräteordner, dessen Poster-Ordner über der Grenze liegt, When `poster-speicher.sh` läuft, Then folgen `simctl shutdown` und `simctl erase` für genau dieses Gerät und genau eine Protokollzeile mit Größe und „erase“; Beleg: `Tests/release/test-229-5-poster.sh`, Fall „groß“ mit Attrappe `xcrun` im PATH.
- **AC-3 (Issue AC-51, klein):** Given ein Poster-Ordner unter der Grenze, When die Funktion läuft, Then gibt es weder `shutdown` noch `erase` und genau eine Zeile „unter Grenze“; Beleg: Prüfskript, Fall „klein“.
- **AC-4 (Issue AC-51, fehlend):** Given ein Gerät ohne Poster-Ordner, When die Funktion läuft, Then gibt es keine Löschung, keinen Abbruch und genau eine Zeile „Ordner fehlt“; Beleg: Prüfskript, Fall „fehlend“.
- **AC-5 (Issue AC-51, Name überschreibbar):** Given `SIMULATOR_NAME=feat229-runde5` und `POSTER_GRENZE_KB` kleiner als die Ordnergröße, When `run-uitests.sh` bzw. `kettenprobe.sh` die Prüfung aufruft, Then wird das Gerät dieses Namens aufgelöst und geprüft, nie das mit der Vorgabe „iPhone 17 Pro“; Beleg: Prüfskript, Fall „überschriebener Name“ (Attrappe liefert beide Geräte, nur das benannte darf erase sehen).
- **AC-6 (Issue AC-51, Einbau und Schutz):** Given `run-uitests.sh` und `kettenprobe.sh`, When ihr Quelltext geprüft wird, Then ruft `run-uitests.sh` die Prüfung vor dem Booten auf, `kettenprobe.sh` einmal vor der ersten Klasse, und `erase` steht nur hinter einer erfolgreichen Auflösung per Name (ohne UDID kein `erase`, Abbruch mit Meldung); Beleg: Quelltextprüfung und Fall „Gerät nicht gefunden“ im Prüfskript.
- **AC-7 (Issue AC-51, Ursache und Doku):** Given Spec und `CLAUDE.md`, When der Abschnitt Simulator/Skripte gelesen wird, Then steht dort die Ursache in einem Satz (siehe Purpose), außerdem `SIMULATOR_NAME`, `POSTER_GRENZE_KB` und die Poster-Prüfung; Beleg: grep im Prüfskript auf beide Dateien.
- **AC-8 (Issue AC-38, Fake-Center):** Given die Schnittstelle `ReminderNotificationCenter` und ein Fake-Center, das jeden echten `add`-Aufruf zählt, When sechs Claude-Erinnerungen plus eigene tägliche, alle erledigt, geplant werden, Then sind es höchstens 60 `add`-Aufrufe und der Endbestand des Fakes liegt bei höchstens 60; Beleg: `LeanHealthTimerTests/ReminderCenterTests.swift` (neu), zählt am Center statt an `lastScheduledRequests`.
- **AC-9 (Issue AC-38, Standard bleibt echt):** Given die Engine ohne eingespeistes Center, When sie angelegt wird, Then nutzt sie `UNUserNotificationCenter.current()`; `UNUserNotificationCenter` erfüllt die Schnittstelle ohne Umweg; Beleg: Übersetzung der App und Test mit Standard-`init` in `ReminderCenterTests`.
- **AC-10 (Issue AC-39, Zeitrennen):** Given ein Fake-Center, das die Rückmeldung „anstehende Kennungen“ des ersten Laufs zurückhält, When ein zweiter Lauf mit anderer Planung dazwischen kommt und die Rückmeldung danach freigegeben wird, Then stehen nie mehr als 60 an, und der Endbestand entspricht genau dem neuesten Plan; Beleg: Test in `ReminderCenterTests`, mit Höchststand am Fake.
- **AC-11 (Issue AC-39, Folgelauf und Fehler):** Given ein laufendes Anwenden und drei weitere Anstöße, When sie eintreffen, Then wird genau ein Folgelauf mit dem dann neuesten Plan gemerkt, und ein `add`-Fehler beendet den Lauf trotzdem (der nächste Lauf startet); Beleg: zwei Tests in `ReminderCenterTests`.
- **AC-12 (Issue AC-39, Gegenprobe):** Given eine Wegwerf-Kopie von `SmartReminderEngine.swift` ohne Serialisierung (jeder Anstoß wendet sofort an), When der Test aus AC-10 läuft, Then ist er rot; am echten Stand grün; Beleg: Protokoll beider Läufe im Issue-Kommentar.
- **AC-13 (Issue AC-36, Test):** Given eine Einmal-Anfrage der Woche 1 und eine ferne wiederholende Anfrage mit späterer Auslösung, When gekappt wird, Then bleibt die Einmal-Anfrage vor der fernen wiederholenden; bei Gleichstand der Auslösung steht die wiederholende vor der einmaligen; Beleg: neuer Test in `LeanHealthTimerTests/ReminderCapTests.swift`.
- **AC-14 (Issue AC-36, Vermerk):** Given Spec #246 (Z. 26 Anmerkung, Z. 93) und `lieferformat.md` (~Z. 206), When sie gelesen werden, Then steht dort die Abweichung vom Wortlaut „wiederholende vor Leiter-Stufen“ mit Begründung und der Hinweis auf die Alternative; Beleg: grep-Prüfung im Prüfskript (Abschnitt Doku).
- **AC-15 (Grenzen und Regression, Issue AC-36 bis AC-39):** Given der Endstand, When die Unit-Suite, `ReminderCapTests`, `ReminderLeiterTests`, `Tests/release/test-229-4-wacklig.sh` und `ReminderListUITests` auf `feat229-runde5` laufen, Then sind alle grün mit `Executed N tests` (N größer gleich 1); App-Code ist nur `SmartReminderEngine.swift` mit 70 bis 90 Zeilen (höchstens 250), keine neue Berechtigung, kein AppStorage-Schlüssel, kein sichtbarer Text; Beleg: Protokolle und `git diff --stat`.

## Scope

### Affected Files

| Datei | Änderung | Zeilen ca. |
|---|---|---|
| `Meditationstimer iOS/SmartReminderEngine.swift` | MODIFY: Schnittstelle, `init`-Einspeisung, `latestPlan`, `applyPlan`, Serialisierung | +70 bis 90 |
| `LeanHealthTimerTests/ReminderCenterTests.swift` | CREATE: Fake-Center, AC-8 bis AC-11 | zählt nicht |
| `LeanHealthTimerTests/ReminderCapTests.swift` | MODIFY: Test AC-13 | zählt nicht |
| `Scripts/lib/poster-speicher.sh` | CREATE | zählt nicht |
| `Scripts/run-uitests.sh` | MODIFY: `SIMULATOR_NAME` überschreibbar, Aufruf vor dem Booten | zählt nicht |
| `Scripts/kettenprobe.sh` | MODIFY: `SIMULATOR_NAME`, Aufruf einmal vor der ersten Klasse | zählt nicht |
| `Tests/release/test-229-5-poster.sh` | CREATE: Fälle AC-2 bis AC-7, Doku-Greps AC-1, AC-14 | zählt nicht |
| `DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md` | MODIFY: Z. 129, 144 | Doku |
| `DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md` | MODIFY: Z. 26, 93 Vermerk | Doku |
| `DOCS/vertrag/lieferformat.md` | MODIFY: Kappung, Vorrang (~Z. 206) | Doku |
| `CLAUDE.md` | MODIFY: Abschnitt Simulator/Skripte | Doku |

### Estimated Changes

- Dateien: 11 (App: 1). LoC App: +70 bis 90 (Grenze 250).

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| #238, #243, #246 | Vorgänger | Planung, Leiter, Kappung, ausgeliefert |
| `Tests/release/test-229-4-wacklig.sh` | Muster | Attrappen im PATH, Wegwerf-Kopie |
| `Scripts/lib/` | Modul | Ablage der gemeinsamen Funktion |
| Simulator `feat229-runde5` | Prüfmittel | eigener Lauf, wird am Ende gelöscht |
| `/tmp/heavy-build.lock`, `/tmp/loose-ends-testlauf.lock` | Sperren | rechnerweit |

## Reihenfolge

AC-37 Doku, dann AC-51 Skripte und Prüfskript, dann AC-38 Schnittstelle und Fake-Tests, dann AC-39 Serialisierung, zuletzt AC-36 Test und Vermerk.

## Test Plan

Vor jedem `xcodebuild`- und Simulator-Lauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, mit Unterordner `feat-229.<pid>` als Besitzer, danach freigeben, fremde nie anfassen. Eigene Simulatorläufe nur mit `SIMULATOR_NAME=feat229-runde5`, am Ende löschen, den gemeinsamen Simulator nie leeren. UI-Läufe: `UITEST_NO_RETRY=1 SIMULATOR_NAME=feat229-runde5 ./Scripts/run-uitests.sh ReminderListUITests/`.

### Automated Tests (TDD RED)

- [ ] Test 1 (Skript, rot): GIVEN Poster-Ordner über der Grenze WHEN `poster-speicher.sh` läuft THEN `shutdown`, `erase` und genau eine Zeile; rot, solange die Datei fehlt (AC-2)
- [ ] Test 2 (Skript, rot): GIVEN kleiner bzw. fehlender Ordner WHEN die Funktion läuft THEN keine Löschung und je eine Zeile (AC-3, AC-4)
- [ ] Test 3 (Skript, rot): GIVEN überschriebener Name WHEN aufgelöst wird THEN erase nur auf dem benannten Gerät, nie ohne Auflösung (AC-5, AC-6)
- [ ] Test 4 (Skript, rot): GIVEN Spec #243, #246, `lieferformat.md`, `CLAUDE.md` WHEN grep läuft THEN keine geltende „4 Reserve“, Vermerke und Ursachensatz vorhanden (AC-1, AC-7, AC-14)
- [ ] Test 5 (Unit, rot): GIVEN Fake-Center WHEN geplant wird THEN höchstens 60 `add`-Aufrufe und Endbestand (AC-8, AC-9)
- [ ] Test 6 (Unit, rot): GIVEN zurückgehaltene Rückmeldung und zweiter Lauf WHEN freigegeben wird THEN nie über 60 und Endbestand gleich neuester Plan (AC-10, AC-11)
- [ ] Test 7 (Unit, Gegenprobe): GIVEN Wegwerf-Kopie ohne Serialisierung WHEN Test 6 läuft THEN rot (AC-12)
- [ ] Test 8 (Unit): GIVEN Einmal-Anfrage Woche 1 und ferne wiederholende WHEN gekappt wird THEN Einmal-Anfrage zuerst (AC-13)
- [ ] Test 9 (Regression): Unit-Suite, `ReminderCapTests`, `ReminderLeiterTests`, `test-229-4-wacklig.sh`, `ReminderListUITests` grün (AC-15)

Test 5 darf sofort grün sein, sobald die Schnittstelle steht; sein Wert zeigt sich dann an Test 6 und 7.

## Definition of Done

- [ ] AC-1 bis AC-15 einzeln im Kommentar an #229 mit Beleg, je mit der Issue-AC
- [ ] Unit-Suite grün, UI-Lauf von `ReminderListUITests` auf `feat229-runde5` grün mit `Executed N tests`
- [ ] Eigener Simulator gelöscht, Sperren frei; PR „Teil von #229“, #229 bleibt offen

## Nicht Teil

- Runden 6 bis 8, andere Dateien laufender Sitzungen (#267, #241), Gate-Konfiguration.
- Änderung des Lieferformats, Verhaltenswechsel der Vorrangregel.

## Seiteneffekte

- Keine neue Berechtigung, kein AppStorage-Schlüssel, kein sichtbarer Text, keine neue Abhängigkeit.
- Jeder UI-Lauf schreibt eine Poster-Zeile ins Protokoll; ein Simulator über 1 GB wird dabei gelöscht und neu gestartet.

## Risiken

- Eine hängende Rückmeldung des echten Centers ließe `running` stehen; deshalb verlässt jede Rückmeldung die Gruppe, auch bei Fehler (AC-11).
- `erase` auf dem falschen Gerät: nur nach Auflösung über den (überschriebenen) Namen (AC-6).
- Eigene Läufe mit der Vorgabe würden den gemeinsamen Simulator (1,5 GB) löschen: darum `feat229-runde5`.

## Changelog

- 2026-12-12: Erstfassung (Restabschluss Runde 5)
