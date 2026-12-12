---
entity_id: feat-229-runde6-la-why-paare
type: feature
created: 2026-12-12
updated: 2026-12-12
status: draft
workflow: feat-229-runde6-la-why-paare
issue: 229
---

# Mini-Spec: #229 Runde 6 – Live Activity Meditation/Atem, `why` Meditation, Paare statt Handtext, Kennungen (AC-40 bis AC-43)

Von Claude lieferbar: ja. Jeder neue Nachweis speist eine Beschreibung aus einem Paar in `Contracts/deliveries/vertrag/`
ein (Lieferprobe), keine neue Anlege- oder Bearbeiten-Oberfläche. Die App ändert sich nur unsichtbar: ein Prüfwert im
Testmodus (AC-40) und fehlende Kennungen an Knöpfen (AC-43).

Ziel vor Ticket: Bereich Meditation (Atem- und Stille-Abläufe im festen Rahmen `breath_create`) und Workout (Programm).
Die App kann alles schon; es fehlt nur der Beleg, dass gelieferte Angaben wirken (Sperrbildschirm-Zeit, Begründung) und
dass ältere Tests mit echten Paaren statt mit handgeschriebenen Lieferungen und ohne Textsuche arbeiten.

## Problem

Die Gegenprüfung von #247 (2026-12-09) hat vier Lücken gemeldet:

1. Die Übergabe an die Live Activity (Sperrbildschirm) ist nur für Workout getestet (`LiveActivityHeldUITests`), nicht
   für Meditation und Atem; und der Test vergleicht keinen Zeitwert, nur Art und Name des Schritts.
2. Für `why` bei Meditation gibt es keinen Wirkungstest mit Basis und Variante; das Paar `zusatz-s4-stille-kurz` (und
   jedes andere Meditations-Paar) hat keine Variante, die `why` ändert.
3. `ClaudeSpeichernUITests` baut die Programm-Lieferung von Hand (`deliveryJSON`, Programm-Teil) statt aus dem Paar
   `s1-kraft-zu-hause`; Rücknahmen (`withdrawalJSON` in `ClaudeSpeichernUITests`, `KetteMeditationHilfe.withdraw`)
   sind ebenfalls Handtext.
4. `ClaudeFelderUITests` sucht Knöpfe über deutschen und englischen Text (`button(de, en)`, `buttons["Bearbeiten"]`,
   Systemdialoge über `"OK"`/`"Nicht erlauben"`); `Tests/release/test-234-sprache.sh` prüft die Datei nicht und
   erkennt das Prädikat `label IN` nicht.

## Lösung

**AC-40 Live Activity.** Der Prüfwert `liveactivity.held` (nur DEBUG, nur mit `enable-testing`,
`LiveActivityController.swift`, `LiveHeldProbe.heldValue`) bekommt zwei Felder dazu:
`|end=<s>|phaseEnd=<s|->`, die ganzen Sekunden von jetzt bis `endDate` bzw. `phaseEndDate` des Zustands, den ActivityKit
hält (`-`, wenn `phaseEndDate` fehlt). Bestehende Felder und Reihenfolge bleiben; der Workout-Test liest Felder per Name
und bleibt gültig. Neue Tests in `LiveActivityHeldUITests` (oder eigener Klasse daneben):
- Meditation: Lieferung `zusatz-s4-stille-kurz` (Basis), Start über `atem.row.<Name>.start` im Reiter Meditation.
  Erwartet: ActivityKit hält einen Zustand, `end` liegt in der Zukunft und passt zur gelieferten Gesamtdauer
  (Summe der `seconds` aller Abschnitte), `phaseEnd` zur Dauer des ersten Abschnitts.
- Atem: Lieferung `s2-wim-hof-runden` (Basis), erster Abschnitt 30 Runden × (2 s + 2 s) = 120 s. Erwartet: `phaseEnd`
  liegt in der Zukunft und passt zur Dauer des ersten Abschnitts; `end` liegt in der Zukunft.
