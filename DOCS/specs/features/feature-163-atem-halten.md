---
entity_id: feature-163-atem-halten
type: feature
created: 2026-12-02
updated: 2026-12-02
status: draft
workflow: feat-163-atem-halten
issue: 163
parent: epic-160-inhaltsmodell-umbau
---

# G3 Atem: Luft anhalten, bis du tippst (#163)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Eine Atemübung kann einen Abschnitt „Halten bis Tippen“ enthalten: Die Zeit läuft sichtbar hoch, ein Tipp auf den Ring beendet das Halten, die Übung geht weiter. Die gehaltene Zeit wird angezeigt und im Tagebuch der Einheit festgehalten. Sichtbar für Henning: Editor-Knopf „＋ Halten bis Tippen“ und die Haltenanzeige in der Sitzung.

## Source

- Kontext und Analyse (maßgeblich): `DOCS/context/feat-163-atem-halten.md` (Variante A gewählt)
- Entscheidung: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (neue Felder optional, Leser-Brücke, Golden-Tests)
- Vorgänger: `DOCS/specs/features/feature-162-atem-abschnitte.md` (Abschnitte, Cursor, Editor)
- Freigegebener Entwurf (PO 2026-12-02, Kommentar an Issue #163): Repo `DOCS/artifacts/feat-163-atem-halten/entwurf.html`. Gewählt: Halten endet per Tipp auf den Ring; Halten als letzter Schritt schließt die Übung sofort nach dem Tipp. Verworfen: „Weiter“-Knopf statt Tipp auf den Ring; 3-Sekunden-Ergebnisanzeige vor dem Schließen.

## Affected Files

- `Meditationstimer iOS/Models/FlowSpec.swift` (MODIFY: `FlowStep.untilTap`, Brücke)
- `Meditationstimer iOS/Tabs/AtemView.swift` (MODIFY: `BreathSection`, `Preset`, `PhaseProgressView`, `EditorView`, `liveActivityEndDate`)
- `Meditationstimer iOS/Models/SessionDiary.swift` (MODIFY: `holdSeconds`)
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY: neue Texte DE/EN)
- `LeanHealthTimerTests/BreathSectionsTests.swift`, `FlowSpecBridgeTests.swift`, Tagebuch- und Abschrift-Tests, `LeanHealthTimerUITests/AtemSectionsUITests.swift` (Testcode, zählt nicht zum Budget)

Nicht berührt: Watch, Widget, Shortcuts/AppIntents, Erinnerungen, `Contracts/`, `server/`, `ClaudeApply`, `ClaudeDelivery`, `TranscriptBuilder` (nur Test, kein Code), `ClaudeStore`.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| #162 Atem-Abschnitte (`BreathSection`, `FlowCursor`, Editor) | Voraussetzung | gemergt (PR #190) |
| #161 Ablauf-Modell (`FlowSpec`, Golden-Tests) | Voraussetzung | gemergt (PR #189) |
| #164 G4 atmender Kreis | baut später auf der Anzeige auf | offen |
| #169 G9 Sperrbildschirm mehrstufig | räumt die Live-Activity-Endzeit sauber auf | offen |
| G19/G20 Lieferformat v2 | erst dort kann Claude „bis Tippen“ liefern und Haltezeiten sehen | offen |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0001 (`DOCS/adr/0001-inhaltsmodell-grundformen.md`), Grundform „Ablauf“: neue Felder in gespeicherten Codables optional, Bestand über die Leser-Brücke unverändert, je Vorgabe ein Golden-Test. Keine neue ADR nötig.

## Scope

- App-Code: ca. 125 bis 150 Zeilen, höchstens 250, 4 App-Dateien (Stringkatalog zählt nicht als Logik). Jede Funktion unter 50 Zeilen.
- Schnitt-Reserve bei Überschreitung: Modell, Brücke, Abspieler, Tagebuch getrennt vom Editor. Die Zeilengrenze wird nie angehoben.

## Modell

