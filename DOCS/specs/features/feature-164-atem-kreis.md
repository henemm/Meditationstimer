---
entity_id: feature-164-atem-kreis
type: feature
created: 2026-12-02
updated: 2026-12-02
status: draft
workflow: feat-164-atem-kreis
issue: 164
parent: epic-160-inhaltsmodell-umbau
---

# G4 Atem: atmender Kreis als Darstellung (#164)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Je Atemübung kann Henning die Darstellung „Kreis“ neben „Ringe“ wählen. Im Kreis-Modus bleibt der äußere Sitzungsring, der innere Phasenring wird durch einen gefüllten Kreis ersetzt, der beim Einatmen wächst, beim Ausatmen schrumpft und beim Halten seine Größe behält; in der Mitte steht das Phasenwort. Standard bleibt „Ringe“, Bestand ist unverändert.

## Source

- Kontext und Analyse (maßgeblich): `DOCS/context/feat-164-atem-kreis.md` (Abschnitte „Analysis“ und „PO-Entscheidung“)
- Entscheidung: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (neue Felder optional, Bestand unverändert)
- Vorgänger: `DOCS/specs/features/feature-163-atem-halten.md` (Halten bis Tippen, Kennungen `atem.session.*`), `feature-162-atem-abschnitte.md`
- Freigegebener Entwurf (PO 2026-12-02, Kommentar „Entwurf freigegeben“ an Issue #164): Repo `DOCS/artifacts/feat-164-atem-kreis/entwurf.html`, Abschnitt „Alternative B“. Gewählt: Alternative B, Kreis im Sitzungsring. Verworfen: Alternative A (Kreis allein, Fortschritt nur über „Runde x / y“) und globale Einstellung statt je Übung.
- Texte abgeglichen mit dem Issue-Kommentar (2026-12-02). Halten bis Tippen behält den vorhandenen Text „Tippen zum Beenden“ / „Tap to finish“ (Entwurf schrieb „Zum Beenden tippen“; maßgeblich ist der heutige Text, kein neuer Text).

## Affected Files

- `Meditationstimer iOS/Tabs/AtemView.swift` (MODIFY: `BreathDisplay`, `Preset.display`, `circleScale`, `PhaseProgressView`, `EditorView`)
- `Meditationstimer iOS/Models/ClaudeApply.swift` (MODIFY: `applyBreath` übernimmt `display`)
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY: neue Texte DE/EN)
- Testcode (zählt nicht zum Budget): `LeanHealthTimerTests/BreathSectionsTests.swift`, `ClaudeApply`-Tests, neue Datei für `circleScale`, `LeanHealthTimerUITests/AtemSectionsUITests.swift` oder neue Klasse

Nicht berührt: Watch, Widget/Live Activity, Vorgaben-Karte in der Liste, `FlowSpec` samt Brücke, Shortcuts, `Contracts/`, `server/`, MCP, `SessionDiary`.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| #162 Atem-Abschnitte (`Preset`, Editor) | Voraussetzung | gemergt |
| #163 Halten bis Tippen (`holdTap`, Halte-Uhr) | Voraussetzung | gemergt (PR #192) |
| Lieferformat/MCP: Claude liefert Darstellung | später | offen, eigener Schritt |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0001. Darstellung ist ein optionales Feld am gespeicherten `Preset` (Alt-JSON bleibt gültig), keine Änderung an `FlowSpec`/`FlowLook` (dort steht Grundform, nicht Darstellung). Keine neue ADR nötig.

## Scope

- App-Code: ca. 100 Zeilen, höchstens 250, 3 App-Dateien (Stringkatalog zählt nicht als Logik). Jede Funktion unter 50 Zeilen. Die Zeilengrenze wird nie angehoben.

## Modell

- `enum BreathDisplay: String, Codable { case rings, circle }`.
- `Preset.display: BreathDisplay?` (letztes Feld; `nil` = Ringe). Im `Preset.init` als Default-Parameter `display: BreathDisplay? = nil`. Alt-JSON ohne Feld dekodiert mit `nil`.
- Der Editor speichert bei „Ringe“ `nil`, bei „Kreis“ `.circle` (`.rings` wird nie geschrieben).
- Reine Funktion `AtemView.circleScale(cue: StepCue, fraction: Double, untilTap: Bool) -> Double` (Maßstab relativ zur Innenfläche des Sitzungsrings, `fraction` auf 0…1 geklemmt):
  - Konstanten `circleMinScale = 0.35`, `circleMaxScale = 1.0`.
  - `untilTap == true`: `min` (Vorrang vor `cue`).
  - inhale: `min + (max − min) · fraction`; holdIn: `max`; exhale: `max − (max − min) · fraction`; holdOut: `min`.
  - Stetig an allen Phasengrenzen (inhale-Ende = holdIn = exhale-Anfang = max; exhale-Ende = holdOut = inhale-Anfang = min).
