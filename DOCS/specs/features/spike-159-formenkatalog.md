---
entity_id: spike-159-formenkatalog
type: feature
created: 2026-12-02
updated: 2026-12-02
status: draft
workflow: spike-159-formenkatalog
issue: 159
epic: 160
parent_epic: 44
risk: low
affected_files:
  - DOCS/adr/0001-inhaltsmodell-grundformen.md
  - DOCS/konzept-claude-verbindung.md
  - CLAUDE.md
  - Scripts/test-adr-0001.sh
---

# Spike Formenkatalog: ADR „Inhaltsmodell: vier Grundformen“ (#159)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Die App bekommt ein gemeinsames Inhaltsmodell aus vier Grundformen (Ablauf, Erfassung, Plan, Anstoß) statt je einem Baustein pro Bildschirm. Dieser Spike hält die Entscheidung als ADR fest, zieht die betroffenen Stellen der Konzept-Doku und der Projektanleitung nach und belegt das mit einem Prüfskript. Gebaut wird nichts: Der Umbau läuft in Epic #160.

Was Henning merkt: nichts an der App. Er hat Formen und Entwurf bereits gewählt (Kommentar an #159); diese Runde macht daraus die verbindliche Grundlage für die 27 Umbau-Issues.

## Source

- Analyse, Varianten V0/V1/V2, Empfehlung, Schnittfolge, Werkzeuge unter V1: `DOCS/context/spike-159-formenkatalog.md`
- Recherche: `DOCS/artifacts/spike-159-formenkatalog/recherche-apps.md`
- Konzept: `DOCS/konzept-claude-verbindung.md` (§5 Grundprinzip, §6 Baukasten, §9.1 Kalender, §10 Werkzeuge, §15 Verworfene Wege)
- PO-Auswahl (maßgeblich): Kommentar an Issue #159 vom 2026-12-02 (alle vollen Entwürfe A1, A2, A3, B, C, D, E gewählt, alle Alternativen verworfen; Plan-Fortschritt in der Leiste über dem Kalender)
- Umbau: Epic #160 mit den Einzel-Issues #161 bis #187 (G1 bis G27)

## Abgrenzung

### Nicht im Scope

- Jeder App-Code und jeder Dienst-Code (Swift, Dienst-Repo, MCP-Werkzeuge, Schema-Dateien).
- Die Umsetzungs-Issues #161 bis #187; sie haben je eigene Specs und Tests.
- Änderungen an Entwurfsseite, Analyse oder Issue-Struktur (erledigt).
- Inhalt der Konzept-Abschnitte §6 und §10 über den Hinweis hinaus.

### Unverändert

Keine Änderung an Quellcode, Tests, `Localizable.xcstrings`, `Info.plist`, Schlüsseln oder Berechtigungen. Konzept §15 bleibt gültig.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** ADR-0001 (`DOCS/adr/0001-inhaltsmodell-grundformen.md`), wird in diesem Workflow angelegt; der Ordner `DOCS/adr/` ist neu.
- **Rationale:** Das Inhaltsmodell bestimmt Lieferformat, Werkzeuge und Engines der App für alle Folge-Issues; die Entscheidung kippt zwei frühere (Konzept §6 und §10) und gehört deshalb in ein eigenes, auffindbares Dokument.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `DOCS/context/spike-159-formenkatalog.md` | Quelle | Analyse, Varianten, Werkzeug-Liste |
| `DOCS/konzept-claude-verbindung.md` | Bestand | §6 und §10 bekommen je einen Hinweis |
| `CLAUDE.md` (Projekt) | Bestand | Abschnitt Architektur, ein Satz |
| Epic #160, Issues #161 bis #187 | Dependents | bauen auf der ADR auf |
| `Scripts/run-uitests.sh`, Xcode | keine | wird nicht benötigt |

## Scope

Nur Dokumentation und ein Prüfskript; kein App-Code (0 Zeilen gegen die Grenze ±250).

| Datei | Änderung | Inhalt |
|---|---|---|
| `DOCS/adr/0001-inhaltsmodell-grundformen.md` | neu | die ADR (Aufbau unten) |
| `DOCS/konzept-claude-verbindung.md` | ändern | bei §6 und §10 je ein Satz „abgelöst durch ADR 0001 (#159)“ |
| `CLAUDE.md` | ändern | im Abschnitt Architektur ein Satz mit Verweis auf die ADR |
| `Scripts/test-adr-0001.sh` | neu | Prüfskript mit `grep` (RED zuerst, GREEN nach den Texten) |

Geschätzt: 4 Dateien, ca. 130 Zeilen Text, ca. 45 Zeilen Skript.

## Implementation Details

### Aufbau der ADR

Abschnitte in dieser Reihenfolge: Status und Datum, **Kontext**, **Entscheidung**, **Betrachtete Alternativen**, **Konsequenzen**, **Gekippte frühere Entscheidungen**, **Werkzeug-Abgleich**, **Umsetzung**.

**Kontext:** Heute hat jede Erlebnisform ein eigenes Modell und eine eigene Engine (Atem-Vorlage mit 4 Phasen, Workout-Satz, Tracker-Enums, Challenge mit einer Impuls-Stufe, Erinnerungsziele als geschlossene Liste). Neue Formen brauchen Code und App-Update; nicht ausdrückbar sind wechselnde Muster je Runde, Halten bis Tippen, Wiederholungen statt Zeit, Seitenwechsel, Check-in mit Frage und Skala, Wochenrhythmus. Belege: Bestandsaufnahme und Recherche im Spike.

**Entscheidung (V1, schrittweise):** vier Grundformen mit festen Abspiel-Regeln.

1. **Ablauf:** Abschnitte oder Schritte mit Dauer ODER Wiederholungen; Muster je Abschnitt; „halten bis Tippen“; Seitenwechsel; Intervallglocken; Einstiegstext. Darstellung und Klang sind auswählbare Vorgaben, keine Freiwerte.
2. **Erfassung:** Tageskarte (Impuls, Frage mit Notiz, Aufgabe, Ziel mit Fortschritt); Check-in (eigene Frage, Skala 1 bis 5, Notiz); Stimmung und Dankbarkeit als Vorlagen.
3. **Plan:** höchstens 6 Stufen nacheinander, je Stufe täglich oder n× pro Woche; Fortschritt in der Leiste über dem Kalender (Konzept §9.1, #50), keine eigene Wochenkarte; ausgelassene Tage neutral.
4. **Anstoß:** Erinnerung mit Ziel auf jeden Inhalt; „entfällt, wenn schon erledigt“ bleibt.

Feste Regeln:

- Bestehende feste UUIDs und Vorgaben bleiben gültig, über eine Leser-Brücke (Vorgabe wird als Ablauf gelesen; je Vorgabe ein Test „gleiche UUID = gleicher Ablauf“).
- Lieferformat v1 bleibt; v2 kommt daneben, mit Versionsabgleich im Handshake (die alte App lehnt v2 wegen geschlossenem Schema ab).
- Die Tracker-Datenbank braucht kein Schema V3: Check-in über `.levels` plus Notiz, Plan als Codable im ClaudeStore. Werden später doch Felder nötig, gilt die TrackerSchema-Regel aus `CLAUDE.md` (neue `TrackerSchemaVn`, Stufe im `TrackerMigrationPlan`, V1 eingefroren).
- Codable-Enums (`SessionDiaryEntry.Kind`, `ReminderTarget`) bekommen einen Dekodier-Fallback; neue Felder in UserDefaults-Codables sind optional.
- Grenzen bleiben: kein Leistungsdruck, Claude startet nichts und trägt nichts ein, höchstens 6 Claude-Erinnerungen, höchstens 2 neue Gewohnheiten gleichzeitig, Challenge höchstens 90 Tage, kein Hinweis „von Claude“ (#149), innerer Kreis = NoAlc.

**Betrachtete Alternativen:**

| Variante | Kern | Grund der Ablehnung |
|---|---|---|
| V0 ein Baustein je Form | je Form Modell, Engine, Werkzeug (ca. 2.500 Zeilen, bis 14 Werkzeuge) | jede neue Form braucht App-Update und Dienst-Werkzeug; mehr Code für weniger Möglichkeiten |
| V2 offenes Schema | ein generisches Schema, 1 bis 2 Werkzeuge (ca. 3.000+ Zeilen) | die App kann Beliebiges nicht sicher abspielen (Konzept §15, offenes Schema wie Frieda verworfen); hohes Risiko für den Bestand |

**Konsequenzen:** Umbau in Schritten je Issue mit Migrations- und Gleichheitstests; Engines werden zusammengeführt; Bestand läuft über die Brücke weiter; Dienst-Repo braucht Absprache für Schema v2 (eigenes Issue in #160); `AtemView.swift.backup` wird beim Umbau entfernt.

**Gekippte frühere Entscheidungen:** Konzept §6 (Baukasten je Bildschirm) und §10 (Werkzeug je Bausteinart). Konzept §15 bleibt gültig.

**Werkzeug-Abgleich** (Tabelle in der ADR, alle heutigen Werkzeuge):

| Werkzeug | Schicksal |
|---|---|
| `exercise_define` | bleibt |
| `item_update` | bleibt |
| `item_withdraw` | bleibt |
| `wish_report` | bleibt |
| `program_create` | wird zusammengelegt zu einem Ablauf-Werkzeug (alter Name als Alias) |
| `breath_create` | wird zusammengelegt zu einem Ablauf-Werkzeug (alter Name als Alias) |
| `tracker_create` | wird erweitert um Check-in |
| `challenge_create` | wird erweitert zum Plan (Stufen, Rhythmus, Tageskarten) |
| `reminder_create` | wird erweitert: Ziel auf jeden Inhalt |

Lesewerkzeuge (`overview`, `catalog`, `show`, `forms`, `history`, `delivery_status`) bleiben; `forms` wird aktualisiert.

**Umsetzung:** Verweis auf Epic #160 und die Reihenfolge G1 bis G27 (#161 bis #187), dazu nur eine Kurzliste der Gruppen: A Üben im Ablauf, B Tageskarte, C Check-in, D Plan, E Anstoß, F Lieferformat v2 zuletzt. Keine Kopie der Issue-Texte.

### Prüfskript

`Scripts/test-adr-0001.sh` (bash, nur `grep`/`test`, Exit 1 bei erstem Fehler, Ausgabe je Prüfung eine Zeile, am Ende `Checks: N passed`). Es dient als RED-Test dieses Spikes.

### Konzept und CLAUDE.md

Bei den Überschriften §6 und §10 je eine Zeile „Abgelöst durch ADR 0001 (#159), siehe `DOCS/adr/0001-inhaltsmodell-grundformen.md`.“; sonst bleibt der Text unverändert. In `CLAUDE.md` im Abschnitt Architektur ein Satz: Inhaltsmodell aus vier Grundformen laut ADR 0001, Umbau in Epic #160.

## Test Plan

Spike ohne App-Code: kein Unit-Test, kein UI-Test, kein Simulator-Durchlauf. Die App-Schritte haben je eigenes Issue mit eigenen Tests. TDD RED ist hier das Prüfskript.

### Automated Tests (TDD RED)

- [ ] Test 1: GIVEN das Skript vor dem Schreiben der ADR WHEN es läuft THEN endet es mit Exit 1 (Datei fehlt).
- [ ] Test 2: GIVEN die fertige ADR WHEN `Scripts/test-adr-0001.sh` läuft THEN Exit 0 und `Checks: N passed` mit N ≥ 1.
- [ ] Test 3: GIVEN ein Zustand, in dem aus Konzept §10 der Hinweis entfernt ist WHEN das Skript läuft THEN Exit 1 (Skript ist nicht blind).

## Acceptance Criteria

Alle per `Scripts/test-adr-0001.sh` prüfbar (grep, ohne Unterscheidung von Groß- und Kleinschreibung bei Überschriften).

- [ ] **AC-1:** `DOCS/adr/0001-inhaltsmodell-grundformen.md` existiert.
- [ ] **AC-2:** Die ADR enthält die Überschriften Kontext, Entscheidung, Betrachtete Alternativen, Konsequenzen.
- [ ] **AC-3:** Die ADR nennt die vier Grundformen Ablauf, Erfassung, Plan, Anstoß als Überschrift oder Aufzählungspunkt der Entscheidung.
- [ ] **AC-4:** Die ADR nennt V0 und V2, jeweils mit dem Wort „Ablehnung“ oder „Grund der Ablehnung“ in der Alternativen-Tabelle.
- [ ] **AC-5:** Die ADR verweist auf `#160` und `#159`.
- [ ] **AC-6:** Die Werkzeug-Tabelle der ADR enthält alle neun Namen: `exercise_define`, `program_create`, `breath_create`, `reminder_create`, `challenge_create`, `tracker_create`, `item_update`, `item_withdraw`, `wish_report`.
- [ ] **AC-7:** Die ADR nennt die gekippten Entscheidungen „§6“ und „§10“ und hält fest, dass „§15“ gültig bleibt.
- [ ] **AC-8:** `DOCS/konzept-claude-verbindung.md` trägt unter §6 und §10 je den Hinweis „ADR 0001 (#159)“; die Zahl der `## `-Überschriften der Datei ist unverändert (17).
- [ ] **AC-9:** `CLAUDE.md` enthält einen Verweis auf `ADR 0001` im Abschnitt Architektur.
- [ ] **AC-10:** Umfang: Der Diff enthält nur die vier Dateien aus dem Scope, diese Spec und Workflow-Dokumente; keine Datei unter `*.swift`, `Contracts/` oder `LeanHealthTimer*`.
- [ ] **AC-11:** Keines der Marker-Wörter aus `workflow.PLACEHOLDER_MARKERS` steht in Spec oder ADR; keine Codeblöcke über 30 Zeilen.

## Risiken

- **ADR kopiert die Issues:** Gegenmittel: nur Verweis und Kurzliste (AC-5).
- **Konzept-Doku widerspricht der ADR:** Gegenmittel: Hinweise in §6 und §10 (AC-8).
- **Wochenrhythmus und „kein Leistungsdruck“:** In der ADR als Regel festgehalten (ausgelassene Tage neutral, Fortschritt nur in der Leiste); die Ausgestaltung liegt im Plan-Issue.
- **Recherche stützt sich auf Store-Texte, nicht auf Herstellerdoku:** In der ADR als Einschränkung genannt.

## Definition of Done

- [ ] AC-1 bis AC-11 erfüllt, Prüfskript Exit 0.
- [ ] Spec vom PO freigegeben, ADR im Repo.
- [ ] Issue #159 mit Verweis auf die ADR aktualisiert und geschlossen, Epic #160 verweist auf die ADR.
- [ ] Kein Start auf Hennings Geräten, keine App-Änderung.

## Changelog

- 2026-12-02: Initial spec created (Spike #159: ADR Inhaltsmodell vier Grundformen, Konzept-Hinweise, CLAUDE.md-Verweis, Prüfskript)
