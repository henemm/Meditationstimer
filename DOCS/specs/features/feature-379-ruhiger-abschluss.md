---
entity_id: feature-379-ruhiger-abschluss
type: feature
created: 2026-12-27
updated: 2026-12-27
status: draft
workflow: feat-379-ruhiger-abschluss
issue: 379
parent_issue: 63
epic: 44
risk: medium
parent: DOCS/specs/features/feature-155-heute-karte.md
affected_files:
  - Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
  - Meditationstimer iOS/Localizable.xcstrings
  - DOCS/specs/features/feature-155-heute-karte.md
  - LeanHealthTimerTests/ChallengeTodayStateTests.swift
  - LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
---

# Impuls-Challenge: ruhiger Abschluss am letzten Tag (#379)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Heute endet eine Impuls-Challenge ohne Rückmeldung am letzten Tag; der ruhige Abschluss („Die N Tage sind vorbei …“) erscheint erst am Tag danach, ohne Zahl. Neu: Sobald der letzte Tag erledigt ist, zeigt die Karte „Heute“ groß „7 von 7 Tagen – geschafft“ und behält es am Folgetag. Waren nicht alle Tage erledigt, steht ohne Wertung „5 von 7 Tagen“.

Was Henning merkt: Er schließt den letzten Tag ab und bekommt sofort einen ruhigen Abschluss mit der Zahl seiner Tage, statt erst am nächsten Tag einen Satz ohne Zahl.

**Von Claude lieferbar: ja.** Die Zahl kommt aus den App-Daten (`ChallengeProgress.dayList`); die Lieferung (Beschreibung) ändert sich nicht, bestehende Beispielpaare in `Contracts/deliveries/` genügen.

## Source

