# Adversary Dialog — feat-229-runde3b-sprache
Spec: DOCS/specs/fast/feat-229-runde3b-sprache.md
Datum: 2026-12-10 16:20

## Checkliste
- [x] **AC-1:** Given die drei Testdateien, When `Tests/release/test-234-sprache.sh` läuft, Then prüft es sie als normale Dateien, findet weder erzwungene Sprache noch Textsuche, und keine Ausnahme nennt mehr „Runde 3b“; Beleg: Skript rot vor, grün nach der Umstellung.
- [x] **AC-2:** Given ein Simulator auf Deutsch, When alle Tests der drei Klassen ohne Wiederholung laufen, Then sind alle grün mit `Executed N tests`, N gleich der Zahl der Testmethoden.
- [x] **AC-3:** Given ein Simulator auf Englisch, When alle Tests der drei Klassen ohne Wiederholung laufen, Then sind alle grün mit derselben Zahl, und die App zeigt dabei nachweislich englische Texte.
- [x] **AC-4:** Given die Umstellung, When man jede Prüfung vorher und nachher vergleicht, Then ist keine Zusicherung entfallen oder schwächer: Wortlaut der Rückfrage (Titel mit Namen, Text, roter Knopf), Abschnittszeile, Zeilentext, Überschrift, fehlendes „Löschen“ bei Mitgeliefertem, fehlendes „Speichern“ bei Stille, Mindest- und Höchstzeiten.
- [x] **AC-5:** Given die Negativprüfungen „kein Löschen bei Mitgeliefertem“ und „kein Bearbeiten bei Stille“, When in einer Wegwerf-Kopie der Knopf dort doch erscheint, Then werden die Tests rot; am echten Stand sind sie grün.
- [x] **AC-6:** Given die geänderten gemeinsamen Helfer, When die Klassen laufen, die sie nutzen (`MeditationSatzUITests`, `MeditationSperrbildschirmUITests`, `KetteMeditation…UITests`, Lösch-Schritte in `AtemKreisUITests`, `AtemSectionsUITests`, `ClaudeSpeichernUITests`), Then bleiben sie grün.
- [x] **AC-7:** Given die App, When Nutzer sie auf Deutsch oder Englisch bedienen, Then sehen und hören sie dasselbe wie vorher: kein Text, keine Beschriftung, kein Aussehen geändert, nur Kennungen ergänzt.

## Dialog

Nicht ausgeführt (Vorgabe: kein xcodebuild, kein Simulator, anderer Lauf aktiv): die UI-Läufe liegen nur als Protokoll vor und wurden gelesen, nicht wiederholt. Ausgeführt: `bash Tests/release/test-234-sprache.sh` (ALLE PRÜFUNGEN BESTANDEN). Unit-Suite aus `test-run-output.txt`: Executed 1212 tests, 1 test skipped, 0 failures.

### Runde 1
**Adversary:** Zusicherung für Zusicherung alt (`git show origin/main:...`) gegen neu verglichen.

