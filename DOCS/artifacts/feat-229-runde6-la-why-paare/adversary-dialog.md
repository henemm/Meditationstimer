# Adversary Dialog — feat-229-runde6-la-why-paare
Spec: DOCS/specs/fast/feat-229-runde6-la-why-paare.md
Datum: 2026-12-12 19:18

## Checkliste
- [x] **AC-1:** Given eine Live Activity läuft / When der Prüfwert `liveactivity.held` gelesen wird / Then enthält er zusätzlich `end=<Sekunden bis endDate>` und `phaseEnd=<Sekunden bis phaseEndDate oder ->`; ohne Live Activity bleibt er `none`, und `LiveActivityHeldUITests.testActivityKitHaeltStartUndSchrittwechsel` bleibt grün.
- [x] **AC-2:** Given die Lieferung `zusatz-s4-stille-kurz` (Basis) / When sie im Reiter Meditation gestartet wird / Then hält ActivityKit einen Zustand, dessen `end` zur Summe der gelieferten Abschnittsdauern und dessen `phaseEnd` zur Dauer des ersten Abschnitts passt (Spielraum wie in der Lösung), beide in der Zukunft.
- [x] **AC-3:** Given die Lieferung `s2-wim-hof-runden` (Basis) / When sie gestartet wird / Then hält ActivityKit einen Zustand, dessen `phaseEnd` zur Dauer des ersten Abschnitts (Runden × Atemzeiten aus der Lieferung) passt und dessen `end` in der Zukunft liegt.
- [x] **AC-4:** Given das Paar `zusatz-s4-stille-kurz` mit neuer Variante `why` / When Basis und danach Variante geliefert werden / Then zeigt das Info-Blatt der Zeile jeweils genau den gelieferten Begründungstext, beide Texte unterscheiden sich, und die Zeile `breath.why` der Wirkungstabelle nennt diesen Test; `Scripts/test-vertrag.sh` und `Tests/release/test-wirkungstabelle.sh` sind grün.
- [x] **AC-5:** Given `ClaudeSpeichernUITests` / When die Programm-Fälle laufen / Then kommt jede Programm-Lieferung aus dem Paar `s1-kraft-zu-hause` (Basis, Variante oder sichtbar abgeleitete Kopie mit höherer Revision), und alle Fälle der Klasse sind grün ohne Wiederholung.
- [x] **AC-6:** Given das neue Prüfskript `Tests/release/test-229-6-paare.sh` / When es läuft / Then meldet es jede handgeschriebene Lieferung in `ClaudeSpeichernUITests.swift` und `KetteMeditationHilfe.swift`, die nicht namentlich mit Grund in seiner Ausnahmeliste steht, und jede veraltete Ausnahme; auf dem neuen Stand ist es grün, mit dem alten Stand der beiden Dateien rot (Gegenprobe).
- [x] **AC-7:** Given `ClaudeFelderUITests` / When die Klasse in deutscher und in englischer Simulatorsprache läuft / Then sind alle Tests grün, und die Datei enthält keine Suche über festen Text oder Text-Prädikat (Knöpfe nur über Kennungen, Systemdialoge über die gemeinsamen Helfer).
- [x] **AC-8:** Given `Tests/release/test-234-sprache.sh` mit `ClaudeFelderUITests.swift` in der Liste und erkanntem `label IN` / When es auf dem neuen Stand läuft / Then ist es grün; mit dem alten Stand von `ClaudeFelderUITests.swift` meldet es `buttons["Bearbeiten"]` und das `label IN`-Prädikat (Gegenprobe).
- [x] **AC-9:** Given alle Änderungen / When Unit-Suite und die berührten UI-Klassen (`LiveActivityHeldUITests`, `ClaudeSpeichernUITests`, `ClaudeFelderUITests`, die Klasse mit dem `why`-Test, Nutzer von `KetteMeditationHilfe`) einmal ohne Wiederholung auf eigenem Simulator laufen / Then sind sie grün; Protokolle mit `Executed N tests`, N ≥ 1, liegen unter `DOCS/artifacts/feat-229-runde6-la-why-paare/`.

## Dialog