- „Passt“ heißt: `0 < Wert ≤ Sollwert + 2` und `Wert ≥ Sollwert − 15` (Spielraum für Start, Health-Blatt und Lesetakt
  0,3 s), gelesen beim ersten gehaltenen Zustand. Sollwerte rechnet der Test aus der Lieferung, nie als feste Zahl.

**AC-41 `why` Meditation.** Das Paar `zusatz-s4-stille-kurz` bekommt eine Variante `why` (`change.path = why`, anderer
Text, `delivery` mit geändertem `why`), gebaut wie die Variante `why` in `s1-kraft-zu-hause`. Ein UI-Test liefert Basis
und Variante nacheinander (gleiche `itemId`, vorher Rücknahme) und liest den Begründungstext im Info-Blatt
(`atem.row.<Name>.info`); erwartet wird jeweils genau der Text der Lieferung, und beide unterscheiden sich. Zeile
`breath.why` in `DOCS/vertrag/wirkungstabelle.md` nennt den neuen Test. Vertrag (`lieferformat.md`) nur, falls die
Variante dort aufgeführt werden muss (`Scripts/test-vertrag.sh` grün).

**AC-42 Paare statt Handtext.**
- `ClaudeSpeichernUITests`: Die Programm-Fälle speisen das Programm aus `ChainDelivery("s1-kraft-zu-hause.json")`
  (Basis bzw. Variante); Name und Kennungen kommen aus der Lieferung. Wo ein Fall eine neue Revision braucht, kommt sie
  aus dem Paar (Variante) oder aus einer im Test sichtbar abgeleiteten Kopie der Paar-Lieferung mit erhöhter
  `revision`. Statt eindeutiger Namen je Lauf starten die Fälle mit `uitest-reset-store` (außer Neustart-Prüfungen).
- Rücknahmen: Wo eine Rücknahme genau einem Paar gilt, kommt sie aus dem Paar (`Item.withdrawalJSON` bzw.
  `ChainDelivery(...).withdraw()`). Bleibt Handtext nötig (Paket-Rücknahme, Sammel-Aufräumen mehrerer `itemId` inkl.
  Altkennungen), steht die Stelle namentlich mit Grund in einer Ausnahmeliste im neuen Prüfskript
  `Tests/release/test-229-6-paare.sh`.
- `Tests/release/test-229-6-paare.sh` meldet in den Dateien `ClaudeSpeichernUITests.swift` und
  `KetteMeditationHilfe.swift` jede handgeschriebene Lieferung (Literal `"hhhaven.delivery/`) außerhalb der
  Ausnahmeliste; jede Ausnahme muss in ihrer Datei existieren (sonst „Liste veraltet“). Ausgabe mit
  `Executed N tests` über `Scripts/release-test-lauf.sh`.

**AC-43 Kennungen.** `ClaudeFelderUITests` findet alle App-Knöpfe über Kennungen (bestehende wie `atem.editor.save`,
`atem.editor.delete`, `workout.programRow.<Name>.edit`; fehlende werden in der App an den Knöpfen ergänzt, z. B.
„Neues Preset hinzufügen“, „Neues Workout-Set hinzufügen“, Bearbeiten an der Atem-Zeile). Systemdialoge bedienen die
gemeinsamen Helfer aus `HealthSheetHelper.swift` statt eigener Textlisten. Die Datei kommt in die Liste `FILES` von
`test-234-sprache.sh`; das Skript erkennt zusätzlich `label IN` als Text-Prädikat (b). Gegenprobe: Mit dem alten Stand
von `ClaudeFelderUITests.swift` meldet das Skript die Stellen `buttons["Bearbeiten"]` und `label IN`.

