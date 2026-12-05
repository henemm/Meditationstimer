# Lieferformat der Beschreibungen

Dieser Vertrag legt fest, wie Claude Inhalte in den drei Bereichen der ADR 0002 (`DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`) beschreibt: Meditation, Workout, Gewohnheiten. Er nennt je Begriff und je Baustein einen Feldnamen, damit alle Schritte S1 bis S11 des Epics #160 gegen dieselben Namen bauen (Issue #215). Die Beispiele (je Schritt eine Lieferprobe) liegen unter `Contracts/deliveries/vertrag/`, die maschinenlesbare Feldliste steht in `DOCS/vertrag/felder.json`. Der Test `server/test/vertrag.test.ts` und das Prüfskript `Scripts/test-vertrag.sh` halten Dokument, Feldliste und Beispiele zusammen.

## Regeln

1. Neue Felder gehören zur Formatfassung 2 (`hhhaven.delivery/2`). Der Dienst schreibt heute `/1`; der Prüfer behandelt `/1` und `/2` gleich. Der Vertrag sagt offen: Was hier „neu“ heißt, nimmt der Dienst heute nicht an (siehe Spalte „heute lieferbar“).
2. **Nur Ergänzen:** Bestandsnamen und Bestandsfelder bleiben gültig und unverändert; keine Umbenennung, kein Entfernen.
3. Der Vertrag legt Namen und Bausteine fest. Grenzen, Wertebereiche und Einzelheiten schärft der jeweilige Schritt (S1 bis S11) in seiner Spec und schreibt sie hier fort.
4. Claude liefert eine Beschreibung (die Werkzeug-Eingabe), nie einen Umschlag. Dienst und Prüfer bauen den Umschlag.
5. Neue Namen werden nur hier und in `felder.json` eingeführt, nie zuerst im Code.
6. S11 braucht nichts am Format: Der Sperrbildschirm zeigt jede Meditation, ohne dass die Beschreibung etwas dazu angibt.
7. Die Beispieldateien zeigen je Schritt eine Lieferprobe; der Test im Dienst prüft, ob der Dienst sie heute annimmt (`deliverableToday`).

## Gemeinsame Begriffe

| Begriff | Feldname | Typ | Einheit |
|---|---|---|---|
| Dauer | `seconds` | ganze Zahl | Sekunden (in neuen Abschnitten; Workout-Schritte behalten `workSeconds`) |
| Wiederholungen | `reps` | ganze Zahl | Anzahl, Ende mit „Fertig“ |
| Seitenwechsel | `bothSides` | Wahrheitswert | erst rechts, dann links |
| Name | `name` | Text | höchstens 40 Zeichen |
| Kennung | `itemId` | Text | `claude.` plus Kleinbuchstaben, Ziffern, Bindestrich |
| Text | `text` | Text | ein Satz oder eine Frage, bis 300 Zeichen |
| Erinnerung | `reminder` | Objekt mit `time`, `weekdays` | Uhrzeit `HH:MM`, englische Wochentage |
| Rhythmus | `rhythm` | Objekt mit `unit`, `times` | `unit` ist `day` oder `week`; `times` Anzahl je Woche |

### Bestand

Weiter gültige Altnamen: `workSeconds`, `restSeconds`, `exerciseId`, `hint`, `inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds`, `rounds`, `steps`, `symbol`, `description`, `title`, `message`, `time`, `weekdays`, `lookbackHours`, `target`, `type`, `breathId`, `programId`, `startDate`, `stages`, `days`, `content`, `impulses`, `moment`, `question`, `goal`, `minutes`, `trackerId`, `mode`, `levels`, `dailyGoal`, `why`, `package`.

Zusatz: `reminder` gilt als Name für die Erinnerung, die mit einem Inhalt zusammen geliefert wird; S10 legt fest, an welchen Werkzeugen. Bis dahin gilt für Erinnerungen an einen bestehenden Inhalt `reminder_create` mit `target`.

## Meditation

Werkzeug `breath_create` (Bestand: `name`, `symbol`, `description`, die vier Atemzeiten und `rounds`); eine Art, eine Liste „Meditationen“. Eine Meditation ist eine Folge `sections`.

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Abschnitt | `sections` (Liste), je Abschnitt optional `title`, `rounds`; an der ganzen Folge `rounds`, `display` (`circle`) | `breath_create` | S2 | nein |
| Stille | `type` mit `silence` im Abschnitt | `breath_create` | S4 | nein |
| Atem | Abschnitt ohne `type` oder `type` mit `breath`; `inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds` | `breath_create` | S2 | nein (ohne Abschnitte: ja, Bestand) |
| Ende nach Zeit | `seconds` im Abschnitt | `breath_create` | S4 | nein |
| Ende auf Tippen | `untilTap` im Abschnitt | `breath_create` | S2 | nein |
| Glocken | `bell` mit `atStart`, `everyMinutes`, `soft` im Abschnitt; `endGong` an der Folge | `breath_create` | S4 | nein |
| Satz je Abschnitt | `text` im Abschnitt | `breath_create` | S5 | nein |

