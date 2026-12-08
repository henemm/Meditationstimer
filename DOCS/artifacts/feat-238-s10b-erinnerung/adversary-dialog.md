# Adversary Dialog — feat-238-s10b-erinnerung
Spec: DOCS/specs/features/feature-238-s10b-erinnerung.md
Datum: 2026-12-07 22:30

## Checkliste
- [x] **AC-1 (Folgewoche, Lieferprobe):** PROVEN — ReminderFolgewocheTests 10/10 (feste Uhr: Sonntag, Jahresende, Sommerzeit, gleiche Kennung), UI testDoneTodayKeepsSameWeekdayNextWeek grün.
- [x] **AC-2 (Auslöser):** PROVEN — Engine-Tests didBecomeActive/significantTimeChange/NSCalendarDayChanged, testReplanIsIdempotentKeepsIdentifiers, testCancelMatchingKeepsNextWeek, neu testCancelMatchingTomorrowInWindowSkipsTomorrow (F1).
- [x] **AC-3 (Ändern wirkt):** PROVEN — UI testItemUpdateChangesRealPendingRequest grün.
- [x] **AC-4 (Kette, D2):** PROVEN — Server vertrag.test.ts „s10b pairs“, reminder-s10.test.ts; test-238-umfang.sh ohne handgeschriebenes JSON. Einschränkung F4 (LOW).
- [x] **AC-5 (Editor):** PROVEN — ReminderEditorTests 3/3, testChangeKindInEditorDropsOldTarget.
- [x] **AC-6 (Mitternacht):** PROVEN statisch (kein XCTSkip); Prüfgrenze Q2: zwischen 23:30 und 24:00 prüft die UI-Probe die Folgewoche nicht, Unit belegt sie zeitunabhängig.
- [ ] **AC-7 (Abschluss, D1 bis D14):** offen, Phase 7 (/60-validate) — NACHGELAGERT
- [x] **AC-8 (Sprache und Suche):** PROVEN für die neuen Kennungen; Einschränkung F3 (LOW): Löschen/Abbrechen weiter über zweisprachiges `label IN`.

## Dialog

### Runde 1
**Adversary:** Verdict vorläufig BROKEN. F1 HIGH (regression): `cancelMatching*` legt `cancelledUntil = nextTrigger` im 24-h-Fenster an; `plannedRequests` wertete den Storno nur bei `occ` am selben Kalendertag, eine Auslösung morgen früh feuerte trotz Storno. F2 MEDIUM: Unit-Tests melden echte Mitteilungen über `UNUserNotificationCenter.current()` an. F3 LOW: zweisprachige Textsuche `label IN` für Löschen/Abbrechen. F4 LOW: `probe()` passt die `delivery` im Test an. Fragen Q1–Q6.
Teständerung GREEN (Bearbeiten-Knopf in derselben Zeile wie `atem.row.<name>.info`) geprüft: schwächt die Aussage nicht ab, Info- und Bearbeiten-Knopf stehen im selben HStack.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:230
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:374
Code reference: LeanHealthTimerUITests/ReminderLieferungUITests.swift:638
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:399

**Implementierer:** F1 behoben: `stopped` bildet Wochentag auf spätestes `cancelledUntil > now` ab; Einmal-Anfrage, wenn `occ <= stopped[day]`, auf `occ + 7 Tage`. Neuer roter Test `testCancelMatchingTomorrowInWindowSkipsTomorrow` (RED belegt: test-red-unit-f1.txt), Testdaten auf 9 h Rückblick korrigiert, weil 22:30 bei 8 h vor dem Fenster (23:00) liegt. Unit 1110 Tests, 0 Fehler, 1 übersprungen; UI ReminderLieferungUITests 20/20, ReminderTapUITests 9/9 ohne Wiederholung. Q2: Prüfgrenze nach 23:30. Q3/F2: bekannte Einschränkung. Q4: Tracker-Quelle setzt Art fest auf `.mindfulness`. Q5: nur erster Wert, Doku in CLAUDE.md in Phase 7. Q6: datengetriebenes `t.skip` in vertrag.test.ts seit #215.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:476
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:484
Code reference: LeanHealthTimerTests/SmartReminderEngineTests.swift:917

### Runde 2
**Adversary:** F1 behoben und durch Test belegt; `cancelledUntil` und `occ` entstehen über dieselbe `nextDate`-Berechnung, Gleichheit trifft exakt. Q2–Q6 akzeptiert. F2 MEDIUM, F3/F4 LOW bleiben als Prüfgrenze im Abschlussbericht. AC-1 bis AC-6, AC-8, F008 PROVEN; AC-7 offen für Phase 7.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:470
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:499
Code reference: Meditationstimer iOS/SmartRemindersView.swift:549
Code reference: Meditationstimer iOS/SmartRemindersView.swift:578
Code reference: Meditationstimer iOS/SmartRemindersView.swift:611
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:163
Code reference: server/src/write-tools.ts:109
Code reference: LeanHealthTimerUITests/ReminderLieferungUITests.swift:373

