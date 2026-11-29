---
entity_id: feature-59-abschrift-v2
type: feature
created: 2026-11-29
updated: 2026-11-29
status: draft
workflow: feat-59-abschrift-tagebuch
issue: 59
epic: 44
parent: feature-57-s3-abschrift
---

# Abschrift Fassung 2: Tagebuch, Rückmeldungen und Serien für Claude (#59, B3b)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Die Abschrift, die die App dem Habits-Dienst schickt, wächst von Fassung 1 auf Fassung 2: Zusätzlich zu Übungen, Programmen, Atemübungen und Lieferergebnissen enthält sie jetzt den Verlauf der letzten 90 Tage (Einheiten mit Art, Dauer, abgeschlossen oder abgebrochen, bei Workouts die Rückmeldung „Passte das Programm?“) und die Serien Meditation und Workout (aktuell und längste). Damit kann Claude über das Werkzeug `history` Programme am tatsächlichen Verlauf ausrichten (Konzept Abschnitt 8, Beispiel „Anpassen“).

Sichtbar für Henning: nichts. Kein Bildschirm ändert sich; der Abgleich im Hintergrund verschickt nur eine Datei mit mehr Inhalt. Die Serie „längste“ wird ab jetzt im Hintergrund mitgezählt, ohne Anzeige in der App.

## Source

- Kontext und Analyse: `DOCS/context/feat-59-abschrift-tagebuch.md` (Abschnitt „Analysis“ und „PO-Entscheidungen (2026-11-29)“, verbindlich)
- Vorgänger (Regeln R1 bis R14 gelten weiter, außer `version`, die jetzt 2 ist): `DOCS/specs/features/feature-57-s3-abschrift.md`
- Vertrag: `openspec/specs/integrations/claude-rueckblick.md`, Abschnitt 2; Schema `Contracts/transcript/transcript-v2.schema.json` (einzige Quelle der Feldnamen und Grenzen); Beispiele `Contracts/transcript/v2/{valid,invalid}/`
- Dienstprüfung über das Schema hinaus: `server/src/transcripts.ts`, `historyProblem` (Zeitfenster 90 Tage, `programId` in `programs` bzw. `breaths`, `current ≤ longest`); der Dienst lehnt eine ungültige Abschrift **ganz** ab, deshalb sortiert die App Unpassendes vorher aus
- Tagebuch: `DOCS/specs/features/feature-49-tagebuch.md`, Code `Meditationstimer iOS/Models/SessionDiary.swift`

## PO-Entscheidungen (2026-11-29, nicht neu zu entscheiden)