- PO-Wunsch 13.11.2026 (#63), Entscheidung „beides bauen“ und Variante A am 27.12.2026 (Issue-Kommentare #379).
- Bereich Gewohnheiten (ADR 0002), Baustein „Rückmeldung am Ende der Karte“. Echter Unterschied zum Bestehenden: Zahl der erledigten Tage und Abschluss schon am letzten Tag.
- Nicht dabei: neue Anlege-Oberfläche, Hinweis „von Claude“, Änderung der Lieferung, Kalender-Leiste und Tagesblatt, Schemawechsel, neue Schlüssel, Permissions, Audio.

## Alternativen

- **Variante B (verworfen, PO 27.12.2026):** Abschluss nur am Folgetag, Zahl im bisherigen Satz. Verfehlt den Wortlaut des Issues („am letzten Tag“).
- Lob oder Bewertung bei unvollständiger Zahl: verworfen, ADR 0002 „kein Leistungsdruck“.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Erweiterung der reinen Zustandsfunktion `ChallengeTodayState.items`.
- **Fortschreibung früherer Entscheidung:** `feature-155-heute-karte.md` (Abschluss genau einen Tag nach dem letzten Tag; „keine Zahl außer der Tageszahl, kein Lob, keine Wertung“) wird per PO-Entscheidung vom 27.12.2026 ersetzt: Abschluss am letzten Tag (erledigt) und am Folgetag, mit Zahl `x von y`, weiterhin ohne Lob und ohne Wertung. Die Spec 155 wird im selben Änderungssatz angepasst.

## Anforderungen

1. `ChallengeTodayItem` bekommt `doneDays: Int` = Anzahl Tage in `ChallengeProgress.dayList` mit Status `done` oder `madeUp` (Ziel-Tage und Verlängerung zählen wie dort).
2. Phase `closing` gilt (a) am letzten Tag (`!isFinished`, `day == totalDays`), sobald dieser Tag `done` oder `madeUp` ist, und (b) am Tag nach dem letzten Tag wie bisher. Am letzten Tag, solange er offen ist, bleibt die Phase `running` unverändert. Ab dem zweiten Tag nach dem letzten Tag: keine Karte.
3. Darstellung `closing`: große Zeile „<doneDays> von <totalDays> Tagen – geschafft“, wenn `doneDays == totalDays`, sonst „<doneDays> von <totalDays> Tagen“ (ohne „geschafft“, ohne Wertung). Darunter der bisherige Hinweis „Deine Notizen findest du an den einzelnen Tagen im Kalender.“ Kein Knopf.
4. Kennung `challengeClosingText` bleibt; `accessibilityValue` per `.testProbe` = `<doneDays>/<totalDays>`.
5. Neue Texte in `Localizable.xcstrings`, DE und EN (`extractionState: manual`, `state: translated`); der alte Satz „Die %lld Tage sind vorbei. …“ entfällt, der Kalender-Hinweis wird eigener Text.
6. Keine feste Textsuche in UI-Tests; Wortlaut nur über `UITestCatalog.text`.

## Acceptance Criteria

- **AC-1:** Ist der letzte Tag einer Challenge erledigt (`done` oder `madeUp`), liefert `ChallengeTodayState.items` für diesen Tag ein Element mit Phase `closing` und `doneDays` gleich der Zahl der erledigten Tage.
- **AC-2:** Ist der letzte Tag noch offen, bleibt die Phase `running` mit dem Knopf „Abschließen“; es erscheint kein Abschluss.
- **AC-3:** Am Tag nach dem letzten Tag liefert die Funktion weiter `closing` mit derselben Zahl; am zweiten Tag danach kein Element.
- **AC-4:** Bei lückenlos erledigten Tagen zeigt die Karte „7 von 7 Tagen – geschafft“ (Zahl aus den App-Daten, nicht fest).
- **AC-5:** Bei nicht allen erledigten Tagen zeigt die Karte „5 von 7 Tagen“ ohne „geschafft“ und ohne Wertung.
- **AC-6:** Ausgelassene und nachgeholte Tage zählen richtig (`madeUp` zählt, `skipped` und `open` nicht); bei Verlängerung und Stufen zählt der letzte Tag über die Summe als letzter Tag.
- **AC-7:** Der Text hat DE und EN; die UI-Tests prüfen ihn über `UITestCatalog.text` und nie über festen Text.
- **AC-8:** Im Simulator als Nutzer: nach „Abschließen“ am letzten Tag erscheint der Abschluss sofort auf der Karte, ohne Neustart (Kennung `challengeClosingText`, Wert `<x>/<y>`).
- **AC-9:** Spec 155 ist fortgeschrieben (Abschluss am letzten Tag und Folgetag, Zahl, weiterhin ohne Lob); Unit-Tests `testDayAfterLastDayIsClosing`/`testLastDayIsStillRunning` und UI-Test `testQuietClosingOneDayAfterLastDay` sind an die neue Regel angepasst.

## Tests (TDD, zuerst rot)

- Unit (`ChallengeTodayStateTests`): letzter Tag erledigt → `closing` mit 7/7; letzter Tag offen → `running`; teilweise → `closing` mit x von y; Folgetag `closing`; zweiter Tag danach nichts.
- UI (`ChallengeHeuteKarteUITests`): Abschluss am letzten Tag nach Abschließen (feste App-Uhr, `UITestCatalog.text`); Folgetag-Test angepasst.

## Nebenwirkungen

Geänderte Dateien siehe `affected_files`; keine neuen Berechtigungen, keine AppStorage-Schlüssel, keine Audio-Dateien, keine neuen Abhängigkeiten. Umfang < 60 Zeilen App-Code.

## Scope

- `ChallengeTodayCard.swift`: `doneDays`, Phasenregel `closing`, Darstellung (≈ 40–60 Zeilen).
- `Localizable.xcstrings`: zwei neue Texte DE/EN, ein Hinweistext.
- Spec 155 fortschreiben; Tests anpassen und ergänzen (Testcode zählt nicht zur Grenze).

## Test Plan

Siehe „Tests (TDD, zuerst rot)“: Unit-Tests für die Zustandsfunktion, UI-Tests auf fester App-Uhr (`FesteUhr.anwenden`) mit Start `uitest-reset-store`; Aufruf nur über `Scripts/run-uitests.sh Klasse/Methode`, Nachweis `Executed N tests` mit N ≥ 1.

## Definition of Done

Build grün, alle Unit- und UI-Tests grün, Abschluss im Simulator als Nutzer durchgespielt (AC-8), Spec 155 fortgeschrieben, Issue #379 aktualisiert.
