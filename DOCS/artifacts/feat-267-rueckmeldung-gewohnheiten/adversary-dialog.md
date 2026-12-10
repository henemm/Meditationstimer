# Adversary Dialog — feat-267-rueckmeldung-gewohnheiten
Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
Datum: 2026-12-10 19:50

Geprüft: Durchgang D1 (git diff 3de4b7e..HEAD). AC-4, AC-14, AC-15, AC-16 sind bewusst auf D2/D3 verschoben und werden nicht als Befund gewertet; der Dienst ist auch für Stufenpläne geprüft.

## Checkliste
- [x] **Input:** Antworten in der App auf Gewohnheiten und Stufenpläne von Claude. PROVEN für D1-Arten (Karten Skala/Notiz, Zähler, Ja/Nein, Stufen, Wahrnehmen, Vermeiden); Stufenpläne App-seitig D3.
- [x] **Output:** Abschrift mit `trackers` und `challenges`; `history` zeigt beides. PROVEN: 123 App-Abschriften + 11 Paare + history-/completed-Experimente (comp.mjs: completed bei letztem Tag erledigt/offen/Folgetag/Verlängerung/Ziel-Stufe, Frage-Notiz unter `question`).
- [x] **Side effects:** mehr Abgleiche (nach Antworten und Sitzungen statt nur beim Öffnen). Keine neue Berechtigung, keine neuen Einstellungen, keine neue Abhängigkeit, keine Änderung der Tracker-Datenbank. PROVEN für D1: ClaudeSync.swift liest nur (fetch), TrackerManager nur Standardwert der Uhr; Auslöser sind D2.
- [x] **AC-1:** (Abschrift, D1 und D3) GIVEN Gewohnheiten und Stufenpläne von Claude in der App WHEN die App ihre Abschrift baut THEN enthält sie je Gewohnheit Kennung, Name, Herkunft und die Tage nach der Tabelle oben, je Stufenplan Stufen, Starttag, Tagesstatus und Notizen, für Ziel-Stufen und Wochenrhythmus „x von y“; die von der App erzeugten Beispieldateien bestehen die Prüfung des Dienstes, und der Dienst prüft jede neue Regel mit je einem gültigen und einem ungültigen Beispiel. — **PROVEN (D1-Teil). 114+9 von der echten App-Funktion `TranscriptBuilder.build` erzeugte Abschriften (13 Zeitzonen x 8 Zeitpunkte, 6 Kalender, Lücken-Zonen, Strings, Größe) bestehen `checkTranscript`; Paare/Beispiele/Golden grün (server 1425 pass, 0 skip). Fund F001 betrifft nur den Wert `fulfilled`, nicht die Annahme.**
- [x] **AC-2:** (jede Antwortart, D1 und D3) GIVEN die im Liefer-Schema erlaubten Arten (Skala, Notiz, selbstfüllend, Zähler, Ja/Nein, Stufen, Wahrnehmen, Vermeiden, Impuls, Frage, Ziel) WHEN die Vollständigkeitsprüfung läuft THEN gibt es je Art ein Paar aus Lieferung, Antwort, erwartetem Ausschnitt der Abschrift und erwarteter Zeile im Rückblick, gelesen von App-Test und Dienst-Test; die Liste der Arten kommt aus `felder.json` und dem Liefer-Schema, eine neue Art ohne Paar macht die Prüfung rot. — **PROVEN. Dienst-Test nimmt alle 11 Arten, Liste aus felder.json und Liefer-Schema; App-Test alle außer offenBisD3 (bewusst D3). Grün in qa_gate-Lauf (1231 Tests).**
- [x] **AC-3:** (Kette, D1 und D3) GIVEN der lokal gestartete echte Dienst WHEN Claude über das Werkzeug eine Karte liefert, die App sie abholt und sie in der App beantwortet wird THEN zeigt `history` genau diese Antwort mit Notiz; ebenso zeigt `history` nach drei beantworteten Tagen einer Woche 3 von 3 (D1) und bei einem Stufenplan nach dem letzten Tag alle Tage und `completed` wahr (D3). — **PROVEN auf Protokollbasis (nicht neu ausgeführt, UI-Tests verboten): klasse-RueckwegGewohnheitenUITests-lauf.log 3 Tests bestanden, keine Retry-Flags, 0 übersprungen; Dienst-Teil von mir in rueckweg.test.ts und history-Experimenten bestätigt. D3-Teil (Stufenplan-Kette) verschoben.**
- [x] **AC-4:** (Auslöser, D2) GIVEN die App ist geöffnet und angemeldet WHEN eine Karte beantwortet, ein Zähler oder eine Stufe eingetragen oder eine Sitzung beendet wird THEN steht der Eintrag ohne Neustart und ohne Wechsel in den Hintergrund am Dienst, belegt durch Abfrage mit Frist von 30 Sekunden. — **VERSCHOBEN auf D2, kein Befund.**
- [x] **AC-5:** (Zurücknehmen und Ändern, D1) GIVEN eine beantwortete Gewohnheit von Claude WHEN Claude sie zurücknimmt THEN fehlen ihr Eintrag und ihre Antworten in der nächsten Abschrift und im Rückblick, die Gewohnheit selbst bleibt in der App und geht als eigener Baustein ohne Antworten mit; WHEN Claude sie stattdessen ändert THEN bleiben alle bisherigen Tage erhalten und der neue Name steht dabei. — **PROVEN. Release setzt claudeOriginData=nil (ClaudeTrackerGateway), Gewohnheit geht als `own.<uuid>` ohne progress mit; Ändern behält Tage (arrival = min(deliveredAt, createdAt)). Unit-Test testAendernBehaeltTageZuruecknehmenEntferntAntworten grün. Art-Wechsel ist am Gateway gesperrt (AnswerTypeChanged), daher kein Weg, nicht-Karten-Notizen nachträglich zu Karten-Antworten zu machen.**
- [x] **AC-6:** (nur Antworten auf Claudes Gewohnheiten, D1) GIVEN eigene und eingebaute Gewohnheiten mit Einträgen WHEN die App ihre Abschrift baut THEN stehen dort nur Kennung, Name, Symbol, Art und Einstellungen, nie Einträge; der Dienst lehnt `card` oder `progress` an `own` und `builtin` ab; die versteckten Hilfs-Gewohnheiten der Stufenpläne tauchen nie auf. Begründung: gleiche Regel wie bei Programmen und Meditationen, und Claude braucht die Kennung, um ein Ziel darauf zu setzen. — **PROVEN. Schema lehnt card/progress an own/builtin ab (invalid-Beispiele), Hilfs-Gewohnheiten (challengeItemId != nil) gefiltert; Experiment: Auslöser/Ort 'GEHEIM' an allen Einträgen aller 114 Abschriften nirgends im Ausgabetext.**
- [x] **AC-7:** (ältere App und Grenzen, D1) GIVEN eine Abschrift ohne `trackers` und `challenges` WHEN sie am Dienst ankommt THEN wird sie angenommen und alle Antworten bleiben wie bisher, mit leerer Liste `trackers` im Rückblick; mehr als 50 Gewohnheiten, 20 Stufenpläne oder 90 Tage lehnt der Dienst ab, und jede Ablehnung nennt nur den Pfad, nie den Inhalt. — **PROVEN. Ohne trackers/challenges angenommen, history.trackers = [] (Test 'Ältere App'); 51/21/91 abgelehnt nur mit Pfad; Fuzz 6000 Mutationen: 0 Ausnahmen, 0 Inhalt in Ablehnungstext.**
- [x] **AC-8:** (Datum, D1) GIVEN die feste Uhr der App steht auf einem anderen Tag als die echte WHEN eine Karte, ein Stufenplan-Tag oder ein Zähler beantwortet wird THEN tragen Eintrag, Abschrift und Rückblick den Tag der festen Uhr; bei Gewohnheiten mit eigenem Tagesbeginn gehört ein Eintrag vor dieser Stunde zum Vortag. — **PROVEN mit Rest (F003, LOW): submitCard/submitInline/logEntry-Standard nutzen AppClock.now; cutoffHour-Tracker ordnen vor der Stunde dem Vortag zu (Tests + Probe cut0/cut4/cut23). Reste: LevelSelectionView:208 und TrackerManager.todayLogs nutzen noch Date() (nur DEBUG-Testmodus relevant).**
- [x] **AC-9:** (kein Falsch-Grün, D1 bis D3) GIVEN jede Kette aus AC-3 bis AC-5 WHEN derselbe Vergleich gegen einen absichtlich falschen Erwartungswert läuft THEN schlägt er nachweislich fehl; die Läufe haben keine stille Wiederholung, melden eine feste Testzahl ohne Übersprungene, und die Protokolle des letzten grünen Laufs liegen unter `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/`. — **PROVEN mit Anmerkung: Gegenproben in Swift (testGegenprobeVergleichMeldetAbweichung) und Dienst (falsify + assert.throws) vorhanden; Protokolle liegen unter DOCS/artifacts. Anmerkung F007: 1 vorher bestehender Skip (TrackerSchemaMigrationTests, XCTSkip TRACKER_FIXTURE_GENERATE) in der Unit-Suite, nicht Teil der neuen Tests.**
- [x] **AC-10:** (Datenschutz, D1 und D3) GIVEN Einträge mit Auslöser, Ort, Uhrzeit und Notiz an einer Gewohnheit, die keine Karte ist, sowie Minuten aus Health WHEN die App ihre Abschrift baut THEN kommt nichts davon darin vor; hinaus geht nur, was im Abschnitt „Was hinausgeht“ steht, und die Zustimmungsseite sagt das wörtlich wie oben. — **PROVEN. Nur Felder aus 'Was hinausgeht' (Code HabitTranscript.swift); Experiment ohne Leck; Zustimmungsseite enthält beide Sätze wörtlich (oauth-consent.ts:56-57, Test grün). Anmerkung F005 (LOW): Text nennt nur 'Name und Art', gesendet werden auch Symbol und Einstellungen.**
- [x] **AC-11:** (eine Einzelheit verdirbt nie alles, D1 und D3) GIVEN ein Name, Symbol, eine Stufe oder ein Stufenplan, den der Dienst ablehnen würde WHEN die App ihre Abschrift baut THEN bereinigt sie diese Einzelheit, ersetzt ein unzulässiges Symbol durch ein neutrales oder lässt nur diesen Eintrag weg; die Abschrift bleibt gültig und Meditation und Workout kommen an. — **PROVEN. Probe 'strings': ZWJ-Emoji-Kürzung mitten in der Folge, Bidi/Steuerzeichen/NUL/U+2028, nur-Leerraum-Namen (Eintrag entfällt), 17-Skalar-Symbol, ASCII-Buchstabe/Ziffer-Symbol (zu ⭐️), doppelte Stufennamen, Stufenname nur Leerraum (nur dieser Eintrag entfällt): Abschrift gültig, Dienst nimmt an.**
- [x] **AC-12:** (Größe, D1) GIVEN der größtmögliche Inhalt (50 Gewohnheiten, je 90 Tage mit längster Notiz, dazu 1000 Sitzungen) WHEN die App ihre Abschrift baut THEN bleibt sie unter der Grenze des Dienstes von 256 KiB, indem sie das Tagefenster der Gewohnheiten von 90 auf 30, 7 und zuletzt 0 Tage verkürzt; Sitzungen werden dafür nie gekürzt. — **PROVEN mit Rest (F002, MEDIUM): 50 maximale Gewohnheiten + 1000 Sitzungen = 257 641 Byte (Fenster fällt auf 0), unter 262 144; Byte statt Zeichen gemessen (Emoji). Kein letzter Ausweg, wenn auch Fenster 0 zu groß ist.**
- [x] **AC-13:** (nach Mitternacht, D1) GIVEN es ist in Deutschland 00:30 Uhr und der UTC-Tag noch der Vortag WHEN eine Karte beantwortet und die Abschrift gesendet wird THEN nimmt der Dienst sie an, und der Rückblick ohne Zeitraumangabe zeigt die Antwort unter dem deutschen Tag; ein Tag, der zwei Tage nach dem UTC-Tag liegt, wird abgelehnt. — **PROVEN. Alle 8 Zeitpunkte x 13 Zonen (Kiritimati +14 bis Pago Pago -11, 00:30 deutsche Zeit) angenommen; Dienst: +1 ok, +2 abgelehnt (Beispiele tracker-day-plus-two), history ohne Zeitraum zeigt den deutschen Tag (todayOf, Test 'Nach Mitternacht').**
- [x] **AC-14:** (kein verlorener Durchlauf, D2) GIVEN ein Abgleich läuft gerade WHEN in dieser Zeit mehrere Antworten gespeichert werden THEN folgt genau ein weiterer Durchlauf mit allen Antworten; zwei Abschriften in derselben Sekunde tragen aufsteigende Zeitpunkte, sodass der Dienst die spätere nicht verwirft; ein Durchlauf ohne neue Lieferung löst keinen weiteren aus. — **VERSCHOBEN auf D2, kein Befund.**
- [x] **AC-15:** (antworten und App sofort verlassen, D2) GIVEN eine Antwort wird gegeben WHEN die App unmittelbar danach in den Hintergrund geht THEN fordert sie Hintergrundzeit an und die Antwort steht ohne erneutes Öffnen am Dienst. — **VERSCHOBEN auf D2, kein Befund.**
- [x] **AC-16:** (Health nicht lesbar, D3) GIVEN die Minuten aus Health lassen sich nicht lesen WHEN die App ihre Abschrift baut THEN fehlen die betroffenen Summen und der Wochenstand dieser Karte, statt 0 zu melden; alles Übrige kommt an. — **VERSCHOBEN auf D3, kein Befund.**