- `BreathSection` bekommt `untilTap: Bool?` (letztes Feld, `nil` = normaler Abschnitt). Für einen Halte-Abschnitt sind `inhale`, `holdIn`, `exhale`, `holdOut` = 0 und `rounds` = 1. Altes JSON ohne Feld dekodiert unverändert (`decodeIfPresent`).
- `BreathSection.totalSeconds` = 0 bei Halte-Abschnitt (Dauer unbekannt, zählt nicht als feste Dauer); `patternString` = „Hold until tap“ (DE „Halten bis Tippen“).
- `Preset.withSections` behält auch einen einzelnen Halte-Abschnitt als `sections` (ein Halte-Abschnitt allein wird nicht zu flachen Feldern). `Preset.totalSeconds` summiert nur normale Abschnitte.
- `FlowStep.untilTap: Bool?` (`nil` = Feld wird nicht kodiert, damit bestehende Golden-Werte byte-gleich bleiben).
- `SessionDiaryEntry.holdSeconds: [Int]?` (optional; leere Liste wird als `nil` gespeichert; Werte auf mindestens 0 geklemmt). `SessionDiary.record(...)` bekommt den Parameter `holdSeconds` mit Standardwert `[]`. Altbestand im UserDefaults-JSON dekodiert unverändert; kein neuer Speicher-Schlüssel.

## Leser-Brücke und Abspieler