### Runde 1
**Adversary:** Diff `origin/main..HEAD` gelesen, Shell-Skripte selbst gefahren (test-234-sprache, test-229-6-paare, test-wirkungstabelle, test-vertrag: alle Exit 0). UI-/xcodebuild-Läufe nicht gestartet, Artefakte geprüft: Unit 1407 Tests 0 Fehler; LiveActivityHeld 3, ClaudeSpeichern 10, ClaudeFelder 1 (de) und 1 (en), KetteMeditationAnzeige 6, Ablauf 10, Aendern 3, Klang 5, Neustart 1: alle 0 failures. ROT: LiveActivity-Tests ("Feld end fehlt" / "Feld phaseEnd fehlt"), why-Test (Variante fehlt), ClaudeFelder, beide Skripte rot. Gegenproben AC-6 (4 Treffer + veraltete Ausnahme) und AC-8 (`label IN` und `buttons["Bearbeiten"]` gemeldet) vorhanden.
Code reference: Meditationstimer iOS/LiveActivityController.swift:266
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:459
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:537
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1573
Code reference: LeanHealthTimerUITests/LiveActivityHeldUITests.swift:153
Code reference: LeanHealthTimerUITests/LiveActivityHeldUITests.swift:183
Code reference: LeanHealthTimerUITests/KetteMeditationHilfe.swift:260
Code reference: LeanHealthTimerUITests/ClaudeSpeichernUITests.swift:36
Code reference: LeanHealthTimerUITests/ClaudeFelderUITests.swift:16
Code reference: Tests/release/test-234-sprache.sh:70
Code reference: Tests/release/test-229-6-paare.sh:17
Code reference: Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json:151
Code reference: DOCS/vertrag/wirkungstabelle.md:1
**Implementierer:** (kein Bericht gelesen)

Sollwerte: `total`/`first` werden in `LiveActivityHeldUITests` aus `content(item)["sections"]` berechnet (`seconds(of:)`), keine festen Zahlen; `assertFits` = 0 < v <= Soll+2 und v >= Soll-15, wie Spec. Prüfwert: Felder angehängt, Reihenfolge der alten Felder unverändert. Variante `why` ändert nur `why`; Basis unverändert (nur Anhängen im Diff).

### Runde 2
**Adversary:** Gezielte Angriffe.
Finding F001: Sprach-Ausnahmen für andere Dateien geändert.
  Severity: MEDIUM
  Category: spec_violation
  Code reference: Tests/release/test-234-sprache.sh:70
  Description: neue Liste `LABEL_IN_EXEMPT` mit 5 Ausnahmen für `ReminderLieferungUITests.swift` und `ReminderListUITests.swift` (neu erkanntes `label IN`).
  Spec requirement: "Was darf sich nicht ändern": Sprach-Ausnahmen in test-234-sprache.sh für andere Dateien.
  Conflict: Die bestehende `EXEMPT` ist unverändert, aber es kommen neue Ausnahmen für fremde Dateien dazu. Ohne sie würde das Skript mit dem spezifizierten `label IN`-Erkennen rot (Spec nennt keinen Umgang damit). Ob das zulässig ist, entscheidet der Nutzer.
  Remediation: Entscheidung dokumentieren (Spec-Nachtrag) oder Erkennung auf ClaudeFelderUITests begrenzen.
Finding F002: AC-5 wörtlich nicht erfüllt, aber begründet.
  Severity: LOW
  Category: spec_violation
  Code reference: LeanHealthTimerUITests/ClaudeSpeichernUITests.swift:470
  Description: `testSchrittEditorBehaeltClaudeUebung` nutzt Paare `zusatz-s1-uebung-wandengel` und `zusatz-s1-programm-eigene-uebung` statt `s1-kraft-zu-hause` (Kopfkommentar: s1 hat keine Claude-Übung). Alle Eingaben kommen aus Paaren, kein Handtext.
  Spec requirement: AC-5 — jede Programm-Lieferung aus `s1-kraft-zu-hause`.
  Conflict: Wortlaut abweichend; sachlich nötig, da Übung gebraucht wird.
  Remediation: Spec-Wortlaut anpassen.
