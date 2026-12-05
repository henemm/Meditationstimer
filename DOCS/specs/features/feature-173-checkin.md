---
entity_id: feature-173-checkin
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
workflow: feat-173-checkin
issue: 173
epic: 160
parent: tageskarte
---

# Check-in: eigene Frage, Skala 1–5, Notiz (#173, Epic #160 G13)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Henning legt eine tägliche Frage an („Wie erholt bist du aufgewacht?“) und beantwortet sie jeden Tag mit einer Zahl von 1 bis 5, auf Wunsch mit Notiz. Die Antwort steht danach im Kalender-Tagesblatt am jeweiligen Tag.

Der Check-in ist keine neue Kartenart, sondern dieselbe Tageskarte wie die Frage-Karte einer Challenge (#170), nur ohne Plan (täglich) und mit der Antwortart „Skala 1–5 + Notiz“. Die Tageskarte kennt damit drei Antwortarten: keine (Impuls), Notiz (Frage), Skala + Notiz (Check-in). Weitere Antwortarten kommen später als neuer Fall dazu, nie als neue Kartenart.

Was Henning merkt: Unter „Tracker hinzufügen“ gibt es die Vorlage „Check-in“. Danach steht oben im Abschnitt „Heute“ eine Karte mit seiner Frage, den Knöpfen 1–5, einem Notizfeld und „Abschließen“. Der Check-in steht nicht mehr in der Gewohnheiten-Liste darunter.

## Source

- Analyse und PO-Entscheidung 2026-12-05 (verbindlich, ersetzt die zuvor empfohlene Variante A): `DOCS/context/feat-173-checkin.md`
- Entwurf (Variante B gewählt, A verworfen): `DOCS/artifacts/feat-173-checkin/index.html`
- Modell: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Check-in = Tageskarte ohne Plan, `.levels` plus Notiz, kein Schema V3)
- Vorbild und Wiederverwendung: `DOCS/specs/features/feature-170-tageskarte-frage.md` (Notizfeld `challengeInlineNote`, Schreiben, Fehlerfall, `submitInlineNote`)
- Notiz-Normalisierung: `ChallengeProgress.normalizedNote` (`Services/ChallengeProgress.swift`)

## PO- und Tech-Lead-Entscheidungen (2026-12-05, verbindlich)

1. **Generisch:** Eine Tageskarte (`ChallengeTodayCard`), eine Antwortart je Karte: `none`, `note`, `scale`. Das Notizfeld der Frage-Karte wird wiederverwendet, es gibt kein zweites.
2. **Zwei Quellen** füttern die Karte: Challenge-Tag (bestehend, Schreiben über `ChallengeEntryWriter`) und Check-in-Tracker (neu, täglich, Schreiben über `TrackerManager.logEntry`).
3. **Datenmodell ohne Schema V3:** Check-in = `.levels`-Tracker mit fester Konstante `TrackerLevel.checkInLevels`, Erkennung `Tracker.isCheckIn` am Key-Präfix `checkin`, Frage = `tracker.name`.
4. **Ein Eintrag je Tag:** Eine neue Antwort am selben Tag ersetzt die alte.
5. **Ort:** Check-ins stehen oben im Abschnitt „Heute“ und nicht mehr in der Gewohnheiten-Liste. Gefiltert wird nur in der Liste von `TrackerTab`, nicht in `ChallengeTrackerFilter.visible` (Kalender und Tagesblatt zeigen sie weiter).
6. **Bearbeiten** über „•••“ auf der Karte im bestehenden `TrackerEditorSheet`; Stufen-Editor für Check-ins ausgeblendet, Namensfeld heißt „Frage“.
7. **Nicht enthalten:** Stimmung/Dankbarkeit als Check-in (G14), Claude-Lieferweg `tracker_create` für Check-ins (Gruppe F).

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine neue; stützt sich auf ADR 0001 (Präzisierung 2026-12-05: „Check-in ist dieselbe Tageskarte ohne Plan, nie neue Kartenart“).

**Entscheidung:** Die Tageskarte bekommt eine Antwortart (`ChallengeTodayItem.AnswerKind`: `none`, `note`, `scale`) und eine Quelle (Challenge oder Check-in-Tracker). Kein neues Schema, keine neue Tabelle. Die Frage steht im Tracker-Namen, die Stufen sind eine feste Konstante.

**Alternativen (verworfen):**
- **Variante A**, eigene Check-in-Karte in der Tracker-Liste (`TrackerRow.checkInLayout`): weniger Umbau (~120 Zeilen), aber zweite Karte als Sonderfall; widerspricht „nie neue Kartenart“.
- **Eigenes Feld oder `TrackerSchemaV3`** für die Frage: zweiter Datenpfad ohne Nutzen für diese Runde, braucht Migrationsstufe.
- **Check-in als Challenge mit `kind: scale`:** vermischt Plan (begrenzte Tage) mit täglicher Wiederkehr; verworfen, weil der Check-in keinen Plan hat. Bleibt für die Lieferung durch Claude denkbar (Gruppe F).

## Scope

In Scope (nur App-Code):

- Modell: `TrackerLevel.checkInLevels`, `Tracker.isCheckIn`, Vorlage „Check-in“, Vorlagen-Kategorie `checkIn`.
- Tageskarte: Antwortart und Quelle, Karte für Check-ins (Kopfzeile, Frage, Knöpfe 1–5, Notizfeld, „Abschließen“, Zustand nach der Antwort, erneut antworten, „•••“).
- Schreiben: `CheckInWriter` (Ersetzen am selben Tag, Normalisierung der Notiz, Fehlerfall).
- Tracker-Reiter: Check-ins aus der Liste herausfiltern (Liste, Höhe, Sortier-Knopf, Verschieben), als Karten in „Heute“ einspeisen, Bearbeiten öffnen.
- Tagesblatt-Anzeige: „n von 5“, Notiz in Anführungszeichen (über `TrackerDayEntries`, `DayDetailSheet` bleibt unverändert).
- Bearbeiten-Blatt: Stufen- und Integrations-Bereiche ausblenden, „Frage“.
- Anlegen: Abschnitt „Check-in“ unter „Tracker hinzufügen“.
- Lokalisierung DE/EN.

