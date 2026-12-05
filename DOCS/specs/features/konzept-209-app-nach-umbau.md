---
entity_id: konzept-209-app-nach-umbau
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
version: "1.0"
workflow: konzept-209-app-nach-umbau
issue: 209
epic: 160
risk: low
tags: [konzept, adr, epic-umbau]
affected_files:
  - DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
  - DOCS/adr/0001-inhaltsmodell-grundformen.md
  - CLAUDE.md
  - Meditationstimer iOS/CLAUDE.md
  - DOCS/konzept-claude-verbindung.md
  - DOCS/arbeitsweise.md
  - Scripts/test-konzept-209.sh
---

# Gesamtkonzept: Die App nach dem Umbau, Abschluss (#209)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Zusammenfassung für den PO

**Von Claude lieferbar: nein (Konzeptrunde; die elf Schritte machen es je Schritt lieferbar)**

Henning hat Weg A (drei Rahmen: Meditation, Workout, Gewohnheiten) gewählt, dazu: Bearbeiten-Oberflächen aus G2 bis G8 einfrieren, eine Liste „Meditationen“ samt Atemübungen. Diese Runde hält das verbindlich fest: Die Grundsatzentscheidung zum Inhaltsmodell wird neu gefasst, das Epic bekommt den Zuschnitt in elf Schritte (je Schritt ein Auftrag, jeder beginnt mit einer Lieferprobe von Claude), alle vierzehn offenen Aufträge werden einem der elf Schritte zugeordnet oder mit Begründung geschlossen, und die Hinweise in den Projektanleitungen werden nachgezogen. An der App ändert sich nichts.

## Purpose

#209 ist erst fertig, wenn Henning die Seite freigegeben hat **und** Epic #160 samt Issues danach angepasst sind (Issue-Text, „Fertig, wenn“). Die Freigabe liegt vor (Kommentare „Schritt 3 freigegeben: Weg A“ und „PO-Entscheidungen zu Schritt 3“). Diese Runde erledigt den zweiten Teil: ADR neu fassen, Epic und Issues umstellen, Verweise im Repo nachziehen, #209 schließen. Es entsteht kein App-Code, kein Dienst-Code, keine Vertragsänderung.

## Source

- Kontext, Rückschau, Analyse Schritt 3, PO-Entscheidungen (maßgeblich): `DOCS/context/konzept-209-app-nach-umbau.md`
- Freigegebene Entwurfsseite (Rahmen, Beschreibung, Beispiele je Bereich, Zuschnitt, Prüfung der offenen Schritte): `DOCS/artifacts/konzept-160-app-nach-umbau/index.html`
- Heutige Grundsatzentscheidung: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Status „in Überarbeitung“)
- Kriterien K1 bis K7: Kommentar „Schritt 1: Verständnis des Ziels“ in #209 (vom PO freigegeben)
- Regeln „Ziel vor Ticket“, „Claude konfiguriert, die App spielt ab“, „Lieferprobe zuerst“: `CLAUDE.md`
- Stilvorbild für eine Runde ohne App-Code: `DOCS/specs/features/spike-159-formenkatalog.md`

## Scope

### Affected Files

| Datei | Art | Was |
|---|---|---|
| `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` | neu | geltende Grundsatzentscheidung |
| `DOCS/adr/0001-inhaltsmodell-grundformen.md` | ändern | nur Statuszeile „Abgelöst durch ADR 0002“ |
| `CLAUDE.md` | ändern | zwei Stellen (Regel „Ziel vor Ticket“, Abschnitt „Inhaltsmodell“) |
| `Meditationstimer iOS/CLAUDE.md` | ändern | Hinweis auf ADR 0002, Verweise auf S6 und S11 |
| `DOCS/konzept-claude-verbindung.md` | ändern | je ein Satz in §6 und §10 |
| `DOCS/arbeitsweise.md` | ändern | Regel „Ziel vor Ticket“ auf Bereich und Baustein |
| `Scripts/test-konzept-209.sh` | neu | Prüfskript dieser Runde |

Dazu auf GitHub: Epic #160 (neuer Text), sieben Issues umformulieren, sieben schließen, vier neu anlegen, je ein Kommentar in #172 und #176, Abschluss von #209.

### Estimated Changes

6 Textdateien und 1 Prüfskript; App-Code: 0 Zeilen. ADR 0002 etwa 120 Zeilen, Prüfskript etwa 200 Zeilen, übrige Dateien je 1 bis 6 Zeilen.

## Dependencies

| Abhängigkeit | Art | Bemerkung |
|---|---|---|
| PO-Freigabe „Weg A“ in #209 | Voraussetzung | liegt vor (2026-12-05) |
| `gh` mit Anmeldung | Werkzeug | für die Issue-Prüfungen AC-9 bis AC-14 |
| Sitzung mit Claim auf #173 | Abstimmung | #173 trägt einen aktiven Claim (Stand 2026-12-05); vor dem Umformulieren per `SendMessage` klären |
| Dienst-Repo, `Contracts/` | keine | werden nicht geändert |

Die Abhängigkeiten der elf Schritte untereinander stehen in Tabelle 1.

## Abgrenzung

### Nicht Teil dieser Runde

- Jede Umsetzung der elf Schritte (sie haben je eigene Specs, Tests und Lieferproben).
- Änderungen an `Contracts/`, am Dienst (eigenes Repo) und an der App (`*.swift`, `LeanHealthTimer*`, `Localizable.xcstrings`, `Info.plist`).
- Rückbau der Bearbeiten-Oberflächen aus G2 bis G8 (PO: einfrieren, nicht zurückbauen).
- #207 (TestFlight) und die Arbeit in Nachbarsitzungen; kein Löschen, Verschieben oder Zusammenführen von Zweigen mit Vorarbeit (u. a. `feat/63-4-heute-karte`, Check-in #173).
- Die geschlossenen Issues #161 bis #170, #171, #174, #179 (bleiben, wie sie sind); nur #172 und #176 bekommen je einen klärenden Kommentar (AC-13).
- Historische Dokumente (`DOCS/context/feat-16x-*.md`, `DOCS/specs/features/feature-16x-*.md`, `DOCS/briefings/`), die „Grundform“ als damaligen Stand nennen, und der Code-Kommentar in `Meditationstimer iOS/Models/FlowSpec.swift:5`. Sie beschreiben den Stand ihrer Zeit; ein Hinweis in der ADR 0001 genügt.

### Unverändert

Konzept §15 (kein offenes Schema, die App muss jeden Inhalt abspielen können) bleibt gültig. K6 (Bestand unverändert) und die festen Regeln aus ADR 0001 zu Bestand, Lieferformat v1 neben v2 und Tracker-Schema bleiben wirksam (siehe Annahme A-3).

## Entscheidung dieser Runde: ADR 0002 statt Überschreiben

