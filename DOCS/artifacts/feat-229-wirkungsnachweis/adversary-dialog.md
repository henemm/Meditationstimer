# Adversary Dialog — feat-229-wirkungsnachweis
Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md
Datum: 2026-12-07 11:35

## Checkliste
- [x] **AC-S0-1:** Das Gerüst der Kette liegt in `server/test/kette.ts`; `karte-s9.test.ts` importiert nur noch und besteht unverändert (alle bisherigen Testnamen); `kette.ts` wird nicht als Test geladen.
- [x] **AC-S0-2:** Lieferprobe über das Gerüst: S9-Kette Kraft (Eingabe → Dienst → `delivery`) läuft durch `chainOf(t, "tracker_create", file)`, und die App speist genau dieses `delivery` ein.
- [x] **AC-S0-3:** `ChainDelivery.allFiles` liest den Ordner und liefert genau die Paare mit `delivery`; Dateien ohne `delivery` (S1 bis S8, S11, S10) und neue Paare ändern den Satz ohne Codeänderung.
- [x] **AC-S0-4:** AC-7a: Der wackelnde Test der Datenbank-Sperre besteht bei parallelem Lauf (Stand PR #218).
- [x] **AC-S0-5:** AC-7b: Der Anmelde-Test wird mit fester Uhr nachgestellt (rot, wenn die Annahme stimmt), die Prüfung gilt danach für jeden Millisekunden-Anteil.
- [x] **AC-S0-6:** AC-7c: `test_AC16_163_letzterAbschnittOhneEntfernen` besteht ohne Wiederholung, 10 von 10 Durchläufen.
- [x] **AC-S0-7:** AC-7d (Dienst): `item_update` einer Gewohnheit mit anderer Antwortart wird abgelehnt mit Feldpfad `/items/0/answer/type`, Grund und Ausweg (Wortlaut Entscheidung 3), nichts gespeichert; dasselbe Update mit gleicher Antwortart wird angenommen.
- [x] **AC-S0-8:** AC-7d (App): Die App meldet für den Wechsel `ANSWER_TYPE_CHANGED` mit Feldpfad `answer.type` und Ausweg; echte Speicherfehler melden weiter `TRACKER_SAVE_FAILED` mit unverändertem Text; der vorhandene Tracker bleibt unverändert.
- [x] **AC-S0-9:** AC-12 (Abweisung): „Stille bis Tippen“ wird am Dienst mit Feldpfad, Grund und Ausweg abgewiesen; Datei unter `invalid/`; der Leser der App lehnt sie ab.
- [x] **AC-S0-10:** AC-13: Das „…“-Menü der Wochenkarte ist im dunklen Erscheinungsbild so gut sichtbar wie der Knopf der Tracker-Karte (Angleichen an `TrackerRow`); Beleg Bild hell und dunkel vorher und nachher. Zeigt das Bild vorher keinen Unterschied, wird nichts geändert und das belegt.
- [x] **AC-S0-11:** AC-14: Eine Sitzung je Tag an drei verschiedenen Tagen derselben Woche (echte Health-Einträge über `uitest-seed-session` mit Tagesangabe) ergibt „3 von 3“ und die Woche als erreicht; bei „zweimal“ nach zwei Tagen „2 von 2“.
- [x] **AC-S0-12:** AC-15: `KarteWocheUITests` findet Menüeintrag „Löschen“ und Knopf der Rückfrage über Kennungen; die Klasse sucht keinen deutschen Text zum Löschen und erzwingt keine Sprache.
- [x] **AC-S0-13:** AC-16: Eine Wochenkarte mit Selbstfüllung, die geliefert wird, während „Heute“ offen ist, zählt ihre Quelle sofort (`1/3` bei vorhandener Einheit von heute), ohne Hintergrund und Rückkehr.
- [x] **AC-S0-14:** Bestand und Umfang: Komplette Suiten grün; App-Code höchstens 250 Zeilen in höchstens 5 Dateien; keine Funktion über 50 Zeilen; die „Nicht anfassen“-Dateien ohne Diff gegen `origin/main`.
- [x] **AC-S0-15:** Vertrag fortgeschrieben: Wechsel der Antwortart (Dienst lehnt ab) und „Stille bis Tippen“ stehen im Vertrag, im selben Änderungssatz.

## Dialog

### Runde 1
**Adversary:** Je Punkt eine Forderung und selbst beschaffter Beweis.

Eigene Läufe (Arbeitsbaum, ohne Simulator):
- `npm --prefix server run test:local`: `ℹ tests 962`, `ℹ pass 962`, `ℹ fail 0`
- Prüfer (`Contracts/validator`, `npm test`): `ℹ tests 921`, `ℹ pass 921`, `ℹ fail 0`
- `Scripts/test-vertrag.sh`: `[G7] Checks: 7 passed`, `ok   AC-10 sieben Gegenproben wie erwartet`, `Checks: 8 passed`
- `Tests/release/test-229-0-umfang.sh`: `App-Code gesamt: 51 Zeilen (Grenze 250)`, `geänderte App-Dateien: 4 (Grenze 5)`, `ALLE PRÜFUNGEN BESTANDEN`
- `git diff origin/main --stat` auf `vertrag.test.ts`, `Scripts/test-vertrag.sh`, `LoeschenRueckfrageUITests.swift`, `ReminderListUITests.swift`, `DeleteConfirmHelper.swift`: leer (unberührt)
- Kein xcodebuild/Simulator eigener Lauf; UI-/Unit-Protokolle unter `DOCS/artifacts/...` gelesen.

| Punkt | Forderung | Beweis | Bewertung |
|---|---|---|---|
| S0-1 | kette.ts, nicht als Test geladen, karte-s9 unverändert | `server/test/kette.ts` vorhanden, Suite 962 pass (inkl. `testKetteTsEnthaeltKeinenTest`) | PROVEN |
| S0-2 | S9-Kette über `chainOf`, App speist `delivery` ein | Dienst-Suite grün; `green-ui-karte.txt`: `testKraftDreimalDieWocheZeigtNullVonDrei ... passed`, `testLieferungenKommenAusDenPaaren ... passed` | PROVEN |
| S0-3 | `allFiles` liest Ordner, nur Paare mit `delivery` | `ChainDelivery.swift` Filter `object["delivery"] is [String: Any]`; `green-ui-geruest.txt`: `testAllFilesLiestDenOrdnerUndNurPaareMitDelivery passed`, `Executed 1 test` | PROVEN |
| S0-4 | migrate-Test 5x grün | `green-dienst-5x.txt`: 5 x `ℹ pass 962`, `ℹ fail 0`; eigener Lauf 962 pass | PROVEN |
| S0-5 | Messung rot, dann Schranke für jeden ms-Anteil | `red-oauth-messung.txt`: `größter Abstand ... =1866 ms, Schranke=1000 ms`, rot; `green-oauth-20x.txt`: `20 von 20 Läufen ohne Fehler`; Dienst-Suite grün | PROVEN |
| S0-6 | 10 von 10 ohne Wiederholung | `green-ac16-10x.txt`: `Executed 10 tests, with 0 failures`. Aber `red-ac16-messung.txt` zeigt dieselben 10/10 grün VOR jeder Änderung; `AtemSectionsUITests.swift` hat keinen Diff. Ursache der früheren Wackelei nicht gefunden (siehe F002) | PROVEN (wörtlich), Ursache UNKLAR |
| S0-7 | Wortlaut, Pfad, nichts gespeichert, gleiche Art angenommen | Code reference: server/src/write-tools.ts:221 (`answerTypeChange`) und :249 (Aufruf in `updateLocked`); Text identisch Entscheidung 3, auch „ohne Antwort“-Fälle; `antwortart-wechsel.test.ts` prüft Wortlaut exakt (Skala->Notiz) und Zählung; Suite grün | PROVEN |
| S0-8 | `ANSWER_TYPE_CHANGED` mit `answer.type`; echte Speicherfehler weiter `TRACKER_SAVE_FAILED` | Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:182 (Code und Text wörtlich Entscheidung 4); Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:51 (`performReportingFailure`: nur `AnswerTypeChanged` wird unterschieden, alles andere `.saveFailed`; `perform` bleibt Bool); `ClaudeStore.swift:183` `case .saveFailed?: return trackerSaveFailed`, Text Z. 153 unverändert; Test Z. 425 besteht weiter; `qa-gate-run.txt`: `Executed 1054 tests, with 1 test skipped and 0 failures` | PROVEN |
| S0-9 | Abweisung mit Pfad, Grund, Ausweg; Datei unter invalid/; Leser lehnt ab | Code reference: Contracts/validator/src/index.ts:237 (eigene Meldung nur für `untilTap`); Code reference: Contracts/validator/src/messages.ts:164 (`silenceUntilTap`, Code `FIELD_UNKNOWN`, Pfad unverändert); Datei `invalid/breath-untiltap-in-silence.json`; Prüfer 921 pass; Unit `testReaderRejectsStilleBisTippen` im 1054-Lauf grün | PROVEN |
| S0-10 | Menü grau wie Tracker-Karte; Bilder | Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:288 (`.buttonStyle(.plain)`); Bilder `ac13-vorher-dunkel.png` (Menüpunkte blau) und `ac13-nachher-dunkel.png` (grau wie Tracker-Karten) selbst angesehen | PROVEN |
| S0-11 | 3/3 über drei Tage, 2/2 nach zwei | Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:164 (Parsen von `UITEST_SEED_DAYS_AGO`), `:182` `seedEnd`; Läufe grün, aber heute (Montag, Wochenbeginn Montag) ist `producibleDays` = 1: der Test erwartet nur `1/3` bzw. `1/2`, der Zweig `d > 0` läuft in keinem protokollierten Lauf; die Behauptung „gemessen: `AppleFirstWeekday` wird nicht übernommen“ hat keine Protokolldatei (grep nach `FirstWeekday` findet nur `WeekRhythmTests`). Rückfall ist in der Spec ausdrücklich erlaubt | UNKLAR (F001) |
| S0-12 | Kennungen statt deutschem Text, keine Sprache erzwungen | `ChallengeTodayCard.swift:280` und `:297`; Skript `ok ... sucht kein "Löschen"`, `erzwingt keine Sprache`; `green-ui-karte-en.txt`: `testKarteHatKeinenRhythmusEditor passed`, `testKarteLaesstSichLoeschenUndVerschwindet passed` | PROVEN |
| S0-13 | Quelle zählt sofort | `green-s0-13-vor-aenderung.txt`: grün ohne App-Änderung, `TrackerTab.swift` ohne Diff (`0` im Skript); Spec Entscheidung 9 erlaubt „Fehler nicht nachstellbar“; Test wartet 12 s Verzögerung, prüft `0` Karten vor Lieferung | PROVEN (Variante „grün“) |
| S0-14 | Umfang, Funktionen ≤ 50, Nicht anfassen | 51 Zeilen, 4 Dateien; `seedUITestSession` 32 Zeilen, `apply` ca. 38; Nicht-anfassen-Dateien leer gegen origin/main; Suiten grün (Dienst, Prüfer, Vertrag, Unit 1054, UI-Karte 23 Tests pro Sprache, Bestand 19 + 2) | PROVEN |
| S0-15 | Vertrag an zwei Stellen | `DOCS/vertrag/lieferformat.md`: Zeile „Ändern und Zurücknehmen“, Tabellenzeile „`answer.type` bei `item_update` (Wechsel)“, Stille-Abschnitt mit Verweis auf die invalid-Datei; `test-vertrag.sh` grün, `vertrag.test.ts` unverändert | PROVEN |

Zusätzlich: kein neuer sichtbarer Text (`Label("Delete")` unverändert, nur Kennungen); `ANSWER_TYPE_CHANGED` geht nur an Claude; `UITEST_SEED_DAYS_AGO` nur im DEBUG-Block (`#if DEBUG` Z. 116 bis 205).
**Implementierer:**

### Runde 2
**Adversary:** Gezielte Angriffe.
- Randfälle `UITEST_SEED_DAYS_AGO`: negative Werte werden mit `max(0, ...)` zu heute, Unsinn zu 0, kürzere Liste 0, riesige Zahl ergibt über `Calendar` ein Datum (oder Rückfall heute). Aber: Minuten werden mit `compactMap` gelesen, Tage mit `map`; leere Segmente (`"0,,2"`) fallen bei `split` weg, Nicht-Zahlen in den Minuten verschieben die Parallelität (F003, DEBUG-only).
- Dienst: `answerTypeChange` läuft vor der Prüfung der übrigen Felder; `answer: {type: 5}` meldet „jetzt ohne Antwort“ (F004). Abschrift-only (`source: "transcript"`) überspringt den Vergleich laut Spec; dafür gibt es keinen Test (F006).
- App-Test S0-8 prüft den Ausweg („neuen itemId“) nicht, nur `answer.type` (F004).
- Beleg-Dateien `green-ui-karte.txt` und `green-ui-karte-en.txt` sind gegenüber dem Commit geändert und tragen keine `Executed N tests`-Zeile, nur je 23 `passed`-Zeilen (F005).
- Echte Speicherfehler: `perform` (Bool) bleibt, Gateway meldet `.saveFailed` für jeden anderen Fehler; Test Z. 425 prüft `TRACKER_SAVE_FAILED`. Nicht zu widerlegen.
- Rückfall Wochenbeginn: ehrlich dokumentiert im Testkommentar, Unit-Tests als nächstbester Beleg benannt; aber der Beleg „gemessen“ fehlt als Datei.
**Implementierer:**

### Runde 3
**Adversary:** Nachprüfung der Zusatzbelege des Koordinators.
- F001, Argument wirkungslos: `git show fe2952c:LeanHealthTimerUITests/KarteWocheUITests.swift` enthält `thirdDayOfWeekArguments()` mit `-AppleFirstWeekday` (Z. 72 bis 74, genutzt Z. 595 und 606). `red-ui-karte.txt` zeigt für genau diese Fassung `("Optional("1/3")") is not equal to ("Optional("3/3")")` und `1/2` statt `2/2`. Das Startargument wurde also nicht übernommen: BEWIESEN.
- F001, Zweig `d > 0`: `expectWeek(kraft, "\(k)/3")` und `assertDots(done: lastDays(k))` verlangen den exakten Wert; bei k = 3 besteht der Test nur mit `3/3` und genau den drei letzten Punkten `x`, `lastDays(k)` setzt drei verschiedene Tage voraus. `green-s0-11-drei-tage.txt`: beide Tests `passed`, je `Executed 1 test, with 0 failures`. Ein Bestehen bei k = 3 ist damit nicht ohne drei echte Tage in der Woche möglich (der Test liest `Calendar.current.firstWeekday` selbst, `todayIndex()`). Dass der Wochenbeginn dafür global im Simulator gesetzt war, steht nur in der Meldung des Koordinators, nicht in der Datei; das Bestehen beweist es aber indirekt. Restschwäche: undokumentierte Vorbedingung und der Klassenlauf am Montag prüft nur `1/3`. Nächstbester Beleg laut Spec: `testWeekWithThreeFulfilledDaysIsReached` und `testTimesTwoReachedAfterTwoDaysThreeNot` stehen in `test-run-output.txt:3022` und `:3032` sowie `qa-gate-run.txt:3023` und `:3033` als `passed`. F001 daher LOW (Dokumentation), AC-S0-11 PROVEN.
- F002: Kriterium lautet „10 von 10 ohne Wiederholung“. `green-ac16-10x.txt`: `Executed 10 tests, with 0 failures`, und `red-ac16-messung.txt` ebenfalls 10/10, zusammen 20 von 20 ohne `-retest`. Das Kriterium ist wörtlich erfüllt; die Aussage „nicht nachstellbar, Test unverändert“ ist ehrlich und gedeckt. Offen bleibt nur, dass die frühere Wackelei nicht erklärt ist; das ist Hinweis, kein Verstoß. F002 LOW.
- F005: Auskunft des Koordinators (Skript filtert `Executed`-Zeilen) deckt sich mit dem Dateiinhalt (23 `passed`, `** TEST SUCCEEDED **`). LOW.
**Implementierer:**

## Befunde

- **F001** | LOW | edge_case | AC-S0-11 am heutigen Montag nur mit einem Tag belegt; der Zweig `d > 0` in `seedEnd` wurde in keinem protokollierten Lauf ausgeführt; Messung „`AppleFirstWeekday` wird nicht übernommen“ ohne Protokoll. Evidence: `KarteWocheUITests.producibleDays` = `min(wanted, todayIndex()+1)`, `green-s0-11-drei-tage.txt` grün bei k=1; Meditationstimer_iOSApp.swift:182. Remediation: Messprotokoll (Startargument gesetzt, Wochenstand) ablegen und den Test an einem Tag mit ≥ 3 herstellbaren Tagen (ab Mittwoch bei Wochenbeginn Montag) laufen lassen und protokollieren.
- **F002** | LOW | spec_violation | AC-S0-6: 10/10 ohne Wiederholung, aber schon vor jeder Änderung (`red-ac16-messung.txt`); kein Fehlerbeleg, `AtemSectionsUITests.swift` ohne Diff. Entscheidung 12 verlangt Ursache oder ausdrückliche Aussage. Remediation: im Abschluss sagen „Wackeln nicht nachstellbar, Test unverändert“ und die Last-Bedingung (parallele Läufe) nennen.
- **F003** | LOW | edge_case | Parsing parallel: `compactMap` (Minuten) gegen `map` (Tage), leere Segmente verschwinden. Meditationstimer_iOSApp.swift:164.
- **F004** | LOW | edge_case | Dienst: Vergleich vor Feldprüfung, nicht-String-`type` wird als „ohne Antwort“ gemeldet (write-tools.ts:221); App-Test prüft Ausweg nicht.
- **F005** | LOW | anti_pattern | Beleg-Logs der Kartenläufe ohne `Executed N`-Zeile und uncommitted.
- **F006** | LOW | edge_case | Kein Test für den Abschrift-Fall (Vergleich entfällt).

## Code-Verweise (aus der Tabelle des Dialogs, im Zeilenformat des Werkzeugs)

Code reference: server/src/write-tools.ts:221
Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:182
Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:51
Code reference: Contracts/validator/src/index.ts:237
Code reference: Contracts/validator/src/messages.ts:164
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:288
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:164

## Herkunft der Vorbedingungen

Bestehender Stand: Gewohnheiten aus `tracker_create` (S6/S9-Paare) im Dienst-Test, Tracker aus `cardDelivery(CardTestSupport.schlafCheck)` im Unit-Test (echter `ClaudeStore.apply`-Weg). UI-Seed nutzt echte Health-Einträge über `logWorkout`. Kein gesetzter Zustand außer dem Seed.

## Verdict
**VERIFIED**

Alle 15 Kriterien belegt; keine CRITICAL-, HIGH- oder MEDIUM-Befunde. Offen sind nur LOW-Hinweise (F001 bis F006: Dokumentation der Simulator-Einstellung, Wackelursache von `test_AC16_163` ungeklärt, DEBUG-Parsing, Randfälle).

## Geprüfte Dateien

- sha256:3a018a1d783a54f61439882148bcef6bbc5517f14a07f46a12a5e44c148cc32b  Contracts/validator/src/index.ts
- sha256:6c3db713a323159e59f40cbf3d64c33b7c2b7be18fb148b5c091c091002976f0  Contracts/validator/src/messages.ts
- sha256:df35fba1d357e68d0f25f6a19ac43531f797011bd8c60d2cd78b4a24ecf757b5  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:31ae522a59b2e0e9fee28612b8b6c30fad36f5e7e5231cba691a21c7a2bc5104  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:88780b5b16964a79649a3fa638c63a1e6bd24127d0e383a4bbbccd327f0c7ed6  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:938b2f1fc130765e7af2c53b8f39bf66860c4219723363ced8ded222322d177d  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:b9ae9f6d2a219e37ac79006d69a07e70a75a9ba9bff6b59d6c39985975e6ba7a  server/src/write-tools.ts

## Prüfbasis

- base: 6635a1995c0f7aa8c71ded6459552f8c20b1dca8
- blob:0993fd46a58f6a545f4d3d550942de7d4ede3c83  Contracts/validator/src/index.ts
- blob:487c87d1c2f08057698a184e3553dba693843232  Contracts/validator/src/messages.ts
- blob:a0aa60fcd44aa16064430a2bd16bf38490f409ab  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:117d477bdb03e8cc891f571e460c3d52fe9fdf6a  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:3655254f8462ed7db4eb67db099c75e6de31979f  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:29bb5c9053d684932bac06d31d875e7935cd824b  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:ac67578e7a3b4db181a1a711cfb1b18ff22cb2f1  server/src/write-tools.ts
- fp:3e678a53a37095793143d17ec0ac867ec4d2ed682aae9dc5968052beb5b753c5  Contracts/validator/src/index.ts
- fp:1cbb530670dc9dcc68c22efc288cc2c3de9192340ddfaa29384dd238902c1bb1  Contracts/validator/src/messages.ts
- fp:5e0392e834f07a59a1a480f941be100552c3e1462356c7ef2711f4fd29584b40  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:915321efb2aefbc0862061e37b7e8f25901a23063ced1905ba36b365a03db0ad  Meditationstimer iOS/Models/ClaudeStore.swift
- fp:b0f4d11ead997c7d9a72d5c1ca51869deabe87f0036ac87dfe0521825370562f  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:65bb97a933c52847be91c0b94fdffc1d1ee8a394c77eab7215265afa4518e4ec  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:05d724d254764310f41e64688c4e5751898abe58047ecf5b40e119729588712f  server/src/write-tools.ts