**Implementierer:** Einverstanden; F2, F3, F4 und die Prüfgrenze Q2 gehen in den Abschlusskommentar (AC-7), Q5 in CLAUDE.md.

## Herkunft der Vorbedingungen

- Uhrzeit und Wochentag: feste `TestClock` in Unit-Tests; UI-Probe relativ zur Laufzeit (`probe()`).
- Erledigt-Sitzung: `uitest-seed-session` mit `UITEST_SEED_ITEM` (echter Schreibweg), Lieferung per `uitest-claude-apply` aus `Contracts/deliveries/vertrag/`.

## Findings

| ID | Severity | Kategorie | Stand |
|----|----------|-----------|-------|
| F1 | HIGH | regression | behoben (Code + Test) |
| F2 | MEDIUM | edge_case | akzeptiert, Abschlussbericht |
| F3 | LOW | spec_violation | Prüfgrenze, Abschlussbericht |
| F4 | LOW | spec_violation | Prüfgrenze, Abschlussbericht |

## Verdict

**VERIFIED**

Der einzige HIGH-Befund ist behoben und durch einen eigenen Test belegt; Unit (1110, 0 Fehler) und Server (997/998, 0 Fehler) grün. Verbleibende Befunde betreffen Testumfeld und Formulierung, kein Produktverhalten.

## Geprüfte Dateien

- sha256:92c2c21c359c8961f97fc9cfd0eec89ac01f5095ba01441f3fe914e3ec08d5f1  LeanHealthTimerTests/SmartReminderEngineTests.swift
- sha256:bdbad36d701c0d66fb6ccb318ae352daca1b560b71ca518dcb4152b01a12daaf  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- sha256:b9f65daae1a63424e904010f009b1524df824411850378e5564b6983f5ffaf72  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:32b1730061aee8d44828f8ecc125580b886032d2d423c10af80c2479bea04662  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:284ed37f2e374e4b50e0eb37a9a92dd3b17fd8999374ce297867cf6616539d12  Meditationstimer iOS/SmartRemindersView.swift
- sha256:502b1970ad4743f2f54949a77734f551e20fee97cd266063cfaf3093dde26fd5  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:1006aaa2a1bb1b75f658fa9d2f06fb5b72bb1adc1cb9ea381a0c13a5f67ef937  server/src/write-tools.ts

## Prüfbasis

- base: 6b8106cdfb203fb5789ce069dae9eaebe5eadc32
- blob:2bbd25fdfc9d0963f6841db3546a916e1a5b79fb  LeanHealthTimerTests/SmartReminderEngineTests.swift
- blob:46ec16afcdb167f9aad16ec935efedaf6c7411ad  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- blob:8ff9e8a9c3810675b115603bfa6bdd8f6b6e6ee7  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:5b8052ec0c3c6bbfd6b2ac987425be9ebf40e392  Meditationstimer iOS/SmartReminderEngine.swift
- blob:cb727479a6326a96abd0e1201f1509f425587e9d  Meditationstimer iOS/SmartRemindersView.swift
- blob:50c69bc1e51eb28d22816c54c629be8d3a02db42  Meditationstimer iOS/Tabs/AtemView.swift
- blob:432a96ddcb19f64b820a15c21f0a287a85f9b883  server/src/write-tools.ts
- fp:541e9bff6f3983acc98a94eb093f848cb3f5442a9e9d5f43240c167daf97ff20  LeanHealthTimerTests/SmartReminderEngineTests.swift
- fp:0c07411e3a8c5516e029569ab3457fd84a8fdb799dd053126505862da0d843f3  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- fp:9c04b96d64f9e61db4f77f463fccf20769dc20dd577b6a6515a0e7624f0bcc1e  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:46a1102161920932e4d0b403566bc04d754fd4a71a9ee87accdd7611cedeb5f0  Meditationstimer iOS/SmartReminderEngine.swift
- fp:cf78d9adce5a37422de451541049c2496326671bebd5e66a9338eefc2672ea23  Meditationstimer iOS/SmartRemindersView.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Tabs/AtemView.swift
- fp:9cad565e6416f6f8cebca0ef84448929546ba49567ee74c45fa54f391eab3579  server/src/write-tools.ts

## Geprüfte Dateien

- sha256:92c2c21c359c8961f97fc9cfd0eec89ac01f5095ba01441f3fe914e3ec08d5f1  LeanHealthTimerTests/SmartReminderEngineTests.swift
- sha256:bdbad36d701c0d66fb6ccb318ae352daca1b560b71ca518dcb4152b01a12daaf  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- sha256:b9f65daae1a63424e904010f009b1524df824411850378e5564b6983f5ffaf72  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:32b1730061aee8d44828f8ecc125580b886032d2d423c10af80c2479bea04662  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:284ed37f2e374e4b50e0eb37a9a92dd3b17fd8999374ce297867cf6616539d12  Meditationstimer iOS/SmartRemindersView.swift
- sha256:502b1970ad4743f2f54949a77734f551e20fee97cd266063cfaf3093dde26fd5  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:1006aaa2a1bb1b75f658fa9d2f06fb5b72bb1adc1cb9ea381a0c13a5f67ef937  server/src/write-tools.ts

