# Spec #252: Paar für Paket-Lieferung (Übung plus Programm)

Epic #160, Verbleib aus #247 (AC-7). Fast Track.

## Problem

Paket-Fälle der UI-Tests speisen handgeschriebenes JSON ein, weil kein Paar unter `Contracts/deliveries/vertrag/` ein `package` trägt. Für Pakete fehlt der Nachweis der Kette (Dienst erzeugt, App spielt ab).

## Entscheidung

Ein Paket entsteht im Dienst durch zwei Aufrufe mit gleichem `package`-Namen (`packageOf`: gleicher Name ergibt gleiche `packageId`). Das Paket aus Übung plus Programm sind daher zwei Paar-Dateien, keine neue Form, kein neues Feld (`package` ist Bestand):

- `zusatz-s1-paket-uebung.json`: `exercise_define` mit `package: "Schultern lösen"`, Lieferung trägt `package {packageId: claude.schultern-loesen, name}`.
- `zusatz-s1-paket-programm.json`: `program_create` mit demselben `package`, Schritt zeigt auf die Übung der ersten Datei.

Alternative (verworfen): eine Datei mit zwei Lieferungen. Das bräuchte ein neues Paarformat und neuen Prüfer-Code; zwei Dateien nutzen alles Vorhandene (`vertrag.test.ts`, `pairExerciseContext`, `ChainDelivery`).

## Acceptance Criteria

- **AC-1:** Beide Dateien bestehen die Vertragsprüfungen aus `vertrag.test.ts` (Form, Prüfer, Annahme, Feldnamen) ohne Änderung am Test.
- **AC-2:** Neuer Dienst-Test in `kette-workout.test.ts`: beide Aufrufe liefern je genau die `delivery` ihrer Datei (nach `normalized`), beide tragen dieselbe `packageId`; die Rücknahme per `package` zieht beide zurück.
- **AC-3:** Die Fälle `testWorkoutRowHasNoBadgeAndInfoShowsWhy`, `testClaudeExerciseInfoShowsTextsOnFirstTap` und `testEditedClaudeProgramHasNoAngepasst` in `ClaudeKennzeichenUITests` speisen beide Paar-Lieferungen über `ChainDelivery` ein (erst Übung, dann Programm); Rücknahme per Paket.
- **AC-4:** `Tests/release/test-229-6-paare.sh` und der Kopfkommentar der Klasse nennen die Paket-Fälle nicht mehr als Ausnahme; übrig bleibt namentlich der Atem-Fall (Paket mit Atemübung, außerhalb von „Übung plus Programm“) und `ClaudeUebungsauswahlUITests.delivery` (Zufallskennung je Lauf für Rücknahme-Fälle).

## Scope

Zwei Paar-Dateien, ein Dienst-Test, Umstellung dreier UI-Fälle, Anpassung der Ausnahmeliste. Kein App-Code.

## Nicht dabei

Atemübung im Paket, Änderung am Lieferformat, App-Code.

## Nebenwirkungen

Neue Dateien: 2 Paare. Geänderte: 1 Dienst-Test, 1 UI-Testklasse, 1 Release-Skript. Keine Info.plist-, AppStorage- oder Audio-Änderung. Kein App-Code.

## Test Plan

- Dienst: `kette-workout.test.ts` (neuer Test, AC-2) und unverändert `vertrag.test.ts` (AC-1), `npm test` mit Wegwerf-Postgres.
- UI: `ClaudeKennzeichenUITests` (drei Fälle, AC-3) über `Scripts/mit-sperren.sh`.
- Release: `Tests/release/test-229-6-paare.sh` (AC-4).
- Läufe erst nach Freigabe des Leitstands (Bauverbot iMac, henemm-infra#967).

## Definition of Done

AC-1 bis AC-4 belegt, Läufe zeigen `Executed N tests` mit N ≥ 1, Issue #252 kommentiert, Leitstand benachrichtigt.
