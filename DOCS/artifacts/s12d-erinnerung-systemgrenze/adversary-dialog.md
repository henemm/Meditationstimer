# Adversary Dialog — s12d-erinnerung-systemgrenze
Spec: DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md
Datum: 2026-12-08

## Checkliste
- [x] **AC-1 (Systemgrenze):** PROVEN (mit F002/F003)
- [x] **AC-2 (Aussagen stimmen mit dem Code):** PROVEN (mit F004)
- [x] **AC-3 (Abschluss belegt):** PROVEN, Belege D1-D14 möglich (Belegplan der Spec; F005)
- [x] **AC-4 (Bestand bleibt grün):** PROVEN (mit F006)

## Dialog

### Runde 1
**Adversary:** Unit-Lauf (ReminderCapTests + ReminderLeiterTests) selbst gefahren: 20 Tests, 0 Fehler, Ausgabe in test-run-output.txt.
Code gelesen: cappedRequests (Sortierschlüssel nächste Auslösung, wiederholend 0 vor einmalig 1, Eingabeindex), nextDate nil -> distantFuture (fällt zuerst weg), Ausgabe in Eingabereihenfolge, unter Budget unverändert. scheduleNotifications kappt nach expandedRequests, `planned` für identifiersToRemove stammt aus den gekappten Anfragen, lastPlannedRequests bleibt ungekappt.
Angriffe: (a) Zeitumstellung: nextDate mit .nextTime in der Lücke 02:xx liefert gültigen Zeitpunkt, keine Abstürze; Ordnung nur Reihenfolge, keine Doppelten (testNoDuplicate*, testDst* grün). (b) nextDate nil: distantFuture, ordnet ans Ende, deterministisch. (c) >60 wiederholende: nächste 60 Auslösungen bleiben, ferne Wochentage entfallen ganz (nicht nur Leiter).
**Implementierer:** (keine Isolation, nicht befragt).

### Runde 2
**Adversary:** Nachgefasst: UI-Test testSixClaudePlusOwnDailyStayWithinSystemLimit nutzt own = 4; zehn eigene nur Unit (testSixClaudePlusTenOwnDailyAllDoneCappedTo60). Dritter Prüfpunkt (iii) des UI-Tests ist hier trivial erfüllt, weil Kappung alle Leiterstufen entfernt (`missing.isEmpty || ladder.isEmpty`). Lieferformat nennt nicht, dass bei > 60 wiederholenden Anfragen ganze ferne Wochentage ausfallen. Debug-Seed: idempotent (feste UUIDs, entfernt Überzählige), nur #if DEBUG und nur mit Startargument; Neuanlage mit n=0 schreibt bei unlesbarem Altbestand `[]` (nur DEBUG). Funktionen <= 50 Zeilen, App-Diff +45/-1; Info.plist/xcstrings ohne Diff; keine sichtbaren Texte (Titel "Eigene i" nur DEBUG).
**Implementierer:** (nicht befragt).

## Findings

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:558
  Description: cappedRequests liefert bei nextDate == nil .distantFuture; solche Anfragen entfallen als erste, ohne Log. Deterministisch, kein Fehler.
  Spec requirement: AC-1 — feste Vorrangregel
  Conflict: keiner (Hinweis), Zeitumstellung getestet (testDstMarch/October grün)
  Remediation: keine nötig

Finding:
  ID: F002
  Severity: MEDIUM
  Category: edge_case
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:558
  Description: Bei mehr als 60 wiederholenden Anfragen (z. B. 9+ tägliche, nicht erledigt = 63) behalten nur die zeitlich nächsten 60 ihren Platz; ferne Wochentage fallen komplett weg, wiederholende Erinnerungen laufen ohne App-Öffnen nach wenigen Tagen aus. Anders als bei Leiterstufen gibt es keinen Hinweis im Vertrag, dass auch wiederholende Anfragen ausfallen (lieferformat.md:184 sagt nur "der Rest entfällt bis zum nächsten Planen", nennt Wochentage nicht).
  Spec requirement: AC-1/AC-2 — Vorrangregel und Aussagen nennen Grenzen wie im Code
  Conflict: Verhalten ist beabsichtigt (Spec Zeile 93), aber im Vertrag nicht ausdrücklich für wiederholende; Test ReminderLeiterTests deckt nur Anzahl <= 60, nicht ausdrücklich den Wegfall ferner Wochentage bei > 60 Wiederholenden.
  Remediation: Satz im Vertrag und Unit-Test "13 tägliche: nur nächste 60, ferne Wochentage fehlen"; Verbleib als bewusste Grenze benennen.

Finding:
  ID: F003
  Severity: MEDIUM
  Category: spec_violation
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:93
  Description: Der UI-Test deckt über den echten Weg (seed-own-reminders, Diagnose) nur vier eigene ab; zehn eigene nur als Unit (testSixClaudePlusTenOwnDailyAllDoneCappedTo60). AC-1 verlangt "vier bzw. zehn eigene" mit echter Planung; die Spec nennt Unit für zehn als weiteres Beispiel (D1). Zudem ist Prüfpunkt (iii) des UI-Tests bei Kappung trivial (ladder leer).
  Spec requirement: AC-1 — "Der Test zählt die tatsächlich übergebenen Anfragen (echte Planung über die Diagnose, nicht nur die Rechenfunktion)" für vier bzw. zehn eigene
  Conflict: zehn eigene sind nicht über `reminder.diag.pending` belegt; der Seed (UITEST_OWN_REMINDERS=n) könnte es, ein Parameter genügt.
  Remediation: UI-Test auf own in [4, 10] parametrisieren (zweiter Test oder Schleife) oder Lücke im Abschlusskommentar ehrlich nennen; Zahl 10 ändert nur das Seed-n.

