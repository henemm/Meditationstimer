---
entity_id: feature-267-rueckmeldung-gewohnheiten
type: feature
created: 2026-12-10
updated: 2026-12-11
status: draft
workflow: feat-267-d4-selbstfuellend
issue: 267
epic: 160
step: S13e (fünf Durchgänge)
---

# S13e: Die App meldet den Stand der Gewohnheiten an Claude zurück (#267, Epic #160)

Von Claude lieferbar: ja, unverändert (Karten, Zähler, Stufenpläne gibt es). Neu ist nur der Rückweg: Claude sieht, was aus den eigenen Lieferungen wurde. In der App ändert sich nichts Sichtbares.

Grundlage: `DOCS/context/feat-267-rueckmeldung-gewohnheiten.md`, Abschnitt Analysis; dort gilt „Nach der Gegenprüfung“ samt den drei Schnitten vor dem Text darüber. Für D3 gilt der Abschnitt Analysis in `DOCS/context/feat-267-d3-stufenplaene.md`, für D4 `DOCS/context/feat-267-d4-selbstfuellend.md`, für D5 der Abschnitt Analysis in `DOCS/context/feat-267-d5-abgebrochen.md` (Grundlage: „Entwurf AC-23 (D5)“ in der Datei zu D4).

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
| Karte, die sich selbst füllt | kein Wert | Tage ab Ankunft der Karte, an denen das Ziel erreicht wurde |
| Zähler | `value` = Tagessumme, ab 0 | Tage mit Eintrag |
| Ja/Nein | kein Wert | Tage mit Eintrag |
| Stufen | `level` = Name der letzten Stufe des Tages | Tage mit Eintrag |
| Wahrnehmen | `value` = Zahl der Einträge | Tage mit Eintrag |
| Vermeiden | `value` = Zahl der Einträge, 0 = gelungen | jeder Tag ab Ankunft der Gewohnheit |

Tage sind aufsteigend, eindeutig, höchstens 90 Tage alt. `fulfilled` folgt derselben Regel, nach der die App den Tag wertet. Eine Notiz gibt es nur bei Karten.

**Stufenpläne** (`challenges`, höchstens 20): Form wie heute. Ein Impuls darf zusätzlich `kind: question` tragen; die Frage steht dann in `text`, `question` ist daneben verboten. Ziel-Stufen melden nur Summen `goals {stage, met, of}`; `of` = vergangene Tage der Stufe einschließlich heute, `met` = genau die Tage, die der Reiter als erfüllt zeigt. Eine noch nicht begonnene Stufe hat keinen Eintrag, eine nicht lesbare auch nicht (AC-16).

**Beendeter Stufenplan** (`ended`, freiwillig, D5): Tag, an dem der Plan vor seinem Ende beendet wurde (AC-23). Höchstens der UTC-Tag von `generatedAt` + 1; `progress` steht auf dem Stand dieses Tages.

**Vermerk bei Kürzung** (`shortened`, freiwillig, D3): steht nur da, wenn der Abschrift etwas fehlt, und hat mindestens eines der beiden Felder.

| Feld | Regel |
|---|---|
| `trackersFrom` | Datum; ab diesem Tag sind die Antworten der Gewohnheiten vollständig. Nur zusammen mit `trackers`, höchstens der UTC-Tag von `generatedAt` + 1 |
| `omitted` | Liste ohne Doppelte aus `trackerDays` (Gewohnheiten da, aber ganz ohne Tage), `trackers` (alle Gewohnheiten fehlen), `challenges` (alle Stufenpläne fehlen) |

Was als fehlend genannt ist, darf nicht zugleich in der Abschrift stehen: `trackers` in `omitted` schließt die Liste `trackers`, `trackerDays` und `trackersFrom` aus, `trackerDays` schließt `trackersFrom` aus, `challenges` schließt die Liste `challenges` aus.

**Datum:** Ein Tag darf höchstens einen Tag nach dem UTC-Tag von `generatedAt` liegen (kurz nach Mitternacht ist in Deutschland schon der nächste Tag). „Heute“ ist am Dienst der spätere von UTC-Tag und letztem gemeldetem Tag.

**Gelöschtes Ziel:** Zeigt ein Stufenplan auf eine Gewohnheit, die es in der App nicht mehr gibt, bleibt die Abschrift gültig.

## Rückblick (`history`)

- Neu `trackers`: nur Gewohnheiten von Claude mit `id`, `name`, `text` (bei Karten), `mode` oder `answer`, `rhythm?`, `days` im abgefragten Zeitraum, `week?`. Ohne `trackers` in der Abschrift eine leere Liste.
- `challenges` bekommt `completed`: wahr, sobald der letzte Tag erledigt oder vorbei ist. Notizen zu Fragen nennen die Frage.
- Neu `shortened` (D3): unverändert aus der Abschrift; fehlt es dort, fehlt es auch hier. Die Beschreibung des Werkzeugs sagt Claude, was es bedeutet: Tage davor sind unbekannt, nicht unerledigt.
- Hat eine Gewohnheit in der Abschrift kein `progress`, fehlt `days` in ihrer Zeile (D3), statt als leere Liste wie „nichts getan“ auszusehen.

- `challenges` bekommt `goalsMissing` (D4), nur wenn eine Ziel-Stufe keinen Eintrag in `goals` hat: je Stufe `stage` und `reason`. `notStarted`, wenn ihr erster Tag nach dem „heute“ des Dienstes liegt, sonst `unknown` (Minuten nicht lesbar oder Ziel-Gewohnheit gelöscht). `goals` bleibt, wie es ist.
- `challenges` bekommt `ended` (D5), unverändert aus der Abschrift; `completed` rechnet dann mit diesem Tag statt mit „heute“.
- Die Beschreibung des Werkzeugs erklärt `goals` (D4): `stage` zählt ab 0, `of` sind die vergangenen Tage der Stufe mit heute, `goalsMissing` heißt „noch nicht dran“ oder „unbekannt“, nie „nicht geschafft“; ab D5 auch `ended`.

## Sichtbarer Text (Zustimmungsseite des Dienstes)

Die Seite sagt heute „Tracker-Einträge, Stimmung, Notizen … kann … nicht lesen“. Das stimmt danach nicht mehr. Neu, wörtlich:

- Zusätzlicher Punkt unter „kann in deinem Namen“: „deine Gewohnheiten lesen: Name, Symbol, Art und Einstellungen; bei Gewohnheiten und Stufenplänen, die ${who} geliefert hat, auch deine Antworten, Notizen und den Stand“
- Unter „Nicht möglich“: „Einträge in deinen eigenen Gewohnheiten, deine Stimmung und Daten aus Apple Health kann ${who} nicht lesen.“

