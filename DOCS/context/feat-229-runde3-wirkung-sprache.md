# Context: #229 Runde 3 (AC-32, AC-19, AC-17, AC-34, AC-35)

## Request Summary
Runde 3 des Restabschlusses von #229 (Epic #160, ADR 0002): fehlende Wirkungstests für Stufen und Joker, ein Vertragstest, der wieder etwas prüft, sprachunabhängige UI-Tests, belegte Ursache des roten Laufs F010 und Verbleib der Altbefunde. Wortlaut der ACs: Issue #229. Rundenplan: Issue-Kommentar 7569172343.

## Ziel vor Ticket
- Bereich: Gewohnheiten (AC-32, 34, 35), dazu Prüfmittel für alle Bereiche (AC-32 Skript, AC-17, AC-19).
- Baustein: Kette Lieferung → Dienst → App; keine neue Fähigkeit, sondern der Nachweis der vorhandenen.
- Die App kann schon: Stufen mit Wirkung, Joker mit Obergrenze, Stufennamen annehmen und anwenden.
- Echter Unterschied: Heute belegt kein Paar, dass GENAU diese eine Angabe wirkt; die Prüftabelle merkt fehlende Angaben nicht.

## Ist-Stand

### AC-32 Wirkung Stufen/Joker
- Annahme: `ClaudeDelivery.swift:397-413`; Abbildung `Models/ClaudeTrackerGateway.swift:93-100` (Name → labelKey, effect → streakEffect, joker → RewardConfig mit canHealGrace fest true).
- Wirkung: `Services/TrackerModels.swift` StreakCalculator ab 702, `maxOnHand` 757 und 856, Heilen 843; Anzeige/Farbe je effect `Tracker/TrackerRow.swift:377-380`.
- Prüfer: `Contracts/validator/src/tracker.ts:32-68` (2 bis 5 Stufen, Namen eindeutig, mindestens eine success; maxOnHand 1 bis 10).
- Einziges Bestandspaar: `Contracts/deliveries/vertrag/zusatz-s6-bestand-stufen.json` (Varianten stufen-vier, typ-saboteur, mit-joker, tagesstart-vier). Keine Variante ändert genau EINE Angabe bei `levels[].effect`, `levels[].name`, `joker.maxOnHand`.
- Vorhandene Tests: Dienst `kette-gewohnheiten.test.ts:380-395` (Grenzen), Unit `ClaudeTrackerWirkungTests.swift:84` (mit/ohne Joker).
- Variantenmechanik: `server/test/kette.ts:37-45` (path/value), Swift `LeanHealthTimerUITests/ChainDelivery.swift:76-99`.