- AC-4 Rückfrage: alt `deleteQuestionTitle(name)` + `.exists` Text + `questionButton("Löschen") != nil` (fand auch den Ausgangsknopf). Neu `assertQuestion`: Titel und Text exakt aus dem Katalog der laufenden Sprache, roter Knopf über Kennung (`atem.editor.deleteConfirm`, `workout.setEditor.deleteConfirm`, `reminder.deleteConfirm`) plus Beschriftung gleich Katalog "Delete". Stärker. Die optionale Bestätigung `questionButton(...)?.tap()` (stilles Überspringen) ist durch `button(id).tap()` ersetzt, das ohne Treffer scheitert.
- AC-4 Negativprüfungen: `assertNoDelete` prüft Kennung UND Beschriftung "Delete"/"Löschen" der laufenden Sprache (alt nur deutsches Label). Stille: `saveButton.exists || buttons[Save].exists` (alt nur deutsches Label), Menüpunkt "Bearbeiten" gegen Label des Katalogs. Leer grün? Die Kennungen sind in der App vergeben (AtemView 1192, 1277; WorkoutProgramsView 1848), die Label-Prüfung bleibt daneben als zweites Netz. Die Gegenprobe (`gegenprobe/ac5-rot.txt`) wurde an den neuen Zeilen 400, 413 und 355 rot.
- Kennung nirgends vergeben: `endButton`/`start` haben jetzt Vorbedingungen (`XCTAssertTrue(endButton.exists)` in `assertSessionEnds` und `testKurzeStille...`, `XCTUnwrap` des Start-Knopfs, `XCTAssertEqual(label, Katalog)`). Ein Tippfehler in der Kennung macht die Tests rot, nicht grün. `waitUntilGone(endButton)` ist durch die Vorbedingung davor abgesichert.
- Reihenfolge/Wartezeit: negative Prüfungen laufen wie vorher nach einem positiven Warten (`delete.waitForExistence`, Vorbedingung "Editor offen"); keine zusätzliche Verkürzung. Fristen der Abschnitte (Abschnittszeit + 20 s) unverändert; Mindest-/Höchstzeiten im Diff nicht angefasst.
- Zeilentext: alt `label CONTAINS` irgendwo, neu `staticTexts.matching(identifier:)` plus `XCTAssertEqual` auf den ganzen Text (bei einem Abschnitt genau "15:00 min"). Stärker. Überschrift: Kennung `atem.list.heading`, Label gleich Paar de/en, alte Überschriften in beiden Sprachen müssen fehlen (alt nur "Atemübungen").
- Sprache der App: `UITestCatalog.language` liest die Sprache des Testläufers (gleicher Simulator). Eine falsche Sprache würde nicht still hingenommen: die Abschnittszeile ("Section 1 of 2 · …" gegen "Abschnitt 1 von 2 · …"), die Rückfrage ("Delete “…”?") und der Zeilentext sind sprachabhängig und werden exakt gegen den Katalog verglichen. Sprachgleiche Texte ("Start") belegen nichts, tragen aber die Sprache nicht allein. Fehlt der Katalog oder eine Übersetzung, scheitert `filled` per XCTFail.
- `DeleteConfirmHelper` trifft auch fremde Texte: `Delete …?` passt auf den Katalogschlüssel "Delete Tracker?" (alt auf Deutsch trifft `löschen?` ebenso jeden fremden Löschtitel). In den drei Klassen und den Helfer-Nutzern erscheint er nicht; gleiche Breite wie vorher in Deutsch.
- Kollisionen: `atem.row.<Name>.start` neben `.symbol/.info/.infoText`; ein Test nutzt `BEGINSWITH 'atem.row.' AND ENDSWITH '.info'` (ClaudeSpeichern 189), `ClaudeKennzeichen` 302 filtert zusätzlich nach Label "angepasst". Beide nicht betroffen. `atem.editor.cancel` steht in zwei Fenstern, die nie gleichzeitig offen sind. Gleichnamige Zeilen ("Box Breathing" doppelt) teilen die Kennung `.start` und `.info` schon vorher; die Helfer wählen nach Lage/Sichtbarkeit.
- AC-1: Skript nur um drei Dateien erweitert, drei Ausnahmen entfernt, Regeln (a) bis (c) unverändert; rot-Beleg zeigt 6 + 16 + 16 echte Treffer. Beachten: Regel (c) sieht nur Literale in `[...]`. In `MeditationLieferungUITests` stehen sprachabhängige Texte in Variablen (`expectedHeading` als Paar de/en, `for old in ["Atemübungen","Breathing Exercises"] { app.staticTexts[old] }`), die das Skript nicht erkennt.
- AC-7 App-Diff: 4 Dateien, nur `.accessibilityIdentifier(...)` (SmartRemindersView 2, AtemView 9 Zeilen, MeditationTab 1, WorkoutProgramsView 1); der Rest von `git diff` in diesen Dateien ist die Kennung selbst, kein Text. Die Zeile in `WorkoutProgramsView` zum "upNext" stammt aus dem eingearbeiteten Hauptstand (#260), nicht aus dieser Runde.
- Bestehende Tests, die Knöpfe per Label-Index finden (`buttons["Beenden"]`, `["Speichern"]`, `["Löschen"]`): AtemKreis/AtemSections/ClaudeSpeichern liefen grün mit den neuen Kennungen; also findet der Index weiter über das Label.

**Implementierer:** (nicht anwesend; Prüfung nur an Diff und Protokollen)

### Runde 2
**Adversary:** Befunde vertieft, weitere Wege gesucht.

- Stand der Belege: `schluss-en.txt` nennt Stand a93bc87 (nach dem Einarbeiten des Hauptstands, Commit e565cc6, 15:56) nur für 3 englische Tests. Die deutsche Lauf der drei Klassen und die Nachbarklassen (Ende 15:46) liegen davor. Der Einarbeiten-Commit ändert `WorkoutProgramsView` (Zeile "Up next", #260), eine deutsche Katalogzeile ("Als Nächstes") und Kette-Skripte, keine der 4 Kennungsstellen und keinen von den drei Klassen genutzten Text. Risiko gering, aber AC-2 und AC-6 sind am letzten Stand nicht im Ganzen belegt.
- AC-6: die genannte Liste ist gelaufen (AtemKreis, AtemSections, ClaudeSpeichern, Kette* fünf Klassen, Satz, Sperrbildschirm). Zusätzlich lief `BackgroundMeditationUITests` mit 3 Fehlern; am Hauptstand ohne die Änderung identisch rot (`gegenprobe/background-hauptstand.txt`), also nicht neu. Nicht gelaufen, obwohl sie die geänderten Helfer nutzen: ClaudeFelder, ClaudeKennzeichen, ClaudeUebungsauswahl (`tapDeleteConfirmingIfAsked`) sowie Challenge*/Karte*/Reminder* (`dismissQuestionBubble`, `questionButton`). Die Spec nennt sie nicht; die Änderung am Helfer ist dort klein (Überspringen statt erneutes Tippen auf den Ausgangsknopf, zusätzliche Sprache).
- Verhaltensänderung `tapDeleteConfirmingIfAsked`: fand `questionButton` nur den Ausgangsknopf, tippte alt diesen erneut, neu nicht. Das ist strenger, kann aber nur Tests betreffen, die die Rückfrage verpassen; sie melden das über den Rückgabewert.
- AC-3: Englischlauf liegt vor (20 Tests, 0 Fehler, ohne Wiederholung); Beweis "englische Texte" über die exakten Vergleiche (Abschnittszeile, Rückfragetitel). Die Gegenprobe AC-5 nennt die Sprache nicht; für AC-5 nicht gefordert.
- `UITestCatalog`: `%d` mit `Int` als `CVarArg` ist auf 64 Bit mit kleinen Werten korrekt (Läufe grün); `%lld` und `%@` korrekt. Pfad über `#filePath`: bricht nur, wenn die Tests von einem anderen Ort gebaut werden; dann scheitern alle Prüfungen laut (XCTFail), nicht still.
- Keine Weiche, die Zusicherungen wegfallen lässt: alle entfernten `XCTAssert*`-Zeilen haben ein Gegenstück gleicher oder größerer Stärke (siehe Runde 1).

**Implementierer:** (nicht anwesend)

## Befunde

- id: F001
  severity: LOW
  category: edge_case
  description: Das Skript `test-234-sprache.sh` erkennt nur Literale in `[...]`. `MeditationLieferungUITests.testUeberschriftMeditationenUndZeilentext` sucht die alten Überschriften über die Variable `old` ("Atemübungen", "Breathing Exercises") und vergleicht die Überschrift mit einem festen Paar de/en (`UITestCatalog.language == "de" ? ...`). Das ist Textvergleich in einer Datei, die laut AC-1 keine Textsuche haben soll; das Skript lässt es durch.
  evidence: LeanHealthTimerUITests/MeditationLieferungUITests.swift (Test "Ueberschrift", `expectedHeading`, `for old in [...]`); Tests/release/test-234-sprache.sh Regel (c) nur Literale
  remediation: Entweder als bewusste Ausnahme im Kommentar der Spec/des Skripts nennen (die Umbenennung selbst wird geprüft) oder Skript um Variablenlisten ergänzen. Kein Fehlverhalten der App.

- id: F002
  severity: LOW
  category: regression
  description: Die Belege für AC-2 (Deutsch) und AC-6 stammen von vor dem Einarbeiten des Hauptstands (Commit e565cc6); danach lief nur ein kurzer Englischlauf mit 3 Tests. Nicht gelaufen, obwohl sie die geänderten Helfer nutzen: ClaudeFelder, ClaudeKennzeichen, ClaudeUebungsauswahl, Challenge*, Karte*, Reminder*.
  evidence: DOCS/artifacts/feat-229-runde3b-sprache/gruen/schluss-en.txt (3 Tests), gruen/nachbarklassen.txt (Ende 15:46); DeleteConfirmHelper.swift tapDeleteConfirmingIfAsked/dismissQuestionBubble
  remediation: Vor Auslieferung einmal die genannten Klassen und die drei Klassen auf Deutsch am Endstand laufen lassen, oder im Kommentar zu #229 offen sagen, dass Deutsch am Endstand nicht neu gelaufen ist.

- id: F003
  severity: LOW
  category: edge_case
  description: `deleteQuestionTitles` erkennt jetzt auch `Delete …?` (z. B. "Delete Tracker?"); Fremdtexte werden wie vorher im Deutschen miterfasst. In den betroffenen Tests erscheint keiner.
  evidence: LeanHealthTimerUITests/DeleteConfirmHelper.swift (Prädikat in `deleteQuestionTitles`)
  remediation: Keine nötig; bei Bedarf auf den Katalogschlüssel `„%@“ löschen?` enger fassen.

Keine CRITICAL-, HIGH- oder MEDIUM-Befunde.

## Bestätigungen (je AC)

- AC-1 CONFIRMED: Skript heute grün (selbst ausgeführt), rot-Beleg `rot/sprache-rot.txt` mit 38 echten Treffern in den drei Dateien; Ausnahmeliste ohne "Runde 3b". Vorbehalt F001.
- AC-2 CONFIRMED (Protokoll): `gruen/de-drei-klassen.txt` 20 Tests (6 + 9 + 5 gleich Zahl der `func test`), 0 Fehler; Vorbehalt F002.
- AC-3 CONFIRMED (Protokoll): `gruen/en-drei-klassen.txt` 20 Tests, 0 Fehler; englischer Wortlaut über exakte Katalogvergleiche; `schluss-en.txt` am Endstand 3 Tests grün.
- AC-4 CONFIRMED: Vergleich Zeile für Zeile, keine Zusicherung entfallen, mehrere stärker (siehe Runde 1).
- AC-5 CONFIRMED (Protokoll): `gegenprobe/ac5-rot.txt` drei Tests rot an den neuen Zeilen, echter Stand grün.
- AC-6 CONFIRMED mit Vorbehalt: genannte Klassen grün; BackgroundMeditation unverändert rot wie am Hauptstand; ungenannte Helfer-Nutzer nicht gelaufen (F002).
- AC-7 CONFIRMED: App-Diff enthält nur Kennungen (Code reference unten).

## Code references (je eigene Zeile)

Code reference: Meditationstimer iOS/SmartRemindersView.swift:147
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:399
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:134
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1852

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Der Auftrag betrifft nur Kennungen an Knöpfen und Tests; die App schreibt kein neues Feld.

## Verdict

**VERIFIED**

UI-Läufe nur als Protokoll gelesen (Vorgabe), 3 LOW-Befunde (F001 bis F003), keine blockierenden.

## Geprüfte Dateien

- sha256:e799f17a77018c761388f3e540c9f5af6512ca4f433656ce940f29958f7d7596  Meditationstimer iOS/SmartRemindersView.swift
- sha256:2890b840df2715db693a0e6de6e8147c87705fdc6a88fb6e8e3f81ad1cee1e59  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:c919b425be8c68cdc60fcb79e10528df254d45ebe8b9f10afdfe7c043a0f83e3  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:843d81c97e41551eb3730996b94d9cdda33bea1b660199725c82fd612b1a4944  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Prüfbasis

- base: 3de4b7ef98b126cfc5210cb692545e324dc06c05
- blob:9b4ddbba06d339d84a30a536210f8e17dbe9ded5  Meditationstimer iOS/SmartRemindersView.swift
- blob:144ce216aed45a37505129883cba97bc27f0291c  Meditationstimer iOS/Tabs/AtemView.swift
- blob:de876bb78824d647680cc664f92ec340adf4701f  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:5075e507f72a52fbc0be5d8ef9eb83d0264a8fb6  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:40881ccc243514117cf5478995ba908dc2c526040a0ad9e0382efd755dd0779c  Meditationstimer iOS/SmartRemindersView.swift
- fp:845f215ac3a3294f13579bc5d56048f91e45835976e0cb6d38bc30fcf8fe88df  Meditationstimer iOS/Tabs/AtemView.swift
- fp:9d3e6bcdd8574cd02b85ef46a63716df8e1bad6b49a49c337107cc60626e6246  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:7ad5b1ce3deacaed1f01693c3aefa08a1ae3473406f08d7e85358cd480422659  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
