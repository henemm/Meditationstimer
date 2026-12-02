# Adversary Dialog — feat-163-atem-halten
Spec: DOCS/specs/features/feature-163-atem-halten.md
Datum: 2026-12-02 17:00

## Checkliste
- [x] Input: ein Preset mit mindestens einem Halte-Abschnitt (im Editor angelegt oder gespeichert); Tipp des Nutzers auf den Ring.
- [x] Output: Haltenanzeige mit hochlaufender Zeit; nach dem Tipp weiter zum nächsten Abschnitt oder Übungsende; „Gehalten: m:ss“ sichtbar; Tagebucheintrag mit `holdSeconds`.
- [x] Side effects: `SessionDiaryEntry.holdSeconds` (optional) neu; Live-Activity-Endzeit nach dem Tipp angepasst. Kein neuer Speicher-Schlüssel, keine Berechtigung, kein Audio. Claude-Abschrift (`TranscriptBuilder`) unverändert; Claude sieht Halte-Abschnitte und Haltezeiten erst mit G19/G20.
- [x] **AC-1 (Alt-JSON):** Given JSON eines Presets und Abschnitts ohne `untilTap`, When es dekodiert wird, Then ist `untilTap == nil` und alle Felder sind unverändert.
- [x] **AC-2 (Rundreise):** Given ein Preset mit normalen Abschnitten und einem Halte-Abschnitt, When es kodiert und dekodiert wird, Then ist das Ergebnis gleich.
- [x] **AC-3 (Dauer):** Given ein Preset mit Halte-Abschnitt, Then zählt der Halte-Abschnitt 0 zu `totalSeconds`; Presets ohne Halte-Abschnitt liefern unveränderte Werte.
- [x] **AC-4 (Brücke):** Given ein Halte-Abschnitt, When `FlowSpec(preset)` gebildet wird, Then enthält der `FlowSection` genau einen Schritt `holdOut` mit `seconds` 0, `untilTap: true`, `rounds` 1. Die Golden-Tests aus #161 und #162 bleiben byte-gleich grün (`untilTap == nil` wird nicht kodiert).
- [x] **AC-5 (Cursor):** Given ein Preset mit Halte-Abschnitt in der Mitte oder am Ende, Then liefert der Cursor den Tipp-Schritt genau einmal an der richtigen Stelle und danach den nächsten Abschnitt oder „fertig“.
- [x] **AC-6 (Tipp-Schritt endet nie von selbst):** Given ein laufender Halte-Schritt, When beliebig viel Zeit vergeht oder die App in den Hintergrund und zurück wechselt, Then endet das Halten nicht, bis der Nutzer tippt; die angezeigte Zeit stimmt über das `phaseStart`-Datum.
- [x] **AC-7 (Fehltipp-Sperre):** Given ein Tipp in der ersten Sekunde nach Beginn des Haltens, Then wird er ignoriert; ein Tipp danach beendet das Halten.
- [x] **AC-8 (Anzeige):** Given der Halte-Schritt läuft, Then zeigt `atem.session.sectionLabel` „Abschnitt n von m · Luft anhalten“, die Ringmitte „m:ss“ hochlaufend plus „Tippen zum Beenden“; nach dem Tipp steht „Gehalten: m:ss“ (`atem.session.heldLabel`) bis zum Übungsende.
- [x] **AC-9 (Letzter Schritt):** Given das Halten ist der letzte Schritt, When der Nutzer tippt, Then schließt die Übung sofort wie heute; es gibt keine zusätzliche Ergebnisanzeige.
- [x] **AC-10 (Tagebuch):** Given eine Sitzung mit Halten, Then enthält der Tagebucheintrag `holdSeconds` mit der gehaltenen Zeit je Halten in Reihenfolge; ohne Halten ist `holdSeconds == nil`. Altbestand ohne Feld dekodiert unverändert.
- [x] **AC-11 (Abschrift unverändert):** Given Tagebucheinträge mit und ohne `holdSeconds`, Then ist die Ausgabe von `TranscriptBuilder` für beide gleich zum bisherigen Format (kein `holdSeconds` in der Abschrift, Schema bleibt gültig).
- [x] **AC-12 (Editor):** Given der Editor, When „＋ Halten bis Tippen“ (`atem.editor.addHold`) getippt wird, Then entsteht ein Halte-Abschnitt mit Zeile „Halten bis Tippen“, im Detail nur „Abschnitt entfernen“; „Gesamtdauer“ zeigt „≈ m:ss min + Halten“; höchstens 5 Abschnitte inklusive Halte-Abschnitte, bei 5 entfallen beide Hinzufügen-Zeilen; „＋ Abschnitt hinzufügen“ kopiert den letzten normalen Abschnitt.
- [x] **AC-13 (Live Activity):** Given nach dem Tipp, Then wird die Endzeit mit `liveActivityEndDate(…, held:)` um die gehaltene Zeit neu gerechnet; bestehende Aufrufe mit Standardwert 0 liefern denselben Zeitpunkt wie heute.
- [x] **AC-14 (Regression):** Alle bestehenden Unit-Tests und `test_breathingExercise_backgroundForeground_sessionStillRunning` bleiben grün.
- [x] **AC-15 (Umfang):** Produktiv-Diff höchstens 250 Zeilen App-Code; keine neue Audiodatei.