## Acceptance Criteria

AC-1 bis AC-10 tragen die Nummern aus dem Issue; AC-11 bis AC-16 sind aus der Analyse ergänzt, AC-17 und AC-18 aus der Gegenprüfung von D1 (dort N2 und N3; N3 heißt beim Tech Lead „AC-15“), AC-19 und AC-20 aus der von D2 (beim Tech Lead „AC-16 neu“ und „AC-17 neu“), AC-23 bis AC-26 aus der von D3 (AC-23, AC-24 und AC-25 heißen beim Tech Lead „AC-18“, „AC-19“ und „AC-22“). (D1 bis D5 = Durchgang, in dem das Kriterium erfüllt wird.)

- **AC-1:** (Abschrift, D1 und D3, selbstfüllende Karten D4) GIVEN Gewohnheiten und Stufenpläne von Claude in der App WHEN die App ihre Abschrift baut THEN enthält sie je Gewohnheit Kennung, Name, Herkunft und die Tage nach der Tabelle oben, je Stufenplan Stufen, Starttag, Tagesstatus und Notizen, für Ziel-Stufen und Wochenrhythmus „x von y“; die von der App erzeugten Beispieldateien bestehen die Prüfung des Dienstes, und der Dienst prüft jede neue Regel mit je einem gültigen und einem ungültigen Beispiel.
- **AC-2:** (jede Antwortart, D1 und D3, selbstfüllende Karten D4) GIVEN die im Liefer-Schema erlaubten Arten (Skala, Notiz, selbstfüllend, Zähler, Ja/Nein, Stufen, Wahrnehmen, Vermeiden, Impuls, Frage, Ziel) WHEN die Vollständigkeitsprüfung läuft THEN gibt es je Art ein Paar aus Lieferung, Antwort, erwartetem Ausschnitt der Abschrift und erwarteter Zeile im Rückblick, gelesen von App-Test und Dienst-Test; die Liste der Arten kommt aus `felder.json` und dem Liefer-Schema, eine neue Art ohne Paar macht die Prüfung rot.
- **AC-3:** (Kette, D1, D3 und D4) GIVEN der lokal gestartete echte Dienst WHEN Claude über das Werkzeug eine Karte liefert, die App sie abholt und sie in der App beantwortet wird THEN zeigt `history` genau diese Antwort mit Notiz; ebenso zeigt `history` nach drei beantworteten Tagen einer Woche 3 von 3 (D1) und bei einem Stufenplan nach dem letzten Tag alle Tage, Notizen, Summen der Ziel-Stufen und `completed` wahr (D3) und bei einer Karte, die sich selbst füllt, den Tag der Einheit ohne erneutes Öffnen (D4).
- **AC-4:** (Auslöser, D2) GIVEN die App ist geöffnet und angemeldet WHEN eine Karte beantwortet, ein Zähler oder eine Stufe eingetragen oder eine Sitzung beendet wird THEN steht der Eintrag ohne Neustart und ohne Wechsel in den Hintergrund am Dienst, belegt durch Abfrage mit Frist von 30 Sekunden.
- **AC-5:** (Zurücknehmen und Ändern, D1) GIVEN eine beantwortete Gewohnheit von Claude WHEN Claude sie zurücknimmt THEN fehlen ihr Eintrag und ihre Antworten in der nächsten Abschrift und im Rückblick, die Gewohnheit selbst bleibt in der App und geht als eigener Baustein ohne Antworten mit; WHEN Claude sie stattdessen ändert THEN bleiben alle bisherigen Tage erhalten und der neue Name steht dabei.
- **AC-6:** (nur Antworten auf Claudes Gewohnheiten, D1) GIVEN eigene und eingebaute Gewohnheiten mit Einträgen WHEN die App ihre Abschrift baut THEN stehen dort nur Kennung, Name, Symbol, Art und Einstellungen, nie Einträge; der Dienst lehnt `card` oder `progress` an `own` und `builtin` ab; die versteckten Hilfs-Gewohnheiten der Stufenpläne tauchen nie auf. Begründung: gleiche Regel wie bei Programmen und Meditationen, und Claude braucht die Kennung, um ein Ziel darauf zu setzen.
- **AC-7:** (ältere App und Grenzen, D1) GIVEN eine Abschrift ohne `trackers` und `challenges` WHEN sie am Dienst ankommt THEN wird sie angenommen und alle Antworten bleiben wie bisher, mit leerer Liste `trackers` im Rückblick; mehr als 50 Gewohnheiten, 20 Stufenpläne oder 90 Tage lehnt der Dienst ab, und jede Ablehnung nennt nur den Pfad, nie den Inhalt.
- **AC-8:** (Datum, D1) GIVEN die feste Uhr der App steht auf einem anderen Tag als die echte WHEN eine Karte, ein Stufenplan-Tag oder ein Zähler beantwortet wird THEN tragen Eintrag, Abschrift und Rückblick den Tag der festen Uhr; bei Gewohnheiten mit eigenem Tagesbeginn gehört ein Eintrag vor dieser Stunde zum Vortag.
- **AC-9 (nachgelagert):** (kein Falsch-Grün, D1 bis D5) GIVEN jede Kette aus AC-3 bis AC-5 WHEN derselbe Vergleich gegen einen absichtlich falschen Erwartungswert läuft THEN schlägt er nachweislich fehl; die Läufe haben keine stille Wiederholung, melden eine feste Testzahl ohne Übersprungene, und die Protokolle des letzten grünen Laufs liegen unter `DOCS/artifacts/feat-267-rueckmeldung-gewohnheiten/`. Nach D5 läuft jede Kettenprobe-Klasse (Meditation, Workout, Gewohnheiten, Lesen und Rückweg, soweit vorhanden) einmal auf demselben eingecheckten Stand; je Klasse liegt das Rohprotokoll von App und Dienst mit einer Zeile zum Stand im Repo.
- **AC-10:** (Datenschutz, D1, D3 und D4) GIVEN Einträge mit Auslöser, Ort, Uhrzeit und Notiz an einer Gewohnheit, die keine Karte ist, sowie Minuten aus Health WHEN die App ihre Abschrift baut THEN kommt nichts davon darin vor; hinaus geht nur, was im Abschnitt „Was hinausgeht“ steht, und die Zustimmungsseite sagt das wörtlich wie oben.
- **AC-11:** (eine Einzelheit verdirbt nie alles, D1 und D3) GIVEN ein Name, Symbol, eine Stufe oder ein Stufenplan, den der Dienst ablehnen würde WHEN die App ihre Abschrift baut THEN bereinigt sie diese Einzelheit, ersetzt ein unzulässiges Symbol durch ein neutrales oder lässt nur diesen Eintrag weg; die Abschrift bleibt gültig und Meditation und Workout kommen an.
- **AC-12:** (Größe, D1, Stufenpläne D3) GIVEN der größtmögliche Inhalt (50 Gewohnheiten, je 90 Tage mit längster Notiz, dazu 1000 Sitzungen) WHEN die App ihre Abschrift baut THEN bleibt sie unter der Grenze des Dienstes von 256 KiB, indem sie das Tagefenster der Gewohnheiten von 90 auf 30, 7 und zuletzt 0 Tage verkürzt; Sitzungen werden dafür nie gekürzt. Reicht auch das nicht, fehlen in dieser Abschrift zuerst die Stufenpläne (D3, das Tagefenster beginnt dann wieder bei 90) und zuletzt auch `trackers` ganz, damit Meditation und Workout ankommen.
- **AC-13:** (nach Mitternacht, D1) GIVEN es ist in Deutschland 00:30 Uhr und der UTC-Tag noch der Vortag WHEN eine Karte beantwortet und die Abschrift gesendet wird THEN nimmt der Dienst sie an, und der Rückblick ohne Zeitraumangabe zeigt die Antwort unter dem deutschen Tag; ein Tag, der zwei Tage nach dem UTC-Tag liegt, wird abgelehnt.
- **AC-14:** (kein verlorener Durchlauf, D2) GIVEN ein Abgleich läuft gerade WHEN in dieser Zeit mehrere Antworten gespeichert werden THEN folgt genau ein weiterer Durchlauf mit allen Antworten; zwei Abschriften in derselben Sekunde tragen aufsteigende Zeitpunkte, sodass der Dienst die spätere nicht verwirft; ein Durchlauf ohne neue Lieferung löst keinen weiteren aus.
- **AC-15:** (antworten und App sofort verlassen, D2) GIVEN eine Antwort wird gegeben WHEN die App unmittelbar danach in den Hintergrund geht THEN fordert sie Hintergrundzeit an und die Antwort steht ohne erneutes Öffnen am Dienst.
- **AC-16:** (Health nicht lesbar, D3 und D4) GIVEN die Minuten aus Health lassen sich nicht lesen WHEN die App ihre Abschrift baut THEN fehlt bei Stufenplänen der Eintrag in `goals` für genau die Ziel-Stufen, die an Minuten hängen (D3), und bei einer selbstfüllenden Karte `progress` ganz (D4), statt 0 zu melden; Ziel-Stufen auf eine Gewohnheit und alles Übrige kommen an. Ebenso fehlt der Eintrag, wenn die Ziel-Gewohnheit gelöscht ist. Sind die Minuten lesbar und leer, steht dort 0. Der Reiter zeigt nicht Lesbares weiter wie bisher als offen.
- **AC-17:** (feste Testzahl, D2) GIVEN eine ganze Testklasse mit hinterlegtem Soll in `Scripts/kettenprobe.sh` (Rückweg-Klasse) WHEN der Lauf mehr oder weniger Tests ausführt als das Soll THEN endet er rot und nennt Soll und Ist, auch wenn alle gelaufenen Tests grün sind; Klassen ohne hinterlegtes Soll und Einzeltests werden gewertet wie bisher.
- **AC-18:** (Ablehnung reißt nichts mit, D2, in D3 um Stufenpläne erweitert) GIVEN der Dienst lehnt eine Abschrift mit `trackers` oder `challenges` mit 400 ab WHEN der Abgleich läuft THEN sendet die App im selben Durchlauf genau einmal dieselbe Abschrift ohne beide nach, mit dem Vermerk aus AC-19, alles andere bleibt (auch `reminders`, falls vorhanden), sodass Meditation und Workout ankommen; ins Protokoll kommt nur Status und Grund, nie Inhalt; wird auch die zweite abgelehnt oder trägt die erste keines von beiden, endet der Durchlauf ohne weiteren Versuch, und andere Fehler (401, 5xx, kein Netz) lösen kein Nachsenden aus.
- **AC-19:** (Kürzung sichtbar, D3) GIVEN die App kürzt ihre Abschrift wegen der Größe (AC-12) oder sendet nach einer Ablehnung ohne Gewohnheiten und Stufenpläne nach (AC-18) WHEN die Abschrift ankommt THEN trägt sie den Vermerk `shortened` und `history` zeigt ihn: ab welchem Tag die Antworten vollständig sind, oder was ganz fehlt; eine ungekürzte Abschrift trägt keinen Vermerk. Belegt mit einer von der App erzeugten Goldendatei, die der Dienst-Test prüft, und am Dienst mit je einem gültigen und ungültigen Beispiel je Regel.
- **AC-20:** (Nachholen nach Netzfehler, D4) GIVEN eine Antwort wird ohne Netz gegeben und das Senden scheitert WHEN das Netz wieder da ist und der nächste Anstoß oder das nächste Öffnen kommt THEN steht diese Antwort am Dienst, ohne dass sie erneut gegeben werden muss; dasselbe gilt, wenn die Hintergrundzeit vor dem Senden abgelaufen ist und die App später geöffnet wird.
- **AC-21:** (Anstoß nach Health D4, nach Beenden D5) GIVEN eine geöffnete, angemeldete App WHEN eine Einheit nach Health geschrieben ist, an der eine selbstfüllende Karte oder eine Ziel-Stufe hängt, oder ein Stufenplan beendet wird THEN zeigt der Rückblick binnen 30 Sekunden den neuen Stand, ohne Neustart; ein Durchlauf, der selbst eine Lieferung einspielt, löst dadurch keine Schleife aus.
- **AC-22:** (Reiter unverändert, D3) GIVEN der Reiter und der Rückweg nutzen denselben Lader WHEN Ziel-Stufen und Wochenkarten angezeigt werden THEN zeigt der Reiter dasselbe wie vorher, belegt durch die unveränderten vorhandenen Tests dazu; ohne Ziel auf Minuten (Stufenplan oder Karte) fragt die App Health für den Rückweg nicht ab.
- **AC-23:** (vorzeitig beendet, D5) GIVEN ein begonnener Stufenplan mit erledigten Tagen und Notizen WHEN Henning ihn vor dem letzten Tag beendet THEN zeigt der Rückblick ihn mit `ended` (Tag des Beendens), `completed` falsch und dem bis dahin erreichten Stand, auch an späteren Tagen unverändert, nicht als „nie geliefert“; in der App bleibt er verschwunden wie heute. Liefert Claude denselben Plan neu, zeigt der Rückblick nur den neuen. Belegt mit einer von der App erzeugten Goldendatei, die der Dienst prüft, und in der Kettenprobe.
- **AC-24:** (Rückblick erklärt Ziel-Stufen, D4) GIVEN Stufenpläne mit einer noch nicht begonnenen, einer nicht lesbaren und einer lesbaren Ziel-Stufe WHEN Claude `history` liest THEN steht die lesbare in `goals`, die beiden anderen stehen mit `notStarted` und `unknown` in `goalsMissing`; hat jede Ziel-Stufe eine Summe oder gibt es keine, fehlt `goalsMissing`. Die Beschreibung des Werkzeugs erklärt `goals`, `stage` ab 0 und beide Gründe; ein Test prüft den Wortlaut.
- **AC-25:** (gekürzte Abschrift der App am Dienst, D4) GIVEN zwei von der App gebaute, wegen der Größe gekürzte Abschriften, eine mit `trackersFrom`, eine mit `omitted` `trackerDays` WHEN sie über die echte Route des Dienstes gesendet werden THEN nimmt er beide an und `history` zeigt ihren Vermerk unverändert; der App-Test belegt, dass die App genau diese Dateien baut.
- **AC-26:** (Abschluss in der Kette, D4) GIVEN ein Stufenplan, dessen letzte Stufe ein Ziel auf eine Gewohnheit ist WHEN am letzten Tag das Ziel noch offen ist, dann erreicht wird THEN ist `completed` erst falsch, dann wahr; GIVEN ein zweiter Plan, an dem nichts erledigt wird WHEN der Tag nach seinem letzten Tag kommt THEN zeigt der Rückblick `completed` wahr mit null erledigten Tagen.

