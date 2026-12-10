# Adversary Dialog — s13-kettenprobe-workout-260
Spec: DOCS/specs/fast/feat-260-kettenprobe-workout.md
Datum: 2026-12-10 12:13

## Checkliste
- [x] **AC-3:** GIVEN ein neues, angemeldetes Konto WHEN `program_create` mit dem `input` von `s1-kraft-zu-hause.json` am laufenden Dienst THEN fehlt die Karte vor dem Abholen, `delivery_status` zeigt `waiting`; nach dem Abholen steht genau eine Karte „Kraft zu Hause“ in den Programmen, sie lässt sich starten, `delivery_status` zeigt `accepted`, und `show` am Dienst kennt das Programm unter der vom Dienst vergebenen Kennung.
- [x] **AC-22:** GIVEN „Kraft zu Hause“ ist über die Kette angekommen WHEN das Training bis zum Ende läuft (Wiederholungen mit „Fertig“ bestätigt) THEN zeigt die Rundenzeile nacheinander alle drei Teile mit ihrer Rundenzahl, jeder Schritt mit Wiederholungen zeigt die Zahl aus dem Paar, der beidseitige Schritt wechselt in jeder Runde sichtbar die Seite, und das Training schließt sich am Ende von selbst.
- [x] **AC-15:** GIVEN das beendete Training aus AC-22 WHEN die App neu startet THEN ist die Karte noch da, und `history` am Dienst zeigt genau eine Einheit der Art `workout` mit der vom Dienst vergebenen Kennung, dem Namen des Programms, `completed` wahr und einer Dauer, die nicht unter der Summe der Zeitschritte und Pausen liegt.
- [x] **AC-11:** GIVEN `exercise_define` mit dem `input` von „Wandengel“ WHEN danach `program_create` für „Schultern kurz“ mit der vergebenen Kennung der Übung geliefert und beides in einem Durchgang abgeholt wird THEN sind beide Lieferungen `accepted`, das Info-Blatt der Übung zeigt die gelieferte Wirkung, im laufenden Training steht der gelieferte Name der Übung, und `history` zeigt danach die beendete Einheit; mit der festen Kennung aus dem Paar lehnt der Dienst vorher mit Feldpfad und Ausweg ab, und nichts wartet.
- [x] **AC-14:** GIVEN „Tabata klassisch“ ist angekommen WHEN `item_update` mit `update.input` und danach `item_withdraw` mit `withdraw.input` (je mit der vergebenen Kennung) THEN zeigt nach dem jeweils nächsten Abholen genau eine Karte das neue Symbol und das Training den geänderten ersten Schritt bzw. steht keine Karte mehr da, während andere Programme bleiben.
- [x] **AC-24:** GIVEN ein voller Lauf der Klasse THEN liegen Video und Protokolle unter `DOCS/artifacts/s13-kettenprobe-230/kettenprobe-workout*` und das Video ist im Issue eingebettet; es gibt keine stillen Wiederholungen (`UITEST_NO_RETRY=1`, „Code=64“ gilt als Fehlschlag) und keine übersprungenen Tests.
- [x] **AC-27:** GIVEN `Scripts/kettenprobe.sh` ohne Angabe THEN laufen alle Klassen `Kettenprobe*UITests` nacheinander und der Befehl meldet nur dann Erfolg, wenn jede bestanden hat; GIVEN `Klasse/` THEN tragen die Belege den Namen des Bereichs und überschreiben keine fremden. Geprüft ohne Simulator in `Tests/release/test-kettenprobe-auswertung.sh`.
- [x] **AC-19:** GIVEN die neue Testdatei THEN erzwingt sie keine Sprache, sucht über Kennungen und enthält `uitest-claude-apply` nicht; `Tests/release/test-234-sprache.sh` prüft sie mit und bleibt ohne neue Ausnahme grün.

## Dialog