Betroffene Dateien (App): `Meditationstimer iOS/LiveActivityController.swift` (Prüfwert), höchstens drei Ansichten für
Kennungen (Atem-Liste, Programm-Liste, Editor). Geschätzt < 60 Zeilen App-Code. Tests, `Contracts/` und Skripte
zählen nicht. Keine neuen Berechtigungen, keine AppStorage-Schlüssel, keine Audio-Dateien.

**Alternative (verworfen):** Zeitwert der Live Activity nur per Unit-Test an `contentState(...)` prüfen. Das belegt nur
die Rechnung, nicht die Übergabe an ActivityKit, also genau die Lücke aus #247. Kippen würde das, wenn ActivityKit im
Simulator keine Aktivitäten mehr hielte (dann bliebe nur der Unit-Weg, mit Vermerk im Issue).

Läufe: eigener Simulator (`SIMULATOR_NAME=feat229-runde6`, am Ende löschen), UI-Läufe mit `UITEST_NO_RETRY=1`, alle
schweren Einzelläufe über `Scripts/mit-sperren.sh`; #267 hat Vorrang.

## Acceptance Criteria

- **AC-1:** Given eine Live Activity läuft / When der Prüfwert `liveactivity.held` gelesen wird / Then enthält er zusätzlich `end=<Sekunden bis endDate>` und `phaseEnd=<Sekunden bis phaseEndDate oder ->`; ohne Live Activity bleibt er `none`, und `LiveActivityHeldUITests.testActivityKitHaeltStartUndSchrittwechsel` bleibt grün.
- **AC-2:** Given die Lieferung `zusatz-s4-stille-kurz` (Basis) / When sie im Reiter Meditation gestartet wird / Then hält ActivityKit einen Zustand, dessen `end` zur Summe der gelieferten Abschnittsdauern und dessen `phaseEnd` zur Dauer des ersten Abschnitts passt (Spielraum wie in der Lösung), beide in der Zukunft.
- **AC-3:** Given die Lieferung `s2-wim-hof-runden` (Basis) / When sie gestartet wird / Then hält ActivityKit einen Zustand, dessen `phaseEnd` zur Dauer des ersten Abschnitts (Runden × Atemzeiten aus der Lieferung) passt und dessen `end` in der Zukunft liegt.
- **AC-4:** Given das Paar `zusatz-s4-stille-kurz` mit neuer Variante `why` / When Basis und danach Variante geliefert werden / Then zeigt das Info-Blatt der Zeile jeweils genau den gelieferten Begründungstext, beide Texte unterscheiden sich, und die Zeile `breath.why` der Wirkungstabelle nennt diesen Test; `Scripts/test-vertrag.sh` und `Tests/release/test-wirkungstabelle.sh` sind grün.
- **AC-5:** Given `ClaudeSpeichernUITests` / When die Programm-Fälle laufen / Then kommt jede Programm-Lieferung aus dem Paar `s1-kraft-zu-hause` (Basis, Variante oder sichtbar abgeleitete Kopie mit höherer Revision), und alle Fälle der Klasse sind grün ohne Wiederholung.
- **AC-6:** Given das neue Prüfskript `Tests/release/test-229-6-paare.sh` / When es läuft / Then meldet es jede handgeschriebene Lieferung in `ClaudeSpeichernUITests.swift` und `KetteMeditationHilfe.swift`, die nicht namentlich mit Grund in seiner Ausnahmeliste steht, und jede veraltete Ausnahme; auf dem neuen Stand ist es grün, mit dem alten Stand der beiden Dateien rot (Gegenprobe).
- **AC-7:** Given `ClaudeFelderUITests` / When die Klasse in deutscher und in englischer Simulatorsprache läuft / Then sind alle Tests grün, und die Datei enthält keine Suche über festen Text oder Text-Prädikat (Knöpfe nur über Kennungen, Systemdialoge über die gemeinsamen Helfer).
- **AC-8:** Given `Tests/release/test-234-sprache.sh` mit `ClaudeFelderUITests.swift` in der Liste und erkanntem `label IN` / When es auf dem neuen Stand läuft / Then ist es grün; mit dem alten Stand von `ClaudeFelderUITests.swift` meldet es `buttons["Bearbeiten"]` und das `label IN`-Prädikat (Gegenprobe).
- **AC-9:** Given alle Änderungen / When Unit-Suite und die berührten UI-Klassen (`LiveActivityHeldUITests`, `ClaudeSpeichernUITests`, `ClaudeFelderUITests`, die Klasse mit dem `why`-Test, Nutzer von `KetteMeditationHilfe`) einmal ohne Wiederholung auf eigenem Simulator laufen / Then sind sie grün; Protokolle mit `Executed N tests`, N ≥ 1, liegen unter `DOCS/artifacts/feat-229-runde6-la-why-paare/`.