## Was hinausgeht (AC-10)

- **Alle Gewohnheiten:** Kennung, Name, Symbol, Art, Einstellungen (Tagesziel, Stufen, Joker, Tagesbeginn).
- **Nur von Claude zusätzlich:** Kartentext und Regel, je Tag Antwort, Stufe oder Zahl, Notiz der Karte, Wochenstand; bei Stufenplänen Tagesstatus, Notizen und Summen. Dazu der Vermerk aus AC-19, der nur Tag und Namen der fehlenden Listen nennt.
- **Nie:** Minuten aus Health, Uhrzeit eines Eintrags, Auslöser, Ort, Notizen an Nicht-Karten, Einträge eigener Gewohnheiten, Stimmung.

## Scope

Fünf Durchgänge, je Durchgang ein eigener Workflow-Lauf mit höchstens 250 Zeilen App-Code und 5 App-Dateien. D1 bis D3 sind ausgeliefert. Der ursprüngliche D3 und der um die Nachträge ergänzte D4 hätten je 7 Dateien gebraucht und sind deshalb geteilt. #267 schließt erst nach D5.

| Durchgang | Inhalt | App-Code (Schätzung) |
|---|---|---|
| D1 | Vertrag, Prüfung, Rückblick und Zustimmungstext vollständig (auch für Stufenpläne); App sendet Gewohnheiten mit Antworten und Wochenstand (Skala, Notiz, Zähler, Ja/Nein, Stufen, Wahrnehmen, Vermeiden), Uhr, Größengrenze; Kettenprobe Karte, 3 von 3, Zurücknehmen, Ändern | 5 Dateien, ca. 230 |
| D2 | Auslöser nach Antwort und Sitzung, Folgedurchlauf, Hintergrundzeit, aufsteigende Zeit, Nachsenden ohne `trackers`; feste Testzahl der Kettenprobe; Kettenprobe ohne Neustart | 3 Dateien, ca. 115 |
| D3 | Vermerk bei Kürzung und fehlendes `days` am Dienst; App sendet Stufenpläne mit Impuls-, Frage- und Ziel-Tagen, gemeinsamer Lader mit dem Reiter, AC-16 je Ziel-Stufe, AC-18 erweitert, AC-19, AC-22; Kettenprobe bis zum letzten Tag | 5 Dateien, ca. +200/-35 |
| D4 | `goalsMissing` und Beschreibung am Dienst (AC-24); selbstfüllende Karten mit Wochenstand (AC-16), Anstoß nach dem Schreiben nach Health (AC-21), Nachholen nach Netzfehler (AC-20); Goldendateien mit Kürzung (AC-25); Kette bis zum Abschluss (AC-26) | 5 Dateien, ca. +75/-15 |
| D5 | Vorzeitig beendeter Stufenplan im Rückblick (AC-23) samt Anstoß nach „Challenge beenden“ (AC-21); Nachholen nach Störung in der Kette (AC-20) | 5 Dateien (`ClaudeStore`, `HabitTranscript`, `TranscriptBuilder`, `ClaudeSync`, `ClaudeSyncTrigger`), ca. +70/-10 |
| D5b | Anstoß nach Einheiten von der Uhr (AC-21, Rest); danach voller Lauf aller Kettenprobe-Klassen (AC-9) und Abschluss von #267 | 1 Datei (`PhoneMindfulnessReceiver`), ca. +25/-5 |

