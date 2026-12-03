# Adversary Dialog — feat-164-atem-kreis
Spec: DOCS/specs/features/feature-164-atem-kreis.md
Datum: 2026-12-03 10:46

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
**Adversary:**
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:196 — circleScale: Klemmung max(0,min(1,f)), untilTap vor cue, Kurve und Grenzen wie AC-4/5/6; Unit-Suite BreathCircleTests (17 Tests) im Gesamtlauf `-only-testing:LeanHealthTimerTests`: 787 Tests, 0 Fehler (adv-r6/unit.log).
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:201 — `preset.display = index.map { state.presets[$0].display } ?? nil`: Aktualisierung behaelt .circle, neue Vorgabe nil (AC-15).
Angriff 1 (Bewegung reduzieren, Halten bis Tippen): ReduceMotionEnabled=true gesetzt, `test_AC14_kreisMitHaltenBisTippen` gelaufen (passed, 1 Test, 0 Fehler; adv-r6/test-rm4.log). Bild adv-r6/hold-reducemotion.png: kleiner, voll deckender Kreis, weisse Uhr 0:01 liegt im Kreis, Hinweis "Tippen zum Beenden" mit Oberkante unter dem Kreis. Vorheriger Fehler widerlegt.
Angriff 2 (AC-13 normales Atmen mit Bewegung reduzieren): AtemView.swift breathingCircle: `fixed = reduceMotion && !untilTap` -> Groesse max fest, Deckkraft = circleScale; Bild adv-r6/einatmen-reducemotion.png (Abschnitt 3, Einatmen): grosser blasser Kreis, Phasenwort sichtbar. Nicht verschlechtert.
Angriff 3 (Ringe-Modus AC-10, #163): `phaseLayer` Zweig preset.display != .circle behaelt CircularRing/Pfeil/holdCenter-VStack unveraendert (nur Kennungen ergaenzt); test_AC10 passed.
**Implementierer:**
(kein Einspruch; keine Aenderung)

### Runde 2
**Adversary:**
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:811 — holdCenter Kreis-Modus: Uhr 26 pt fest in 246*0.35 = 86 pt Kreis, Hinweis `.fixedSize()` mit `alignmentGuide(.bottom){ $0[.top]-8 }`: Oberkante unabhaengig von der Schriftgroesse unter dem Kreis (Bild bestaetigt bei Standardgroesse). Uhr >= 10:00 ("10:00") ca. 78 pt breit, passt; erst ab "100:00" (ueber 100 Min Halten) ragt sie geringfuegig aus dem Kreis.
Gesamte UI-Klasse AtemKreisUITests (AC-7, 8, 9, 10, 11, 14), Bewegung reduzieren aus (per defaults read = 0 geprueft): `Executed 6 tests, with 0 failures` (adv-r6/ui-class.log). Sprache EN: Texte per Stringkatalog (LocalizedStringKey "Inhale/Hold/Exhale", NSLocalizedString "Tap to finish"), nicht im UI-Lauf nachgestellt (UNKLAR, kein Defekt).
Hinweise ohne AC-Verstoss: (a) Bei Bewegung reduzieren steht weisser Text auf blassem Kreis (Deckkraft bis 0.35, Hellmodus), Kontrast gering; durch AC-13 so vorgegeben. (b) Bei sehr grosser Dynamic Type kann der Hinweis (fixedSize, footnote) breiter werden als die Ringinnenflaeche; nur durch Code-Lesen, nicht im Lauf belegt.
**Implementierer:**
(kein Einspruch)

## Herkunft der Vorbedingungen

Keine Vorbedingungen ausser Bewegung reduzieren (vom Pruefer per simctl gesetzt, danach auf false zurueckgesetzt und per defaults read = 0 bestaetigt).

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:d79d23c9a8aa04116a13984afc680e40b4e905917da5de906b276000f723d292  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:5292a7b6e61d05ed97db44c1e47d79d2fbd5e63d86230405cf0182572fd39a72  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: 2ebd4b0407da30dbd45d0b9569d8e59f9b50bcaf
- blob:c818114d483352ad8ebfd8e55b5df1f87b981270  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:fa92deb439d1f94ad159b0a925efd4c9f2e751df  Meditationstimer iOS/Tabs/AtemView.swift
- fp:2dfd0e5c07022dd9c47a6fbcfb7449b8a63b0cb62dfbb470de7f7eaf37d64e19  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:814d152fcf2c637a1649e10b92206e26974cec0f52adcc225e011c6131e5f48e  Meditationstimer iOS/Tabs/AtemView.swift