Nicht enthalten:

- Stimmung/Dankbarkeit als Check-in (G14).
- Lieferweg `tracker_create` für Check-ins, Vertrag, Dienst (Gruppe F).
- Erinnerungen an einen Check-in (der Erinnerungsbereich im Bearbeiten-Blatt bleibt, wie er ist; keine eigene Arbeit dafür).
- Kalenderring, Gewohnheitsleiste, Widget, Flamme/Serie für Check-ins.
- Auswertung („Verlauf der Zahlen“), eigene Skala-Beschriftungen („schlecht … gut“), Wertebereich ungleich 1–5.
- Änderung an `ChallengeCompleteSheet`, `ChallengeEntryWriter`, `ChallengeTrackerFilter`, `DayDetailSheet`, `CalendarView`, `TrackerRow`, `TrackerSchema`.
- Schema-Änderung, neue Berechtigungen, neue AppStorage-Schlüssel.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| #170 Tageskarte Frage (Notizfeld, `submitInlineNote`, Kennungen) | Voraussetzung | auf main |
| ADR 0001 Inhaltsmodell | Modell | gültig |
| `TrackerManager.logEntry` (Schreiben, Erinnerungs-Abbruch) | bestehend, unverändert | ja |
| `ChallengeProgress.normalizedNote` (Notiz einzeilig, ≤ 300, leer → nil) | bestehend, unverändert | ja |
| G14 Stimmung/Dankbarkeit, Gruppe F (Lieferweg) | nachgelagert | offen |

## Affected Files

App-Code, erwartet **≈ 215–235 Zeilen** (Grenze 250, Tests zählen nicht). Sechs Swift-Dateien (vom PO freigegeben), keine neu, dazu eine Daten-Datei:

| Datei | Änderung | LoC ca. |
|---|---|---|
| `Services/TrackerModels.swift` | MODIFY: `TrackerLevel.checkInLevels` (5 Stufen), `Tracker.isCheckIn` (Key-Präfix `checkin` am ersten Level), Vorlage „Check-in“ in `TrackerPreset.all`, `PresetCategory.checkIn`, Standardfrage in `createTracker()` | +28 |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: `ChallengeTodayItem` um `answer`, `trackerID`, `scaleValue` (Quelle und Antwortart), `ChallengeTodayState.checkInItems(...)` und `listTrackers(from:)`, `CheckInWriter`, Karten-Ansicht für Check-ins (Kopfzeile, Knöpfe, Zustand nach Antwort, erneut antworten, „•••“), `ChallengeTodaySection` mit `onEdit` | +130 |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY: Liste, Höhe, Sortier-Knopf, Verschieben auf `listTrackers`; Check-in-Karten an `challengeItems` anhängen; `onEdit` öffnet den Editor | +25 |
| `Services/TrackerDayEntries.swift` | MODIFY: Anzeige „n von 5“, Notiz in Anführungszeichen bei Check-ins | +8 |
| `Meditationstimer iOS/Tracker/TrackerEditorSheet.swift` | MODIFY: Schutz der Stufen (Guards in `saveLevelsToTracker`, `saveJokerConfigToTracker`, `saveDayBoundaryToTracker`), Bereiche Stufen/Joker/Tagesgrenze/Integrationen für Check-ins ausblenden, Namensfeld „Frage“, Kennung | +12 |
| `Meditationstimer iOS/Tracker/AddTrackerSheet.swift` | MODIFY: Abschnitt „Check-in“, Untertitel in `modeDescription`, Kennung der Vorlagenzeile | +16 |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY: Texte (Daten, nicht gezählt) | Daten |

Tests (zählen nicht zur Grenze):

- `LeanHealthTimerTests/CheckInTests.swift` (CREATE): Modell, Item-Erzeugung, Schreiber, Listenfilter.
- `LeanHealthTimerTests/TrackerDayEntriesTests.swift` (MODIFY): Anzeige „n von 5“, Notiz.
- `LeanHealthTimerTests/ChallengeTrackerFilterTests.swift` (MODIFY): Check-in bleibt in `ChallengeTrackerFilter.visible`.
- `LeanHealthTimerTests/HabitStripTests.swift` (MODIFY): Check-in nicht in der Gewohnheitsleiste.
- `LeanHealthTimerUITests/CheckInKarteUITests.swift` (CREATE): Anlegen, Antworten, Ersetzen, Bearbeiten, Tagesblatt, Zusammenspiel mit Challenge-Karte.

Unverändert (Diff muss leer sein): `Services/ChallengeProgress.swift`, `Services/TrackerManager.swift`, `Meditationstimer iOS/Views/DayDetailSheet.swift`, `Meditationstimer iOS/CalendarView.swift`, `Meditationstimer iOS/Tracker/TrackerRow.swift`, `Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift`, `Services/TrackerSchema.swift`, `Services/HabitStrip.swift`.

**Schnitt:** eine Runde. Summe ≈ 215–235 < 250. Überschreitet die Umsetzung 250 Zeilen App-Code, gilt: STOP und Rückfrage mit Schätzung; Schnittvorschlag dann Runde 2 = „Erneut antworten“ und Bearbeiten-Blatt-Anpassung (`TrackerEditorSheet`, ca. 40 Zeilen), Runde 1 = alles Übrige. Funktionen höchstens 50 Zeilen: die Check-in-Karte wird als eigene View `CheckInBody` (Struct in `ChallengeTodayCard.swift`) gebaut, nicht in `runningBody`.