### Affected Files (App-Code)

| File | Change Type | Description |
|------|-------------|-------------|
| `Meditationstimer iOS/Models/HabitTranscript.swift` | CREATE | Gewohnheiten und Stufenpläne der Abschrift, rein (D1, D3), selbstfüllende Karten (D4); beendete Pläne zusammenführen und mit eingefrorenem Tag bauen (D5) |
| `Meditationstimer iOS/Models/TranscriptBuilder.swift` | MODIFY | neue Listen einhängen, Größengrenze, Hilfen teilen (D1); Stufenpläne, Vermerk bei Kürzung (D3); Minuten für Karten durchreichen (D4) |
| `Meditationstimer iOS/Claude/ClaudeSync.swift` | MODIFY | Gewohnheiten lesen (D1), aufsteigende Zeit, Nachsenden ohne `trackers` (D2), Quellen laden, Stufenpläne, Nachsenden auch ohne `challenges` (D3); Minuten auch für Karten (D4); beendete Pläne (D5) |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY | `AppClock.now` statt echter Zeit (D1) |
| `Services/TrackerManager.swift` | MODIFY | Standardzeitpunkt aus `AppClock.now` (D1) |
| `Meditationstimer iOS/Claude/ClaudeSyncTrigger.swift` | CREATE | ein Beobachter, Sammelpause, Folgedurchlauf, Hintergrundzeit (D2); Anstoß nach Health (D4) und „Challenge beenden“ (D5) |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY | Auslöser verdrahten, Uhr übergeben (D1, D2) |
| `Meditationstimer iOS/Services/HabitSourceLoader.swift` | CREATE | Minuten und Ziel-Gewohnheiten laden, aus dem Reiter herausgezogen (D3) |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY | nutzt den gemeinsamen Lader (D3) |
| `Services/HealthKitManager.swift` | MODIFY | Meldung nach erfolgreichem Schreiben (D4) |
| `Meditationstimer iOS/Models/ClaudeStore.swift` | MODIFY | Beendete Pläne mit Tag in eigener Liste unter eigenem Schlüssel aufheben, eigener kleiner Typ (Plan plus `ended`), Aufräumen beim Schreiben (D5) |
| `Meditationstimer iOS/PhoneMindfulnessReceiver.swift` | MODIFY | dieselbe Meldung nach dem Schreiben einer Einheit von der Uhr (D5) |