## Prüfbasis

- base: 6b8106cdfb203fb5789ce069dae9eaebe5eadc32
- blob:2bbd25fdfc9d0963f6841db3546a916e1a5b79fb  LeanHealthTimerTests/SmartReminderEngineTests.swift
- blob:46ec16afcdb167f9aad16ec935efedaf6c7411ad  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- blob:8ff9e8a9c3810675b115603bfa6bdd8f6b6e6ee7  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:5b8052ec0c3c6bbfd6b2ac987425be9ebf40e392  Meditationstimer iOS/SmartReminderEngine.swift
- blob:cb727479a6326a96abd0e1201f1509f425587e9d  Meditationstimer iOS/SmartRemindersView.swift
- blob:50c69bc1e51eb28d22816c54c629be8d3a02db42  Meditationstimer iOS/Tabs/AtemView.swift
- blob:432a96ddcb19f64b820a15c21f0a287a85f9b883  server/src/write-tools.ts
- fp:541e9bff6f3983acc98a94eb093f848cb3f5442a9e9d5f43240c167daf97ff20  LeanHealthTimerTests/SmartReminderEngineTests.swift
- fp:0c07411e3a8c5516e029569ab3457fd84a8fdb799dd053126505862da0d843f3  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- fp:9c04b96d64f9e61db4f77f463fccf20769dc20dd577b6a6515a0e7624f0bcc1e  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:46a1102161920932e4d0b403566bc04d754fd4a71a9ee87accdd7611cedeb5f0  Meditationstimer iOS/SmartReminderEngine.swift
- fp:cf78d9adce5a37422de451541049c2496326671bebd5e66a9338eefc2672ea23  Meditationstimer iOS/SmartRemindersView.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Tabs/AtemView.swift
- fp:9cad565e6416f6f8cebca0ef84448929546ba49567ee74c45fa54f391eab3579  server/src/write-tools.ts

## Geprüfte Dateien

- sha256:92c2c21c359c8961f97fc9cfd0eec89ac01f5095ba01441f3fe914e3ec08d5f1  LeanHealthTimerTests/SmartReminderEngineTests.swift
- sha256:bdbad36d701c0d66fb6ccb318ae352daca1b560b71ca518dcb4152b01a12daaf  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- sha256:b9f65daae1a63424e904010f009b1524df824411850378e5564b6983f5ffaf72  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:32b1730061aee8d44828f8ecc125580b886032d2d423c10af80c2479bea04662  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:284ed37f2e374e4b50e0eb37a9a92dd3b17fd8999374ce297867cf6616539d12  Meditationstimer iOS/SmartRemindersView.swift
- sha256:502b1970ad4743f2f54949a77734f551e20fee97cd266063cfaf3093dde26fd5  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:1006aaa2a1bb1b75f658fa9d2f06fb5b72bb1adc1cb9ea381a0c13a5f67ef937  server/src/write-tools.ts

## Prüfbasis

- base: 6b8106cdfb203fb5789ce069dae9eaebe5eadc32
- blob:2bbd25fdfc9d0963f6841db3546a916e1a5b79fb  LeanHealthTimerTests/SmartReminderEngineTests.swift
- blob:46ec16afcdb167f9aad16ec935efedaf6c7411ad  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- blob:8ff9e8a9c3810675b115603bfa6bdd8f6b6e6ee7  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:5b8052ec0c3c6bbfd6b2ac987425be9ebf40e392  Meditationstimer iOS/SmartReminderEngine.swift
- blob:cb727479a6326a96abd0e1201f1509f425587e9d  Meditationstimer iOS/SmartRemindersView.swift
- blob:50c69bc1e51eb28d22816c54c629be8d3a02db42  Meditationstimer iOS/Tabs/AtemView.swift
- blob:432a96ddcb19f64b820a15c21f0a287a85f9b883  server/src/write-tools.ts
- fp:541e9bff6f3983acc98a94eb093f848cb3f5442a9e9d5f43240c167daf97ff20  LeanHealthTimerTests/SmartReminderEngineTests.swift
- fp:0c07411e3a8c5516e029569ab3457fd84a8fdb799dd053126505862da0d843f3  LeanHealthTimerUITests/ReminderLieferungUITests.swift
- fp:9c04b96d64f9e61db4f77f463fccf20769dc20dd577b6a6515a0e7624f0bcc1e  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:46a1102161920932e4d0b403566bc04d754fd4a71a9ee87accdd7611cedeb5f0  Meditationstimer iOS/SmartReminderEngine.swift
- fp:cf78d9adce5a37422de451541049c2496326671bebd5e66a9338eefc2672ea23  Meditationstimer iOS/SmartRemindersView.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Tabs/AtemView.swift
- fp:9cad565e6416f6f8cebca0ef84448929546ba49567ee74c45fa54f391eab3579  server/src/write-tools.ts