Finding F003: Handtext-Erkennung nur über das Literal.
  Severity: LOW
  Category: edge_case
  Code reference: Tests/release/test-229-6-paare.sh:27
  Description: Erkennt nur `"hhhaven.delivery/` je Zeile; geteilte Literale (`"hhhaven." + "delivery/"`) oder eine Konstante entgehen, und die Ausnahme `withdraw` gilt für die ganze Funktion (neuer Handtext dort bliebe unbemerkt).
  Spec requirement: AC-6 — jede handgeschriebene Lieferung melden.
  Conflict: Für den heutigen Bestand zuverlässig (Gegenprobe zeigt 4 Treffer), aber umgehbar.
  Remediation: zusätzlich `kind`-/`"format"`-Schlüssel prüfen; Ausnahme auf Zeilenanzahl begrenzen.

### Runde 3 (Nachprüfung F001-Behebung)
**Adversary:** `git diff origin/main..HEAD -- Tests/release/test-234-sprache.sh`: kein `LABEL_IN_EXEMPT` mehr (0 Treffer), alte `EXEMPT`/`LANG_EXEMPT` unverändert (Diff nur Kommentar, `ClaudeFelderUITests.swift` in FILES, Regex um `IN` erweitert). Skript selbst gelaufen: ALLE PRÜFUNGEN BESTANDEN; `test-229-6-paare.sh` ebenfalls grün. Die Regex `label (...|IN)([^A-Za-z]|$)` erkennt `label IN %@` (Rot-Beleg red-f001-test-234-sprache.txt, Grün-Beleg green-f001-test-234-sprache.txt). Die 5 Teststellen (Wisch-Löschen und Rückfrage in ReminderListUITests und ReminderLieferungUITests, Editor-Löschen samt Rückfrage, Start-Knopf, Auswahl Workout) nutzen `element("reminder.delete")`, `reminder.deleteConfirm`, `atem.editor.delete`, `atem.editor.deleteConfirm`, `atem.row.<Name>.start`, `reminder.editor.activity.workout`; alle Kennungen außer der letzten existieren schon in der App (SmartRemindersView:147/174, AtemView:399/1194/1198). Testabsicht erhalten: gleiche Schritte (wischen, löschen, bestätigen, Verschwinden prüfen; Start, Sitzung startet; Auswahl Workout, speichern); sie sind nicht mehr von Sprache abhängig und der Zwei-Sprachen-Suchschleifenaufwand entfällt. App-Änderung der Runde: genau eine Zeile (`.accessibilityIdentifier` am Text-Tag, SmartRemindersView:471), keine sichtbare Änderung. Grüne Läufe der 5 Tests als Artefakte (ReminderListUITests 5 Tests, 3 Lieferungs-Tests je 1, alle 0 failures). Restliche `label IN` in DeleteConfirmHelper/ReminderTapUITests bestehen vorher und sind durch die unveränderten Alt-Ausnahmen gedeckt.
Code reference: Meditationstimer iOS/SmartRemindersView.swift:471
Code reference: Meditationstimer iOS/LiveActivityController.swift:266
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:537
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1573
Code reference: Tests/release/test-234-sprache.sh:96
**F001: BEHOBEN** (keine neuen Ausnahmen, Kennungen statt Text).
**F002 (LOW):** hinnehmbar. Die Abweichung ist sachlich nötig (s1 hat keine Claude-Übung), alle Eingaben stammen aus Paaren, kein Handtext; nur Spec-Wortlaut nachziehen, kein Code.
**F003 (LOW):** hinnehmbar. Der Bestand ist abgedeckt, die Gegenprobe zeigt 4 Treffer; Umgehung nur durch absichtlich verschleierte Literale. Optional später härten, nicht behebungspflichtig.
Neue Befunde: keine.