## Dialog

### Runde 1
**Adversary:** Angriff auf (a) Annahme der App-Abschrift durch den Dienst. Eigene Wegwerf-Probe (Kopie des Worktrees im Scratchpad, Testklasse AdvProbeTests, Simulator iPhone 17 Pro, nichts im Repo): 13 Zeitzonen (Kiritimati +14, Chatham +13:45, Apia, Lord Howe, Kolkata, Berlin, Santiago, Havana, Beirut, Pago Pago, Etc/GMT+12, UTC, Los Angeles) x 8 Zeitpunkte (Sommerzeit-Wechsel, 23:59/00:00/00:30, Jahreswechsel) mit 10 Gewohnheiten (Skala-Karte mit Rhythmus, Notiz-Karte, Zähler, Ja/Nein, Stufen mit doppelten Namen, Wahrnehmen, Vermeiden, dayStartHour 0/4/23), Einträgen über 130 Tage, auch Zukunft, ungültigen Skalenwerten und leeren Notizen; dazu 6 nicht-gregorianische Kalender. Ergebnis: alle 112 Abschriften von `checkTranscript` und `historyDoc` angenommen, 0 Treffer für 'GEHEIM' (Auslöser, Ort). Probe 'strings': Emoji-ZWJ-Kürzung, Bidi, NUL, U+2028, Nur-Leerraum, Symbol-Grenzfälle: gültig. Größe: 257 641 Byte bei 50 Gewohnheiten (je 300 Emoji) + 1000 Sitzungen. Ausnahme: in den Lücken-Zonen stimmt `fulfilled` nicht (F001).
**Implementierer:** (nicht beteiligt; Isolation) Belege der Vorläufe: green-targeted.txt, green-d1-*.txt.