### AC-32 Prüfskript der Tabelle
- Tabellen gibt es je Schnitt in den Specs (#233 59 Zeilen, #234, #235, #238); `Tests/release/test-233-umfang.sh:76-128` prüft nur die eigene Tabelle: Spalten, „fehlt“, Testnamen vorhanden.
- Lücke: Die Soll-Liste kommt aus der Tabelle selbst. `felder.json` (67 Einträge: habits 25, common 18, workout 12, meditation 12) wird nicht abgeglichen. `joker` und `maxOnHand` fehlen in `felder.json`; `lieferformat.md` nennt `joker` nur als Verbot mit `answer`. Erinnerung hat keinen eigenen Bereich in `felder.json`.

### AC-19 Vertragstest
- `server/test/vertrag.test.ts:279-300` überspringt, weil keine Datei mehr `deliverableToday: false` hat (seit #237). Nachbartests 229-249 prüfen die Annahme je Beispiel; eine Datei ohne Wahrheitswert fiele dort still heraus. Kein Test verlangt ausdrücklich „alle sind lieferbar“.

### AC-17 Sprache
- Die fünf genannten Dateien erzwingen keine Sprache mehr (0 Treffer). Feste App-Texte noch: `ReminderLieferungUITests:341`, `ReminderListUITests:141, 236, 243` (4 Stellen).
- Sprache erzwingen noch zehn Dateien: AtemKreis, AtemSections, AtemLieferung, ClaudeKennzeichen, ClaudeEinstellungen, ClaudeSpeichern, SessionFeedback, LoeschenRueckfrage, MeditationLieferung, LeanHealthTimer. Offen: welche davon zum Umbau S1 bis S11 gehören (AC sagt „kein UI-Test aus S1 bis S11“).
- Prüfungen verstreut und lückenhaft: `test-229-0`, `test-233`, `test-238`, `test-243-umfang.sh`; `label CONTAINS` und `buttons[` fehlen in `test-238`; MeditationSatz und MeditationSperrbildschirm deckt keine.

### AC-34 roter Lauf F010
- Rot am 08.12.2026 17:27 bis 17:35 MEZ: `dayDetail.habitsSection` fehlt (`testDayDetailImpulseDayUnchanged`, `testDayDetailShowsQuestionAboveAnswerOnQuestionDay`). Seither 13 grüne Nachläufe; dazu am 09.12. die ganze Klasse 19/19.
- F014-Verdacht (Health-Blatt beim ersten „Abschließen“ nach Neuinstallation) ist NICHT durch Protokoll oder Bild belegt. Im Abschließen-Pfad (`ChallengeCompleteSheet`, `TrackerManager:122-134`) steht keine Health-Anfrage, nur eine Statusabfrage.
- Anfrage beim Öffnen des Kalenders: `CalendarView.swift:332` (onAppear). `KetteUITestCase.openCalendarToday` (349-356) behandelt Health nur VOR dem Reiterwechsel, danach nicht. Arbeitshypothese: Das Blatt erscheint erst nach dem Wechsel und schluckt den Tipp auf den Tag. Zweite Spur: der Kalender rollt nach dem Laden erneut (F013).
- Verlangt: frische Installation nachstellen, Bild im Fehlermoment; keine längere Wartezeit als Ersatz.

### AC-35 Altbefunde
| Befund | Stand |
|---|---|
| #233 F006 Prüfwerte im Release | durch AC-31 behoben (`.testProbe`), Beleg nennen |
| #233 F008 irreführender Grund bei `answer` als Zahl/null/Text | offen, `server/src/write-tools.ts:239-249` |
| #233 F013 Wartezeit Kalender | offen, hängt an AC-34 |
| #233 F014 Health-Blatt | offen, hängt an AC-34 |
| Schnitt 0 F007 Erinnerung-Neuplanung beim Löschen | offen, gegen Stand nach #246 prüfen |
| Schnitt 0 F008 `cardIds` nur höchste Fassung | laut Entwurf durch #243 überarbeitet, Nachweis fehlt |
- Protokolle neu erzeugen: `green-ui-KetteZielStufe-noalc.txt` (Test heißt seit Runde 2 anders: zwei Zweig-Tests) und drei `green-ui-Editor-*` (Tests bestehen, `LeanHealthTimerUITests.swift:2405-2424`), Ablage in `DOCS/artifacts/feat-233-wirkung-gewohnheiten/`.

## Dependencies
- Upstream: Prüfer `Contracts/validator`, Werkzeuge `server/src`, Testuhr `AppClock` (Runde 2).
- Downstream: Runde 4 (AC-44 bis 46) und Runde 7 (AC-47/48) bauen auf dem Prüfskript und den Paaren auf.

## Grenzen
- Reminder-UI-Dateien aus #246 waren tabu; AC-17 nennt sie namentlich, #246 ist zu: nur die vier Textstellen ändern.
- Nicht vorgreifen: AC-47 bewertet die übrigen Angaben. Das Skript darf offene Angaben nur mit namentlichem Vermerk samt Runde durchlassen, nie still.
- Hennings Geräte tabu; beide Sperren je Simulatorlauf.

## Risks & Considerations
- Bleibt F010 auch nach frischer Installation grün, ist „Ursache anders belegt“ nicht erfüllt; dann ehrlich melden statt als erledigt führen.
- Ein falscher App-Fix für einen reinen Testfehler wäre unnötige Produktänderung; erst nachstellen.
- Englischlauf nötig für AC-17 (Simulator-Sprache umstellen und zurücksetzen).

## Analysis

### Type
Feature (Nachweis und Prüfmittel) mit einem Bug-Anteil (AC-34). Von Claude lieferbar: ja, unverändert; es kommt keine neue Fähigkeit dazu.

### Entscheidungen je AC
**AC-32 Wirkung.** Vier neue Varianten am Paar `zusatz-s6-bestand-stufen` (kein neues Paar, keine Handlieferung):
- `stufe-umbenannt`: nur `levels[1].name`. UI: Stufe antippen, Tagesblatt zeigt den gelieferten Namen (`dayDetail.habitValue`, `DayDetailSheet.swift:433`).
- `mit-joker-mittlere-erfolg` und `mit-joker-mittlere-bricht`: gegenüber `mit-joker` nur `levels[1].effect`. Ohne Joker wirken `needsGrace` und `breaksStreak` gleich (Serie reißt), deshalb Vergleich MIT Joker: gleiche Einträge, drei verschiedene Serien. Unit am echten Rechenweg, dazu UI an `trackerStreak` (heute Erfolg = 1, sonst 0).
- `mit-joker-vorrat-eins`: gegenüber `mit-joker` nur `maxOnHand` 3 → 1. 14 Erfolgstage, dann zwei Gnade-Tage: Vorrat 2 heilt beide, Vorrat 1 nur einen.

**AC-32 Prüfskript.** Eine Tabelle für alle Bereiche, `DOCS/vertrag/wirkungstabelle.md`, statt Tabellen in vier eingefrorenen Specs. `Tests/release/test-wirkungstabelle.sh` verlangt eine Zeile für
1. jeden Namen aus `felder.json` und
2. jeden Pfad je Lieferart (`tracker.levels[].effect`), der in `input` oder Varianten eines Paars vorkommt.
Grund für 2: `effect` steht in `felder.json` nur als Workout-Feld; nach Namen allein bliebe genau die Lücke aus AC-32 unsichtbar. `felder.json` bekommt `joker`, `earnEveryDays`, `maxOnHand`, `dayStartHour` (heute unbemerkt, weil der Vertragstest nur `input`, nicht die Varianten prüft; das wird mit geprüft). Testnamen müssen existieren. Offen bleiben dürfen nur die in AC-47 genannten Angaben, namentlich mit „Runde 7“; jede andere offene Zeile ist rot.
Verworfen: Pfade aus den Werkzeugschemata (dort stehen Unterfelder nur als Beschreibungstext).

**AC-19.** Der übersprungene Test wird ersetzt: jede Beispieldatei trägt `deliverableToday: true` (Datei ohne Wahrheitswert fällt auf) und `newFields` ist leer. Negativprobe im selben Test: ein erfundenes Feld an einer Beispieldatei wird mit „im Format nicht vorgesehen“ abgelehnt. Kein `t.skip` mehr.

**AC-17.** Vier Textstellen in den Erinnerungs-Tests auf Kennungen (dafür Kennung an der Zeile „Smart Reminders“ in den Einstellungen, falls keine vorhanden). `test-234-sprache.sh` deckt heute nur Workout für Textsuche; es bekommt die fünf in AC-17 genannten Dateien dazu, auch für Textsuche. Drei Dateien aus S2, S3, S4 (`AtemLieferung`, `LoeschenRueckfrage`, `MeditationLieferung`) erzwingen noch Deutsch; AC-17 schließt sie wörtlich ein. Sie brauchen neue Kennungen an Atem-Editor, Abspieler und Liste (geschätzt 60 Textstellen) und werden als eigene Runde 3b geführt (deckt #253 für diese Dateien mit ab). Bis dahin stehen sie namentlich in der Ausnahmeliste.

**AC-34 Ursache belegt (2026-12-10, 01:21 MEZ).** Auf einem fabrikneuen Simulator (eigenes Gerät `feat229-frisch`, unveränderte Tests) sind beide Tests rot:
- `testDayDetailShowsQuestionAboveAnswerOnQuestionDay`: wörtlich die Meldung vom 08.12. („Tagesblatt zeigt den Abschnitt der Gewohnheiten nicht“). Bild: Das Blatt „Health-Zugriff“ (10 Themen) aus `CalendarView.swift:332` liegt über dem Kalender; der Helfer `openCalendarToday` prüft Health nur VOR dem Reiterwechsel, der Tipp auf den Tag wird geschluckt. Wortlaut passt zum 08.12., dessen eigener Zustand ist nicht mehr prüfbar (kein Bild).
- `testDayDetailImpulseDayUnchanged`: rot schon beim Abschließen (F014). Bild: das Start-Blatt „Minuten der Achtsamkeit“ kommt verspätet, nachdem der Helfer aufgehört hat zu warten. Es stammt vom App-Start, nicht aus dem Abschließen-Pfad.
- Warum 13 Nachläufe grün waren: `simctl uninstall` setzt die Health-Freigabe nicht zurück (belegt in der Health-Datenbank des Simulators), kein Nachlauf hatte den Ausgangszustand. `resetAuthorizationStatus(for: .health)` lief auf dem gemeinsamen Simulator in „Timed out“ und taugte nicht zum Nachstellen; im Netz dazu nichts gefunden.
- F013 (Kalender rollt nach) ist damit nicht die Ursache; als verworfen führen.
- Einordnung: normales Verhalten beim ersten Start, kein App-Fehler. Behebung nur im Testhelfer: nach dem Tipp auf das Ziel ODER auf das Health-Blatt warten; erscheint das Blatt, ablehnen und genau EINMAL neu tippen. Ohne Blatt kein zweiter Tipp (sonst würde ein echter Fehler verdeckt), keine Wartezeit angehoben. Gilt für `openCalendarToday` und `openCompleteSheet`.
- Roter Test = dieser Lauf; Grün = dieselben zwei Tests auf einem erneut fabrikneuen Simulator. Skript dafür wird eingecheckt (`Scripts/uitest-neuer-simulator.sh`), damit der Ausgangszustand wiederholbar ist. Belege: `DOCS/artifacts/feat-229-runde3-wirkung-sprache/ac34/`.

**AC-35.** #233 F006: erledigt durch AC-31. #233 F008: hier behoben (`answer` vorhanden, aber kein Objekt: der Prüfer nennt den Grund), roter Dienst-Test zuerst. Schnitt 0 F008: erledigt durch #238, Beleg `server/test/reminder-s10.test.ts` „card target uses only highest revision“. Schnitt 0 F007: Code plant beim Löschen der Karte neu (`ChallengeTodayCard.swift:322`, `TrackerEditorSheet.swift:498`), es fehlt nur der Test; kommt als UI-Test (Karte mit Erinnerung löschen, Diagnose zeigt keine geplante Mitteilung). #233 F013/F014: siehe AC-34. Vier Protokolle neu erzeugen.

### Scope Assessment
- App-Code: höchstens 2 Dateien, unter 20 Zeilen (Kennungen). Dienst: 1 Datei, unter 5 Zeilen. Rest Tests, Vertrag, Skripte.
- Risk Level: LOW

### Alternative
Tabelle je Bereich in den Specs lassen und nur das Skript verallgemeinern: verworfen, weil drei Specs eingefroren sind und die Prüfung dann vier Formate lesen müsste. Keine ADR wird berührt.
