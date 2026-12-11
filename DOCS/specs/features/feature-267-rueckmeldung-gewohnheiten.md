---
entity_id: feature-267-rueckmeldung-gewohnheiten
type: feature
created: 2026-12-10
updated: 2026-12-10
status: draft
workflow: feat-267-d2-ausloeser
issue: 267
epic: 160
step: S13e (drei Durchgänge)
---

# S13e: Die App meldet den Stand der Gewohnheiten an Claude zurück (#267, Epic #160)

Von Claude lieferbar: ja, unverändert (Karten, Zähler, Stufenpläne gibt es). Neu ist nur der Rückweg: Claude sieht, was aus den eigenen Lieferungen wurde. In der App ändert sich nichts Sichtbares.

Grundlage: `DOCS/context/feat-267-rueckmeldung-gewohnheiten.md`, Abschnitt Analysis; dort gilt „Nach der Gegenprüfung“ samt den drei Schnitten vor dem Text darüber.

## Approval

- [ ] Approved

PO-Entscheidung vom 10.12.2026 (Issue #267): Die App meldet den Stand der Gewohnheiten zurück, vor S14. Keine Produktfrage offen.

## Ziel vor Ticket

- **Bereich:** Gewohnheiten. **Baustein:** Rückweg (Abschrift der App, Rückblick für Claude).
- **Was es gibt:** Der Dienst nimmt `challenges` und `trackers` in der Abschrift an und zeigt Stufenpläne im Rückblick. Für Meditation und Workout ist der Rückweg fertig.
- **Echter Unterschied:** Die App sendet beide Listen nie, und für Antworten auf Karten fehlt im Vertrag der Platz. Weder Kosmetik noch Einzelfall.

## Purpose

Beantwortet Henning eine Karte, füllt einen Zähler oder schließt einen Tag eines Stufenplans ab, steht das kurz danach ohne Zutun im Rückblick, den Claude am Dienst liest: Antwort je Tag, Notiz der Karte, Stand der Woche, Stand und Abschluss des Stufenplans.

## Source

- App: `Meditationstimer iOS/Models/TranscriptBuilder.swift`, `Meditationstimer iOS/Claude/ClaudeSync.swift`, `Meditationstimer iOS/Meditationstimer_iOSApp.swift` (Auslöser), `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` (`submitCard`, `submitInline`), `Meditationstimer iOS/Tabs/TrackerTab.swift` (`reloadSources`, `reloadWeekSources`, `goalTracker`), `Services/TrackerManager.swift` (`logEntry`), `Services/ChallengeProgress.swift`
- Dienst: `server/src/transcripts.ts`, `server/src/history.ts`, `server/src/oauth-consent.ts`
- Vertrag: `Contracts/transcript/transcript-v2.schema.json`, `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`, `openspec/specs/integrations/claude-rueckblick.md`, `openspec/specs/integrations/claude-gewohnheit-stufenplan.md`

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine (stützt sich auf ADR 0002)
- **Gewählt:** Fassung 2 der Abschrift wird um freiwillige Felder ergänzt. Alle Gewohnheiten gehen als Baustein mit (Kennung, Name, Art), Antworten nur bei Gewohnheiten von Claude. Ein zentraler Auslöser statt Aufrufe an jeder Schreibstelle.
- **Alternativen (verworfen):** Fassung 3 (zweiter Prüfweg ohne Nutzen, weil nichts wegfällt); eigenes Feld für den Ortstag (bräuchte einen Umbau der Datenbank-Prüfung am Dienst); Aufruf an jeder Schreibstelle (leicht zu vergessen). Aufgehoben wird die Festlegung aus Konzept Abschnitt 7 „Tracker in der Abschrift tragen nie Einträge“, und zwar nur für Gewohnheiten von Claude (PO-Entscheidung 10.12.2026).
- **Regeln vor Modell:** rein regelbasiert, kein Modell beteiligt.

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| `ChallengeProgress`, `ChallengeSource`, `WeekRhythm` | module | Tagesstatus, Ziel-Tage, Wochenstand; nur nutzen |
| `Tracker.successDays`, `effectiveDayAssignment` | module | Tagesregel und Tagesgrenze je Gewohnheit |
| `AppClock.now` | module | feste Uhr aus #229 |
| `SessionDiary.didChange` | module | Auslöser nach einer Sitzung |
| `KettenprobeUITestCase`, `Scripts/kettenprobe.sh`, `server/test/kettendienst.ts` | test | nur nutzen |

## Grenzen (Tabu)

- `LeanHealthTimerUITests/Kettenprobe*.swift` (Bestand) und `Scripts/kettenprobe.sh` gehören der Sitzung zu #261/#262: hier nur neue eigene Dateien mit eigener Testklasse, kein Umbau. Einzige Ausnahme (Auftrag des Tech Lead): die feste Testzahl aus AC-17 in `Scripts/kettenprobe.sh`.
- Kein `uitest-claude-apply` in der Kettenprobe. Hennings Geräte tabu.
- Vor jedem Bau- oder Simulatorlauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, danach lösen; `Scripts/kettenprobe.sh` nimmt sie selbst.
- Nicht Teil: neue Oberflächen, neue Antwortarten, Erinnerungen in der Abschrift, #241.

## Vertrag: Ergänzung der Abschrift Fassung 2

**Tracker** (`trackers`, höchstens 50):

| Feld | Regel |
|---|---|
| `mode` / `card` | genau eines von beiden; `card` nur bei `origin: claude` |
| `card` | `text`, `answer {type: scale, note oder auto, goal?}`, dazu `rhythm? {unit, times}`, `fulfilled? {rule, value?}`; Werte wie im Lieferformat |
| `progress` | nur bei `origin: claude`: `days` (höchstens 90) und `week?` |
| `progress.days[]` | `date`, `fulfilled` (ja/nein), dazu je nach Art genau das Folgende |
| `progress.week` | nur bei `rhythm`: `start` (erster Tag der Woche auf dem iPhone), `met`, `of`; `met` höchstens `of` |

| Art | Wert je Tag | Welche Tage |
|---|---|---|
| Karte Skala | `value` 1 bis 5, `note?` | Tage mit Antwort |
| Karte Notiz | `note?` | Tage mit Antwort |
| Karte, die sich selbst füllt | kein Wert | Tage, an denen das Ziel erreicht wurde |
| Zähler | `value` = Tagessumme, ab 0 | Tage mit Eintrag |
| Ja/Nein | kein Wert | Tage mit Eintrag |
| Stufen | `level` = Name der letzten Stufe des Tages | Tage mit Eintrag |
| Wahrnehmen | `value` = Zahl der Einträge | Tage mit Eintrag |
| Vermeiden | `value` = Zahl der Einträge, 0 = gelungen | jeder Tag ab Ankunft der Gewohnheit |

Tage sind aufsteigend, eindeutig, höchstens 90 Tage alt. `fulfilled` folgt derselben Regel, nach der die App den Tag wertet. Eine Notiz gibt es nur bei Karten.

**Stufenpläne** (`challenges`, höchstens 20): Form wie heute. Ein Impuls darf zusätzlich `kind: question` tragen; die Frage steht dann in `text`, `question` ist daneben verboten. Ziel-Stufen melden nur Summen `goals {stage, met, of}`; `of` = vergangene Tage der Stufe einschließlich heute.

**Datum:** Ein Tag darf höchstens einen Tag nach dem UTC-Tag von `generatedAt` liegen (kurz nach Mitternacht ist in Deutschland schon der nächste Tag). „Heute“ ist am Dienst der spätere von UTC-Tag und letztem gemeldetem Tag.

**Gelöschtes Ziel:** Zeigt ein Stufenplan auf eine Gewohnheit, die es in der App nicht mehr gibt, bleibt die Abschrift gültig.

## Rückblick (`history`)

- Neu `trackers`: nur Gewohnheiten von Claude mit `id`, `name`, `text` (bei Karten), `mode` oder `answer`, `rhythm?`, `days` im abgefragten Zeitraum, `week?`. Ohne `trackers` in der Abschrift eine leere Liste.
- `challenges` bekommt `completed`: wahr, sobald der letzte Tag erledigt oder vorbei ist. Notizen zu Fragen nennen die Frage.

## Sichtbarer Text (Zustimmungsseite des Dienstes)

Die Seite sagt heute „Tracker-Einträge, Stimmung, Notizen … kann … nicht lesen“. Das stimmt danach nicht mehr. Neu, wörtlich:

- Zusätzlicher Punkt unter „kann in deinem Namen“: „deine Gewohnheiten lesen: Name, Symbol, Art und Einstellungen; bei Gewohnheiten und Stufenplänen, die ${who} geliefert hat, auch deine Antworten, Notizen und den Stand“
- Unter „Nicht möglich“: „Einträge in deinen eigenen Gewohnheiten, deine Stimmung und Daten aus Apple Health kann ${who} nicht lesen.“

## Acceptance Criteria

AC-1 bis AC-10 tragen die Nummern aus dem Issue; AC-11 bis AC-16 sind aus der Analyse ergänzt, AC-17 und AC-18 aus der Gegenprüfung von D1 (dort N2 und N3; N3 heißt beim Tech Lead „AC-15“). (D1, D2, D3 = Durchgang, in dem das Kriterium erfüllt wird.)

- **AC-1:** (Abschrift, D1 und D3) GIVEN Gewohnheiten und Stufenpläne von Claude in der App WHEN die App ihre Abschrift baut THEN enthält sie je Gewohnheit Kennung, Name, Herkunft und die Tage nach der Tabelle oben, je Stufenplan Stufen, Starttag, Tagesstatus und Notizen, für Ziel-Stufen und Wochenrhythmus „x von y“; die von der App erzeugten Beispieldateien bestehen die Prüfung des Dienstes, und der Dienst prüft jede neue Regel mit je einem gültigen und einem ungültigen Beispiel.
- **AC-2:** (jede Antwortart, D1 und D3) GIVEN die im Liefer-Schema erlaubten Arten (Skala, Notiz, selbstfüllend, Zähler, Ja/Nein, Stufen, Wahrnehmen, Vermeiden, Impuls, Frage, Ziel) WHEN die Vollständigkeitsprüfung läuft THEN gibt es je Art ein Paar aus Lieferung, Antwort, erwartetem Ausschnitt der Abschrift und erwarteter Zeile im Rückblick, gelesen von App-Test und Dienst-Test; die Liste der Arten kommt aus `felder.json` und dem Liefer-Schema, eine neue Art ohne Paar macht die Prüfung rot.
- **AC-3:** (Kette, D1 und D3) GIVEN der lokal gestartete echte Dienst WHEN Claude über das Werkzeug eine Karte liefert, die App sie abholt und sie in der App beantwortet wird THEN zeigt `history` genau diese Antwort mit Notiz; ebenso zeigt `history` nach drei beantworteten Tagen einer Woche 3 von 3 (D1) und bei einem Stufenplan nach dem letzten Tag alle Tage und `completed` wahr (D3).
- **AC-4:** (Auslöser, D2) GIVEN die App ist geöffnet und angemeldet WHEN eine Karte beantwortet, ein Zähler oder eine Stufe eingetragen oder eine Sitzung beendet wird THEN steht der Eintrag ohne Neustart und ohne Wechsel in den Hintergrund am Dienst, belegt durch Abfrage mit Frist von 30 Sekunden.
- **AC-5:** (Zurücknehmen und Ändern, D1) GIVEN eine beantwortete Gewohnheit von Claude WHEN Claude sie zurücknimmt THEN fehlen ihr Eintrag und ihre Antworten in der nächsten Abschrift und im Rückblick, die Gewohnheit selbst bleibt in der App und geht als eigener Baustein ohne Antworten mit; WHEN Claude sie stattdessen ändert THEN bleiben alle bisherigen Tage erhalten und der neue Name steht dabei.
- **AC-6:** (nur Antworten auf Claudes Gewohnheiten, D1) GIVEN eigene und eingebaute Gewohnheiten mit Einträgen WHEN die App ihre Abschrift baut THEN stehen dort nur Kennung, Name, Symbol, Art und Einstellungen, nie Einträge; der Dienst lehnt `card` oder `progress` an `own` und `builtin` ab; die versteckten Hilfs-Gewohnheiten der Stufenpläne tauchen nie auf. Begründung: gleiche Regel wie bei Programmen und Meditationen, und Claude braucht die Kennung, um ein Ziel darauf zu setzen.
- **AC-7:** (ältere App und Grenzen, D1) GIVEN eine Abschrift ohne `trackers` und `challenges` WHEN sie am Dienst ankommt THEN wird sie angenommen und alle Antworten bleiben wie bisher, mit leerer Liste `trackers` im Rückblick; mehr als 50 Gewohnheiten, 20 Stufenpläne oder 90 Tage lehnt der Dienst ab, und jede Ablehnung nennt nur den Pfad, nie den Inhalt.
- **AC-8:** (Datum, D1) GIVEN die feste Uhr der App steht auf einem anderen Tag als die echte WHEN eine Karte, ein Stufenplan-Tag oder ein Zähler beantwortet wird THEN tragen Eintrag, Abschrift und Rückblick den Tag der festen Uhr; bei Gewohnheiten mit eigenem Tagesbeginn gehört ein Eintrag vor dieser Stunde zum Vortag.
- **AC-9:** (kein Falsch-Grün, D1 bis D3) GIVEN jede Kette aus AC-3 bis AC-5 WHEN derselbe Vergleich gegen einen absichtlich falschen Erwartungswert läuft THEN schlägt er nachweislich fehl; die Läufe haben keine stille Wiederholung, melden eine feste Testzahl ohne Übersprungene, und die Protokolle des letzten grünen Laufs liegen unter `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/`.
- **AC-10:** (Datenschutz, D1 und D3) GIVEN Einträge mit Auslöser, Ort, Uhrzeit und Notiz an einer Gewohnheit, die keine Karte ist, sowie Minuten aus Health WHEN die App ihre Abschrift baut THEN kommt nichts davon darin vor; hinaus geht nur, was im Abschnitt „Was hinausgeht“ steht, und die Zustimmungsseite sagt das wörtlich wie oben.
- **AC-11:** (eine Einzelheit verdirbt nie alles, D1 und D3) GIVEN ein Name, Symbol, eine Stufe oder ein Stufenplan, den der Dienst ablehnen würde WHEN die App ihre Abschrift baut THEN bereinigt sie diese Einzelheit, ersetzt ein unzulässiges Symbol durch ein neutrales oder lässt nur diesen Eintrag weg; die Abschrift bleibt gültig und Meditation und Workout kommen an.
- **AC-12:** (Größe, D1) GIVEN der größtmögliche Inhalt (50 Gewohnheiten, je 90 Tage mit längster Notiz, dazu 1000 Sitzungen) WHEN die App ihre Abschrift baut THEN bleibt sie unter der Grenze des Dienstes von 256 KiB, indem sie das Tagefenster der Gewohnheiten von 90 auf 30, 7 und zuletzt 0 Tage verkürzt; Sitzungen werden dafür nie gekürzt. Reicht auch das nicht, fehlt `trackers` in dieser Abschrift ganz, damit Meditation und Workout ankommen.
- **AC-13:** (nach Mitternacht, D1) GIVEN es ist in Deutschland 00:30 Uhr und der UTC-Tag noch der Vortag WHEN eine Karte beantwortet und die Abschrift gesendet wird THEN nimmt der Dienst sie an, und der Rückblick ohne Zeitraumangabe zeigt die Antwort unter dem deutschen Tag; ein Tag, der zwei Tage nach dem UTC-Tag liegt, wird abgelehnt.
- **AC-14:** (kein verlorener Durchlauf, D2) GIVEN ein Abgleich läuft gerade WHEN in dieser Zeit mehrere Antworten gespeichert werden THEN folgt genau ein weiterer Durchlauf mit allen Antworten; zwei Abschriften in derselben Sekunde tragen aufsteigende Zeitpunkte, sodass der Dienst die spätere nicht verwirft; ein Durchlauf ohne neue Lieferung löst keinen weiteren aus.
- **AC-15:** (antworten und App sofort verlassen, D2) GIVEN eine Antwort wird gegeben WHEN die App unmittelbar danach in den Hintergrund geht THEN fordert sie Hintergrundzeit an und die Antwort steht ohne erneutes Öffnen am Dienst.
- **AC-16:** (Health nicht lesbar, D3) GIVEN die Minuten aus Health lassen sich nicht lesen WHEN die App ihre Abschrift baut THEN fehlen die betroffenen Summen und der Wochenstand dieser Karte, statt 0 zu melden; alles Übrige kommt an.
- **AC-17:** (feste Testzahl, D2) GIVEN eine ganze Testklasse mit hinterlegtem Soll in `Scripts/kettenprobe.sh` (Rückweg-Klasse) WHEN der Lauf mehr oder weniger Tests ausführt als das Soll THEN endet er rot und nennt Soll und Ist, auch wenn alle gelaufenen Tests grün sind; Klassen ohne hinterlegtes Soll und Einzeltests werden gewertet wie bisher.
- **AC-18:** (Ablehnung reißt nichts mit, D2) GIVEN der Dienst lehnt eine Abschrift mit `trackers` mit 400 ab WHEN der Abgleich läuft THEN sendet die App im selben Durchlauf genau einmal dieselbe Abschrift ohne `trackers` nach, sodass Meditation und Workout ankommen; ins Protokoll kommt nur Status und Grund, nie Inhalt; wird auch die zweite abgelehnt oder trägt die erste keine `trackers`, endet der Durchlauf ohne weiteren Versuch, und andere Fehler (401, 5xx, kein Netz) lösen kein Nachsenden aus.

## Was hinausgeht (AC-10)

- **Alle Gewohnheiten:** Kennung, Name, Symbol, Art, Einstellungen (Tagesziel, Stufen, Joker, Tagesbeginn).
- **Nur von Claude zusätzlich:** Kartentext und Regel, je Tag Antwort, Stufe oder Zahl, Notiz der Karte, Wochenstand; bei Stufenplänen Tagesstatus, Notizen und Summen.
- **Nie:** Minuten aus Health, Uhrzeit eines Eintrags, Auslöser, Ort, Notizen an Nicht-Karten, Einträge eigener Gewohnheiten, Stimmung.

## Scope

Drei Durchgänge, je Durchgang ein eigener Workflow-Lauf mit höchstens 250 Zeilen App-Code. #267 schließt erst nach dem dritten.

| Durchgang | Inhalt | App-Code (Schätzung) |
|---|---|---|
| D1 | Vertrag, Prüfung, Rückblick und Zustimmungstext vollständig (auch für Stufenpläne); App sendet Gewohnheiten mit Antworten und Wochenstand (Skala, Notiz, Zähler, Ja/Nein, Stufen, Wahrnehmen, Vermeiden), Uhr, Größengrenze; Kettenprobe Karte, 3 von 3, Zurücknehmen, Ändern | 5 Dateien, ca. 230 |
| D2 | Auslöser nach Antwort und Sitzung, Folgedurchlauf, Hintergrundzeit, aufsteigende Zeit, Nachsenden ohne `trackers`; feste Testzahl der Kettenprobe; Kettenprobe ohne Neustart | 3 Dateien, ca. 115 |
| D3 | Stufenpläne, Ziel-Stufen, selbstfüllende Karten (Laden der Quellen gemeinsam mit dem Reiter), zweiter Anstoß nach dem Schreiben nach Health; Kettenprobe bis zum letzten Tag | 4 Dateien, ca. 230 |

### Affected Files (App-Code)

| File | Change Type | Description |
|------|-------------|-------------|
| `Meditationstimer iOS/Models/HabitTranscript.swift` | CREATE | Gewohnheiten und Stufenpläne der Abschrift, rein (D1, D3) |
| `Meditationstimer iOS/Models/TranscriptBuilder.swift` | MODIFY | neue Listen einhängen, Größengrenze, Hilfen teilen (D1) |
| `Meditationstimer iOS/Claude/ClaudeSync.swift` | MODIFY | Gewohnheiten lesen (D1), aufsteigende Zeit, Nachsenden ohne `trackers` (D2), Quellen (D3) |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY | `AppClock.now` statt echter Zeit (D1) |
| `Services/TrackerManager.swift` | MODIFY | Standardzeitpunkt aus `AppClock.now` (D1) |
| `Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift` | CREATE | ein Beobachter, Sammelpause, Folgedurchlauf, Hintergrundzeit (D2) |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY | Auslöser verdrahten, Uhr übergeben (D1, D2) |
| `Meditationstimer iOS/Services/HabitSourceLoader.swift` | CREATE | Minuten und Ziel-Gewohnheiten laden, aus dem Reiter herausgezogen (D3) |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY | nutzt den gemeinsamen Lader (D3) |

### Affected Files (Dienst, Vertrag, Tests; zählen nicht zur App-Grenze)

| File | Change Type | Description |
|------|-------------|-------------|
| `Contracts/transcript/transcript-v2.schema.json` | MODIFY | `card`, `progress` an Trackern, `kind` an Impulsen |
| `Contracts/transcript/v2/valid`, `Contracts/transcript/v2/invalid` | MODIFY | Beispiele je Regel; `goal-tracker-unknown` wird gültig; `tracker-entries` und `tracker-note` bleiben ungültig |
| `Contracts/transcript/rueckweg/` | CREATE | ein Paar je Art (AC-2) |
| `server/src/transcripts.ts`, `server/src/history.ts`, `server/src/read-tools.ts` | MODIFY | Regeln, `trackers`, `completed`, „heute“ |
| `server/src/oauth-consent.ts` | MODIFY | Text wie oben |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`, `DOCS/vertrag/wirkungstabelle.md`, `DOCS/konzept-claude-verbindung.md`, `openspec/specs/integrations/claude-rueckblick.md`, `openspec/specs/integrations/claude-gewohnheit-stufenplan.md` | MODIFY | Vertrag und Konzept im selben Änderungssatz |
| `LeanHealthTimerTests/HabitTranscriptTests.swift`, `server/test/rueckweg.test.ts` | CREATE | Paare, Vollständigkeit, Grenzen |
| `LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift` | CREATE | eigene Kettenprobe-Klasse auf `KettenprobeUITestCase` |
| `LeanHealthTimerTests/ClaudeSyncTriggerTests.swift`, `LeanHealthTimerTests/ClaudeSyncTests.swift` | CREATE / MODIFY | Auslöser, aufsteigende Zeit, Nachsenden (D2) |
| `Scripts/kettenprobe.sh`, `Tests/release/test-kettenprobe-auswertung.sh` | MODIFY | feste Testzahl je Klasse (D2, AC-17) |

### Estimated Changes

App-Code rund 560 Zeilen in drei Durchgängen, Dienst rund 120 Zeilen, je Durchgang höchstens 250 Zeilen App-Code.

## Implementation Details

1. **Reihenfolge:** Vertrag und Beispiele → Dienst → App. Ausgeliefert wird je Durchgang zuerst der Dienst, dann die App; der Dienst nimmt danach alte und neue Abschriften an.
2. **Auswahl bei mehr als 50 Gewohnheiten:** von Claude, dann Ziel-Gewohnheiten von Stufenplänen, dann NoAlc, dann der Rest in Anzeigereihenfolge.
3. **Symbole:** Die App kennt auch Symbolnamen und Ziffern, die der Vertrag verbietet. Dann ein neutrales Ersatzsymbol.
4. **Auslöser (D2):** Speichern in der Gewohnheiten-Datenbank und Ende einer Sitzung stoßen nach kurzer Sammelpause einen Abgleich an. `logEntry` speichert nicht selbst: Für Zähler und Stufen muss die Kettenprobe belegen, dass das selbsttätige Speichern den Auslöser erreicht; sonst wird an den drei bis vier Schreibstellen ausdrücklich gespeichert. Die Meldung am Sitzungsende kommt vor dem Schreiben nach Health; der zweite Anstoß danach gehört zu D3, weil in D2 nichts in der Abschrift von Health abhängt.
   - Der Auslöser ist der einzige Weg, auf dem die App einen Abgleich anstößt, auch beim Start und bei der Rückkehr in den Vordergrund. Er beobachtet `ModelContext.didSave` (nur der eigene Container) und `SessionDiary.didChange`. Anstöße während Sammelpause oder Durchlauf setzen nur einen Merker, danach folgt genau ein weiterer Durchlauf.
   - Hintergrundzeit wird beim Anstoß angefordert, nicht erst beim Wechsel; zu jedem Begin genau ein Ende, auch wenn das System die Zeit vorher beendet. Beim Wechsel in den Hintergrund wird Offenes sofort gespeichert, damit auch ein Zähler oder eine Stufe den Auslöser noch erreicht.
   - `generatedAt` ist die App-Uhr, mindestens aber eine Sekunde nach der zuletzt gesendeten Abschrift. Liegt diese mehr als eine Minute in der Zukunft (verstellte Uhr), gilt die App-Uhr. Der gemerkte Sendezeitpunkt für den Überschreibschutz (`lastSnapshotAt`) bleibt die echte App-Uhr.
5. **Stufen zurückbauen (D3):** aus `impulses` und `stageDays`. Passen beide nicht zusammen, entfällt genau dieser Stufenplan.
6. **Testmodus:** Ohne `uitest-service` bleibt der Abgleich in Tests still wie heute; auch der neue Auslöser.
7. **Kettenprobe mit mehreren Tagen:** je Tag ein App-Start mit `uitest-now`, gleicher Speicher (`uitest-disk-store`), kein Reset dazwischen.

## Test Plan

Lieferprobe zuerst: Der erste rote Test ist je Durchgang die Kettenprobe mit einem Inhalt, den es vorher nie gab.

### Automated Tests (TDD RED)

- [ ] Kettenprobe D1 (AC-3, AC-8, AC-9): GIVEN neue Karte über das Werkzeug WHEN an drei Tagen einer Woche beantwortet THEN zeigt `history` drei Tage mit Werten, Notiz und 3 von 3; Gegenprobe mit falschem Wert scheitert.
- [ ] Kettenprobe D1 (AC-5): GIVEN beantwortete Karte WHEN geändert, danach zurückgenommen THEN Verlauf erhalten, danach nicht mehr im Rückblick.
- [ ] Kettenprobe D2 (AC-4, AC-14, AC-15): GIVEN geöffnete App WHEN Karte, Zähler, Stufe, Sitzung und „antworten und verlassen“ THEN Stand am Dienst innerhalb der Frist ohne Neustart.
- [ ] App-Unit D2 (AC-15): GIVEN gezählte Begin- und Ende-Aufrufe WHEN Anstoß, Durchlauf und vorzeitiges Ablaufen THEN je Begin genau ein Ende; ohne vorzeitiges Ablaufen kommt es erst nach dem letzten Durchlauf.
- [ ] App-Unit D2 (AC-18): GIVEN ein Dienst, der `trackers` mit 400 ablehnt WHEN abgeglichen wird THEN genau zwei Sendungen, die zweite ohne `trackers` und sonst gleich; bei 401, 5xx und ohne Netz genau eine.
- [ ] Skriptprüfung D2 (AC-17): GIVEN grüne Beispielprotokolle mit zu wenigen, genau richtigen und zu vielen Tests WHEN ausgewertet THEN nur die richtige Zahl besteht.
- [ ] Kettenprobe D3 (AC-3): GIVEN Stufenplan mit Impuls-, Frage- und Ziel-Tagen WHEN bis zum letzten Tag erledigt THEN alle Tage, Notizen, Summen und `completed` im Rückblick.
- [ ] App-Unit (AC-1, AC-2, AC-6, AC-10, AC-11, AC-12, AC-16): GIVEN Paare je Art und Grenzfälle WHEN die Abschrift gebaut wird THEN entspricht sie Feld für Feld der Erwartung; erzeugte Dateien werden vom Dienst-Test geprüft.
- [ ] App-Unit (AC-14): GIVEN laufender Abgleich WHEN drei Anstöße kommen THEN genau ein weiterer Durchlauf und aufsteigende Zeitpunkte.
- [ ] Dienst (AC-1, AC-2, AC-6, AC-7, AC-13): GIVEN gültige und ungültige Beispiele WHEN geprüft und im Rückblick gelesen THEN erwartete Zeile bzw. Ablehnung nur mit Pfad.
- [ ] Dienst (AC-10): GIVEN Zustimmungsseite THEN enthält sie die neuen Sätze wörtlich und den alten Satz nicht mehr.

## Definition of Done

- AC-1 bis AC-18 belegt durch Tests, je Durchgang zuerst rot, dann grün; Testzahl fest, keine Übersprungenen, keine stille Wiederholung.
- Prüfung des Vertrags (`Scripts/test-vertrag.sh`), Wirkungstabelle, alle Unit- und Dienst-Tests und die eigene Kettenprobe grün; die Kettenproben zu Meditation und Workout bleiben grün.
- Je Durchgang ist der Dienst ausgeliefert und geprüft, bevor die App auf main geht.
- Vertrag, Konzept und Zustimmungstext sind im selben Änderungssatz angepasst; Protokolle und Video der letzten grünen Kette liegen im Repo und sind im Issue eingebettet.
- #267 wird erst nach D3 mit Belegen je Kriterium geschlossen.

## Expected Behavior

- **Input:** Antworten in der App auf Gewohnheiten und Stufenpläne von Claude.
- **Output:** Abschrift mit `trackers` und `challenges`; `history` zeigt beides.
- **Side effects:** mehr Abgleiche (nach Antworten und Sitzungen statt nur beim Öffnen). Keine neue Berechtigung, keine neuen Einstellungen, keine neue Abhängigkeit, keine Änderung der Tracker-Datenbank.

## Known Limitations

- Wer Claude schon verbunden hat, sieht die geänderte Zustimmungsseite erst bei einer neuen Verbindung.
- Bei sehr vielen Antworten kann der Rückblick weniger als 90 Tage zeigen (AC-12).
- Wochenstände vergangener Wochen werden nicht eigens gemeldet; sie ergeben sich aus den Tagen.
- Bis D3 fehlen Stufenpläne und selbstfüllende Karten im Rückblick; bis D2 kommt der Stand erst beim nächsten Öffnen an.

## Changelog

- 2026-12-10: erstellt
- 2026-12-10: nach der unabhängigen Prüfung D1: Zustimmungstext nennt auch Symbol und Einstellungen (die App sendet sie), letzte Stufe der Größengrenze ergänzt
- 2026-12-10: für D2 fortgeschrieben: AC-17 (feste Testzahl) und AC-18 (Nachsenden ohne `trackers`) aus der Gegenprüfung von D1; Auslöser genauer beschrieben; zweiter Anstoß nach Health nach D3 verschoben