## Confirmations
Confirmation: AC-1 Code reference: Meditationstimer iOS/LiveActivityController.swift:266 Evidence: `|end=..|phaseEnd=..` angehängt, `none` ohne Aktivität (Z. 261), Workout-Test green (3 Tests). Status: CONFIRMED
Confirmation: AC-2 Code reference: LeanHealthTimerUITests/LiveActivityHeldUITests.swift:183 Evidence: Sollwerte aus Lieferung, ROT/GRÜN-Artefakte. Status: CONFIRMED
Confirmation: AC-3 Code reference: LeanHealthTimerUITests/LiveActivityHeldUITests.swift:200 Evidence: phaseEnd 120 aus Rundenrechnung der Lieferung (30 x 4 s), end > 0. Status: CONFIRMED
Confirmation: AC-4 Code reference: Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json:151 Evidence: Variante `why`, Test grün, Wirkungstabelle nennt `testBegruendungImInfoBlatt`, Skripte grün. Status: CONFIRMED
Confirmation: AC-5 Code reference: LeanHealthTimerUITests/ClaudeSpeichernUITests.swift:33 Evidence: 10 Tests grün, Programme aus s1 (Ausnahme F002). Status: CONFIRMED
Confirmation: AC-6 Code reference: Tests/release/test-229-6-paare.sh:21 Evidence: grün neu, rot alt, veraltete Ausnahme gemeldet. Status: CONFIRMED
Confirmation: AC-7 Code reference: LeanHealthTimerUITests/ClaudeFelderUITests.swift:16 Evidence: keine Textsuche (grep), de und en je 1 Test grün. Status: CONFIRMED
Confirmation: AC-8 Code reference: Tests/release/test-234-sprache.sh:50 Evidence: Datei in FILES, `label IN` erkannt, Gegenprobe meldet beide Stellen (siehe F001 zu Ausnahmen). Status: CONFIRMED
Confirmation: AC-9 Code reference: DOCS/artifacts/feat-229-runde6-la-why-paare/green-UNIT-summary.txt:1 Evidence: alle Protokolle mit `Executed N tests`, N >= 1, 0 failures. Status: CONFIRMED

## Herkunft der Vorbedingungen
kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

### Verdict Runde 1
**AMBIGUOUS**

F001 (neue Ausnahmen für andere Dateien) braucht Nutzerentscheidung; F002/F003 niedrig. Alle AC-1 bis AC-9 belegt.

## Verdict
**VERIFIED**

F001 behoben (keine neuen Ausnahmen, Kennungen), F002/F003 LOW hinnehmbar; AC-1 bis AC-9 belegt.

## Geprüfte Dateien

- sha256:e666198c6578ba50520ebc48408237b06b02a261c338b9478c54d2e5d52f9ef7  Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json
- sha256:fd04851a7cc4ec428f05604e8cd57ac84ea66b7862f0d6067c1382bd58b63b01  DOCS/vertrag/wirkungstabelle.md
- sha256:956d906110a820ea3d08308a0875c1cb955b6c469e6ac9f3c5ace26f958c8b07  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- sha256:f6b1882cab44975de6f9326251c99b59a47f41e3119f298273c0573714d4af4e  LeanHealthTimerUITests/ClaudeSpeichernUITests.swift
- sha256:5075b2c8fdeb49dd3b6be1dc1d8882bea1a6ee5b0a3b5183f91d9c5cd9a731e2  LeanHealthTimerUITests/KetteMeditationHilfe.swift
- sha256:f8846bbff5c1b96d5f97a4a57e1cf754d6052ea42e7f8e1b121fac1a020a4eef  LeanHealthTimerUITests/LiveActivityHeldUITests.swift
- sha256:409b31adc7fd31e77efe4afc62806d0f4d63f5576c673e861056c445b0c334a4  Meditationstimer iOS/LiveActivityController.swift
- sha256:13676a3ff638ff0252899229aaefca65fac4f66fa4fbe56420aa77dd5bebc0bc  Meditationstimer iOS/SmartRemindersView.swift
- sha256:9d5d6c37e3ccb05b7744973259b388ac6dd818d047d8675f5bcc1fed5a0c59e0  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:e533ed1e37c4805ea9880cac7f236d0379a01575d39dd46d5c3538a7c8ce3a8f  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:4202c33c13b48e1227086fece8560277cf66c29ee3c95ad789787ef10d6e2e13  Tests/release/test-229-6-paare.sh
- sha256:31ceb6d3c1af0ca4c884f4a723bef34946980fda36efc57bc066a0c18254fd33  Tests/release/test-234-sprache.sh

## Prüfbasis