## Dialog

### Runde 1
**Adversary:**
Belege je Punkt (Code und Test-Output):
- Input/Output: Tipp-Fläche `atem.session.holdTap` als Overlay nur bei `isHold`, `endHold()` -> `advance()`; Unit-Suite 767 Tests, 0 Fehler (test-run-output.txt, nach letzter Änderung an AtemView 16:03 gelaufen 16:16); UI-Klasse AtemSectionsUITests 11/11 passed.
- Side effects: `holdSeconds: [Int]?` optional, kein neuer Speicher-Schlüssel; `TranscriptBuilderTests.testAC11_163_HoldSecondsNichtInDerAbschrift` passed.
- AC-1/2/3/4/5/10/11/13: je ein passender Unit-Test passed (testAC1_163_..., testAC2_163_..., testAC3_163_..., testAC4_163_..., testAC5_163_..., testHoldSeconds..., testAC13_163_...).
- AC-6: Tipp-Schritt endet nie von selbst. Der einzige Beender ist `checkPhaseProgress` -> `AtemView.stepIsFinished`: `step.untilTap != true && ...` (AtemView.swift, stepIsFinished). Es gibt keine scenePhase-/Foreground-Behandlung (Kommentar Zeile 441); die Anzeige liest `phaseStart` und `Date`, also stimmt die Zeit nach Hintergrund. BEWIESEN.
- AC-7: `holdTapAccepted` nutzt `>= 1.0` mit `Date()` in `endHold()`; Doppeltipp: `advance()` setzt `phaseStart = Date()` synchron, der zweite Tipp fällt wieder in die Sperre. BEWIESEN (testAC7_163_FehltippSperreEineSekunde).
- AC-13: `onPhaseChanged` rechnet `liveActivityEndDate(..., held: holds.reduce(0,+))`; `endHold` hängt an `holds` vor `advance()` an, daher enthält die Neuberechnung die gerade beendete Haltezeit. Ist das Halten der letzte Schritt, entfällt das Update (Live Activity endet in endSession). BEWIESEN.
- AC-14: BackgroundMeditationUITests test_breathingExercise_backgroundForeground_sessionStillRunning passed (test-regression-ac14-output.txt, Suite passed 17:02:06).
- AC-15: `git diff --stat b04d40a -- 'Meditationstimer iOS/'`: 4 Dateien, 145 Einfügungen, 40 Löschungen = 185 Zeilen inklusive 6 Zeilen Stringkatalog; unter 250. Keine neue Audiodatei (git status: keine Binärdatei).