## Festlegungen (Tech Lead)

Verbindlich ist das beschriebene Verhalten; Namen dürfen bei der Umsetzung nur mit Begründung im RED-Bericht abweichen. Mit „Annahme“ gekennzeichnet: nicht aus Entwurf oder PO-Vorgabe, einfachste Lösung, vom PO mit der Spec-Freigabe bestätigt.

### Datenmodell

1. **Stufen:** `TrackerLevel.checkInLevels`: ids 1…5, keys `checkin1`…`checkin5`, icon und `labelKey` „1“…„5“, `streakEffect` `.success` (alle zählen als Erfolg). Anzeige-Label unlokalisiert (Ziffern).
2. **Erkennung:** `Tracker.isCheckIn` ist wahr, wenn `trackingMode == .levels` und `levels?.first?.key` mit `checkin` beginnt. Kein neues gespeichertes Feld. Der Mood-Tracker (`awful` …) ist kein Check-in.
3. **Frage:** `tracker.name`. Keine Obergrenze, kein eigenes Feld.
4. **Vorlage „Check-in“:** `TrackerPreset(name: "Check-in", localizedName: "Check-in", icon: "🌅", type: .good, trackingMode: .levels, healthKitType: nil, dailyGoal: nil, category: .checkIn, levels: checkInLevels, rewardConfig: nil, dayAssignmentRaw: nil)`. Folge: `saveToHealthKit` false, `showInWidget` false, `showInCalendar` false (Vorgabe des `Tracker`-Initialisierers), keine `rewardConfig`.
5. **Standardfrage (Annahme):** `createTracker()` setzt bei `isCheckIn` den Namen auf die lokalisierte Standardfrage „Wie geht es dir heute?“ / „How are you today?“ (Sprache zum Zeitpunkt des Anlegens, danach gespeicherter Text), damit auf der Karte nicht „Check-in“ zweimal steht. Henning ändert sie über „•••“ → „Frage“.
6. **Tageszuordnung:** Check-in-Tracker haben `dayAssignmentRaw == nil` (`.timestamp`), kein `cutoffHour`. Eine Antwort gehört zum Kalendertag ihres Zeitstempels (`Date()` beim Abschließen, nicht Mittag). Damit gibt es keine Doppelverschiebung (Memory „cutoffHour DOUBLE SHIFT“): `TrackerDayEntries.group` und die Karte ordnen beide mit `.timestamp` / `calendar.isDate(_:inSameDayAs:)` zu. Der Editor blendet die Tagesgrenze für Check-ins aus, damit sie nicht eingeschaltet werden kann.
7. **Ring und Serie (geprüft):** Gewohnheitsleiste (`HabitStrip.trackers`) verlangt `showInCalendar`; die Vorlage setzt es false, der Editor blendet den Schalter für Check-ins aus. Serien/Flamme zeigt nur `TrackerRow`, in der Check-ins nicht mehr erscheinen. `ChallengeTrackerFilter.visible` bleibt unverändert; `SmartRemindersView` listet Check-ins daher in der Tracker-Auswahl (unschädlich, kein Teil dieser Runde).

### Schreiben

8. **`CheckInWriter` (`@MainActor`, in `ChallengeTodayCard.swift`):** `answer(tracker:level:note:now:calendar:) -> Bool`, Init mit `context` und `save` (wie `ChallengeEntryWriter`, für den Fehlerfall-Test). Ablauf: `level` muss in 1…5 liegen, sonst `false` ohne Änderung. Notiz über `ChallengeProgress.normalizedNote` (eine Zeile, ≤ 300 Zeichen, leer → nil). Alle Logs des Trackers am Kalendertag von `now` werden entfernt (`context.delete`, aus `tracker.logs` nehmen), dann genau ein Log über `TrackerManager.shared.logEntry(for:value:note:timestamp: now, in:)` mit `value = level`. Danach `save`; bei Fehler `context.rollback()` und `false`.
9. **Ältere Tage bleiben:** Es werden nur Logs desselben Kalendertags ersetzt, nie frühere.
10. **Entscheidungsfunktion:** Die Karte nutzt wie in #170 `ChallengeTodayState.submitInlineNote(_:write:)` (Feld und Zustand nur bei `true` ändern).

### Karte „Heute“

