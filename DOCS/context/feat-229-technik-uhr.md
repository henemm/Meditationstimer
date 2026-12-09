# Kontext: feat-229-technik-uhr (#229, Restabschluss Runde 1)

## Auftrag (Tech Lead, 2026-12-09)
Rest von S12 (#229) im Auto-Modus. Offen und nicht an #246/#247 verwiesen: AC-8, AC-17 bis AC-19 (AC-13 bis AC-16 in Schnitt 0 erledigt, PR #236), AC-31 bis AC-35. Reihenfolge laut Auftrag: zuerst AC-31 (hörbare Technik) und AC-33 (feste Uhr), je mit rotem Test.

## Rundenschnitt (Regel „Runde je Schnitt“, Grenze 250 Zeilen / 5 Dateien App-Code)
| Runde | Inhalt | Begründung |
|---|---|---|
| 1 (dieser Workflow) | AC-31 hörbare Technik | eigenständig, App-Code in 3–4 Dateien |
| 2 | AC-33 feste Uhr im Testmodus | berührt Zeitquelle in mehreren App-Dateien (NoAlc-Eintrag, Tracker-Reiter, Kartenfortschritt) und vier UI-Testklassen; zusammen mit Runde 1 über 5 Dateien |
| 3 | AC-32, AC-19, AC-17, AC-34, AC-35 | überwiegend Tests, Prüfskripte, Dienst |
| 4 | AC-8 / AC-18 Gesamtabschluss | nach Schließen von #246, #247 |

Der Workflow-Name nennt „uhr“, weil er vor dem Schnitt vergeben wurde; Umfang dieser Runde ist nur AC-31.

## AC-31: betroffene Stellen (Stand 8e45f7a)
Prüfwerte als `accessibilityValue`, im ausgelieferten Build gesetzt und für VoiceOver hörbar:

| Stelle | Kennung | Wert |
|---|---|---|
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:235` | `challengeStartsOn` | Datum `yyyy-MM-dd` |
| `:262` | `challengeDayLabel` | `dayValue` („1/3 2/7“) |
| `:338` | `challengeDoneState` | Skalawert |
| `:362` | `challengeWeekDots_<id>` | „x/o/-“ |
| `:367` | `challengeWeekLine_<id>` | „2/3“ |
| `:397` | `challengeDots` | „x/o/-“ |
| `:399` | `challengeGoalLine_<id>` | `goalValue` („meditation:15“, „tracker:<Name>“) |
| `:409` | `challengeMoment` | „day“/„evening“ |
| `Meditationstimer iOS/Views/DayDetailSheet.swift:463,478` | `dayDetail.habitValue.<uuid>` | „filled“/„empty“ |

Weitere Fundstellen außerhalb des AC-Wortlauts, gleiche Art:
- `Meditationstimer iOS/UI/CircularRing.swift:93` `meditation.bellMark.<n>` „past“/„upcoming“ (Meditation; eigenes Element, im Release hörbar).
- Bereits richtig gelöst (Vorbild): `Tabs/AtemView.swift:716–722` `atem.session.liveStep` nur `#if DEBUG` + `enable-testing`; `SmartRemindersView.swift:598` Diagnose nur mit Startargument.
- Unbedenklich (sprechender, lokalisierter Text): `CalendarView.swift:595` „markiert“, `HabitStripView.swift:92` „ausgewählt“.

Testmodus-Erkennung im Code: `ProcessInfo.processInfo.arguments.contains("enable-testing")` (`Meditationstimer_iOSApp.swift:80`, `ClaudeSync.swift:37`, `ClaudeWiring.swift:15,58`). Alle UI-Tests, die diese Werte lesen, starten mit `enable-testing` (direkt oder über `KetteUITestCase.swift:123,167`, `KetteMeditationHilfe.swift:241`).

UI-Testklassen, die die Werte lesen: ChallengeBeenden, ChallengeHeuteKarte, ChallengeQuelle, ChallengeStufen, DayDetailHabits, IntervalBells, KarteFrageSkala, KarteWoche, KetteKarte, KetteMeditationAblauf/Klang/Hilfe, KetteStufenplan, KetteUITestCase(+Tracker), KetteZielStufe, MeditationLieferung. Sie bleiben unverändert, solange der Testmodus die Werte weiter setzt.

## Abhängigkeiten / Grenzen
- Dateien von #246 (Erinnerung) und #247 (Meditation- und Workout-Tests) nicht anfassen. App-Code `CircularRing.swift` ist keine Testdatei; Meditation-UI-Tests bleiben unberührt.
- Rechnerweite Sperren `/tmp/heavy-build.lock`, `/tmp/loose-ends-testlauf.lock` je Lauf.
- Kein neuer sichtbarer oder hörbarer Text ohne PO-Wortlaut: Elemente, die ohne Prüfwert nichts Sinnvolles sagen, dürfen nicht stumm-leer im Baum hängen.

## Analysis

### Ziel vor Ticket (Bereich, Baustein)
Bereich Gewohnheiten (Karten, Tagesansicht) plus eine gleichartige Stelle in Meditation (Glockenmarken am Ring). Baustein: fester Rahmen der Darstellung; die App kann alles schon, nur VoiceOver liest Prüfwerte der Tests vor. Echter Unterschied: Blinde und sehbehinderte Nutzer hören im ausgelieferten Build keine Technikwerte mehr. Keine neue Fähigkeit, keine Lieferung von Claude betroffen (Lieferprobe entfällt: reine Barrierefreiheits-Korrektur, kein Inhalt des Vertrags).

### Root Cause
`.accessibilityValue(<Prüfwert>)` wird bedingungslos gesetzt (Stellen siehe Tabelle oben). Zwei reine Prüf-Elemente (`challengeDots`, `challengeWeekDots_<id>`, je `children: .ignore` ohne Label) und `meditation.bellMark.<n>` tragen nur den Wert und sind ohne ihn leere Elemente.

### Ansatz (Empfehlung, Variante A)
- Neue Datei `Meditationstimer iOS/UI/TestProbe.swift`: `enum TestProbe { static func isActive(arguments:) -> Bool }` (reine Funktion, Vorbild `ClaudeSync.isSilent(arguments:environment:)`) und View-Modifier `.testProbe(_ value: String)`: im Testmodus `accessibilityValue(value)`, sonst unverändert.
- `.probeOnly()` für reine Prüf-Elemente (Punktreihen, Glockenmarken): außerhalb des Testmodus `accessibilityHidden(true)`; Tageszeile und Wochenzeile tragen dieselbe Information sprechend.
- Ersetzt die neun Prüfwerte in `ChallengeTodayCard.swift`, zwei in `DayDetailSheet.swift`, einen in `CircularRing.swift`. Sonnen-/Mondzeichen bei `challengeMoment` für VoiceOver verborgen (sonst „☀︎ Tagsüber“).
- Kein `#if DEBUG`: Release bekommt kein Startargument; Unit-Test bleibt in jeder Konfiguration möglich.
- Kein neuer Text: alle sprechenden Beschriftungen haben bereits DE und EN (geprüft: Tag x von y, Stufe…, x von y diese Woche, Tagsüber/Abends, kein Eintrag, Erledigt, ✓ n von 5, Startet am %@.).

### Tests (rot zuerst)
- Unit: `TestProbe.isActive` ohne/mit `enable-testing`; Modifier-Wirkung über die reine Funktion.
- Unit: EN-Einträge der sprechenden Schlüssel in `Localizable.xcstrings` vorhanden und übersetzt.
- UI-Tests bleiben unverändert und belegen, dass der Testmodus die Werte weiter setzt (Stichprobe: KetteKarte, KarteWoche, DayDetailHabits, IntervalBells).
- Rotbeleg: Unit-Test „ohne Testmodus kein Wert“ scheitert heute, weil `TestProbe` fehlt (Kompilierfehler zählt nicht als Rot → zuerst leeres Gerüst mit falscher Rückgabe? Nein: Test prüft eine Hilfsfunktion der Karte, die den Wert für eine gegebene Argumentliste liefert; heute gibt es sie nicht). Entscheidung in der Spec.

### Umfang
4 Dateien App-Code (1 neu), ca. 40 Zeilen; 2 Testdateien. Innerhalb der Grenze. Dateien von #246/#247 unberührt (CircularRing ist App-Code, Meditation-UI-Tests unverändert).

### Alternativen
| Variante | App-Dateien | UI-Tests betroffen | Bewertung |
|---|---|---|---|
| A Modifier + reine Funktion (gewählt) | 3 + 1 neu | 0 | testbar, sauber |
| B nur `#if DEBUG` | 3 | 0 | kein Unit-Beleg „fehlt ohne Testmodus“ möglich |
| C Wert in Kennung kodieren | 3 | ~16 | widerspricht „UI-Tests unverändert“ |
Kippen würde A, wenn Tests künftig im Release-Build liefen (dann bräuchte es eine Umgebungsvariable statt Argument).

### Risiko
Niedrig: nur Barrierefreiheits-Attribute; sichtbare Oberfläche unverändert (kein Entwurf nötig, nichts Sichtbares gestaltet).
