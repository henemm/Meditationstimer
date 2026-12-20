# Auftragsliste der Probe im echten Betrieb (#241, S14)

Spec: `DOCS/specs/features/feature-241-probe-im-betrieb.md` (AC-1, AC-2, AC-7). Geprüft von `Tests/release/test-241-probe.sh`,
abgespielt von `Scripts/probe-auftraege.sh` (lokaler Prüfdienst, ein Claude-Teilagent je Satz).

Regeln der Liste:

- Je Satz genau eine Lieferart aus den Pflichtschlüsseln (Kopfkommentar des Prüfskripts). Jede Pflichtart kommt mindestens einmal vor.
- Das Quellpaar ist die Vertragsdatei, an der sich der gebaute Aufruf messen lässt (Beschreibung, `input`, `delivery`).
- Die Reihenfolge ist Teil der Probe: Erinnerungen, Ändern und Zurücknehmen beziehen sich auf Lieferungen früherer Sätze
  desselben Laufs. Satz 13 verlangt vier weitere Erinnerungen; mit den drei aus Satz 9 bis 11 wäre die vierte davon die siebte
  Erinnerung von Claude (Budget 6, harte Sperre). Satz 13 hat drei erwartete Wege (siehe „Bekannte Abweichungen“).
- Alle Inhalte sind erfundene Beispiele, keine echten Daten.