### Affected Files (Dienst, Vertrag, Tests; zählen nicht zur App-Grenze)

| File | Change Type | Description |
|------|-------------|-------------|
| `Contracts/transcript/transcript-v2.schema.json` | MODIFY | `card`, `progress` an Trackern, `kind` an Impulsen (D1); `shortened` (D3) |
| `Contracts/transcript/v2/valid`, `Contracts/transcript/v2/invalid` | MODIFY | Beispiele je Regel; `goal-tracker-unknown` wird gültig; `tracker-entries` und `tracker-note` bleiben ungültig |
| `Contracts/transcript/rueckweg/` | CREATE | ein Paar je Art (AC-2) |
| `server/src/transcripts.ts`, `server/src/history.ts`, `server/src/read-tools.ts` | MODIFY | Regeln, `trackers`, `completed`, „heute“ (D1); `shortened`, fehlendes `days` (D3) |
| `server/src/oauth-consent.ts` | MODIFY | Text wie oben |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`, `DOCS/vertrag/wirkungstabelle.md`, `DOCS/konzept-claude-verbindung.md`, `openspec/specs/integrations/claude-rueckblick.md`, `openspec/specs/integrations/claude-gewohnheit-stufenplan.md` | MODIFY | Vertrag und Konzept im selben Änderungssatz |
| `LeanHealthTimerTests/HabitTranscriptTests.swift`, `server/test/rueckweg.test.ts` | CREATE | Paare, Vollständigkeit, Grenzen |
| `LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift` | CREATE | eigene Kettenprobe-Klasse auf `KettenprobeUITestCase` |
| `LeanHealthTimerTests/ClaudeSyncTriggerTests.swift`, `LeanHealthTimerTests/ClaudeSyncTests.swift` | CREATE / MODIFY | Auslöser, aufsteigende Zeit, Nachsenden (D2) |
| `Scripts/kettenprobe.sh`, `Tests/release/test-kettenprobe-auswertung.sh` | MODIFY | feste Testzahl je Klasse (D2, AC-17); Zahl der Rückweg-Klasse steigt mit den neuen Tests (D3, D4) |
| `LeanHealthTimerTests/HabitSourceLoaderTests.swift` | CREATE | Lesbar, leer, nicht lesbar; Summe je Ziel-Stufe (D3) |
| `Contracts/transcript/app-generated/` | MODIFY | Goldendateien mit Stufenplänen und mit Kürzung (D3); `habits-beendet.json` (D5) |
| `Contracts/transcript/transcript-v2.schema.json`, `server/src/transcripts.ts`, `server/src/history.ts`, `server/src/mcp.ts`, `server/test/` | MODIFY | `ended` an `challenge` (Datum, freiwillig), Prüfung, Rückblick mit min(heute, `ended`), ein Satz in der Werkzeugbeschreibung (D5); keine Migration |
| `server/test/kettendienst.ts` | MODIFY | Störschalter `/test/stoerung` (Abschriften bekommen 503, bis er aus ist), nur Prüfdienst (D5) |
| `LeanHealthTimerUITests/RueckwegGewohnheitenUITests.swift`, `Scripts/kettenprobe.sh` | MODIFY | zwei neue Tests (Beenden, Nachholen nach Störung), Sollzahl 10 → 12 (D5) |

### Estimated Changes

App-Code rund 700 Zeilen in fünf Durchgängen, Dienst rund 150 Zeilen, je Durchgang höchstens 250 Zeilen App-Code.

## Implementation Details

1. **Reihenfolge:** Vertrag und Beispiele → Dienst → App. Ausgeliefert wird je Durchgang zuerst der Dienst, dann die App; der Dienst nimmt danach alte und neue Abschriften an.
2. **Auswahl bei mehr als 50 Gewohnheiten:** von Claude, dann Ziel-Gewohnheiten von Stufenplänen, dann NoAlc, dann der Rest in Anzeigereihenfolge.
3. **Symbole:** Die App kennt auch Symbolnamen und Ziffern, die der Vertrag verbietet. Dann ein neutrales Ersatzsymbol.
4. **Auslöser (D2):** Speichern in der Gewohnheiten-Datenbank und Ende einer Sitzung stoßen nach kurzer Sammelpause einen Abgleich an. `logEntry` speichert nicht selbst: Für Zähler und Stufen muss die Kettenprobe belegen, dass das selbsttätige Speichern den Auslöser erreicht; sonst wird an den drei bis vier Schreibstellen ausdrücklich gespeichert. Die Meldung am Sitzungsende kommt vor dem Schreiben nach Health; der zweite Anstoß danach kommt später, weil in D2 nichts in der Abschrift von Health abhängt (neuer Zuschnitt: D4).
   - Der Auslöser ist der einzige Weg, auf dem die App einen Abgleich anstößt, auch beim Start und bei der Rückkehr in den Vordergrund. Er beobachtet `ModelContext.didSave` (nur der eigene Container) und `SessionDiary.didChange`. Anstöße während Sammelpause oder Durchlauf setzen nur einen Merker, danach folgt genau ein weiterer Durchlauf.
   - Hintergrundzeit wird beim Anstoß angefordert, nicht erst beim Wechsel; zu jedem Begin genau ein Ende, auch wenn das System die Zeit vorher beendet. Beim Wechsel in den Hintergrund wird Offenes sofort gespeichert, damit auch ein Zähler oder eine Stufe den Auslöser noch erreicht.
   - `generatedAt` ist die App-Uhr, mindestens aber eine Sekunde nach der zuletzt gesendeten Abschrift. Liegt diese mehr als eine Minute in der Zukunft (verstellte Uhr), gilt die App-Uhr. Der gemerkte Sendezeitpunkt für den Überschreibschutz (`lastSnapshotAt`) bleibt die echte App-Uhr.
5. **Stufen zurückbauen (D3):** aus `impulses` und `stageDays`. Passen Summe und Anzahl nicht zusammen, mischt eine Stufe Ziel und Impuls, fehlt ein Ziel oder ist ein Text leer, entfällt genau dieser Stufenplan. Zu lange oder unzulässige Nebentexte werden bereinigt.
   - Tagesstatus aus `ChallengeProgress.compute`, nur für Tage aus Impuls-Stufen, nach Kalendertag; Notiz nur an erledigten Tagen. Die App kennt weder Verlängern noch Nachholen, also `extendedBy: 0` und nie `made_up`.
   - Pläne, deren letzter Tag mehr als 90 Tage zurückliegt, werden weder geladen noch gemeldet; von mehr als 20 bleiben die mit dem spätesten Starttag.
   - **Ablauf eines Durchgangs:** Pläne lesen und den Bedarf als Werte bestimmen, Minuten laden, danach Pläne und Gewohnheiten neu holen, Zeitpunkt nehmen und ohne weitere Pause bauen. Nie ein Datenbank-Objekt über das Laden hinweg festhalten.
   - **Lader:** Die Abfrage ist als Parameter ersetzbar und unterscheidet „nicht lesbar“ von „nichts getan“. Zeitraum, Kalender und „heute“ gibt der Aufrufer vor.
   - **Verkleinern (AC-12, AC-19):** mit Stufenplänen Tagefenster 90, 30, 7, 0; dann ohne Stufenpläne 90, 30, 7, 0; dann ohne beides. Das Fenster gilt nur für Gewohnheiten, die Tage eines Stufenplans bleiben lückenlos.
6. **Selbstfüllende Karte (D4):**
   - `card` ohne `text`, mit `answer {type: auto, goal}` und `rhythm`. Ein Tag gilt nach `WeekRhythm.sourceDays`, derselben Regel wie im Reiter; keine zweite.
   - `days`: erfüllte Tage ab Ankunft der Karte, im Tagefenster, ohne Wert und Notiz. `week`: ganze laufende Woche wie im Reiter, also auch erfüllte Tage vor der Ankunft.
   - Minuten-Ziel ohne lesbare Minuten oder gelöschte Ziel-Gewohnheit: `progress` fehlt ganz. Lesbar und leer: leere `days`, `met` 0.
   - Der Bedarf an Minuten kommt aus Stufenplänen und Karten (je Karte ab Beginn der Woche ihres ersten gezeigten Tages), auch wenn gar kein Stufenplan gespeichert ist; er wird vor dem Laden als Wert bestimmt.
   - Die Meldung nach dem Schreiben nach Health kommt nur bei Erfolg und stößt immer an, ohne Vorprüfung.
7. **Beendeter Stufenplan (D5):** „Challenge beenden“ legt den Plan mit Tag (`ended`, JJJJ-MM-TT Ortszeit) in eine eigene gespeicherte Liste unter eigenem Schlüssel, die nur die Abschrift liest; der Reiter bleibt unverändert, der versteckte Tracker und seine Einträge bleiben wie heute.
   - **Eingefroren:** Ein beendeter Plan wird immer mit „heute“ = Tag des Beendens gebaut (Tage, Summen). Spätere Einträge im versteckten Tracker ändern ihn nicht. War er an diesem Tag schon abgeschlossen, bleibt `completed` wahr.
   - **Vorrang:** gleiche Kennung laufend und beendet → nur der laufende; zwei beendete mit gleicher Kennung → der jüngste; erneut beendet ersetzt den alten Eintrag.
   - **Frist und Zahl:** wie laufende Pläne (letzter Tag + 90 Tage, höchstens 20 gemeldet, zusammen mit laufenden). Beim Schreiben werden abgelaufene beendete Einträge entfernt; die Liste hält höchstens 20.
   - **Anstoß:** `.claudeStoreDidChange` stößt den Abgleich an. Ein Durchlauf mit Lieferung zieht genau einen weiteren nach sich, der ohne Lieferung endet; keine Schleife. Die Uhr meldet `.healthSessionSaved` nach erfolgreichem Speichern einer Einheit, nur bei Erfolg.
   - **Dienst:** `ended` ≥ `startDate`, höchstens UTC-Tag von `generatedAt` + 1, keine Tage nach `ended`; `completed`, `day` und `goalsMissing` rechnen mit min(heute, `ended`). Alte Abschriften ohne `ended` bleiben gültig.
   - **Nachholen nach Störung (AC-20 in der Kette):** Störschalter im Prüfdienst; nur Testcode, keine App-Datei.
8. **Testmodus:** Ohne `uitest-service` bleibt der Abgleich in Tests still wie heute; auch der neue Auslöser.
9. **Kettenprobe mit mehreren Tagen:** je Tag ein App-Start mit `uitest-now`, gleicher Speicher (`uitest-disk-store`), kein Reset dazwischen.

## Test Plan

Lieferprobe zuerst: Der erste rote Test ist je Durchgang die Kettenprobe mit einem Inhalt, den es vorher nie gab.

### Automated Tests (TDD RED)

- [ ] Kettenprobe D1 (AC-3, AC-8, AC-9): GIVEN neue Karte über das Werkzeug WHEN an drei Tagen einer Woche beantwortet THEN zeigt `history` drei Tage mit Werten, Notiz und 3 von 3; Gegenprobe mit falschem Wert scheitert.
- [ ] Kettenprobe D1 (AC-5): GIVEN beantwortete Karte WHEN geändert, danach zurückgenommen THEN Verlauf erhalten, danach nicht mehr im Rückblick.
- [ ] Kettenprobe D2 (AC-4, AC-14, AC-15): GIVEN geöffnete App WHEN Karte, Zähler, Stufe, Sitzung und „antworten und verlassen“ THEN Stand am Dienst innerhalb der Frist ohne Neustart.
- [ ] App-Unit D2 (AC-15): GIVEN gezählte Begin- und Ende-Aufrufe WHEN Anstoß, Durchlauf und vorzeitiges Ablaufen THEN je Begin genau ein Ende; ohne vorzeitiges Ablaufen kommt es erst nach dem letzten Durchlauf.
- [ ] App-Unit D2 (AC-18): GIVEN ein Dienst, der `trackers` mit 400 ablehnt WHEN abgeglichen wird THEN genau zwei Sendungen, die zweite ohne `trackers` und sonst gleich; bei 401, 5xx und ohne Netz genau eine.
- [ ] Skriptprüfung D2 (AC-17): GIVEN grüne Beispielprotokolle mit zu wenigen, genau richtigen und zu vielen Tests WHEN ausgewertet THEN nur die richtige Zahl besteht.
- [ ] Kettenprobe D3 (AC-3, AC-9): GIVEN Stufenplan mit Impuls-, Frage- und Ziel-Tagen WHEN bis zum letzten Tag erledigt THEN alle Tage, Notizen, Summen und `completed` im Rückblick; Gegenprobe mit falschem Wert scheitert.
- [ ] Dienst D3 (AC-19): GIVEN Abschriften mit gültigem, widersprüchlichem und ohne Vermerk WHEN geprüft und im Rückblick gelesen THEN erscheint der Vermerk unverändert, wird mit Pfad abgelehnt oder fehlt.
- [ ] App-Unit D3 (AC-12, AC-18, AC-19): GIVEN zu großer Inhalt oder Ablehnung mit 400 WHEN gekürzt oder nachgesendet wird THEN nennt der Vermerk genau das Fehlende; ungekürzt fehlt er.
- [ ] App-Unit D3 (AC-16, AC-22): GIVEN lesbare, leere und nicht lesbare Minuten WHEN der Lader rechnet THEN Summe, 0 oder kein Eintrag, Gewohnheits-Ziele immer gewertet, keine Abfrage ohne Minuten-Ziel.
- [ ] Kettenprobe D4 (AC-3): GIVEN neue selbstfüllende Karte mit Wochenrhythmus, Einheiten der Woche gelöscht, App neu gestartet, Rückblick nachweislich leer WHEN eine echte Stille-Einheit über eine Minute endet THEN stehen Tag und Wochenstand 1 von n binnen 30 Sekunden im Rückblick ohne Neustart; Gegenprobe mit falschem Wert scheitert.
- [ ] Kettenprobe D4 (AC-26): GIVEN Plan mit Ziel-Stufe am Ende und Plan ohne Erledigung WHEN letzter Tag und Folgetag kommen THEN `completed` wie in AC-26.
- [ ] App-Unit D4 (AC-21): GIVEN Auslöser ohne Tagebuch-Meldung WHEN die Meldung nach dem Schreiben nach Health kommt THEN genau ein Durchlauf. Die Kettenprobe allein belegt das nicht, weil das Tagebuch kurz vorher anstößt.
- [ ] App-Unit D4 (AC-1, AC-2, AC-16): GIVEN Karte mit Minuten-Ziel und mit Gewohnheits-Ziel, Ankunft mitten in der Woche, lesbare, leere und nicht lesbare Minuten, gelöschtes Ziel WHEN die Abschrift gebaut wird THEN Tage ab Ankunft, Wochenstand gleich dem Reiter, leer oder kein `progress`.
- [ ] App-Unit D4 (AC-16, AC-22): GIVEN kein Stufenplan, aber eine Karte mit Minuten-Ziel WHEN abgeglichen wird THEN genau eine Abfrage ab dem richtigen Tag; ohne Minuten-Ziel keine.
- [ ] App-Unit D4 (AC-20): GIVEN Senden scheitert ohne Netz WHEN danach ein Anstoß mit Netz kommt, im selben Lauf und nach neuem Start THEN enthält die Abschrift die Antwort. Voraussichtlich schon vor der Umsetzung grün; das wird ausgewiesen.
- [ ] App-Unit und Dienst D4 (AC-25): GIVEN Goldendateien mit `trackersFrom` und mit `trackerDays` WHEN die App sie baut und der Dienst sie über die echte Route bekommt THEN gleich, angenommen, Vermerk im Rückblick.
- [ ] Dienst D4 (AC-24): GIVEN Pläne vor, in und nach der Ziel-Stufe, mit und ohne Summe WHEN `history` gelesen wird THEN `goalsMissing` je Fall, Wortlaut der Beschreibung.
- [ ] Kettenprobe D5 (AC-21, AC-23): GIVEN begonnener Plan, der nachweislich im Rückblick steht WHEN er beendet wird THEN zeigt eine jüngere Abschrift ihn binnen 30 Sekunden mit `ended` und Stand.
- [ ] App-Unit und Dienst D5 (AC-23): GIVEN beendete, neu gelieferte, abgelaufene und schon abgeschlossene Pläne WHEN gebaut und gelesen wird THEN wie in AC-23; Goldendatei vom Dienst angenommen.
- [ ] App-Unit D5 (AC-23): GIVEN beendeter Plan, danach neue Einträge im versteckten Tracker WHEN die Abschrift Tage später gebaut wird THEN Tage und Summen wie am Tag des Beendens; gleiche Kennung laufend und beendet → nur der laufende; zwei beendete → der jüngste; Liste nach dem Schreiben ohne Abgelaufene und höchstens 20.
- [ ] App-Unit D5 (AC-21): GIVEN Auslöser WHEN `.claudeStoreDidChange` kommt THEN genau ein Durchlauf; ein Durchlauf, der selbst eine Lieferung einspielt, zieht höchstens einen weiteren nach sich. GIVEN Uhr-Empfänger WHEN Speichern gelingt THEN eine Meldung, WHEN es scheitert THEN keine.
- [ ] Dienst D5 (AC-23): GIVEN Abschriften mit `ended` vor `startDate`, nach `generatedAt` + 1, mit Tagen nach `ended` WHEN geprüft THEN Ablehnung mit Pfad; gültig mit `ended` → Rückblick zeigt `ended`, `completed` und `day` mit diesem Tag.
- [ ] Kettenprobe D5 (AC-20): GIVEN Störschalter an WHEN eine Karte beantwortet wird, der Schalter aus geht und eine zweite Antwort anstößt THEN zeigt der Rückblick beide.
- [ ] App-Unit D5b (AC-21), `PhoneMindfulnessReceiverD5bTests`, eigenes `NotificationCenter` statt `.default`: `testUhrMeldetNachErfolgreichemSpeichern` (GIVEN Uhr-Empfänger ohne Aktivierung WHEN Speichern gelingt THEN eine Einheit gespeichert und genau eine `.healthSessionSaved`), `testUhrMeldetNichtWennSpeichernScheitert` (WHEN Speichern scheitert THEN keine Meldung), `testUhrIgnoriertUngueltigeEinheit` (GIVEN Ende vor Beginn THEN nichts gespeichert, keine Meldung).
- [ ] Voller Lauf D5 (AC-9): alle Kettenprobe-Klassen auf demselben ausgelieferten Stand, Rohprotokolle je Klasse mit Stand-Zeile und SHA im Repo; ganze Unit-Suite von App und Dienst am Ende.
- [ ] App-Unit (AC-1, AC-2, AC-6, AC-10, AC-11, AC-12, AC-16): GIVEN Paare je Art und Grenzfälle WHEN die Abschrift gebaut wird THEN entspricht sie Feld für Feld der Erwartung; erzeugte Dateien werden vom Dienst-Test geprüft.
- [ ] App-Unit (AC-14): GIVEN laufender Abgleich WHEN drei Anstöße kommen THEN genau ein weiterer Durchlauf und aufsteigende Zeitpunkte.
- [ ] Dienst (AC-1, AC-2, AC-6, AC-7, AC-13): GIVEN gültige und ungültige Beispiele WHEN geprüft und im Rückblick gelesen THEN erwartete Zeile bzw. Ablehnung nur mit Pfad.
- [ ] Dienst (AC-10): GIVEN Zustimmungsseite THEN enthält sie die neuen Sätze wörtlich und den alten Satz nicht mehr.

## Definition of Done

- AC-1 bis AC-26 belegt durch Tests, je Durchgang zuerst rot, dann grün; Testzahl fest, keine Übersprungenen, keine stille Wiederholung.
- Prüfung des Vertrags (`Scripts/test-vertrag.sh`), Wirkungstabelle, alle Unit- und Dienst-Tests und die eigene Kettenprobe grün; die Kettenproben zu Meditation und Workout bleiben grün.
- Je Durchgang ist der Dienst ausgeliefert und geprüft, bevor die App auf main geht.
- Vertrag, Konzept und Zustimmungstext sind im selben Änderungssatz angepasst; Protokolle und Video der letzten grünen Kette liegen im Repo und sind im Issue eingebettet.
- #267 wird erst nach D5 mit Belegen je Kriterium geschlossen.

## Expected Behavior

- **Input:** Antworten in der App auf Gewohnheiten und Stufenpläne von Claude.
- **Output:** Abschrift mit `trackers` und `challenges`; `history` zeigt beides.
- **Side effects:** mehr Abgleiche (nach Antworten und Sitzungen statt nur beim Öffnen). Keine neue Berechtigung, keine neuen Einstellungen, keine neue Abhängigkeit, keine Änderung der Tracker-Datenbank.

## Known Limitations

- Wer Claude schon verbunden hat, sieht die geänderte Zustimmungsseite erst bei einer neuen Verbindung.
- Bei sehr vielen Antworten kann der Rückblick weniger als 90 Tage zeigen (AC-12).
- Wochenstände vergangener Wochen werden nicht eigens gemeldet; sie ergeben sich aus den Tagen.
- Ein beendeter Stufenplan bleibt in der App verschwunden; sichtbar ist er nur im Rückblick.
- Verweigert Henning der App das Lesen aus Health, verrät Apple das absichtlich nicht: Einheiten anderer Apps fehlen dann und werden als 0 gemeldet, nicht als „unbekannt“; Einheiten dieser App zählen weiter. Nicht unterscheidbar, daher kein Test.
- Minuten-Ziele laufen in der Kettenprobe nur an der selbstfüllenden Karte (echte Einheit); Ziel-Stufen auf Minuten sind per Unit-Test belegt, weil ein mehrtägiger Plan Health-Einheiten an künftigen Tagen bräuchte.
- Eine Meditation, die als Yoga-Training nach Health geht, zählt wie in der App nicht für ein Meditations-Ziel.
- Darf die App nicht nach Health schreiben, gibt es keine Minuten; der Rückblick zeigt dann dasselbe wie die App.
- Der Vermerk aus AC-19 gilt der Größe und dem Nachsenden. Gewohnheiten über 50, Stufenpläne über 20 und einzelne ungültige Einträge (AC-11) fehlen weiter ohne Vermerk.
- „App sofort verlassen“ (AC-15) ist nur im Simulator belegt; die Wirkung auf dem Gerät prüft #241.

## Changelog

- 2026-12-10: erstellt
- 2026-12-10: nach der unabhängigen Prüfung D1: Zustimmungstext nennt auch Symbol und Einstellungen (die App sendet sie), letzte Stufe der Größengrenze ergänzt
- 2026-12-10: für D2 fortgeschrieben: AC-17 (feste Testzahl) und AC-18 (Nachsenden ohne `trackers`) aus der Gegenprüfung von D1; Auslöser genauer beschrieben; zweiter Anstoß nach Health nach D3 verschoben
- 2026-12-11: für D3 fortgeschrieben: alter D3 in D3 und D4 geteilt; AC-16 je Ziel-Stufe genauer, AC-18 um Stufenpläne erweitert; neu AC-19 (Kürzung sichtbar), AC-20 (Nachholen nach Netzfehler), AC-21 (Anstoß nach Health und Beenden), AC-22 (Reiter unverändert)
- 2026-12-11: für D4 fortgeschrieben (Gegenprüfung von D3): D4 in D4 und D5 geteilt; neu AC-23 (vorzeitig beendet), AC-24 (Ziel-Stufen erklärt), AC-25 (gekürzte Abschrift der App am Dienst), AC-26 (Abschluss in der Kette); voller Lauf aller Klassen mit Rohprotokoll nach D5; selbstfüllende Karte genauer
- 2026-12-12: für D5 fortgeschrieben: Entscheidungen zum beendeten Plan (eingefroren, Vorrang, Frist), Anstoß nach Beenden und Uhr, Dienstregeln zu `ended`, Nachholen nach Störung in der Kette, zwei neue Kettentests (Sollzahl 12), Grenze „Health verweigert“
- 2026-12-12: D5 in D5 und D5b geteilt (Tech Lead in TDD RED): `TranscriptBuilder.build` muss die beendeten Pläne durchreichen, sonst wären es 6 App-Dateien; der Anstoß nach der Uhr (`PhoneMindfulnessReceiver`) und der volle Lauf folgen in D5b
- 2026-12-12: D5b: die drei Uhr-Tests namentlich in die Testliste (eigenes `NotificationCenter`, CI-Befund D5); keine neue Anforderung
- 2026-12-12: AC-9 als nachgelagert gekennzeichnet: der volle Lauf aller Kettenprobe-Klassen verlangt den eingecheckten Endstand und folgt nach der Prüfung von D5b (Abschluss von #267); keine neue Anforderung
