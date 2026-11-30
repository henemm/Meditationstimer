---
entity_id: feature-61-2-erinnerung-antippen
type: feature
created: 2026-11-30
updated: 2026-11-30
status: draft
workflow: feat-61-2-erinnerung-antippen
issue: 61
epic: 44
round: 61-2
parent: openspec/specs/integrations/claude-erinnerung.md
---

# Erinnerung antippen: Ziel zeigen (#61, B4b, Runde 61-2)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Tippt Henning eine Erinnerung mit Ziel an (Programm oder Atemübung, in Runde 61-1 in die Mitteilungsdaten gelegt), öffnet die App den passenden Tab, scrollt zur Zeile des Ziels und hebt sie mit einem blauen Rahmen hervor. Der Rahmen bleibt stehen, bis Henning irgendwo hintippt. Es startet nichts; gestartet wird wie immer über den Play-Knopf der Zeile.

## Source

- Kontext und Analyse (Kaltstart, Router, Auflösung ohne View-State, ein Besitzer je Ziel, Swift 6): `DOCS/context/feat-61-2-erinnerung-antippen.md`
- Vorgänger-Spec: `DOCS/specs/features/feature-61-erinnerung-annehmen.md` (R9: `userInfo["target"]`; Abgrenzung 61-2)
- Freigegebener Entwurf (PO 2026-11-30, Issue-Kommentar #61): https://claude.ai/artifact/2fooM5KnvCcV8s7HondPh5, Repo `docs/artifacts/feat-61-2-erinnerung-antippen/`

## PO-Entscheidungen (nicht neu zu entscheiden)

- 2026-11-29: Antippen **stellt bereit**, kein Sofortstart.
- 2026-11-30: Darstellung **B, Zeile hervorheben** (Empfehlung der Analyse war A, Info-Blatt; der PO wählte B). Verworfen: Info-Fenster (A), Info-Fenster mit Start-Knopf (C), Rahmen verblasst nach etwa 3 Sekunden.
- Freigegebener Entwurf: blauer Rahmen (App-Blau `#0a84ff`, etwa 3 pt, leichter Schein), pulsiert zweimal, **bleibt stehen, bis Henning irgendwo hintippt**.
- 2026-11-30 (Tech Lead): Läuft gerade eine Einheit, bewirkt das Antippen nichts (kein Tabwechsel), damit nichts unterbrochen wird.
- Neuer sichtbarer Text: **keiner**.

## Abgrenzung

- **Nicht in dieser Runde:** Abzeichen „von Claude“ und Zielwahl im Editor (61-3); Sofortstart; Watch; Hervorheben im Tab Tracker oder an Tracker-Zeilen (NoAlc öffnet nur den Tab); Verhalten bei offenem Editor oder Info-Blatt im Ziel-Tab (siehe Risiken).
- Die Tracker-Aktionsknöpfe der Mitteilung (NoAlc Steady/Easy/Wild, `trackerID`) bleiben unverändert.
- Keine Änderung an `WorkoutProgramsView.swift`, `AtemView.swift` (Zeilen), `SmartReminder.swift`, `SmartReminderEngine.swift`, Dienst, Schema.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine; keine neue ADR, die Entscheidungen stammen aus der Analyse (Kontext feat-61-2) und dem freigegebenen Entwurf und sind hier festgeschrieben.

Festgelegt:

- **Ein Router, ein Besitzer je Schritt.** `ReminderRouter` (`@MainActor`, `ObservableObject`, `static let shared`) hält `pending: ReminderTarget?` (Zwischenspeicher über den Kaltstart), `highlight: ReminderHighlight?` und `sessionRunning: Bool`. `ContentView` ist der einzige Besitzer von „pending → Tab + Hervorhebung“ und räumt `pending` immer ab. Die Tabs lesen nur `highlight` (scrollen und Rahmen zeichnen) und melden `sessionRunning`.
- **Auflösung ohne View-State:** `ContentView` löst das Ziel über `ClaudeStore.loadSets(from: .standard)` und `ClaudeStore.loadPresets(from: .standard)` auf (synchron, ohne dass ein Tab schon geladen hat) und vergleicht mit `SessionDiary.programId(claudeItemId:uuid:)` (Claude-`itemId` oder `own.<uuid-klein>`).
- **Entscheidung als reine Funktion:** `ReminderRouting.plan(for:sessionRunning:programIds:breathIds:)` liefert `ReminderPlan` (`.ignore` oder `.open(tab: AppTab, highlight: ReminderHighlight?)`). Alles Testbare liegt dort, nicht in Views.
- **Kennung des Rahmens:** `ReminderHighlight { tab: AppTab, rowId: String }` mit `rowId` = Kennung des Ziels (`claude.…` oder `own.<uuid-klein>`).
- **Scrollen ohne Umbau der Struktur:** `ScrollPosition` (iOS 18, Mindestziel 18.5) per `.scrollPosition($pos)` am bestehenden `ScrollView` und `pos.scrollTo(id:anchor: .center)`; die Zeile bekommt `.id(rowId)`. Kein `ScrollViewReader`, damit der Block der Zeilen nicht eingerückt und neu geschrieben werden muss. Trägt dies im Simulator nicht, ist `ScrollViewReader` der Rückfall (Mehrumfang siehe Risiken).
- **Rahmen als ViewModifier** `reminderHighlight(rowId:tab:)` in `ReminderRoute.swift`: liegt als Überlagerung (`.overlay`, `allowsHitTesting(false)`) über der Zeile, solange `router.highlight == (tab, rowId)`; zwei Pulse beim Erscheinen, danach ruhig stehend.
- **Rahmen beenden:** `ContentView` hängt `.simultaneousGesture(TapGesture().onEnded { highlight = nil })` an die äußere Ansicht (die Tipps der Zeile selbst laufen weiter) und löscht die Hervorhebung beim Wechsel auf einen anderen Tab (Tab-Leiste ist UIKit und löst die Geste nicht aus).

Alternativen, verworfen: Info-Blatt (A) und Blatt mit Start-Knopf (C) (PO); Hervorhebung, die nach 3 Sekunden verblasst (PO); jeder Tab löst selbst auf (zwei Besitzer, Kaltstart-Rennen, Doppelcode); Zustand im Tab statt im Router (der Kaltstart-Tipp kommt vor dem Tab).

## Scope

App-Code, Grenze ±250 Zeilen, höchstens 5 Dateien; Tests zählen nicht. Pfade unter `Meditationstimer iOS/`.

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Models/ReminderRoute.swift` | neu | `extension ReminderTarget { init?(userInfo:) }` (nonisolated, rein); `ReminderHighlight`; `ReminderPlan`; `ReminderRouting.plan(…)`; `ReminderRouter`; ViewModifier `reminderHighlight` samt Kennung `reminder.highlight.<rowId>` | 85 bis 100 |
| `Meditationstimer_iOSApp.swift` | ändern | `didReceive`: bei `UNNotificationDefaultActionIdentifier` und lesbarem `target` (im nonisolated Teil vor dem `Task` ausgewertet) `ReminderRouter.shared.pending = target`, zusätzlich zum bestehenden Zweig; DEBUG-Startargument `uitest-reminder-tap` | 20 bis 28 |
| `ContentView.swift` | ändern | Router beobachten; bei `onAppear` und `onChange(of: pending)` Plan bilden, `selectedTab` setzen, `highlight` setzen, `pending = nil`; Tippgeste und Tabwechsel löschen `highlight` | 22 bis 30 |
| `Tabs/WorkoutTab.swift` | ändern | `ScrollPosition`, `.id` und `.reminderHighlight` an der Programmzeile, Scrollen bei `onChange(of: highlight)` und `onAppear` (nach `loadSets()`, einen Runloop-Tick versetzt), `sessionRunning` melden | 14 bis 20 |
| `Tabs/MeditationTab.swift` | ändern | dasselbe für Atemübungen; `sessionRunning` = `isSessionActive \|\| runningPreset != nil` | 14 bis 20 |

Summe App-Code geschätzt 155 bis 198 Zeilen, fünf Dateien, keine Funktion über 50 Zeilen. Übersteigt der Diff 250 Zeilen oder die fünf Dateien, wird nicht angehoben, sondern der Rückfall-Schnitt gefahren: Runde 61-2a (Router, Parser, Plan, Tabwechsel, Tab-Meldungen, ohne Scrollen und Rahmen) und 61-2b (Scrollen, Rahmen, Tippgeste). `project.pbxproj` bleibt unberührt (synchronisierte Gruppen).

Testdateien (nicht im Budget): neu `LeanHealthTimerTests/ReminderRouteTests.swift`, neu `LeanHealthTimerUITests/ReminderTapUITests.swift`.

**Kein neuer `@AppStorage`-Schlüssel, keine neue Permission, keine Änderung an Info.plist oder Entitlements, keine neuen Audio-Dateien, kein neuer Text in `Localizable.xcstrings`.** Bestätigt gegen den Code: der Router hält Zustand nur im Speicher; gelesen werden nur die bestehenden Schlüssel `workoutProgramSets` und `atemPresets` über `ClaudeStore`; die Mitteilungsrechte besteht bereits für die Erinnerungen.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `ReminderTarget.userInfo` (`SmartReminder.swift`, 61-1) | Upstream | `init?(userInfo:)` ist sein Gegenstück |
| `ClaudeStore.loadSets/loadPresets(from:)` | Upstream | synchron, ohne View nutzbar |
| `SessionDiary.programId(claudeItemId:uuid:)` | Upstream | Kennung für Programme und Atemübungen |
| `AppDelegate.userNotificationCenter(_:didReceive:)` | Upstream | Delegate steht seit `didFinishLaunching` |
| Runde 61-3 | Downstream | nutzt denselben Weg für eigene Erinnerungen |

## Expected Behavior

- Input: Standard-Tipp auf eine Mitteilung (`UNNotificationDefaultActionIdentifier`) mit `userInfo["target"]` = `{type, id?}`.
- Output: Tab gewechselt, Zeile sichtbar (ins Bild gescrollt) und blau gerahmt; kein Start, kein Blatt.
- Side effects: keine Schreibzugriffe, kein Protokolleintrag, keine neue Mitteilung.

### Regeln

**R1. Lesen.** `ReminderTarget(userInfo:)` liest `userInfo["target"]` als `[String: String]`. `type` `meditation` → `.meditation`; `noalc` → `.noalc`; `workout` → `.workout(programId: id)` (`id` fehlt oder ist leer → `nil`); `breath` → `.breath(breathId: id)` (`id` fehlt oder ist leer → unlesbar). Alles andere (kein `target`, falscher Typ, unbekanntes `type`) → `nil`. `userInfo` → Parser ist ein Rundlauf (`ReminderTarget(userInfo: ["target": t.userInfo]) == t`, außer `workout` und `breath` mit leerer Kennung).

**R2. Planung** (`ReminderRouting.plan`), Eingaben Ziel, `sessionRunning`, Kennungen vorhandener Programme und Atemübungen:

| Lage | Ergebnis |
|---|---|
| `sessionRunning == true` (jedes Ziel) | `.ignore` |
| `.meditation` | `.open(.meditation, highlight: nil)` |
| `.noalc` | `.open(.tracker, highlight: nil)` |
| `.workout(nil)` | `.open(.workout, highlight: nil)` |
| `.workout(id)`, `id` in Programmen | `.open(.workout, highlight: (.workout, id))` |
| `.workout(id)`, `id` nicht vorhanden | `.open(.workout, highlight: nil)` |
| `.breath(id)`, `id` in Atemübungen | `.open(.meditation, highlight: (.meditation, id))` |
| `.breath(id)`, `id` nicht vorhanden | `.open(.meditation, highlight: nil)` |

Eine Programm-Kennung unter `breath` (oder umgekehrt) zählt als nicht vorhanden.

**R3. Hervorhebung.** Genau eine Zeile trägt zugleich den Rahmen; ein neuer Tipp ersetzt die vorige Hervorhebung. Der Rahmen hat eine Barrierefreiheits-Kennung `reminder.highlight.<rowId>` (siehe AC-12). Er bleibt, bis (a) irgendwo in der App getippt wird, (b) der Tab gewechselt wird oder (c) ein neuer Tipp eine andere Hervorhebung setzt. Scrollen beendet ihn nicht.

**R4. Kaltstart und Warmstart.** `pending` bleibt gesetzt, bis `ContentView` es abholt (`onAppear` deckt Kaltstart, `onChange` Warmstart). Das Scrollen läuft im Ziel-Tab bei `onAppear` (nach `loadSets()` bzw. `loadPresets()`, einen Runloop-Tick versetzt) und bei Änderung von `highlight`, weil ein noch nicht besuchter Tab erst beim Tabwechsel entsteht.

**R5. Laufende Einheit.** Die Tabs melden `router.sessionRunning` (`WorkoutTab`: `isSessionActive`; `MeditationTab`: `isSessionActive || runningPreset != nil`). Ist es wahr, wird `pending` verworfen (`nil`), ohne Tabwechsel und ohne Rahmen.

**R6. Erinnerung ohne `target`** (`init?(userInfo:)` liefert `nil`): kein Router-Eintrag, das Verhalten ist wie vor dieser Runde (App öffnet sich, sonst nichts). Der bestehende Zweig für `trackerID` und NoAlc-Aktionen bleibt unverändert und wird zuerst ausgeführt.

**R7. Nur der Standard-Tipp routet.** Aktionsknöpfe (`NOALC_*`) setzen `pending` nicht.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests`. Ein Testlauf zählt nur mit `Executed N tests`, N ≥ 1; UI-Einzeltests als `Klasse/Methode`.

- **AC-1 (Unit): Parser Rundlauf.** Given `.meditation`, `.noalc`, `.workout(programId: "claude.ruecken-c-q8w2er")`, `.workout(programId: nil)`, `.breath(breathId: "own.<uuid-klein>")`, When `ReminderTarget(userInfo: ["target": t.userInfo])`, Then gleiches Ziel. Test: `testUserInfoRundlauf`.
- **AC-2 (Unit): Unlesbare Eingaben.** Given `[:]`, `["target": "workout"]`, `["target": ["type": "unbekannt"]]`, `["target": ["id": "x"]]`, `["target": ["type": "breath"]]`, `["target": ["type": "breath", "id": ""]]`, `["target": ["type": 1]]`, Then `nil`, kein Absturz. Given `["target": ["type": "workout", "id": ""]]`, Then `.workout(programId: nil)`. Test: `testUnlesbareEingabenGebenNil`.
- **AC-3 (Unit): Planung Programm-Ziel.** Given `.workout("claude.a")` und Programmkennungen `["claude.a", "own.x"]`, Then `.open(.workout, highlight: (.workout, "claude.a"))`; Given `.workout("own.x")`, Then Hervorhebung `own.x`; Given `.workout("claude.zz")` (unbekannt oder zurückgenommen) oder leere Programmliste, Then `.open(.workout, nil)`; Given Kennung nur unter Atemübungen, Then `.open(.workout, nil)`. Test: `testPlanProgrammZiel`.
- **AC-4 (Unit): Planung Atemübungs-Ziel.** Analog AC-3 mit `.breath`, Tab `.meditation`; unbekannte Kennung oder Kennung nur unter Programmen → `.open(.meditation, nil)`. Test: `testPlanAtemuebungsZiel`.
- **AC-5 (Unit): Planung ohne Zielobjekt.** `.meditation` → `.open(.meditation, nil)`, `.noalc` → `.open(.tracker, nil)`, `.workout(nil)` → `.open(.workout, nil)`. Test: `testPlanNurTab`.
- **AC-6 (Unit): Planung bei laufender Einheit.** Given `sessionRunning == true`, Then für jedes der Ziele aus AC-3 bis AC-5 `.ignore`. Test: `testPlanLaufendeEinheitIgnoriert`.
- **AC-7 (Unit): Auflösung der Kennungen.** Given ein `WorkoutSet` mit `claude.itemId` und eines ohne (`own.<uuid-klein>` aus `set.id`) sowie Atemübungen mit denselben zwei Formen, When Kennungen gebildet werden, Then sind sie gleich `SessionDiary.programId(…)`; die vom Router verwendete Hilfsfunktion `ReminderRouting.ids(sets:presets:)` liefert beide Formen. Test: `testKennungenClaudeUndOwn`.
- **AC-8 (UI): Programm-Ziel, Warmstart.** Given eine Lieferung mit Programm (`claude.uitest-rt-prog-<s>`), die App läuft im Tab Meditation, When die Tipp-Eingabe `{"type":"workout","id":"claude.uitest-rt-prog-<s>"}` mit Verzögerung eintrifft, Then ist der Tab Workout gewählt, die Zeile `workout.programRow.<Name>.start` ist antippbar (ins Bild gescrollt), das Element `reminder.highlight.claude.uitest-rt-prog-<s>` existiert, und das Programm läuft nicht (kein Lauf-Bildschirm, Tab-Leiste bleibt). Test: `testProgrammZielWarmstart`.
- **AC-9 (UI): Atemübungs-Ziel, Kaltstart.** Given eine Lieferung mit Atemübung und die Tipp-Eingabe ohne Verzögerung (kommt vor der Oberfläche), Then ist nach dem Start der Tab Meditation gewählt, die Zeile `atem.row.<Name>.info` ist sichtbar, `reminder.highlight.<itemId>` existiert, nichts läuft. Test: `testAtemuebungsZielKaltstart`.
- **AC-10 (UI): nur Tab.** Given `meditation` → Tab Meditation; `noalc` → Tab Tracker; `workout` ohne `id` → Tab Workout; jeweils kein Element `reminder.highlight.*`. Test: `testNurTabOhneRahmen` (drei Fälle in einer Methode, je eigener Start).
- **AC-11 (UI): Ziel unbekannt.** Given `workout` mit Kennung eines Programms, das nicht (mehr) existiert, bzw. `breath` mit unbekannter Kennung, Then richtiger Tab, kein `reminder.highlight.*`, kein Absturz (die App bleibt in `runningForeground`). Zusätzlich Given ein Programm, das nach der Lieferung per Rücknahme entfernt wurde. Test: `testUnbekanntesZielNurTab`.
- **AC-12 (UI): Rahmen nachweisbar und stabil.** Der Rahmen ist als Element mit Kennung `reminder.highlight.<rowId>` im Barrierefreiheitsbaum (Überlagerung mit `.accessibilityElement(children: .ignore)` und `.accessibilityIdentifier`), existiert nur, solange er sichtbar ist, und ist nicht antippbar im Sinn der Trefferprüfung (`allowsHitTesting(false)`), sodass der Tipp auf die Zeile darunter ankommt. Given AC-8, When nach 5 Sekunden noch nichts angetippt wurde, Then existiert das Element weiter (Rahmen bleibt stehen, verblasst nicht). Test: `testRahmenBleibtStehen`.
- **AC-13 (UI): Rahmen verschwindet beim nächsten Tipp.** Given AC-8, When Henning auf eine leere Stelle der Liste tippt, Then existiert `reminder.highlight.*` nicht mehr; When ein neuer Tipp-Eingang eine andere Zeile meint, Then trägt nur diese den Rahmen (vorige weg). Given erneut AC-8, When Tabwechsel per Tab-Leiste, Then ist der Rahmen weg. Test: `testRahmenVerschwindetBeimNaechstenTipp`.
- **AC-14 (UI): laufende Einheit.** Given ein gestartetes Programm (Play-Knopf der Zeile, Lauf-Bildschirm sichtbar) bzw. eine laufende Atemübung, When die Tipp-Eingabe eintrifft, Then bleibt der Lauf-Bildschirm stehen, kein Tabwechsel, kein Rahmen; nach Beenden des Laufs ist ebenfalls kein Rahmen da (Ziel wurde verworfen, nicht gemerkt). Test: `testLaufendeEinheitWirdNichtUnterbrochen`.
- **AC-15 (UI): Erinnerung ohne `target`.** Given eine Tipp-Eingabe ohne `target` (leeres JSON `{}` bzw. unlesbarer Text), Then bleibt der Tab unverändert (Meditation) und es gibt keinen Rahmen. Test: `testOhneZielBleibtAlles`.
- **AC-16 (Unit/UI): NoAlc-Aktionsknöpfe unverändert.** Der bestehende Zweig (`trackerID`, `levelIdForNotificationAction`) ist unverändert (Diff zeigt nur eine Ergänzung vor `completionHandler()`), die bestehenden Tests `SmartReminderEngineTests` und Tracker-UI-Tests bleiben grün, ohne dass eine Erwartung geändert wird. Zusätzlich Unit: der Routing-Aufruf wird nur bei `actionIdentifier == UNNotificationDefaultActionIdentifier` gemacht (Hilfsfunktion `ReminderRouting.shouldRoute(actionIdentifier:)`, `NOALC_STEADY` → false). Test: `testNurStandardTippRoutet`.
- **AC-17 (Durchlauf, „App benutzen“, durch Claude im Simulator): echter Mitteilungstipp.** Given die App im Simulator `iPhone 17 Pro` (iOS 27.2) mit gelieferter Erinnerung samt Programm (Lieferung per Startargument) und erteilten Mitteilungsrechten, When eine Mitteilung mit `userInfo["target"]` per `xcrun simctl push` zugestellt und auf dem Sperrbildschirm bzw. Banner angetippt wird, jeweils (a) Kaltstart (App beendet), (b) Warmstart (App im Hintergrund), Then Tab Workout, Zeile sichtbar, Rahmen sichtbar; Belege als Screenshots im Validierungsbericht (Rahmen blau, Zeile gescrollt). Kein Gerät von Henning.
- **AC-18 (jede Runde): Umfang und Build.** Given der Diff, Then genau die fünf App-Dateien dieser Spec, die zwei Testdateien, diese Spec und Workflow-Dokumente; Produktiv-Diff höchstens 250 Zeilen, keine Funktion über 50 Zeilen; iOS, Watch und Widget bauen; bestehende Unit-Suite grün; kein neuer Eintrag in `Localizable.xcstrings`, `Info.plist`, `@AppStorage`. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD -- "Meditationstimer iOS"`, Builds, `Executed N tests` mit N ≥ 1.

## Tests

- **Unit, neu:** `LeanHealthTimerTests/ReminderRouteTests.swift` (AC-1 bis AC-7, AC-16 Teil Unit). Reine Funktionen, keine Mitteilungszentrale, kein UI.
- **UI, neu:** `LeanHealthTimerUITests/ReminderTapUITests.swift` (AC-8 bis AC-16). Start mit `enable-testing`, Startargument `uitest-reminder-tap` und Umgebungsvariable `UITEST_REMINDER_TARGET` (JSON-Text wie `userInfo["target"]`, z. B. `{"type":"workout","id":"claude.uitest-rt-prog-ab12cd"}`); optional `UITEST_REMINDER_DELAY` in Sekunden (Warmstart, Standard 0 = beim App-Start vor der ersten Oberfläche). Die Lieferung geht vorher über `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY`, **eigene Umschläge im Test gebaut** nach Muster `ClaudeKennzeichenUITests.swift` (`envelope`, `programItem`, `breathItem`, Rücknahme im `tearDown`; eindeutige ASCII-Namen mit Suffix). Die Vertragsbeispiele aus `Contracts/deliveries/valid/` werden nicht verwendet: sie kamen im Walk-Test für den Entwurf nicht an (Rücken C fehlte; Ursache offen, siehe Risiken).
- **Hilfen:** `openTab(_:)` positionsbasiert (Tab-Knöpfe haben keine Kennung), `element(_:)` über `descendants(matching: .any)`, `dismissSystemAlertsIfAny()` und `HealthSheetHelper.swift` für Health-Blätter.
- **RED zuerst:** Unit-Tests scheitern am Übersetzungsfehler (`ReminderRouting`, `init?(userInfo:)` fehlen); UI-Tests scheitern, weil `reminder.highlight.*` nicht existiert.
- **Bestehende Tests:** `SmartReminderEngineTests`, `ClaudeKennzeichenUITests`, Tracker-UI-Tests bleiben grün, ohne geänderte Erwartung.

## Test Plan

- [ ] Unit: AC-1, AC-2 (Parser Rundlauf, unlesbare Eingaben)
- [ ] Unit: AC-3 bis AC-7 (Planung Programm, Atemübung, nur Tab, laufende Einheit, Kennungen `claude.*` und `own.<uuid-klein>`)
- [ ] Unit: AC-16 (nur Standard-Tipp routet)
- [ ] UI: AC-8, AC-9 (Programm Warmstart, Atemübung Kaltstart: Tab, Scroll, Rahmen, kein Start)
- [ ] UI: AC-10, AC-11, AC-15 (nur Tab, unbekanntes Ziel, ohne `target`)
- [ ] UI: AC-12, AC-13 (Rahmen bleibt stehen, verschwindet beim Tipp und beim Tabwechsel)
- [ ] UI: AC-14 (laufende Einheit)
- [ ] Durchlauf: AC-17 (`xcrun simctl push`, Kalt- und Warmstart, Screenshots)
- [ ] Umfang und Build: AC-18

## Risiken

- **Kaltstart-Reihenfolge:** `didReceive` kann vor `ContentView` laufen; `pending` überbrückt das. Prüfen im Durchlauf AC-17(a) mit echtem Tipp, nicht nur mit Startargument.
- **Scrollen im Kaltstart:** Der Ziel-Tab entsteht erst mit dem Tabwechsel; `ScrollPosition.scrollTo` muss nach dem Laden der Liste laufen (ein Tick versetzt). Trägt `ScrollPosition` nicht (Zeile außerhalb des Bildes), Rückfall `ScrollViewReader`: Block der Zeilen wird eingerückt (Diff bis etwa +60 Zeilen je Tab, bleibt unter 250, sonst Schnitt 61-2a/61-2b).
- **Tippgeste:** `simultaneousGesture` am äußeren Rahmen kann Tipps der Zeilen oder Scrollen stören. Belegt durch AC-12/13 (Tipp auf Play-Knopf bleibt wirksam, Liste scrollt); sonst Rückfall: `Color.clear`-Fläche unter der Zeile.
- **Swift 6:** `init?(userInfo:)` ist `nonisolated` und rein; im nonisolated Teil von `didReceive` vor dem `Task` ausgewertet, nur das `Sendable`-Enum geht in den `@MainActor`-Task (`userInfo` selbst nicht, weil nicht `Sendable`).
- **Offener Editor oder Info-Blatt im Ziel-Tab:** nicht gesondert behandelt; ein Blatt verdeckt den Rahmen, der nach dem Schließen sichtbar bleibt. Kein Absturz erwartet; kein AC. Offener Punkt für den PO, nur wenn es im Betrieb stört.
- **Vertragsbeispiele kommen nicht an:** Im Walk-Test für den Entwurf legte `uitest-claude-apply` mit `reminder-program-in-delivery.json` kein „Rücken C“ an. Ursache ungeklärt (vermutet: Beispieldatei trägt `deliveryId`/Format, die der Testeinstieg ablehnt oder bereits als angewandt merkt). Deshalb eigene Umschläge in den UI-Tests; die Ursache wird in der Analyse des RED-Schritts nachgeschlagen, nicht in dieser Runde behoben.
- **UI-Tests und Ton:** Läufe sind hörbar (PO 2026-11-27); keine Töne hinzufügen, keine Stummschaltung durch diese Runde.

## Definition of Done

- [ ] AC-1 bis AC-16 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1 (UI-Einzeltests als `Klasse/Methode`)
- [ ] Vollständige Unit-Suite grün; bestehende `SmartReminderEngineTests`, `ClaudeKennzeichenUITests` und Tracker-UI-Tests grün ohne geänderte Erwartung
- [ ] Durchlauf AC-17 im Simulator durch Claude (Kalt- und Warmstart per `xcrun simctl push`) mit Screenshots im Validierungsbericht
- [ ] Build grün für iOS (Simulator `iPhone 17 Pro`, iOS 27.2), Watch und Widget
- [ ] AC-18: nur die fünf App-Dateien dieser Spec, Produktiv-Diff ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen; kein neuer Text, kein neuer `@AppStorage`-Schlüssel, keine neue Berechtigung
- [ ] Issue #61 mit Stand der Runde 61-2 aktualisiert

## Changelog

- 2026-11-30: Initial spec created (Variante B, Rahmen bleibt bis zum nächsten Tipp, PO-Freigabe des Entwurfs 2026-11-30)