11. **Reihenfolge der Karten (Annahme, wie Entwurf B):** erst Challenge-Karten in gespeicherter Reihenfolge, danach Check-in-Karten nach `displayOrder` (dann `createdAt`). Die Überschrift „Heute“ erscheint, sobald es mindestens eine Karte gibt.
12. **Check-in-Karte, offen:** von oben: Kopfzeile (Symbol des Trackers, Titel „Check-in“, rechts „täglich“, danach „•••“), Frage (`Text(verbatim:)`, Kennung `challengeQuestionText`), Reihe der Knöpfe 1–5 (gleich breit), Notizfeld „Notiz …“ (`challengeInlineNote`), Knopf „Abschließen“ (`challengeCompleteButton`). Keine Punktereihe, keine Momentzeile.
13. **Auswahl:** Tippen auf eine Zahl wählt sie nur aus (kein Speichern), genau eine Zahl gewählt, erneutes Tippen auf eine andere wechselt. Ausgewählt = hervorgehoben und Trait `isSelected`. Ohne Auswahl ist „Abschließen“ deaktiviert (Annahme: eine Antwort ohne Zahl gibt es nicht). Notiz bleibt freiwillig.
14. **Abschließen:** ruft `CheckInWriter.answer` mit gewählter Zahl und Notiz; Haptik `.success` wie in #170.
15. **Nach der Antwort:** die Karte zeigt Titelzeile, die Frage, den Knopf „✓ 4 von 5“ (Kennung `challengeDoneState`, grün) und, wenn eine Notiz da ist, `„<Notiz>“` (Kennung `challengeDoneNote`). Zahlenreihe, Notizfeld und „Abschließen“ sind weg (Annahme: kompakt wie die erledigte Frage-Karte; der Entwurf zeichnet die Skala nur für Variante A nach der Antwort).
16. **Erneut antworten (Annahme, einfachste Lösung):** Tippen auf „✓ 4 von 5“ öffnet die Eingabe wieder auf der Karte: Zahlenreihe mit der bisherigen Zahl vorgewählt, Notizfeld mit der bisherigen Notiz vorbelegt, „Abschließen“. Das Abschließen ersetzt die Antwort (Festlegung 8). Es gibt kein „Abbrechen“; wird die Ansicht verlassen, bleibt die alte Antwort.
17. **Fehlerfall:** liefert das Schreiben `false`, bleiben Auswahl, Text und Zustand der Karte unverändert, kein „✓“.
18. **„•••“ (Kennung `checkinMenu`, Annahme: einfacher Knopf statt Menü):** öffnet direkt das `TrackerEditorSheet` des Trackers (über `onEdit`, `trackerToEdit` im `TrackerTab`).
19. **Neuer Tag:** `NSCalendarDayChanged` setzt `challengeToday`; die Karte ist am neuen Tag wieder offen, weil die Anzeige „heute beantwortet“ nur Logs des heutigen Kalendertags zählt.
20. **Karte als Item:** `ChallengeTodayItem` bekommt `answer: AnswerKind` (`none`, `note`, `scale`), `trackerID: UUID?` (nil bei Challenge) und `scaleValue: Int?` (heutige Antwort). Challenge-Items: `note`, wenn der Impuls `kind == .question` ist, sonst `none` (Verhalten unverändert). Check-in-Items: `itemId = "checkin-<uuid>"` (Karten-Kennung `challengeCard_checkin-<uuid>` kollidiert nicht mit Challenges), `phase = .running`, `day = 0`, `totalDays = 0`, `title = "Check-in"`, `symbol = tracker.icon`, `isDone` und `scaleValue` aus dem spätesten Log des heutigen Kalendertags, `todayNote` dessen normalisierte Notiz (bei `isDone`).
21. **Liste und Karte ohne Doppelung:** `ChallengeTodayState.listTrackers(from:)` liefert alle Tracker ohne `isCheckIn`. `TrackerTab` nutzt das für die `List`, `calculateListHeight`, die Sichtbarkeit des Sortier-Knopfs (nur bei mehr als einem gelisteten Tracker) und `moveTrackers`. Ist die Liste leer, entfällt die Liste samt Überschrift „Trackers“ wie bisher.
22. **Tagesblatt:** `TrackerDayEntries.displayValue` liefert für Check-ins `„<n> von 5“` (lokalisiert, Format „%lld von 5“) statt „Icon Label“. Die Notiz erscheint als `„<Notiz>“` (Anführungszeichen wie bei Antworten auf Frage-Tage in #170); leere Notiz → keine Notiz. Der Name der Zeile ist die Frage. Kennungen und Layout von `DayDetailSheet` unverändert (`dayDetail.habitRow.<uuid>`, `dayDetail.habitValue.<uuid>`, `dayDetail.habitNote.<uuid>`). Andere `.levels`-Tracker (Stimmung, NoAlc) unverändert.
23. **Bearbeiten-Blatt:** Für Check-ins: Namensfeld mit Titel und Platzhalter „Frage“ (Kennung `trackerEditor.nameField`), Bereiche Stufen, Joker, Tagesgrenze und Integrationen ausgeblendet; die drei Speicherfunktionen für Stufen, Joker und Tagesgrenze brechen für Check-ins ab (`guard !tracker.isCheckIn`), damit die ids 1–5 nie überschrieben werden. Symbolauswahl, Erinnerungen, Info und Löschen bleiben.
24. **Anlegen:** Abschnitt „Check-in“ in `AddTrackerSheet`, nach „Level-Based“, vor „Custom Tracker“, mit der Zeile der Vorlage (Kennung `addTrackerPreset_Check-in`, Untertitel „Eigene Frage, Antwort 1 bis 5“). Tippen legt den Tracker an und schließt das Blatt (bestehender `createTracker(from:)`). Die Vorlage erscheint nicht zusätzlich unter „Level-Based“.

## Expected Behavior

- Input: Henning wählt unter „Tracker hinzufügen“ die Vorlage „Check-in“, ändert über „•••“ die Frage, tippt eine Zahl, schreibt optional eine Notiz und tippt „Abschließen“.
- Output: Die Karte zeigt „✓ 4 von 5“ und die Notiz; im Kalender steht am selben Tag im Tagesblatt Frage, „4 von 5“ und `„Notiz“`. Eine zweite Antwort am selben Tag ersetzt die erste.
- Side effects: ein `TrackerLog` je Tag (value = Stufe, note = freie Notiz); `TrackerManager.logEntry` bricht passende Smart Reminders des Trackers ab (bestehendes Verhalten, gewollt); kein HealthKit, kein Widget, keine neuen Permissions, keine AppStorage-Schlüssel, keine Audio-Dateien, keine Schemaänderung.

### Neue sichtbare Texte (wörtlich, DE / EN)

PO-Vorgabe:

- „Check-in“ / „Check-in“ (Vorlage, Kartentitel, Abschnitt)
- „Frage“ / „Question“ (Bearbeiten-Blatt)
- „Notiz …“ / „Note …“ (bestehend)
- „Abschließen“ / „Complete“ (bestehend)
- „✓ %lld von 5“ / „✓ %lld of 5“ (Karte nach der Antwort); „%lld von 5“ / „%lld of 5“ (Tagesblatt)
- „täglich“ / „daily“ (Kopfzeile der Karte rechts)
- Frage per `Text(verbatim:)`, nicht übersetzt.

Annahmen (Tech Lead, mit Freigabe bestätigt):

- „Wie geht es dir heute?“ / „How are you today?“ (Standardfrage beim Anlegen, Festlegung 5)
- „Eigene Frage, Antwort 1 bis 5“ / „Your own question, answer 1 to 5“ (Untertitel der Vorlagenzeile)

Alle Einträge in `Localizable.xcstrings` mit `"extractionState": "manual"` und `"state": "translated"` (Memory Bug 38: sonst Großbuchstaben im Debug-Bau).

## Kennungen (Accessibility Identifier)

Bestehende weiterverwenden: `challengeTodaySection`, `challengeCard_<itemId>`, `challengeDayLabel` (Label „täglich“), `challengeQuestionText`, `challengeInlineNote`, `challengeCompleteButton`, `challengeDoneState` (Label „✓ 4 von 5“), `challengeDoneNote`, `dayDetail.habitRow.<uuid>`, `dayDetail.habitValue.<uuid>`, `dayDetail.habitNote.<uuid>`, `addTrackerButton`.

Neu:

- `checkinScale_1` … `checkinScale_5`: Zahlenknöpfe auf der Karte (Auswahl als Trait `isSelected`).
- `checkinMenu`: „•••“ auf der Karte.
- `addTrackerPreset_Check-in`: Zeile der Vorlage in `AddTrackerSheet`.
- `trackerEditor.nameField`: Namens-/Fragefeld im Bearbeiten-Blatt.
- `showInCalendarToggle` (bestehend): Kalenderschalter im Bearbeiten-Blatt, für Check-ins ausgeblendet.

## Anlegen eines Check-ins in UI-Tests

Über den echten Weg im UI: Tracker-Reiter (Tab 2) → `addTrackerButton` (ggf. scrollen, wie `DayDetailHabitsUITests.prepareTrackersAndLogMood`) → `addTrackerPreset_Check-in`. Kein Startargument, kein Einspeisen. Damit prüft jeder UI-Test die ganze Kette Vorlage → Karte. Startargumente wie bei `ChallengeHeuteKarteUITests`: `["enable-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]`; Health-Fenster über `HealthSheetHelper` (`app.dismissHealthSheetIfAny()`), keine eigenen Taps. Tabs positionsbasiert (Memory „UI-Test: Tab-Zugriff“). Aufruf immer `./Scripts/run-uitests.sh CheckInKarteUITests/<Methode>`; Nachweis nur mit `Executed N tests`, N ≥ 1.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests/CheckInKarteUITests.swift`.

- **AC-1 (Unit): Stufen-Konstante und Erkennung.** Given `TrackerLevel.checkInLevels`, Then genau 5 Stufen, ids 1…5, keys `checkin1`…`checkin5`, alle `.success`. Given Tracker aus der Vorlage „Check-in“, Then `isCheckIn == true`. Given Tracker aus den Vorlagen „Mood“, „NoAlc“, „Drink Water“ und ein Challenge-Tracker, Then `isCheckIn == false`. Tests (`CheckInTests`): `testCheckInLevelsAreOneToFiveAllSuccess`, `testPresetTrackerIsCheckIn`, `testOtherTrackersAreNotCheckIn`.
- **AC-2 (Unit): Vorlage.** Given die Vorlage „Check-in“, When `createTracker()`, Then `trackingMode == .levels`, `healthKitType == nil`, `saveToHealthKit == false`, `showInWidget == false`, `showInCalendar == false`, `rewardConfig == nil`, `dayAssignmentRaw == nil`, `name` = lokalisierte Standardfrage (nicht „Check-in“), `levels == checkInLevels`. Given `PresetCategory.checkIn`, Then genau eine Vorlage, und `presets(for: .levelBased)` enthält sie nicht. Tests: `testCheckInPresetCreatesTrackerWithoutIntegrations`, `testCheckInPresetDefaultQuestionIsNotTitle`, `testCheckInPresetOnlyInOwnCategory`.
- **AC-3 (Unit): Item-Erzeugung.** Given aktive Check-in-Tracker, When `ChallengeTodayState.checkInItems(trackers:today:calendar:)`, Then ein Item je aktivem Check-in in Reihenfolge `displayOrder`, `answer == .scale`, `title == "Check-in"`, `itemId` beginnt mit `checkin-`, `trackerID` gesetzt. Given inaktiver Check-in oder normaler Tracker, Then kein Item. Given kein Log heute, Then `isDone == false`, `scaleValue == nil`. Given Log heute mit value 4, Notiz „gut“, Then `isDone`, `scaleValue == 4`, `todayNote == "gut"`. Given nur ein Log von gestern, Then `isDone == false`. Given mehrere Logs heute, Then zählt der späteste. Tests: `testCheckInItemsOnePerActiveCheckInInDisplayOrder`, `testInactiveAndNonCheckInTrackersGiveNoItem`, `testItemOpenWithoutLogToday`, `testItemDoneWithScaleAndNote`, `testYesterdayLogDoesNotCountAsDone`, `testLatestLogOfTodayWins`.
- **AC-4 (Unit): Challenge-Items unverändert.** Given Challenge-Rahmen mit Impuls-Tag und mit Frage-Tag, When `ChallengeTodayState.items`, Then `answer == .none` bzw. `.note`, `trackerID == nil`; alle bisherigen Aussagen aus `ChallengeTodayStateTests` bleiben grün. Tests: `testChallengeItemAnswerKindNoneForImpulse`, `testChallengeItemAnswerKindNoteForQuestion`.
- **AC-5 (Unit): Schreiben.** Given Check-in-Tracker, When `CheckInWriter.answer(tracker: t, level: 4, note: "  Lange\ngeschlafen  ", now: now, calendar: cal)`, Then genau ein Log mit `value == 4`, `note == "Lange geschlafen"`, Zeitstempel = `now`. Given leere oder nur aus Leerzeichen bestehende Notiz, Then `note == nil`. Given Notiz mit 400 Zeichen, Then 300 Zeichen. Given `level` 0 oder 6, Then `false`, kein Log. Tests: `testAnswerWritesLevelAndNormalizedNote`, `testEmptyNoteIsStoredAsNil`, `testLongNoteIsCutTo300`, `testInvalidLevelIsRejected`.
- **AC-6 (Unit): Ein Eintrag je Tag.** Given Antwort 4 heute, When zweite Antwort 2 heute, Then genau ein Log (value 2, neue Notiz), das alte ist weg. Given Log von gestern, When Antwort heute, Then gestern bleibt, heute neu (zwei Logs insgesamt). Given Antwort um 23:50 und Antwort um 00:10 des Folgetags, Then zwei Logs (Kalendertag zählt, kein `cutoffHour`). Tests: `testSecondAnswerSameDayReplacesFirst`, `testAnswerKeepsLogsOfEarlierDays`, `testAnswersAcrossMidnightAreSeparateDays`.
- **AC-7 (Unit): Fehlerfall und keine Nebenwirkung.** Given Schreiber, dessen `save` wirft, When `answer`, Then `false`, `rollback`, und ein vorher gespeichertes Log desselben Tages bleibt erhalten (nicht gelöscht). Given Check-in-Tracker, When `answer`, Then wird kein HealthKit-Schreiben ausgelöst (`saveToHealthKit == false` bleibt). Tests: `testWriteFailureKeepsPreviousAnswer`, `testAnswerDoesNotEnableHealthKit`.
- **AC-8 (Unit): Liste ohne Check-ins, Filter bleibt.** Given gemischte Tracker, When `ChallengeTodayState.listTrackers(from:)`, Then ohne Check-ins, Reihenfolge erhalten. Given In-Memory-Store mit Check-in, When Fetch mit `ChallengeTrackerFilter.visible`, Then ist der Check-in enthalten (Kalender und Tagesblatt sehen ihn weiter). Given Check-in mit `showInCalendar == false`, Then `HabitStrip.trackers(from:)` ohne ihn. Tests: `testListTrackersExcludeCheckIns`, `testChallengeFilterStillIncludesCheckIn` (`ChallengeTrackerFilterTests`), `testHabitStripExcludesCheckIn` (`HabitStripTests`).
- **AC-9 (Unit): Tagesblatt-Anzeige.** Given Check-in-Log mit value 4 und Notiz „gut“, When `TrackerDayEntries.group`, Then `entry.value == "4 von 5"`, `entry.note == "„gut“"`, Zeilenname = Frage. Given leere Notiz, Then `note == nil`. Given Stimmung-Log, Then `entry.value` wie bisher („Icon Label“). Given zwei Logs am Tag (Altbestand), Then zählt der späteste. Tests (`TrackerDayEntriesTests`): `testCheckInDisplaysNOfFive`, `testCheckInNoteIsQuoted`, `testCheckInWithoutNoteHasNoNote`, `testMoodDisplayUnchanged`, `testCheckInLatestLogOfDayWins`.
- **AC-10 (UI): Anlegen und Karte.** Given leere Tracker-Ansicht mit Standard-Trackern, When Vorlage „Check-in“ über `addTrackerPreset_Check-in` angelegt, Then existiert `challengeTodaySection` und eine Karte `challengeCard_checkin-…` mit `challengeDayLabel` „täglich“, `challengeQuestionText` mit der Standardfrage, `checkinScale_1`…`checkinScale_5`, `challengeInlineNote`, `challengeCompleteButton` (Label „Abschließen“) und `checkinMenu`; Reihenfolge (Frames): Frage über Zahlenreihe über Notizfeld über Knopf. Die Standardfrage steht genau einmal im Reiter (nicht zusätzlich in der Liste). Test: `testPresetCreatesCheckInCardAboveList`.
- **AC-11 (UI): Antworten.** Given offene Check-in-Karte, Then ist `challengeCompleteButton` deaktiviert. When `checkinScale_4` getippt, Then ist nur 4 `isSelected` und der Knopf aktiv; When Notiz „Der Kopf war klar.“ getippt und „Abschließen“, Then zeigt die Karte `challengeDoneState` mit „✓ 4 von 5“ und `challengeDoneNote` mit `„Der Kopf war klar.“`, Zahlenreihe, Notizfeld und Knopf sind weg, kein Blatt erscheint, `challengeQuestionText` bleibt. Tests: `testCompleteDisabledWithoutScale`, `testAnswerWithScaleAndNoteShowsDoneState`.
- **AC-12 (UI): Ohne Notiz und erneut antworten.** Given Antwort 4 ohne Notiz, Then `challengeDoneState` „✓ 4 von 5“ und kein `challengeDoneNote`. When `challengeDoneState` getippt, Then ist `checkinScale_4` vorgewählt, das Notizfeld da; When `checkinScale_2` und „Abschließen“, Then zeigt die Karte „✓ 2 von 5“. Tests: `testAnswerWithoutNoteShowsDoneOnly`, `testReanswerReplacesAnswerOnCard`.
- **AC-13 (UI): Bearbeiten über „•••“.** Given Check-in-Karte, When `checkinMenu` getippt, Then öffnet das Bearbeiten-Blatt mit Feld `trackerEditor.nameField` (Titel „Frage“), und es gibt weder den Bereich „Stufen“ noch Joker noch „Im Kalender anzeigen“ (`showInCalendarToggle` fehlt). When die Frage zu „Wie erholt bist du aufgewacht?“ geändert und das Blatt geschlossen wird, Then zeigt die Karte die neue Frage, und die Zahlenknöpfe 1–5 existieren unverändert. Tests: `testMenuOpensEditorWithQuestionFieldAndNoLevels`, `testEditedQuestionAppearsOnCard`.
- **AC-14 (UI): Stufen bleiben nach dem Bearbeiten heil.** Given Antwort 4 gegeben, When Bearbeiten-Blatt geöffnet und geschlossen, Then zeigt die Karte weiter „✓ 4 von 5“ und im Tagesblatt „4 von 5“ (ids nicht überschrieben). Test: `testEditorRoundTripKeepsAnswerAndLevels`.
- **AC-15 (UI): Tagesblatt.** Given Check-in heute mit 4 und Notiz „Lange geschlafen.“, When im Kalender-Tab (Tab 3) der heutige Tag (Kennung `yyyy-MM-dd`) geöffnet wird, Then enthält `dayDetail.habitRow.<uuid>` die Frage als Name, `dayDetail.habitValue` „4 von 5“ und `dayDetail.habitNote` `„Lange geschlafen.“`. Test: `testDayDetailShowsNOfFiveAndNote`.
- **AC-16 (UI): Zusammenspiel mit Challenge-Karte.** Given Challenge (Einspeisung `uitest-claude-apply`, Frage-Tag) und Check-in, Then existiert `challengeTodaySection` genau einmal, beide Karten stehen untereinander (Challenge zuerst), das Notizfeld der Challenge-Karte und das der Check-in-Karte funktionieren unabhängig (Antwort auf die eine ändert die andere nicht). Test: `testCheckInAndChallengeQuestionCardsCoexist`.
- **AC-17 (Regression): Bestand bleibt grün.** Komplette Klasse `ChallengeHeuteKarteUITests`, `DayDetailHabitsUITests`, die UI-Tests, die über `customTrackerButton` laufen (`LeanHealthTimerUITests`), `ChallengeTodayStateTests`, `ChallengeProgressWriteTests`, `ChallengeTrackerFilterTests`, `HabitStripTests`, `TrackerDayEntriesTests`, `TrackerModelTests`, `TrackerMigrationTests`, `TrackerSchemaMigrationTests`.
- **AC-18 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; App-Code-Diff höchstens 250 Zeilen (erwartet 215–235), höchstens 6 Swift-Dateien, keine Funktion über 50 Zeilen; die unter „Unverändert“ genannten Dateien haben einen leeren Diff; kein `TrackerSchemaVn`; DE/EN-Texte mit `"extractionState": "manual"` und `"state": "translated"`; Protokoll `Executed N tests` mit N ≥ 1.

## Randfälle

- **Mehrere Check-ins:** erlaubt (je Vorlage-Tipp ein Tracker); jede Karte unabhängig, Reihenfolge nach `displayOrder`.
- **Check-in inaktiv oder gelöscht:** keine Karte; Tagesblatt zeigt nur aktive Tracker (wie bisher). Löschen über „•••“ → Bearbeiten-Blatt (Bestand).
- **Frage leer oder nur Leerzeichen:** wird nicht verhindert (wie jeder Trackername heute); Karte zeigt dann eine leere Fragezeile. Kein Teil dieser Runde.
- **Sehr lange Frage:** Zeilenumbruch auf der Karte, keine Kürzung.
- **Antwort mit Notiz über 300 Zeichen / Zeilenumbruch:** wird im Schreiber normalisiert.
- **Karte neu aufgebaut vor „Abschließen“:** Auswahl und Text dürfen verloren gehen (kein Entwurf gespeichert); ohne Tippen auf „Abschließen“ entsteht kein Eintrag.
- **Antwort kurz vor Mitternacht:** Der Kalendertag des Zeitstempels gilt; die Karte zeigt nach Mitternacht (`NSCalendarDayChanged`) wieder offen.
- **Alte App-Daten:** Es gibt keine Check-ins im Bestand; kein Migrationsfall. Mood-Tracker (`awful` …) wird nie als Check-in erkannt.
- **Tastatur über der Karte:** wie #170 (Standardfokus, Prüfung im Walk-Test).
- **Dunkel/Hell, Bewegung reduzieren, Englisch:** keine Besonderheit; Frage ist Freitext.

## Test Plan

- [ ] Unit (`CheckInTests`, neu): AC-1, AC-2, AC-3, AC-4, AC-5, AC-6, AC-7, AC-8 (Liste). Pflichttests, die Nutzen beweisen: Ersetzen am selben Tag ohne Verlust früherer Tage, Fehlerfall behält die alte Antwort, Mood bleibt kein Check-in.
- [ ] Unit (`TrackerDayEntriesTests`, `ChallengeTrackerFilterTests`, `HabitStripTests`, erweitert): AC-8, AC-9.
- [ ] UI (`CheckInKarteUITests`, neu): AC-10 bis AC-16. Helfer: Tab-Zugriff positionsbasiert, `addTrackerButton` mit Scrollen, `HealthSheetHelper`.
- [ ] Bestand grün (AC-17); komplette Klasse `ChallengeHeuteKarteUITests` und `DayDetailHabitsUITests` einzeln als Klasse mit Schrägstrich (`Klasse/`).
- [ ] RED-Beleg: neue Tests scheitern zuerst (Typen `checkInLevels`, `isCheckIn`, `CheckInWriter`, `checkInItems`, `listTrackers` und die Kennungen fehlen).
- [ ] Walk-Test als Nutzer im Simulator vor Übergabe (iPhone 17 Pro, iOS 27.2, kein Gerät von Henning): Vorlage anlegen, Frage ändern, antworten, erneut antworten, Kalender-Tagesblatt öffnen, Bearbeiten-Blatt öffnen und schließen, Screenshots Hell und Dunkel (Video-Verfahren laut Memory „Simulator-Bilder per Video“).

## Definition of Done

- [ ] AC-1 bis AC-18 erfüllt, alle neuen Unit- und UI-Tests grün (`Executed N tests`, N ≥ 1)
- [ ] Bestehende Tests aus AC-17 grün
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code ≤ 250 Zeilen, höchstens 6 Swift-Dateien, keine Funktion > 50 Zeilen
- [ ] DE/EN-Texte in `Localizable.xcstrings` übersetzt
- [ ] Walk-Test im Simulator mit Screenshots Hell/Dunkel
- [ ] `Meditationstimer iOS/CLAUDE.md` (Abschnitt Tageskarte: Antwortart `none`/`note`/`scale`, Check-in als Tracker mit `checkInLevels`, Karte statt Listenzeile) ergänzt

## Lokalisierung

Datei `Meditationstimer iOS/Localizable.xcstrings`, Schlüssel wie im Code, DE und EN, `"extractionState": "manual"`, `"state": "translated"`:

- „Check-in“ / „Check-in“
- „Frage“ / „Question“
- „täglich“ / „daily“
- „✓ %lld von 5“ / „✓ %lld of 5“
- „%lld von 5“ / „%lld of 5“
- „Wie geht es dir heute?“ / „How are you today?“ (Annahme)
- „Eigene Frage, Antwort 1 bis 5“ / „Your own question, answer 1 to 5“ (Annahme)
- Wiederverwendet: „Notiz …“, „Abschließen“, „Heute“.

## Risiken

- **Altfehler im Bearbeiten-Blatt:** `loadLevelEditorState` setzt `editableLevels`, dadurch feuert `.onChange(of: editableLevels)` und `saveLevelsToTracker` schreibt die ids 0-basiert neu (`id: index`). Für Check-ins verhindert das der Guard (Festlegung 23, AC-14). Dasselbe trifft vermutlich schon heute den Stimmung-Tracker (ids 1…5 → 0…4) und ist nicht Teil dieser Runde; Befund wird im Abschluss gemeldet (Ticket nur nach PO-Ja).
- **Budget:** ≈ 215–235 Zeilen bei Grenze 250; größte Position ist die Karte (≈ 130). Bei Überschreitung STOP und Schnittvorschlag (siehe Schnitt).
- **Tracker-Liste:** `List` hat feste Höhe (`calculateListHeight`) und `scrollDisabled`; die Filterung muss in Höhe, Anzahl und `moveTrackers` identisch sein, sonst Lücken oder abgeschnittene Zeilen (AC-10 prüft, dass die Frage nicht doppelt steht; Walk-Test prüft die Höhe mit und ohne Check-in).
- **Zustand der Karte:** Die Karte hält Auswahl, Notiz, „erneut antworten“ (`@State`) und `modelContext`; Schreiben nur über `CheckInWriter`, Entscheidungslogik über `submitInlineNote`.
- **`TrackerManager.shared` in Unit-Tests:** `logEntry` ruft `SmartReminderEngine.shared` auf; in `CheckInTests` mit In-Memory-Container prüfen, dass das ohne Berechtigungen ruhig durchläuft (Fallback: Test nutzt dieselbe Umgebung wie `TrackerModelTests`).
- **Erweiterte Vorlagenliste:** `AddTrackerSheet` wird länger; Tests, die `customTrackerButton` ohne Scrollen antippen, können brechen (AC-17).
- **Notiz im Tagesblatt in Anführungszeichen:** Die Zeichen entstehen in `TrackerDayEntries.entry` (nicht in `DayDetailSheet`); wer später `entry.note` anders nutzt, sieht sie ebenfalls.
- **Nur über die Vorlage:** Ohne Lieferweg durch Claude (Gruppe F) sieht Henning Check-ins nur, wenn er sie selbst anlegt.

## Alternativen (verworfen)

- **Variante A (Karte in der Tracker-Liste):** siehe ADR-Abschnitt.
- **Skala als `.integer`-Zähler:** kein Wertebereich, kein Tagesblatt-Text; `.levels` trägt Wert und Anzeige schon.
- **Antwort ohne Auswahl-Schritt (Tippen auf Zahl speichert sofort):** schneller, aber Notiz dann nur nachträglich; das Notizfeld (PO-Vorgabe) wäre überflüssig.
- **Bearbeiten über Kontextmenü statt „•••“-Knopf:** unnötig komplex für diese Runde.

## Offene Punkte

- Annahmen zur Bestätigung mit der Freigabe: Reihenfolge der Karten (Challenge zuerst), Standardfrage „Wie geht es dir heute?“, „Abschließen“ erst nach Zahlwahl, Zustand nach Antwort ohne Skala, erneutes Antworten durch Tippen auf „✓ 4 von 5“, „•••“ als einfacher Knopf, Notiz im Tagesblatt in Anführungszeichen, Integrationen im Bearbeiten-Blatt für Check-ins ausgeblendet.
- Altfehler `saveLevelsToTracker` beim Stimmung-Tracker (siehe Risiken): Entscheidung, ob ein Ticket entsteht, beim PO.

## Changelog

- 2026-12-05: Initial spec created (Issue #173, Epic #160 G13)