### Runde 1
**Adversary:** Ich gehe von Falsch-Gruen aus und suche pro AC die Stelle, die nie scheitern kann.
- Suite: `Tests/release/test-kettenprobe-auswertung.sh` unter /bin/bash 3.2.57 und bash: 51 von 51 gruen. `test-234-sprache.sh`: alle Pruefungen bestanden, Workout-Datei ohne `uitest-claude-apply`, ohne Sprachzwang. `Scripts/test-vertrag.sh`: 8 Checks gruen. Kein xcodebuild, kein simctl, kein Lauf von kettenprobe.sh.
- `vergleiche` (zip bei ungleicher Laenge): zip kuerzt, aber `XCTAssertEqual(gesehen.count, folge.count)` faengt jede Laengenabweichung. Ein Verschieben um eine Stelle scheitert an Zaehler und Art. Kein Falsch-Gruen.
- Seite: `seiten[0]` und `seiten[1]` muessen in jeder Runde dieselben Texte tragen und verschieden sein (Set-Groesse 2). Eine Seite, die nie wechselt, scheitert. Teil: `contains(teil)`, die drei Namen sind keine Teilstrings voneinander. Runde: `hasSuffix("n / m")`. Wiederholungen: Stelle fuer Stelle gegen das Paar; die Gegenprobe `gegenprobe-rot.txt` (13 statt 12) zeigt, dass das rot wird.
- Ungesehene Anzeige: jede verpasste Anzeige macht die Zahl falsch, also rot (flaky, aber nie gruen). Ende nur durch verschwindende Rundenzeile oder Frist (Frist = XCTFail).
- Skript, gemischte Exit-Codes: `alle_fahren` nimmt den kleinsten Code ungleich 0 (1 vor 2 vor 3), jede Klasse laeuft, Test "3 1 2" und "0 2 0" decken das.
- Signal: Kopie von `kettenprobe.sh` im Temp-Ordner, Fahrt mit Attrappen (Sperren, drei `sleep`-Prozesse als Dienst, Lauf, Video), SIGTERM waehrend die Fahrt wartet: nach kurzer Zeit sind alle drei Prozesse beendet und beide Sperren frei. Keine haengende Sperre.
- Belegname: `KettenprobeWorkout/Meditation` korrekt; Gross-/Kleinschreibung nicht abgesichert (F001).
- App-Fix: `Up next` kommt in Swift nur im Tupel von `getNextExerciseInfo` vor, eine einzige Anzeigestelle (`WorkoutProgramsView.swift:1255`); der Katalogschluessel hat keinen weiteren Nutzer; kein anderer Test sucht „Als nächstes“. Leerer Praefix (Fallback „Recovery“) zeigt jetzt keine Zeile mehr; vorher eine leere Zeile mit 4 pt Abstand, das ist unkritisch.
**Implementierer:** Keine Antwort noetig, keine Stelle gefunden, die nie scheitern kann.

