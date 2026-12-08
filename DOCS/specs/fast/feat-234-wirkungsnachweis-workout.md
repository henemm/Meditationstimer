# Mini-Spec: S12 Schnitt 2, Wirkungsnachweis Workout (#234)

Teil von #229 (S12), Epic #160. Maßstab: AC-1 bis AC-6 aus #229, eingeschränkt auf Workout (S1 #193), und D1 bis D14
aus dem Epic. Analyse: `DOCS/context/feat-229-wirkungsnachweis.md`, Abschnitt „Analysis“. Stand: `origin/main` 791244b.

## Ziel vor Ticket

- **Bereich:** Workout. **Baustein:** keiner neu; Nachweis für Teil, Rundenzahl, Schritt nach Zeit, Schritt nach
  Wiederholungen, Seitenwechsel (`program_create`).
- **Was die App schon kann:** alles; Annahme, Ausrollen und Abspielen sind gebaut (#193).
- **Echter Unterschied:** Die Kette Werkzeug → Dienst → App ist für Workout nicht geschlossen (kein Paar trägt
  `delivery`), einzelne Angaben haben keinen Wirkungstest, drei sichtbare Stellen haben keine Kennung.
- **Von Claude lieferbar: ja** (schon heute; es kommt keine neue Fähigkeit dazu).

## Was ändert sich

### 1. Paare (Kette, AC-3/D2)

Die vier Workout-Paare unter `Contracts/deliveries/vertrag/` bekommen `delivery`, wie der Dienst es aus `input` erzeugt
(festes `createdAt`, `itemId` im Muster `claude.<name>-<kennung>`), dazu:

| Datei | `variants` (je genau ein `change`) | `update` | `withdraw` |
|---|---|---|---|
| `zusatz-s1-tabata-klassisch.json` | `symbol` (anderes Symbol), `beschreibung` (anderer Text), `hinweis` (`steps.0.hint` gesetzt), `uebung` (`steps.0.exerciseId` andere Übung), `arbeit-kurz` (`steps.0.workSeconds`), `pause-kurz` (`steps.0.restSeconds`), `runden-2` (`rounds`), `seiten-an` (`steps.0.bothSides: true`), `seiten-aus` (`steps.0.bothSides: false`), `kurz` (`steps` = ein Schritt mit 4 s Arbeit und 2 s Pause; für den Neustart-Test) | ja (Symbol, Beschreibung und Schritte geändert) | ja |
| `s1-kraft-zu-hause.json` | `teil-name` (`parts.0.name`), `teil-runden-2` (`parts.0.rounds`) | nein | nein |
| `zusatz-s1-physio-ruecken.json` | `wiederholungen-7` (`parts.0.steps.0.reps`) | nein | nein |
| `zusatz-s1-huefte-oeffnen.json` | keine | nein | nein |

Jede Variante hat eine eigene `itemId`. Die Dateien unter `valid/` bleiben unverändert (K6).

### 2. Dienst-Tests: neue Datei `server/test/kette-workout.test.ts` (rund 14)

- vier Ketten (`chainOf(t, "program_create", …)`), je Paar ein Test;
- je Paar mit Varianten ein Test: jede Variante wird angenommen und ergibt ihr `delivery` (Tabata 10, Kraft 2, Physio 1);
- `item_update` an Tabata ergibt `update.delivery` (Revision 2); `item_withdraw` nach dem Abholen ergibt `withdraw.delivery`;
- Fassung je Angabe (AC-5/D5): aus dem Tabata-`input` wird im Test je eine Eingabe gebildet, die **nur** `parts`, **nur**
  `reps`, **nur** `bothSides: true` bzw. **nur** `bothSides: false` zusätzlich trägt. Jede wird als `/2` gespeichert, eine
  App mit Kopf `1` bekommt sie nicht (bleibt `waiting`), mit `1,2` schon. Gegenprobe: Tabata ohne diese Angaben bleibt `/1`
  und geht an Kopf `1`. Dazu: `item_update` mit `reps` an Tabata geht nicht an Kopf `1`;
- `hint`, `symbol`, `description` allein lassen die Fassung bei `/1` (ein Test über die drei Varianten).

`server/test/kette.ts`, `kette-geruest.test.ts` und `LeanHealthTimerUITests/ChainDelivery.swift` werden **nicht** geändert
(Schnitt 1 #233 ändert sie gerade); fehlende Helfer stehen lokal in den neuen Dateien.

### 3. App-Code (zählt zur Grenze): drei Kennungen in `WorkoutProgramsView.swift`

- `workout.programRow.<name>.symbol` am Symbol der Karte;
- `workout.programInfo.description` am Beschreibungstext des Info-Blatts;
- `workout.training.exerciseName` am Namen der laufenden Übung.

Kein neuer sichtbarer Text, kein neues Design. Erwartet 3 bis 6 Zeilen, eine Datei. Zeigt ein Wirkungstest einen echten
Fehler, wird er in dieser Runde behoben, solange App-Code ≤ 250 Zeilen und ≤ 5 Dateien bleibt; sonst eigenes Issue.

### 4. UI-Tests: neue Klasse `KetteWorkoutUITests` (rund 10), eingespeist nur über `ChainDelivery`

Kein Test hängt an einer Sprache: Erwartungswerte kommen aus der Paar-Datei oder sind Ziffern. Je Beobachtung liegt genau
eine Lieferung im Bestand; aufgeräumt wird über eine Rücknahme aller Kennungen der Klasse (Muster `WorkoutTeileUITests`,
Programme liegen in `UserDefaults` und überstehen jeden Start).

| Test | Lieferungen | Benanntes Ergebnis |
|---|---|---|
| `testKetteTabataErscheintUndStartet` | Tabata `base` | Karte da, Training startet (Rundenzeile sichtbar) |
| `testSymbolWirktAufDerKarte` | `base` / `symbol` | Wert der Kennung `…symbol` = Symbol der jeweiligen Lieferung, beide verschieden |
| `testBeschreibungWirktImInfoBlatt` | `base` / `beschreibung` | Text unter `workout.programInfo.description` = `description` der jeweiligen Lieferung |
| `testHinweisWirktImTraining` | `base` / `hinweis` | `workout.training.hint` fehlt bzw. zeigt den gelieferten Text |
| `testUebungsnameWirktImTraining` | `base` / `uebung` | `workout.training.exerciseName` nicht leer und verschieden |
| `testTeilNameUndRundenWirkenInDerRundenzeile` | Kraft `base` / `teil-name` / `teil-runden-2` | Rundenzeile enthält den gelieferten Teilnamen; endet auf „1 / 1“ bzw. „1 / 2“ |
| `testWiederholungenWirkenImTraining` | Physio `base` / `wiederholungen-7` | `workout.training.repsCount` enthält „10“ bzw. „7“ |
| `testSeitenwechselWirktImTraining` | `seiten-an` / `seiten-aus` | `workout.training.sideLabel` vorhanden bzw. nicht |
| `testAenderungWirktUndRuecknahmeEntfernt` (AC-6) | `base` → `update()` → `withdraw()` | nach dem Ändern genau eine Karte mit dem neuen Symbol; nach der Rücknahme keine Karte |
| `testGespieltesTrainingUeberstehtNeustart` (AC-4) | `kurz`, zu Ende gespielt, Neustart ohne Lieferung | Karte noch da; `diaryReadout` nennt `programId` = `itemId` der Lieferung und `completed` |

### 5. Unit-Tests: neue Klasse `KetteWorkoutTests` (rund 6), liest `delivery` der Paare über den echten Leser und `ClaudeApply`

- `testArbeitszeitWirkt`: `base` / `arbeit-kurz` → Dauer der ersten Arbeitsphase in der Zeitrechnung des Abspielers verschieden (20 / kurz);
- `testPauseWirkt`: `base` / `pause-kurz` → Dauer der ersten Pause verschieden;
- `testRundenWirken`: `base` / `runden-2` → Wiederholungen des Programms 4 / 2 und Gesamtdauer entsprechend;
- `testTeilRundenRollenAus`: Kraft `base` / `teil-runden-2` → 12 / 14 ausgerollte Schritte, `partRounds` 1 / 2;
- `testSeitenAusGleichtOhneAngabe`: `seiten-aus` verhält sich wie `base` (ein Durchgang), `seiten-an` hat zwei Seiten mit Wechsel;
- `testUebungsnameKommtAusDemKatalog`: `base` / `uebung` → Name der ersten Phase = Katalogname der jeweiligen `exerciseId`.

### 6. Vertrag und Abschluss

- `DOCS/vertrag/lieferformat.md`, nur Abschnitt „Workout“: Satz zu `bothSides: false` (wirkt wie ohne Angabe, hebt die
  Fassung auf `/2`) und Verweis auf die Paare mit Varianten.
- Abschlusskommentar an #234: Tabelle „Angabe → Wirkungstest“ (unten, im Endstand, ohne Zeile „fehlt“), D1 bis D14 je mit
  Beleg, Bilder des Durchlaufs (per `simctl recordVideo` + ffmpeg), Nebenbefunde mit Verbleib.

## Angabe → Wirkungstest (Soll)

| Angabe | Werte | Test |
|---|---|---|
| `name` | Text | Bestand `ClaudeSpeichernUITests` (Name in der Liste); alle Tests finden die Karte am Namen |
| `symbol` | 1–16 Zeichen | `testSymbolWirktAufDerKarte` |
| `description` | Text / fehlt | `testBeschreibungWirktImInfoBlatt` |
| `why` | Text | Bestand `ClaudeKennzeichenUITests` (Info-Blatt) |
| `rounds` (Programm) | 1–99 | `testRundenWirken`, Bestand `testProgrammOhneTeileZeigtBisherigeRundenzeile` |
| `parts[].name` | Text | `testTeilNameUndRundenWirkenInDerRundenzeile` |
| `parts[].rounds` | 1–99 | dito, `testTeilRundenRollenAus` |
| `exerciseId` | Katalog | `testUebungsnameWirktImTraining`, `testUebungsnameKommtAusDemKatalog` |
| `workSeconds` | 1–600 | `testArbeitszeitWirkt` |
| `restSeconds` | 0–600 | `testPauseWirkt` |
| `hint` | Text / fehlt | `testHinweisWirktImTraining` |
| `reps` | 1–99 | `testWiederholungenWirkenImTraining` |
| `bothSides` | true / false / fehlt | `testSeitenwechselWirktImTraining`, `testSeitenAusGleichtOhneAngabe` |
| ältere App: `parts`, `reps`, `bothSides` | je einzeln | Dienst `kette-workout.test.ts`, Fassungstests |
| Ändern, Zurücknehmen | | Dienst Update/Withdraw, `testAenderungWirktUndRuecknahmeEntfernt` |
| Neustart nach Training | | `testGespieltesTrainingUeberstehtNeustart` |

## Nachtrag 2026-12-07: Verbindlicher Maßstab aus dem Issue (Tech Lead, Spurprüfung)

Das Issue #234 trägt seit dem 2026-12-07 den Abschnitt „Verbindlicher Maßstab“ und einen Zusatz für diesen Schnitt. Er
gilt wie ein Akzeptanzkriterium. Die Abschnitte 1 bis 6 sind umgesetzt (Stand a94e48e); gegenüber ihnen kommt dazu:

### 7. `exercise_define` (Übung definieren und im Programm verwenden)

- **Paare (Kette, D2):** zwei neue Dateien unter `Contracts/deliveries/vertrag/`, `delivery` aus dem Dienst erzeugt:
  - `zusatz-s1-uebung-<name>.json` (`tool: exercise_define`) mit `variants` (je genau ein `change`): `name`, `name-en`,
    `kategorie`, `wirkung`, `anleitung`, `notizen`; dazu `update` und `withdraw`.
  - `zusatz-s1-programm-eigene-uebung.json` (`tool: program_create`): ein Programm, dessen Schritt auf die gelieferte
    Übung zeigt (`exerciseId` `claude.…` der Übungs-Basis).
  Lässt die Formprüfung des Vertrags (`server/test/vertrag.test.ts`, `Scripts/test-vertrag.sh`; Dateien von S10, nicht
  ändern) eine solche Datei nicht zu, wird das gemeldet und nicht umgangen.
- **Dienst-Tests** (in `kette-workout.test.ts`): Kette Übung, jede Variante ergibt ihr `delivery`, Update (Revision 2),
  Withdraw; Kette Programm nach vorheriger Übungslieferung; Fassung für eine App mit Kopf `1`.
- **Wirkung je Angabe (D3), zwei Lieferungen mit genau einem Unterschied, benanntes Ergebnis:**

| Angabe | Werte | Ergebnis in der App |
|---|---|---|
| `name` | ≤ 40 Zeichen | `workout.training.exerciseName` im laufenden Training des Programms = gelieferter Name (UI) |
| `nameEn` | fehlt / ≤ 40 | angezeigter Name bei englischer App-Sprache (Unit, über die Namensauflösung; kein UI-Test mit erzwungener Sprache) |
| `category` | 9 Werte | Kategorie im Übungs-Blatt (UI; fehlt eine Kennung, kommt sie dazu) |
| `effect` | ≤ 600 | `exerciseDetail.effect` |
| `instructions` | ≤ 1500 | `exerciseDetail.instructions` |
| `notes` | fehlt / ≤ 600 | Anzeige im Übungs-Blatt; wird `notes` nirgends angezeigt, ist das ein Befund (beheben, wenn klein, sonst Issue) |
| `exerciseId` = `claude.*` | | Programm mit eigener Übung startet, Name der Übung läuft im Training (UI) |
| `why` | Text | Bestand (Info-Blatt) bzw. neuer Test, falls für die Übung keiner besteht |
| `package` (Übung und Programm) | fehlt / ≤ 40 | Test dort, wo die Angabe wirkt; wirkt sie in der App nicht sichtbar, steht das mit Beleg im Abschlusskommentar |
| Grenzen (`steps` 1–40, `parts` 1–8, 120 Schritte, 14 400 s, Namensgleichheit, unbekannte Kategorie) | | Ablehnung des Dienstes mit Grund und Ausweg: Bestand `mcp-write.test.ts` (Gleichlauf `invalid/`), in der Abschlusstabelle je Zeile genannt |

- **Echter Weg und Neustart (D4), Ändern und Zurücknehmen (D8)** für die Übung: Programm mit eigener Übung gespielt,
  Neustart ohne Lieferung, Karte und Übung noch da; nach `update()` der neue Name im Training, nach `withdraw()` kein
  Eintrag mehr in der Übungsauswahl.

### 8. Sprache (D9): bestehende Workout-UI-Tests bereinigen

- Betroffen: `WorkoutCountdownUITests`, `WorkoutHintUITests`, `WorkoutRepsUITests`, `WorkoutSidesUITests`,
  `WorkoutSoundUITests`, `WorkoutTeileUITests`, `ClaudeUebungsauswahlUITests` und die Workout-Fälle in
  `ClaudeSpeichernUITests`, `ClaudeKennzeichenUITests`, `ProgrammFreigabeUITests`.
- Kein Start mit `-AppleLanguages`/`-AppleLocale`; gefunden wird über Kennungen, Erwartungswerte sind Ziffern oder
  kommen aus der Lieferung. Was geprüft wird, bleibt gleich (D7), nur der Weg zum Element ändert sich.
- Fehlende Kennungen kommen im App-Code dazu (zählt zur Grenze, erwartet rund 10 Zeilen): Pause, Weiter, Beenden,
  Überspringen, Schließen, Countdown-Text, Ring-Text, Abschnitt-Zähler im Training; Zeile „je Seite“ und Fußzeile im
  Schritt-Editor. Systemdialoge (Health, Mitteilungen) laufen weiter über `HealthSheetHelper`.
- Ein Test, dessen Gegenstand die Übersetzung selbst ist (z. B. englische Katalognamen), kann nicht ohne Sprache
  laufen: Er wird auf Unit-Ebene verlegt (Namensauflösung bzw. Text je Sprache aus der Übersetzungsdatei). Auf
  UI-Ebene bleibt in diesem Bereich **kein** Test mit erzwungener Sprache oder Textsuche zurück (D9 ohne Ausnahme);
  der Abschlusskommentar nennt je verlegtem Test den alten und den neuen Namen.

- **Automatischer Nachweis für D9 (Nachtrag 2):** neues Prüfskript `Tests/release/test-234-sprache.sh` (Muster
  `Tests/release/test-178-umfang.sh`), zuerst rot, am Ende grün. Es schlägt fehl, wenn in den oben genannten zehn
  Dateien oder in `KetteWorkoutUITests.swift` (a) `-AppleLanguages` oder `-AppleLocale` vorkommt, (b) ein Element über
  ein Text-Prädikat gesucht wird (`label ==`, `label CONTAINS`, `label BEGINSWITH`, `label MATCHES`) oder (c) ein
  Element über einen festen Text angesprochen wird (`buttons["…"]`, `staticTexts["…"]`, `textFields["…"]` mit einem
  Literal, das keine Kennung mit Punkt ist). Erlaubt bleiben Vergleiche mit Werten aus der Lieferung, Ziffern und
  Kennungen. Für die Atem-Fälle in `ClaudeSpeichernUITests` und `ClaudeKennzeichenUITests` (Bereich Meditation,
  Schnitt 3 #235) führt das Skript eine namentliche Liste der ausgenommenen Testmethoden; sie steht im
  Abschlusskommentar. Eigene Hinweisfenster der App (Health-Freigabe vor dem Training) spricht der Test über das
  Fenster und die Position des Knopfs an, nicht über den Wortlaut.

### 9. Kein stilles Überspringen, Nebenbefunde

- `server/test/mcp-write.test.ts` lässt im Gleichlauf `valid/exercise-update-same-name.json` aus (die `itemId` vergibt
  der Dienst). Der Fall wird durch `update` des neuen Übungs-Paars über die Kette belegt und im Abschlusskommentar mit
  Namen und Grund genannt.
- Unbedingte `XCTSkip` in Alt-Tests mit Workout-Bezug (`LeanHealthTimerUITests.swift`) betreffen keine Beispieldatei;
  sie stehen als Nebenbefund mit Verbleib im Abschlusskommentar.
- Jede Prüfernotiz, auch Stufe LOW, bekommt im Abschlusskommentar einen Verbleib (behoben, Issue-Nummer, verworfen mit
  Grund). Schon bekannt: `WorkoutHintUITests/test_infoButton_forPresetPlanke_showsContent` fiel einmal durch (Tipp
  wartet 60 s auf Ruhe der App, Training geht in die Pause); `dismissHealthSheetIfAny()` ohne `until` braucht nach dem
  Programmstart teils über 60 s.

Die Aussage unten „bestehende Workout-Tests unverändert“ gilt damit für ihren Inhalt, nicht für Sprache und Suchweg.
Reihenfolge der Umsetzung: erst Abschnitt 7 (Paare und Dienst rot → grün, dann App), danach Abschnitt 8.

## Nachtrag 2, 2026-12-07 abends: Formprüfung kennt `exercise_define` nicht (Meldung nach Abschnitt 7)

Gemeldet wie in Abschnitt 7 verlangt, nichts umgangen (Developer-Lauf ohne Schreibschritt angehalten). Befund:

- `server/test/vertrag.test.ts` (Zeile 32/115) und `Scripts/test-vertrag.sh` (Zeile 189/203) führen `exercise_define`
  nicht in der Liste der Lieferwerkzeuge; ein Übungs-Paar fällt als „kein Lieferwerkzeug“ durch.
- `vertrag.test.ts` prüft Paare ohne Bestand an gelieferten Übungen (Zeile 176 `validateDelivery` ohne Kontext, Zeile
  218 Annahme über `withStock` aus `server/test/s10-stock.ts`, das nur Atem, Programm und Tracker kennt); ein Programm
  mit `exerciseId` `claude.*` fällt als „Übung unbekannt“ durch.
- `DOCS/vertrag/felder.json` kennt `nameEn`, `category`, `effect`, `instructions`, `notes` nicht.

Entscheidung (Tech Lead dieser Sitzung): Die Prüfung wird **erweitert**, nicht umgangen. Der Grund für das Tabu war die
parallel laufende Arbeit an S10 #178; sie ist ausgeliefert und eingearbeitet. Mit der Sitzung zu #233 abgestimmt
(2026-12-07): Sie fasst die vier Dateien nicht an; Bedingung von dort: nur additiv, Prüfung von Dateiname und Schritt
(um Zeile 123) und `builtin.noalc` ohne Kontext bleiben wie sie sind.

### 10. Erlaubte Änderungen an der Formprüfung (nur additiv)

- `server/test/vertrag.test.ts` und `Scripts/test-vertrag.sh`: `exercise_define` in die Liste der Lieferwerkzeuge.
- `server/test/vertrag.test.ts`, `server/test/s10-stock.ts`: Übungen aus den Übungs-Paaren unter `vertrag/` zählen als
  Bestand bzw. Prüfkontext (bekannte Übungen), so wie heute Atem, Programm und Tracker. Keine bestehende Zusicherung
  wird gelockert oder entfernt; alle bisherigen Fälle bleiben grün (Gegenprobe: Zahl der Tests vorher ≤ nachher).
- `DOCS/vertrag/felder.json` und `DOCS/vertrag/lieferformat.md` (nur Abschnitt „Workout“): die fünf Feldnamen der Übung
  mit Rückbezug, dazu der Verweis auf die zwei neuen Paare.
- Alles andere von S10 bleibt unberührt (`LoeschenRueckfrageUITests.swift`, `ReminderListUITests.swift`, `s10-*.json`,
  Erinnerungs-Tests, Abschnitt „Erinnerung“). `server/src/**` bleibt unverändert.

### 11. Befunde der Bestandsaufnahme (vor dem ersten Test bekannt, als Erwartung festgehalten)

- **`nameEn` wirkt in der App nicht** (wird gelesen und gespeichert, aber nie angezeigt). Das ist ein echter Fehler im
  Sinn von Abschnitt 3: Der Unit-Test aus Abschnitt 7 (Name bei englischer App-Sprache) ist zuerst rot; behoben wird in
  der Namensauflösung der gelieferten Übung (fehlt `nameEn`, gilt `name`). Bleibt in der Grenze (App-Code ≤ 250 Zeilen).
- **`notes`** wird im Übungs-Blatt angezeigt, hat aber keine Kennung; **Kategorie** ebenso. Beide bekommen eine Kennung
  (`exerciseDetail.notes`, `exerciseDetail.category`) und je einen benannten UI-Test (`testNotizenWirkenImUebungsBlatt`,
  `testKategorieWirktImUebungsBlatt`).
- **`package`** ist in der App nirgends sichtbar (gewollt, „kein Hinweis von Claude“); es wirkt nur intern (Rücknahme
  je Paket). Beleg im Abschlusskommentar statt Wirkungstest in der Oberfläche; die Abwesenheit prüft der Bestand
  `ClaudeKennzeichenUITests`.
- **Abschnitt 8, Umfang:** Es fehlen mehr Kennungen als geschätzt (rund 20 Stellen, je eine Zeile: Trainingskarte,
  Countdown, Schritt-Editor, Programm-Editor, Info-Blatt, Übungs-Blatt, Health-Hinweise der App, freier Start).
  Erwartet 25 bis 40 Zeilen App-Code, keine neue Datei, kein sichtbarer Unterschied.
- **Abschnitt 8, Texte als Gegenstand:** Wo ein Test nur einen **Wechsel** prüfen will (Seite rechts → links, Pause →
  Weiter, Rundenzeile), prüft er künftig Ziffern, das Vorhandensein der Kennung oder dass sich der Wert ändert, nicht den
  Wortlaut. Wo der Wortlaut selbst der Gegenstand ist (Beschriftung des Hinweisfelds deutsch/englisch, „keine englischen
  Katalognamen“, „je Seite“, englische Fassung des Info-Blatts), wandert die Prüfung vollständig auf Unit-Ebene (Text je
  Sprache aus der Übersetzungsdatei); auf UI-Ebene bleibt keine Ausnahme (D9). Die Abwesenheit eines Hinweises „von
  Claude“ wird auf UI-Ebene über die Abwesenheit der Kennungen geprüft, der Wortlaut je Sprache auf Unit-Ebene.
  `WorkoutSoundUITests` erzwingt keine Sprache, sucht aber Text; es wird wie die anderen bereinigt. Systemdialoge von
  iOS (Health, Mitteilungen) sind keine Oberfläche der App und laufen weiter über `HealthSheetHelper`, der beide
  Sprachen bedient, ohne eine zu erzwingen.

## Was darf sich nicht ändern

- Dateien von S10 #178: `LoeschenRueckfrageUITests.swift`, `ReminderListUITests.swift`, `s10-*.json`,
  Erinnerungs-Tests; Abschnitt „Erinnerung“ im Vertrag. `server/test/vertrag.test.ts` und `Scripts/test-vertrag.sh` nur
  additiv nach Abschnitt 10.
- Dateien von Schnitt 1 #233: `server/test/kette.ts`, `kette-geruest.test.ts`, `ChainDelivery.swift`, Gewohnheiten-Paare,
  `ChallengeTodayCard.swift`, `TrackerRow.swift`, Abschnitt „Gewohnheiten“ im Vertrag.
- Dateien unter `Contracts/deliveries/valid/` und die bestehenden Workout-Tests (D7): unverändert grün.
- Verhalten des Dienstes und der App: keine Änderung außer Kennungen (Abschnitte 3, 8, 11) und der Anzeige von
  `nameEn` (Abschnitt 11).

## Prüfung (alles automatisch)

1. `server/`: `npm run test:local`, Zahl der Tests im Protokoll; `Scripts/test-vertrag.sh` grün (Änderung nur nach
   Abschnitt 10); `Tests/release/test-234-sprache.sh` grün (D9).
2. Unit-Suite komplett, `Executed N tests`.
3. UI: `KetteWorkoutUITests/` und die bestehenden Workout-Klassen (`WorkoutTeileUITests/`, `WorkoutHintUITests/`,
   `WorkoutRepsUITests/`, `WorkoutSidesUITests/`) mit `UITEST_NO_RETRY=1`; vorher Sperrdateien prüfen und warten.
4. Durchlauf im Simulator als Nutzer mit dem ausgelieferten Stand, Bilder ans Issue.
5. Vor der Auslieferung Hauptstand einarbeiten, Suiten danach erneut.

## Reihenfolge (Lieferprobe zuerst)

1. Rot: `testKetteTabataErscheintUndStartet` (Paar hat noch kein `delivery`) und die Dienst-Kette für Tabata.
2. Rot: übrige Dienst-, Unit- und UI-Tests.
3. Grün: Paar-Dateien (aus dem Dienst erzeugt, nicht von Hand), drei Kennungen, Vertrag.