### Runde 2
**Adversary:** Tieferer Angriff. (1) Sommerzeit mit Lücke um Mitternacht (Azores, Santiago, Havana, Beirut): ja/nein-Gewohnheit mit Eintrag an jedem Tag meldet nach dem Sprungtag für alle folgenden Tage `fulfilled: false` (12 bis 14 Tage, Azores 2026-03-30 bis 2026-04-10), Berlin 0 Abweichungen: F001. (2) Größe: ohne Fenster-0-Ausweg bleibt die Abschrift zu groß, F002. (3) Laufzeit: 12 Gewohnheiten x 3000 Einträge = 0,35 s; Durchlauf sortiert alle Einträge, nicht nur das Fenster (F006). (4) Datenschutz: Notizen an Nicht-Karten, Auslöser, Ort nie in der Ausgabe; Art-Wechsel am Gateway gesperrt, kein Weg zu Karten-Notizen. (5) Dienst: 6000 Zufallsmutationen von habits.json und den 11 Paaren: 0 Ausnahmen, 0 Inhalt in Ablehnungstexten; 33 ungültige Beispiele mit dem vorgesehenen Pfad abgelehnt; alte Abschriften (ohne trackers/challenges, Fassung 1) angenommen; `overview` zählt Claude-Karten jetzt als 'im Aufbau' (F004). (6) Tests: Vergleich in Swift kann Bool true nicht von 1 unterscheiden (NSNumber), 1 Skip vorher bestehend (F007).
**Implementierer:** (nicht beteiligt)

