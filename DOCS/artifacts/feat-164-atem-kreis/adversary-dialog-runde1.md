# Adversary Dialog — feat-164-atem-kreis
Spec: DOCS/specs/features/feature-164-atem-kreis.md
Datum: 2026-12-03 08:35

## Checkliste
- [x] Input: ein Preset mit oder ohne `display`; Wahl im Editor; Sitzungsstart.
- [x] Output: Kreis-Modus zeigt Sitzungsring plus atmenden Kreis mit Phasenwort; Ringe-Modus unverändert.
- [x] Side effects: `Preset.display` im AppStorage-JSON `atemPresets` (optional, kein neuer Schlüssel); keine neue Berechtigung, kein Audio.
- [x] **AC-1 (Alt-JSON):** Given JSON eines Presets ohne Feld `display`, When es dekodiert wird, Then ist `display == nil` und alle anderen Felder sind unverändert; das Preset wird als Ringe dargestellt.
- [x] **AC-2 (Rundreise):** Given ein Preset mit `display == .circle`, When es kodiert und dekodiert wird, Then ist das Ergebnis gleich; ein Preset mit `display == nil` kodiert das Feld nicht.
- [x] **AC-3 (Init-Default):** Given `Preset(...)` ohne Parameter `display`, Then ist `display == nil`; bestehende Aufrufer kompilieren unverändert.
- [x] **AC-4 (Kurve):** Given `circleScale`, Then gilt: inhale fraction 0 = 0.35 und fraction 1 = 1.0 (monoton steigend); holdIn = 1.0; exhale fraction 0 = 1.0 und fraction 1 = 0.35 (monoton fallend); holdOut = 0.35; die Werte sind an allen Phasengrenzen stetig.
- [x] **AC-5 (Grenzen):** Given `fraction` unter 0 oder über 1, Then wird auf 0…1 geklemmt; das Ergebnis liegt immer in 0.35…1.0.
- [x] **AC-6 (Halten bis Tippen):** Given `untilTap == true`, Then liefert `circleScale` unabhängig von `cue` und `fraction` 0.35.
- [x] **AC-7 (Editor-Umschalter):** Given der Editor einer ein- oder mehrteiligen Übung, Then steht „Darstellung“ direkt unter „Name“ mit Umschalter „Ringe | Kreis“ (`atem.editor.display`), vorgewählt „Ringe“.
- [x] **AC-8 (Speichern):** Given „Kreis“ gewählt und gesichert, When die Übung erneut zum Bearbeiten geöffnet wird, Then ist „Kreis“ gewählt; Given „Ringe“ gewählt und gesichert, Then ist `display == nil` gespeichert.
- [x] **AC-9 (Sitzung Kreis):** Given eine Übung mit „Kreis“, When die Sitzung läuft, Then existiert `atem.session.circle` und der Sitzungsring ist sichtbar; der innere Phasenring und der Pfeil sind nicht sichtbar; `atem.session.roundLabel` und `atem.session.sectionLabel` bleiben wie heute.
- [x] **AC-10 (Sitzung Ringe):** Given eine Übung mit „Ringe“ oder ohne Feld, When die Sitzung läuft, Then existiert `atem.session.circle` nicht und die Darstellung ist wie heute.
- [x] **AC-11 (Phasenwort):** Given der Kreis-Modus, Then zeigt die Kreismitte beim Einatmen „Einatmen“, beim Halten (nach Ein- und Ausatmen) „Halten“, beim Ausatmen „Ausatmen“ (EN „Inhale“/„Hold“/„Exhale“).
- [x] **AC-12 (Nie über den Ring):** Given jede Phase im Kreis-Modus, Then bleibt der Kreis höchstens so groß wie die Innenfläche des Sitzungsrings (Maßstab höchstens 1.0).
- [x] **AC-13 (Bewegung reduzieren):** Given „Bewegung reduzieren“ ist an, Then ist die Kreisgröße konstant und die Deckkraft folgt derselben Kurve wie der Maßstab (heller beim Einatmen, blasser beim Ausatmen); die Deckkraft ist als reine Funktion von `circleScale` testbar.
- [x] **AC-14 (Halten bis Tippen im Kreis):** Given eine Übung im Kreis-Modus mit Halte-Abschnitt, Then ist der Kreis klein, die Halte-Uhr (`atem.session.holdTimer`) und „Tippen zum Beenden“ erscheinen wie heute, ein Tipp auf `atem.session.holdTap` nach der Fehltipp-Sperre beendet das Halten; „Gehalten: m:ss“ (`atem.session.heldLabel`) erscheint wie in #163.
- [x] **AC-15 (Claude-Aktualisierung):** Given eine vorhandene Claude-Vorgabe mit `display == .circle`, When `applyBreath` sie aktualisiert, Then bleibt `display == .circle`; Given eine neue Claude-Vorgabe, Then ist `display == nil`.
- [x] **AC-16 (Regression):** Alle bestehenden Unit-Tests, alle `atem.session.*`-Kennungen und `BackgroundMeditationUITests/test_breathingExercise_backgroundForeground_sessionStillRunning` bleiben grün; Golden-Tests in `FlowSpecBridgeTests` bleiben byte-gleich (Brücke unverändert).
- [x] **AC-17 (Umfang):** Produktiv-Diff höchstens 250 Zeilen App-Code, 3 App-Dateien; keine neue Audiodatei, keine neue Berechtigung.

