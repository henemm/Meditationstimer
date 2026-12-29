# Lieferformat der Beschreibungen

Dieser Vertrag legt fest, wie Claude Inhalte in den drei Bereichen der ADR 0002 (`DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`) beschreibt: Meditation, Workout, Gewohnheiten. Er nennt je Begriff und je Baustein einen Feldnamen, damit alle Schritte S1 bis S11 des Epics #160 gegen dieselben Namen bauen (Issue #215). Die Beispiele (je Schritt eine Lieferprobe) liegen unter `Contracts/deliveries/vertrag/`, die maschinenlesbare Feldliste steht in `DOCS/vertrag/felder.json`. Der Test `server/test/vertrag.test.ts` und das Prüfskript `Scripts/test-vertrag.sh` halten Dokument, Feldliste und Beispiele zusammen.

## Regeln

1. Neue Felder gehören zur Formatfassung 2 (`hhhaven.delivery/2`). Der Dienst schreibt `/2`, sobald eine Lieferung neue Felder enthält, die er annimmt (seit S1: `parts`, `reps`, `bothSides`; seit S2: `sections`, `display`; seit S4: `endGong`; seit S10: `itemId` im `target` einer Erinnerung), sonst `/1`. Fassung 3 (`hhhaven.delivery/3`, #342): Der Dienst schreibt `/3`, sobald eine Erinnerung ohne `target` oder mit einem Stufenplan als Ziel (`target.type` `challenge`) in der Lieferung steht; Bestandslieferungen und Erinnerungen mit anderem Ziel bleiben `/1` bzw. `/2`. Der Prüfer behandelt `/1`, `/2` und `/3` gleich. Der Vertrag sagt offen: Was hier „neu“ heißt, nimmt der Dienst heute nicht an (siehe Spalte „heute lieferbar“).
2. **Nur Ergänzen:** Bestandsnamen und Bestandsfelder bleiben gültig und unverändert; keine Umbenennung, kein Entfernen.
3. Der Vertrag legt Namen und Bausteine fest. Grenzen, Wertebereiche und Einzelheiten schärft der jeweilige Schritt (S1 bis S11) in seiner Spec und schreibt sie hier fort.
4. Claude liefert eine Beschreibung (die Werkzeug-Eingabe), nie einen Umschlag. Dienst und Prüfer bauen den Umschlag.
5. Neue Namen werden nur hier und in `felder.json` eingeführt, nie zuerst im Code.
6. S11 braucht nichts am Format: Der Sperrbildschirm zeigt jede Meditation, ohne dass die Beschreibung etwas dazu angibt.
7. Die Beispieldateien zeigen je Schritt eine Lieferprobe; der Test im Dienst prüft, ob der Dienst sie heute annimmt (`deliverableToday`).
8. **Hinweis bei wartenden Lieferungen (#259):** `delivery_status` gibt jeder Lieferung im Zustand `waiting`, deren Fassung `hhhaven.delivery/2` ist, das Feld `note` mit: „Braucht eine App, die Fassung 2 annimmt; eine ältere App bekommt diese Lieferung nicht.“ Bei Fassung 3 (#342) lautet `note` ebenso, mit „Fassung 3“. Bei Fassung 1 und in jedem anderen Zustand fehlt `note`. Es gehört zur Antwort des Werkzeugs, nicht zur Beschreibung.

## Gemeinsame Begriffe

| Begriff | Feldname | Typ | Einheit |
|---|---|---|---|
| Dauer | `seconds` | ganze Zahl | Sekunden (in neuen Abschnitten; Workout-Schritte behalten `workSeconds`) |
| Wiederholungen | `reps` | ganze Zahl | Anzahl, Ende mit „Fertig“ |
| Seitenwechsel | `bothSides` | Wahrheitswert | erst rechts, dann links |
| Name | `name` | Text | höchstens 40 Zeichen |
| Kennung | `itemId` | Text | `claude.` plus Kleinbuchstaben, Ziffern, Bindestrich |
| Text | `text` | Text | ein Satz oder eine Frage, bis 300 Zeichen (seit S5 auch im Abschnitt einer Meditation) |
| Erinnerung | `reminder` | Objekt mit `time`, `weekdays` | Uhrzeit `HH:MM`, englische Wochentage |
| Rhythmus | `rhythm` | Objekt mit `unit`, `times` | `unit` ist heute nur `week` (täglich = Feld weglassen); `times` Anzahl je Woche, 1 bis 7 |

### Bestand

Weiter gültige Altnamen: `workSeconds`, `restSeconds`, `exerciseId`, `hint`, `inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds`, `rounds`, `steps`, `symbol`, `description`, `title`, `message`, `time`, `weekdays`, `lookbackHours`, `target`, `type`, `breathId`, `programId`, `startDate`, `stages`, `days`, `content`, `impulses`, `moment`, `question`, `goal`, `minutes`, `trackerId`, `mode`, `levels`, `dailyGoal`, `why`, `package`.

Zusatz: `reminder` gilt als Name für die Erinnerung, die mit einem Inhalt zusammen geliefert wird. Seit S10 gilt: Erinnerungen liefert `reminder_create` mit `target` (`type` und `itemId` des Inhalts); in einer Lieferung kann die Erinnerung neben ihrem Inhalt stehen.

## Meditation

Werkzeug `breath_create` (Bestand: `name`, `symbol`, `description`, die vier Atemzeiten und `rounds`); eine Art, eine Liste „Meditationen“. Eine Meditation ist eine Folge `sections`.

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Abschnitt | `sections` (Liste, 1 bis 30 Abschnitte seit S5), je Abschnitt optional `rounds` und (seit S4) `title`; an der ganzen Folge `rounds`, `display` (`circle`) | `breath_create` | S2 | ja |
| Stille | `type` mit `silence` im Abschnitt | `breath_create` | S4 | ja |
| Atem | Abschnitt ohne `type` oder `type` mit `breath`; `inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds` | `breath_create` | S2 | ja (auch ohne Abschnitte, Bestand) |
| Ende nach Zeit | `seconds` im Abschnitt | `breath_create` | S4 | ja |
| Ende auf Tippen | `untilTap` im Abschnitt | `breath_create` | S2 | ja |
| Glocken | `bell` mit `atStart`, `everyMinutes` im Abschnitt; `endGong` an der Folge | `breath_create` | S4 | ja |
| Satz je Abschnitt | `text` im Abschnitt; `soft` in `bell` | `breath_create` | S5 | ja |

Namen und Begründung: `type` mit `breath` und `silence` benennt die zwei Arten wie die ADR („Stille oder Atem“) und nutzt das Wort `type`, das Ziel und Erinnerungsziel schon tragen. `untilTap` und `display` mit `circle` übernehmen die Namen der App (`BreathSection.untilTap`, `Preset.display`). `bell.everyMinutes` folgt `bellEveryMinutes` der App. `endGong` ist der Schlussgong der ADR. `seconds` und `text` sind Gemeinsame Begriffe. Der Bestandsname `rounds` bleibt. S11 (Sperrbildschirm) ändert nichts am Format und steht deshalb in keiner Zeile; seine Lieferprobe nutzt die Felder von S2.

Schärfung durch S2 (#180), geprüft im Prüfer (`Contracts/validator`) und im App-Leser:

- **Atemübung:** entweder flach (Bestand: die vier Atemzeiten und `rounds` 1 bis 99) oder `sections`; flache Zeitfelder und `sections` zusammen sind ein Fehler.
- **`sections`:** 1 bis 5 Abschnitte, seit S5 1 bis 30 (Mindestinhalt seit S4: siehe unten). `rounds` an der Folge (nur mit `sections`) ist optional, 1 bis 10, fehlt = 1.
- **Atem-Abschnitt:** `inhaleSeconds` 1 bis 60 und `exhaleSeconds` 1 bis 60 (Pflicht), `holdInSeconds` und `holdOutSeconds` 0 bis 60 (optional, fehlt = 0), `rounds` 1 bis 99 (optional, fehlt = 1).
- **Halten bis Tippen:** ein Abschnitt nur mit `untilTap` (`true`), ohne weitere Felder.
- **Ausgerollt:** Runden der Folge × Abschnitte höchstens 30.
- **Gesamtzeit:** höchstens 3600 s; je Atem-Abschnitt (Einatmen + Halten + Ausatmen + Halten) × `rounds`, Halten bis Tippen zählt 0; Summe mal Runden der Folge.
- **`display`:** nur `circle`, mit und ohne `sections`; fehlt es bei einer Aktualisierung (höhere `revision`), bleibt die Darstellung in der App.
- **`title` je Abschnitt:** seit S4 angenommen (siehe unten).
- **Fassung:** Der Dienst schreibt `hhhaven.delivery/2`, sobald `sections` oder `display` vorkommen; flache Atemübungen ohne beide bleiben `/1`.
- **In der App:** Folgerunden werden beim Annehmen zu einer flachen Abschnittsfolge ausgerollt (Folgerunden × Abschnitte). Ein einzelner Atem-Abschnitt mit Folgerunde 1 bleibt flach.

Schärfung durch S4 (#211), geprüft im Prüfer (`Contracts/validator`), im Schema und im App-Leser; die Regeln aus S2 gelten weiter, soweit hier nichts anderes steht:

- **Abschnittsart:** `type` optional, `breath` (Standard, wenn das Feld fehlt) oder `silence`; andere Werte sind ein Fehler.
- **Stille-Abschnitt:** `type` `silence`, `seconds` 1 bis 3600 (Pflicht), `bell` und `title` optional; keine Atemzeiten, kein `rounds`, kein `untilTap`. „Stille bis Tippen“ gibt es nicht; Stille hat immer `seconds`, Halten bis Tippen ist ein eigener Abschnitt (Ablehnung: `Contracts/deliveries/invalid/breath-untiltap-in-silence.json`).
- **`bell`:** Objekt, nur im Stille-Abschnitt; `atStart` Wahrheitswert (fehlt = `false`), `everyMinutes` 1 bis 60 (fehlt = keine Intervallglocke); `soft` seit S5 (siehe unten), andere Felder sind unbekannt; ein leeres Objekt heißt keine Glocke.
- **Intervallglocken:** bei `everyMinutes` m klingt die Glocke nach m, 2m, … Minuten ab Abschnittsbeginn, solange die Zeit kleiner als `seconds` ist; genau am Abschnittsende entfällt sie (dort klingt die Glocke des nächsten Abschnitts oder der Schlussgong).
- **`title`:** optional im Atem- und im Stille-Abschnitt, 1 bis 40 Zeichen; nicht im Abschnitt „Halten bis Tippen“. `text` im Abschnitt: seit S5 (siehe unten).
- **`endGong`:** Wahrheitswert an der Meditation, optional, fehlt = `true`; mit und ohne `sections`.
- **Folge:** 1 bis 30 Abschnitte (Grenze seit S5, siehe unten), mindestens einer mit Atem oder Stille (nur „Halten bis Tippen“ bleibt ein Fehler).
- **Gesamtzeit:** höchstens 3600 s; Stille zählt `seconds`, Atem wie S2, Halten bis Tippen 0; Summe mal Runden der Folge. Ausgerollt weiter höchstens 30 (Glocken zählen nicht als Abschnitt).
- **Fassung:** `hhhaven.delivery/2`, sobald `sections`, `display` oder `endGong` vorkommt; eine flache Atemübung mit `endGong` geht nie an eine App, die nur `/1` kennt.
- **In der App:** Stille wird im Ablauf zu Glocke am Anfang, Stille-Stücken und Glocken-Schritten ausgerollt; die Liste heißt „Meditationen“. Stille-Abschnitte werden immer als Folge gespeichert, auch ein einzelner.

Schärfung durch S5 (#212), geprüft im Prüfer (`Contracts/validator`), im Schema und im App-Leser; die Regeln aus S2 und S4 gelten weiter, soweit hier nichts anderes steht:

- **`text` im Abschnitt:** optional im Atem- und im Stille-Abschnitt, 1 bis 300 Zeichen (leer oder nur Leerzeichen: `TEXT_EMPTY`, länger: `TEXT_TOO_LONG`); nicht im Abschnitt „Halten bis Tippen“ (dort „nicht vorgesehen“).
- **`bell.soft`:** Wahrheitswert, optional, nur im Stille-Abschnitt innerhalb von `bell`; fehlt = `false` (normale Lautstärke); wirkt auf die Glocke am Anfang und die Intervallglocken des Abschnitts. `bell` im Atem-Abschnitt bleibt ein Fehler.
- **Folge:** 1 bis 30 Abschnitte (bisher 1 bis 5); mindestens einer mit Atem oder Stille. Bei 31: „Die Folge hat 31 Abschnitte, erlaubt sind 1 bis 30.“ Ausweg: Kürze die Folge oder fasse Abschnitte zusammen.
- **Ausgerollt und Gesamtzeit:** unverändert, Runden der Folge × Abschnitte höchstens 30, höchstens 3600 s.
- **Fassung:** `hhhaven.delivery/2` (unverändert; `sections` löst `/2` schon aus).
- **In der App:** Der Satz steht unter dem Ring, die Restzeit bleibt in der Ringmitte; die Glocke ist `glocke` (ein Schlag der Glocke, die dreimal schlagend den Ausklang ankündigt, #340), die leise Glocke derselbe Klang mit halber Lautstärke. Abschnitte mit `text` oder `bell.soft` werden immer als Folge gespeichert. Startgong (#308): Die allererste Glocke der Sitzung (Stille-Abschnitt mit `bell.atStart` als erster Schritt) ist der große Gong `gong-ende`, mit `bell.soft` leiser; alle weiteren Glocken (spätere Abschnitte, Folgerunden, Intervallglocken) bleiben `glocke`. Das Format bleibt unverändert.

S11 (#202): Sperrbildschirm. Fortschreibung ohne Formatänderung (Regel 6):

- **Keine neuen Felder**, keine neue Formatfassung; `felder.json` bleibt unverändert.
- **Abgeleitet aus dem Ablauf:** Die Abschnittszeile entsteht aus Abschnittsnummer und Titel, „Stille“, Atemmuster oder „Luft anhalten“ (Halten bis Tippen). Groß steht die Restzeit des Abschnitts über alle seine Runden (Glocken zählen 0 s), klein die Restzeit der Sitzung; sie entfällt, solange noch ein Halten bis Tippen folgt. Beim Halten zählt die Zeit seit Beginn hoch.
- **Satz je Abschnitt** (S5, `text`) erscheint dort nicht.
- **Lieferprobe:** `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json` bleibt lieferbar (`deliverableToday` unverändert, Felder aus S2).

Paare aus Eingabe und Lieferung (S12 Schnitt 3, #235), alle unter `Contracts/deliveries/vertrag/`, 14 Paare: die Lieferproben `s2-wim-hof-runden.json`, `s4-zazen-25.json`, `s5-koerperreise-am-abend.json`, `s11-wim-hof-sperrbildschirm.json` und zehn Rasterbeispiele `zusatz-s2-anhalte-tabelle.json`, `zusatz-s2-abendatem-kreis.json`, `zusatz-s2-kreis-flach.json`, `zusatz-s4-gehmeditation.json`, `zusatz-s4-sitzen-ausklang.json`, `zusatz-s4-einschlafen-still.json`, `zusatz-s4-stille-kurz.json`, `zusatz-s5-metta.json`, `zusatz-s5-muskelentspannung.json`, `zusatz-s5-leitsatz-tag.json` (Eingabe aus dem gleichnamigen `valid/breath-…`). Paar-Format wie bei S9: neben `input` das `delivery`, das der Dienst mit `breath_create` daraus erzeugt (feste `itemId` und `deliveryId` je Paar; S11 hat eine andere `itemId` als S2), dazu `variants` (je eine geänderte Angabe `change` mit `path` und `value` oder `remove`, und ihre Lieferung), bei den vier Lieferproben `update` (Eingabe und Lieferung für `item_update`, Revision 2 mit `basedOnRevision` 1) und `withdraw` (für `item_withdraw`, `kind` `withdrawal`). Der Dienst-Test `server/test/kette-meditation.test.ts` erzeugt jede dieser Lieferungen aus der Eingabe und verlangt für jede Variante eine andere Lieferung als die Basis; die UI-Tests der App speisen genau sie ein. `type` gibt es nur im Abschnitt: eine flache Atemübung mit `type` lehnt der Dienst ab (Feld nicht vorgesehen), `type` `breath` am Atem-Abschnitt ändert am Ablauf nichts (Variante `type-breath` in `zusatz-s2-abendatem-kreis.json`).

### Satz für die freie Meditation (#396)

Werkzeug `meditation_text_set` (Eingabe `text`, `why`). Claude setzt den Satz, der in der offenen Meditation über dem Ring steht (in der App der Satz oder das Mantra im Meditations-Tab), nur auf Bitte von Henning im Gespräch; einen automatischen Wechsel ohne Bitte gibt es nicht (PO-Wahl Variante A, #394).

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Satz für die freie Meditation | `text` (Gemeinsamer Begriff, 1 bis 300 Zeichen) in einem Eintrag `kind` `meditationText` | `meditation_text_set` | S5 | ja |

Regeln, geprüft im Prüfer (`Contracts/validator`), im Schema und im App-Leser:

- **Eintrag:** `kind` `meditationText` mit `itemId`, `revision` und `text`; andere Felder sind unbekannt. `text` 1 bis 300 Zeichen (leer oder nur Leerzeichen: `TEXT_EMPTY`, länger: `TEXT_TOO_LONG`). Höchstens ein solcher Eintrag je Lieferung.
- **Fassung:** Der Dienst schreibt `hhhaven.delivery/4` und liefert nur an Apps, die `4` melden; eine ältere App bekommt den Satz nicht (er bleibt `waiting`, `delivery_status` zeigt den Hinweis aus Regel 8 mit „Fassung 4“).
- **In der App:** Der gelieferte Satz ersetzt den Satz im Meditations-Tab (gekürzt und getrimmt wie eine Eingabe von Henning) und steht beim nächsten Start über dem Ring; eine laufende Meditation behält ihren Satz. Kein Hinweis auf die Herkunft. Die App merkt sich den Satz von vorher (auch „kein Satz“).
- **Rücknahme:** `item_withdraw` mit der `itemId` stellt den Satz von vorher wieder her. Hat Henning den Satz inzwischen selbst geändert, bleibt sein Satz (keine Wirkung). Ein neuer Satz von Claude ersetzt den vorigen; die Rücknahme des neuen stellt dann den Satz von vor dem neuen wieder her.
- **Aktualisierung:** `item_update` mit `fields` `{text}` ändert den Satz derselben `itemId`; der Satz von vorher bleibt der von vor der ersten Fassung.
- **Abschrift:** Auf oberster Ebene `meditationText` mit `text` (aktueller Satz) und `itemId`, solange der Satz unverändert von Claude stammt; ohne Satz fehlt das Feld. So sieht Claude den Satz, bevor es einen neuen vorschlägt. `text` hat dieselbe Form wie `intention.text` an einer Meditations-Sitzung (#395, einzeilig, ohne Steuerzeichen; Schema `$defs/sentence`): `meditationText` ist der Satz jetzt, `intention` der Satz, mit dem eine vergangene Sitzung lief, samt Rückblick. Beispiele: `Contracts/transcript/v2/valid/meditation-text.json`, `invalid/meditation-text-multiline.json`.

Beispiel: `zusatz-s5-satz-gelassenheit.json` (Paar mit Variante `text-anders` und `withdraw`).

## Workout

Werkzeug `program_create` (Bestand: `name`, `symbol`, `description`, `rounds`, `steps`).

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Teil | `parts` (Liste) mit je `name`, `steps` | `program_create` | S1 | ja |
| Rundenzahl | `rounds` je Teil (am ganzen Programm: Bestand) | `program_create` | S1 | ja |
| Schritt nach Zeit | `exerciseId`, `workSeconds`, `restSeconds`, `hint` | `program_create` | S1 | ja |
| Schritt nach Wiederholungen | `reps` statt `workSeconds`, Ende mit „Fertig“ | `program_create` | S1 | ja |
| Seitenwechsel | `bothSides` am Schritt | `program_create` | S1 | ja |

Workout-Schritte behalten `workSeconds` und `restSeconds` (Nur Ergänzen); der Gemeinsame Begriff `seconds` gilt für neue Zeitfelder.

Schärfung durch S1 (#193), geprüft im Prüfer (`Contracts/validator`) und im App-Leser:

- **Programm:** entweder `rounds` (1 bis 99) und `steps` (1 bis 40), oder `parts`; beides zugleich oder keines von beiden ist ein Fehler.
- **`parts`:** 1 bis 8 Teile; je Teil `name` (Text, höchstens 40 Zeichen, nicht leer), `rounds` (1 bis 99), `steps` (1 bis 40).
- **Schritt:** `exerciseId` (Pflicht), `restSeconds` (0 bis 600, Pflicht), `hint` (höchstens 80 Zeichen, optional), genau eines von `workSeconds` (1 bis 600) oder `reps` (1 bis 99), `bothSides` (Wahrheitswert, optional).
- **Ausgerollt:** Summe über alle Teile von `rounds` × Schrittzahl, höchstens 120 Schritte.
- **Gesamtzeit:** höchstens 14 400 s. Je Schritt: Zeitschritt `workSeconds + restSeconds`; Wiederholungsschritt `0 + restSeconds`; mit `bothSides` `2 × Arbeit + 5 + restSeconds` (Arbeit ist 0 bei `reps`). Je Teil mal `rounds`, dann Summe über alle Teile; die Schlusspause zählt mit.
- **Fassung:** Der Dienst schreibt `hhhaven.delivery/2`, sobald `parts`, `reps` oder `bothSides` in der Eingabe vorkommen, sonst `/1`. Er liefert `/2` nur an Apps, die im Kopf `X-Delivery-Formats` die `2` melden (die App meldet `1,2`); sonst bleibt die Lieferung `waiting`.
- **`bothSides: false`:** wirkt in der App wie ohne Angabe (ein Durchgang, kein Seitenwechsel), hebt die Fassung aber auf `/2`, weil das Feld in der Eingabe vorkommt; wer eine ältere App erreichen will, lässt das Feld weg.
- **Einseitige Übungen (#341):** ein Schritt mit `bothSides: true`, nie zwei Schritte links und rechts; `workSeconds` und `reps` gelten je Seite, den Wechsel von 5 s macht die App. Der Übungskatalog (`Contracts/catalog/builtin-exercises.json`, `catalogVersion` 3, 75 Einträge) führt dafür acht Übungen ohne Seite im Namen: `builtin.seitliche-planke`, `builtin.einbeiniges-kreuzheben`, `builtin.bulgarische-split-kniebeugen`, `builtin.quadrizeps-dehnung`, `builtin.hamstring-dehnung`, `builtin.hueftbeuger-dehnung`, `builtin.waden-dehnung`, `builtin.schulter-dehnung`. Kennt die App sie (Abschrift) oder fehlt die Abschrift, zeigt `catalog` die 16 Paar-Einträge `…-links`/`…-rechts` nicht mehr; ihre Kennungen bleiben gültig und über `show` lesbar.
- **Klang am Seitenwechsel (#341):** kein Countdown-Ton vor dem Ende der ersten Seite; an ihrem Ende `kurz`, in der Wechselzeit `auftakt`, der zum Beginn der zweiten Seite endet. Die zweite Seite endet wie eine einseitige Übung. Lieferprobe als Paar: `Contracts/deliveries/vertrag/zusatz-s1-seitenwechsel.json`.
- **In der App:** Teile werden beim Annehmen zu einer flachen Schrittfolge ausgerollt (Teil × Runde × Schritt); der Abspieler zeigt „<Teil> · Runde x / y“.
- **Paare mit Varianten (S12, #234):** Die vier Workout-Beispiele unter `Contracts/deliveries/vertrag/` (`zusatz-s1-tabata-klassisch.json`, `s1-kraft-zu-hause.json`, `zusatz-s1-physio-ruecken.json`, `zusatz-s1-huefte-oeffnen.json`) tragen neben `input` die Lieferung `delivery`, wie der Dienst sie daraus erzeugt; Tabata, Kraft und Physio dazu `variants` (je genau eine geänderte Angabe mit ihrer Lieferung), Tabata außerdem `update` und `withdraw`. Der Test `server/test/kette-workout.test.ts` hält Eingabe und Lieferung zusammen. Trägt eine Variante den Schlüssel `base` mit dem Namen einer anderen Variante, gilt ihr `change` gegenüber dieser statt gegenüber `input` (#229, `zusatz-s6-bestand-stufen.json`); `base` steht nur im Beispiel, nie in einer Lieferung.
- **Eigene Übung (Bestand, Werkzeug `exercise_define`):** `name` (höchstens 40 Zeichen), `nameEn` (optional, höchstens 40), `category` (`strength`, `stretching`, `core`, `cardio`, `legs`, `upperBody`, `fullBody`, `warmup` oder `cooldown`), `effect` (höchstens 600), `instructions` (höchstens 1500), `notes` (optional, höchstens 600). Ein Schritt verwendet sie über `exerciseId` mit ihrer Kennung `claude.…`; die Übung muss vorher geliefert sein oder in derselben Lieferung stehen. Beides bleibt Fassung `/1`. Paare (S12, #234): `zusatz-s1-uebung-wandengel.json` (mit `variants`, `update` mit gleichem Namen und `withdraw`) und `zusatz-s1-programm-eigene-uebung.json` (Programm, dessen Schritt auf die gelieferte Übung zeigt; je Variante der Übung eine Variante). Paket aus Übung plus Programm (#252): `zusatz-s1-paket-uebung.json` und `zusatz-s1-paket-programm.json`, zwei Aufrufe mit gleichem `package` (gleiche `packageId`); `item_withdraw` mit `package` zieht beide zurück.

## Gewohnheiten

Werkzeuge `challenge_create` (mit Stufen, Startdatum) und `tracker_create` (dauerhaft).

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Antwort | `answer` mit `type`: fünf Arten `check` (Abschließen), `count` (Zahl), `levels` oder `scale` (Stufen oder Skala), `note` (Notiz), `auto` (füllt sich selbst, mit `goal`); Zusatz `note` (freiwillige Notiz); Bestand `mode`, `levels` (je Stufe `name`, `icon`, `effect`), `joker`, `dayStartHour`, `dailyGoal` | `tracker_create` | S6 (`scale`, Notiz), S8, S9 (`auto`) | ja für `scale` (1 bis 5, mit Notiz), `note` und `auto` (seit S8 an Ziel-Stufen der Challenge, seit S9 auch an `tracker_create` mit `goal`: Meditation, Workout oder Tracker, nur zusammen mit `rhythm`); nein für `check`, `count` und `levels` als `answer.type` (dafür gilt der Bestand: Zähler, Ja/Nein, Stufen über `mode`) |
| Erfüllt-Regel | `fulfilled` mit `rule` (`entered`, `atLeast`, `atMost`) und `value` | `tracker_create` | S6 | ja (wirkt bei Wochenrhythmus: bestimmt, ob ein Tag zählt; `atLeast` und `atMost` nur mit `rhythm`, siehe S9-Regeln) |
| Rhythmus | `rhythm` mit `unit` (`week`), `times` (1 bis 7) | `tracker_create` | S9 | ja (lieferbar ist `week` mit `times` 1 bis 7; `day` bleibt weg, täglich = Feld weglassen) |
| Verlauf | dauerhaft (`tracker_create`, ohne `stages`) oder `stages` mit `days`, `content` (`challenge_create`, bis 6, höchstens 90 Tage) | `challenge_create`, `tracker_create` | S7, S8 | ja (Impuls-Stufen seit S7, Ziel-Stufen (`goal`) seit S8, gemischt erlaubt) |
| Text des Tages | keiner, `text` (immer dieselbe Frage, nur zusammen mit `answer`) oder `impulses` mit `text`, `moment`, `question` oder `kind` `question` (je Tag eine eigene Frage in `text`) | `tracker_create` (`text`), `challenge_create` (`impulses`; an `tracker_create` abgelehnt) | S6 | ja |

Bestand bei `mode` `levels` (in jedem anderen Modus abgelehnt), beides freiwillig: `joker` mit `earnEveryDays` (je so viele Tage Serie ein Joker, geheilte Tage zählen mit; ganze Zahl 1 bis 30) und `maxOnHand` (höchster Vorrat, ganze Zahl 1 bis 10), beide Pflicht, sobald `joker` angegeben ist; `dayStartHour` (Stunde, ab der ein Eintrag zum neuen Tag zählt, ganze Zahl 0 bis 23). Ein Joker heilt einen Tag mit der Stufenwirkung `needsGrace` oder ohne Eintrag, nie einen mit `breaksStreak`.

S6-Regeln: `answer` hat `type` `scale` oder `note`; bei `scale` sind `note` (freiwillige Notiz, Vorgabe wahr), `min` und `max` freiwillig und, wenn angegeben, genau 1 und 5. Mit `answer` ist `text` (1 bis 300 Zeichen) Pflicht, `mode`, `levels`, `dailyGoal`, `joker` und `dayStartHour` sind verboten (die Antwort bestimmt den Modus); ohne `answer` sind `text` und `fulfilled` verboten. `fulfilled.value` (1 bis 5) gehört nur zu `atLeast`/`atMost` bei `scale`. Bei Typ `saboteur` ist `answer` nicht erlaubt: `scale` wird bei `type` abgelehnt (Ausweg: `good` setzen oder `answer` weglassen), `note` bei `answer.type`; `answer` gehört zu `good`. Ein Impuls mit `kind` `question` trägt die Frage in `text`; das Feld `question` ist dann verboten. Der Dienst schreibt dafür die Fassung `hhhaven.delivery/2` und liefert sie nur an Apps, die `2` melden; Ablehnungen nennen den Feldpfad (z. B. `answer.max`) und einen Ausweg.

Namen und Begründung: `answer` und `fulfilled` benennen die ADR-Bausteine „Antwort“ und „Erfüllt-Regel“ kurz; `scale` und `auto` sind die Antwortarten „Skala“ und „füllt sich selbst“; `auto` nutzt das Bestandsfeld `goal` (Minuten Meditation oder Workout, oder Tracker) weiter. `rhythm` mit `unit` und `times` benennt „N-mal pro Woche“ (`unit: week`, `times: N`); „täglich“ ist die Vorgabe ohne `rhythm`, `unit: day` wird seit S9 abgelehnt, weil es keine Wirkung hätte. Heute lieferbar ist, was die Beispieldateien S3, S7 und S8 zeigen (Stufen, Impulse, Ziel-Stufen); S7 (#175) war dennoch ein App-Schritt (Annahme mehrerer Impuls-Stufen und Anzeige „Stufe x von y · Tag x von y“ auf der Karte); auch S8 (#213) war ein App-Schritt (Annahme der Ziel-Stufen, Quelle, Anzeige „füllt sich von selbst“ auf der Karte). S9 (#177) war ein App-Schritt (Annahme von `rhythm` und `auto` an der dauerhaften Karte, Wochenstand „x von y diese Woche“ mit sieben Tagespunkten).

S8-Regeln (Erfüllt-Regel der Quelle): Ein Ziel-Tag mit `goal.type` `meditation` oder `workout` ist erfüllt, wenn die Summe der Minuten aller app-eigenen Sitzungen dieser Art am Kalendertag mindestens `goal.minutes` erreicht (die Tagessumme zählt in abgerundeten ganzen Minuten, 1 Sekunde Toleranz; mehrere Sitzungen zählen zusammen, die andere Art zählt nicht). Mit `goal.type` `tracker` ist er erfüllt, wenn der Tag nach den Regeln des Trackers gelungen ist (Tageszuordnung des Trackers, z. B. Stichtag 18 Uhr bei NoAlc). `trackerId` ist `builtin.noalc`, `own.<uuid>` oder `claude.<id>` (vorher angenommene Gewohnheit); unbekannt lehnt die App mit `TARGET_UNKNOWN` ab. `builtin.noalc` gilt als Ziel einer Stufe immer als bekannt, auch ohne Prüfkontext. Ziel einer Stufe auf einen Tracker: `builtin.noalc` ist immer bekannt; `claude.<id>` gilt, wenn der Tracker in einer Lieferung oder der Abschrift steht; `own.<uuid>` gilt, wenn die Abschrift ihn führt; sonst wird abgelehnt. Die Karte hat an Ziel-Tagen keinen Knopf und kein Eintragen. Beispiele: `Contracts/deliveries/valid/challenge-goal-meditation-einueben.json` (10 Minuten Meditation, 7 Tage) und `Contracts/deliveries/valid/challenge-goal-bewegung-am-tag.json` (20 Minuten Workout, 14 Tage).

S9-Regeln (#177, Karte „einige Male pro Woche“), geprüft im Prüfer (`Contracts/validator`), im Schema und im App-Leser; die Regeln aus S6 und S8 gelten weiter, soweit hier nichts anderes steht:

- **Rhythmus:** `rhythm` mit `unit` `week` und `times` (ganze Zahl 1 bis 7) an `tracker_create`, nur zusammen mit `answer`. Ohne `rhythm` ist die Karte täglich wie bisher.
- **Zählung:** Die Woche folgt dem Kalender des Geräts (Wochenbeginn wie am iPhone eingestellt). Gezählt werden erfüllte Kalendertage vom Wochenbeginn bis heute, höchstens bis zum Soll; die Woche ist erfüllt, sobald das Soll erreicht ist. Ausgelassene Tage sind neutral: kein „verfehlt“, keine Serie. Mit der neuen Woche beginnt die Zählung bei 0.
- **Erfüllter Tag je Antwortart:** `scale` und `note`: nach `fulfilled`: `entered` = der Tag hat einen Eintrag (Vorgabe, wenn `fulfilled` fehlt), `atLeast` = Skalenwert mindestens `value`, `atMost` = Skalenwert höchstens `value`. `auto`: nach `answer.goal` wie in den S8-Regeln (Tagessumme der Minuten der gelieferten Art mindestens `minutes`, oder der Tag ist beim Tracker gelungen).
- **`auto` an der Karte:** `answer` mit `type` `auto` und `goal` (`type` `meditation` oder `workout` mit `minutes` 1 bis 180, oder `type` `tracker` mit `trackerId`), nur bei `type` `good` und nur mit `rhythm` (für „jeden Tag“ `times` 7). Die Karte trägt den Namen als Titel, hat keine Eingabe und schreibt keine Einträge. Der eingebaute Tracker `builtin.noalc` gilt als Quelle der Karte immer als bekannt.
- **Fassung:** Fassung 2 (`hhhaven.delivery/2`) schreibt der Dienst, sobald irgendwo im Eintrag eines der Felder `answer`, `fulfilled`, `rhythm`, `goal`, `parts`, `reps`, `bothSides`, `sections`, `display` oder `endGong` vorkommt, sobald `stages` mehr als eine Stufe hat (Stufenplan), sobald ein Impuls `moment` **und** `kind` trägt (`kind` allein oder `moment` allein genügt nicht) und beim Ziel einer Erinnerung mit `itemId`; sonst bleibt es Fassung 1. Eine Challenge mit einer Impuls-Stufe, deren Impulse `moment` ohne `kind` tragen (Paar S3), bleibt `/1`. Jedes `answer` löst `/2` aus, gleich welcher Art (`scale`, `note`, `auto`) und gleich ob `note`, `min` oder `max` darin stehen; `fulfilled` und `rhythm` sind ohne `answer` nicht lieferbar. Das gilt auch für `item_update`. Eine App, die nur `1` meldet, bekommt diese Lieferungen nicht (sie bleiben `waiting`). Eine Rücknahme (`item_withdraw`) bleibt `/1`.
- **Ändern und Zurücknehmen:** `item_update` ersetzt Rhythmus, Ziel und Frage an derselben Kennung (ein Wechsel der Antwortart bleibt ausgeschlossen: der Dienst lehnt ihn bei `item_update` mit Feldpfad `answer.type`, Grund und Ausweg ab, nichts wird gespeichert); `item_withdraw` nimmt die Karte aus „Heute“, die Gewohnheit bleibt mit ihrem Verlauf.

Wirkt oder wird abgelehnt (jede Ablehnung nennt Feldpfad, Grund und Ausweg; nichts wird gespeichert):

| Feld | Wirkt | Wird abgelehnt (Pfad, Ausweg) |
|---|---|---|
| `rhythm.unit` | `week` | `day` oder anderer Wert: `rhythm.unit`; Ausweg: `rhythm` weglassen (täglich ist die Vorgabe) oder `week` |
| `rhythm.times` | ganze Zahl 1 bis 7 | 0, 8, Dezimalzahl, Text, fehlend: `rhythm.times`; Ausweg: eine Zahl von 1 bis 7 |
| `rhythm` ohne `answer` | nie | `rhythm`; Ausweg: `answer` ergänzen (der Rhythmus gehört nur zur Karte) oder `rhythm` weglassen |
| `rhythm` an `challenge_create` | nie | bleibt „nicht vorgesehen“ |
| `answer.type` `auto` | mit `answer.goal`, an `type` `good` | ohne `goal`: `answer.goal`; ohne `rhythm`: `rhythm` (Ausweg: `rhythm` mit `unit` `week` ergänzen, für „jeden Tag“ 7, oder eine Challenge für bis zu 90 Tage); bei `type` `saboteur`: `type` |
| `answer.goal` | `meditation` oder `workout` mit `minutes` 1 bis 180, `tracker` mit `trackerId`; nur bei `auto` | unbekannte Art: `answer.goal.type`; Minuten außerhalb oder nicht ganzzahlig: `answer.goal.minutes`; `tracker` ohne oder mit unbekannter Kennung: `answer.goal.trackerId`; `minutes` bei `tracker` oder `trackerId` bei `meditation`/`workout`: das Feld, Ausweg entfernen; `goal` bei `scale` oder `note`: `answer.goal` (Ausweg: `goal` entfernen oder `auto`) |
| `answer.note`, `min`, `max` bei `auto` | nie | das jeweilige Feld; Ausweg: entfernen |
| `text` bei `auto` | nie | `text`; Ausweg: entfernen, die Karte trägt den Namen |
| `fulfilled.rule` `entered` | bei Wochenrhythmus bestimmt es den Tag (Eintrag); an täglicher Karte ist es die Vorgabe und bleibt erlaubt | bei `auto`: `fulfilled`; Ausweg: entfernen, das Ziel bestimmt den Tag |
| `fulfilled.rule` `atLeast`, `atMost` mit `value` 1 bis 5 | nur bei `scale` und `rhythm` | an täglicher Karte: `fulfilled.rule`; Ausweg: `rhythm` mit `unit` `week` ergänzen oder `entered` verwenden; bei `note`: `fulfilled.rule` (Ausweg `entered`); bei `auto`: `fulfilled` (Ausweg entfernen) |
| `fulfilled.value` | nur bei `atLeast`, `atMost` mit Skala | wie S6 |
| `answer.type` `check`, `count`, `levels` | nie | `answer.type`: gibt es noch nicht; lieferbar sind `scale`, `note` und `auto` |
| `answer` bei `type` `saboteur` | nie | `scale`: `type`; Ausweg: `good` setzen oder `answer` weglassen; `note`: `answer.type`, gleicher Ausweg |
| `answer.type` bei `item_update` (Wechsel) | gleiche Antwortart wie in der bisherigen Lieferung | anderer Wert oder fehlende bzw. neu hinzugekommene `answer`: `answer.type`; Ausweg: Antwortart behalten oder mit `item_withdraw` zurückziehen und mit neuer `itemId` neu liefern |

Beispiele: `Contracts/deliveries/valid/tracker-kraft-dreimal-die-woche.json` (Lieferprobe: Workout ab 15 Minuten, dreimal), `tracker-wochenrueckblick-sonntag.json` (Notiz, einmal, Tag frei) und `tracker-dehnen-zweimal-die-woche.json` (Skala mit Notiz, zweimal); zehn Ablehnungen unter `Contracts/deliveries/invalid/` (`tracker-rhythm-…`, `tracker-auto-…`, `tracker-atleast-daily.json`). Paare aus Eingabe und Lieferung unter `Contracts/deliveries/vertrag/`: `s9-kraft-dreimal-die-woche.json`, `zusatz-s9-wochenrueckblick-sonntag.json` und `zusatz-s9-dehnen-zweimal-die-woche.json`. Ein Paar trägt neben `input` das `delivery`, das der Dienst daraus erzeugt, dazu wo nötig `variants` (je eine geänderte Angabe mit ihrer Lieferung), `update` (Eingabe und Lieferung für `item_update`) und `withdraw` (für `item_withdraw`); ein Dienst-Test erzeugt jede dieser Lieferungen aus der Eingabe, die UI-Tests der App speisen genau sie ein. Die Gewohnheiten-Paare (S3, S6, S7, S8, #233) laufen als geschlossene Ketten (Dienst-Test `server/test/kette-gewohnheiten.test.ts`, UI-Tests `Kette*UITests`); das Format ändert sich dadurch nicht.

Rückweg (#267): Das Lieferformat ändert sich nicht. Was aus einer Lieferung von Claude wurde, meldet die App in der Abschrift Fassung 2 (`Contracts/transcript/transcript-v2.schema.json`); Claude liest es mit `history`. Das gilt im Dienst und in der App für alle Arten; bei selbstfüllenden Karten fehlt der Fortschritt ganz, wenn das Tagebuch der App nicht lesbar oder voll ist oder die Ziel-Gewohnheit gelöscht ist (Serien, Minuten und Kartenstand rechnet die App aus ihrem Tagebuch der letzten 90 Tage, nicht aus Apple Health). Je Art liegt ein Paar aus Lieferung, Antwort, Abschrift und Rückblick unter `Contracts/transcript/rueckweg/<art>.json`; eine neue Art (`answer.type`, `mode`, `kind` eines Impulses) braucht im selben Änderungssatz ein Paar, sonst schlägt `server/test/rueckweg.test.ts` fehl.

| Geliefert | Zurück je Tag |
|---|---|
| `answer.type` `scale` | Wert 1 bis 5, Notiz, erfüllt ja/nein |
| `answer.type` `note` | Notiz, erfüllt ja/nein |
| `answer.type` `auto` | nur die Tage mit erreichtem Ziel, nie Minuten |
| `mode` `counter`, `awareness`, `avoidance` | Tagessumme bzw. Zahl der Einträge, erfüllt ja/nein |
| `mode` `yesNo` | erfüllt ja/nein |
| `mode` `levels` | Name der letzten Stufe des Tages, erfüllt ja/nein |
| `rhythm` | zusätzlich Stand der laufenden Woche „x von y“ |
| `impulses` (Impuls oder Frage) | Tagesstatus und Notiz; der Rückblick nennt dazu den Impuls oder die Frage |
| `goal` einer Stufe | nur die Summe „x von y Tagen“ |

Thema einer Meditation (#191): Eine Meditations-Sitzung der Abschrift (`kind` `meditation`) kann das optionale Feld `topic` tragen (1 bis 200 Zeichen, einzeilig, gleiches Zeichenmuster wie `feedback.note`); Henning tippt es nach der offenen Meditation ein. An Workout und Atemübung lehnt das Schema `topic` ab. `history` gibt `topic` unverändert in der Sitzung weiter. Beispiele: `Contracts/transcript/v2/valid/meditation-topic.json`, `Contracts/transcript/v2/invalid/topic-on-workout.json`, `Contracts/transcript/v2/invalid/topic-201.json`.

Satz und Rückblick einer Meditation (#395): Eine Meditations-Sitzung kann statt `topic` das optionale Feld `intention` tragen: `text` (der Satz der offenen Meditation, 1 bis 300 Zeichen, einzeilig), `carried` (Antwort auf „Hat er dich getragen?“: `yes`, `partly`, `barely`; fehlt ohne Antwort) und `note` (Notiz, 1 bis 200 Zeichen). Die App fragt nach der Meditation nur, wenn ein Satz gesetzt war; ohne Satz endet sie still, und die Sitzung trägt kein `intention`. Ältere Sitzungen behalten ihr `topic`. An Workout und Atemübung lehnt das Schema `intention` ab; `history` gibt es unverändert weiter. Beispiele: `Contracts/transcript/v2/valid/meditation-intention.json`, `Contracts/transcript/v2/invalid/intention-on-workout.json`.

Fehlt der Abschrift etwas (zu groß oder nach einer Ablehnung nachgesendet), trägt sie den Vermerk `shortened`, und `history` zeigt ihn unverändert: `trackersFrom` = ab diesem Tag sind die Antworten der Gewohnheiten vollständig, `omitted` = was ganz fehlt (`trackerDays`, `trackers`, `challenges`). Tage davor und genannte Listen sind unbekannt, nicht unerledigt; ebenso ist der Stand einer Gewohnheit unbekannt, wenn `days` in ihrer Zeile fehlt. Regeln: `openspec/specs/integrations/claude-rueckblick.md` Abschnitt 3a.

Eigene und eingebaute Gewohnheiten gehen nur als Baustein mit, nie mit Einträgen. Regeln im Einzelnen: `openspec/specs/integrations/claude-gewohnheit-stufenplan.md` Abschnitt 3.

## Erinnerung

Werkzeug `reminder_create` (Bestand: `title`, `message`, `time`, `weekdays`, `lookbackHours`, `target`). Eine Erinnerung ist eine Angabe an einem Inhalt: Uhrzeit, Wochentage, optional ein Satz. Seit #342 ist `target` optional: Ohne `target` erinnert sie einfach, wie eine eigene ungekoppelte Erinnerung der App. Die Auswahlliste in der App entfällt (S10); Henning wählt kein Ziel mehr aus.

| Baustein | Felder | Werkzeug | Schritt | heute lieferbar |
|---|---|---|---|---|
| Ziel an einem Inhalt | `target` mit `type` (`meditation`, `breath`, `workout`, `card`, seit #342 `challenge`) und `itemId` | `reminder_create` | S10 | ja |
| Wenn-dann-Anker | `message` (1 bis 200 Zeichen) als Satz, `time`, `weekdays` | `reminder_create` | S10 | ja |

S10-Regeln (#178), geprüft im Prüfer (`Contracts/validator`), im Dienst und im App-Leser:

- **Ziel:** `type` `meditation` oder `breath` mit `itemId` zeigt auf eine Meditation oder Atemübung, `workout` mit `itemId` auf ein Programm, `card` mit `itemId` auf einen Tracker mit Karte unter „Heute“ (`card` braucht `itemId`). Bestandsformen bleiben gültig: `meditation` ohne `itemId`, `noalc`, `workout` mit `programId` oder ohne, `breath` mit `breathId`. `itemId` zusammen mit `breathId` oder `programId` ist ein Fehler (Doppelangabe); `noalc` hat kein `itemId`.
- **Herkunft der Zielkennung (#262):** Die `itemId` im `target` kommt aus der Antwort der Lieferung (`itemId`) oder aus `catalog`, nie selbst ausdenken. Die Kennungen in den Beispielen (etwa `claude.zazen-25`) sind Platzhalter: Der Dienst vergibt bei jeder Lieferung eine eigene mit Zufallsendung. `forms` sagt dasselbe in der Notiz zu `reminder`.
- **Bekannt:** Das Ziel muss es geben, im Bestand oder in derselben Lieferung (die Reihenfolge in der Lieferung ist egal: der Tracker darf vor oder nach der Karte oder Challenge stehen); sonst `TARGET_UNKNOWN` am Pfad `target.itemId` mit Ausweg („Kennung prüfen oder zuerst den Inhalt liefern“). Für `card` kennt der Dienst Karten nur aus Lieferungen (wartend, abgeholt, angenommen), nicht aus der Abschrift: Ein Tracker zählt nur, wenn eine Lieferung ihn mit Karte (`text`) trägt und die Abschrift ihn nicht als zurückgenommen führt (F005); ein Tracker ohne Karte oder ein zurückgenommener ist als Kartenziel `TARGET_UNKNOWN`.
- **Fassung:** Mit `itemId` im `target` schreibt der Dienst `hhhaven.delivery/2` und liefert nur an Apps, die `2` melden; eine ältere App bekommt die Erinnerung nicht (sie bleibt `waiting`). Bestandsziele bleiben `/1`.
- **In der App:** Antippen öffnet genau den Inhalt (Tab und Rahmen an der Zeile bzw. Karte). Ist der Inhalt am Tag schon erledigt (Sitzung mit derselben Kennung im Rückblick `lookbackHours`, bei Karten ein Eintrag am Tag), entfällt die Mitteilung des Tages; morgen gilt sie wieder. Ist der Inhalt gelöscht, wird nichts mehr geplant. `item_update` ersetzt Uhrzeit, Tage und Ziel, `item_withdraw` zieht die Erinnerung zurück.
- **Folgewoche (S10b, #238):** Ist der Wochentag heute erledigt, entfällt nur die Mitteilung von heute; derselbe Wochentag der Folgewoche bleibt geplant. Die App plant bei Vordergrund und Tageswechsel neu.
- **Leiter (S10c, #243):** Statt nur der Folgewoche plant die App für den erledigten (oder stornierten) Wochentag eine Leiter aus Einmal-Mitteilungen für die Wochen 1 bis K, damit die Erinnerung auch ohne App-Start weiterläuft. iOS erlaubt 64 anstehende Mitteilungen je App; die App übergibt höchstens 60 (Sicherheitsabstand). Mit R wiederholenden Mitteilungen und n Einmal-Mitteilungen gilt K = clamp(⌊(60 − R) / n⌋, 1, 52); höchstens 52 Wochen (ein Jahr). Kappung (S12, #246): Liegt die Summe trotzdem über 60 (etwa ab 9 täglichen Erinnerungen), behält die App die 60 mit der nächsten Auslösung, bei Gleichstand wiederholende vor einmaligen; der Rest entfällt bis zum nächsten Planen. Abweichung vom Wortlaut (#229 Runde 5, Spec `DOCS/specs/features/feature-229-7-kappung-poster.md`, Entscheidung 2): Die Regel „wiederholende vor Leiter-Stufen“ gilt nicht streng. Es bleibt „nächste Auslösung zuerst, bei Gleichstand wiederholend vor einmalig“; eine Einmal-Anfrage der Woche 1 (heute erledigt, gleicher Wochentag der Folgewoche, frühere Uhrzeit) kann deshalb vor einer wiederholenden desselben Wochentags mit späterer Uhrzeit liegen. Begründung: Die nähere Mitteilung ist für den Nutzer mehr wert; kein Verhaltenswechsel. Alternative: echte Stufung „alle wiederholenden zuerst“, falls der PO die Wortlaut-Regel ausdrücklich will. Sind schon über 60 wiederholende Mitteilungen nötig (etwa ab 9 täglichen, nicht erledigten Erinnerungen), fallen auch wiederholende weg, und zwar die am weitesten entfernten Wochentage; ohne Öffnen der App fehlen diese Tage dann ganz. Ohne Öffnen der App endet die Planung für einen heute erledigten Wochentag nach der letzten Stufe, höchstens 52 Wochen, bei vielen Erinnerungen früher; eine gekappte Einmal-Mitteilung fehlt bis zum nächsten Öffnen der App. Bei jedem Öffnen füllt die App die Leiter wieder auf. Das Lieferformat ändert sich nicht; jede gelieferte Erinnerung bekommt die Leiter ohne Zutun.
- **Ohne Ziel (#342):** `target` darf fehlen. Dann gilt kein Rückblick: `lookbackHours` wird nicht verlangt und, wenn mitgeschickt, ohne Fehler ignoriert; die Erinnerung entfällt nie von selbst, Antippen öffnet die App ohne Sprungziel. Mit `target` bleibt `lookbackHours` Pflicht (1 bis 24). `target` ohne `type` bleibt ein Fehler. Der Dienst schreibt dann `hhhaven.delivery/3` und liefert nur an Apps, die `3` melden; eine ältere App bekommt die Erinnerung nicht (sie bleibt `waiting`, `delivery_status` zeigt den Hinweis aus Regel 8). In der Abschrift steht eine solche Erinnerung ohne `target`.
- **Stufenplan als Ziel (#342):** `target` `{type: "challenge", itemId}` zeigt auf einen Stufenplan; `itemId` ist Pflicht, andere Felder sind ein Fehler. Bekannt sind Pläne aus Abschrift und Lieferungen und solche aus derselben Lieferung (Reihenfolge egal); beendete (`ended`) und zurückgenommene Pläne gelten als unbekannt (`TARGET_UNKNOWN` am Pfad `target.itemId`). Eine Karte ist kein Stufenplan, ein Stufenplan kein Ziel für `card`. Der Dienst schreibt `hhhaven.delivery/3`; eine App, die `3` nicht meldet, bekommt die Erinnerung nicht (sie bleibt `waiting` mit Hinweis).
  - **In der App:** Mitteilungen gibt es nur an den Tagen des Plans, vom ersten bis einschließlich letzten, an den gewählten Wochentagen; nach dem letzten Plantag bleibt es still. Ist der heutige Tag im Plan schon erledigt (Eintrag, oder Ziel des Tages erreicht), entfällt die Mitteilung von heute. Ist der Plan beendet, zurückgenommen oder vorbei, wird nichts geplant; die Erinnerung bleibt in der Liste. Antippen öffnet „Heute“ mit Rahmen am Plan.
  - **`lookbackHours`** bleibt Pflicht (1 bis 24) wie bei `card` und hat keine Wirkung.
  - **Platz:** Die Erinnerung belegt nach Planende weiter einen der sechs Plätze, bis Claude sie mit `item_withdraw` zurücknimmt.
  - **Abschrift:** meldet `target` `{type: "challenge", itemId}` ohne Nachschlagen, auch wenn der Plan beendet ist; so bleibt die Erinnerung für Claude sichtbar und rücknehmbar. Ohne `itemId` lehnt der Dienst die Abschrift ab.
- **Grenze:** Höchstens sechs Erinnerungen von Claude gleichzeitig (Bestand, unverändert).

Beispiele: `s10-zazen-25-erinnerung.json` (Lieferprobe), `s10-kraft-zu-hause-erinnerung.json`, `s10-schlaf-check-erinnerung.json`, `s10-wenn-dann-anker.json` (je Paar `input` und `delivery`, Kopie unter `Contracts/deliveries/valid/`). S10b (#238): `s10b-zazen-25-2000.json` (Lieferprobe Folgewoche, mit `update`; seit #229 Runde 7 auch `variants` `titel-anders`, `lookback-kurz`, `ziel-ohne` (Ziel NoAlc, ohne Inhalt; die Erinnerung ganz ohne `target` zeigt seit #342 `reminder-wirkung-ohne-ziel.json`) und `withdraw`; die Varianten-Lieferungen tragen wie die Basis den Inhalt Zazen 25 mit), `s10b-kraft-zu-hause-folgewoche.json`, `s10b-schlaf-check-taeglich.json` und die zehn Angabe-Paare `reminder-wirkung-uhrzeit-a.json`, `reminder-wirkung-uhrzeit-b.json`, `reminder-wirkung-wochentage-a.json`, `reminder-wirkung-wochentage-b.json`, `reminder-wirkung-text-a.json`, `reminder-wirkung-text-b.json`, `reminder-wirkung-ziel-meditation.json`, `reminder-wirkung-ziel-atem.json`, `reminder-wirkung-ziel-workout.json`, `reminder-wirkung-ziel-karte.json` (Paare; `valid/` behält die gleichnamige Kopie). #342: `reminder-wirkung-ohne-ziel.json` (Paar, Erinnerung ohne `target`, Fassung 3; Beispiel `valid/reminder-ohne-ziel.json`); `reminder-wirkung-ziel-stufenplan.json` (Paar, Ziel Stufenplan, Plan in derselben Lieferung, Fassung 3; Beispiele `valid/reminder-challenge.json` und `invalid/reminder-challenge-unknown.json`). S10c (#243): `s10c-abendruhe-taeglich.json` (Lieferprobe Leiter, mit `update`) und `s10c-sechs-taeglich.json` (sechs tägliche Erinnerungen, Budget). Der Name `reminder` für die mitgelieferte Erinnerung steht in „Gemeinsame Begriffe“.

## Löschen und Beenden

Werkzeug `item_withdraw` (Bestand: `itemId` oder `package`, `why`). Claude zieht nur eigene Lieferungen zurück und löscht nie; Löschen und Beenden in der App macht Henning (S3). Kein neues Feld.

Was Henning in der App löscht oder beendet (#210): eine Challenge beenden (Rahmen weg, Tracker und Einträge bleiben), gelieferte Atemübungen, Programme und Erinnerungen löschen, je mit Rückfrage; Mitgeliefertes (Erkennung per `id`) zeigt kein „Löschen“. Liefert Claude dieselbe `itemId` mit neuer `deliveryId` erneut, erscheint der Inhalt wieder (keine Grabstein-Liste). Das Format ändert sich nicht; neue Beispieldatei `Contracts/deliveries/valid/challenge-handy-essen.json`.
