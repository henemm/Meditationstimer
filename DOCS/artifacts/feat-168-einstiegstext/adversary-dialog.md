# Adversary Dialog — feat-168-einstiegstext
Spec: DOCS/specs/features/feature-168-einstiegstext.md
Datum: 2026-12-05 08:38

## Checkliste
- [x] Input: Text im Feld der Karte „Offene Meditation" (bis 140 Zeichen); Start der offenen Meditation.
- [x] Output: Karte zeigt den Satz grau und kursiv (max. 3 Zeilen) oder den blauen Hinweis; in der Phase „Dauer" steht der Satz über dem Ring statt „Meditation"; im Ausklang „Ausklang".
- [x] Side effects: ein neuer AppStorage-Schlüssel `introText` (String, Standard leer); keine neuen Permissions; kein SwiftData-Schema; keine Audio-Dateien; Engine, Watch, Live Activity, HealthKit, Tagebuch unverändert.
- [x] Karte ohne Text: „✎ Einstiegstext hinzufügen" / „✎ Add intro text", blau, antippbar → Eingabe. (Das Zeichen „✎" steht im Code vor dem übersetzten Text.)
- [x] Karte mit Text: der Satz selbst, grau und kursiv, höchstens 3 Zeilen; Antippen → ändern.
- [x] Tastatur: Knopf „Fertig" / „Done".
- [x] Laufende Meditation, Phase „Dauer": der Satz statt „Meditation"; Phase „Ausklang": „Ausklang" wie heute; ohne Text: „Meditation" wie heute.
- [x] **AC-1 (Unit): Normalisierung.** Given „  Spüre den Atem.  ", Then „Spüre den Atem."; Given „", „   " oder nur Zeilenumbrüche, Then nil; Given Text mit innen liegenden Leerzeichen/Umbruch, Then innen unverändert. Tests: `testNormalizedTrimsWhitespace`, `testNormalizedEmptyOrWhitespaceIsNil`, `testNormalizedKeepsInnerText`.
- [x] **AC-2 (Unit): Zeichengrenze.** Given 140 Zeichen, Then unverändert; Given 141 und 300 Zeichen, Then genau 140; Given Emoji/Umlaute am Rand (Zeichen, nicht Bytes), Then Kürzen trennt kein Zeichen. `clamped` lässt ein führendes/endendes Leerzeichen beim Tippen stehen. Tests: `testNormalizedKeepsExactly140`, `testNormalizedCutsTo140`, `testNormalizedCountsCharactersNotBytes`, `testClampedKeepsTrailingSpace`.
- [x] **AC-3 (UI): Hinweis ohne Text.** Given leerer Zustand, When Tab „Meditation", Then existiert `meditation.introText` mit dem Hinweis „✎ Einstiegstext hinzufügen" (EN „✎ Add intro text"), und seine Oberkante liegt unter `meditation.bellInterval` und über dem Startknopf. Test: `testHintShownWithoutText`.
- [x] **AC-4 (UI): Eingabe und Fertig.** Given leerer Zustand, When Hinweis antippen, „Spüre den Atem." tippen, „Fertig" antippen, Then ist die Tastatur weg und `meditation.introText` zeigt den Satz. Test: `testTypingAndDoneSavesSentence`.
- [x] **AC-5 (UI): Nur Leerzeichen.** Given leerer Zustand, When nur Leerzeichen eingegeben und „Fertig", Then zeigt `meditation.introText` wieder den Hinweis. Test: `testWhitespaceOnlyKeepsHint`.
- [x] **AC-6 (UI): Vorbelegt, drei Zeilen.** Given `-introText` mit langem Satz, Then zeigt die Karte den Satz (kein Hinweis) und der Startknopf ist weiter sichtbar und antippbar. Test: `testPrefilledSentenceShownAndStartVisible`.
- [x] **AC-7 (UI): Sitzung zeigt Satz.** Given gespeicherter Satz, When Meditation gestartet (Phase „Dauer"), Then existiert `meditation.runIntro` mit dem Satz und ein Text „Meditation" als Titel fehlt. Test: `testRunningSessionShowsSentenceInsteadOfTitle`.
- [x] **AC-8 (UI): Ohne Text wie heute.** Given kein Text, When Meditation gestartet, Then zeigt die Sitzung den Titel „Meditation", `meditation.runIntro` existiert nicht und `meditation.ring` existiert. Test: `testRunningSessionWithoutTextShowsMeditationTitle`.
- [x] **AC-9 (UI): Ausklang unverändert.** Given gespeicherter Satz und kurze Dauer (Testweg über `-phase1Minutes 1 -phase2Minutes 1`, Wechsel abwarten), When die Phase „Ausklang" läuft, Then steht dort „Ausklang" und `meditation.runIntro` existiert nicht. Test: `testClosingPhaseShowsClosingTitle`.
- [x] **AC-10 (UI): Satz bleibt gespeichert.** Given eingegebener Satz, When App beendet und neu gestartet (ohne `-introText`-Argument und ohne Reset der UserDefaults), Then zeigt die Karte weiter den Satz. Test: `testSentencePersistsAfterRelaunch`.
- [x] **AC-11 (UI): Ändern.** Given gespeicherter Satz, When Satz antippen, löschen, neuen Satz tippen, „Fertig", Then zeigt die Karte den neuen Satz. Test: `testEditingReplacesSentence`.
- [x] **AC-12 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; App-Code-Diff höchstens 250 Zeilen (erwartet 60–70), keine Funktion über 50 Zeilen; `IntroText.swift` importiert nur `Foundation`; `FlowSpec.swift`, `TwoPhaseTimerEngine.swift` und Watch-Dateien unverändert (Diff leer); bestehende Tests (`IntervalBellsUITests`, `BackgroundMeditationUITests`, `FlowSpecBridgeTests`) grün; Protokoll `Executed N tests` mit N ≥ 1.

## Dialog

### Runde 1
**Adversary:** Alle 19 Punkte einzeln belegt. Unit: 8/8 grün (test-unit-output.txt). UI: 9 Test Case passed, TEST SUCCEEDED (test-ui-output.txt). Diff: MeditationTab +55/-4, IntroText.swift 23 Zeilen, deutlich unter 250; FlowSpec.swift, TwoPhaseTimerEngine.swift, Watch: Diff leer; keine Funktion über 50 Zeilen; IntroText importiert nur Foundation. Lokalisierung: Schlüssel manual/translated DE+EN, "Done" nicht doppelt.

Confirmation:
  AC: AC-1, AC-2
  Evidence: normalized trimmt, leer -> nil, kürzt über clamped; prefix(140) arbeitet auf Characters (graphem-sicher), Tests grün.
Code reference: Meditationstimer iOS/Models/IntroText.swift:20
  Status: CONFIRMED

Confirmation:
  AC: AC-3 bis AC-11, Expected Behavior 1-7
  Evidence: Feld zwischen bellRow und Startknopf, Snapshot beim Start (Zeile 471), RunCard zeigt Satz nur in Phase 1 (Zeile 644), Ausklang-RunCard ohne intro, Fokus wird in startOpenMeditation abgegeben; alle 9 UI-Tests grün.
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:471
  Status: CONFIRMED

**Implementierer:** -

### Runde 2
**Adversary:** Randfälle nachgebohrt.
- Cursor-Logik (Koordinator-Nachbohrung): Der async-Block ändert nur introSelection, nie introText; endIndex wird erst beim Ausführen gegen den aktuellen String gelesen, also kein stale Index, kein Datenverlust, kein falscher Speicherwert. Folge ist nur UX (F001). Beim Einfügen >140 in der Mitte kürzt clamped den Schwanz; der Cursor kann dann hinter dem Ende liegen, SwiftUI validiert die Selektion gegen den Text. Nicht per UI-Test belegt (keiner fügt >140 ein), nur statisch und per Unit-Test von clamped.
- onChange(introText) feuert nicht für den Anfangswert (-introText mit >140 Zeichen): Karte zeigt dann ungekürzt, der Snapshot wird über normalized dennoch auf 140 gekürzt. Nur Testargument-Pfad, keine Nutzerrelevanz.
- accessibilityLabel (Zeile 400): gefüllt "Intro text", Satz als Value; AC-4/AC-11 lesen den Wert und sind grün. Kein Spec-Verstoß, F002 bleibt LOW.
- Snapshot: einziger Schreibpunkt ist beginSessionAfterCountdown, Sitzung liest nur introSnapshot; spätere Änderung wirkt nicht. OK.
- Start bei offener Tastatur: introFocused=false, onChange normalisiert; Snapshot ohnehin normalisiert. OK.
- Einfügen >140 und Emoji: clamped über onChange, Character-basiert. OK.
- Live Activity-Titel, Countdown: unverändert, zeigen keinen Satz. OK.

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:409
  Description: Beim Fokussieren wird der Cursor asynchron ans Textende gesetzt.
  Spec requirement: Festlegung 4 — Antippen setzt den Fokus
  Conflict: Ein Tipp in die Textmitte setzt den Cursor nicht dorthin, sondern ans Ende; Bearbeiten mitten im Satz erfordert zweiten Tipp. Spec verlangt es nicht, Nebenwirkung.
  Remediation: Cursor nur ans Ende setzen, wenn Selektion leer/nil ist; optional.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:400
  Description: accessibilityLabel ist leer-Zustand Hinweis, gefüllt "Intro text".
  Spec requirement: Kennungen — Label/Value: der gespeicherte Satz
  Conflict: Der Satz steckt als Value im TextField, nicht im Label; Tests grün, kein Funktionsfehler.
  Remediation: keine nötig.

**Implementierer:** -

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`).

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:5ed374635a5dc1ab77ebb8bdd15f6a7d69557382063bf168e8dffda96f471557  Meditationstimer iOS/Models/IntroText.swift
- sha256:7e27f84b02158482f500af8fd0ed8c0b432bfb6922e6ed811d1e4dd7c4fdfaa5  Meditationstimer iOS/Tabs/MeditationTab.swift

## Prüfbasis

- base: 3ab0a0b4ae404e2bfeb3ac345d72f81ac128320e
- blob:1e2cf20e8c665ef7ae74593b22d98136af97f539  Meditationstimer iOS/Models/IntroText.swift
- blob:b3be53ac46d2b6847522f9350e4202852d72861a  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:a95fa30264a31c5764566454ee3e1b9e530c928c7b390b30a03a77a41735b8eb  Meditationstimer iOS/Models/IntroText.swift
- fp:7cd2c833605e96be5aa2a359cfeb900d2cf2041cdd91db7b2ad443bd29dbd17b  Meditationstimer iOS/Tabs/MeditationTab.swift

## Geprüfte Dateien

- sha256:5ed374635a5dc1ab77ebb8bdd15f6a7d69557382063bf168e8dffda96f471557  Meditationstimer iOS/Models/IntroText.swift
- sha256:7e27f84b02158482f500af8fd0ed8c0b432bfb6922e6ed811d1e4dd7c4fdfaa5  Meditationstimer iOS/Tabs/MeditationTab.swift

## Prüfbasis

- base: 3ab0a0b4ae404e2bfeb3ac345d72f81ac128320e
- blob:1e2cf20e8c665ef7ae74593b22d98136af97f539  Meditationstimer iOS/Models/IntroText.swift
- blob:b3be53ac46d2b6847522f9350e4202852d72861a  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:a95fa30264a31c5764566454ee3e1b9e530c928c7b390b30a03a77a41735b8eb  Meditationstimer iOS/Models/IntroText.swift
- fp:7cd2c833605e96be5aa2a359cfeb900d2cf2041cdd91db7b2ad443bd29dbd17b  Meditationstimer iOS/Tabs/MeditationTab.swift

## Geprüfte Dateien

- sha256:5ed374635a5dc1ab77ebb8bdd15f6a7d69557382063bf168e8dffda96f471557  Meditationstimer iOS/Models/IntroText.swift
- sha256:7e27f84b02158482f500af8fd0ed8c0b432bfb6922e6ed811d1e4dd7c4fdfaa5  Meditationstimer iOS/Tabs/MeditationTab.swift

## Prüfbasis

- base: 3ab0a0b4ae404e2bfeb3ac345d72f81ac128320e
- blob:1e2cf20e8c665ef7ae74593b22d98136af97f539  Meditationstimer iOS/Models/IntroText.swift
- blob:b3be53ac46d2b6847522f9350e4202852d72861a  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:a95fa30264a31c5764566454ee3e1b9e530c928c7b390b30a03a77a41735b8eb  Meditationstimer iOS/Models/IntroText.swift
- fp:7cd2c833605e96be5aa2a359cfeb900d2cf2041cdd91db7b2ad443bd29dbd17b  Meditationstimer iOS/Tabs/MeditationTab.swift