## Dialog

### Runde 1
**Adversary:** Diff gelesen (AtemView +106/-11, ClaudeApply +1, xcstrings +4; App-Diff 3 Dateien, 100 Zeilen, unter 250; phaseLayer ca. 20, breathingCircle ca. 12 Zeilen, alle Funktionen unter 50). Unit BreathCircleTests selbst gelaufen: 16 Tests, 0 Fehler (adversary-unit-output.txt). UI AC11 selbst gelaufen: bestanden. Alt-JSON/nil-Kodierung: synthesiertes Codable mit Optional, kein eigener init(from:), Tests AC1/AC2 belegen. Editor: displayBinding schreibt nil bei Ringe, .circle bei Kreis; withSections kopiert self, display bleibt. applyBreath: `index.map{...} ?? nil` ergibt BreathDisplay?, neue Vorgabe nil, Update behaelt display.
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:201
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:190
Finding F001 (siehe unten): Geometrie. CircularRing paddet um lineWidth 22 im 320er Rahmen: Pfad-Durchmesser 276, Strich 22 mittig, Innenkante-Durchmesser 254. Der Kreis hat Rahmen 256 bei Maßstab 1.0, ragt also je Seite 1 pt in den Sitzungsring (Kommentar im Code behauptet das Gegenteil). Bei Bewegung reduzieren dauerhaft.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:799
**Implementierer:** keine Antwort erforderlich (Isolation).

### Runde 2
**Adversary:** Testgüte der korrigierten UI-Tests: AC14 legt Halten jetzt als Abschnitt 3 an (nach zwei Abschnitten), beendet per Tipp nach Sperre, prueft heldLabel, Wegfall holdTimer und dass die Uebung weiterlaeuft: echt. Schwaeche: prueft nicht, dass der Kreis klein ist (nur Existenz), das deckt nur der Unit-Test circleScale(untilTap) ab; im Code wird isHold als untilTap uebergeben (AtemView.swift:769), korrekt. AC11 wartet jetzt je 20 s auf Einatmen und Ausatmen; das Wort Halten (holdIn/holdOut) wird nur als reine Funktion getestet, nie in der Oberflaeche (Standardrhythmus 4-0-4-0). Tippflaeche: holdTapArea liegt als overlay ueber dem ganzen ZStack, Kreis und Wort liegen darunter; nicht verdeckt, UI-Test tippt sie erfolgreich. Ringe-Modus: Diff liest sich unveraendert, nur Kennungen phaseRing/phaseIcon neu, `.accessibilityElement()` am Ring ergaenzt (kein Layouteffekt). Regression: Hintergrund- und AtemSections-Laeufe zeigen je Test `Test Case ... passed`, `** TEST SUCCEEDED **`, kein Nulllauf. Lokalisierung: Display/Rings/Circle/Hold neu, Inhale/Exhale vorhanden, alle manual/translated, keine doppelten Schluessel (JSON-Pruefung). Screenshot: Mein Versuch (simctl io booted) traf den Home-Bildschirm, weil der UI-Lauf schon beendet war; Datei geloescht, kein Screenshot vorhanden. Optische Lesbarkeit des weissen Phasenworts im kleinsten Kreis (ca. 90 pt) ist deshalb ungeprueft.
**Implementierer:** keine Antwort erforderlich.