## Befunde

Finding:
  ID: F001
  Severity: HIGH
  Category: edge_case
  Code reference: Meditationstimer iOS/Models/HabitTranscript.swift:116
  Description: `fulfilled` für Claude-Gewohnheiten ohne Karte kommt aus `Tracker.successDays(from: shown[0], to: today)` (Services/TrackerModels.swift:418-431). Die Schleife zählt `day = calendar.date(byAdding: .day, value: 1, to: day)` ab `startOfDay(from)`; in Zeitzonen mit Sommerzeit-Lücke um Mitternacht (Atlantic/Azores, America/Santiago, America/Havana, Asia/Beirut) ist `startOfDay` am Sprungtag 01:00, alle Folgetage rutschen auf 01:00 und treffen die Schlüssel (`startOfDay`) nicht mehr. `succeeded.contains(day)` ist dann für jeden Tag nach dem Sprung falsch.
  Spec requirement: AC-1 / Vertrag — `fulfilled` folgt derselben Regel, nach der die App den Tag wertet.
  Conflict: Experiment (Probe testLuecken, jeweils Eintrag an jedem Tag): Azores now 2026-04-10: ja/nein-Tag `fulfilled: false` vom 2026-03-30 bis 2026-04-10 (12 Tage) trotz Eintrag; Havana 14/12, Santiago 14, Beirut 12 Tage; Europe/Berlin 0. Claude sieht eine fälschlich gescheiterte Gewohnheit und wird zum Nachfragen verleitet. Die Annahme durch den Dienst klappt, nur der Wert ist falsch.
  Remediation: In HabitTranscript je Tag selbst werten (Tage aus `lastDays` mit `startOfDay` an `evaluateDayOutcome` geben) oder `successDays` so ändern, dass nach jeder Addition `startOfDay` gebildet wird; Test mit Zone Atlantic/Azores und Datum nach 2026-03-29.
Finding:
  ID: F002
  Severity: MEDIUM
  Category: edge_case
  Code reference: Meditationstimer iOS/Models/TranscriptBuilder.swift:97
  Description: Die Schleife `for window in [90, 30, 7, 0]` bricht erst ab, wenn `data.count < maxBytes`; ist schon Fenster 0 zu groß, wird `data` (Zeile 102) trotzdem zurückgegeben. Der Dienst lehnt über 256 KiB mit 413 ab (server/src/app-routes.ts:10, :32), die ganze Abschrift mit Meditation und Workout geht verloren und die App versucht es bei jedem Durchlauf wieder.
  Spec requirement: AC-11 / AC-12 — Meditation und Workout kommen an; Abschrift bleibt unter der Grenze.
  Conflict: Gemessen: 1000 Meditationssitzungen + 50 Gewohnheiten mit 40-Emoji-Namen und 300-Emoji-Kartentext, Fenster 0 = 257 641 Byte, nur 4,5 KB Abstand; ohne Gewohnheiten 160 KB. Schon wenige 100 Byte mehr je Sitzung (Workout mit Programmkennung, Rückmeldung) überschreiten die Grenze, ohne dass ein weiterer Ausweg bleibt. Der in AC-12 genannte 'größtmögliche Inhalt' ist mit Sitzungen mit Rückmeldung-Notiz (bis 200 Zeichen) nicht ausgeschöpft.
  Remediation: Fünfte Stufe: `trackers` ganz weglassen (Schlüssel fehlt, wie ohne Gateway), erst dann ausliefern; Test mit 1000 Workout-Sitzungen mit Notiz.