- base: 4bc736559a1730ece1a76a47b23a66235eb5465b
- blob:a50d2882394c1730e5f84945046de1f493904883  Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json
- blob:4377812e8d22e1c189f2f42ab0de7360b4bd2988  DOCS/vertrag/wirkungstabelle.md
- blob:9e1f87e09c95809020f0bf57c1fcdf5a6b988ccf  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- blob:4c8763ce232c26d6798f28e9656ca909e598a0a7  LeanHealthTimerUITests/ClaudeSpeichernUITests.swift
- blob:ba5926aa9e5f887d082df7e193cdc25b0e8871f6  LeanHealthTimerUITests/KetteMeditationHilfe.swift
- blob:2dae17941121e6a4c97f1ec0632b4b70f36a2040  LeanHealthTimerUITests/LiveActivityHeldUITests.swift
- blob:61a29fe596f5b5309c5e05324c11769315c5feb3  Meditationstimer iOS/LiveActivityController.swift
- blob:c4617c84a0dd4b37583266b97f9a3fa885852ca4  Meditationstimer iOS/SmartRemindersView.swift
- blob:75b9cb42ad8ac66de9caa9a2b31b7ff5187d01fb  Meditationstimer iOS/Tabs/AtemView.swift
- blob:f0333e675ce1e2ed6f25b6ba42356fa858e226ac  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:aed39aed0b7780f603fd4746510f2b1d87083afb  Tests/release/test-229-6-paare.sh
- blob:6804d544926f3eb7ecf454d79812decf20f548b8  Tests/release/test-234-sprache.sh
- fp:011f9f74c15fcba5f6b2d8fe540a771360f7423543f2f1182438ecfbc6643276  Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json
- fp:a1501f3489a96960b23d858d764bae0a688b21f32266960b2ab56871d1c287ef  DOCS/vertrag/wirkungstabelle.md
- fp:dbf84387fd1c0b07ea85b0581ffca334dac20fd6fcc9d3811a220d70e0c6408d  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- fp:a88a641a08c194a51cec124c44c4a7f96fd24526b02c293585a3a3d7dcad039d  LeanHealthTimerUITests/ClaudeSpeichernUITests.swift
- fp:c6d66848b68a10e47cd9b27fa2ae2d37b4790e4d27a8ef39779d7d25c054e325  LeanHealthTimerUITests/KetteMeditationHilfe.swift
- fp:498868174a97bce7852fdddcf61b996e2821d4c63245175dc578ca8ffcd3762b  LeanHealthTimerUITests/LiveActivityHeldUITests.swift
- fp:b9ae0d23b7a898b22e9a6c1f20140a2448f84fb4dac71eff87f8e12e58a1c052  Meditationstimer iOS/LiveActivityController.swift
- fp:2058a29d11e1900b4fbdf24946e60bae3d3574d3b41f96a88d5e6e95e49ec4e9  Meditationstimer iOS/SmartRemindersView.swift
- fp:c102917e561f72d3f53d6eb6173828ec2f0097146f09493866ac1e04ce3470fe  Meditationstimer iOS/Tabs/AtemView.swift
- fp:376bf7d86e757983a3d9afb551302e8469491007d87c4ba29361002e0c28a3bb  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:4bff3c0d202ca4e8e28687d3d441fd5821a1aaeb080ff4a9768bd007d1e61b27  Tests/release/test-229-6-paare.sh
- fp:80a51d2ae02bad8a4e8fe6fac062ecb505d005a45c3638d0c68bf407a0101ea4  Tests/release/test-234-sprache.sh

## Geprüfte Dateien

- sha256:e666198c6578ba50520ebc48408237b06b02a261c338b9478c54d2e5d52f9ef7  Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json
- sha256:fd04851a7cc4ec428f05604e8cd57ac84ea66b7862f0d6067c1382bd58b63b01  DOCS/vertrag/wirkungstabelle.md
- sha256:956d906110a820ea3d08308a0875c1cb955b6c469e6ac9f3c5ace26f958c8b07  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- sha256:f6b1882cab44975de6f9326251c99b59a47f41e3119f298273c0573714d4af4e  LeanHealthTimerUITests/ClaudeSpeichernUITests.swift
- sha256:5075b2c8fdeb49dd3b6be1dc1d8882bea1a6ee5b0a3b5183f91d9c5cd9a731e2  LeanHealthTimerUITests/KetteMeditationHilfe.swift
- sha256:f8846bbff5c1b96d5f97a4a57e1cf754d6052ea42e7f8e1b121fac1a020a4eef  LeanHealthTimerUITests/LiveActivityHeldUITests.swift
- sha256:409b31adc7fd31e77efe4afc62806d0f4d63f5576c673e861056c445b0c334a4  Meditationstimer iOS/LiveActivityController.swift
- sha256:13676a3ff638ff0252899229aaefca65fac4f66fa4fbe56420aa77dd5bebc0bc  Meditationstimer iOS/SmartRemindersView.swift
- sha256:9d5d6c37e3ccb05b7744973259b388ac6dd818d047d8675f5bcc1fed5a0c59e0  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:e533ed1e37c4805ea9880cac7f236d0379a01575d39dd46d5c3538a7c8ce3a8f  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:4202c33c13b48e1227086fece8560277cf66c29ee3c95ad789787ef10d6e2e13  Tests/release/test-229-6-paare.sh
- sha256:31ceb6d3c1af0ca4c884f4a723bef34946980fda36efc57bc066a0c18254fd33  Tests/release/test-234-sprache.sh