## Was darf sich nicht ändern

- Sichtbare Oberfläche der App (nur Kennungen und ein Prüfwert im Testmodus kommen dazu).
- Bestehende Felder und Reihenfolge des Prüfwerts `liveactivity.held`; der Workout-Haltetest bleibt unverändert grün.
- Basis-Lieferungen der Paare (`delivery`) und alle bestehenden Varianten; nur eine neue Variante `why` kommt dazu.
- Sprach-Ausnahmen in `test-234-sprache.sh` für andere Dateien.

## Scope

- Geändert (App, < 60 Zeilen): `Meditationstimer iOS/LiveActivityController.swift` (Prüfwert), Ansichten mit fehlenden Knopf-Kennungen (höchstens drei).
- Geändert (Tests): `LiveActivityHeldUITests.swift` (oder neue Klasse daneben), `ClaudeSpeichernUITests.swift`, `KetteMeditationHilfe.swift`, `ClaudeFelderUITests.swift`, Klasse mit dem `why`-Test (z. B. `MeditationLieferungUITests.swift`).
- Geändert (Vertrag/Doku): `Contracts/deliveries/vertrag/zusatz-s4-stille-kurz.json` (Variante `why`), `DOCS/vertrag/wirkungstabelle.md`, ggf. `DOCS/vertrag/lieferformat.md`, CLAUDE.md (Prüfwert-Felder `end`/`phaseEnd`).
- Geändert/neu (Skripte): `Tests/release/test-234-sprache.sh`, neu `Tests/release/test-229-6-paare.sh`.
- Nicht im Scope: übrige Dateien mit Handtext-Lieferungen (Runde 7, AC-48), `exercise.why`/`reminder.why` (Runde 7).

## Test Plan

- RED zuerst: neue UI-Tests AC-2/AC-3 (Prüfwert ohne `end`/`phaseEnd` → rot), AC-4 (Variante fehlt → rot), `test-229-6-paare.sh` (Handtext vorhanden → rot), `test-234-sprache.sh` mit `ClaudeFelderUITests.swift` (Textsuche → rot).
- GREEN: Prüfwert erweitern, Variante liefern, Tests auf Paare und Kennungen umstellen, fehlende Kennungen ergänzen.
- Läufe auf eigenem Simulator `feat229-runde6` mit `UITEST_NO_RETRY=1` über `Scripts/mit-sperren.sh`; `ClaudeFelderUITests` zusätzlich in englischer Simulatorsprache; Unit-Suite einmal.
- Gegenproben AC-6 und AC-8 mit dem alten Stand der Dateien in einer Wegwerf-Kopie.

## Definition of Done

- AC-1 bis AC-9 grün, rot vor der Umsetzung belegt, Protokolle mit `Executed N tests` (N ≥ 1) eingecheckt.
- Wirkungstabelle, Vertrag (falls nötig) und CLAUDE.md aktualisiert; `Scripts/test-vertrag.sh`, `test-wirkungstabelle.sh`, `test-234-sprache.sh`, `test-229-6-paare.sh` grün.
- Auslieferung mit „Teil von #229“, Nachweis-Kommentar AC-40 bis AC-43 an #229; #229 bleibt offen; eigener Simulator gelöscht.