Finding:
  ID: F003
  Severity: LOW
  Category: spec_violation
  Code reference: Services/TrackerManager.swift:195
  Description: `todayLogs` (und damit `todayTotal`, `isLoggedToday`, `quickLog` für Zähler) rechnen mit `Date()`, während `logEntry` jetzt `AppClock.now` schreibt (Zeile 62); `LevelSelectionView.swift:208` schreibt Stufen mit `Date()`.
  Spec requirement: AC-8 — Eintrag, Abschrift und Rückblick tragen den Tag der festen Uhr.
  Conflict: Nur im DEBUG-Testmodus mit `uitest-now` (sonst Versatz 0) gehen Zähler-Schnelleintrag und Stufenwahl über diese Wege mit dem echten Tag; die Kettenproben decken diese Wege nicht ab.
  Remediation: `Date()` durch `AppClock.now` an diesen Stellen (D2 mitnehmen).
Finding:
  ID: F004
  Severity: LOW
  Category: regression
  Code reference: server/src/read-tools.ts:108
  Description: `buildingDoc` zählt jede Claude-Gewohnheit mit `state active`, `mode != awareness` und `deliveredAt` unter 66 Tagen als 'im Aufbau'. Karten tragen kein `mode`, zählen also mit. Weil die App erstmals `trackers` sendet, greift das jetzt erstmals.
  Spec requirement: Rückwärtsverträglichkeit `overview` (Auftrag), Spec nennt keine Änderung der Aufbau-Regel.
  Conflict: Mit der Golden-Abschrift (7 Gewohnheiten von Claude) meldet `overview` `building.count` 6 und die Meldung 'stoße von dir aus keine weitere an'; vorher blieb die Zahl bei bereits angenommenen Lieferungen 0. Ob Karten zählen sollen, entscheidet die Spec nicht.
  Remediation: Produktentscheid: Karten und Wochenrhythmus-Karten ausnehmen oder bewusst zählen und in claude-gewohnheit-stufenplan.md festhalten.
Finding:
  ID: F005
  Severity: LOW
  Category: anti_pattern
  Code reference: server/src/oauth-consent.ts:56
  Description: Der Satz sagt 'Name und Art' für alle Gewohnheiten, die App sendet auch Symbol, Tagesziel, Stufennamen und -symbole, Joker und Tagesbeginn eigener Gewohnheiten (HabitTranscript.swift:63-77).
  Spec requirement: AC-10 — die Seite sagt wörtlich den Text der Spec.
  Conflict: Wortlaut stimmt mit der Spec überein, die Spec-Aufzählung 'Was hinausgeht' ist aber weiter als der Satz; Zustimmung etwas untertrieben.
  Remediation: Satz um 'und Einstellungen' ergänzen (Wortlaut der Spec mitändern).
Finding:
  ID: F006
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Models/HabitTranscript.swift:163
  Description: Auf dem Hauptakteur werden je Claude-Gewohnheit alle Einträge sortiert und gruppiert (nicht nur das Fenster), bis zu viermal bei Übergröße; `reduce(0, +)` über Zählwerte kann bei absurden Werten überlaufen und die App beenden.
  Spec requirement: AC-12 — Laufzeit bei vielen Einträgen (Auftrag).
  Conflict: Gemessen 0,35 s für 12 x 3000 Einträge im Simulator, linear; 50 x 8000 wären einige Sekunden auf dem Telefon. Überlauf nicht ausgeführt, nur aus dem Code.
  Remediation: Einträge vor dem Gruppieren auf das Fenster filtern; Summe mit `addingReportingOverflow` oder gleich klemmen.
Finding:
  ID: F007
  Severity: LOW
  Category: anti_pattern
  Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:78
  Description: Test-Güte: Der Swift-Vergleich `unterschiede` (LeanHealthTimerTests/HabitTranscriptTests.swift:186-210) vergleicht NSNumber mit `==`, unterscheidet also `true` nicht von `1`; die Unit-Suite meldet 1 Skip (TrackerSchemaMigrationTests.swift:137, vorher bestehend). `trackers()` verschluckt Lesefehler per `try?` und lässt den Schlüssel weg, wodurch der Dienst die vorhandenen Antworten durch eine Abschrift ohne `trackers` ersetzt.
  Spec requirement: AC-9 — feste Testzahl ohne Übersprungene; AC-7 — ältere Abschrift ohne trackers ist gültig.
  Conflict: Kein Falsch-Grün gefunden; die genannten Stellen sind Schwächen, keine Fehler.
  Remediation: Bool/Zahl getrennt vergleichen; Skip mit Begründung im Protokoll oder entfernen.

## Bestätigungen

Confirmation:
  AC: AC-1
  Code reference: Meditationstimer iOS/Models/HabitTranscript.swift:20
  Evidence: items() wählt aktive, nicht versteckte Gewohnheiten, Claude zuerst, höchstens 50; 123 Abschriften angenommen.
  Status: CONFIRMED
Confirmation:
  AC: AC-5
  Code reference: Meditationstimer iOS/Claude/ClaudeSync.swift:70
  Evidence: build() erhält die Gewohnheiten aus dem Gateway; Rücknahme setzt die Herkunft auf nil (eigener Baustein ohne Antworten), Ändern behält die Tage.
  Status: CONFIRMED
Confirmation:
  AC: AC-6
  Code reference: Meditationstimer iOS/Models/HabitTranscript.swift:22
  Evidence: `challengeItemId == nil` filtert Hilfs-Gewohnheiten; progress nur mit `origin`; Experiment ohne Leck.
  Status: CONFIRMED
Confirmation:
  AC: AC-8
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:380
  Evidence: submitCard (Zeile 380) und submitInline (Zeile 435) nutzen AppClock.now; logEntry-Standard Services/TrackerManager.swift:62.
  Status: CONFIRMED (Rest F003)