Nebenänderung Throttle in `startTimer` (bei `untilTap` nur bei Sekundenwechsel neu zeichnen): Von der Spec nicht ausdrücklich gedeckt, aber mit Spec vereinbar. Folgen: `checkPhaseProgress` läuft beim Halten höchstens einmal je Sekunde; das ist harmlos, weil ein Tipp-Schritt nie von selbst endet. Beim Wechsel Halten -> normaler Schritt greift der Throttle nicht mehr (cursor ist schon weiter). Beim Eintritt ins Halten ist `currentTime` bis zu 1 s alt, die Anzeige rechnet über `max(0, ...)` und zeigt 0:00. Nebenwirkung: `FlowSpec(preset)` wird jetzt auch in jedem 50-ms-Tick neu gebaut (`spec` ist berechnete Eigenschaft); geringe Mehrlast. Urteil: akzeptabel, kein Spec-Verstoß.

Befunde:
1. Letzter Abschnitt entfernbar: Ein Halte-Abschnitt allein (Normal-Abschnitt entfernt) landet in `sectionList` (Bedingung `sections.first?.untilTap != true`) mit Knopf "Abschnitt entfernen". Wird auch er entfernt, ist `sections` leer. Dann greift der Flach-Zweig (`sections.count < 2 && first?.untilTap != true`) mit toten Rädern (`value(0,...)` liefert 0 und ignoriert Eingaben), und "Sichern" ruft `withSections([])` auf, das `guard let first ... else { return self }` unverändert zurückgibt: die Entfernung geht beim Sichern verloren. In #162 war das nicht erreichbar (Entfernen nur ab 2 Abschnitten). Von keinem AC erfasst.
2. Vorgaben-Karte: Beginnt ein Preset mit einem Halte-Abschnitt, zeigt `preset.rhythmString` "0-0-0-0" und `totalDurationString` "≈ 0 sec" (AtemView.swift Zeilen 296 und 397-399). Von keinem AC erfasst, nur Anzeige.
3. Haltezeit geht verloren, wenn die gesamte Sitzung höchstens 3 s dauert (`sessionStart.distance(to: endDate) > 3` vor `SessionDiary.record`); Altregel, hier trifft sie ein Halte-Only-Preset mit kurzem Tipp. Beim manuellen Abbruch mitten im Halten wird die laufende Haltezeit nicht gespeichert (nicht in der Spec geregelt).
4. Einzelner Halte-Abschnitt (Preset mit genau einem Abschnitt): `spec.sections.count > 1` verbirgt `atem.session.sectionLabel`, "Luft anhalten" erscheint dann nicht; Spec nennt das Label nur mit "n von m".
**Implementierer:**


### Runde 2
**Adversary:**
Nachprüfung der Gegenposition "alles in Ordnung": Die Befunde 1 und 2 sind aus dem Code ableitbar, aber nicht als Test belegt; der Simulator war durch den AC-14-Lauf belegt. Befund 1 ist erreichbar: Normal-Abschnitt hinzufügen, "＋ Halten bis Tippen", Abschnitt 1 entfernen, Halte-Abschnitt aufklappen, entfernen. Alle 18 Checklistenpunkte sind durch Tests oder Code-Pfad belegt; die Befunde liegen außerhalb der ACs.
**Implementierer:**


## Herkunft der Vorbedingungen

Vorbedingung: Ein Halte-Abschnitt allein (Befund 1) entsteht nur durch Entfernen des Normal-Abschnitts im Editor; Herkunft: Nutzeraktion im Editor, nicht aus gespeichertem Altbestand.
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:53 (Brücke Halte-Abschnitt -> ein Schritt holdOut, untilTap true)
Code reference: Meditationstimer iOS/Models/SessionDiary.swift:55 (holdSeconds leer -> nil, negative auf 0 geklemmt)
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:763 (checkPhaseProgress über stepIsFinished, Tipp-Schritt endet nie von selbst)
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:945 (Befund 1, Flach-Zweig bei leerem sections)

## Verdict

**AMBIGUOUS**

Alle Acceptance Criteria AC-1 bis AC-15 sind belegt (767 Unit-Tests, 11/11 AtemSectionsUITests, AC-14-Regression grün, Diff 185 Zeilen). Offen sind vier Randbefunde außerhalb der ACs (siehe Runde 1), vor allem das Entfernen des letzten Halte-Abschnitts im Editor, das beim Sichern verloren geht.
