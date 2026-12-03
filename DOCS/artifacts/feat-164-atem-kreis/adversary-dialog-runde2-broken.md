# Adversary Dialog — feat-164-atem-kreis
Spec: DOCS/specs/features/feature-164-atem-kreis.md
Datum: 2026-12-03 10:11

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
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:814 — holdCenter im Kreis-Modus: Zeit 26 pt weiss, Hinweis `.offset(y: radius + 16)` mit radius = 246*0.35/2 = 43 pt, also 59 pt unter der Mitte, Innenkante des Rings bei 127 pt. Befund-Fix im Normalmodus BEWIESEN: Screenshot DOCS/artifacts/feat-164-atem-kreis/adversary-screenshot.png (echter Simulatorlauf, Video + ffmpeg): weisse Zeit 0:04 lesbar im blauen kleinen Kreis, "Tippen zum Beenden" unter dem Kreis, Sitzungsring sichtbar.
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:201 — `preset.display = index.map { state.presets[$0].display } ?? nil`: Update behaelt .circle, neue Vorgabe nil (AC-15; BreathCircleTests.testAC15 gruen).
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:196 — circleScale: untilTap -> 0.35, sonst geklemmt 0.35...1.0, stetig (AC-4/5/6; Unit-Suite 786 Test cases passed, 0 failed, adversary-unit-output-r4.txt).
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:769 — Ringe-Modus faellt in den else-Zweig mit phaseRing und phaseIcon unveraendert, circle nur bei display == .circle (AC-9/10; UI-Test AC14 gruen, 159 s, Executed 1 test, 0 failures).
Verdacht Edge Case: "Bewegung reduzieren" haelt den Kreis auf Massstab 1.0 (AtemView.swift:798), die Halte-Zeit-Position (:815) rechnet aber mit dem kleinen Kreis.
**Implementierer:** (im Adversary-Lauf nicht beteiligt, keine Antwort vorliegend)

### Runde 2
**Adversary:**
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:798 — `.scaleEffect(reduceMotion ? AtemView.circleMaxScale : scale)` und :799 `.opacity(reduceMotion ? circleOpacity(...) : 1)`: Im Halten-bis-Tippen unter Bewegung reduzieren ist der Kreis voll gross (246 pt) und mit Deckkraft 0.35 blass. Reproduziert: ReduceMotionEnabled=1 im Simulator, derselbe UI-Test, Screenshot DOCS/artifacts/feat-164-atem-kreis/adversary-screenshot-reducemotion.png: grosser blasser Kreis, weisse Zeit "0:01" auf hellblauem Grund kaum lesbar, "Tippen zum Beenden" (grau) liegt INNERHALB des grossen Kreises statt unter dem kleinen. Das ist genau der Befund (Zeit schlecht lesbar, Hinweis im Kreis) im Modus Bewegung reduzieren; widerspricht AC-14 ("Kreis ist klein") und dem Entwurf. Der UI-Test faengt es nicht, weil er weder Bewegung reduzieren setzt noch Kontrast prueft (circleFrame.contains(timer.frame) ist bei Massstab 1.0 trivial wahr).
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:817 — Zeit `.font(.system(size: 26...))` fest, keine Skalierung: bei Halte-Uhr >= 100:00 (6 Zeichen ca. 92 pt) breiter als der 86-pt-Kreis; 10:00 (5 Zeichen ca. 76 pt) passt. Nur theoretisch (Haltezeit > 100 min), nicht reproduziert.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:818 — Dynamic Type: Zeit fest, Hinweis (footnote) skaliert und liegt bei 59 pt Offset ohne Zeilenbegrenzung; nicht reproduziert, nur Hinweis. Englisch: Schluessel "Hold"/"Inhale"/"Exhale" laufen ueber LocalizedStringKey (:778), nicht per Screenshot geprueft.
**Implementierer:** (im Adversary-Lauf nicht beteiligt, keine Antwort vorliegend)

## Herkunft der Vorbedingungen

Keine Vorbedingungen ausserhalb des Repos: Simulator iPhone 17 Pro per UDID gebootet, ReduceMotion nur fuer den Gegenversuch gesetzt und danach zurueckgestellt.

## Verdict
**BROKEN**