### Runde 3
**Adversary:** F001-Nachprüfung. Geometrie selbst gerechnet: CircularRing.swift `.padding(lineWidth)` = 22, Rahmen 320 -> Pfad-Durchmesser 320-2*22 = 276; Strich 22 mittig -> Innenkante-Durchmesser 276-22 = 254. Kreis jetzt 246 bei Maßstab 1.0: 4 pt Luft je Seite, kein Überlapp mehr (auch bei Bewegung reduzieren, dort fest Maßstab 1.0). BreathCircleTests erneut: 16 Tests, 0 Fehler, TEST SUCCEEDED (adversary-unit-output-r3.txt). Screenshot: zwei Versuche mit UI-Lauf AC9 (Test bestanden), aber die Sitzungsansicht war zwischen den Aufnahmen nicht zu erwischen (Editor, dann Home-Bildschirm); kein Bild. F002 bleibt LOW und ungeprueft.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:797
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:201
**Implementierer:** F001 behoben (Rahmen 246).

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

Hinweis: `Preset.display` wird produktiv nur an zwei Stellen geschrieben: Editor-Binding (Bedingung: Nutzer waehlt Kreis, sonst nil; Test: AtemKreisUITests.test_AC8) und applyBreath (Bedingung: Update uebernimmt Altwert; Test: BreathCircleTests.testAC15_aktualisierungBehaeltKreis).

## Findings

Finding:
  ID: F001
  Severity: MEDIUM (behoben in Runde 3)
  Category: spec_violation
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:797
  Description: Kreisrahmen war 256 bei Innenkante-Durchmesser 254 des Sitzungsrings; jetzt 246.
  Spec requirement: AC-12 — Kreis hoechstens so gross wie die Innenflaeche des Sitzungsrings
  Conflict: behoben, 246 < 254.
  Remediation: umgesetzt.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:785
  Description: Phasenwort fest weiss in .headline im kleinsten Kreis (ca. 90 pt); bei Bewegung reduzieren kontrastarm moeglich. Kein Screenshot.
  Spec requirement: AC-11 — Kreismitte zeigt das Phasenwort
  Conflict: Lesbarkeit ungeprueft, kein Spec-Bruch nachgewiesen.
  Remediation: Im Simulator-Durchlauf von /60-validate ansehen.

Finding:
  ID: F003
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:769
  Description: Kein UI-Test fuer Wort "Halten", Kreisgroesse beim Halten bis Tippen und Reduce-Motion-Zweig; nur reine Funktionen getestet.
  Spec requirement: AC-11, AC-13, AC-14
  Conflict: Verdrahtung ohne Test.
  Remediation: Optional UI-Test 4-4-4-4.