- `FlowSpec(AtemView.Preset)`: ein Halte-Abschnitt wird ein `FlowSection` mit einem Schritt `holdOut`, `seconds` 0, `untilTap: true`, `rounds` 1. Alle anderen Vorgaben byte-gleich zu heute.
- `FlowCursor` läuft Schritt → Runde → Abschnitt wie in #162; ein Tipp-Schritt hat keine Zeitgrenze.
- `PhaseProgressView.checkPhaseProgress` beendet einen Tipp-Schritt nie von selbst. Die Zeit läuft über das `phaseStart`-Datum; Hintergrund und Vordergrund beenden das Halten nicht.
- Tipp auf den Ring ruft `endHold()` und geht zum nächsten Schritt oder beendet die Übung. Fehltipp-Sperre: In der ersten Sekunde (ca. 1 s) nach Beginn des Haltens wird ein Tipp ignoriert.
- Klang: kein neuer Klang, keine neue Audiodatei. Zu Beginn des Haltens spielt der vorhandene Klang mit Suffix `outhold` des gewählten Klangthemas (wie jeder `holdOut`-Schritt heute). Der Tipp selbst löst keinen eigenen Klang aus; der folgende Schritt spielt seinen gewohnten Klang.
- Äußerer Ring und Sitzungsdauer: Der äußere Ring pausiert während des Haltens (die Haltezeit wird vom Fortschritt abgezogen) und läuft nach dem Tipp weiter. Die Sitzungsdauer im Editor enthält keine Haltezeit („≈ m:ss min + Halten“).
- Live Activity: `liveActivityEndDate(…, held:)` mit Standardwert 0 (bestehende Aufrufer unverändert). Während des Haltens ist die Endzeit nur eine Untergrenze; nach dem Tipp wird sie mit der gehaltenen Zeit neu gerechnet. Sauber erst mit G9 (#169).
- Tagebuch: `endSession` übergibt die gehaltenen Sekunden aller Halten dieser Sitzung (in Reihenfolge) an `SessionDiary().record(...)`.
- Ist das Halten der letzte Schritt, schließt die Übung sofort nach dem Tipp wie heute; die Zeit steht dann nur im Tagebuch.

## Freigegebene Oberfläche (wörtlich, PO 2026-12-02)

**Editor:** Unter „＋ Abschnitt hinzufügen“ steht die Zeile „＋ Halten bis Tippen“ (EN „＋ Hold until tap“). Die Abschnittszeile eines Halte-Abschnitts zeigt rechts „Halten bis Tippen“ (EN „Hold until tap“). Im aufgeklappten Detail hat der Halte-Abschnitt nur „Abschnitt entfernen“ (keine Räder). „Gesamtdauer“ zeigt bei Halte-Abschnitt „≈ m:ss min + Halten“ (EN „≈ m:ss min + hold“). Höchstens 5 Abschnitte inklusive Halte-Abschnitte; bei 5 entfallen beide Hinzufügen-Zeilen. „＋ Abschnitt hinzufügen“ kopiert den letzten normalen Abschnitt (nicht den Halte-Abschnitt).

**Sitzung:** Über den Ringen „Abschnitt n von m · Luft anhalten“ (EN „Section n of m · Hold your breath“). Ringmitte: „m:ss“ hochlaufend und darunter „Tippen zum Beenden“ (EN „Tap to finish“). Nach dem Tipp steht „Gehalten: m:ss“ (EN „Held: m:ss“) unter den Ringen bis zum Übungsende.

Neue Texte in `Localizable.xcstrings` (DE und EN, `extractionState: manual`, `state: translated`, sonst Großbuchstaben im Debug-Build): „＋ Halten bis Tippen“, „Halten bis Tippen“, „≈ %@ min + Halten“, „Luft anhalten“ (im Abschnittstext), „Tippen zum Beenden“, „Gehalten: %@“.

## Accessibility-Kennungen

| Element | Kennung |
|---|---|
| Zeile „＋ Halten bis Tippen“ | `atem.editor.addHold` |
| Halte-Abschnittszeile n | `atem.editor.section.<n>` (wie #162) |
| Ring / Tipp-Fläche beim Halten | `atem.session.holdTap` |
| Hochlaufende Zeit in der Ringmitte | `atem.session.holdTimer` |
| Text „Gehalten: m:ss“ | `atem.session.heldLabel` |
| Bestehend aus #162 | `atem.editor.addSection`, `atem.editor.totalDuration`, `atem.session.sectionLabel` |

## Expected Behavior

- Input: ein Preset mit mindestens einem Halte-Abschnitt (im Editor angelegt oder gespeichert); Tipp des Nutzers auf den Ring.
- Output: Haltenanzeige mit hochlaufender Zeit; nach dem Tipp weiter zum nächsten Abschnitt oder Übungsende; „Gehalten: m:ss“ sichtbar; Tagebucheintrag mit `holdSeconds`.
- Side effects: `SessionDiaryEntry.holdSeconds` (optional) neu; Live-Activity-Endzeit nach dem Tipp angepasst. Kein neuer Speicher-Schlüssel, keine Berechtigung, kein Audio. Claude-Abschrift (`TranscriptBuilder`) unverändert; Claude sieht Halte-Abschnitte und Haltezeiten erst mit G19/G20.

## Nicht enthalten

Atmender Kreis (G4, #164), Lieferformat v2 und Claude-Lieferung von „bis Tippen“ (G19/G20), mehrstufiger Sperrbildschirm (G9, #169), neue Klänge, mehrfache Wiederholung eines Halten-Musters über Abschnitte hinaus (bis 5 Abschnitte).

## Acceptance Criteria

- **AC-1 (Alt-JSON):** Given JSON eines Presets und Abschnitts ohne `untilTap`, When es dekodiert wird, Then ist `untilTap == nil` und alle Felder sind unverändert.
- **AC-2 (Rundreise):** Given ein Preset mit normalen Abschnitten und einem Halte-Abschnitt, When es kodiert und dekodiert wird, Then ist das Ergebnis gleich.
- **AC-3 (Dauer):** Given ein Preset mit Halte-Abschnitt, Then zählt der Halte-Abschnitt 0 zu `totalSeconds`; Presets ohne Halte-Abschnitt liefern unveränderte Werte.
- **AC-4 (Brücke):** Given ein Halte-Abschnitt, When `FlowSpec(preset)` gebildet wird, Then enthält der `FlowSection` genau einen Schritt `holdOut` mit `seconds` 0, `untilTap: true`, `rounds` 1. Die Golden-Tests aus #161 und #162 bleiben byte-gleich grün (`untilTap == nil` wird nicht kodiert).
- **AC-5 (Cursor):** Given ein Preset mit Halte-Abschnitt in der Mitte oder am Ende, Then liefert der Cursor den Tipp-Schritt genau einmal an der richtigen Stelle und danach den nächsten Abschnitt oder „fertig“.
- **AC-6 (Tipp-Schritt endet nie von selbst):** Given ein laufender Halte-Schritt, When beliebig viel Zeit vergeht oder die App in den Hintergrund und zurück wechselt, Then endet das Halten nicht, bis der Nutzer tippt; die angezeigte Zeit stimmt über das `phaseStart`-Datum.
- **AC-7 (Fehltipp-Sperre):** Given ein Tipp in der ersten Sekunde nach Beginn des Haltens, Then wird er ignoriert; ein Tipp danach beendet das Halten.
- **AC-8 (Anzeige):** Given der Halte-Schritt läuft, Then zeigt `atem.session.sectionLabel` „Abschnitt n von m · Luft anhalten“, die Ringmitte „m:ss“ hochlaufend plus „Tippen zum Beenden“; nach dem Tipp steht „Gehalten: m:ss“ (`atem.session.heldLabel`) bis zum Übungsende.
- **AC-9 (Letzter Schritt):** Given das Halten ist der letzte Schritt, When der Nutzer tippt, Then schließt die Übung sofort wie heute; es gibt keine zusätzliche Ergebnisanzeige.
- **AC-10 (Tagebuch):** Given eine Sitzung mit Halten, Then enthält der Tagebucheintrag `holdSeconds` mit der gehaltenen Zeit je Halten in Reihenfolge; ohne Halten ist `holdSeconds == nil`. Altbestand ohne Feld dekodiert unverändert.
- **AC-11 (Abschrift unverändert):** Given Tagebucheinträge mit und ohne `holdSeconds`, Then ist die Ausgabe von `TranscriptBuilder` für beide gleich zum bisherigen Format (kein `holdSeconds` in der Abschrift, Schema bleibt gültig).
- **AC-12 (Editor):** Given der Editor, When „＋ Halten bis Tippen“ (`atem.editor.addHold`) getippt wird, Then entsteht ein Halte-Abschnitt mit Zeile „Halten bis Tippen“, im Detail nur „Abschnitt entfernen“; „Gesamtdauer“ zeigt „≈ m:ss min + Halten“; höchstens 5 Abschnitte inklusive Halte-Abschnitte, bei 5 entfallen beide Hinzufügen-Zeilen; „＋ Abschnitt hinzufügen“ kopiert den letzten normalen Abschnitt.
- **AC-13 (Live Activity):** Given nach dem Tipp, Then wird die Endzeit mit `liveActivityEndDate(…, held:)` um die gehaltene Zeit neu gerechnet; bestehende Aufrufe mit Standardwert 0 liefern denselben Zeitpunkt wie heute.
- **AC-14 (Regression):** Alle bestehenden Unit-Tests und `test_breathingExercise_backgroundForeground_sessionStillRunning` bleiben grün.
- **AC-15 (Umfang):** Produktiv-Diff höchstens 250 Zeilen App-Code; keine neue Audiodatei.
- **AC-16 (Letzter Abschnitt bleibt, Nachtrag Adversary-Runde 1):** Given der Editor zeigt die Abschnittsliste, When nur noch ein Abschnitt übrig ist (auch ein einzelner Halte-Abschnitt), Then hat dessen Detail keinen Knopf „Abschnitt entfernen“; die Liste wird nie leer. Beispiel: neuer Atem, „＋ Halten bis Tippen“, Abschnitt 1 entfernen ⇒ Abschnitt „Halten bis Tippen“ bleibt, ohne „Abschnitt entfernen“; nach „Sichern“ und erneutem Öffnen steht genau dieser eine Halte-Abschnitt da.
- **AC-17 (Vorgaben-Karte bei Halte-Anfang, Nachtrag Adversary-Runde 1):** Given ein gespeichertes Preset, dessen erster Abschnitt ein Halte-Abschnitt ist, gefolgt von einem normalen Abschnitt 4-4-4-4 mit 5 Runden, Then zeigt die Vorgaben-Karte „4-4-4-4 · 5x · ≈ 1:20 min + Halten“ (Muster und Runden des ersten normalen Abschnitts, Dauer in derselben Formulierung wie „Gesamtdauer“ im Editor), nie „0-0-0-0“ oder „≈ 0 sec“. Ein Preset ohne normalen Abschnitt zeigt „Halten bis Tippen · 1x · ≈ 0:00 min + Halten“. Presets ohne Halte-Abschnitt zeigen unverändert dieselbe Zeile wie heute. Keine neuen Texte.

## Test Plan

Unit-Tests (XCTest, `@testable import Lean_Health_Timer`, deutsche `testXyz`-Namen) in `BreathSectionsTests`, `FlowSpecBridgeTests` und den Tagebuch-/Abschrifttests; Cursor und Haltezeit als reine, testbare Funktionen.

- [ ] Unit Test AC-1: Alt-JSON ohne `untilTap` ⇒ `nil`
- [ ] Unit Test AC-2: Rundreise mit Halte-Abschnitt
- [ ] Unit Test AC-3: `totalSeconds` mit Halte-Abschnitt; ohne Halten unverändert
- [ ] Unit Test AC-4: Brücke Halte-Abschnitt (Golden); bestehende Golden-Tests unverändert grün
- [ ] Unit Test AC-5: Cursor-Reihenfolge mit Halte-Abschnitt (Mitte, Ende)
- [ ] Unit Test AC-6/AC-7: Zeit aus `phaseStart`, Tipp-Schritt endet nie von selbst, Sperre ca. 1 s (als reine Funktion mit übergebener Uhrzeit)
- [ ] Unit Test AC-10: `holdSeconds` Rundreise, leer ⇒ `nil`, Altbestand dekodiert
- [ ] Unit Test AC-11: `TranscriptBuilder` gleiche Ausgabe mit und ohne `holdSeconds`
- [ ] Unit Test AC-13: `liveActivityEndDate` mit `held` 0 gleich heute, mit `held` verschoben
- [ ] UI Test AC-8, AC-9, AC-12 (`LeanHealthTimerUITests/AtemSectionsUITests.swift` oder neue Klasse, Start mit `enable-testing`): Atem-Vorgabe über die Plus-Karte anlegen, `atem.editor.addHold` tippen, Zeile „Halten bis Tippen“ prüfen, sichern; Sitzung starten; `atem.session.holdTimer` läuft hoch; nach der Sperre `atem.session.holdTap` tippen ⇒ `atem.session.heldLabel` („Gehalten:“) erscheint bzw. Übung schließt. Aufruf nur über `./Scripts/run-uitests.sh Klasse/testMethode`; gültig nur mit `Executed N tests`, N ≥ 1. Jeder Test unter einer Minute.
- [ ] UI Test AC-16: `AtemSectionsUITests/test_AC16_163_letzterAbschnittOhneEntfernen` (neuer Atem, Halten hinzufügen, Abschnitt 1 entfernen ⇒ verbliebener Halte-Abschnitt ohne „Abschnitt entfernen“; nach Sichern und erneutem Öffnen genau ein Halte-Abschnitt); Unit Test: `withSections([])` erzeugt kein Preset ohne Abschnitt
- [ ] UI Test AC-17: `AtemSectionsUITests/test_AC17_163_karteBeiHalteAnfangZeigtNormalesMuster` (Reihenfolge Halten, 4-4-4-4 ×5 ⇒ Karte „4-4-4-4 · 5x · ≈ 1:20 min + Halten“, kein „0-0-0-0“); Unit Tests `AtemView.Preset.cardSummary`: Halte-Anfang, ohne Halten unverändert, nur Halte-Abschnitt
- [ ] UI-Regression AC-14: `BackgroundMeditationUITests/test_breathingExercise_backgroundForeground_sessionStillRunning`
- [ ] Vollständige Unit-Suite grün

Zusätzlich nach der Umsetzung der übliche Durchlauf im Simulator als Nutzer: Übung mit Halte-Abschnitt anlegen, starten, Halten abwarten, tippen, Tagebuch prüfen (Screenshots).

## Alternativen

- (B) nur das letzte Halten eines normalen Abschnitts wird „bis Tippen“: verworfen, bei Runden > 1 unklar, Schalter in jedem Abschnitt, passt nicht zum Entwurf.
- (C) Abschnittsart als Enum `kind`: verworfen, Enum-Dekodierung braucht Rückfall, mehr Code für dieselbe Wirkung.
- „Weiter“-Knopf statt Tipp auf den Ring und 3-Sekunden-Ergebnis vor dem Schließen: im Entwurf gezeigt, vom PO verworfen. Keine ADR wird gekippt.

## Risiken

- Abspieler (Zeit- und Ringlogik) wird angefasst (Risiko mittel). Gegenmaßnahmen: reine Funktionen mit Tests, Golden-Tests, Regressions-UI-Test, Durchlauf im Simulator.
- Fehltipps (aus Rezensionen anderer Apps bekannt): Sperre ca. 1 s und große Tipp-Fläche.
- Live-Activity-Endzeit während des Haltens nur Untergrenze: bekannt, sauber mit G9.
- Keine offenen PO-Fragen.

## Definition of Done

- [ ] AC-1 bis AC-17 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite grün; neue UI-Tests und die Regression grün
- [ ] Build grün (Simulator `iPhone 17 Pro`, iOS 27.2)
- [ ] Produktiv-Diff höchstens 250 Zeilen App-Code
- [ ] Durchlauf im Simulator wie oben
- [ ] Adversary-Prüfung: Verdict VERIFIED

## Changelog

- 2026-12-02: Initial spec created
- 2026-12-02: AC-16/AC-17 nachgetragen (Tech Lead, Befunde 1 und 2 aus Adversary-Runde 1; nur Verhalten, kein neuer Text). Befunde 3 (3-s-Regel bei Abbruch im Halten) und 4 (kein Abschnittstext bei nur einem Abschnitt) bleiben bewusst wie bisher.