## Prüfbasis

- base: 4bc736559a1730ece1a76a47b23a66235eb5465b
- blob:a50d2882394c1730e5f84945046de1f493904883  Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json
- blob:4377812e8d22e1c189f2f42ab0de7360b4bd2988  DOCS/vertrag/wirkungstabelle.md
- blob:9e1f87e09c95809020f0bf57c1fcdf5a6b988ccf  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- blob:4c8763ce232c26d6798f28e9656ca909e598a0a7  LeanHealthTimerUITests/ClaudeSpeichernUITests.swift
- blob:ba5926aa9e5f887d082df7e193cdc25b0e8871f6  LeanHealthTimerUITests/KetteMeditationHilfe.swift
- blob:2dae17941121e6a4c97f1ec0632b4b70f36a2040  LeanHealthTimerUITests/LiveActivityHeldUITests.swift
- blob:61a29fe596f5b5309c5e05324c11769315c5feb3  Meditationstimer iOS/LiveActivityController.swift
- blob:c4617c84a0dd4b37583266b97f9a3fa885852ca4  Meditationstimer iOS/SmartRemindersView.swift
- blob:75b9cb42ad8ac66de9caa9a2b31b7ff5187d01fb  Meditationstimer iOS/Tabs/AtemView.swift
- blob:f0333e675ce1e2ed6f25b6ba42356fa858e226ac  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:aed39aed0b7780f603fd4746510f2b1d87083afb  Tests/release/test-229-6-paare.sh
- blob:6804d544926f3eb7ecf454d79812decf20f548b8  Tests/release/test-234-sprache.sh
- fp:011f9f74c15fcba5f6b2d8fe540a771360f7423543f2f1182438ecfbc6643276  Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json
- fp:a1501f3489a96960b23d858d764bae0a688b21f32266960b2ab56871d1c287ef  DOCS/vertrag/wirkungstabelle.md
- fp:dbf84387fd1c0b07ea85b0581ffca334dac20fd6fcc9d3811a220d70e0c6408d  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- fp:a88a641a08c194a51cec124c44c4a7f96fd24526b02c293585a3a3d7dcad039d  LeanHealthTimerUITests/ClaudeSpeichernUITests.swift
- fp:c6d66848b68a10e47cd9b27fa2ae2d37b4790e4d27a8ef39779d7d25c054e325  LeanHealthTimerUITests/KetteMeditationHilfe.swift
- fp:498868174a97bce7852fdddcf61b996e2821d4c63245175dc578ca8ffcd3762b  LeanHealthTimerUITests/LiveActivityHeldUITests.swift
- fp:b9ae0d23b7a898b22e9a6c1f20140a2448f84fb4dac71eff87f8e12e58a1c052  Meditationstimer iOS/LiveActivityController.swift
- fp:2058a29d11e1900b4fbdf24946e60bae3d3574d3b41f96a88d5e6e95e49ec4e9  Meditationstimer iOS/SmartRemindersView.swift
- fp:c102917e561f72d3f53d6eb6173828ec2f0097146f09493866ac1e04ce3470fe  Meditationstimer iOS/Tabs/AtemView.swift
- fp:376bf7d86e757983a3d9afb551302e8469491007d87c4ba29361002e0c28a3bb  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:4bff3c0d202ca4e8e28687d3d441fd5821a1aaeb080ff4a9768bd007d1e61b27  Tests/release/test-229-6-paare.sh
- fp:80a51d2ae02bad8a4e8fe6fac062ecb505d005a45c3638d0c68bf407a0101ea4  Tests/release/test-234-sprache.sh
