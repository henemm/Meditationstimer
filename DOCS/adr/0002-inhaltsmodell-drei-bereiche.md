# ADR 0002: Inhaltsmodell – drei Bereiche mit festem Rahmen

## Status

Angenommen, 2026-12-05. Issue #209 (Gesamtkonzept „Die App nach dem Umbau“), Epic #160. Löst die ADR 0001 ab (`DOCS/adr/0001-inhaltsmodell-grundformen.md`, Spike #159); diese bleibt als Geschichte lesbar. Maßgeblich sind die PO-Kommentare in #209 vom 2026-12-05: „Schritt 1: Verständnis des Ziels“ (freigegeben mit „stimmt“), „PO-Entscheidungen zu Schritt 3“ und „Schritt 3 freigegeben: Weg A“.

## Kontext

Die Rückschau in #209 hat die elf gebauten Schritte (G1 bis G10 und G19) an den Kriterien K1 bis K7 gemessen. Befund:

- Claude kann von den neuen Fähigkeiten keine einzige liefern. Nur der Sperrbildschirm im Workout erfüllt das Ziel, weil er ohne Zutun für jedes Workout gilt.
- Sieben Schritte haben Bearbeiten-Oberflächen in der App gebaut statt eines Lieferwegs.
- Für Meditation gab es keinen Rahmen, den Claude hätte füllen können.
- Ursache laut Rückschau: Die ADR 0001 nannte das Ziel nur als Satz und darunter eine Funktionsliste; kein Schritt musste belegen, dass Claude den Inhalt liefern kann. Der Umbau lief in Einzelfälle.