Confirmation: AC-1 AC-2 AC-3 — Code reference: Meditationstimer iOS/Tabs/AtemView.swift:83 — Optional ohne eigenes Codable, Unit gruen.
Confirmation: AC-4 AC-5 AC-6 — Code reference: Meditationstimer iOS/Tabs/AtemView.swift:197 — Kurve, Klemmung, untilTap.
Confirmation: AC-7 AC-8 — Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1085 — Binding nil/.circle.
Confirmation: AC-9 AC-10 AC-11 AC-14 — Code reference: Meditationstimer iOS/Tabs/AtemView.swift:768 — Zweige und Kennungen, UI gruen.
Confirmation: AC-12 — Code reference: Meditationstimer iOS/Tabs/AtemView.swift:797 — 246 < 254.
Confirmation: AC-13 — Code reference: Meditationstimer iOS/Tabs/AtemView.swift:795 — reduceMotion fester Massstab, Deckkraft = circleScale.
Confirmation: AC-15 — Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:201 — display bleibt, neu nil.
Confirmation: AC-16 AC-17 — Code reference: Meditationstimer iOS/Tabs/AtemView.swift:59 — Regression gruen, 100 Zeilen, 3 Dateien.

## Verdict

**VERIFIED**

F001 behoben und nachgerechnet (246 < 254). F002 (Lesbarkeit Phasenwort, kein Screenshot) und F003 (UI-Zweige Halten-Wort/Kreisgröße/Reduce-Motion ohne UI-Test) bleiben LOW und tragen das Verdict nicht; Belege im Simulator-Durchlauf von /60-validate. Unit 16/16, AC-1 bis AC-17 belegt.

## Geprüfte Dateien

- sha256:d79d23c9a8aa04116a13984afc680e40b4e905917da5de906b276000f723d292  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:6be9a0cf67f8566d94d454cf47a73a169db98420d043102c9debb2c52ece409a  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: 2ebd4b0407da30dbd45d0b9569d8e59f9b50bcaf
- blob:c818114d483352ad8ebfd8e55b5df1f87b981270  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:1a72cb6bab94e8676551e524bc830ba6114794d9  Meditationstimer iOS/Tabs/AtemView.swift
- fp:2dfd0e5c07022dd9c47a6fbcfb7449b8a63b0cb62dfbb470de7f7eaf37d64e19  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:c0381eef5b4f277655adf1c9cc0575bbcd779109cb71278d8262621f7407d3b4  Meditationstimer iOS/Tabs/AtemView.swift

## Geprüfte Dateien

- sha256:d79d23c9a8aa04116a13984afc680e40b4e905917da5de906b276000f723d292  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:6be9a0cf67f8566d94d454cf47a73a169db98420d043102c9debb2c52ece409a  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: 2ebd4b0407da30dbd45d0b9569d8e59f9b50bcaf
- blob:c818114d483352ad8ebfd8e55b5df1f87b981270  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:1a72cb6bab94e8676551e524bc830ba6114794d9  Meditationstimer iOS/Tabs/AtemView.swift
- fp:2dfd0e5c07022dd9c47a6fbcfb7449b8a63b0cb62dfbb470de7f7eaf37d64e19  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:c0381eef5b4f277655adf1c9cc0575bbcd779109cb71278d8262621f7407d3b4  Meditationstimer iOS/Tabs/AtemView.swift

## Geprüfte Dateien

- sha256:d79d23c9a8aa04116a13984afc680e40b4e905917da5de906b276000f723d292  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:6be9a0cf67f8566d94d454cf47a73a169db98420d043102c9debb2c52ece409a  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: 2ebd4b0407da30dbd45d0b9569d8e59f9b50bcaf
- blob:c818114d483352ad8ebfd8e55b5df1f87b981270  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:1a72cb6bab94e8676551e524bc830ba6114794d9  Meditationstimer iOS/Tabs/AtemView.swift
- fp:2dfd0e5c07022dd9c47a6fbcfb7449b8a63b0cb62dfbb470de7f7eaf37d64e19  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:c0381eef5b4f277655adf1c9cc0575bbcd779109cb71278d8262621f7407d3b4  Meditationstimer iOS/Tabs/AtemView.swift