- Der Kreis wird nie größer als die Innenfläche des Sitzungsrings (max 1.0 ragt nicht über den Ring hinaus).

## Verhalten in der Sitzung

- Ringe-Modus (`display == nil` oder `.rings`): exakt wie heute (zwei Ringe, Pfeil/Halte-Uhr in der Mitte).
- Kreis-Modus: äußerer Sitzungsring unverändert (Gesamtfortschritt, pausiert beim Halten bis Tippen wie in #163). Der innere Phasenring entfällt; an seiner Stelle ein gefüllter Kreis in der Ringfarbe, Größe = `circleScale(...)`. Antrieb: der vorhandene 0,05-s-Timer in `PhaseProgressView` (Phasenanteil aus `phaseStart`/`phaseDuration`); keine zusätzliche `withAnimation`.
- Mitte im Kreis-Modus: Phasenwort statt Pfeil. Einatmen und Ausatmen zeigen das jeweilige Wort, Halten nach dem Einatmen und nach dem Ausatmen zeigen „Halten“.
- „Runde x / y“ und „Abschnitt n von m“ unverändert.
- Halten bis Tippen: Kreis klein (`min`), Halte-Uhr und „Tippen zum Beenden“ wie heute in der Mitte (statt Phasenwort), Tippfläche `atem.session.holdTap`, Fehltipp-Sperre und „Gehalten: m:ss“ unverändert.
- „Bewegung reduzieren“ (`accessibilityReduceMotion`): Kreisgröße fest (max), Deckkraft folgt derselben Kurve (Deckkraft = Maßstab aus `circleScale`, also heller beim Einatmen, blasser beim Ausatmen); keine Größenanimation.
- Claude-Aktualisierung: `applyBreath` übernimmt beim Aktualisieren einer vorhandenen Vorgabe deren `display`; eine neue Claude-Vorgabe hat `display == nil`.
- Hinweis: Darstellung ändern setzt wie jede Bearbeitung `modifiedAt` und sperrt damit die spätere Claude-Aktualisierung (gewollt).

## Freigegebene Oberfläche (Entwurf Alternative B, PO 2026-12-02)

**Editor:** Neuer Abschnitt „Darstellung“ (EN „Display“) direkt unter „Name“, mit Segment-Umschalter „Ringe | Kreis“ (EN „Rings | Circle“); vorgewählt „Ringe“; sichtbar für ein- und mehrteilige Übungen; die Wahl gilt nur für diese Übung.

**Sitzung im Kreis-Modus:** Phasenwort in der Kreismitte: „Einatmen“ · „Halten“ · „Ausatmen“ (EN „Inhale“ · „Hold“ · „Exhale“). Halten bis Tippen: Texte wie heute, keine neuen Texte.

Neue Texte in `Localizable.xcstrings` (DE und EN, `extractionState: manual`, `state: translated`, sonst Großbuchstaben im Debug-Build): „Darstellung“, „Ringe“, „Kreis“; „Einatmen“, „Halten“, „Ausatmen“ nur anlegen, soweit nicht schon vorhanden.

## Accessibility-Kennungen

| Element | Kennung |
|---|---|
| Umschalter „Ringe \| Kreis“ im Editor | `atem.editor.display` |
| Kreis in der Sitzung (nur im Kreis-Modus) | `atem.session.circle` |
| Phasenwort in der Kreismitte | `atem.session.circleWord` |
| Innerer Phasenring (nur Ringe-Modus, Kennung neu an bestehendem Element) | `atem.session.phaseRing` |
| Pfeil in der Mitte (nur Ringe-Modus, Kennung neu an bestehendem Element) | `atem.session.phaseIcon` |
| Bestehend und unverändert | `atem.session.sectionLabel`, `atem.session.roundLabel`, `atem.session.holdTimer`, `atem.session.holdTap`, `atem.session.heldLabel` |

## Expected Behavior

- Input: ein Preset mit oder ohne `display`; Wahl im Editor; Sitzungsstart.
- Output: Kreis-Modus zeigt Sitzungsring plus atmenden Kreis mit Phasenwort; Ringe-Modus unverändert.
- Side effects: `Preset.display` im AppStorage-JSON `atemPresets` (optional, kein neuer Schlüssel); keine neue Berechtigung, kein Audio.

## Nicht enthalten (Out of Scope)

- MCP/Claude kann die Darstellung noch nicht liefern oder setzen (eigener späterer Schritt, Lieferformat).
- Watch-App und Live Activity zeigen keinen Kreis.
- Vorgaben-Karte in der Liste, `FlowSpec` und `FlowLook` bleiben unverändert.
- Globale Einstellung, Alternative A (Kreis allein), neue Klänge, Haptik.

## Acceptance Criteria

- **AC-1 (Alt-JSON):** Given JSON eines Presets ohne Feld `display`, When es dekodiert wird, Then ist `display == nil` und alle anderen Felder sind unverändert; das Preset wird als Ringe dargestellt.
- **AC-2 (Rundreise):** Given ein Preset mit `display == .circle`, When es kodiert und dekodiert wird, Then ist das Ergebnis gleich; ein Preset mit `display == nil` kodiert das Feld nicht.
- **AC-3 (Init-Default):** Given `Preset(...)` ohne Parameter `display`, Then ist `display == nil`; bestehende Aufrufer kompilieren unverändert.
- **AC-4 (Kurve):** Given `circleScale`, Then gilt: inhale fraction 0 = 0.35 und fraction 1 = 1.0 (monoton steigend); holdIn = 1.0; exhale fraction 0 = 1.0 und fraction 1 = 0.35 (monoton fallend); holdOut = 0.35; die Werte sind an allen Phasengrenzen stetig.
- **AC-5 (Grenzen):** Given `fraction` unter 0 oder über 1, Then wird auf 0…1 geklemmt; das Ergebnis liegt immer in 0.35…1.0.
- **AC-6 (Halten bis Tippen):** Given `untilTap == true`, Then liefert `circleScale` unabhängig von `cue` und `fraction` 0.35.
- **AC-7 (Editor-Umschalter):** Given der Editor einer ein- oder mehrteiligen Übung, Then steht „Darstellung“ direkt unter „Name“ mit Umschalter „Ringe | Kreis“ (`atem.editor.display`), vorgewählt „Ringe“.
- **AC-8 (Speichern):** Given „Kreis“ gewählt und gesichert, When die Übung erneut zum Bearbeiten geöffnet wird, Then ist „Kreis“ gewählt; Given „Ringe“ gewählt und gesichert, Then ist `display == nil` gespeichert.
- **AC-9 (Sitzung Kreis):** Given eine Übung mit „Kreis“, When die Sitzung läuft, Then existiert `atem.session.circle` und der Sitzungsring ist sichtbar; der innere Phasenring und der Pfeil sind nicht sichtbar; `atem.session.roundLabel` und `atem.session.sectionLabel` bleiben wie heute.
- **AC-10 (Sitzung Ringe):** Given eine Übung mit „Ringe“ oder ohne Feld, When die Sitzung läuft, Then existiert `atem.session.circle` nicht und die Darstellung ist wie heute.
- **AC-11 (Phasenwort):** Given der Kreis-Modus, Then zeigt die Kreismitte beim Einatmen „Einatmen“, beim Halten (nach Ein- und Ausatmen) „Halten“, beim Ausatmen „Ausatmen“ (EN „Inhale“/„Hold“/„Exhale“).
- **AC-12 (Nie über den Ring):** Given jede Phase im Kreis-Modus, Then bleibt der Kreis höchstens so groß wie die Innenfläche des Sitzungsrings (Maßstab höchstens 1.0).
- **AC-13 (Bewegung reduzieren):** Given „Bewegung reduzieren“ ist an, Then ist die Kreisgröße konstant und die Deckkraft folgt derselben Kurve wie der Maßstab (heller beim Einatmen, blasser beim Ausatmen); die Deckkraft ist als reine Funktion von `circleScale` testbar.
- **AC-14 (Halten bis Tippen im Kreis):** Given eine Übung im Kreis-Modus mit Halte-Abschnitt, Then ist der Kreis klein, die Halte-Uhr (`atem.session.holdTimer`) und „Tippen zum Beenden“ erscheinen wie heute, ein Tipp auf `atem.session.holdTap` nach der Fehltipp-Sperre beendet das Halten; „Gehalten: m:ss“ (`atem.session.heldLabel`) erscheint wie in #163.
- **AC-15 (Claude-Aktualisierung):** Given eine vorhandene Claude-Vorgabe mit `display == .circle`, When `applyBreath` sie aktualisiert, Then bleibt `display == .circle`; Given eine neue Claude-Vorgabe, Then ist `display == nil`.
- **AC-16 (Regression):** Alle bestehenden Unit-Tests, alle `atem.session.*`-Kennungen und `BackgroundMeditationUITests/test_breathingExercise_backgroundForeground_sessionStillRunning` bleiben grün; Golden-Tests in `FlowSpecBridgeTests` bleiben byte-gleich (Brücke unverändert).
- **AC-17 (Umfang):** Produktiv-Diff höchstens 250 Zeilen App-Code, 3 App-Dateien; keine neue Audiodatei, keine neue Berechtigung.

## Test Plan

Unit-Tests (XCTest, `@testable import Lean_Health_Timer`, deutsche `testXyz`-Namen):

- [ ] Unit Test AC-1: Alt-JSON ohne `display` ⇒ `nil`
- [ ] Unit Test AC-2: Rundreise `.circle`; `nil` wird nicht kodiert
- [ ] Unit Test AC-3: Init-Default `nil`
- [ ] Unit Test AC-4/AC-5/AC-6: `circleScale` Werte, Monotonie, Stetigkeit an Phasengrenzen, Klemmung, `untilTap`
- [ ] Unit Test AC-13: Deckkraft folgt `circleScale` (reine Funktion)
- [ ] Unit Test AC-11: reine Funktion `AtemView.circleWord(for: StepCue)` liefert für inhale „Inhale“, holdIn/holdOut „Hold“, exhale „Exhale“ (Lokalisierungsschlüssel; DE Einatmen/Halten/Ausatmen)
- [ ] Unit Test AC-15: `applyBreath` behält `display` bei Update, neue Vorgabe `nil`
- [ ] Unit Test AC-16: bestehende Golden-Tests unverändert grün

UI-Tests (Start mit `enable-testing`; Aufruf nur über `./Scripts/run-uitests.sh Klasse/methode`, gültig nur mit `Executed N tests`, N ≥ 1; jeder Test unter einer Minute):

- [ ] UI Test AC-7/AC-8: Atem anlegen, `atem.editor.display` auf „Kreis“, sichern, erneut öffnen ⇒ „Kreis“ gewählt
- [ ] UI Test AC-9: Sitzung im Kreis-Modus ⇒ `atem.session.circle` und Sitzungsring vorhanden; `atem.session.phaseRing` und `atem.session.phaseIcon` nicht vorhanden
- [ ] UI Test AC-11: Sitzung im Kreis-Modus, erste Phase Einatmen ⇒ `atem.session.circleWord` zeigt „Einatmen“ (bzw. „Inhale“ bei englischer Sprache)
- [ ] UI Test AC-10: Sitzung mit Ringen ⇒ `atem.session.circle` nicht vorhanden; `atem.session.phaseRing` und `atem.session.phaseIcon` vorhanden
- [ ] UI Test AC-14: Kreis-Modus mit Halten bis Tippen ⇒ nach der Sperre `atem.session.holdTap` tippen beendet das Halten
- [ ] UI-Regression AC-16: `BackgroundMeditationUITests/test_breathingExercise_backgroundForeground_sessionStillRunning`
- [ ] Vollständige Unit-Suite grün

Zusätzlich nach der Umsetzung der übliche Durchlauf im Simulator als Nutzer (Screenshots: Editor, Sitzung im Kreis-Modus, Halten bis Tippen im Kreis, Bewegung reduzieren an).

## Alternativen

- (A) Kreis allein ohne Sitzungsring, Fortschritt nur über „Runde x / y“: im Entwurf gezeigt, vom PO verworfen.
- Globale Einstellung statt je Übung: verworfen, verfehlt das Ticket.
- `FlowLook` um Darstellung erweitern: verworfen, vermischt Form und Darstellung und berührt `FlowSpec`-Codable (mehr Dateien, mehr Risiko). Keine ADR wird gekippt.

## Risiken

- Zentrale Sitzungsansicht wird angefasst (Risiko niedrig bis mittel); Standard Ringe bleibt unverändert. Gegenmaßnahmen: reine Funktion mit Tests, Regressions-UI-Test, Durchlauf im Simulator.
- Zeitgesteuerte Animation im UI-Test schwer prüfbar: Größe als reine Funktion unit-getestet, UI-Tests prüfen Kennung und Auswahl.
- Klein skalierter Kreis (min 0.35) ist ein Startwert; Feinabstimmung am Entwurf im Simulator, ohne Änderung der AC.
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
- 2026-12-02: Test Plan um AC-11 (Unit + UI) und Kennungen `phaseRing`/`phaseIcon` für AC-9/AC-10 ergänzt (Befund PO-Briefing)