Ziel in drei Sätzen (#209, Schritt 1):

1. Henning sagt Claude im Gespräch, was er will (Übung, Workout, Meditationsart, Serie zum Einüben einer Gewohnheit, tägliche Frage, Erinnerung); Claude übergibt der App eine Beschreibung, und der Inhalt ist in der App sofort nutzbar, ohne dass Henning dort etwas anlegt oder einstellt.
2. Die App hält dafür ein Raster aus wenigen Vorlagen mit fester, sehr guter Darstellung bereit, das möglichst viel Denkbares abdeckt; innerhalb des Rasters braucht Neues kein App-Update.
3. Alles Bisherige läuft unverändert weiter; in der App nutzt und löscht Henning, mehr ist nicht Ziel.

## Entscheidung

Weg A: Drei Bereiche, je ein fester Rahmen, den Claude per Beschreibung füllt. Die App spielt ab, Claude konfiguriert.

1. **Meditation:** eine Folge von Abschnitten mit Stille oder Atem, Ende nach Zeit oder auf Tippen, Glocken, optional ein Satz je Abschnitt. Atemübungen gehören dazu. Im Reiter steht eine Liste „Meditationen“, in der Atemübungen und neue Meditationen gemeinsam stehen.
2. **Workout:** Teile mit eigener Rundenzahl, darin Schritte, die nach Zeit oder nach Wiederholungen mit „Fertig“ enden, optional rechts und links mit Wechsel.
3. **Gewohnheiten:** eine Karte unter „Heute“ mit den Bausteinen Antwort (Abschließen, Zahl, Stufen oder Skala, Notiz, oder sie füllt sich selbst aus Meditation, Workout oder einem Tracker), Erfüllt-Regel (wann der Tag zählt: eingetragen, mindestens N oder höchstens N), Rhythmus (täglich oder N-mal pro Woche), Verlauf (dauerhaft oder bis zu sechs Stufen nacheinander, jede mit eigener Dauer und eigenem Ziel) und Text des Tages (keiner, immer derselbe oder je Tag ein anderer: Impuls oder Frage).

Plan und Erinnerung (Anstoß) sind keine eigenen Grundformen mehr, sondern Angaben an einem Inhalt: Verlauf und Rhythmus an der Karte, Erinnerung (Uhrzeit, Wochentage) an jedem Inhalt.

Querregeln:

- Der Kalender bleibt unverändert.
- „Füllt sich selbst“ ist die einzige Brücke zwischen den Bereichen (Minuten Meditation, Minuten Workout oder Stand eines Trackers füllen eine Antwort).
- Alles Gelieferte kann Henning löschen oder beenden; Eigenes und Mitgeliefertes bleibt unberührt.
- Der Sperrbildschirm zeigt jede Sitzung.
- Kein Hinweis „von Claude“ in der App (#149).

## Kriterien K1 bis K7

Wörtlich aus dem freigegebenen Kommentar „Schritt 1“ in #209. Jeder Schritt muss sie erfüllen.

- **K1 Claude liefert es:** Die Fähigkeit ist per Lieferung von Claude erreichbar, im selben Schritt. Ohne das ist der Schritt nicht fertig.
- **K2 Kein Zutun:** Nach der Lieferung ist der Inhalt nutzbar, ohne Einstellung in der App; Löschen geht.
- **K3 Kein App-Update:** Probe mit einem Inhalt, den es vorher nie gab, nur über die Beschreibung.
- **K4 Raster statt Einzelfall:** Der Schritt erweitert eine Vorlage um eine Fähigkeit, die mehrere denkbare Inhalte abdeckt (mindestens drei benannte Beispiele).
- **K5 Feste, sehr gute Darstellung:** Claude wählt aus Vorgaben, gestaltet nicht frei; die App kann alles Gelieferte abspielen.
- **K6 Bestand unverändert:** gleiche Übungen, Einträge und Kennungen, durch Tests belegt.
- **K7 Keine neue Anlege-Oberfläche** für neue Formen.

Dazu zwei Regeln für jeden Schritt: „Lieferprobe zuerst“ (erster roter Test ist eine Lieferung von Claude mit einem Inhalt, den es vorher nie gab; grün heißt, sie läuft ohne Zutun im festen Rahmen des Bereichs) und „App und Dienst im selben Schritt“ (kein App-Schritt mit „Lieferung folgt später“).

## Betrachtete Alternativen

| Variante | Kern | Grund |
|---|---|---|
| A drei Rahmen (gewählt) | je Bereich ein fester Rahmen, den Claude füllt; Plan und Erinnerung als Angaben; elf Schritte | Genau das Raster aus dem Ziel: wenige Vorlagen mit fester, sehr guter Darstellung; jeder Schritt beginnt mit einer Lieferprobe |
| B beim Erreichten bleiben | nur die Schritte 1, 2, 3 und 6; vier Schritte | Claude könnte dann alles liefern, was gebaut ist, aber es gäbe keine benannten Meditationen, keine Körperreise, keine Stufen; vom PO nicht gewählt |
| C jetzt aufhören | kein weiterer Schritt; Claude liefert wie vor dem Umbau | Wiederholungen, Seiten, Abschnitte und Kreis gäbe es nur von Hand eingestellt; das Ziel bliebe unerreicht |
| D ein Baukasten für alles | der bisherige Weg: vier Grundformen quer über alle Bereiche (ADR 0001), vierzehn offene Schritte | mächtig auf dem Papier, aber ohne festen Rahmen je Bereich; genau hier lief der Umbau in Einzelfälle |
| E freie Seiten von Claude | Claude gestaltet jede Sitzung selbst, die App zeigt nur an | kippt K5: keine feste, gute Darstellung, kein Sperrbildschirm, kein Eintrag in Health |

Die Begründungen stammen aus der freigegebenen Entwurfsseite (`DOCS/artifacts/konzept-160-app-nach-umbau/index.html`, Abschnitt „Alternativen“). D und die vier Grundformen sind in der ADR 0001 beschrieben.

## PO-Entscheidungen

Henning, 2026-12-05:

- Weg A (drei Rahmen, elf Schritte); B, C, D und E sind verworfen.
- Die Bearbeiten-Oberflächen aus G2 bis G8 werden eingefroren (Empfehlung „einfrieren“ statt Rückbau): Sie bleiben, wie sie sind, bekommen nichts Neues; neue Bausteine kommen nur über Claude. Ein Rückbau findet nicht statt.
- Im Reiter Meditation steht eine Liste „Meditationen“, in der Atemübungen und neue Meditationen gemeinsam stehen (nicht zwei Listen).

## Draußen

Nicht Teil dieses Inhaltsmodells (laut Entwurfsseite): gesprochene Anleitung (später möglich: die App liest den Satz vor), Musik und eigene Aufnahmen, Messung (Puls), Gewichte und Leistung mitschreiben, Strecke, Tempo, Video, Health-Werte, Fotos, Orte, Teilen mit anderen. Teilweise: „Teil endet nach Zeit“ im Workout, Zählwerk in der Meditation.

## Konsequenzen

- Epic #160 wird in elf Schritten neu geschnitten; die Tabelle der Schritte steht im Epic, nicht hier. Jeder Schritt ist ein eigenes Issue mit Bereich, Grundfähigkeit, mindestens drei Beispielinhalten, Lieferprobe, neuen sichtbaren Texten, Abhängigkeiten und Ort.
- App und Dienst entstehen im selben Schritt, wo beide betroffen sind. Der Werkzeugzuschnitt im Dienst (ein Ablauf-Werkzeug für alle Bereiche, ein Werkzeug je Rahmen oder Erweiterung der vorhandenen) wird je Schritt in dessen Analyse entschieden (abgelöst durch den Nachtrag 2026-12). Annahme A-2: In keiner Quelle steht er fest; der Werkzeug-Abgleich der ADR 0001 ist nur noch Ausgangspunkt.
- Annahme A-3: Die festen Regeln der ADR 0001 gelten weiter, weil der PO ihnen nicht widersprochen hat und K6 sie stützt: Leser-Brücke und Bestand, Lieferformat v1 neben v2 mit Versionsabgleich, kein Tracker-Schema V3 ohne neue `TrackerSchemaVn`, Dekodier-Fallback für Codable-Enums, Grenzen (höchstens sechs Claude-Erinnerungen, höchstens zwei neue Gewohnheiten gleichzeitig, Challenge höchstens 90 Tage, kein Leistungsdruck, Claude startet nichts und trägt nichts ein). Der PO hat das nicht gesondert bestätigt. (entschieden, siehe Nachtrag 2026-12)
- Die Zuordnung der vierzehn offenen Issues zu den elf Schritten steht in der Spec `DOCS/specs/features/konzept-209-app-nach-umbau.md`; die Vorarbeit bleibt als Quelle erhalten, kein Zweig wird gelöscht.
- Die Fähigkeit „Ziel, das sich von selbst füllt“ (#172/#176, beide geschlossen) hat ein eigenes Issue im Schritt S8.

## Gekippte frühere Entscheidungen

- ADR 0001: „vier Grundformen quer durch die App“ (Ablauf, Erfassung, Plan, Anstoß) ist abgelöst durch drei Bereiche; Plan und Anstoß sind Angaben.
- ADR 0001: der Satz „Claude und Henning befüllen sie frei“ ist überholt: Neues kommt von Claude.
- ADR 0001: die Umsetzungsreihenfolge G1 bis G27 mit der Claude-Seite am Ende ist abgelöst durch elf Schritte mit Lieferprobe zuerst.
- Konzept §6 (Baukasten) und §10 (Werkzeuge) bleiben abgelöst; ihre Hinweise nennen jetzt ADR 0002.
- Konzept §15 bleibt gültig: Ein offenes Schema wie bei Frieda bleibt verworfen, die App muss jeden Inhalt abspielen können.

## Nachtrag 2026-12: Lieferformat und Werkzeuge

Issue #215 (S0 im Epic #160). Entscheidungen des Tech Leads:

1. **Ein Lieferformat für alle drei Bereiche.** Grundlage ist das vorhandene Format v2 mit Versionsabgleich (#179). Kein zweites Format daneben.
2. **Vorhandene Werkzeuge des Dienstes werden erweitert** (`program_create`, `breath_create`, `tracker_create`, `challenge_create`, `reminder_create`, `item_update`, `item_withdraw`). Kein Sammelwerkzeug für alles. Ein neues Werkzeug nur, wenn die Analyse belegt, dass kein vorhandenes den Rahmen trägt, und dann höchstens eines je Bereich.
3. **Nur Ergänzen, nie Brechen:** Neue Felder sind optional. Jede heute gültige Lieferung bleibt gültig und verhält sich gleich. Unbekannte Felder und unbekannte Aufzählungswerte bringen die App nicht zum Absturz (Dekodier-Fallback), sie meldet ihre Fassung, und der Dienst liefert nur, was die Fassung der App abspielen kann.
4. **Gleiche Dinge heißen überall gleich:** ein Feldname und eine Einheit je Begriff (Dauer, Wiederholungen, Seitenwechsel, Name, Kennung, Text, Erinnerung, Rhythmus) in allen drei Bereichen.
5. **Die festen Regeln der ADR 0001 gelten weiter** (Annahme A-3 der ADR 0002 wird zur Entscheidung): Bestand und Kennungen unverändert, kein Tracker-Schema ohne neue `TrackerSchemaVn`, höchstens sechs Erinnerungen von Claude, höchstens zwei neue Gewohnheiten gleichzeitig, Challenge höchstens 90 Tage, kein Leistungsdruck, Claude startet nichts und trägt nichts ein.
6. **Der Vertrag lebt im Repo und wird je Schritt fortgeschrieben:** Jeder Schritt S1 bis S11 ergänzt seine Felder und Beispiele im selben Änderungssatz wie den Code.

Verworfene Alternativen: (a) Format je Schritt entscheiden, wie in der ADR 0002 vorgesehen: bei parallelen Sitzungen entstehen abweichende Schreibweisen. (b) Ein neues Ablauf-Werkzeug für alle Bereiche: bricht die vorhandenen Werkzeuge und deren Bauplan (`forms`) ohne Gewinn. (c) Das ganze Format für alle elf Schritte jetzt fertig entwerfen: zu viel auf Vorrat, Einzelheiten zeigen sich erst im Schritt.

Beleg für Entscheidung 2: Kein neues Werkzeug nötig (Meditation über `breath_create` mit `sections`, Workout über `program_create` mit `parts`, Gewohnheiten über `challenge_create` und `tracker_create`, Erinnerung über `reminder_create`, Zurückziehen über `item_withdraw`).

Namen und Bausteine stehen in `DOCS/vertrag/lieferformat.md`, die Feldliste in `DOCS/vertrag/felder.json`, die Beispiele in `Contracts/deliveries/vertrag/`.