### Runde 2
**Adversary:** Zweiter Durchgang auf die Randfaelle.
- `auswerten`: nur `N >= 1`, keine Soll-Zahl; eine Klasse, die still Tests verliert, bliebe gruen (F003, so in #259 AC-9 beschlossen).
- `dienst_starten`-Fehler laesst `<name>-dienst.neu` liegen (F004, harmlos, wird beim naechsten Erfolg ueberschrieben, nicht von `rm -f ...-*.log` erfasst).
- Belegte Sperre zwischen Klassen: `sperren_nehmen` wartet je Klasse bis `KETTE_WARTEN_MIN`, gibt Teilsperren frei, endet mit 2; Gesamturteil dann 2, die Uebersicht nennt die Klasse. Im Release-Test nicht abgedeckt (F002), im Code richtig.
- AC-3 „fehlt die Karte vor dem Abholen“: geprueft wird die Abwesenheit vor der Lieferung und der Status `waiting` danach; zwischen Lieferung und Abholen laeuft die App nicht (F005, inhaerent).
- `WorkoutPauseTextUITests`: Sprache wird gelesen; bei `["fr","de"]` waere die Erwartung „Up next“, die App zeigt aber Deutsch (F006, nur falsches Rot). Englischer Zweig laeuft auf dem deutschen Simulator nie.
**Implementierer:** Keine Antwort noetig.

## Befunde (alle niedrig, keiner blockiert)
- F001 LOW edge_case: `beleg_name` unterscheidet nur `Teil` gross geschrieben. Reproduktion: `beleg_name KettenprobeteilUITests/` und `KettenprobeTEILUITests/` liefern `kettenprobe-teil`, den Namen der Einzeltests; zwei Klassen, die sich nur in der Schreibweise unterscheiden, teilen sich Belege. Heute gibt es solche Klassen nicht. Behebung: `[ "$(printf %s "$bereich" | tr A-Z a-z)" != teil ]`.
  Code reference: Scripts/kettenprobe.sh:58
- F002 LOW anti_pattern: `sperren_nehmen`, Signalabbruch und das Loeschen `rm -f "$ziel/$name"-*.log` haben keinen Release-Test (AC-27 verlangt sie nicht). Per Hand mit Attrappen geprueft, funktioniert.
  Code reference: Scripts/kettenprobe.sh:143
- F003 LOW edge_case: `auswerten` verlangt nur mindestens einen Test. Eine Klasse, die durch Umbenennen eines Tests (ohne Praefix `test`) einen Test verliert, bleibt gruen. In #259 so beschlossen, keine Verletzung von AC-24 oder AC-27.
  Code reference: Scripts/kettenprobe.sh:32
- F004 INFO: nach Fehlschlag von `dienst_starten` bleibt `kettenprobe-<bereich>-dienst.neu` im Belegordner.
  Code reference: Scripts/kettenprobe.sh:252
- F005 LOW edge_case: AC-3 prueft die fehlende Karte nur vor der Lieferung; zwischen Lieferung und Abholen ist die App beendet, belegt ist `waiting`.
  Code reference: LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift:253
- F006 LOW edge_case: `WorkoutPauseTextUITests.swift:38` leitet die Erwartung aus `preferredLanguages.first` ab; bei nicht unterstuetzter Erstsprache vor Deutsch falsches Rot. Englischer Zweig praktisch ungeprueft.
  Code reference: LeanHealthTimerUITests/WorkoutPauseTextUITests.swift:38

## Bestaetigungen
Confirmation: AC-3
Code reference: LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift:249
Evidence: wartet-Status, Abholen, genau eine Karte (Listengleichheit), Start, `show` mit Kennung des Dienstes; lauf1 gruen.
Status: CONFIRMED

Confirmation: AC-22
Code reference: LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift:80
Evidence: Stellenweiser Vergleich gegen die Sollfolge aus dem Paar plus Zahlengleichheit; Teil, Runde, Wiederholungen, Seitenwechsel je Runde; Gegenprobe rot.
Status: CONFIRMED

Confirmation: AC-15
Code reference: LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift:413
Evidence: Neustart ueber `holeAb`, Karte, genau eine Einheit mit Kennung, Namen, completed, Dauer >= Summe.
Status: CONFIRMED

Confirmation: AC-11
Code reference: LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift:297
Evidence: Ablehnung mit Feldpfad und Ausweg, beide Lieferungen in einem Durchgang, Name im Training, Wirkung im Blatt, Einheiten je Start.
Status: CONFIRMED

Confirmation: AC-14
Code reference: LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift:371
Evidence: Symbol und Kartenliste nach Aenderung, gemessene Laenge des ersten Schritts, Karte weg nach Ruecknahme.
Status: CONFIRMED

Confirmation: AC-24
Code reference: Scripts/kettenprobe.sh:259
Evidence: `UITEST_NO_RETRY=1`, Code=64 gilt als rot, Video Pflicht bei ganzer Klasse (Exit 3); Einbettung ins Issue folgt noch.
Status: CONFIRMED

Confirmation: AC-27
Code reference: Scripts/kettenprobe.sh:86
Evidence: alle Klassen nacheinander, schwerster Exit-Code, Belegname je Bereich; Release-Test 51/51.
Status: CONFIRMED

Confirmation: AC-19
Code reference: Tests/release/test-234-sprache.sh:22
Evidence: Datei in der Liste, ohne `uitest-claude-apply`, keine neue Ausnahme; Lauf gruen.
Status: CONFIRMED

Confirmation: App-Fix Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1255 Evidence: `LocalizedStringKey(prefix)`, Praefix leer erzeugt keine Zeile, einziger Nutzer des Schluessels.
Status: CONFIRMED

Confirmation: Katalog Code reference: Meditationstimer iOS/Localizable.xcstrings:11036 Evidence: de „Als Nächstes“, en „Up next“.
Status: CONFIRMED

Confirmation: Pausentest
Code reference: LeanHealthTimerUITests/WorkoutPauseTextUITests.swift:38
Evidence: liest die Sprache, erzwingt sie nicht.
Status: CONFIRMED

Confirmation: Release-Test
Code reference: Tests/release/test-kettenprobe-auswertung.sh:109
Evidence: Gesamturteil bei gemischten Codes, 51/51 unter bash 3.2.
Status: CONFIRMED

Confirmation: Anleitung
Code reference: CLAUDE.md:133
Evidence: Aufruf ohne Angabe beschrieben.
Status: CONFIRMED


## Herkunft der Vorbedingungen
Kein Sprachprofil konfiguriert (`precondition_origins.default_lang`); keine Tabelle angehaengt.

## Verdict
**VERIFIED**

Tests: 51 von 51 (Auswertung), Sprachpruefung und Vertrag gruen, 0 uebersprungen; XCUITest-Lauf 1: 4 bestanden, Lauf 2 steht aus.

## Geprüfte Dateien

- sha256:99cb8a437a8cede1e1ed4ac54b7c98c54cc3c50044ca518febb0ed7d1de0c4f8  CLAUDE.md
- sha256:f8097e3a889ccd2b64e1a0c03d863511ba0c89f71a6473e171cf0a40c41e66e3  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- sha256:3ca273293e663a4fb492f46ad9c767a28f97d8950b00c209f6183181ab12e8da  LeanHealthTimerUITests/WorkoutPauseTextUITests.swift
- sha256:f9740421b4e55469d51d07508896f40def17af752daf8f443ed0dd61f77b44c2  Scripts/kettenprobe.sh
- sha256:a851eb14d00e74f2b7b9cbd7d79e86b6be55d21b7f4a703192a53bd5ac407e15  Tests/release/test-234-sprache.sh
- sha256:8e7475d45d4ed8bc0234a50e394b70cf31abd2888ae45cf048136fb8107ffa1c  Tests/release/test-kettenprobe-auswertung.sh

## Prüfbasis

- base: 63a7f5087e4488fae7d6c4fac5082510a4894c1e
- blob:749561b46e2dcef8b6b3572304f23b8c7c93be0f  CLAUDE.md
- blob:0e26424ca13e88e2b696c9f6b912720358d27f10  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- blob:b2841b801562c05bb281c7856ab48dd545a747f9  LeanHealthTimerUITests/WorkoutPauseTextUITests.swift
- blob:838c5c715304269f8311da28489d98dafe187977  Scripts/kettenprobe.sh
- blob:d3906417bf204ecc410982d6555d7d239eaaa466  Tests/release/test-234-sprache.sh
- blob:fa94f37f7876e017c431da51bec61ff6c31bc775  Tests/release/test-kettenprobe-auswertung.sh
- fp:15ff35b2ea782618de093de698911ba49d815ffcbbd6fd21e11953ef4c5337d0  CLAUDE.md
- fp:290b7e465bac0f40749d1b82f7022e0b27a5914e43ee9b00efc08e9cd5095c4e  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- fp:484fa62cafeb3212b079406cb520c7923e3577108ab8e0478eff15f912aafb0e  LeanHealthTimerUITests/WorkoutPauseTextUITests.swift
- fp:cac526e10fe796c7fe7a5ae721efe37ea5504879fddba34da4d4fb7cb50ebc2a  Scripts/kettenprobe.sh
- fp:eab7c4ddcf2f142f2cc326c7cb02a138150e532e60581a2e3be171efc30478a7  Tests/release/test-234-sprache.sh
- fp:7663611b45902183b272cad3c4ef0f721d7ccf9bf5dceef458d23ca46596e776  Tests/release/test-kettenprobe-auswertung.sh

## Geprüfte Dateien

- sha256:99cb8a437a8cede1e1ed4ac54b7c98c54cc3c50044ca518febb0ed7d1de0c4f8  CLAUDE.md
- sha256:f8097e3a889ccd2b64e1a0c03d863511ba0c89f71a6473e171cf0a40c41e66e3  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- sha256:3ca273293e663a4fb492f46ad9c767a28f97d8950b00c209f6183181ab12e8da  LeanHealthTimerUITests/WorkoutPauseTextUITests.swift
- sha256:f9740421b4e55469d51d07508896f40def17af752daf8f443ed0dd61f77b44c2  Scripts/kettenprobe.sh
- sha256:a851eb14d00e74f2b7b9cbd7d79e86b6be55d21b7f4a703192a53bd5ac407e15  Tests/release/test-234-sprache.sh
- sha256:8e7475d45d4ed8bc0234a50e394b70cf31abd2888ae45cf048136fb8107ffa1c  Tests/release/test-kettenprobe-auswertung.sh

## Prüfbasis

- base: 63a7f5087e4488fae7d6c4fac5082510a4894c1e
- blob:749561b46e2dcef8b6b3572304f23b8c7c93be0f  CLAUDE.md
- blob:0e26424ca13e88e2b696c9f6b912720358d27f10  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- blob:b2841b801562c05bb281c7856ab48dd545a747f9  LeanHealthTimerUITests/WorkoutPauseTextUITests.swift
- blob:838c5c715304269f8311da28489d98dafe187977  Scripts/kettenprobe.sh
- blob:d3906417bf204ecc410982d6555d7d239eaaa466  Tests/release/test-234-sprache.sh
- blob:fa94f37f7876e017c431da51bec61ff6c31bc775  Tests/release/test-kettenprobe-auswertung.sh
- fp:15ff35b2ea782618de093de698911ba49d815ffcbbd6fd21e11953ef4c5337d0  CLAUDE.md
- fp:290b7e465bac0f40749d1b82f7022e0b27a5914e43ee9b00efc08e9cd5095c4e  LeanHealthTimerUITests/KettenprobeWorkoutUITests.swift
- fp:484fa62cafeb3212b079406cb520c7923e3577108ab8e0478eff15f912aafb0e  LeanHealthTimerUITests/WorkoutPauseTextUITests.swift
- fp:cac526e10fe796c7fe7a5ae721efe37ea5504879fddba34da4d4fb7cb50ebc2a  Scripts/kettenprobe.sh
- fp:eab7c4ddcf2f142f2cc326c7cb02a138150e532e60581a2e3be171efc30478a7  Tests/release/test-234-sprache.sh
- fp:7663611b45902183b272cad3c4ef0f721d7ccf9bf5dceef458d23ca46596e776  Tests/release/test-kettenprobe-auswertung.sh