Namen und Begründung: `type` mit `breath` und `silence` benennt die zwei Arten wie die ADR („Stille oder Atem“) und nutzt das Wort `type`, das Ziel und Erinnerungsziel schon tragen. `untilTap` und `display` mit `circle` übernehmen die Namen der App (`BreathSection.untilTap`, `Preset.display`). `bell.everyMinutes` folgt `bellEveryMinutes` der App. `endGong` ist der Schlussgong der ADR. `seconds` und `text` sind Gemeinsame Begriffe. Der Bestandsname `rounds` bleibt. S11 (Sperrbildschirm) ändert nichts am Format und steht deshalb in keiner Zeile; seine Lieferprobe nutzt die Felder von S2.

## Workout

Werkzeug `program_create` (Bestand: `name`, `symbol`, `description`, `rounds`, `steps`).

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Teil | `parts` (Liste) mit je `name`, `steps` | `program_create` | S1 | nein |
| Rundenzahl | `rounds` je Teil (am ganzen Programm: Bestand) | `program_create` | S1 | je Teil nein, am Programm ja |
| Schritt nach Zeit | `exerciseId`, `workSeconds`, `restSeconds`, `hint` | `program_create` | S1 | ja |
| Schritt nach Wiederholungen | `reps` statt `workSeconds`, Ende mit „Fertig“ | `program_create` | S1 | nein |
| Seitenwechsel | `bothSides` am Schritt | `program_create` | S1 | nein |

Ein Programm hat entweder `rounds` und `steps` (Bestand) oder `parts`; ein Schritt mit `reps` trägt `workSeconds` nicht. Das ist die Schärfung durch S1, hier nur als Richtung vermerkt. Workout-Schritte behalten `workSeconds` und `restSeconds` (Nur Ergänzen); der Gemeinsame Begriff `seconds` gilt für neue Zeitfelder.

## Gewohnheiten

Werkzeuge `challenge_create` (mit Stufen, Startdatum) und `tracker_create` (dauerhaft).

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Antwort | `answer` mit `type`: fünf Arten `check` (Abschließen), `count` (Zahl), `levels` oder `scale` (Stufen oder Skala), `note` (Notiz), `auto` (füllt sich selbst, mit `goal`); Zusatz `note` (freiwillige Notiz); Bestand `mode`, `levels`, `dailyGoal` | `tracker_create` | S6 (`scale`, Notiz), S8 (`auto`) | teilweise (Bestand: Zähler, Ja/Nein, Stufen; Ziel-Stufen der Challenge) |
| Erfüllt-Regel | `fulfilled` mit `rule` (`entered`, `atLeast`, `atMost`) und `value` | `tracker_create` | S6 | nein |
| Rhythmus | `rhythm` mit `unit` (`day`, `week`), `times` | `tracker_create` | S9 | nein |
| Verlauf | dauerhaft (`tracker_create`, ohne `stages`) oder `stages` mit `days`, `content` (`challenge_create`, bis 6, höchstens 90 Tage) | `challenge_create`, `tracker_create` | S7 | ja |
| Text des Tages | keiner, `text` (immer derselbe) oder `impulses` mit `text`, `moment`, `question` (je Tag) | `tracker_create`, `challenge_create` | S6 | teilweise (`impulses` ja, `text` nein) |

Namen und Begründung: `answer` und `fulfilled` benennen die ADR-Bausteine „Antwort“ und „Erfüllt-Regel“ kurz; `scale` und `auto` sind die Antwortarten „Skala“ und „füllt sich selbst“; `auto` nutzt das Bestandsfeld `goal` (Minuten Meditation oder Workout, oder Tracker) weiter. `rhythm` mit `unit` und `times` deckt „täglich“ (`unit: day`) und „N-mal pro Woche“ (`unit: week`, `times: N`). Heute lieferbar ist, was die Beispieldateien S3, S7 und S8 zeigen (Stufen, Impulse, Ziel-Stufen); dass daraus bei S7 und S8 kein eigener App-Schritt nötig sein könnte, meldet dieser Schritt an #175 und #213, entscheidet es aber nicht.

## Erinnerung

Werkzeug `reminder_create` (Bestand: `title`, `message`, `time`, `weekdays`, `lookbackHours`, `target`). Neu ist, dass `target` mit `type` `meditation` und `itemId` genau diesen Inhalt öffnet (S10, Beispiel `s10-zazen-25-erinnerung.json`); die Auswahlliste in der App entfällt. Höchstens sechs Erinnerungen von Claude gleichzeitig (Bestand, unverändert). Der Name `reminder` für die mitgelieferte Erinnerung steht in „Gemeinsame Begriffe“.

## Löschen und Beenden

Werkzeug `item_withdraw` (Bestand: `itemId` oder `package`, `why`). Claude zieht nur eigene Lieferungen zurück und löscht nie; Löschen und Beenden in der App macht Henning (S3). Kein neues Feld.

Was Henning in der App löscht oder beendet (#210): eine Challenge beenden (Rahmen weg, Tracker und Einträge bleiben), gelieferte Atemübungen, Programme und Erinnerungen löschen, je mit Rückfrage; Mitgeliefertes (Erkennung per `id`) zeigt kein „Löschen“. Liefert Claude dieselbe `itemId` mit neuer `deliveryId` erneut, erscheint der Inhalt wieder (keine Grabstein-Liste). Das Format ändert sich nicht; neue Beispieldatei `Contracts/deliveries/valid/challenge-handy-essen.json`.