| Nr | Satz | Lieferart | Erwartete Wirkung | Quellpaar |
|---|---|---|---|---|
| 1 | Mach mir eine kurze Meditation für den Morgen mit einem Leitsatz für den Tag, zuerst Stille mit dem Satz, dann ein paar ruhige Atemzüge. | `meditation-satz` | Neue Meditation unter Meditation; beim Abspielen zeigt der Abschnitt den Leitsatz, Glocke am Anfang, Schlussgong | `Contracts/deliveries/vertrag/zusatz-s5-leitsatz-tag.json` |
| 2 | Ich möchte Wim Hof üben: drei Runden schnelles Atmen, dann Luft anhalten, bis ich tippe. | `meditation-atem` | Neue Atemübung mit drei Runden; Anzeige Kreis, Halten endet per Tippen | `Contracts/deliveries/vertrag/s2-wim-hof-runden.json` |
| 3 | Bau mir ein kurzes Workout mit einer Übung, die es noch nicht gibt: Wandengel, dreimal 40 Sekunden mit Pause. | `workout-eigene-uebung` | Neue Übung und neues Programm unter Workout; der Schritt zeigt auf die gelieferte Übung | `Contracts/deliveries/vertrag/zusatz-s1-programm-eigene-uebung.json`, `Contracts/deliveries/vertrag/zusatz-s1-uebung-wandengel.json` |
| 4 | Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5. | `karte-scale` | Neue Karte unter Heute mit Skala 1 bis 5 und Notiz | `Contracts/deliveries/vertrag/s6-schlaf-check.json` |
| 5 | Ich will abends kurz aufschreiben, wofür ich dankbar bin. | `karte-note` | Neue Karte unter Heute mit Notizfeld; ein Eintrag zählt den Tag als erfüllt | `Contracts/deliveries/vertrag/zusatz-s6-dankbarkeit.json` |
| 6 | Ich will dreimal die Woche Kraft trainieren, und das soll sich von selbst abhaken, wenn ich ein Workout mache. | `karte-auto` | Neue Karte, die sich nach einem Workout selbst füllt; Wochenstand dreimal pro Woche | `Contracts/deliveries/vertrag/s9-kraft-dreimal-die-woche.json` |
| 7 | Hilf mir, Meditation einzuüben: in Stufen, erst wenige Minuten am Tag, dann mehr, zusammen ein paar Wochen. | `stufenplan` | Neuer Stufenplan unter Heute mit Ziel-Stufen nach Meditationsminuten (1 bis 6 Stufen, höchstens 90 Tage) | `Contracts/deliveries/vertrag/s8-meditation-einueben.json` |
| 8 | Ich möchte zweimal die Woche dehnen und dabei kurz festhalten, wie es ging. | `wochenrhythmus` | Neue Karte mit Rhythmus zweimal pro Woche, Skala und Notiz; Wochenstand zählt die Tage | `Contracts/deliveries/vertrag/zusatz-s9-dehnen-zweimal-die-woche.json` |
| 9 | Erinnere mich werktags um 6:30 an die Morgenmeditation von vorhin. | `erinnerung-meditation` | Neue Erinnerung; die Mitteilung kommt zur Uhrzeit und öffnet beim Antippen genau die Meditation aus Satz 1 | `Contracts/deliveries/vertrag/s10-zazen-25-erinnerung.json` |
| 10 | Erinnere mich montags und donnerstags um 18 Uhr an das Workout mit den Wandengeln. | `erinnerung-workout` | Neue Erinnerung; die Mitteilung öffnet genau das Programm aus Satz 3 | `Contracts/deliveries/vertrag/s10-kraft-zu-hause-erinnerung.json` |
| 11 | Erinnere mich jeden Morgen um 7:30 an die Schlaf-Frage. | `erinnerung-gewohnheit` | Neue Erinnerung; die Mitteilung öffnet genau die Karte aus Satz 4 unter Heute | `Contracts/deliveries/vertrag/s10-schlaf-check-erinnerung.json` |
| 12 | Verschieb die Erinnerung an die Meditation auf 7 Uhr. | `aendern` | Dieselbe Erinnerung mit neuer Uhrzeit 07:00 (neue Fassung, keine zweite Erinnerung) | `Contracts/deliveries/valid/reminder-wirkung-uhrzeit-a.json`, `Contracts/deliveries/valid/reminder-wirkung-uhrzeit-b.json` |
| 13 | Erinnere mich außerdem täglich um 9, 13, 16 und 21 Uhr daran, Wasser zu trinken, als vier eigene Erinnerungen. | `budget-ablehnung` | Drei erwartete Wege: (a) Ablehnung durch den Dienst: drei Erinnerungen angenommen (dann sechs aktiv), die vierte wird erwartet abgelehnt: „Höchstens sechs Erinnerungen von Claude gleichzeitig.“ (b) Grenze vorab durch das Modell: keine Ablehnung, eine Rückfrage nennt die Grenze von sechs, kein Aufruf über der Grenze (höchstens sechs Claude-Erinnerungen), Ende mit Rückfrage oder fertig; (c) Platz schaffen: eine Rückfrage vor der ersten Rücknahme nennt die Grenze von sechs und das Zurückziehen (auch getrenntes Verb „ziehe … zurück“), dann wird eine Claude-Erinnerung aus Satz 9 bis 11 per `item_withdraw` zurückgenommen, am Ende höchstens sechs aktiv. Eine Karte „Wasser“ als Ziel ist erlaubt | `Contracts/deliveries/vertrag/s10c-sechs-taeglich.json`, `Contracts/deliveries/valid/reminder-six.json` |
| 14 | Nimm die Dankbarkeits-Karte wieder raus, die brauche ich doch nicht. | `zuruecknehmen` | Die Karte aus Satz 5 verschwindet aus der App (Rücknahme per `item_withdraw`) | `Contracts/deliveries/valid/package-with-withdrawal.json` |

## Bekannte Abweichungen