**Empfehlung: Die ADR 0001 bleibt lesbar und wird durch eine neue `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` abgelöst.** Status der ADR 0001: „Abgelöst durch ADR 0002 (#209), 2026-12-05“; ihr Text (Kontext, Entscheidung, Alternativen V0 bis V2, Werkzeug-Abgleich) bleibt unverändert als Geschichte.

Gründe:

1. ADR-Praxis des Repos und allgemein üblich: Eine Entscheidung wird abgelöst, nicht rückwirkend umgeschrieben. Die vier Grundformen und der PO-Auswahlkommentar in #159 bleiben nachvollziehbar, auch für die zehn gebauten Schritte, die sich auf sie beziehen.
2. Die ADR 0001 ist die Grundlage der geschlossenen Specs und Kontexte von G1 bis G10 und G19 (siehe Grep unten); sie zu überschreiben würde deren Verweise inhaltlich falsch machen.
3. `Scripts/test-adr-0001.sh` prüft den Inhalt der ADR 0001 (vier Grundformen, V0/V2, Werkzeug-Tabelle). Ein Überschreiben würde dieses Skript brechen oder zwingen, es mitzuändern.
4. Die Rückschau in #209 hat gezeigt, dass die Fehlentwicklung in der Formulierung der ADR 0001 lag. Das gehört sichtbar in die Geschichte, nicht überschrieben.

**Alternative: ADR 0001 überschreiben.** Vorteil: eine Stelle, kein Hinweis „abgelöst durch“, keine zwei Dokumente zum selben Thema. Nachteil: Geschichte verloren, Prüfskript und alte Specs verweisen auf Inhalte, die es nicht mehr gibt. Dafür müsste die ADR-Praxis (abgelöste ADR bleibt lesbar) gekippt werden. Nicht empfohlen.

## Inhalt der ADR 0002 (Vorgabe für die Umsetzung)

Abschnitte in dieser Reihenfolge: **Status** (angenommen 2026-12-05, löst ADR 0001 ab; #209, Epic #160), **Kontext**, **Entscheidung**, **Kriterien K1 bis K7**, **Betrachtete Alternativen**, **PO-Entscheidungen**, **Draußen**, **Konsequenzen**, **Gekippte frühere Entscheidungen**.

- **Kontext:** Befund der Rückschau (zehn gebaute Schritte, Claude kann keinen einzigen von den neuen Fähigkeiten liefern; sieben Schritte bauten Bearbeiten-Oberflächen; für Meditation gab es keinen Rahmen) und Ziel in drei Sätzen aus #209 Schritt 1.
- **Entscheidung:** Drei Bereiche, je ein fester Rahmen, den Claude per Beschreibung füllt: **Meditation** (Folge von Abschnitten; Atemübungen gehören dazu; eine Liste „Meditationen“), **Workout** (Teile, Runden, Schritte), **Gewohnheiten** (eine Karte unter „Heute“ mit Bausteinen Antwort, Erfüllt-Regel, Rhythmus, Verlauf, Text des Tages). **Plan** und **Erinnerung (Anstoß)** sind keine eigenen Grundformen mehr, sondern Angaben an einem Inhalt (Verlauf und Rhythmus an der Karte; Erinnerung an jedem Inhalt). Querregeln: Kalender unverändert, „füllt sich selbst“ als einzige Brücke zwischen den Bereichen, Löschen und Beenden für alles Gelieferte, Sperrbildschirm für jede Sitzung, kein Hinweis „von Claude“.
- **Kriterien K1 bis K7:** wörtlich wie im freigegebenen Kommentar (Claude liefert es; kein Zutun; kein App-Update; Raster statt Einzelfall mit mindestens drei benannten Beispielen; feste, sehr gute Darstellung; Bestand unverändert; keine neue Anlege-Oberfläche). Dazu die Regel „Lieferprobe zuerst“ und „App und Dienst im selben Schritt“.
- **Betrachtete Alternativen** (Tabelle mit Spalten Variante, Kern, Grund): A drei Rahmen (gewählt, elf Schritte); B beim Erreichten bleiben (nur Schritte 1, 2, 3, 6; keine benannten Meditationen, keine Stufen); C jetzt aufhören (Claude liefert wie vor dem Umbau); D ein Baukasten für alles (bisheriger Weg, vier Grundformen quer, vierzehn offene Schritte; Umbau lief in Einzelfälle); E freie Seiten von Claude (kippt K5: keine feste, gute Darstellung, kein Sperrbildschirm, kein Eintrag in Health). Begründungen aus der Entwurfsseite; D und die vier Grundformen verweisen auf ADR 0001.
- **PO-Entscheidungen (2026-12-05):** Weg A; Bearbeiten-Oberflächen aus G2 bis G8 einfrieren (bleiben, bekommen nichts Neues, neue Bausteine nur über Claude); eine Liste „Meditationen“, in der Atemübungen und neue Meditationen gemeinsam stehen.
- **Draußen:** gesprochene Anleitung (später möglich: die App liest den Satz vor), Musik und eigene Aufnahmen, Messung (Puls), Gewichte und Leistung mitschreiben, Strecke, Tempo, Video, Health-Werte, Fotos, Orte, Teilen mit anderen. Teilweise: „Teil endet nach Zeit“ im Workout, Zählwerk in der Meditation.
- **Konsequenzen:** Epic #160 in elf Schritten (Verweis auf die Epic-Tabelle, keine Kopie); App und Dienst im selben Schritt, wo beide betroffen sind; Werkzeugzuschnitt im Dienst wird je Schritt in dessen Analyse entschieden (Werkzeug-Abgleich der ADR 0001 ist nur noch Ausgangspunkt, siehe Annahme A-2).
- **Gekippte frühere Entscheidungen:** ADR 0001 („vier Grundformen quer durch die App“; Satz „Claude und Henning befüllen sie frei“; Umsetzungsreihenfolge G1 bis G27 mit Claude-Seite am Ende). Konzept §6 und §10 bleiben abgelöst. §15 bleibt gültig.

## Der Zuschnitt: elf Schritte

Maßgeblich ist die freigegebene Entwurfsseite (Abschnitt „Der neue Zuschnitt: elf Schritte“). Reihenfolge = Nummer. Ort ist „Mac und Cloud“, wo App und Dienst betroffen sind (S1, S2, S4 bis S10; Regel „App und Dienst im selben Schritt“); S3 und S11 sind reine App-Schritte mit Ort „Mac“. Die Aufteilung auf Sitzungen legt der Schritt selbst fest.

### Tabelle 1: Schritte, Titel, Abhängigkeiten, alte Issues

Titel-Regel: `S<N>/11 <Titel>`; daran findet das Prüfskript je Schritt genau ein offenes Issue.

| Nr. | Titel des Issues | Bereich | Nutzt Gebautes | Abhängig von | Ort | Altes Issue |
|---|---|---|---|---|---|---|
| 1 | S1/11 Workout: Teile, Wiederholungen und Seiten von Claude beschreiben | Workout | G5, G6, G9 | keine (G19 vorhanden; dieser Schritt macht die Fassung wirksam) | Mac und Cloud | #193 (umformuliert) |
| 2 | S2/11 Meditation: Atem mit Teilen, Anhalten, Kreis und Wiederholen von Claude beschreiben | Meditation | G2, G3, G4 | S1 | Mac und Cloud | #180 (umformuliert, nimmt #181 auf) |
| 3 | S3/11 Löschen und Beenden für alles Gelieferte | quer | – | keine | Mac | neu |
| 4 | S4/11 Meditation: benannte Meditation mit Stille und Glocken, Liste „Meditationen“ | Meditation | G7 | S2, S3 | Mac und Cloud | neu |
| 5 | S5/11 Meditation: Satz je Abschnitt | Meditation | G8 | S4 | Mac und Cloud | neu |
| 6 | S6/11 Karte: Frage und Skala 1–5 mit Notiz | Gewohnheiten | G10, Vorarbeit #173 | S1 | Mac und Cloud | #173 (umformuliert, nimmt #182, #184 auf, übernimmt „Frage“ aus #183) |
| 7 | S7/11 Karte: Stufen nacheinander | Gewohnheiten | Vorarbeit #65, Branch `feat/63-4-heute-karte` | S6 | Mac und Cloud | #175 (umformuliert, übernimmt Stufen aus #183, #185) |
| 8 | S8/11 Karte: füllt sich selbst aus Meditation, Workout oder Tracker | Gewohnheiten | – | S7 | Mac und Cloud | neu (löst #172/#176 auf) |
| 9 | S9/11 Karte: einige Male pro Woche | Gewohnheiten | – | S7, S8 | Mac und Cloud | #177 (umformuliert, übernimmt Rhythmus aus #183, #185) |
| 10 | S10/11 Erinnerung an jedem Inhalt | quer | – | S4, S6 | Mac und Cloud | #178 (umformuliert, nimmt #186, #187 auf) |
| 11 | S11/11 Sperrbildschirm für jede Meditation | Meditation | G9 | S2, S4 | Mac | #202 (umformuliert) |

Herkunft der Abhängigkeiten: Nur „S8 und S9 hängen an S7“ ist aus dem alten Epic übernommen (alt: #176 und #177 an #175); alle übrigen sind aus dem Inhalt abgeleitete Annahmen (A-4).

### Tabelle 2: Grundfähigkeit, Beispielinhalte, Lieferprobe

Die Lieferprobe ist der erste rote Test des Schritts: eine Lieferung mit einem Inhalt, den es vorher nie gab, eingespeist per `uitest-claude-apply`; grün heißt, sie läuft ohne Zutun im festen Rahmen des Bereichs. Beispielinhalte aus der Entwurfsseite sind unmarkiert; Namen mit „(Vorschlag)“ stammen aus dieser Spec und sind nicht aus der Entwurfsseite belegt.

| Nr. | Grundfähigkeit (kein Einzelfall) | Beispielinhalte (mindestens drei) | Lieferprobe (erster roter Test) |
|---|---|---|---|
| 1 | Ein Workout besteht aus Teilen mit eigener Rundenzahl; jeder Schritt endet nach Zeit oder nach Wiederholungen mit „Fertig“, optional rechts und links mit Wechsel; die App meldet ihre Fassung (G19 wirksam) | Kraft zu Hause; Hüfte öffnen; Yoga-Folge; Physio-Übungen mit Hinweis | „Kraft zu Hause“: Aufwärmen 1 Runde, Hauptteil 3 Runden (12 Liegestütze, 15 Kniebeugen, 10 Rudern je Seite, Pause 45), Ausklang 1 Runde (Kindhaltung 60 Sekunden) |
| 2 | Eine Atemübung besteht aus bis zu fünf Teilen mit eigenem Muster, kann auf Tippen enden (Halten), wählt Ringe oder Kreis und wiederholt Teile als Runden | Wim-Hof-Runden; Anhalte-Tabelle; ruhiger Abendatem mit Kreis; Box 4-4-4-4 (Bestand) | „Wim-Hof-Runden“: 30 Atemzüge (ein 2, aus 2, Kreis), Luft anhalten bis Tippen, Einatmen und 15 Sekunden halten, 3 Runden |
| 3 | Alles, was Claude liefert, kann Henning in der App löschen oder beenden; Eigenes und Mitgeliefertes bleibt unberührt | laufende Challenge beenden; gelieferte Atemübung löschen; geliefertes Workout-Programm löschen; Erinnerung von Claude löschen | Challenge „Handy beim Essen weg“ (7 Tage, Impuls je Tag; Vorschlag) wird geliefert, läuft, wird in der App beendet und verschwindet aus Heute und Leiste |
| 4 | Eine Meditation ist eine benannte Folge von Abschnitten mit Stille oder Atem, Ende nach Zeit, Glocke am Anfang oder alle N Minuten und Schlussgong ja oder nein; Atemübungen und neue Meditationen stehen in einer Liste „Meditationen“ | Zazen 25; Gehmeditation mit Glocke zum Wechsel; 20 Minuten sitzen mit Ausklang; Einschlafen ohne Schlussgong | „Zazen 25“: Abschnitt Sitzen (Stille 25 Minuten, Glocke alle 5 Minuten), Abschnitt Ausklang (Stille 2 Minuten, Glocke am Anfang), Ende Gong |
| 5 | Jeder Abschnitt kann Titel und einen Satz tragen, den die Sitzung zeigt | Körperreise am Abend; Metta; Muskelentspannung (5 Sekunden anspannen, 20 lösen); Leitsatz für den Tag | „Körperreise am Abend“: 8 Abschnitte (Füße bis ganzer Körper), je 90 Sekunden Stille mit einem Satz, Glocke leise am Anfang, kein Gong am Ende |
| 6 | Die Karte unter „Heute“ nimmt eine Frage mit Notiz oder eine Skala 1 bis 5 mit freiwilliger Notiz als Antwort; Anlegen in der App entfällt | Abendrückblick (je Tag eine Frage); Schlaf-Check („Wie erholt bist du aufgewacht?“); Dankbarkeit mit Notiz | „Schlaf-Check“: dauerhaft, Text „Wie erholt bist du aufgewacht?“, Antwort Skala 1 bis 5, Notiz freiwillig; danach „Abendrückblick“ als Frage-Tage (der Dienst lehnt `kind: question` heute ab) |
| 7 | Eine Gewohnheit hat bis zu sechs Stufen nacheinander, jede mit eigener Dauer und eigenem Ziel; die App nimmt Stufen an, die sie heute ablehnt | Meditation einüben (7, 7, 14 Tage); Dehnen einführen (Vorschlag); Abendroutine aufbauen (Vorschlag) | „Dehnen einführen“ (Vorschlag): drei Stufen mit je eigener Dauer und täglichem Impuls |
| 8 | Eine Antwort füllt sich selbst aus Minuten Meditation, Minuten Workout oder dem Stand eines Trackers; einzige Brücke zwischen den Bereichen | Meditation einüben (10 Minuten Meditation am Tag); Bewegung am Tag aus Workout-Minuten (Vorschlag); Gewohnheit, die einen Tracker als Quelle nimmt (Vorschlag) | „Meditation einüben“: eine Stufe, 10 Minuten Meditation täglich, Antwort „füllt sich von selbst“; nach einer Sitzung ab 10 Minuten gilt der Tag ohne Zutun als erfüllt |
| 9 | Eine Gewohnheit hat den Rhythmus „N-mal pro Woche“ statt täglich; ausgelassene Tage bleiben neutral | Kraft dreimal die Woche; Wochenrückblick am Sonntag; Dehnen zweimal die Woche (Vorschlag) | „Kraft dreimal die Woche“: dauerhaft, 3-mal pro Woche, füllt sich nach einem Workout ab 15 Minuten |
| 10 | Eine Erinnerung ist eine Angabe an jedem Inhalt (Uhrzeit, Wochentage); Antippen öffnet genau diesen Inhalt; erledigt entfällt sie; Auswahlliste in der App entfällt | Erinnerung an „Zazen 25“; Erinnerung an „Kraft zu Hause“; Erinnerung an die Karte „Schlaf-Check“; Wenn-dann-Anker mit Text | Erinnerung, die „Zazen 25“ öffnet (höchstens sechs Erinnerungen von Claude bleibt) |
| 11 | Der Sperrbildschirm zeigt jede laufende Meditation mit Abschnitt und Zeit, ohne dass die Beschreibung etwas dazu angibt | Wim-Hof-Runden; Zazen 25; Körperreise am Abend | „Wim-Hof-Runden“ gesperrt: Abschnitt, Halten bis Tippen und Zeit erscheinen auf dem Sperrbildschirm |

### Neue sichtbare Texte je Schritt (wörtlich)

Quelle: Kommentar „Schritt 3 freigegeben: Weg A“ in #209. Wo dort nichts steht, ist es offen und wird nicht geraten.

| Nr. | Neue Texte | Wann sichtbar |
|---|---|---|
| 1 | „<Name des Teils> · Runde x / y“ | im Workout-Abspieler, bei Programmen mit Teilen |
| 2 | keine neuen festen Texte aus dem Entwurf | – |
| 3 | offen: Wortlaut von Löschen und Beenden und der Rückfrage steht nicht im Entwurf; die Analyse des Schritts zeigt vor der Spec einen Entwurf (Regel „Entwurf vor Spec bei UI-Änderungen“) | an gelieferten Inhalten |
| 4 | „Meditationen“ (ersetzt „Atemübungen“ als Überschrift im Reiter Meditation); „Abschnitt x von y · <Titel>“ | Überschrift der Liste; im Abspieler jeder Meditation. Wortlaut ohne Titel: offen, die Spec von S4 legt ihn fest |
| 5 | keine festen Texte; der Satz stammt aus der Lieferung | im Abspieler je Abschnitt |
| 6 | offen: Wortlaut der Skala und der Notiz aus der Vorarbeit #173 wird in der Spec von S6 wörtlich genannt | auf der Karte unter „Heute“ |
| 7 | „Stufe x von y · Tag x von y“ | auf der Karte |
| 8 | „füllt sich von selbst“ | auf der Karte |
| 9 | „x von y diese Woche“ | auf der Karte |
| 10 | offen: keine neuen Texte im Entwurf; Wegfall der Auswahlliste | – |
| 11 | offen: kein neuer fester Text im Entwurf (bestehende Texte des Sperrbildschirms aus G9) | Sperrbildschirm und Dynamic Island |

## Zuordnung alt → neu (alle 14 offenen Issues)

Beschluss je Issue; „umformulieren“ heißt: Titel und Text auf den Schritt ändern, der bisherige Text bleibt als Kommentar „Früherer Text“ im selben Issue erhalten (nichts geht verloren). „Schließen“ heißt: `not planned`, mit Kommentar „aufgegangen in #<Ziel>, Grund“.

| Altes Issue (G-Nr.) | Beschluss | Ziel | Begründung |
|---|---|---|---|
| #193 Claude-Lieferung Workout mit Wiederholungen | umformulieren | S1 | genau diese Fähigkeit, jetzt mit Seiten und Teilen |
| #180 G20 App liest Format v2 und Ablauf-Lieferungen | umformulieren | S2 | Ablauf-Lieferungen für Atem; Fassung melden gehört nach S1 |
| #181 G21 Dienst: ein Werkzeug für Abläufe | schließen | #180 (S2) | App und Dienst im selben Schritt; Werkzeugzuschnitt entscheidet S2 |
| #173 G13 Check-in Skala 1–5 mit Notiz | umformulieren | S6 | Antwort „Skala“ auf der Karte; Anlegen und Vorlage in der App entfallen (K7); Vorarbeit bleibt als Quelle |
| #182 G22 Dienst: Check-in über tracker_create | schließen | #173 (S6) | App und Dienst im selben Schritt |
| #184 G24 App: Check-in-Lieferungen | schließen | #173 (S6) | App und Dienst im selben Schritt |
| #175 G15 mehrere Stufen nacheinander | umformulieren | S7 | echte Fähigkeit; Annahme und Dienst im selben Schritt |
| #177 G17 Wochenrhythmus 3×/Woche | umformulieren | S9 | echte Fähigkeit; Annahme und Dienst im selben Schritt |
| #178 G18 Erinnerung auf jede Form | umformulieren | S10 | Ziel auf jeden Inhalt; Auswahlliste in der App entfällt |
| #186 G26 Dienst: reminder_create mit Ziel | schließen | #178 (S10) | App und Dienst im selben Schritt |
| #187 G27 App: Erinnerungs-Lieferungen | schließen | #178 (S10) | App und Dienst im selben Schritt |
| #183 G23 Dienst: challenge_create als Plan | schließen | S6, S7, S8, S9 | Frage (S6), Stufen (S7), Selbstfüllen (S8) und Rhythmus (S9) tragen je ihren Teil |
| #185 G25 App: Plan-Lieferungen annehmen | schließen | S6, S7, S8, S9 | dasselbe, App-Seite |
| #202 G9b Sperrbildschirm jeder Ablauf | umformulieren | S11 | gilt für jede Meditation, nicht nur für Atem |

Neu anzulegen (4): S3, S4, S5, S8. Summe: 7 umformuliert (#193, #180, #173, #175, #177, #178, #202) + 7 geschlossen (#181, #182, #183, #184, #185, #186, #187) = 14.

Unverändert geschlossen bleiben #171 (G11 Aufgabe, abgedeckt durch Impuls) und #174 (G14 Vorlagen Stimmung/Dankbarkeit, Innenumbau ohne Nutzen).

### Auflösung #172 / #176 („Ziel, das sich von selbst füllt“)

Beide sind geschlossen und verweisen wechselseitig aufeinander (#176 „in #172“, #172 „in #176“), die Epic-Tabelle sagt „in #176 aufgegangen“; die Fähigkeit hat kein offenes Issue. Auflösung: neues Issue S8. Beide alten bleiben geschlossen; je ein Kommentar korrigiert den Verweis („Die Fähigkeit liegt seit 2026-12-05 in #<S8>; die wechselseitigen Verweise #172/#176 sind überholt“). Die Epic-Tabelle führt die Fähigkeit unter S8, nicht mehr als „aufgegangen“.

## Der neue Epic-Text (Vorgabe)

Der bisherige Epic-Text bleibt als Kommentar „Epic-Text bis 2026-12-05“ erhalten. Der neue Text enthält in dieser Reihenfolge:

1. Überschrift „Epic: Die App nach dem Umbau – drei Rahmen, von Claude befüllt“; Verweis auf ADR 0002 (Pfad), Entwurfsseite `DOCS/artifacts/konzept-160-app-nach-umbau/` und #209.
2. **Ziel** in drei Sätzen aus #209 Schritt 1.
3. **Kriterien K1 bis K7** als Liste.
4. **Regeln**: „Lieferprobe zuerst“ (erster roter Test = Lieferung mit nie dagewesenem Inhalt, fertig = läuft ohne Zutun im Rahmen); „App und Dienst im selben Schritt“; ein Schritt je Issue; Bearbeiten-Oberflächen aus G2 bis G8 eingefroren; jede Freigabe-Zusammenfassung beginnt mit „Von Claude lieferbar: ja/nein“.
5. **Tabelle der elf Schritte**: Spalten Schritt, Issue, Ort, Was, Abhängig von; Zeile je Schritt `| N | #<Issue> | … |`.
6. **Gebaut** (Kurzliste #161 bis #170 und #179 als gebaut, #171 und #174 als abgedeckt geschlossen, #172/#176 siehe S8) ohne die 27 alten Zeilen G1 bis G27.

## Aufbau der Schritt-Issues (Vorgabe, gilt für alle elf)

Der Text jedes Issues beginnt mit „Teil von #160 · Schritt N von 11“ und hat diese Abschnitte mit genau diesen Überschriften:

- `## Bereich` (Meditation, Workout, Gewohnheiten oder quer)
- `## Grundfähigkeit` (ein Satz, der eine Fähigkeit des Rahmens beschreibt, keinen Einzelfall)
- `## Beispielinhalte` (mindestens drei Aufzählungspunkte, benannte Inhalte)
- `## Lieferprobe (erster roter Test)` (ein konkreter, nie dagewesener Inhalt, eingespeist per `uitest-claude-apply`; grün = läuft ohne Zutun im Rahmen)
- `## Neue sichtbare Texte` (wörtlich oder „keine“ oder „offen“ mit Grund)
- `## Abhängigkeiten` (Schrittnummern und Issues)
- `## Ort` (nennt „Mac“ und, wo App und Dienst im selben Schritt liegen, „Cloud“)

Inhalt der Abschnitte aus den Tabellen 1 und 2 und aus der Liste der neuen Texte. Optionaler Abschnitt `## Vorarbeit` für Branches, Vorgänger-Issues und den früheren Text.

## Verweise im Repo (Befund per Grep, 2026-12-05)

Grep nach „Grundform“ / „ADR 0001“ in `*.md`, `*.sh`, `*.swift` ergab Treffer in rund 30 Dateien (ohne diese Spec). Einordnung:

| Datei | Fund | Maßnahme |
|---|---|---|
| `CLAUDE.md` Zeile 18 (Regel „Ziel vor Ticket“) | „Epic #160, ADR 0001“, „welche Grundform“, „Fähigkeiten einer Grundform“ | auf ADR 0002 umstellen: „welcher Bereich, welcher Baustein des Rahmens“ |
| `CLAUDE.md` Zeile 192 (Inhaltsmodell) | „Inhalte folgen vier Grundformen“ | neu: drei Bereiche laut ADR 0002 (`DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`), ADR 0001 abgelöst, Umbau in Epic #160 in elf Schritten |
| `Meditationstimer iOS/CLAUDE.md` | kein „Grundform“, aber Zeile 10 „Vertrag und Dienst folgen mit G23 #183 und G25 #185“, Zeile 6 „Atem folgt in #202“, Überschrift „Ablauf-Modell“ | Satz oben: Inhaltsmodell laut ADR 0002, Bearbeiten-Oberflächen G2 bis G8 eingefroren; Verweise auf S6 bzw. S11 statt #183/#185/#202-alt |
| `DOCS/konzept-claude-verbindung.md` Zeilen 87 und 243 | „Abgelöst durch ADR 0001 (#159)“ bei §6 und §10 | Satz ergänzen: „ADR 0001 ihrerseits abgelöst durch ADR 0002 (#209)“; Zahl der `## `-Überschriften bleibt 17 |
| `DOCS/arbeitsweise.md` Zeilen 26 bis 29 (Ziel vor Ticket) | „ADR 0001 zählte …“ (Anlass, historisch), Regel „Grundform, vorhandene Fähigkeit, echten Unterschied“ | Anlass bleibt (mit Zusatz „inzwischen abgelöst durch ADR 0002“), Regel auf „Bereich, Baustein des Rahmens“ |
| `DOCS/adr/0001-inhaltsmodell-grundformen.md` | Status „in Überarbeitung“ | Status auf „Abgelöst durch ADR 0002 (#209)“; Rest unverändert |
| `Scripts/test-adr-0001.sh`, `DOCS/specs|context|briefings/*16x*`, `*159*` | historisch | unverändert |
| `Meditationstimer iOS/Models/FlowSpec.swift:5` | Code-Kommentar | unverändert (kein App-Code in dieser Runde) |

Gesamtumfang: 6 Textdateien und ein Prüfskript, 0 Zeilen App-Code. Die Zahl liegt über den üblichen 4 bis 5 Dateien, weil vier der Änderungen Ein- bis Fünf-Zeilen-Hinweise sind; siehe Annahme A-6.

## Ablauf der Umsetzung (Reihenfolge)

1. Prüfskript `Scripts/test-konzept-209.sh` schreiben, rot laufen lassen (Beleg in Phase TDD RED).
2. ADR 0002 schreiben; Status der ADR 0001 ändern.
3. Verweise in `CLAUDE.md`, `Meditationstimer iOS/CLAUDE.md`, `DOCS/konzept-claude-verbindung.md`, `DOCS/arbeitsweise.md` nachziehen.
4. Vor jedem Eingriff in ein bestehendes Issue den Claim prüfen (`workflow.py claim status`) und bei belegtem Issue die Nachbarsitzung per `SendMessage` fragen, statt zu überschreiben.
5. Vier neue Issues anlegen (S3, S4, S5, S8), danach sieben bestehende umformulieren (alter Text als Kommentar „Früherer Text“).
6. Sieben Issues schließen (`not planned`, Kommentar mit Ziel).
7. Kommentare in #172 und #176.
8. Epic #160: alten Text als Kommentar sichern, neuen Text setzen.
9. Prüfskript vollständig laufen lassen (grün), danach Abschlusskommentar in #209 mit Verweis auf ADR 0002, Epic und alle elf Issues; #209 schließen (`completed`).

## Test Plan

Runde ohne App-Code: kein Xcode-Test, kein UI-Test, kein Gerätetest, kein Simulator-Durchlauf. Die „Tests“ sind ein Prüfskript in Shell.

### Teststrategie: `Scripts/test-konzept-209.sh`

- Bash, nur `grep`, `awk`, `test` und `gh` (mit `--jq`, kein `jq` nötig). Repo-Adresse `REPO` (Standard `henemm/Meditationstimer`), Wurzel `ROOT` (Standard Repo-Wurzel), Vergleichsstand `BASE` (Standard `origin/main`) für AC-15.
- Ausgabe je Prüfung eine Zeile `ok AC-n …` oder `FAIL AC-n …` mit Grund, am Ende `Checks: N passed`; Exit 1 beim ersten Fehler (Stil von `Scripts/test-adr-0001.sh`).
- Schalter `STATIC_ONLY=1` führt nur AC-1 bis AC-8 und AC-15 bis AC-17 aus (ohne Netz). Ohne `gh` oder ohne Anmeldung scheitern die Issue-Prüfungen AC-9 bis AC-14 mit FAIL; sie werden nie still übersprungen.
- Schalter `STEP_TOTAL` (Standard 11) macht die Issue-Prüfung parametrierbar; damit lässt sich zeigen, dass sie nicht blind ist.
- Bindung der Prüfungen an AC: Jede AC-Prüfung steht im Skript unter einem Kommentar `# AC-n`.

### Automated Tests (TDD RED)

- [ ] Test 1: GIVEN das Skript vor dem Schreiben der ADR 0002 WHEN es läuft THEN endet es mit Exit 1 bei AC-1 (Datei fehlt).
- [ ] Test 2: GIVEN alle Maßnahmen umgesetzt WHEN `Scripts/test-konzept-209.sh` läuft THEN Exit 0 und `Checks: N passed` mit N gleich der Zahl der Prüfungen (17).
- [ ] Test 3: GIVEN eine Kopie des Repos, in der der Status der ADR 0001 auf „Angenommen“ zurückgesetzt ist (`ROOT=<Kopie> STATIC_ONLY=1`) WHEN das Skript läuft THEN Exit 1 bei AC-7.
- [ ] Test 4: GIVEN die fertigen Issues WHEN das Skript mit `STEP_TOTAL=12` läuft THEN Exit 1 bei AC-10 (Prüfung ist nicht blind).
- [ ] Test 5: GIVEN `STATIC_ONLY=1` und eine Kopie ohne den Satz „Von Claude lieferbar: nein“ in dieser Spec WHEN das Skript läuft THEN Exit 1 bei AC-16.

## Acceptance Criteria

Alle per `Scripts/test-konzept-209.sh` prüfbar. Pfade relativ zur Repo-Wurzel; `<Nr>` ist die Issue-Nummer, die per Titel `S<N>/11 ` gefunden wird.

- **AC-1:** ADR 0002 existiert und hat die Überschriften Status, Kontext, Entscheidung, Kriterien, Betrachtete Alternativen, PO-Entscheidungen, Draußen, Konsequenzen, Gekippte frühere Entscheidungen.
  - Prüfregel: `test -f DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`; je Name `grep -qiE "^#+ .*<Name>"`.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-1)
- **AC-2:** ADR 0002 nennt die drei Bereiche Meditation, Workout, Gewohnheiten als Überschrift oder Aufzählungspunkt der Entscheidung, ordnet Atemübungen der Meditation zu und beschreibt Plan und Erinnerung als Angaben an einem Inhalt.
  - Prüfregel: `grep -qE "^(#+|[0-9]+\.|[-*]) +(\*\*)?(Meditation|Workout|Gewohnheiten)"` für alle drei; die Zeile des Bereichs Meditation enthält „Atem“; eine Zeile enthält „Plan“, „Erinnerung“ und „Angabe“.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-2)
- **AC-3:** ADR 0002 führt K1 bis K7.
  - Prüfregel: für n in 1..7 `grep -qE "K$n\b"` in einer Zeile, die mit Listen- oder Fettmarkierung beginnt; Zeile von K4 enthält „drei“ (benannte Beispiele).
  - Test: `Scripts/test-konzept-209.sh` (Block AC-3)
- **AC-4:** Die Alternativen-Tabelle der ADR 0002 hat Spalte „Grund“ und die Zeilen A bis E; A ist als „gewählt“ markiert, B, C, D und E haben je einen Grund (mindestens drei gefüllte Zellen).
  - Prüfregel: `grep -E "^\| *<Buchstabe>"` mit awk-Zählung der gefüllten Zellen (Verfahren wie in `Scripts/test-adr-0001.sh` AC-4); Zeile A enthält „gewählt“.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-4)
- **AC-5:** ADR 0002 hält die PO-Entscheidungen und die Grenze „Draußen“ fest.
  - Prüfregel: `grep -qi` auf „einfrieren“, „Meditationen“, „gesprochene Anleitung“, „Musik“, „Messung“, „Gewichte“, „Strecke“, „Health“, „Fotos“.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-5)
- **AC-6:** ADR 0002 verweist auf #209, #160, #159 und ADR 0001, nennt §15 als weiter gültig und hält fest, dass der Werkzeugzuschnitt je Schritt entschieden wird.
  - Prüfregel: `grep -q` auf die vier Verweise; `grep -E "§15"` mit „gültig“ oder „bleibt“; `grep -qi "Werkzeug"` in der Konsequenzen-Zeile mit „je Schritt“.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-6)
- **AC-7:** ADR 0001 ist abgelöst, bleibt aber lesbar.
  - Prüfregel: Im Abschnitt „## Status“ der ADR 0001 steht „Abgelöst durch ADR 0002“ und nicht mehr „In Überarbeitung“; die Überschriften Kontext, Entscheidung, Betrachtete Alternativen, Konsequenzen, Gekippte frühere Entscheidungen, Werkzeug-Abgleich, Umsetzung sind vorhanden; die ADR 0002 verlinkt den Pfad der ADR 0001.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-7)
- **AC-8:** Verweise im Repo gelten nicht mehr die vier Grundformen als geltend.
  - Prüfregel: (a) In `CLAUDE.md` steht in jeder Zeile mit „Grundform“ oder „ADR 0001“ zugleich „abgelöst“; die Zeile des Abschnitts „Inhaltsmodell“ enthält „ADR 0002“ und „drei Bereiche“; die Regel „Ziel vor Ticket“ enthält „ADR 0002“. (b) `Meditationstimer iOS/CLAUDE.md` enthält „ADR 0002“ und „eingefroren“ und weder „#183“ noch „#185“ ohne „geschlossen“ in derselben Zeile. (c) In `DOCS/konzept-claude-verbindung.md` enthalten die Abschnitte §6 und §10 „ADR 0002 (#209)“, die Zahl der `## `-Überschriften ist 17. (d) In `DOCS/arbeitsweise.md` steht in jeder Zeile mit „Grundform“ zugleich „abgelöst“ oder „Bereich“; die Regelzeile enthält „Bereich“.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-8)
- **AC-9:** Epic #160 hat den neuen Text.
  - Prüfregel: `gh issue view 160 --json body --jq .body`; enthält „Lieferprobe zuerst“, „App und Dienst im selben Schritt“, „ADR 0002“, „konzept-160-app-nach-umbau“, „K1“ bis „K7“; für N in 1..11 eine Tabellenzeile `^\| *N *\| *#<Nr>` mit der Nummer des Issues „S<N>/11“; enthält weder „G27“ noch „in #176 aufgegangen“. Der alte Text liegt als Kommentar mit „Epic-Text bis 2026-12-05“.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-9)
- **AC-10:** Je Schritt genau ein offenes Issue.
  - Prüfregel: `gh issue list --state open --limit 300 --json number,title --jq …`: für N in 1..`STEP_TOTAL` genau ein offenes Issue mit Titel `^S<N>/11 `; kein offenes Issue mit anderem Muster `^S[0-9]+/11 ` außerhalb 1..11.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-10)
- **AC-11:** Jedes der elf Issues hat die Pflichtabschnitte.
  - Prüfregel: Text beginnt mit „Teil von #160“ und enthält „Schritt N von 11“; Überschriften `## Bereich`, `## Grundfähigkeit`, `## Beispielinhalte`, `## Lieferprobe (erster roter Test)`, `## Neue sichtbare Texte`, `## Abhängigkeiten`, `## Ort`; im Abschnitt Beispielinhalte mindestens drei Zeilen mit `- `; im Abschnitt Ort steht „Mac“ (bei S1, S2, S4 bis S10 zusätzlich „Cloud“).
  - Test: `Scripts/test-konzept-209.sh` (Block AC-11)
- **AC-12:** Die Zuordnung alt → neu ist vollzogen.
  - Prüfregel: #193, #180, #173, #175, #177, #178, #202 sind offen und tragen die Titel S1, S2, S6, S7, S9, S10, S11 (in dieser Zuordnung); #181, #182, #183, #184, #185, #186 und #187 sind geschlossen mit `stateReason` `NOT_PLANNED`, und der letzte Kommentar nennt je die Nummer des Ziel-Issues laut Tabelle (für #183 und #185 die Nummern von S6, S7, S8 und S9); #171 und #174 bleiben geschlossen.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-12)
- **AC-13:** #172 und #176 sind aufgelöst.
  - Prüfregel: beide geschlossen; beide haben einen Kommentar vom 2026-12-05 oder später, der die Nummer des Issues S8 nennt; das Issue S8 nennt im Text „#172“ und „#176“.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-13)
- **AC-14:** #209 ist abgeschlossen.
  - Prüfregel: `gh issue view 209 --json state,stateReason,comments`: `CLOSED`, `COMPLETED`; der letzte Kommentar nennt „ADR 0002“, „#160“ und alle elf Issue-Nummern.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-14)
- **AC-15:** Umfang: kein Code.
  - Prüfregel: `git diff --name-only $BASE` plus unversionierte Dateien enthält nur Dateien aus `affected_files`, diese Spec, Dokumente unter `DOCS/context|specs|briefings|artifacts` und `.claude/*`; keine Datei `*.swift`, keine unter `Contracts/` oder `LeanHealthTimer*`; ohne Vergleichsstand wird die Prüfung gemeldet, nicht still bestanden.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-15)
- **AC-16:** Qualität von Spec und ADR 0002.
  - Prüfregel: kein Treffer für die im Skript fest hinterlegten Platzhalter-Marker (die vier üblichen Arbeitsmarker in Großbuchstaben, ohne Unterscheidung von Groß- und Kleinschreibung) in Spec und ADR 0002; keine Codeblöcke über 30 Zeilen; die Spec enthält die Zeile „Von Claude lieferbar: nein (Konzeptrunde; die elf Schritte machen es je Schritt lieferbar)“; die Approval-Checkbox der Spec ist `[ ]` oder `[x]`.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-16)
- **AC-17:** Die Entwurfsseite als Quelle ist vorhanden.
  - Prüfregel: `test -f DOCS/artifacts/konzept-160-app-nach-umbau/index.html`.
  - Test: `Scripts/test-konzept-209.sh` (Block AC-17)

## Alternativen zum Vorgehen dieser Runde

| Alternative | Vorteil | Nachteil | Urteil |
|---|---|---|---|
| ADR 0001 überschreiben statt ADR 0002 | eine Stelle | Geschichte verloren; Prüfskript und alte Specs verweisen ins Leere; ADR-Praxis gekippt | verworfen, ADR 0002 gewählt |
| Neues Epic statt Umbau von #160 | sauberer Anfang, kein Altlast-Text | zehn gebaute und viele geschlossene Issues, Regeln in `CLAUDE.md` und Entwurfsseite verweisen auf #160; Verweise müssten gesplittet werden | verworfen; #160 umbauen, alter Text als Kommentar gesichert. Würde kippen, wenn der Epic-Text nicht mehr lesbar zu halten ist |
| Alle elf Issues neu anlegen, alle vierzehn alten schließen | kein „umformuliert“ | verliert Verlauf und Verweise (#173 mit Vorarbeit, #175 mit Zweig `feat/63-4-heute-karte`, #193, #202) | verworfen; wiederverwenden, wo die Fähigkeit dieselbe ist (7 von 11) |
| Nur den Epic-Text ändern, die vierzehn alten Issues stehen lassen | wenig Aufwand | G20/G21 trennen App und Dienst, G22 bis G27 Claude-Seite am Ende; das ist genau der Zuschnitt, den die Rückschau als Ursache benennt | verworfen |
| Elf Schritte als Checkliste im Epic statt je ein Issue | ein Text | verstößt gegen die PO-Regel „Ein Schritt je Issue“ | verworfen |

Empfehlung: wie in dieser Spec (ADR 0002, #160 umbauen, 7 umformulieren, 7 schließen, 4 neu).

## Risiken

- **Nachbarsitzungen und Zweige:** Vorarbeit liegt auf `feat/63-4-heute-karte` (Stufen, #175) und als Check-in #173 (gebaut, nicht ausgeliefert). Diese Runde ändert nur Issue-Texte, nie Zweige. Gegenmittel: Claim je Issue vor dem Eingriff prüfen (Ablauf Schritt 4); belegte Issues erst nach Antwort der Nachbarsitzung ändern.
- **#207 (TestFlight):** läuft in einer Nachbarsitzung, wird nicht angefasst; sollte #207 auf eine der geschlossenen Nummern verweisen, wird der Verweis im Kommentar des Ziels genannt, nicht geändert.
- **Verlust von Information beim Umformulieren:** Gegenmittel: früherer Text als Kommentar im selben Issue, Epic-Text als Kommentar im Epic.
- **Verwechslung der Nummern:** Die vier neuen Issues bekommen ihre Nummern erst beim Anlegen. Gegenmittel: Titel-Regel `S<N>/11` und Prüfskript (AC-9 bis AC-14).
- **Prüfskript gegen heute offenen Stand:** `Scripts/test-adr-0001.sh` prüft die ADR 0001 und enthält eine Umfangsprüfung (AC-10) für die damalige Runde. Ob es heute grün läuft, wurde beim Schreiben dieser Spec nicht ausgeführt; es bleibt unverändert und ist nicht Teil der Abnahme.
- **Zu enge Zuordnung bei S3:** Ob Löschen auch für Programme, Atemübungen, Tracker und Erinnerungen fehlt, ist nur für Challenges belegt (Rückschau). Die Analyse von S3 prüft das und kann den Schritt verkleinern; die Zuordnung bleibt gültig.

## Annahmen und offene Punkte

- **A-1:** Die Titel `S<N>/11 …` und die Abschnittsüberschriften der Schritt-Issues sind Vorschläge dieser Spec für prüfbare Struktur; der PO hat nur die Zuschnitte und Beispiele freigegeben.
- **A-2:** Der Werkzeugzuschnitt im Dienst (ein Ablauf-Werkzeug für alle Bereiche, ein Werkzeug je Rahmen oder Erweiterung von `program_create`/`breath_create`) steht in keiner Quelle fest. Die ADR 0002 überlässt ihn der Analyse je Schritt; der Werkzeug-Abgleich der ADR 0001 ist nur Ausgangspunkt.
- **A-3:** Die festen Regeln der ADR 0001 (Leser-Brücke und Bestand, Lieferformat v1 neben v2 mit Versionsabgleich, kein Schema V3, Dekodier-Fallback, Grenzen wie höchstens sechs Claude-Erinnerungen, Challenge höchstens 90 Tage) gelten weiter, weil der PO ihnen nicht widersprochen hat und K6 sie stützt. Die ADR 0002 übernimmt sie ausdrücklich; der PO hat das nicht gesondert bestätigt.
- **A-4:** Abhängigkeiten außer „S8 und S9 an S7“ (aus dem alten Epic) sind aus dem Inhalt abgeleitet: S2 an S1 (Fassung melden), S4 an S2 und S3, S5 an S4, S6 an S1, S7 an S6, S9 zusätzlich an S8 (die Lieferprobe füllt sich aus Workout-Minuten), S10 an S4 und S6, S11 an S2 und S4 (die Lieferprobe nutzt Halten bis Tippen). Die Entwurfsseite nennt nur die Reihenfolge, nicht die Abhängigkeiten.
- **A-5:** Beispielnamen mit „(Vorschlag)“ (u. a. „Handy beim Essen weg“ als Probe für S3, „Dehnen einführen“, „Abendroutine aufbauen“, „Dehnen zweimal die Woche“) stammen von dieser Spec; „Handy beim Essen weg“ beruht auf dem Beispiel „Aufgabe zum Abhaken“ der Entwurfsseite. Die Specs der Schritte dürfen sie ersetzen, solange es mindestens drei benannte Beispiele und eine nie dagewesene Lieferprobe bleiben.
- **A-6:** Das Limit „4 bis 5 Dateien“ ist für App-Code gedacht und wird hier auf eine reine Dokumentationsrunde angewendet; sechs Textdateien plus Skript gelten als eine Runde, weil nur drei davon mehr als wenige Zeilen ändern (ADR 0002 neu, Prüfskript neu, `CLAUDE.md` zwei Stellen). Falls der Orchestrator das anders sieht, ist `DOCS/arbeitsweise.md` die erste Datei, die entfallen kann (AC-8 d entfällt dann mit).
- **A-7:** S2 erweitert die vorhandene Lieferart Atemübung, S4 schafft die Lieferart für benannte Meditation mit Stille. Ob beide später in eine Art münden, entscheidet S4 (A-2).
- **A-8:** Das Projekt hat keine Regeldatei `.github/einordnung.md`; Meilenstein und Label der neuen Issues bleiben daher leer (wie bei #209).
- **A-9:** Ob `Scripts/test-adr-0001.sh` heute grün läuft, ist nicht geprüft (keine Ausführung beim Schreiben der Spec).
- **Offen (kein Raten):** neue Texte für S3, S6, S10, S11 (siehe Liste); Wortlaut von „Abschnitt x von y“ ohne Titel; ob für Programme, Atemübungen, Tracker und Erinnerungen in der App heute ein Löschen fehlt.

## Definition of Done

Fertig ist diese Änderung, wenn:

- [ ] AC-1 bis AC-17 erfüllt, `Scripts/test-konzept-209.sh` endet mit Exit 0.
- [ ] Henning kann in Epic #160 genau elf offene Schritte mit Titel `S1/11` bis `S11/11` finden, jeder mit Bereich, Grundfähigkeit, drei Beispielen und Lieferprobe.
- [ ] Keine der vierzehn alten Nummern ist ohne Ziel: sieben sind umformuliert, sieben mit Verweis geschlossen.
- [ ] ADR 0002 ist die geltende Grundsatzentscheidung, ADR 0001 trägt den Hinweis „abgelöst“.
- [ ] #209 ist mit Abschlusskommentar geschlossen.
- [ ] Keine App-Änderung, kein Start auf Hennings Geräten, #207 und Nachbarsitzungen unberührt.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** ADR-0002 (`DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`), löst ADR-0001 ab.
- **Rationale:** Das Inhaltsmodell bestimmt Lieferformat, Werkzeuge und Zuschnitt aller Folgeschritte. Die Rückschau hat gezeigt, dass die vier Grundformen quer durch die App den Umbau in Einzelfälle laufen ließen; drei Bereiche mit je einem festen Rahmen, den Claude per Beschreibung füllt, sind die vom PO gewählte Antwort (Weg A, 2026-12-05).

## Changelog

- 2026-12-05: Initial spec created (Abschluss #209: ADR 0002, Epic #160 und Issues auf elf Schritte, Verweise im Repo, Prüfskript)
