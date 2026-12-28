# Meditationstimer - Project Guide

**Project-specific context for Claude Code. See `~/.claude/CLAUDE.md` for global collaboration rules.**

---

## Rollen und Zusammenarbeit (PO-Vorgabe 2026-11-08, gilt für jede Sitzung, auch Cloud)

- **Henning ist Product Owner, kein Programmierer**; er schaut nie in Git, PRs oder CI. Antworten an ihn: einfache Sprache, Ergebnis statt Mechanik, Fachbegriffe kurz übersetzt.
- **Claude ist Tech Lead** und entscheidet technisch selbst, nach etablierter Praxis, den Specs, ADRs und früher getroffenen Entscheidungen (Issues, Doku) dieses Repos. Keine Abkürzungen, keine ungetesteten Experimente am Live-System; nur bei echten Produkt-Zielkonflikten Optionen mit begründeter Empfehlung vorlegen.
- **Git ist allein Claudes Sache:** Branch, Commit, Push, PR, CI abwarten, Merge, Deploy, Issues, ohne Rückfrage und ohne Bericht darüber. Das hebt die Standardvorsicht („Commit/Push nur auf Nachfrage") und jede Vorlage „Merge bleibt beim PO" für dieses Repo ausdrücklich auf. Andere Sitzungen/Instanzen sind ebenfalls Claude Code; nie Arbeit an den PO abgeben.
- **Den PO fragen nur zu Produktentscheidungen** (Freigabe von Anforderungen, fachliche Zielkonflikte), per `AskUserQuestion`, nie als Freitext. Tooling, Git, Hooks, Server-Mechanik klärt Claude selbst.
- **Aufgaben nur als GitHub-Issues** in diesem Repo; ein Issue erst schließen, wenn es end-to-end erledigt ist.

Weitere feste Projektregeln (Begründung und Anlässe: `DOCS/arbeitsweise.md`):

- **Einfach statt kompliziert (PO 13.11.2026):** immer den einfachen Weg wählen, Bewährtes übernehmen (z. B. Loose Ends), nichts komplizierter machen als nötig; beim Problem bleiben, bevor Detailfragen kommen.
- **Ziel vor Ticket (PO 05.12.2026):** Vor Kontext, Entwurf oder Analyse eines Umbau-Tickets (Epic #160, ADR 0002; ADR 0001 ist abgelöst) zuerst klären und in der Analyse festhalten: welcher Bereich (Meditation, Workout, Gewohnheiten), welcher Baustein seines Rahmens, was davon die App schon kann, welcher echte Unterschied bleibt. Bleibt nur Kosmetik oder ein Einzelfall des Bestehenden, wird nicht gebaut, sondern dem PO „abgedeckt“ vorgeschlagen. Tickets beschreiben Fähigkeiten eines Bausteins, keine Einzelfälle.
- **Claude konfiguriert, die App spielt ab (PO 05.12.2026, #209):** Neue Inhalte und Formen im Umbau (Epic #160) kommen vollständig von Claude als Beschreibung; Henning nutzt und löscht sie in der App, mehr nicht. Eine Fähigkeit ist erst fertig, wenn Claude sie liefern kann und sie ohne Zutun in der App läuft. Keine neuen Anlege- oder Bearbeiten-Oberflächen für neue Formen. Zuerst das Raster: systematisch, was denkbar ist, dann wenige Vorlagen mit fester, sehr guter Darstellung.
- **Lieferprobe zuerst (Post Mortem 05.12.2026, #209):** Im Umbau (Epic #160) ist der erste rote Test jedes Schritts eine Lieferung von Claude mit einem Inhalt, den es vorher nie gab (Beispieldatei im Vertrag, eingespeist per `uitest-claude-apply`); grün heißt: Sie läuft ohne Zutun im festen Rahmen des Bereichs (Meditation, Workout, Habits). Reihenfolge je Schritt: Beschreibung und Beispiele → App nimmt an und spielt ab → Werkzeug im Dienst; kein App-Schritt mit „Lieferung folgt später“. Jede Zusammenfassung zur PO-Freigabe beginnt mit „Von Claude lieferbar: ja/nein“. Entwurfsseiten zeigen je Bereich Rahmen, Beschreibung und mindestens drei verschiedene Beispiele, keine Auswahl einzelner Funktionen. Warnt der PO vor Abdriften: sofort Gebautes gegen das Ziel prüfen, nicht nur eine Notiz schreiben.
- **Gründlichkeit vor Geschwindigkeit:** erst Fehlermeldung/Schnittstelle im Internet nachschlagen, Fehler reproduzieren, Root Cause belegen, dann fixen. Fertig heißt: Feature funktioniert beweisbar (alle Tests grün), nicht „Code geschrieben".
- **Keine manuellen Tests für Henning.** Alles automatisiert (Unit- und UI-Tests, TDD). Nie „bitte auf dem Gerät prüfen". Bei UI-Fehlern im Screenshot gilt der Screenshot, nicht der Code.
- **Hennings Geräte nur auf sein Wort:** nichts auf seinem iPhone/iPad/Watch/Mac, auch nichts Lesendes, bevor er wörtlich „jetzt ist ein Test möglich" schreibt. Simulator und eigene Rechner-Ressourcen sind frei.
- **Einstieg jeder Aufgabe über `/00-intake`.** Workflow-Checkpoints (Keywords) setzt nur der Hook auf Hennings getippte Freigabe; nie `WORKFLOW_CALLER=phase_listener` o. ä. selbst setzen, nie einen Hook umgehen.
- **Hintergrund-Klänge:** Claude optimiert nur den Klang; Auswahl, Endlosschleifen und Einbau macht Henning. Offene Punkte nennen, keinen eigenen nächsten Schritt vorschlagen.
- **Kein Hinweis „von Claude“ in der App (PO 30.11.2026):** Was Claude liefert, sieht aus wie Eigenes; kein Kennzeichen, kein Abschnitt „Von Claude“. Henning gibt Claude selbst den Auftrag. Herkunft bleibt nur intern (Aktualisieren, Zurücknehmen, Überschreibschutz).
- **Alte und von Claude erzeugte Issues nur mit PO-Ja (PO 27.12.2026, #326):** Issues älter als vier Wochen und von Claude erzeugte (Nebenbefunde, Adversary-Funde, Testpflege) werden nur nach ausdrücklichem Ja des PO je Issue umgesetzt; gearbeitet wird in Epics, die der PO will.
- **Antworten an Henning ohne Git-Vokabular** (kein checkout, branch, merge, commit, PR); Befehle zum Eintippen bekommt er nie.

---

## Arbeitsteilung im Workflow (Agenten)

Der Haupt-Agent koordiniert und liest/schreibt Specs und Docs; Code und Tests entstehen über die spezialisierten Agenten
(Developer, QA-Writer) in der jeweils dafür freigegebenen Phase. Das ist Aufgabenteilung des Workflows, keine Abgabe an den PO.

---

**Einordnung neuer Issues:** Regeln für den stündlichen Einordnungs-Auftrag (Ort `cloud`/`imac`/`server`, Art, Epic) stehen in `.github/einordnung.md`.

---

## Entry-Points (Workflow starten)

| Command | Wann | Was passiert |
|---------|------|-------------|
| `/00-intake #<N>` | **Einstieg jeder neuen Aufgabe** (Bug, Feature, Spike) | Klassifiziert und startet den passenden Ablauf |
| `/10-bug [Beschreibung]` | Bug gemeldet | 6 parallele Agenten analysieren, 3 Checkpoints bis Commit |
| `/11-feature [Beschreibung]` | Feature gewuenscht | User-Advocate + Planner, 3 Checkpoints bis Commit |
| `/08-workflow` | Status pruefen | Zeigt aktiven Workflow, Phase, Checkpoints |
| `/00-reset` | Neustart | Workflow abschliessen/zuruecksetzen |

## 8-Phasen-Workflow (v6)

```
phase0_idle → phase1_context → phase2_analyse → phase3_spec
→ phase4_tdd_red → phase5_implement → phase6_adversary → phase7_done
```

### 3 Human Checkpoints (Keywords)

| # | Phase | Keyword | Was Henning sieht |
|---|-------|---------|-------------------|
| 1 | phase2_analyse | "stimmt" | Root Cause + betroffene Stellen + Ansatz |
| 2 | phase4_tdd_red | "go" | Test-Namen + was geprueft + FAILED Output |
| 3 | phase6_adversary | "commit" | ALL GREEN + Adversary-Verdict (Freigabe des Ergebnisses; Git macht danach Claude) |

Die Keywords gibt Henning als getippte Freigabe der Produktergebnisse; sie sind keine Git-Aufgabe für ihn.

### Code Modification Rules (Hook-enforced)

- **phase4_tdd_red:** Nur Test-Dateien editierbar (QA-Writer)
- **phase5_implement:** Nur Source-Dateien editierbar (Developer-Agent)
- **Alle anderen Phasen:** Keine Code-Edits

---

## Agenten-Team (.claude/agents/)

Rolle, Modell und Phase je Agent stehen im Kopf der Dateien in `.claude/agents/`.

### Informations-Isolation (KRITISCH)

- **User-Advocate:** Bekommt NUR Feature/Bug-Beschreibung, KEINEN Code
- **Bug-Investigators:** Unabhaengig, sehen NICHT die Ergebnisse anderer
- **Developer:** Bekommt Spec + Tests + affected_files, NICHT die Analyse
- **Adversary:** Bekommt NUR Spec + affected_files, NICHT Developer-Report

---

## Workflow-State Management

`workflow.py` liegt seit dem Umzug der Hooks ins Plugin `agent-os-openspec` nicht mehr lokal,
sondern im Plugin-Cache (jeweils neueste installierte Version):

```bash
WFPY=$(ls -d ~/.claude/plugins/cache/henemm-private/agent-os-openspec/*/core/hooks/workflow.py | sort -V | tail -1)

python3 "$WFPY" start "bug-xyz"      # Neuer Workflow
python3 "$WFPY" status                # Status
python3 "$WFPY" phase phase3_spec     # Phase setzen
python3 "$WFPY" mark-context "path"   # Context-File
python3 "$WFPY" mark-green "passed"   # Tests gruen
python3 "$WFPY" mark-adversary-verdict VERIFIED
python3 "$WFPY" complete              # Abschliessen
```

Workflows als individuelle JSON-Dateien in `.claude/workflows/`.

---

## NoAlc Tracker Terminologie

| Begriff | Code-Location | UI-Merkmal |
|---------|---------------|------------|
| **Legacy NoAlc** | `TrackerTab.swift` → `noAlcCard` | Joker-Anzeige (z.B. "0/3") |
| **Generic NoAlc** | `TrackerRow.swift` → `levelBasedLayout` | Level-Status |

---

## HealthKit First

| HealthKit Typ | Tracker |
|---------------|---------|
| `numberOfAlcoholicBeverages` | NoAlc |
| `dietaryWater` | Wasser |
| `dietaryCaffeine` | Kaffee |
| `stateOfMind` | Stimmung/Mood |

---

## XCUITest - NUR MIT SKRIPT!

```bash
./Scripts/run-uitests.sh                            # Alle UI Tests
./Scripts/run-uitests.sh Klasse/testMethodName      # Einzelner Test — IMMER mit Klasse!
./Scripts/run-uitests.sh Klasse/                    # Ganze Klasse (Schrägstrich am Ende, #155)
./Scripts/kettenprobe.sh [Klasse/[testMethode]]     # Kettenprobe (#259, #260): Werkzeug → lokaler Dienst → App → Rückmeldung; ohne Angabe alle Klassen Kettenprobe*UITests nacheinander (feste Testzahl je Klasse, auch für `RueckwegGewohnheitenUITests`, #267; diese Klasse nur mit Angabe); nimmt die Sperren selbst
KETTE_GEGENPROBE=rueckweg ./Scripts/kettenprobe.sh RueckwegGewohnheitenUITests/   # Gegenprobe Rückweg (#302): Prüfdienst verfälscht die Abschrift der App (POST /app/transcript), Schreibwerkzeuge bleiben echt; jede Probe rot oder mit Grund in DOCS/vertrag/kettenprobe-tabelle.md
./Scripts/mit-sperren.sh <befehl> [argumente …]    # Einzelläufe (xcodebuild test, run-uitests.sh, qa_gate.py --run) unter beiden rechnerweiten Sperren: nimmt sie, führt den Befehl aus, gibt auf jedem Weg frei (#281); nicht für kettenprobe.sh, uitest-neuer-simulator.sh, probe-auftraege.sh, die nehmen die Sperren selbst
```

### Startargumente für UI-Tests

- `enable-testing`: SwiftData nur im Arbeitsspeicher (Standard aller UI-Tests).
- Prüfwerte (`accessibilityValue` nur für UI-Tests) setzt man ausschließlich über `.testProbe(_:)`, reine Prüf-Elemente über `.probeOnly()` (#229, AC-31 hörbare Technik). Sie gelten nur mit `enable-testing`; UI-Tests, die solche Werte lesen, müssen damit starten. `TestProbeGateTests` schlägt bei neuen nackten Prüfwerten fehl.
- `uitest-now` (nur DEBUG, nur mit `enable-testing`, #229 AC-33): feste App-Uhr `AppClock.now`. `UITEST_NOW` = Startzeitpunkt in ISO 8601 mit Zeitzone (z. B. `2026-12-08T20:00:00+01:00`); ungültig oder fehlend = echte Zeit. Die Uhr läuft ab dem Start normal weiter. Gilt nur an Tracker-Reiter, NoAlc-Stufenknopf, Seed und Kalender.
- `uitest-disk-store` (nur DEBUG): eigene Datei `Application Support/uitest.store`, übersteht einen Neustart.
- `uitest-reset-store` (nur DEBUG): leert zusammen mit `enable-testing` alle UserDefaults der App vor dem ersten Lesen (dort liegen gelieferte Challenges, Programme, Atemübungen und Erinnerungen), mit und ohne `uitest-disk-store` (#229); mit `uitest-disk-store` löscht es zusätzlich `uitest.store` samt `-wal`/`-shm` vor dem Öffnen. Neue UI-Tests, die etwas anlegen oder liefern, starten damit; ein Neustart, der Gespeichertes prüft, lässt es weg.
- `uitest-service` (nur DEBUG, nur mit `enable-testing`, #259): echte Anmeldung, Schlüsselbund (eigener Eintrag) und Abgleich gegen den lokalen Prüfdienst `server/test/kettendienst.ts`. `UITEST_SERVICE_URL` = dessen Adresse (nur http zu `localhost`/`127.0.0.1`; sonst Stand-in ohne Netz), `UITEST_SERVICE_ACCOUNT` = Konto aus `POST /test/neu`, `UITEST_SERVICE_FORMATS` = gemeldete Fassungen (Vorgabe `1,2,3`). `uitest-reset-store` leert dann auch die Probe-Sitzung im Schlüsselbund. Aufruf nur über `Scripts/kettenprobe.sh`.
- `uitest-reminder-tap` (nur DEBUG): simuliert das Antippen einer Erinnerung. `UITEST_REMINDER_TARGET` = JSON wie `userInfo["target"]`, `UITEST_REMINDER_DELAY` = Sekunden bis zum Tipp (0 = vor der Oberfläche, Kaltstart).
- `uitest-claude-apply` (nur DEBUG): speist eine Claude-Lieferung ein, ohne Verbindung zu Claude. `UITEST_CLAUDE_DELIVERY` = JSON der Lieferung (z. B. Art `tracker`, Gewohnheit von Claude, #65).
- `uitest-claude-signed-in` (nur DEBUG, nur mit `enable-testing`, #338): startet im Stand-in ohne Netz angemeldet, ohne Zustimmung zu erteilen; nur damit zeigt die App unter Tests beim Start das Blatt „Claude braucht deine Zustimmung“. Eine gespeicherte Zustimmung bleibt gültig, darum beim ersten Start mit `uitest-reset-store`. Anmelden in UI-Tests: vorher `app.schalteClaudeZustimmungEin()`.
- `uitest-reminders-list` (nur DEBUG): zeigt die Erinnerungsliste auch ohne Mitteilungsrechte.
- `uitest-seed-session` (nur DEBUG, #213): schreibt nach der Health-Freigabe echte Einheiten von heute. Dieselben Einheiten kommen ins Tagebuch der App (Quelle der Abschrift, #337), `UITEST_SEED_RESET=1` leert auch dieses ab Wochenbeginn. `UITEST_SEED_KIND` = `meditation` oder `workout`, `UITEST_SEED_MINUTES` = Minuten je Einheit, durch Komma getrennt (z. B. `4,5`), `UITEST_SEED_DAYS_AGO` = Tage zurück je Einheit, durch Komma getrennt und parallel zu `UITEST_SEED_MINUTES` (0 = heute; fehlt der Wert, gilt 0; bei mehr als 0 endet die Einheit um 12:00 Uhr Ortszeit des Tages, #229), `UITEST_SEED_RESET=1` löscht vorher die eigenen Einheiten der App ab Wochenbeginn (laufende Woche wie `WeekRhythm`, #177; Simulator-Health übersteht Starts). Mit `UITEST_SEED_ITEM` (#178, z. B. `claude.zazen-25`) statt dessen eine Tagebuch-Sitzung dieses Inhalts (Schreibweg wie `AtemView`), danach Neuplanung der Erinnerungen. Bei `UITEST_SEED_ITEM` nutzt `UITEST_SEED_DAYS_AGO` nur den ersten Wert (>0 = Sitzung um 12:00 Uhr Ortszeit jenes Tages, #238).
- `enable-testing` + Element `liveactivity.held` (nur DEBUG, #247): an Atem-, Meditations- und Trainingsansicht; `accessibilityValue` = `kind=<stepKind|->|label=<stepLabel|->|paused=<0|1>|end=<s>|phaseEnd=<s|->` oder `none` (kein Haltezustand der Live Activity); `end`/`phaseEnd` = ganze Sekunden von jetzt bis `endDate` bzw. `phaseEndDate` des gehaltenen Zustands, `-` ohne `phaseEndDate` (#229 Runde 6).
- `enable-testing` + Element `atem.session.liveStep` (nur DEBUG, #229 Runde 7): `accessibilityValue` = `<liveStep>|bells=<liste>` plus am Sitzungsende `|gong=<0|1>` (Zahl der Schlussgongs, bleibt bis zum Schließen). Damit der Test den Wert lesen kann, hält die Sitzung am Ende 3 s, außer bei manuellem Beenden.
- `uitest-notifications-diag` (nur DEBUG, #178): Element `reminder.diag.pending` in der Erinnerungsliste; `accessibilityValue` je geplanter Mitteilung eine Zeile `<itemId> | <wochentag> | <HH:mm> | <Text> | target=<type>:<id>[ | cancelledToday] | next=<ISO>`; Leiterstufen ab Woche 2 (#243) mit Wochentag-Feld `<wochentag>+w<k>`.
- `uitest-seed-own-reminders` (nur DEBUG, #246): legt als Altbestand `UITEST_OWN_REMINDERS=<n>` eigene tägliche Erinnerungen an (0 räumt). Die Planung kappt Claude- plus eigene Erinnerungen auf das Budget von 60 (iOS-Grenze 64): wiederholende Anfragen vor Leiterstufen, nähere vor ferneren Terminen.

### Sprache in UI-Tests (#229, AC-17)

UI-Tests erzwingen keine Sprache und suchen nie über festen Text (Prüfung `Tests/release/test-234-sprache.sh`). Knöpfe findet man über Kennungen (z. B. `atem.row.<Name>.start`, `atem.session.end`, `atem.editor.save|cancel|delete|deleteConfirm`, `workout.setEditor.delete|deleteConfirm`, `reminder.delete|deleteConfirm`). Wird ein sichtbarer Text selbst geprüft, kommt der erwartete Wortlaut aus `UITestCatalog.text(<Schlüssel>, …)` (liest `Localizable.xcstrings` in der Sprache des Simulators, scheitert bei fehlender Übersetzung). Das Skript erkennt auch `label IN` als Text-Prädikat. Handgeschriebene Lieferungen in `ClaudeSpeichernUITests.swift` und `KetteMeditationHilfe.swift` meldet `Tests/release/test-229-6-paare.sh` (seit Runde 7 auch die weiteren Dateien mit Handtext oder `valid/`-Pfaden; nur namentliche Ausnahmen mit Grund); Beispielpaare aus `Contracts/deliveries/` sind der Normalfall (#229 Runde 6). UI-Tests, deren Erwartung vom Kalendertag abhängt (Start mit `uitest-seed-session`, `todayIndex`), laufen auf fester App-Uhr (`FesteUhr.anwenden`); `Tests/release/test-229-7-feste-uhr.sh` prüft das, Ausnahmen nur namentlich mit Grund (#229 Runde 7).

### Health-Fenster in UI-Tests

`LeanHealthTimerUITests/HealthSheetHelper.swift` bündelt die Helfer für Health-Blätter (`dismissHealthSheetIfAny(until:)`, `dismissStartHealthSheetIfAny`, `handleProgramStartHealthPrompts`); UI-Tests nutzen sie, statt eigene Taps auf das Health-Fenster zu bauen. XCUITest wartet nach jedem Tipp bis zu 60 s auf das Ende aller Animationen der App, und ein laufender Countdown animiert ständig: Startet der Tipp etwas mit Countdown, `until:` (z. B. `countdown.text`) angeben, dann kehren die Helfer zurück, sobald es da ist, und tippen ohne dieses Warten; eigene Tipps in dieser Lage über `tapWithoutIdleWait` (#229). Der Helfer bedient das Fenster in deutscher und englischer Simulatorsprache (#229). Ein Health-Blatt, das erst spät erscheint, lehnen die Helfer in `KetteUITestCase` ab und tippen genau einmal neu; ohne Blatt kein zweiter Tipp (#229).

`Scripts/uitest-neuer-simulator.sh [-n <Durchläufe>] Klasse/Methode...` fährt UI-Tests auf einem eigenen, je Durchlauf geleerten Simulator (Name endet auf `-frisch`, Standard `feat229-frisch`): Nur dort kommen die Health-Abfragen des ersten Starts, `simctl uninstall` setzt sie nicht zurück. Keine Wiederholung bei Fehlern; grün nur mit „Executed N tests“, N >= 1; die rechnerweiten Sperren nimmt und löst das Skript selbst (#229, AC-34).

`Scripts/sim-mitteilungen-bereit.sh <UDID>` wartet nach `simctl bootstatus`, bis der Mitteilungsserver des Simulators antwortet (sonst geht die erste Anfrage der App verloren und `pendingNotificationRequests` hängt); `run-uitests.sh` und `uitest-neuer-simulator.sh` rufen es selbst auf, Exit 1 nach 300 s ist nur eine Warnung (#229).

`Scripts/run-uitests.sh` wiederholt fehlgeschlagene Tests standardmäßig; `UITEST_NO_RETRY=1` schaltet das ab (Wiederholungen verdecken wackliges Grün), `UITEST_ITERATIONS=<n>` (nur zusammen mit `UITEST_NO_RETRY=1`) fährt n Durchläufe, jeder zählt (#229). Ein Test, der im selben Aufruf rot und grün war (Wiederholung, feste Durchläufe, zweiter Versuch nach Code 64), steht als „WACKLIG: …“ in Ausgabe und Protokoll; der Lauf meldet dann nicht „ALLE TESTS BESTANDEN“. Rückgabewert: 0 grün, 1 rot (oder abgebrochen), 3 nur wacklig. Auswertung in `Scripts/lib/uitest-auswertung.sh`, Prüfung `Tests/release/test-229-4-wacklig.sh`.

### Simulator

| Variable | Wert |
|----------|------|
| Name | iPhone 17 Pro |
| iOS Version | 27.2 |
| Destination | `platform=iOS Simulator,name=iPhone 17 Pro,OS=27.2` |

**Rechner:** Entwickelt wird auf dem MacBook Pro und (seit 2026-12-04) auf dem iMac (`ssh imac`),
beide mit Checkout unter `/Users/hem/Developer/Meditationstimer/Meditationstimer`, Xcode 27.2 und
Simulator iOS 27.2. Die UI-Test-Sperrdatei gilt je Rechner; dieselbe Aufgabe nie auf beiden zugleich
(`workflow.py claim`).

Immer per **Name + OS** adressieren, nie per fester UDID — die ändert sich mit jedem
Runtime-Update (#19). `run-uitests.sh` löst die UDID zur Laufzeit selbst auf.

**Eigener Simulator und Poster-Speicher (#229):** `run-uitests.sh` und `kettenprobe.sh` nehmen den Gerätenamen aus
`SIMULATOR_NAME` (Vorgabe „iPhone 17 Pro“), z. B. `SIMULATOR_NAME=feat229-runde5 ./Scripts/run-uitests.sh Klasse/`.
Vor dem Booten prüft `poster_speicher_pruefen` (`Scripts/lib/poster-speicher.sh`) den Poster-Speicher des aufgelösten
Geräts (`data/Library/Application Support/PRBPosterExtensionDataStore`, `du -sk`): über der Grenze (1 GB,
`POSTER_GRENZE_KB` überschreibbar) folgen `simctl shutdown` und `simctl erase` nur dieses Geräts, ohne aufgelöste UDID
nie; je Lauf eine Zeile „Poster-Speicher …“ (`kettenprobe.sh` vor jeder Klasse genau einmal, #229 Runde 8). Ursache: Der
PosterBoard-Dienst des Simulators legt unter `PRBPosterExtensionDataStore` bei jedem Start neue Poster-Beschreibungen ab
und räumt sie nie weg, sodass Hunderte Neustarts durch UI-Läufe den Ordner in zwei Tagen auf 7,8 GB treiben (nach
`erase` 184 MB), bis PosterBoard beim Laden in einer Absturzschleife hängt. Achtung: Mit der Vorgabe würde ein Lauf den
gemeinsamen Simulator leeren, wenn er über der Grenze liegt; eigene Läufe daher auf eigenem Gerät. Prüfung:
`Tests/release/test-229-5-poster.sh`.

### ⛔ Einzeltest IMMER als `Klasse/Methode` aufrufen

Ohne Schrägstrich baut das Skript den Filter `LeanHealthTimerUITests/LeanHealthTimerUITests/<methode>`
— es unterstellt, die Testklasse heiße wie das Target. Trifft der Filter nichts, läuft **kein einziger
Test**, `xcodebuild` meldet trotzdem `** TEST SUCCEEDED **`, und das Skript druckt „ALLE TESTS
BESTANDEN" (#33, #29). Seit #33 meldet das Skript in diesem Fall „KEIN TEST AUSGEFÜHRT“ und endet mit 1 (Prüfung `Tests/release/test-229-4-wacklig.sh`). Am 2026-09-23 hat das in der Abschlussvalidierung von #25d
beinahe ein falsches Grün durchgewinkt.

**Ein Testlauf gilt nur als bestanden, wenn im Protokoll `Executed N tests` mit N ≥ 1 steht.**
`TEST SUCCEEDED` allein beweist nichts. Unter Xcode 27 lautet die Erfolgszeile der Unit-Suite
`Test case 'Klasse.methode()' passed` (kleines „c"), bei UI-Tests `Test Case '-[Klasse methode]' passed`.

---

## Dev-Tools (Scripts/)

`Scripts/apac-export.swift` dekodiert die APAC-Raumspur (Ambisonics) aus iPhone-Aufnahmen zu
Float32-PCM; Prüfskript `Scripts/test-apac-export.sh` (benoetigt ffmpeg/ffprobe). Reines
Entwickler-Werkzeug, kein Teil der App.

`Scripts/testflight-upload.sh` archiviert "Lean Health Timer" (Release) und lädt den Build mit
`Scripts/ExportOptions-testflight.plist` zu TestFlight hoch (#207). Voraussetzung: in Xcode angemeldetes
Apple-Konto (Cloud-Signierung); ohne Konto bricht es mit „No Accounts“ ab. Aus einer Hintergrund-Shell (herdr, SSH) das
Hochladen als LaunchAgent in der Anmeldesitzung starten (#297). Statische Prüfung: `Tests/release/test-testflight-config.sh`.
Davor prüft `Scripts/pruefe-datenschutz-archiv.sh`, ob die Manifeste `PrivacyInfo.xcprivacy` im Archiv dem Quellstand gleichen (#336). Überträgt die App
andere Daten: Manifeste und `DOCS/store/datenschutzangaben.md` im selben Zug ändern (Test: `Tests/release/test-336-datenschutz-manifest.sh`).

`Scripts/probe-auftraege.sh` fährt die lokale Probe im Betrieb (#241): leeres Wegwerf-Postgres plus Prüfdienst
(nur 127.0.0.1, erfundenes Testkonto), je Satz aus `DOCS/probe/auftragsliste.md` ein Werkzeugaufruf, Ergebnis im
Protokoll (Vorlage `DOCS/probe/protokoll-vorlage.md`) samt Stand-Zeile (Code, `server/`, Fingerabdruck der
Dienstbeschreibung); nimmt und löst die rechnerweiten Sperren selbst.
`Scripts/modellprobe.sh [dienst|gegenprobe|app|durchgang|durchgang-app|seiten]` (`seiten`: Seitenwechsel #341, Protokoll `DOCS/probe/protokoll-seitenwechsel.md`) ist die Probe ohne PO (#324): Das Modell (`claude -p` als MCP-Client) ruft
die Werkzeuge selbst auf, je Satz ein Lauf (Sätze in `DOCS/probe/auftragsliste.md`, Protokoll `DOCS/probe/protokoll-modell.md`).
`dienst` und `gegenprobe` laufen ohne Simulator und Sperren; `app` übergibt an `kettenprobe.sh` mit dem Modell-Lauf als
`KETTE_VORLAUF` und fährt `ModellGewohnheitenUITests` (allein, ohne Vorlauf, hat die Klasse nichts zu prüfen).
`durchgang` und `durchgang-app` (#328) fahren die Sätze des Durchgangs am iPhone: `durchgang` alle sieben samt Rücknahme ohne Simulator,
`durchgang-app` sechs als Vorlauf und danach `DurchgangUITests`; Protokoll `DOCS/probe/protokoll-durchgang.md`.
`Scripts/probe-vorbedingungen.sh` prüft ohne Gerät und ohne Hennings Konto die Vorbedingungen des Gerätelaufs
(Apple-Konto in Xcode, signierbares Archiv, `GET /health` im Betrieb, Anmeldung beschrieben) und schreibt das Ergebnis
in den Abschnitt „Vorbedingungen“ von `DOCS/probe/geraetelauf.md` (#241); mit `PROBE_BAU_RECHNER` und `PROBE_BAU_QUELLE`
(beide) gelten Konto und Archiv als vom Bau-Rechner bestätigt, lokal wird dann nichts gebaut.
`Scripts/release-test-lauf.sh <Release-Shelltest>` führt einen Test aus `Tests/release/` aus und hängt eine
Zeile `Executed N tests, with M failures` an, damit das Qualitätstor die Ausgabe erkennt (#241). N zählt Zeilen,
die mit `OK `/`FAIL ` beginnen (auch klein `ok `/`fail `, #191), M die FAIL-Zeilen; Exit ≠ 0 des Tests ergibt mindestens M = 1.
`Tests/release/alle.sh` fährt alle `Tests/release/test-*.sh` einzeln und ist rot, sobald eines rot ist (#229 AC-52).

---

## Project Overview

**Healthy Habits Haven (HHHaven)** — Meditation & Wellness App (SwiftUI)

**Tracker-Datenbank (versioniert, #63):** Den Tracker-`ModelContainer` baut allein `TrackerStore.makeContainer` (`Services/TrackerSchema.swift`), nie direkt. Jede Schemaänderung braucht eine neue `TrackerSchemaVn` plus Stufe in `TrackerMigrationPlan`; `TrackerSchemaV1` bleibt eingefroren und wird nie geändert. Prüfung gegen den Altbestand: Fixture `LeanHealthTimerTests/Fixtures/tracker-v1/` (`TrackerSchemaMigrationTests`). Sichtbare Tracker-Listen (`@Query` für Liste, Erinnerungs-Auswahl, Gewohnheitsleiste) filtern mit `ChallengeTrackerFilter.visible` (`Services/ChallengeProgress.swift`), damit versteckte Challenge-Tracker nie auftauchen.

**Inhaltsmodell (ADR 0002, #209):** Inhalte folgen drei Bereichen mit je einem festen Rahmen, den Claude per Beschreibung füllt: Meditation, Workout, Gewohnheiten (`DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`); die vier Grundformen der ADR 0001 sind abgelöst. Umbau in Epic #160 in elf Schritten.
Die Schreibweise der Beschreibungen steht im Vertrag `DOCS/vertrag/lieferformat.md` (#215, Beispiele `Contracts/deliveries/vertrag/`); jeder Schritt schreibt ihn im selben Änderungssatz fort wie den Code (Prüfung `Scripts/test-vertrag.sh`). Welcher Test die Wirkung jeder Angabe belegt (alle drei Bereiche und Erinnerung), steht in `DOCS/vertrag/wirkungstabelle.md`; `Tests/release/test-wirkungstabelle.sh` verlangt dort für jede Angabe aus `felder.json` und den Beispielpaaren eine Zeile mit Stand `belegt` (Test mit Basis und Variante aus einem Paar) oder `Vermerk: <Grund>`; `offen` ist nicht mehr zulässig (#229, AC-47, Runde 7).

**Ablauf-Modell (G1–G7, Epic #160):** Details zu FlowSpec, Atem-Abschnitten, Wiederholungen, Seitenwechsel und Intervallglocken stehen in `Meditationstimer iOS/CLAUDE.md` (lädt bei Arbeit im App-Ordner). Neue Teile des Ablauf-Modells dort ergänzen, nicht hier.

### Build Commands

```bash
# Build
xcodebuild -project Meditationstimer.xcodeproj \
  -scheme "Lean Health Timer" -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=27.2' build

# Unit Tests
xcodebuild test -project Meditationstimer.xcodeproj \
  -scheme "Lean Health Timer" \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=27.2' \
  -only-testing:LeanHealthTimerTests
```

### Localization

- **Primary:** German (DE) | **Secondary:** English (EN)
- **File:** `Meditationstimer iOS/Localizable.xcstrings`

---

**For global collaboration rules, see `~/.claude/CLAUDE.md`**