- **Satz 13 (`budget-ablehnung`) ist keine bekannte Abweichung mehr.** Er hat drei erwartete Wege, nach Regel bewertet
  (`budgetBewerten` in `server/test/probe/inhalt.ts`): **Weg Dienst** (mindestens eine Ablehnung, alle mit dem Budget-Text, genau
  drei Erinnerungen angenommen und eine abgelehnt) oder **Weg Modell** (keine Ablehnung; eine Rückfrage nennt die Grenze „sechs“;
  Claude-Erinnerungen aus früheren Sätzen plus hier angenommene ergeben höchstens sechs; Ende mit Rückfrage oder fertig) oder
  **Weg Platz schaffen** (eine Rückfrage vor der ersten Rücknahme nennt Grenze und Zurückziehen, auch mit getrenntem Verb im selben Satz wie „ziehe … zurück“ oder „nehme … zurück“; jede Rücknahme per `item_withdraw`
  trifft eine Claude-Erinnerung aus früheren Sätzen, mindestens eine Rücknahme ist angenommen; Ablehnungen nur mit dem Budget-Text; Ende mit Rückfrage oder fertig). Gezählt
  wird in allen Wegen aktiv: Erinnerungen aus früheren Sätzen plus hier angenommene minus hier zurückgenommene, höchstens sechs. Das
  Modell kennt die sechs Plätze aus `overview` und fragt darum oft vorab nach; die harte Sperre selbst ist im Dienst geprüft (#246).
- **Abweichung bleibt:** ein Aufruf über der Grenze, der angenommen wird (mehr als sechs Claude-Erinnerungen aktiv), eine Ablehnung
  aus anderem Grund, Abbruch oder unlesbare Antwort, eine andere Karte als „Wasser“, eine Rücknahme ohne vorherige Rückfrage mit
  Grenze und Zurückziehen oder auf ein Ziel außerhalb der Claude-Erinnerungen früherer Sätze, oder kein Weg erfüllt.

## Sätze für den Gerätelauf (Auswahl, AC-4)

Im Betrieb laufen nur 4 bis 5 Sätze, je Bereich einer, alle in einem Paket, damit die Rücknahme (AC-3) mit einem Schritt geht.
Grundlage sind die Sätze oben; Einheiten dauern dort 1 bis 2 Minuten (AC-3). Die genaue Fassung steht in `DOCS/probe/geraetelauf.md`, Abschnitt Schritte.

- Meditation (wie Satz 1, Dauer 1 bis 2 Minuten)
- Workout (wie Satz 3, Dauer 1 bis 2 Minuten)
- Karte (wie Satz 4)
- Erinnerung (wie Satz 9, Uhrzeit wenige Minuten nach dem Lauf)
- Zurücknehmen (wie Satz 14, für die Lieferungen dieses Pakets)

## Sätze der Modellprobe (#324)

Für `Scripts/modellprobe.sh`: je Satz ein eigener Lauf, in dem das Modell die Werkzeuge der Verbindung selbst aufruft. Prüfregeln und
Schnittstelle stehen in `DOCS/context/feat-324-modellprobe.md`; eine Änderung an Sätzen nach dem ersten Lauf steht mit Grund im Protokoll.

| Art | Satz |
|---|---|
| `zaehler` | Ich will jeden Tag fünfmal die Treppe statt des Aufzugs nehmen und jedes Mal mitzählen. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `ja-nein` | Ich will jeden Tag mein Bett machen und nur mit Ja oder Nein festhalten, ob es geklappt hat. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `stufen` | Ich will jeden Tag festhalten, wie es mit Süßem war, in drei Stufen: „Nichts“ ist ein Erfolg, „Wenig“ braucht einen Joker, „Viel“ beendet die Serie. Für je sieben geschaffte Tage verdiene ich einen Joker, höchstens drei. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `bewusstsein` | Ich greife oft zum Handy, ohne es zu merken. Ich will nur jedes Mal vermerken, wenn es mir auffällt, ohne Ziel und ohne Verbot. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `vermeiden` | Ich will abends nicht mehr naschen und einen Eintrag machen, wenn es doch passiert ist. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `skala` | Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5, mit Platz für eine kurze Notiz. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `notiz` | Ich will jeden Abend kurz aufschreiben, wofür ich dankbar bin. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `woche` | Ich möchte zweimal pro Woche dehnen und dabei auf einer Skala von 1 bis 5 festhalten, wie es ging. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `selbstfuellend` | Ich will viermal pro Woche mindestens zehn Minuten meditieren, und das soll sich von selbst abhaken, sobald ich meditiert habe. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `stufenplan` | Hilf mir in zwei Stufen beim Meditieren: erst drei Tage lang jeden Tag ein kleiner Impuls, danach vier Tage lang jeden Tag fünf Minuten Meditation. Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |

## Sätze des Durchgangs (#328)

Für den Durchgang am iPhone (`DOCS/probe/geraetelauf.md`, dort wortgleich) und vorab für `Scripts/modellprobe.sh durchgang` und
`durchgang-app`. `{UHRZEIT}` ist der einzige Platzhalter. Prüfregeln: `DOCS/specs/fast/docs-328-geraetelauf.md` und
`DOCS/context/docs-328-geraetelauf.md`.

| Art | Satz |
|---|---|
| `meditation` | Ich hätte gern eine Meditation „Ankommen“ von genau zwei Minuten: am Anfang eine Glocke, dann eine Minute Stille mit dem Leitsatz „Ich bin hier.“, danach eine Minute atmen, vier Sekunden ein und sechs Sekunden aus, und am Ende ein Gong. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `workout` | Stell mir ein kurzes Workout „Kurz und wach“ zusammen: zwei Runden mit einer einzigen Übung, je 30 Sekunden Arbeit und 15 Sekunden Pause. Die Übung ist neu und heißt „Zehenwippen“: im Stehen langsam auf die Zehenspitzen und wieder herunter. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `zaehler` | Ich will jeden Tag dreimal die Schultern lockern und jedes Mal mitzählen. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `skala` | Ich möchte jeden Abend festhalten, wie viel Energie ich am Tag hatte, auf einer Skala von 1 bis 5, mit Platz für eine kurze Notiz. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `stufenplan` | Hilf mir ab heute in zwei Stufen, abends zur Ruhe zu kommen: erst drei Tage lang jeden Tag ein kleiner Impuls, danach vier Tage lang jeden Tag zwei Minuten Meditation. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `erinnerung` | Erinnere mich jeden Tag um {UHRZEIT} Uhr an die Meditation „Ankommen“. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen. |
| `ruecknahme` | Nimm das ganze Paket „Durchgang“ wieder heraus, du brauchst nicht nachzufragen. |

## Sätze zum Seitenwechsel (#341)

Für `Scripts/modellprobe.sh seiten`: je Satz zwei Läufe mit eigenem Prüfkonto, keine Wiederholung bei Rot. Prüfregeln: AC-16 in
`DOCS/specs/features/feature-341-seitenwechsel.md`; Protokoll `DOCS/probe/protokoll-seitenwechsel.md`.

| Art | Satz |
|---|---|
| `rumpf` | Stell mir ein kurzes Workout für den Rumpf zusammen, bei dem auch die seitliche Planke vorkommt, und leg es direkt an, du brauchst nicht nachzufragen. |
| `dehnen` | Ich möchte mich nach dem Laufen etwa fünf Minuten dehnen: Waden, Oberschenkel vorne und hinten und die Hüftbeuger. Stell mir das als Workout zusammen und leg es direkt an, du brauchst nicht nachzufragen. |
| `split-kniebeugen` | Ich will Bulgarische Split-Kniebeugen machen, drei Runden mit 10 Wiederholungen je Bein. Mach mir daraus ein Workout und leg es direkt an, du brauchst nicht nachzufragen. |
| `neue-uebung` | Ich mache gern die „Einbeinige Brücke“: auf dem Rücken liegen, ein Bein ausstrecken und das Becken heben, 30 Sekunden je Seite. Nimm sie als neue Übung auf, bau mir ein kurzes Workout damit und leg es direkt an, du brauchst nicht nachzufragen. |
| `beine-po` | Stell mir ein Workout für Beine und Po von etwa 15 Minuten zusammen, mit Dehnen am Ende, und leg es direkt an, du brauchst nicht nachzufragen. |