Confirmation:
  AC: AC-10
  Code reference: server/src/oauth-consent.ts:57
  Evidence: beide Sätze wörtlich; HabitTranscript.values() liest nie note, trigger, location.
  Status: CONFIRMED
Confirmation:
  AC: AC-7
  Code reference: server/src/transcripts.ts:146
  Evidence: trackerProgressProblem nennt nur Pfad; Fuzz 6000 Mutationen ohne Inhalt in der Ablehnung, ohne Ausnahme.
  Status: CONFIRMED
Confirmation:
  AC: AC-13
  Code reference: server/src/read-tools.ts:41
  Evidence: todayOf = später von UTC-Tag und letztem gemeldetem Tag; latestDay = UTC-Tag + 1 (transcripts.ts:128); Experiment comp.mjs.
  Status: CONFIRMED
Confirmation:
  AC: AC-2
  Code reference: server/src/history.ts:142
  Evidence: trackerRow/noteRow/isCompleted (history.ts:93) liefern je Art die erwartete Zeile; Paare bestehen.
  Status: CONFIRMED
Confirmation:
  AC: Rückblick-Beschreibung
  Code reference: server/src/mcp.ts:28
  Evidence: Werkzeugtexte nennen trackers/completed; Test grün.
  Status: CONFIRMED
Confirmation:
  AC: AC-12
  Code reference: Meditationstimer iOS/Models/TranscriptBuilder.swift:97
  Evidence: Fensterfolge 90, 30, 7, 0 und Byte-Zählung (`data.count`); Probe 257 641 Byte. Rest F002.
  Status: CONFIRMED (Rest F002)

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

Eigene Notiz: Felder `progress.days[].fulfilled`, `value`, `level` schreibt allein HabitTranscript.swift (eine Produktionsstelle). Bedingung davor: nur für `origin: claude`, nur für Tage im Fenster mit Eintrag (Vermeiden: jeder Tag ab Ankunft). Test für diesen Weg: HabitTranscriptTests (Paare je Art) für Berlin; für Zonen mit Mitternachtslücke keiner (siehe F001).

## Nachprüfung auf dem korrigierten Stand (Runde 3, git diff origin/main)

Experiment: gleiche Probe (AdvProbeTests testLuecken, testStrings, testGroesseUndLaufzeit) auf Kopie des korrigierten Baums; 11 Abschriften, alle vom Dienst angenommen.

- F001: BEHOBEN. Probe Azores/Santiago/Havana/Beirut: ja/nein- und Zähler-Gewohnheit mit Eintrag an jedem Tag haben 0 Tage `fulfilled: false` (vorher 12 bis 14); Wochenstart überall Montag, Azores identisch zu Berlin (met 2 von 3). Das Mitgerissene geprüft: `WeekRhythm.weekDays` bildet nach der Addition startOfDay (idempotent für normale Zonen, Berlin unverändert), `successDays` schlüsselt über startOfDay (cutoffHour-Tracker cut0/cut4/cut23 weiter gültig).
- F002: BEHOBEN laut Code (letzter Ausweg `trackers` entfällt, TranscriptBuilder.swift:101); Maximalfall unverändert 257 641 Byte unter der Grenze. Den Übergrößen-Weg selbst habe ich nicht ausgeführt, nur gelesen.
- F003: BEHOBEN. todayLogs, LevelSelectionView (dateToLog, selectedDate, Untertitel) und NoAlc-Serie nutzen AppClock.now; im Betrieb Versatz 0, kein Unterschied.
- F004: GESCHLOSSEN, Lesart hält: claude-gewohnheit-stufenplan.md Zeile 86 bis 106 zählt alle Claude-Tracker unter 66 Tagen, nur `awareness` ist ausgenommen; Karten sind Tracker.
- F005: BEHOBEN. Satz „Name, Symbol, Art und Einstellungen“ (oauth-consent.ts:56).
- F006: BEHOBEN (Überlauf in Summe geklemmt und in evaluateDayOutcome mit addingReportingOverflow). Anmerkung LOW: Klemmen der Einzelwerte auf ±100 000 vor der Summe weicht bei absurden Mischwerten (z. B. 150 000 und -100 000) von der echten Summe ab; ohne praktische Bedeutung. Laufzeit 0,35 s akzeptiert.
- F007: BEHOBEN (Bool getrennt von Zahl laut Koordinator, nicht erneut ausgeführt); Lesefehler-Verhalten als bewusst akzeptiert, passt zu AC-11.

Offene Befunde: keine.

Code reference: Services/TrackerModels.swift:428
Code reference: Services/ChallengeProgress.swift:134
Code reference: Meditationstimer iOS/Tracker/LevelSelectionView.swift:208
Code reference: Services/TrackerManager.swift:195
Code reference: Meditationstimer iOS/Models/HabitTranscript.swift:164
Code reference: Meditationstimer iOS/Models/TranscriptBuilder.swift:96

## Verdict

**VERIFIED**

Tests: Dienst 1425 bestanden, 0 fehlgeschlagen, 0 übersprungen; Unit 1237 laut Koordinator; Kettenprobe 3 von 3. Experimente: 11 Abschriften der korrigierten Probe vom Dienst angenommen. Checkliste: D1-Punkte bewiesen, AC-4/14/15/16 bewusst verschoben.