Finding:
  ID: F004
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:93
  Description: Seed schreibt bei nicht decodierbarem Altbestand nach `?? []` eine leere Liste zurück (überschreibt Daten); nur DEBUG und nur mit Startargument, UUID-Präfix-Filter verhindert Löschen echter Daten bei lesbarem Bestand.
  Spec requirement: Entscheidung 7 — idempotent, nur DEBUG
  Conflict: Randfall, kein Produktionsrisiko
  Remediation: bei Decode-Fehler abbrechen statt überschreiben

Finding:
  ID: F005
  Severity: LOW
  Category: anti_pattern
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:423
  Description: Belege green-targeted.txt und green-ui.txt enthalten keine Zeile "Executed N tests"; Bestandsregel verlangt N >= 1. Gezählt werden nur einzelne "passed"-Zeilen (UI: Einzeltest 201 s passed). Eigener Lauf (test-run-output.txt) belegt 20 passed, 0 failed.
  Spec requirement: AC-4/D11 — "Executed N tests" N >= 1
  Conflict: formal fehlt die Summenzeile
  Remediation: im Abschlusskommentar die Testzahlen aus der Protokolldatei zitieren

Finding:
  ID: F006
  Severity: LOW
  Category: regression
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:44
  Description: Seed-Aufruf im init vor loadReminders (DEBUG); die Engine wird von mehreren Instanzen in Unit-Tests erzeugt, aber ohne Startargument ein No-op; Release enthält den Code nicht (#if DEBUG). Keine Regression gefunden; UI-Test-Teardown (UITEST_OWN_REMINDERS=0) räumt auf.
  Spec requirement: AC-4 — keine Doppelten, kein verwaister Rest
  Conflict: keiner
  Remediation: keine

## Confirmations

Confirmation:
  AC: AC-1
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:558
  Evidence: cappedRequests kappt auf 60 nach (nächste Auslösung, wiederholend vor einmalig, Eingabeindex), unter Budget unverändert; Tests ReminderCapTests und ReminderLeiterTests (20, 0 Fehler) belegen es; Zeile 418 lastPlannedRequests ungekappt, Zeile 423 lastScheduledRequests gekappt, planned für identifiersToRemove aus gekappter Liste (testIdentifiersToRemoveDropsCappedIdentifiers).
  Status: CONFIRMED

Confirmation:
  AC: AC-2
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:418
  Evidence: Spec #243 Punkt 4/8 und lieferformat.md:184 nennen Budget 60 als Sicherheitsabstand, Kappung und "Ohne Öffnen der App endet die Planung ... höchstens 52 Wochen"; stimmt mit Code (Budget 60, maxWeeks 52). Lücke F002.
  Status: CONFIRMED

Confirmation:
  AC: AC-3
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:93
  Evidence: D1/D4 belegbar über UI-Test (green-ui: passed) mit Altbestand-Seed, D8 über identifiersToRemove-Test, D2/D10 vorhandene Dateien; F003 als Lücke zu D1 für zehn.
  Status: CONFIRMED

Confirmation:
  AC: AC-4
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:44
  Evidence: testNoDuplicateIdentifiers, testNoDuplicateFireDatePerReminderAndDay, testEngineSchedules..., DST-Tests, testKFormula grün im eigenen Lauf; DEBUG-only Seed, keine plist/xcstrings-Diffs (git diff --stat).
  Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`).

## Verdict

**VERIFIED**

Tests: 20 passed, 0 failed (eigener Lauf), UI-Beleg green-ui.txt 1 passed. Zwei MEDIUM-Befunde (F002 Vertrag/Test für > 60 Wiederholende, F003 zehn eigene nur Unit) sind Nachbesserungen, kein Bruch der Spec.

## Geprüfte Dateien

- sha256:9e1a5cb7aab755c8344cec28ded382d86b7fb0285600edc64a87202fe73101f2  Meditationstimer iOS/SmartReminderEngine.swift

## Prüfbasis

- base: c5148fb88fd7efa200bbd40d15e75fd76e258ac7
- blob:0260905718c3cfa48807b4397059b2915def23fc  Meditationstimer iOS/SmartReminderEngine.swift
- fp:5e83aa0bcc19aa5f3658b317335b7f0a2a20b307ec93dc09f69e8cd16293e7aa  Meditationstimer iOS/SmartReminderEngine.swift

## Nachtrag Orchestrator (2026-12-09): Verbleib der Befunde

- F003 (MEDIUM) behoben: UI-Test `testSixClaudePlusTenOwnDailyStayWithinSystemLimit` (zehn eigene, echte Planung) und Prüfpunkt (iv) „keine fehlende wiederholende Zeile löst früher aus als eine vorhandene“; beide UI-Tests passed (green-ui-testSixClaudePlus*.txt), Commit 02b091b.
- F002 (MEDIUM) behoben: Vertrag `lieferformat.md` nennt den Wegfall ferner Wochentage (Commit fedb226); Unit `testCapOverSixtyRepeatingDropsFarthestWeekdays` passed (green-cap-zusatz.txt).
- F001, F004, F005, F006 (LOW): Verbleib im Abschlusskommentar des Issues #246.

## Geprüfte Dateien

- sha256:9e1a5cb7aab755c8344cec28ded382d86b7fb0285600edc64a87202fe73101f2  Meditationstimer iOS/SmartReminderEngine.swift

## Prüfbasis

- base: c5148fb88fd7efa200bbd40d15e75fd76e258ac7
- blob:0260905718c3cfa48807b4397059b2915def23fc  Meditationstimer iOS/SmartReminderEngine.swift
- fp:5e83aa0bcc19aa5f3658b317335b7f0a2a20b307ec93dc09f69e8cd16293e7aa  Meditationstimer iOS/SmartReminderEngine.swift
