---
entity_id: feat-262-kettenprobe-abschluss
type: feature
created: 2026-12-11
updated: 2026-12-11
status: draft
workflow: s13-kettenprobe-abschluss-262
issue: 262
epic: 160
step: S13, Schnitt 4 von 4 (schließt #230 ab)
---

# S13 Schnitt 4: Kettenprobe Erinnerungen, Lesewerkzeuge, Vollständigkeit (#262, Teil von #230, Epic #160)

Von Claude lieferbar: ja, unverändert; die Probe beweist es jetzt für jedes Beispiel des Vertrags über die ganze Kette. Kein neuer Inhalt, kein neuer sichtbarer Text, keine neue Oberfläche.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** alle drei und die Erinnerung. **Baustein:** die Lieferkette selbst.
- **Gibt es schon:** Probe für Meditation (10 Tests), Workout (4), Gewohnheiten (9); Erinnerungs-Tests mit direkt eingespeister Datei.
- **Echter Unterschied:** 34 der 58 Beispiel-Paare fuhren noch nie über die Kette, darunter alle 19 Erinnerungen. Kein Test ruft die Lesewerkzeuge am laufenden Dienst zum Stand der App auf. Ob etwas Gelöschtes weg bleibt, wenn die App sofort endet, ist ungeprüft.

## Grundlage

`DOCS/context/s13-kettenprobe-230.md` (Abschnitt „Schnitt 4“), Nachträge an #262 (zu #259, #260, #261), Vertrag `DOCS/vertrag/lieferformat.md`.

## Entscheidungen

1. **Vollständigkeit zur Laufzeit:** Der Test liest das Verzeichnis `Contracts/deliveries/vertrag/` und liefert jedes Paar. Ein neues Paar fährt ohne Änderung mit. Dazu ein Wächter ohne Simulator, der eine Tabelle (Paar → Probe) gegen Verzeichnis und Testdateien prüft. *Alternative:* nur eine Liste von Hand; verworfen, weil sie ein Vorkommen behauptet, statt es zu fahren.
2. **Erinnerungen auf dem Weg des Nutzers:** Mitteilungen erlaubt der Test im Systemfenster. Den Schalter für Erinnerungen tippt er einmal selbst in den Einstellungen an (AC-5), sonst setzt ihn ein Startargument. Einmal wird eine echte Mitteilung des Systems angetippt, sonst der nachgestellte Tipp mit dem Ziel, das die App beim System angemeldet hat.
3. **Ziele ohne eigenes Paar** („Eine Minute atmen“, „Abendruhe 12“, „Abendruhe 6“) liefert der Test mit `breath_create` aus genau den Feldern, die im Paar stehen. Ersetzt werden sonst nur vergebene Kennungen, Startdatum und, wo der Test es nennt, die Uhrzeit.
4. **„Erledigt entfällt“** wird mit echter Atemübung (eine Minute), echtem kurzem Training und echter Kartenantwort gezeigt. Die Uhrzeit der Erinnerung liegt dafür eine Stunde voraus; endet der Tag zu bald, beginnt der Test nach Mitternacht.
5. **Gegenproben per Schalter:** Mit `KETTE_GEGENPROBE=1` verfälscht der Prüfdienst jeden Werkzeugaufruf (Texte, Sekunden, Wiederholungen, Runden, Minuten, Uhrzeit; nie Namen und Kennungen). Jede Probe, die gelieferte Inhalte vergleicht, muss rot werden. *Alternative:* je Test von Hand verfälschen wie bisher; verworfen, weil nicht wiederholbar.
6. **Feste Testzahl** baut #262 (mit #267 abgestimmt); #267 ergänzt nur die eigene Klasse.

Keine ADR kippt.

## Acceptance Criteria

Nummern aus #230; N1 bis N4 aus dem Nachtrag an #262.

- **AC-5 (echte Mitteilung):** GIVEN „Zazen 25“ und eine Erinnerung daran sind über die Kette angekommen und die Erinnerungen sind eingeschaltet WHEN die Mitteilung des Systems erscheint und angetippt wird THEN öffnet die App die Liste „Meditationen“ mit genau dieser Zeile gerahmt, und nichts startet.
- **AC-13a (jedes Ziel):** GIVEN Inhalte und Erinnerungen an Meditation, Atemübung, Programm und Karte sind angekommen THEN ist jede mit Uhrzeit, Wochentagen und Text aus dem Paar beim System angemeldet, und der Tipp öffnet jeweils genau diesen Inhalt.
- **AC-13b (erledigt entfällt):** GIVEN drei Erinnerungen für heute an Atemübung, Programm und Karte WHEN der Inhalt echt durchlaufen bzw. beantwortet wird THEN entfällt die Mitteilung von heute, die der anderen Tage bleiben, auch nach einem Neustart.
- **AC-14 (Ändern und Zurücknehmen):** WHEN Claude die Uhrzeit ändert und die Erinnerung danach zurücknimmt THEN ist nach dem jeweils nächsten Abholen die neue Uhrzeit angemeldet bzw. nichts mehr; der Inhalt bleibt.
- **AC-16 (ältere App):** GIVEN die App meldet Fassung 1 THEN warten eine Erinnerung mit `itemId` und ein Programm mit Teilen, Wiederholungen und Seitenwechsel mit Hinweis auf Fassung 2; eine Erinnerung ohne `itemId` und ein Programm ohne neue Angaben kommen an; mit Fassung 2 kommt alles.
- **AC-21 (vergebene Kennung):** GIVEN ein gelieferter Inhalt WHEN die Erinnerung mit der festen Kennung aus dem Paar kommt THEN lehnt der Dienst mit `target.itemId` und Ausweg ab und nichts wartet; mit der vergebenen Kennung nimmt er sie an. `forms` und der Vertrag sagen, dass die Zielkennung aus der Antwort der Lieferung oder aus `catalog` kommt.
- **AC-17 (Lesewerkzeuge):** GIVEN je ein gelieferter Inhalt je Art ist in der App WHEN `overview`, `catalog`, `show`, `forms` und `wish_report` am laufenden Dienst aufgerufen werden THEN zählt `overview` genau diese Inhalte als von Claude, `catalog` und `show` nennen sie mit vergebener Kennung und geliefertem Namen, `forms` beschreibt jede lieferbare Art, und der Wunsch ist am Dienst gespeichert; ein leerer Wunsch wird abgelehnt.
- **AC-9a / N1 (jedes Paar):** GIVEN alle Paare im Verzeichnis WHEN jedes über sein Werkzeug geliefert und abgeholt wird THEN meldet der Dienst jedes als angenommen und die App zeigt es (Zeile, Karte oder angemeldete Mitteilung mit den Angaben des Paars). Der Wächter wird rot, wenn ein Paar ohne Probe und ohne Begründung ist.
- **AC-9b (wiederholbar):** Zwei volle Läufe über alle Klassen hintereinander sind grün, ohne stille Wiederholung, mit fester Testzahl.
- **AC-23 (Netzfehler, alle Bereiche):** GIVEN je eine wartende Lieferung für Workout, Gewohnheit und Erinnerung WHEN die App bei nicht erreichbarem Dienst startet THEN bleibt Vorhandenes, alles wartet weiter, und beim nächsten Versuch kommt alles an.
- **N5 (Übungsfelder):** GIVEN eine gelieferte Übung mit `nameEn`, `category`, `instructions`, `notes` und ein Programm mit `hint` THEN zeigt das Übungs-Blatt Kategorie, Anleitung und Notizen, das Training den Hinweis und den Namen in der Sprache des Simulators.
- **N2 (feste Testzahl):** GIVEN eine ganze Klasse WHEN sie mehr oder weniger Tests ausführt als hinterlegt THEN ist der Lauf rot und nennt Soll und Ist; eine Klasse der Probe ohne Soll fällt in der Prüfung auf.
- **N3 (Gegenproben):** GIVEN `KETTE_GEGENPROBE=1` WHEN eine Klasse läuft THEN ist jede Probe rot, außer den in der Tabelle mit Grund genannten; Verfahren und Ergebnis stehen im Repo.
- **N4 (Löschen und Anlegen):** GIVEN eine gelieferte Meditation, ein Programm, eine Gewohnheit und eine Karte WHEN Henning sie in der App löscht, die App sofort endet, neu startet und erneut abholt THEN bleiben sie gelöscht. Eine neu angelegte eigene Gewohnheit übersteht ebenso das sofortige Beenden. App-Code ändert sich nur, wenn der Test vorher rot ist.
- **AC-28 (Simulator):** GIVEN der Hintergrundbild-Speicher des Simulators ist ab 2 GB groß WHEN die Probe startet THEN leert sie den Simulator unter den Sperren und meldet es.
- **AC-19, AC-20, AC-24:** Keine erzwungene Sprache, keine eingespeiste Lieferung; Bilder und Videos der neuen Klassen liegen versioniert und im Issue.

## Scope

| File | Change Type | Description |
|------|-------------|-------------|
| `LeanHealthTimerUITests/KettenprobeErinnerungenUITests.swift` | CREATE | 5 Tests |
| `LeanHealthTimerUITests/KettenprobePaareUITests.swift` | CREATE | 5 Tests, aus dem Verzeichnis |
| `LeanHealthTimerUITests/KettenprobeLesenUITests.swift` | CREATE | 2 Tests |
| `LeanHealthTimerUITests/KettenprobeLoeschenUITests.swift` | CREATE | 3 Tests |
| `LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift`, `KettenprobeGewohnheitenUITests.swift`, `KettenprobeUITestCase.swift` | MODIFY | zwei Workout-Tests; gemeinsame Helfer in die Basis |
| `LeanHealthTimerTests/TrackerManagerTests` (bzw. vorhandene Datei) | MODIFY | Anlegen und Löschen speichern sofort |
| `Services/TrackerManager.swift` | MODIFY | Anlegen und Löschen speichern (nur bei rotem Test) |
| `Scripts/kettenprobe.sh`, `Tests/release/test-kettenprobe-auswertung.sh` | MODIFY | feste Testzahl, Gegenprobe, Simulator-Speicher |
| `server/test/kettendienst.ts`, `server/test/kettendienst.test.ts` | MODIFY | Verfälschen, Zahl der Wünsche |
| `server/src/forms.ts`, zugehöriger Dienst-Test | MODIFY | Herkunft der Zielkennung |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/kettenprobe-tabelle.md` | MODIFY/CREATE | Herkunft der Kennung; Paar → Probe, Probe → Gegenprobe |
| `Tests/release/test-kettenprobe-vollstaendig.sh`, `Tests/release/test-234-sprache.sh` | CREATE/MODIFY | Wächter; neue Dateien in der Liste |
| `CLAUDE.md` | MODIFY | höchstens 2 neue Zeilen |

App-Code: geschätzt unter 15 Zeilen (Grenze 250).

Tabu: Dateien der Sitzung #229 (`KetteUITestCase*.swift`, `HealthSheetHelper.swift`, `ReminderL*UITests.swift`, `server/test/kette.ts`), Hennings Geräte.

## Test Plan

Zuerst rot, weil das Verhalten fehlt: feste Testzahl, Wächter, `forms`-Text, Verfälschen, Anlegen/Löschen speichern. Die übrigen Proben zeigen vorhandenes Verhalten; ihre Aussagekraft belegt die Gegenprobe.

- [ ] `KettenprobeErinnerungenUITests`: `testAC05_21_EchteMitteilungOeffnetDenInhalt`, `testAC13_JedesZielGeplantUndGeoeffnet`, `testAC13_ErledigtEntfaellt`, `testAC14_AendernUndZuruecknehmen`, `testAC16_AeltereAppBekommtNeueZieleNicht`
- [ ] `KettenprobePaareUITests`: `testAC09_Meditationen`, `testAC09_Workouts`, `testAC09_Gewohnheiten`, `testAC09_Erinnerungen`, `testAC09_KeinPaarOhneGruppe`
- [ ] `KettenprobeLesenUITests`: `testAC17_LesewerkzeugePassenZumStand`, `testAC23_ToterDienstVerliertInKeinemBereichEtwas`
- [ ] `KettenprobeLoeschenUITests`: `testN4_GeloeschteMeditationBleibtWeg`, `testN4_GeloeschtesProgrammBleibtWeg`, `testN4_GeloeschteGewohnheitenBleibenWeg`
- [ ] `KettenprobeWorkoutUITests`: `testAC16_AeltereAppLaesstNeueProgrammeWarten`, `testN5_UebungsfelderUndHinweisSindSichtbar`
- [ ] Unit: Anlegen und Löschen einer Gewohnheit sind in einem zweiten Kontext sofort sichtbar
- [ ] Dienst: `forms` nennt die Herkunft der Zielkennung; der Prüfdienst verfälscht nur auf Wunsch
- [ ] Ohne Simulator, `Tests/release/test-kettenprobe-auswertung.sh`: N2 Soll und Ist (eine Prüfung weniger → rot, eine mehr → rot, Klasse ohne Soll → rot); AC-28 Speicher unter 2 GB bleibt, ab 2 GB wird geleert und gemeldet, Simulator-Befehle als Attrappe; N3 Auswertung der Gegenprobe (eine grün gebliebene Probe ohne Grund → rot, alle rot → bestanden)
- [ ] Ohne Simulator, `Tests/release/test-kettenprobe-vollstaendig.sh`: N1 Paar ohne Probe → rot; N3 jede Probe hat in der Tabelle eine Gegenprobe oder einen Grund; AC-24 je Klasse liegen Video, Bildtafel und Protokoll versioniert unter `DOCS/artifacts/s13-kettenprobe-230/`
- [ ] N3, Lauf im Simulator: `KETTE_GEGENPROBE=1 Scripts/kettenprobe.sh Klasse/` je Klasse, Protokoll im Repo
- [ ] AC-9b: `Scripts/kettenprobe.sh` zweimal hintereinander, beide Protokolle im Repo

## Definition of Done

- [ ] Soll je Klasse: Meditation 10, Workout 6, Gewohnheiten 9, Erinnerungen 5, Paare 5, Lesen 2, Löschen 3; zwei volle Läufe hintereinander grün, 0 übersprungen.
- [ ] D1 bis D14 einzeln als Abschluss an #262 und an #230, dazu alle Abkürzungen der Probe mit Verbleib in #241; #230 geschlossen.
- [ ] Unit-Suite, Dienst, Prüfer, `Scripts/test-vertrag.sh`, `Tests/release/*` grün.

## Nebenwirkungen und Grenzen

Keine neuen Berechtigungen, Schlüssel, Abhängigkeiten oder Audio-Dateien. Im Simulator setzt die Probe die Health- und Mitteilungsfreigabe der App und leert ihn bei Bedarf ganz. Die UI-Proben laufen nicht in der automatischen Prüfung vor der Auslieferung. Der Text in `forms` wirkt im Betrieb erst nach dem Ausrollen des Dienstes (#241).

## Changelog

- 2026-12-11: Initial spec created, Nachträge N1 bis N4 aufgenommen