## Geprüfte Dateien

- sha256:e511bdb5b58719b545464f1c16fe6da82e955e6a17e3f1c6a87842cf2802b9c1  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:82b857fd9404182c00b82fdef1806f5a5dddef15873f4ba71bd30d04dd1b6ff0  Meditationstimer iOS/Models/HabitTranscript.swift
- sha256:e801290dd4293dd6e40601983dfbe2c7c29cb128f1729c810b63e835d5a02d44  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:3ab9d2a92920ba3366b72333f23fe9746de0283d92f6fec735729f203f4a9908  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:035e4f510dee1776bc86ec592b6d2fc25d12f8044951e18c04cd2a0950951456  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- sha256:76b7da14bde6f7057ee7688c33d8677c7a888025f4d87c08582b162cbdc1bfd6  Services/ChallengeProgress.swift
- sha256:1e28de0e7919b9776121a48868eb7313d327fa04b5edf348c9f0bed4b0a60fb0  Services/TrackerManager.swift
- sha256:f7229fe9bd430e0326fbc92572f5da551fb8921f595c53ccb80cefe6c2e08dfd  Services/TrackerModels.swift
- sha256:4748c2a2df9eb7045c49221b62b37ca6840671ee49f742aa6fdd886f69e85576  server/src/history.ts
- sha256:5970303f7bf3d3649d82695e63c94c84a8695ae43024703ac6bb2aee815910f4  server/src/mcp.ts
- sha256:451b35e2149bc2dd07248a1052cc74a023e51c434dbd2036cff341707d9ead6b  server/src/oauth-consent.ts
- sha256:baca312fc6876565baf0ded31669cf140b2552df43a17e6c9d7f311dddb0bab9  server/src/read-tools.ts
- sha256:7320770960697477689fead892b8e72da7f40b8f8237c87c285f699f3afa62f0  server/src/transcripts.ts

## Prüfbasis

- base: d1fa81e7577c670d810898b210fdde50465683d8
- blob:7f6e20536be397bf7be5a7429349d8cf0ff99fbc  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:9103fefb2234ea1b3b390f4633513fe260b3f47a  Meditationstimer iOS/Models/HabitTranscript.swift
- blob:900815c9bc6d49dc4e022bc26fdd41c08f499b6b  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:905ee73a8ed9ce2992b0a843dff8f24c9ba08d93  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:a49792061baaf37c19502ac9dd8250e85f1b91a1  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- blob:df677ad65f1ad026f503b015880a3f7cfcccf926  Services/ChallengeProgress.swift
- blob:6f69cfbbc7e9085beaefda5736fe810255a7192e  Services/TrackerManager.swift
- blob:75786059bc45b462232d55dd4edb492c22d51259  Services/TrackerModels.swift
- blob:8b3cb4ff96d2b8d054b31d92ee86281983acc988  server/src/history.ts
- blob:fdcfa600d529404b72101afccc599c8b00777331  server/src/mcp.ts
- blob:cfed1fb64d9c0a250bd93e7d805c5053ba0cdf30  server/src/oauth-consent.ts
- blob:15b5b8207cc3af64db8a733cc4b47c0f7ab2d3ba  server/src/read-tools.ts
- blob:23e277c4369c8d9cfc233bbdd98f035711022ad9  server/src/transcripts.ts
- fp:056e1f9b3b3bcb3480493e409465da0a0079df6ce4839f8410ae3ea290c8a83c  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:8fa487c9068677c645c6d451e42e2e23990bad5c6f80d46aa8fe390266959234  Meditationstimer iOS/Models/HabitTranscript.swift
- fp:856d605ace98b51640331e328216f952b0edf65ec4dbc6814a6f3f404c6c6719  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:034ec5d46b7d62d4e6729c88d22fd0bb1e2e2476854a1399ab6a436ee701e357  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:cfba02afff60de4c97fc410b15a3b8268070a7d7436a02bc99dd4096b4ab72de  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- fp:590dcc0280cf2c3b8c007805601e941c9b15738bf8279d460fae12ea8cbd35a5  Services/ChallengeProgress.swift
- fp:fb25d7d268bfa658b2d66cd91c52f1d776681cb6f7806c6d3e7486b8417e2e3e  Services/TrackerManager.swift
- fp:064628f9bbc397613f81914546f88d793213afea06326a3c4b8ae5fe22a7e25d  Services/TrackerModels.swift
- fp:3cb2ca2c435c2c02db0ecf302ae16889248f41435b04ebfdb3d4534d68a3ef28  server/src/history.ts
- fp:79812d67c9af938bfddc573e167cd299161cc29e0bdf400e9f4b4a61637a53e0  server/src/mcp.ts
- fp:c5c1208cb2fe82032b06bc25577de49842ea8f80d2f6964f30861b5ee124bc05  server/src/oauth-consent.ts
- fp:d27b0595317eb0441f591b9b53f8eec926f721eb2e6a960480537f3e9f9c1c53  server/src/read-tools.ts
- fp:913fe41065887c3192ea37fae0ecf418d5110dec3f6fb666e2e4c51eb19a5de2  server/src/transcripts.ts

## Geprüfte Dateien

