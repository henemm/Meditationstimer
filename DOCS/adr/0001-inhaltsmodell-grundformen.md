# ADR 0001: Inhaltsmodell – vier Grundformen

## Status

Angenommen, 2026-12-02. Issue #159 (Spike Formenkatalog, Teil von #44). Maßgeblich ist die PO-Auswahl im Kommentar an #159 vom 2026-12-02: alle vollen Entwürfe gewählt (A1, A2, A3, B, C, D, E), alle Alternativen verworfen; Plan-Fortschritt erscheint in der Leiste über dem Kalender.

**In Überarbeitung seit 2026-12-05 (#209).** Die Rückschau hat gezeigt: Diese Entscheidung nennt das Ziel nur als Satz und darunter eine Funktionsliste; kein Schritt musste belegen, dass Claude den Inhalt liefern kann. Bis zur Neufassung gelten vorrangig: die Kriterien K1–K7 und die PO-Präzisierung in #209 (je Bereich Meditation, Workout, Habits ein fester Rahmen, den Claude per Beschreibung füllt; keine neue Anlege-Oberfläche) sowie die Regeln „Claude konfiguriert, die App spielt ab“ und „Lieferprobe zuerst“ in `CLAUDE.md`. Der Satz „Claude und Henning befüllen sie frei“ ist überholt: Neues kommt von Claude. Die Neufassung folgt nach PO-Freigabe des Konzepts (#209 Schritt 3) und enthält je Bereich Rahmen, Beschreibung und die Lieferprobe als Prüfkriterium.

## Kontext

Heute hat jede Erlebnisform der App ein eigenes Modell und eine eigene Engine:

- Atem: Vorlage mit genau vier Phasen plus Wiederholungen (`AtemView.Preset`).
- Workout-Programm: Satz aus Arbeit/Pause-Schritten mal Runden (`WorkoutSet`).
- Gewohnheiten: Tracker mit Modi und Typen als geschlossene Enums, Sonderblätter für Stimmung, Gefühle und Dankbarkeit per Name.
- Challenge: nur eine Impuls-Stufe; Ziel- und Mehrstufen-Challenges lehnt die App ab.
- Erinnerungen: Ziele als geschlossene Liste (Meditation, Workout, Atem, NoAlc).

Neue Formen brauchen deshalb Code und ein App-Update. Nicht ausdrückbar sind heute: wechselnde Muster je Runde, Halten bis Tippen, Wiederholungen statt Zeit, Seitenwechsel, Check-in mit Frage und Skala, Wochenrhythmus. Die Claude-Verbindung spiegelt den Zustand: sieben feste Formen im Bauplan, je Form ein eigenes Werkzeug.

Belege: Bestandsaufnahme und Analyse in `DOCS/context/spike-159-formenkatalog.md`, Recherche in `DOCS/artifacts/spike-159-formenkatalog/recherche-apps.md` (Insight Timer, Oak, Breathwrk, Wim Hof, Seven, Down Dog, Fabulous, Streaks, Habitify, Stoic, Finch u. a.). Die Recherche kommt auf ähnliche Grundformen: Timer mit Intervallereignissen, Phasenmuster mit Zyklen, Sequenz aus Schritten, Reihe aus Tageskarten, Erfassung, Erinnerung als Regel.

Einschränkung: Die Recherche stützt sich überwiegend auf App-Store-Texte, nicht auf Herstellerdoku. Einzelne Angaben (etwa Seitenwechsel) sind als Annahme markiert.

## Entscheidung

Variante V1, schrittweise: Inhalte folgen vier Grundformen mit festen Abspiel-Regeln. Claude und Henning befüllen sie frei; Darstellung und Klang wählen sie aus festen Vorgaben.

1. **Ablauf:** Abschnitte oder Schritte mit Dauer oder Wiederholungen; Muster je Abschnitt; „halten bis Tippen“; Seitenwechsel; Intervallglocken; Einstiegstext. Darstellung und Klang sind auswählbare Vorgaben, keine Freiwerte. Atem, Workout und Meditation sind Spezialfälle davon.
2. **Erfassung:** Tageskarte (Präzisierung 2026-12-05 unten: Text + Antwortart + Erledigt-Regel; Impuls, Frage, Ziel sind Befüllungen); Check-in (eigene Frage, Skala 1 bis 5, Notiz); Stimmung und Dankbarkeit als Vorlagen.
3. **Plan:** höchstens 6 Stufen nacheinander, je Stufe täglich oder n× pro Woche. Fortschritt in der Leiste über dem Kalender (Konzept §9.1, #50), keine eigene Wochenkarte. Ausgelassene Tage sind neutral.
4. **Anstoß:** Erinnerung mit Ziel auf jeden Inhalt; „entfällt, wenn schon erledigt“ bleibt.

Feste Regeln:

- Bestehende feste UUIDs und Vorgaben bleiben gültig, über eine Leser-Brücke: Eine Vorgabe wird als Ablauf gelesen; je Vorgabe ein Test „gleiche UUID = gleicher Ablauf“.
- Lieferformat v1 bleibt; v2 kommt daneben, mit Versionsabgleich im Handshake (die alte App lehnt v2 wegen des geschlossenen Schemas ab).
- Die Tracker-Datenbank braucht kein Schema V3: Check-in über `.levels` plus Notiz, Plan als Codable im ClaudeStore. Werden später doch Felder nötig, gilt die TrackerSchema-Regel aus `CLAUDE.md` (neue `TrackerSchemaVn`, Stufe im `TrackerMigrationPlan`, V1 eingefroren).
- Codable-Enums (`SessionDiaryEntry.Kind`, `ReminderTarget`) bekommen einen Dekodier-Fallback; neue Felder in UserDefaults-Codables sind optional.
- Grenzen bleiben: kein Leistungsdruck, Claude startet nichts und trägt nichts ein, höchstens 6 Claude-Erinnerungen, höchstens 2 neue Gewohnheiten gleichzeitig, Challenge höchstens 90 Tage, kein Hinweis „von Claude“ (#149), innerer Kreis = NoAlc.

## Betrachtete Alternativen

Gewählt ist V1 (vier Grundformen, schrittweise): geschätzt 1.800 bis 2.200 Zeilen App-Code (davon rund 600 für Migration und Brücken), 4 bis 5 Werkzeuge, Schema v2 neben v1. Neue Inhalte innerhalb der Grundformen brauchen kein App-Update; das Risiko für den Bestand ist mittel und testbar; Konzept §15 bleibt eingehalten.

| Variante | Kern | Grund der Ablehnung |
|---|---|---|
| V0 ein Baustein je Form | je Form Modell, Engine, Werkzeug (ca. 2.500 Zeilen, bis 14 Werkzeuge) | jede neue Form braucht App-Update und Dienst-Werkzeug; mehr Code für weniger Möglichkeiten |
| V2 offenes Schema | ein generisches Schema, 1 bis 2 Werkzeuge (ca. 3.000+ Zeilen) | die App kann Beliebiges nicht sicher abspielen (Konzept §15, offenes Schema wie Frieda verworfen); hohes Risiko für den Bestand |

## Konsequenzen

- Der Umbau läuft in Schritten, ein Schritt je Issue, jeweils mit Migrations- und Gleichheitstests.
- Die Engines für Atem, Workout und Meditation werden zum Ablauf-Abspieler zusammengeführt.
- Der Bestand (eingebaute, eigene und von Claude gelieferte Inhalte) läuft über die Leser-Brücke unverändert weiter.
- Das Dienst-Repo braucht eine Absprache für Schema v2 (eigenes Issue in #160).
- `AtemView.swift.backup` wird beim Umbau entfernt.
- Der Bauplan `forms` der Claude-Verbindung beschreibt danach die vier Grundformen statt sieben fester Formen.

## Gekippte frühere Entscheidungen

- Konzept §6 (Baukasten je Bildschirm) ist abgelöst: Statt eines Bausteins je Bildschirm gelten die vier Grundformen.
- Konzept §10 (Werkzeug je Bausteinart) ist abgelöst: Die Werkzeuge folgen dem Werkzeug-Abgleich unten.
- §15 bleibt gültig: Ein offenes Schema wie bei Frieda bleibt verworfen, die App muss jeden Inhalt abspielen können.

Beide abgelösten Abschnitte tragen in `DOCS/konzept-claude-verbindung.md` einen Hinweis auf diese ADR.

## Werkzeug-Abgleich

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

Die Lesewerkzeuge (`overview`, `catalog`, `show`, `forms`, `history`, `delivery_status`) bleiben; `forms` wird auf die vier Grundformen aktualisiert.

## Umsetzung

Der Umbau läuft in Epic #160 als Reihenfolge G1 bis G27 (Issues #161 bis #187), ein Schritt je Issue mit eigener Spec und eigenen Tests. Gruppen:

- **A** Üben im Ablauf (Modell und Brücke, Atem, Darstellung, Workout, Live Activity)
- **B** Tageskarte
- **C** Check-in
- **D** Plan (Stufen nacheinander, Wochenrhythmus)
- **E** Anstoß (Erinnerung auf jeden Inhalt)
- **F** Lieferformat v2, zuletzt

Die Einzelheiten stehen in den Issues, nicht in dieser ADR.


## Präzisierung 2026-12-05: Tageskarte als Prinzip, nicht als Liste

Anlass #171 (PO 2026-12-05): Die Aufzählung „Impuls, Frage mit Notiz, Aufgabe, Ziel“ wurde als Liste von Kartenarten gelesen und
je Eintrag ein Ticket gebaut, obwohl „Aufgabe“ nur ein Impuls ist.

Eine Tageskarte ist ein Text für einen Tag plus zwei Einstellungen:

- **Antwortart:** keine (Notiz freiwillig im Abschluss-Blatt), Notiz auf der Karte (seit #170 `kind: question`), später Skala 1–5.
- **Erledigt-Regel:** von Hand („Abschließen“) oder automatisch, wenn eine Quelle (Minuten Meditation/Workout oder Stand einer
  Gewohnheit) einen Zielwert erreicht.

Impuls und Aufgabe sind dieselbe Befüllung (keine Antwort, von Hand); Frage = Notiz auf der Karte, von Hand; Ziel = automatisch mit
Quelle. Ziel als Tageskarte und Tagesziel als Stufeninhalt sind dasselbe Objekt. Der Check-in ist dieselbe Karte ohne Plan, täglich
wiederkehrend, mit Antwortart Skala. Neue Wünsche werden als neue Antwortart oder neue Quelle beschrieben, nie als neue Kartenart.
Das Feld `kind` aus #170 bleibt als Lieferangabe der Antwortart bestehen; weitere Werte nur für echte neue Antwortarten.