- **Weiche A1:** Freie Intervall-Einheiten (Workout ohne Programm, `WorkoutTab.swift`, `programId` nil) bleiben aus dem Rückblick weg. Eine Vertragsänderung (Variante A2, Dienst-Deploy) wäre ein eigenes Ticket, nur auf Wunsch des PO.
- **Weiche B1:** „Längste Serie“ wird ab jetzt als laufender Bestwert mitgezählt; Startwert ist die aktuelle Serie. Nichts davon wird in der App angezeigt.
- „Was Claude sieht“ in den Einstellungen entfällt (in #57 vom PO am 2026-11-26 gestrichen).

## Abgrenzung

- **Nicht in Scope:** Anzeige „Was Claude sieht“ in den Einstellungen; `reminders`, `challenges`, `trackers` der Fassung 2 (eigene Issues, die Felder bleiben in der Abschrift weg); jede Änderung am Dienst, am Schema oder an den Vertragsbeispielen; freie Workouts im Rückblick (A1); eine eigene Behandlung von Abschriften über 256 KiB (siehe Risiken).
- **Kein neuer Versand, kein neuer Auslöser:** Der Abgleich (`ClaudeSync`) bleibt, wie er ist; er reicht nur die zwei neuen Eingaben durch.
- **Keine Oberfläche, keine neuen Texte, keine neuen Rechte, keine neuen Audio-Dateien.** Die einzige gespeicherte Änderung ist das neue Feld `longestStreakDays` in `StreakData` (UserDefaults-Schlüssel `meditationStreak` und `workoutStreak`; alte Werte ohne das Feld bleiben lesbar, siehe R21).

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine neue; Entscheidungen stehen in der Analyse und sind hier festgeschrieben.

- **Aussortieren statt Ablehnung:** Was der Dienst nicht annimmt (Einheit ohne Baustein in der Abschrift, Einheit außerhalb des Zeitfensters), wird vor dem Senden weggelassen. Der Dienst lehnt sonst die ganze Abschrift ab, und Claude sähe gar nichts mehr.
- **Referenzprüfung gegen die tatsächlich gebauten Listen:** Eine Einheit bleibt nur, wenn ihre `programId` in den `programs` bzw. `breaths` steht, die **in dieser Abschrift ausgegeben werden** (nach Auslassen nach R10, Deduplizieren und Kappen auf 200), nicht gegen die gespeicherten Programme. Nur so ist die Dienstprüfung garantiert erfüllt.
- **Tagebuch und Serien blockieren den Abgleich nicht (Festlegung zu R14):** Sind Tagebuch oder Serien nicht lesbar, setzt das **nicht** `unreadable`. Begründung: `unreadable` schützt Bausteine vor dem Überschreiben mit leeren Listen (R14); für den Verlauf ist „leer“ ehrlich und selbstheilend (das nächste `record` überschreibt ein beschädigtes Tagebuch, der nächste Serien-Abgleich die Serien), ein Block würde dagegen den ganzen Abgleich, auch Programme und Lieferergebnisse, dauerhaft anhalten, weil niemand den Wert repariert. Folge: unlesbares Tagebuch ergibt `sessions: []`, unlesbare oder fehlende Serie ergibt 0/0 für diese Serie.
- **Serie „längste“:** B1 (laufender Bestwert ab jetzt).

Alternativen, verworfen:
- **A2, Vertrag lockern (`programId` bei `workout` optional):** berührt Schema, Dienst und Deploy; freie Einheiten wären sichtbar, aber der Aufwand steht in keinem Verhältnis, solange der PO sie nicht braucht.
- **A3, Pseudo-Programm `own.free-hiit`:** Phantom-Baustein in `programs`, irreführend für Claude.
- **B2, aus dem Tagebuch berechnen:** nur 90 Tage, andere Regeln als die App-Serie (Joker, Mindestminuten), `current > longest` möglich.
- **B3, `longest = current`:** falsche Aussage „Rekord = heute“.
- **B4, aus der gesamten Health-Historie rechnen:** echter Rekord, aber asynchron und mit Abfrage über Jahre; deutlich mehr Aufwand.
- **Unlesbares Tagebuch blockiert den Abgleich:** siehe oben, verworfen.

## Scope

App-Code (Grenze 250 Zeilen gilt nur für App-Code; Tests, Goldendateien und TypeScript-Tests zählen nicht):

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Meditationstimer iOS/Models/TranscriptBuilder.swift` | ändern | `version` 2; `TranscriptInput` um `diary`, `streaks`; `readCurrent` liest beides tolerant; `build` mit zwei neuen Parametern; reine Funktionen `history(...)`, `session(...)`, `streak(...)` | 80 bis 100 |
| `Meditationstimer iOS/StreakManager.swift` | ändern | `StreakData.longestStreakDays` (Migration `decodeIfPresent ?? 0`), `updateStreak` zählt `max(longest, current)`, `updateStreak` von `private` auf intern (Testbarkeit), zwei Konstanten für die Schlüssel | 15 bis 20 |
| `Meditationstimer iOS/Claude/ClaudeSync.swift` | ändern | Aufruf von `build` um `diary:` und `streaks:` ergänzen | 2 bis 3 |

Summe App-Code geschätzt 100 bis 140 Zeilen (Grenze 250), Funktionen je höchstens 50 Zeilen. Nicht zum Budget: `LeanHealthTimerTests/TranscriptBuilderTests.swift`, `LeanHealthTimerTests/StreakManagerTests.swift`, die drei Goldendateien `Contracts/transcript/app-generated/{empty,full,limits}.json` (auf Fassung 2 neu erzeugt), `Contracts/validator/test/app-generated.test.ts` (Schema v2), neu `server/test/app-generated.test.ts`. `Meditationstimer iOS/` und `LeanHealthTimerTests/` sind synchronisierte Gruppen; kein Eingriff in `project.pbxproj`. Watch und Widget nutzen keinen betroffenen Typ (Build-Wächter bleibt).

Betroffen sind damit 3 App-Dateien plus Testdateien und Goldendateien. Das liegt über 4 bis 5 Dateien nur, wenn man Tests und erzeugte Prüfdaten mitzählt; die Goldendateien sind erzeugte Daten ohne Logik, die Tests sind vom Budget ausgenommen. Die v1-Goldendateien entfallen: die App baut kein v1 mehr, die Dateien werden durch ihre v2-Nachfolger gleichen Namens ersetzt; Fassung 1 bleibt als Vertragsbeispiel in `Contracts/transcript/valid/` für den Dienst bestehen.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `SessionDiary`, `SessionDiaryEntry` (`startedAt`, `kind`, `programId`, `durationSeconds`, `completed`, `rating`, `note`) | Upstream (#49) | Tagebuch liegt als JSON in `UserDefaults`, Schlüssel `sessionDiary`; `SessionDiary(defaults:).entries()` liefert bei Unlesbarem `[]` |
| `StreakData` (`meditationStreak`, `workoutStreak` in `UserDefaults`) | Upstream | erhält `longestStreakDays` |
| `TranscriptBuilder` (`clean`, `iso`, `clamp`, `unique`, `matches`), Regeln R1 bis R14 | Upstream (#57) | werden wiederverwendet |
| Schema `transcript-v2.schema.json`, Dienst `server/src/transcripts.ts` | Vertrag (#58, B3a) | unverändert; Dienst nimmt Fassung 1 und 2 an |
| `ClaudeSync` (einziger App-Aufrufer von `readCurrent` und `build`) | Downstream | |
| Werkzeug `history` des Dienstes | Downstream | bekommt erst mit #59 echte Daten |

## Expected Behavior

- Input: `build(sets:presets:claudeExercises:log:diary:streaks:now:) -> Data` mit `diary: [SessionDiaryEntry]` und `streaks: TranscriptStreaks` (zwei Paare `current`/`longest`, je für Meditation und Workout). `readCurrent(defaults:) -> TranscriptInput` liefert zusätzlich `diary` und `streaks`. Beide neuen Parameter von `build` haben keinen Vorgabewert, damit kein Aufrufer sie vergessen kann.
- Output: UTF-8-JSON nach Fassung 2, endet mit genau einem Zeilenumbruch; Ausgabeoptionen wie in R1 bis R14 (`sortedKeys`, `prettyPrinted`, `withoutEscapingSlashes`).
- Side effects: keine. `readCurrent` und `build` schreiben nichts (weder Sicherung noch Schlüssel); einzige Schreib-Änderung des Features ist, dass `StreakManager.updateStreak` das neue Feld `longestStreakDays` mitführt und mit den Serien speichert.

### Regeln (fortlaufend ab R15; R1 bis R14 gelten weiter, außer wie unten geändert)

**R15. Hülle (ändert R1).** `version` ist die Zahl 2. Die Schlüssel der obersten Ebene sind genau `version`, `generatedAt`, `exercises`, `programs`, `breaths`, `deliveries`, `history`. `reminders`, `challenges`, `trackers` kommen nicht vor. `history` hat genau die Schlüssel `sessions` und `streaks`; `sessions` ist immer vorhanden (leer als `[]`).

**R16. Zeitfenster.** Eine Einheit des Tagebuchs bleibt nur, wenn mit `g = generatedAt` auf ganze Sekunden abgerundet (wie `iso()`) und `s = startedAt` ebenfalls auf ganze Sekunden abgerundet gilt: `g − 90 · 86400 s ≤ s ≤ g`. Beide Grenzen sind eingeschlossen (genau 90 Tage und genau `generatedAt` bleiben). Einträge „in der Zukunft“ (zum Beispiel durch Uhrumstellung) und ältere entfallen. Gerundet wird, weil der Dienst die ausgegebenen, auf Sekunden gerundeten Zeitstempel vergleicht, nicht die Rohwerte. `startedAt` wird wie jedes Datum nach R2 ausgegeben.

**R17. Abbildung je Art.** Je Einheit die Felder `startedAt`, `kind` (`meditation`, `workout` oder `breath`, der Rohwert der App), `durationSeconds` (auf 0 bis 86400 geklemmt), `completed`; nichts sonst (Datenschutzgrenze, R23).
- `meditation`: ohne `programId` und ohne `feedback`, auch wenn im Tagebuch eine `programId` oder Bewertung stünde.
- `breath`: mit `programId`, ohne `feedback`, auch wenn eine Bewertung im Tagebuch stünde.
- `workout`: mit `programId`; `feedback` nur bei gesetzter `rating`: `{ "rating": …, "note": … }`. `note` läuft durch `clean(note, 200, lines: false)` (R9: Steuerzeichen und Zeilenumbrüche entfernt, auf 200 Unicode-Skalare gekürzt); ist die Notiz danach leer (nur Leerraum oder nicht gesetzt), entfällt nur `note`, `feedback` bleibt mit `rating`. Eine Notiz ohne Bewertung ergibt kein `feedback`. `rating` wird als `too_easy`, `right` oder `too_hard` ausgegeben (Rohwert von `SessionDiaryEntry.Rating`).

**R18. Referenzprüfung und freies Workout (A1).** `workout` und `breath` bleiben nur, wenn ihre `programId` (Tagebuch) genau gleich der `id` eines Eintrags in den **tatsächlich ausgegebenen** `programs` (bei `workout`) bzw. `breaths` (bei `breath`) ist, also nach Auslassen (R10), Deduplizieren (R11) und Kappen auf 200 (R12). Sonst entfällt die Einheit ganz. Das trifft: freies Workout ohne Programm (`programId` nil, A1), gelöschte oder umbenannte Programme und Atemübungen (die Kennung `own.<uuid>` verschwindet mit dem Baustein), Bausteine, die nach R10 ausgelassen oder durch R12 abgeschnitten wurden, und eine Kennung, die zwar in der anderen Liste steht (Programm statt Atemübung und umgekehrt), aber nicht in der passenden. `meditation` ist von R18 nicht betroffen.

**R19. Reihenfolge und Höchstzahl.** Nach R16 und R18 aufsteigend nach `startedAt` sortiert (bei gleichem `startedAt` nach `kind`, `meditation` vor `workout` vor `breath`, für Determinismus), dann höchstens die **letzten** 1000 (die neuesten). Es gibt keine Deduplizierung über die Ausgabe hinaus (das Tagebuch dedupliziert beim Schreiben).

**R20. Serien.** `streaks.meditation` und `streaks.workout` je `{ "current": c, "longest": l }`, aus `StreakData` (R21). Mit `c' = clamp(currentStreakDays, 0, 10000)` und `l' = clamp(max(longestStreakDays, currentStreakDays), 0, 10000)` wird `current = c'` und `longest = max(l', c')` ausgegeben, sodass der Dienst-Check `current ≤ longest` immer erfüllt ist. Ist der Schlüssel `meditationStreak` bzw. `workoutStreak` nicht vorhanden oder nicht lesbar (kein gültiges `StreakData`), ist diese Serie `{ "current": 0, "longest": 0 }` (siehe ADR: blockiert den Abgleich nicht).

**R21. `StreakData` und „längste Serie“ (B1).** `StreakData` bekommt `longestStreakDays: Int`. Migration: fehlt das Feld im gespeicherten JSON, ist es 0 (`decodeIfPresent ?? 0`), das übrige Dekodieren bleibt unverändert; `init()` setzt 0. `StreakManager.updateStreak` setzt nach der Neuberechnung `longestStreakDays = max(longestStreakDays, currentStreakDays)`. Der Bestwert sinkt nie. Startwert nach der Migration ist damit die aktuelle Serie beim ersten Abgleich. Nichts davon wird in der App angezeigt. Die Schlüssel `meditationStreak` und `workoutStreak` stehen als Konstanten in `StreakManager` und werden von `loadStreaks`, `saveStreaks` und `TranscriptBuilder.readCurrent` gemeinsam benutzt (kein doppeltes Literal).

**R22. Lesen (ergänzt R14).** `readCurrent` liest das Tagebuch mit `SessionDiary(defaults: defaults).entries()` und die Serien mit `JSONDecoder` aus den beiden Schlüsseln; es schreibt nichts, legt keine Sicherung an und löst keine Benachrichtigung aus. Fehlender oder unlesbarer Wert: `diary = []` beziehungsweise Serie 0/0 (R20); `unreadable` bleibt von beiden unberührt und wird nur wie in R14 gesetzt. `ClaudeSync` reicht `input.diary` und `input.streaks` an `build` durch.

**R23. Datenschutzgrenze (Konzept 7).** Die Ausgabe enthält auf keiner Ebene einen Schlüssel außerhalb der Liste des Schemas `transcript-v2.schema.json` für die ausgegebenen Teile: oberste Ebene (R15), `history` (`sessions`, `streaks`), Einheit (`startedAt`, `kind`, `programId`, `durationSeconds`, `completed`, `feedback`), `feedback` (`rating`, `note`), Serie (`meditation`, `workout` mit `current`, `longest`). Insbesondere nie die interne `id` des Tagebucheintrags, Puls, Kalorien, Herzfrequenz, Tracker-Einträge, Stimmung, Health-Rohdaten, Notizen außer der Rückmeldungs-Notiz.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests/TranscriptBuilderTests.swift`, wenn nicht anders genannt. Hilfsmittel: fester Bestand (Fixtures) und fester Zeitpunkt `goldenNow = 2026-11-24T08:30:00Z`; Goldendateien werden wie bisher über `#filePath` aus `Contracts/transcript/app-generated/` gelesen und Byte für Byte verglichen. Das Tagebuch der Fixtures enthält mindestens: eine Meditation, ein Workout mit Programm und Bewertung samt Notiz, ein Workout mit Bewertung ohne Notiz, ein abgebrochenes Workout ohne Bewertung, eine Atemübung, dazu die Grenzfälle der Fenster-AC. Die Fixtures stehen in der Testdatei, die Goldendateien entstehen einmalig aus dem fertigen Builder und werden von Hand im Diff geprüft; kein Test schreibt eine Goldendatei.

- **AC-1 (Unit): Leere Abschrift gleich Goldendatei v2.** Given leere Listen, leeres Tagebuch, Serien 0/0 und `goldenNow`, When `build`, Then Bytes gleich `app-generated/empty.json`; die Datei enthält `version` 2, 67 Katalogübungen, `history.sessions` als `[]` und `history.streaks` mit 0/0. Test: `testLeereAbschriftGleichGoldendatei` (angepasst).
- **AC-2 (Unit): Vollständige Abschrift gleich Goldendatei v2.** Given der feste Bestand mit Tagebuch (jede Art, `completed` true und false, Rückmeldung mit und ohne Notiz, Workout mit Programm eigener und Claude-Herkunft, Atemübung) und Serien (z. B. Meditation 4/21, Workout 0/9), When `build`, Then Bytes gleich `app-generated/full.json`. Test: `testVollstaendigeAbschriftGleichGoldendatei` (angepasst).
- **AC-3 (Unit): Grenzfälle gleich Goldendatei v2.** Given zusätzlich mindestens 1005 gültige Einheiten im Fenster (die ältesten 5 fallen weg), Einheiten genau an den Fenstergrenzen, eine Notiz mit Steuerzeichen und 201 Skalaren, ein Serienpaar mit `current > longest` (Eingabe) und mit Werten über 10000, When `build`, Then Bytes gleich `app-generated/limits.json`; die Datei bleibt unter 256 KiB (Protokoll der Größe im Test; Prüfung `data.count < 262_144`). Test: `testGrenzfaelleGleichGoldendatei` (angepasst).
- **AC-4 (Unit): Hülle und Schlüsselmenge (R15, R23).** Given beliebiger Bestand mit allen Arten, When die Ausgabe als JSON gelesen wird, Then ist `version` die Zahl 2, die oberste Ebene hat genau die Schlüssel `version`, `generatedAt`, `exercises`, `programs`, `breaths`, `deliveries`, `history`; `history` hat genau `sessions` und `streaks`; jede Einheit hat nur Schlüssel aus {`startedAt`, `kind`, `programId`, `durationSeconds`, `completed`, `feedback`}, `feedback` nur aus {`rating`, `note`}, jede Serie genau `current` und `longest`; die Schlüssel `id`, `rating` und `note` stehen nicht auf Ebene der Einheit; kein Wert ist `null`; rekursiv kommt kein Schlüssel vor, den `transcript-v2.schema.json` nicht an dieser Stelle kennt (Test liest die Erlaubnisliste aus der Schemadatei über `#filePath`, damit die Liste nicht von Hand gepflegt wird). Test: `testHuelleUndSchluesselmengeFassung2` (ersetzt `testHuelleHatGenauDieSchemafelder`).
- **AC-5 (Unit): Zeitfenster (R16).** Given `goldenNow` und Einheiten bei `goldenNow − 90 d` (bleibt), `goldenNow − 90 d − 1 s` (entfällt), `goldenNow` (bleibt), `goldenNow + 1 s` (entfällt), `goldenNow − 90 d − 0,5 s` (entfällt, weil abgerundet auf `−90 d − 1 s`) und `goldenNow + 0,5 s` (bleibt, abgerundet gleich `goldenNow`) und `goldenNow` mit Sekundenbruchteil `…:30.9`, When `build`, Then stehen genau die „bleibt“-Einheiten in der Ausgabe, jede Einheit liegt im Fenster, gemessen mit den ausgegebenen Zeitstempeln. Test: `testZeitfensterRelativZuGeneratedAt`.
- **AC-6 (Unit): Reihenfolge und Höchstzahl (R19).** Given 1005 gültige Einheiten in gemischter Reihenfolge und zwei Einheiten mit gleichem `startedAt` (`breath`, `meditation`), When `build`, Then sind es genau 1000 Einheiten, die 1000 neuesten, aufsteigend nach `startedAt`, bei Gleichheit `meditation` vor `breath`; zweimal gebaut sind die Bytes gleich (Determinismus). Test: `testSessionsAufsteigendUndHoechstens1000`.
- **AC-7 (Unit): Abbildung je Art (R17).** Given eine Meditation mit gesetzter `programId` und Bewertung (Altlast im Tagebuch), eine Atemübung mit Bewertung, ein Workout mit Bewertung `too_hard` und Notiz mit Zeilenumbruch und 250 Zeichen, ein Workout mit Bewertung und Notiz nur aus Leerzeichen, ein Workout mit Notiz ohne Bewertung, Then hat die Meditation weder `programId` noch `feedback`, die Atemübung `programId` und kein `feedback`, das erste Workout `feedback` mit `rating` `too_hard` und einer Notiz ohne Umbruch mit genau 200 Skalaren, das zweite `feedback` nur mit `rating`, das dritte kein `feedback`; `durationSeconds` -5 wird 0, 90000 wird 86400, Werte dazwischen bleiben; `completed` stimmt mit dem Tagebuch überein. Tests: `testAbbildungJeArtOhneUnerlaubteFelder`, `testRueckmeldungNotizBereinigtUndLeerFaelltWeg`, `testDauerWirdGeklemmt`.
- **AC-8 (Unit): Referenzprüfung (R18).** Given (a) ein Workout mit `programId` nil (freies Workout), (b) ein Workout mit `own.<uuid>` eines gelöschten Programms, (c) ein Workout mit der Kennung eines Programms, das nach R10 ausgelassen wird (Name leer), (d) ein Workout mit der Kennung eines Programms auf Platz 201 (durch R12 abgeschnitten), (e) ein Workout mit der Kennung einer Atemübung, (f) eine Atemübung mit der Kennung eines Programms, (g) eine Atemübung mit der Kennung einer gelöschten Atemübung, (h) ein Workout und eine Atemübung mit Kennungen, die in der Ausgabe stehen, (i) eine Meditation, Then bleiben nur (h) und (i); jede ausgegebene `programId` eines Workouts steht als `id` in `programs`, jede einer Atemübung in `breaths` derselben Ausgabe. Test: `testEinheitenOhneBausteinWerdenAusgelassen`.
- **AC-9 (Unit): Serien (R20).** Given `current` 4 / `longest` 21, `current` 7 / `longest` 3, `current` 12000 / `longest` 12000, `current` -2 / `longest` -1, Then stehen 4/21, 7/7, 10000/10000 und 0/0 in der Ausgabe; in jedem Fall `current ≤ longest`, beide im Bereich 0 bis 10000. Test: `testSerienWerdenGeklemmtUndSindKonsistent`.
- **AC-10 (Unit): `StreakData` und längste Serie (R21).** Given gespeichertes JSON einer älteren `StreakData` ohne `longestStreakDays`, When dekodiert, Then ist das Feld 0 und alle anderen Felder unverändert; Given Kodieren und Dekodieren eines `StreakData` mit `longestStreakDays` 9, Then bleibt 9. Given `StreakManager.updateStreak` mit Minuten, die eine Serie von 3 ergeben, bei `longestStreakDays` 0, Then ist `longestStreakDays` 3; Given danach Minuten, die nur Serie 1 ergeben, Then bleibt `longestStreakDays` 3 und `currentStreakDays` ist 1; Given Serie 5 bei `longestStreakDays` 3, Then wird `longestStreakDays` 5. Tests in `LeanHealthTimerTests/StreakManagerTests.swift`: `testStreakDataAltesFormatOhneLaengsteSerieWirdNull`, `testLaengsteSerieZaehltMitUndSinktNie`.
- **AC-11 (Unit): `readCurrent` liest Tagebuch und Serien (R22).** Given eine isolierte Suite (`UserDefaults(suiteName: <UUID>)`) ohne die Schlüssel `sessionDiary`, `meditationStreak`, `workoutStreak`, Then ist `diary` leer, beide Serien 0/0 und `unreadable == false`. Given alle drei Schlüssel mit gültig kodierten Werten (Tagebuch über `SessionDiary(defaults:).record`, Serien als `JSONEncoder`-Ausgabe von `StreakData`), Then liefert `readCurrent` genau diese Einheiten und die Serienwerte (mit `longest = max(longest, current)` nach R20). Given Müllbytes unter `sessionDiary` und/oder den Serienschlüsseln und gültige Programme, Atemübungen und Claude-Bausteine, Then ist `diary` leer beziehungsweise die betroffene Serie 0/0, die übrigen Eingaben sind gelesen, und `unreadable == false` (blockiert nicht). Given dasselbe mit Müllbytes unter `workoutProgramSets`, Then bleibt `unreadable == true` wie in R14. Tests: `testReadCurrentTagebuchUndSerienFehlendLesbar`, `testReadCurrentUnlesbaresTagebuchBlockiertNicht`.
- **AC-12 (Unit): Keine Seiteneffekte (ergänzt AC-21 aus #57).** Given eine isolierte Suite mit Tagebuch und Serien in den Fällen fehlend, lesbar, unlesbar, When `readCurrent` und `build`, Then ist `dictionaryRepresentation()` vor und nach dem Aufruf identisch, und es gibt keine neue Benachrichtigung `SessionDiary.didChange` (Beobachter zählt 0). Test: `testLesenUndBauenSchreibenNichts` (erweitert).
- **AC-13 (Unit): Bestehendes bleibt gültig.** Given die Fixtures der bisherigen Tests, Then bleiben alle Regeln R1 bis R14 mit unveränderten Erwartungen grün; nur Aufrufe von `build` erhalten die zwei neuen Parameter mit leerem Tagebuch und Serien 0/0, und `testGoldendateiDecktFelderVonValidFullAb` vergleicht gegen `Contracts/transcript/v2/valid/full.json` (Feldnamen der Bausteine, zusätzlich die Feldnamen von `history.sessions` und `history.streaks`; ausgenommen Felder, die die App nie schreibt: `state` mit `withdrawn`). Tests: alle bestehenden Tests in `TranscriptBuilderTests` (die Versionserwartung steht jetzt auf 2), `testGoldendateiDecktFelderVonValidFullAb` (angepasst).
- **AC-14 (Validator): Goldendateien sind schemagültig nach Fassung 2.** Given `Contracts/transcript/app-generated/*.json`, When `npm test` in `Contracts/validator` läuft (Ajv2020 mit `{ allErrors: false, strict: true, strictRequired: false }`, Schema `transcript-v2.schema.json`), Then ist jede Datei gültig; Mindestzahl 3 Dateien und `empty`, `full`, `limits` sind darunter; der Prüfer lehnt veränderte Kopien von `full.json` ab: zusätzliche Schlüssel `calories` an oberster Ebene und `heartRate` an einer Einheit, `meditation` mit `programId`, `breath` mit `feedback`, `workout` ohne `programId`, `note` mit Zeilenumbruch, `version` 1 mit `history`, `generatedAt` mit `+01:00`; Kennungen je Liste eindeutig, jedes `generatedAt`/`deliveredAt`/`startedAt` ein echtes Kalenderdatum. Test: `Contracts/validator/test/app-generated.test.ts` (angepasst auf Schema v2).
- **AC-15 (Server): Der Dienst nimmt die Goldendateien an.** Given `Contracts/transcript/app-generated/{empty,full,limits}.json`, When `checkTranscript(doc)` aus `server/src/transcripts.ts` ausgeführt wird (`npm test` in `server`), Then ist das Ergebnis jeweils `undefined` (gültig), also bestehen auch Zeitfenster, `programId` in `programs`/`breaths` und `current ≤ longest`, die das Schema allein nicht prüft; eine veränderte Kopie von `full.json` mit einer Einheit außerhalb des Fensters, mit unbekannter `programId` und mit `current > longest` wird je mit einer Begründung abgelehnt (Beweis, dass der Test nicht immer grün ist). Test: neue Datei `server/test/app-generated.test.ts`.
- **AC-16 (jede Runde): Umfang, Build.** Given der Diff, Then enthält er genau: die drei App-Dateien dieser Spec, `LeanHealthTimerTests/TranscriptBuilderTests.swift`, `LeanHealthTimerTests/StreakManagerTests.swift`, die drei Goldendateien, `Contracts/validator/test/app-generated.test.ts`, `server/test/app-generated.test.ts`, diese Spec und die Workflow-Dokumente; keine weitere bestehende App-Datei, nicht den Dienst (`server/src`), nicht das Schema, nicht `SessionDiary.swift`; iOS, Watch und Widget bauen; Produktiv-Diff höchstens 250 Zeilen (Zielwert 120 bis 140), keine Funktion über 50 Zeilen; bestehende Unit-Suite, `npm test` im Validator und im Server bleiben grün; im Protokoll steht `Executed N tests` mit N ≥ 1 (Unit) beziehungsweise eine Zahl bestandener Tests ≥ 1 je neuer oder geänderter TypeScript-Testdatei. Nachweis je als Befehl mit Ausgabe im Validierungsbericht: Dateiliste, Zeilenzählung `git diff --numstat origin/main...HEAD -- "Meditationstimer iOS"`, Builds, Unit-Suite, beide `npm test`.
- **AC-17 (End-to-End): Der echte Dienst nimmt eine App-Abschrift an.** Given die App im Simulator `iPhone 17 Pro` (iOS 27.2), verbunden mit einem Konto am echten Dienst (Weg wie in #57 geschlossen), mit mindestens einer Meditation, einem Workout mit Programm samt Rückmeldung und einer Atemübung im Tagebuch, When ein Abgleich läuft, Then antwortet der Dienst auf die Abschrift mit 204, und die beim Dienst abgelegte Abschrift enthält `version` 2 und `history.sessions` mit den Einheiten. Beleg: Protokollzeile des Abgleichs im Simulator-Log mit dem Ergebnis, und das Lesen der abgelegten Abschrift über das Werkzeug `history`. Ist der Simulatorlauf gegen den echten Dienst nicht möglich, gilt AC-15 (Dienstprüfung der erzeugten Goldendateien) als Pflichtnachweis, und der Grund steht im Validierungsbericht. Kein Gerät von Henning.

## Tests

- Neu und geändert in `LeanHealthTimerTests/TranscriptBuilderTests.swift` (AC-1 bis AC-9, AC-11 bis AC-13) und `LeanHealthTimerTests/StreakManagerTests.swift` (AC-10); `Contracts/validator/test/app-generated.test.ts` (AC-14); neu `server/test/app-generated.test.ts` (AC-15). Namen stehen bei den Kriterien.
- Die Goldendateien ändern sich bewusst; die alten v1-Dateien werden durch die v2-Dateien gleichen Namens ersetzt, der Diff wird von Hand geprüft (Felder `version` und `history` neu, übrige Teile byte-gleich zu vorher, außer dort, wo die Fixtures bewusst erweitert wurden).

**Kein UI-Test in diesem Feature, und das ist Absicht:** Es wird nichts sichtbar. Kein Bildschirm, keine Kennung, kein Ablauf ändert sich; die Wirkung ist ausschließlich eine Datei aus Bytes, die vollständig durch Unit-Tests, die Schema-Prüfung und die Prüfung des Dienstes abgedeckt ist, und die Mehr-Serie `longestStreakDays` wird nirgends angezeigt. Die vorhandenen UI-Tests des Tagebuchs (#49) laufen unverändert in der Abschlussvalidierung mit.

Durchlauf-Nachweis („App benutzen“): AC-17 ist der Durchlauf; zusätzlich Start im Simulator, Tabs und Einstellungen öffnen, Erwartung: unverändert, kein Absturz (Regression), Screenshot der Einstellungen.

## Test Plan

- [ ] Unit (`TranscriptBuilderTests.swift`): AC-1 bis AC-9, AC-11 bis AC-13. GIVEN fester Bestand und festes `now` WHEN `build` bzw. `readCurrent` THEN Bytes gleich Goldendatei beziehungsweise Werte wie beschrieben
- [ ] Unit (`StreakManagerTests.swift`): AC-10. GIVEN altes JSON ohne Feld und mehrere `updateStreak`-Läufe WHEN dekodiert bzw. berechnet THEN `longestStreakDays` 0 bzw. laufender Bestwert, sinkt nie
- [ ] Validator (`app-generated.test.ts`): AC-14. GIVEN die Goldendateien WHEN `npm test` in `Contracts/validator` THEN schemagültig nach v2, Mindestzahl erfüllt, veränderte Kopien abgelehnt
- [ ] Server (`server/test/app-generated.test.ts`): AC-15. GIVEN die Goldendateien WHEN `checkTranscript` THEN gültig; veränderte Kopien abgelehnt
- [ ] RED-Beleg: Unit-Tests scheitern zuerst am Übersetzungsfehler (neue Parameter von `build`, `diary`, `streaks`, `longestStreakDays`) bzw. an der Versionserwartung; Validator- und Servertest scheitern, solange die Goldendateien noch Fassung 1 sind; danach implementiert der Developer und erzeugt die Goldendateien
- [ ] Bestand: vollständige Unit-Suite grün (Nachweis nur mit `Executed N tests`, N ≥ 1); `npm test` im Validator und im Server grün
- [ ] Build grün für iOS, Watch und Widget
- [ ] Diff-Prüfung und Zeilenzählung (AC-16)
- [ ] End-to-End im Simulator gegen den Dienst (AC-17)
- [ ] Kein UI-Test (begründet oben)

## Risiken

- **Größe der Abschrift.** Der Dienst nimmt höchstens 256 KiB. 1000 Einheiten, formatiert ausgegeben, können allein rund 170 KiB belegen, bei vielen langen Rückmeldungs-Notizen mehr; zusammen mit 200 Programmen und 500 Übungen ist die Grenze im Extremfall erreichbar, im Alltag (wenige Einheiten am Tag) nicht. Diese Spec ändert daran nichts (Out of Scope, wie in #57); die Entscheidung, ob bei Überschreitung die ältesten Einheiten gekürzt werden oder gar nicht gesendet wird, braucht ein eigenes Ticket, falls der Alltag sie erreicht. AC-3 belegt, dass die größte erzeugte Datei (1000 Einheiten) unter der Grenze liegt; liegt sie darüber, wird die Fixture verkleinert (weniger Programme), nicht die Regel R19 geändert.
- **Serie ist der zuletzt berechnete Stand.** Die Serien stammen aus dem, was `StreakManager` zuletzt gespeichert hat (Konzept 12: Health-Minuten); wurde die App länger nicht geöffnet, ist `current` so alt wie der letzte Abgleich der Serien. Kein Fehler dieses Features, aber Claude sieht diesen Stand.
- **„Längste Serie“ ist am Anfang klein.** Sie startet bei der aktuellen Serie (B1) und wächst erst ab jetzt; ein früherer, längerer Rekord ist nicht bekannt. Claude sieht „longest“ also als „längste seit Einführung“.
- **Verlorene Einheiten durch Aussortieren.** Einheiten gelöschter Programme und freie Workouts fehlen für Claude; das ist die gewählte Abwägung gegen die Ablehnung der ganzen Abschrift (R18, A1). Die Zahl ausgelassener Einheiten wird nicht gemeldet.
- **Unlesbares Tagebuch.** Ein beschädigtes Tagebuch (ein einziger kaputter Eintrag macht den ganzen Wert unlesbar, `SessionDiary.entries()` liefert dann `[]`) führt zu einem leeren Verlauf in der Abschrift, bis das nächste Training das Tagebuch neu schreibt.
- **Gerundete Zeitstempel.** Die Fenstergrenzen rechnen auf abgerundeten Sekunden (R16); ein Eintrag Bruchteile einer Sekunde vor der 90-Tage-Grenze entfällt. Gewollt, weil der Dienst nur die ausgegebenen Werte sieht.
- **Watch und Widget.** Kompilieren `Meditationstimer iOS` nicht; der Build-Wächter bleibt in der Abschlussprüfung.

## Definition of Done

- [ ] ACs AC-1 bis AC-17 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite grün; `npm test` im Validator und im Server grün (inklusive der neuen und angepassten Dateien)
- [ ] Build grün für iOS (Simulator `iPhone 17 Pro`, iOS 27.2), Watch und Widget
- [ ] Zeilenzählung: Produktiv-Diff ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen, keine weitere bestehende App-Datei geändert
- [ ] Goldendateien von Hand im Diff geprüft, nicht vom Test erzeugt
- [ ] Durchlauf im Simulator (AC-17) mit Beleg
- [ ] Adversary-Prüfung: Verdict VERIFIED
- [ ] Elternspec `openspec/specs/features/claude-verbindung-app.md` und Issue #59: Stand Fassung 2 vermerkt
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten

## Changelog

- 2026-11-29: Angelegt als Spec für #59 (B3b): Abschrift Fassung 2 mit `history` (Einheiten der letzten 90 Tage, Rückmeldung, Serien). Entscheidungen aus der Analyse übernommen (PO 2026-11-29: A1 freie Workouts weglassen, B1 längste Serie ab jetzt mitzählen). Regeln R15 bis R23; R1 (`version` 2, neues Feld `history`) und R14 (Tagebuch und Serien blockieren nicht) ergänzt.