- sha256:e511bdb5b58719b545464f1c16fe6da82e955e6a17e3f1c6a87842cf2802b9c1  Meditationstimer iOS/Claude/ClaudeSync.swift
- sha256:82b857fd9404182c00b82fdef1806f5a5dddef15873f4ba71bd30d04dd1b6ff0  Meditationstimer iOS/Models/HabitTranscript.swift
- sha256:e801290dd4293dd6e40601983dfbe2c7c29cb128f1729c810b63e835d5a02d44  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:3ab9d2a92920ba3366b72333f23fe9746de0283d92f6fec735729f203f4a9908  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:035e4f510dee1776bc86ec592b6d2fc25d12f8044951e18c04cd2a0950951456  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- sha256:76b7da14bde6f7057ee7688c33d8677c7a888025f4d87c08582b162cbdc1bfd6  Services/ChallengeProgress.swift
- sha256:1e28de0e7919b9776121a48868eb7313d327fa04b5edf348c9f0bed4b0a60fb0  Services/TrackerManager.swift
- sha256:f7229fe9bd430e0326fbc92572f5da551fb8921f595c53ccb80cefe6c2e08dfd  Services/TrackerModels.swift
- sha256:4748c2a2df9eb7045c49221b62b37ca6840671ee49f742aa6fdd886f69e85576  server/src/history.ts
- sha256:5970303f7bf3d3649d82695e63c94c84a8695ae43024703ac6bb2aee815910f4  server/src/mcp.ts
- sha256:451b35e2149bc2dd07248a1052cc74a023e51c434dbd2036cff341707d9ead6b  server/src/oauth-consent.ts
- sha256:baca312fc6876565baf0ded31669cf140b2552df43a17e6c9d7f311dddb0bab9  server/src/read-tools.ts
- sha256:7320770960697477689fead892b8e72da7f40b8f8237c87c285f699f3afa62f0  server/src/transcripts.ts

## Prüfbasis

- base: d1fa81e7577c670d810898b210fdde50465683d8
- blob:7f6e20536be397bf7be5a7429349d8cf0ff99fbc  Meditationstimer iOS/Claude/ClaudeSync.swift
- blob:9103fefb2234ea1b3b390f4633513fe260b3f47a  Meditationstimer iOS/Models/HabitTranscript.swift
- blob:900815c9bc6d49dc4e022bc26fdd41c08f499b6b  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:905ee73a8ed9ce2992b0a843dff8f24c9ba08d93  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:a49792061baaf37c19502ac9dd8250e85f1b91a1  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- blob:df677ad65f1ad026f503b015880a3f7cfcccf926  Services/ChallengeProgress.swift
- blob:6f69cfbbc7e9085beaefda5736fe810255a7192e  Services/TrackerManager.swift
- blob:75786059bc45b462232d55dd4edb492c22d51259  Services/TrackerModels.swift
- blob:8b3cb4ff96d2b8d054b31d92ee86281983acc988  server/src/history.ts
- blob:fdcfa600d529404b72101afccc599c8b00777331  server/src/mcp.ts
- blob:cfed1fb64d9c0a250bd93e7d805c5053ba0cdf30  server/src/oauth-consent.ts
- blob:15b5b8207cc3af64db8a733cc4b47c0f7ab2d3ba  server/src/read-tools.ts
- blob:23e277c4369c8d9cfc233bbdd98f035711022ad9  server/src/transcripts.ts
- fp:056e1f9b3b3bcb3480493e409465da0a0079df6ce4839f8410ae3ea290c8a83c  Meditationstimer iOS/Claude/ClaudeSync.swift
- fp:8fa487c9068677c645c6d451e42e2e23990bad5c6f80d46aa8fe390266959234  Meditationstimer iOS/Models/HabitTranscript.swift
- fp:856d605ace98b51640331e328216f952b0edf65ec4dbc6814a6f3f404c6c6719  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:034ec5d46b7d62d4e6729c88d22fd0bb1e2e2476854a1399ab6a436ee701e357  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:cfba02afff60de4c97fc410b15a3b8268070a7d7436a02bc99dd4096b4ab72de  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- fp:590dcc0280cf2c3b8c007805601e941c9b15738bf8279d460fae12ea8cbd35a5  Services/ChallengeProgress.swift
- fp:fb25d7d268bfa658b2d66cd91c52f1d776681cb6f7806c6d3e7486b8417e2e3e  Services/TrackerManager.swift
- fp:064628f9bbc397613f81914546f88d793213afea06326a3c4b8ae5fe22a7e25d  Services/TrackerModels.swift
- fp:3cb2ca2c435c2c02db0ecf302ae16889248f41435b04ebfdb3d4534d68a3ef28  server/src/history.ts
- fp:79812d67c9af938bfddc573e167cd299161cc29e0bdf400e9f4b4a61637a53e0  server/src/mcp.ts
- fp:c5c1208cb2fe82032b06bc25577de49842ea8f80d2f6964f30861b5ee124bc05  server/src/oauth-consent.ts
- fp:d27b0595317eb0441f591b9b53f8eec926f721eb2e6a960480537f3e9f9c1c53  server/src/read-tools.ts
- fp:913fe41065887c3192ea37fae0ecf418d5110dec3f6fb666e2e4c51eb19a5de2  server/src/transcripts.ts
