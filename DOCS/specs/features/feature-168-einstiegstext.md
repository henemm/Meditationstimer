---
entity_id: feature-168-einstiegstext
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
workflow: feat-168-einstiegstext
issue: 168
epic: 160
parent: meditation-timer
---

# Einstiegstext vor der offenen Meditation (#168, Epic #160 G8)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Vor der offenen Meditation kann ein kurzer, optionaler Satz stehen (Beispiel: „Spüre, wo der Atem gerade ist. Nichts ändern."). Henning schreibt ihn direkt in der Karte „Offene Meditation"; während der Dauer erscheint er über dem Ring an Stelle des Titels „Meditation". Ohne Text bleibt alles wie heute.

## Source

- Analyse und Entwurf: `DOCS/context/feat-168-einstiegstext.md`, `DOCS/artifacts/feat-168-einstiegstext/entwurf.html` (Bilder `img/entwurf-light.png`, `img/entwurf-dark.png`)
- PO-Freigabe 2026-12-05 (Issue #168, wörtlich, verbindlich): gewählt E1 + E2 + E3. Verworfen: E1-alt (Bildschirm „Ankommen" nach Start), E2-alt (Zeile „💬 Einstieg" mit Blatt), E3-alt (Text nur vor dem Start).
- Modell: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Ablauf umfasst „Einstiegstext", neue Felder optional)
- Bestehende Spec: `openspec/specs/features/meditation-timer.md` (dort wird ein Requirement „Intro Text" ergänzt, siehe Abschnitt „Spec-Ergänzung")
- Format-Vorbild: `DOCS/specs/features/feature-167-intervallglocken.md`

## PO-Entscheidungen (2026-12-05, verbindlich)

1. **E1 (Ort):** Der Satz steht in der Karte „Offene Meditation" zwischen Zeile „🔔 Glocke" und Startknopf.
2. **E2 (Eingabe):** Der Satz wird direkt dort geschrieben (Textfeld in der Karte), Tastatur mit Knopf „Fertig".
3. **E3 (Laufende Meditation):** In der Phase „Dauer" steht der Satz über dem Ring an Stelle des Titels „Meditation"; im Ausklang „Ausklang" wie heute.
4. **Regeln:** leer oder nur Leerzeichen = keine Anzeige; der Satz bleibt gespeichert bis zur Änderung; nur offene Meditation; Watch und Sperrbildschirm/Live Activity unverändert; Zeichengrenze 140.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine neue; stützt sich auf ADR 0001.

**Entscheidung:** Der Satz wird als `@AppStorage("introText")` gespeichert (wie `bellEveryMinutes`). Die reine Logik (Trimmen, Kürzen, Anzeige-Entscheidung) steckt in einem kleinen Typ `IntroText`.

**Alternative (Satz als `FlowStep.text` über die FlowSpec-Brücke):** wäre nach ADR 0001 die Zielform, hätte aber heute keinen Leser (toter Code) und würde `FlowSpecBridgeTests` und `FlowSpec.swift` anfassen. Verworfen für diese Runde; sobald Meditationen als FlowSpec gespeichert werden, wird der Satz der `text` des ersten Schritts. Die Brücke `FlowSpec(meditationMinutes:bellEveryMinutes:)` wird **nicht** erweitert.

## Scope

In Scope:

- Textfeld „Einstiegstext" in `openMeditationCard` zwischen `bellRow` und Startknopf, mit Hinweis im leeren Zustand.
- Tastatur: Knopf „Fertig", Fokus wird beim Start abgegeben.
- Anzeige des Satzes statt Titel „Meditation" in der RunCard, Phase „Dauer".
- Reine Logik `IntroText`, Lokalisierung DE/EN, Startargument-Weg für UI-Tests (`-introText`).
- Requirement „Intro Text" in `openspec/specs/features/meditation-timer.md`.

Nicht im Umfang:

- Gesprochene Meditation (A4, zurückgestellt), Claude-Lieferung (Format v2 kennt keine Meditation mit Text).
- Apple Watch, Live Activity / Sperrbildschirm (#169), `TwoPhaseTimerEngine`, HealthKit, Tagebuch.
- FlowSpec-Brücke und `FlowSpecBridgeTests`.
- Vorlauf-Countdown (`CountdownOverlayView`) zeigt den Satz nicht.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| #167 Intervallglocken (G7) | Voraussetzung (Karte, `bellRow`, `bellEverySnapshot`-Muster) | erledigt |
| #169 Sperrbildschirm (G9) | folgt im Epic, nicht Teil dieser Spec | offen |

## Affected Files

App-Code erwartet **≈ 60–70 Zeilen** (Grenze ±250; Tests zählen nicht).

- `Meditationstimer iOS/Models/IntroText.swift` (CREATE, ca. +15): reine Logik, nur Foundation. `static let maxLength = 140`, `normalized(_ raw: String) -> String?` (getrimmt, leer → nil, auf 140 Zeichen gekürzt) und `clamped(_ raw: String) -> String` (kürzt nur die Länge, lässt Leerzeichen beim Tippen stehen).
- `Meditationstimer iOS/Tabs/MeditationTab.swift` (MODIFY, ca. +45): `@AppStorage("introText")`, `@FocusState`, Feld `introField` in `openMeditationCard`, Tastaturknopf „Fertig", `scrollDismissesKeyboard`, Fokus abgeben in `startOpenMeditation`, `introSnapshot` beim Start (wie `bellEverySnapshot`), `RunCard` bekommt in Phase 1 den Satz als Titel mit Kennung `meditation.runIntro`.
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY, ca. +15 Zeilen JSON): zwei neue Schlüssel; „Done" ist vorhanden.

Tests (zählen nicht zur Grenze):

- `LeanHealthTimerTests/IntroTextTests.swift` (CREATE)
- `LeanHealthTimerUITests/IntroTextUITests.swift` (CREATE)

Dokumentation: `openspec/specs/features/meditation-timer.md` (Requirement „Intro Text"), CLAUDE.md Abschnitt Ablauf-Modell um einen Satz (Einstiegstext, Key `introText`).

Unverändert: `Models/FlowSpec.swift`, `Services/TwoPhaseTimerEngine.swift`, Watch-App, Live-Activity-Dateien.

## Festlegungen (Tech Lead)

1. **Speicherung:** `@AppStorage("introText") String`, Standard `""`; fehlender Key = kein Text. Kein SwiftData-Schema, keine Migration.
2. **Normalisierung:** `normalized` trimmt Leerzeichen und Zeilenumbrüche an den Rändern; leer → `nil`; länger als 140 Zeichen → auf 140 gekürzt (Zeichen, nicht Bytes). Beim Tippen kürzt `clamped` über `onChange` auf 140.
3. **Speichern:** Das Feld ist an `introText` gebunden und speichert beim Tippen. Beim Verlassen des Feldes (Fertig, Start) wird der getrimmte Wert zurückgeschrieben; nur Leerzeichen ergibt wieder den Hinweis.
4. **Feld:** `TextField(axis: .vertical)`, `lineLimit(1...3)`, mit Text grau und kursiv (`.callout`, `.secondary`, `.italic()`), ohne Text der Hinweis „✎ Einstiegstext hinzufügen" in Akzentfarbe (blau), antippbar; Antippen setzt den Fokus.
5. **Tastatur:** Toolbar-Knopf „Fertig" (`ToolbarItemGroup(placement: .keyboard)`) beendet den Fokus; `scrollDismissesKeyboard(.interactively)`. Beim Start (`startOpenMeditation`) wird der Fokus abgegeben.
6. **Snapshot:** Beim Start (`beginSessionAfterCountdown`) wird `IntroText.normalized(introText)` in `introSnapshot` gesichert. Die laufende Sitzung nutzt den Snapshot; spätere Änderung wirkt erst bei der nächsten Meditation.
7. **Laufende Sitzung:** Phase „Dauer": Titel = Snapshot, wenn nicht nil, sonst „Meditation"; `lineLimit(3)`, `minimumScaleFactor`. Phase „Ausklang": unverändert „Ausklang". Kennung `meditation.runIntro` nur, wenn der Satz angezeigt wird.
8. **Live Activity / Watch:** `liveActivity.requestStart(title: "Meditation", …)` bleibt unverändert.
9. **Reihenfolge der Zeilen:** Rädchen, `bellRow`, Einstiegstext, Startknopf. Der Startknopf bleibt bei 1 bis 3 Zeilen Text im sichtbaren Bereich (ScrollView der Karte).

## Expected Behavior

- Input: Text im Feld der Karte „Offene Meditation" (bis 140 Zeichen); Start der offenen Meditation.
- Output: Karte zeigt den Satz grau und kursiv (max. 3 Zeilen) oder den blauen Hinweis; in der Phase „Dauer" steht der Satz über dem Ring statt „Meditation"; im Ausklang „Ausklang".
- Side effects: ein neuer AppStorage-Schlüssel `introText` (String, Standard leer); keine neuen Permissions; kein SwiftData-Schema; keine Audio-Dateien; Engine, Watch, Live Activity, HealthKit, Tagebuch unverändert.

### Neue sichtbare Texte (wörtlich, DE / EN)

- Karte ohne Text: „✎ Einstiegstext hinzufügen" / „✎ Add intro text", blau, antippbar → Eingabe. (Das Zeichen „✎" steht im Code vor dem übersetzten Text.)
- Karte mit Text: der Satz selbst, grau und kursiv, höchstens 3 Zeilen; Antippen → ändern.
- Tastatur: Knopf „Fertig" / „Done".
- Laufende Meditation, Phase „Dauer": der Satz statt „Meditation"; Phase „Ausklang": „Ausklang" wie heute; ohne Text: „Meditation" wie heute.

## Kennungen (Accessibility Identifier)

- `meditation.introText`: Feld bzw. Hinweis in der Karte. Label/Value: der gespeicherte Satz, im leeren Zustand der Hinweistext.
- `meditation.runIntro`: Titelzeile der laufenden Sitzung, nur wenn der Satz angezeigt wird (Phase „Dauer").
- `meditation.title` wird nicht neu eingeführt; ohne Text bleibt der Titel wie heute (der UI-Test prüft über `meditation.runIntro` fehlt und `meditation.ring` existiert).

## Startargumente für UI-Tests

- `-introText "<Satz>"` (UserDefaults-Argument, Standard-NSArgumentDomain): belegt `introText` vor dem Start. Kein neuer Code in der App nötig, weil `@AppStorage` das Argument liest.
- Leerer Zustand: kein Argument; der Test setzt zusätzlich `-introText ""` bzw. löscht vor dem Lauf den Wert über das Argument, damit ein früherer Lauf nicht durchschlägt.
- Wie bisher `enable-testing`; die Wiederholung nach App-Neustart nutzt dasselbe Disk-Muster wie die Glocken-Tests (UserDefaults des Simulators bleiben beim Neustart ohne Argument erhalten).

## Acceptance Criteria

„Unit" = `LeanHealthTimerTests/IntroTextTests.swift`, „UI" = `LeanHealthTimerUITests/IntroTextUITests.swift` (Aufruf immer als `Klasse/Methode`, Nachweis nur mit `Executed N tests`, N ≥ 1).

- **AC-1 (Unit): Normalisierung.** Given „  Spüre den Atem.  ", Then „Spüre den Atem."; Given „", „   " oder nur Zeilenumbrüche, Then nil; Given Text mit innen liegenden Leerzeichen/Umbruch, Then innen unverändert. Tests: `testNormalizedTrimsWhitespace`, `testNormalizedEmptyOrWhitespaceIsNil`, `testNormalizedKeepsInnerText`.
- **AC-2 (Unit): Zeichengrenze.** Given 140 Zeichen, Then unverändert; Given 141 und 300 Zeichen, Then genau 140; Given Emoji/Umlaute am Rand (Zeichen, nicht Bytes), Then Kürzen trennt kein Zeichen. `clamped` lässt ein führendes/endendes Leerzeichen beim Tippen stehen. Tests: `testNormalizedKeepsExactly140`, `testNormalizedCutsTo140`, `testNormalizedCountsCharactersNotBytes`, `testClampedKeepsTrailingSpace`.
- **AC-3 (UI): Hinweis ohne Text.** Given leerer Zustand, When Tab „Meditation", Then existiert `meditation.introText` mit dem Hinweis „✎ Einstiegstext hinzufügen" (EN „✎ Add intro text"), und seine Oberkante liegt unter `meditation.bellInterval` und über dem Startknopf. Test: `testHintShownWithoutText`.
- **AC-4 (UI): Eingabe und Fertig.** Given leerer Zustand, When Hinweis antippen, „Spüre den Atem." tippen, „Fertig" antippen, Then ist die Tastatur weg und `meditation.introText` zeigt den Satz. Test: `testTypingAndDoneSavesSentence`.
- **AC-5 (UI): Nur Leerzeichen.** Given leerer Zustand, When nur Leerzeichen eingegeben und „Fertig", Then zeigt `meditation.introText` wieder den Hinweis. Test: `testWhitespaceOnlyKeepsHint`.
- **AC-6 (UI): Vorbelegt, drei Zeilen.** Given `-introText` mit langem Satz, Then zeigt die Karte den Satz (kein Hinweis) und der Startknopf ist weiter sichtbar und antippbar. Test: `testPrefilledSentenceShownAndStartVisible`.
- **AC-7 (UI): Sitzung zeigt Satz.** Given gespeicherter Satz, When Meditation gestartet (Phase „Dauer"), Then existiert `meditation.runIntro` mit dem Satz und ein Text „Meditation" als Titel fehlt. Test: `testRunningSessionShowsSentenceInsteadOfTitle`.
- **AC-8 (UI): Ohne Text wie heute.** Given kein Text, When Meditation gestartet, Then zeigt die Sitzung den Titel „Meditation", `meditation.runIntro` existiert nicht und `meditation.ring` existiert. Test: `testRunningSessionWithoutTextShowsMeditationTitle`.
- **AC-9 (UI): Ausklang unverändert.** Given gespeicherter Satz und kurze Dauer (Testweg über `-phase1Minutes 1 -phase2Minutes 1`, Wechsel abwarten), When die Phase „Ausklang" läuft, Then steht dort „Ausklang" und `meditation.runIntro` existiert nicht. Test: `testClosingPhaseShowsClosingTitle`.
- **AC-10 (UI): Satz bleibt gespeichert.** Given eingegebener Satz, When App beendet und neu gestartet (ohne `-introText`-Argument und ohne Reset der UserDefaults), Then zeigt die Karte weiter den Satz. Test: `testSentencePersistsAfterRelaunch`.
- **AC-11 (UI): Ändern.** Given gespeicherter Satz, When Satz antippen, löschen, neuen Satz tippen, „Fertig", Then zeigt die Karte den neuen Satz. Test: `testEditingReplacesSentence`.
- **AC-12 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; App-Code-Diff höchstens 250 Zeilen (erwartet 60–70), keine Funktion über 50 Zeilen; `IntroText.swift` importiert nur `Foundation`; `FlowSpec.swift`, `TwoPhaseTimerEngine.swift` und Watch-Dateien unverändert (Diff leer); bestehende Tests (`IntervalBellsUITests`, `BackgroundMeditationUITests`, `FlowSpecBridgeTests`) grün; Protokoll `Executed N tests` mit N ≥ 1.

## Randfälle

- **Text mit Zeilenumbruch:** erlaubt (Feld mehrzeilig); Anzeige begrenzt auf 3 Zeilen, in der Sitzung mit Schriftverkleinerung.
- **Langer Text über 140 Zeichen (Einfügen):** wird auf 140 gekürzt.
- **Änderung des Textes während der Meditation:** nicht möglich (Karte verdeckt); der Snapshot gilt ohnehin.
- **Tastatur offen und Start getippt:** Fokus wird abgegeben, die Meditation startet normal; Health-Prüfung und Vorlauf-Countdown unverändert.
- **Vorlauf-Countdown > 0:** zeigt keinen Satz; der Satz erscheint erst mit der laufenden Sitzung.
- **Altbestand:** `introText` fehlt → leer; keine Migration.
- **Bewegung reduzieren / Dunkel / Hell / große Schrift:** Satz bleibt lesbar (`.secondary`, Systemfarben); bei großer Schrift greift `minimumScaleFactor` in der Sitzung, die Karte wird höher (ScrollView).

## Test Plan

- [ ] Unit (`IntroTextTests`, neu): AC-1, AC-2. Beweisen Nutzen: leer/nur Leerzeichen liefert nil (keine leere Anzeige), Grenze exakt bei 140.
- [ ] UI (`IntroTextUITests`, neu): AC-3 bis AC-11. Vorbelegung über `-introText`, Start der Meditation mit den vorhandenen Health-Blatt-Helfern aus `HealthSheetHelper.swift`. Aufruf: `./Scripts/run-uitests.sh IntroTextUITests/<Methode>`.
- [ ] RED-Beleg: neue Tests scheitern zuerst (Typ `IntroText` und Kennungen fehlen).
- [ ] Bestand grün: `IntervalBellsUITests`, `BackgroundMeditationUITests`, `FlowSpecBridgeTests`.
- [ ] Walk-Test als Nutzer im Simulator vor Übergabe: Satz in der Karte schreiben, „Fertig", Start, Satz über dem Ring sehen, Ausklang abwarten („Ausklang"), App neu starten (Satz noch da), Screenshots Hell und Dunkel (kein Gerät von Henning).

## Definition of Done

- [ ] AC-1 bis AC-12 erfüllt, alle neuen Unit- und UI-Tests grün (`Executed N tests`, N ≥ 1)
- [ ] Bestehende Unit- und UI-Tests der Meditation grün
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code ≤ 250 Zeilen, keine Funktion > 50 Zeilen
- [ ] DE/EN-Texte in `Localizable.xcstrings` übersetzt (keine Großbuchstaben-Schlüssel im Debug)
- [ ] Walk-Test im Simulator mit Screenshots Hell/Dunkel
- [ ] `openspec/specs/features/meditation-timer.md` um Requirement „Intro Text" ergänzt, CLAUDE.md-Abschnitt Ablauf-Modell ergänzt

## Lokalisierung

Datei `Meditationstimer iOS/Localizable.xcstrings`, Schlüssel = englischer Quelltext, DE und EN mit `"extractionState": "manual"` und `"state": "translated"` (sonst erscheinen Schlüssel im Debug-Build in Großbuchstaben, Memory Bug 38):

- „Add intro text" / „Einstiegstext hinzufügen" (das „✎ " steht im Code vor dem Text)
- „Intro text" / „Einstiegstext" (Barrierefreiheits-Label des Feldes)
- „Done" / „Fertig": Schlüssel ist bereits vorhanden, Übersetzung prüfen, nicht doppelt anlegen.

## Spec-Ergänzung

In `openspec/specs/features/meditation-timer.md` kommt (Phase Doku) ein Requirement „Intro Text": optionaler Satz (höchstens 140 Zeichen) auf der Karte „Offene Meditation", in der Phase „Dauer" über dem Ring an Stelle des Titels, im Ausklang unverändert, leer = keine Anzeige, Speicherung `introText`, Watch und Live Activity unverändert.

## Risiken

- **Platz in der Karte:** Die Karte ist mit zwei Rad-Pickern hoch; drei Zeilen Text dürfen den Startknopf nicht aus dem erreichbaren Bereich drücken. Abgesichert durch AC-6 und Scroll der Seite.
- **Tastatur in ScrollView mit Rad-Pickern:** Fokus und Schließen (Fertig, Wischen, Start) werden in AC-4/AC-6 getestet; bei Problemen wird der Fokus über `@FocusState` gelöst, nicht über ein eigenes Blatt.
- **Simulator-Tastatur in UI-Tests:** Hardware-Tastatur kann Eingaben stören; Test tippt über `typeText` nach Fokus und prüft den gespeicherten Wert, nicht Tastaturdetails.
- **Pflicht „Satz bleibt":** Test AC-10 muss echten Neustart ohne `-introText` fahren, sonst prüft er nur das Argument.
- **Budget:** erwartet 60–70 Zeilen App-Code; bei Überschreitung von 250 STOP und Rückfrage.

## Alternativen (verworfen)

- **E1-alt, Bildschirm „Ankommen" nach dem Start:** vom PO verworfen (verzögert den Start, kollidiert mit Vorlauf-Countdown, ca. 100–130 Zeilen).
- **E2-alt, Zeile „💬 Einstieg" mit Blatt:** vom PO verworfen.
- **E3-alt, Satz nur vor dem Start:** vom PO verworfen.
- **Satz als `FlowStep.text` über die Brücke:** verworfen für diese Runde (kein Leser), siehe Architektur-Entscheidung.

## Changelog

- 2026-12-05: Initial spec created (Issue #168, Epic #160 G8)
