---
entity_id: feature-202-sperrbildschirm
type: feature
created: 2026-12-06
updated: 2026-12-06
status: draft
workflow: feat-202-sperrbildschirm
issue: 202
epic: 160
parent: "GitHub-Issue #160 (Epic Inhaltsmodell-Umbau)"
affected_files:
  - Meditationstimer iOS/Models/FlowSpec.swift
  - Meditationstimer iOS/Tabs/AtemView.swift
  - Meditationstimer iOS/LiveActivityController.swift
  - MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
---

# S11/11 Sperrbildschirm für jede Meditation (#202)

**Von Claude lieferbar: ja.** Kein Formatfeld nötig: Der Sperrbildschirm leitet sich aus dem Ablauf ab, den Claude schon mit `breath_create` liefert (Abschnitte, Stille, Atem, Halten bis Tippen, Titel, Glocken). Jede heutige und künftige Meditation bekommt die Anzeige ohne Zutun; die Beschreibung ändert sich nicht (Vertrag Regel 6).

## Approval

- [ ] Approved

## Zusammenfassung

Der Atem-Abspieler zeigt auf dem Sperrbildschirm und in der Dynamic Island heute nur einen Pfeil (Phase 1 bis 4) und eine Gesamt-Endzeit. Künftig zeigt er dieselbe Anzeige wie ein Workout-Schritt (G9, #169), ohne Pfeil: eine orange Zeile mit dem Text des Abspielers („Abschnitt x von y · Titel, Stille, Atemmuster oder Luft anhalten“), groß die Restzeit des Abschnitts über alle seine Runden, klein die Restzeit der Sitzung. Bei „Halten bis Tippen“ zählt groß die Zeit seit Beginn hoch, die kleine Zeile entfällt, solange noch ein Halten bevorsteht. Das behebt zugleich, dass die Gesamtzeit während des Haltens weiterläuft. Der Satz je Abschnitt (S5) erscheint dort nicht.

## Purpose

Der Rahmen Meditation (ADR 0002) soll auch bei gesperrtem Telefon zeigen, wo man in der Meditation steht. Heute zeigt Stille einen hochzeigenden Pfeil (`Phase.init` fällt auf `.inhale`), Abschnitt und Titel fehlen, und beim Halten bis Tippen läuft die Gesamtzeit falsch weiter. Der Schritt schließt den Umbau (Epic #160, Schritt S11) ab.

## Source

- Kontext und Analyse (verbindlich, Variante B): `DOCS/context/feat-202-sperrbildschirm.md`
- Issue #202 mit AC-1 bis AC-9 und dem Kommentar „Entwurf freigegeben (PO, 2026-12-06)“ (verbindliche Gestaltung, siehe „Entwurf und Wortlaut“)
- Entwurfsseite: `DOCS/artifacts/feat-202-sperrbildschirm/entwurf.html` (Bilder `entwurf-light.png`, `entwurf-dark.png`)
- Entscheidung: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (K1 bis K7)
- Vertrag: `DOCS/vertrag/lieferformat.md` (Regel 6 und Zeile zu S11), Lieferprobe `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json`
- Vorlagen für Aufbau: `DOCS/specs/features/feature-212-meditation-satz.md`, `feature-211-meditation-stille-glocken.md`; Vorbild im Code: `LiveStepFields.workout(...)` in `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (G9, #169)

Die Akzeptanzkriterien folgen Nummerierung und Inhalt des Issue-Texts #202 (AC-1 bis AC-9), abgeglichen am 2026-12-06.

## Ziel vor Ticket

- **Bereich:** Meditation. **Baustein:** fester Rahmen des Abspielers, Teil Sperrbildschirm und Dynamic Island.
- **Was die App schon kann:** Workout-Programme zeigen den aktuellen Schritt auf dem Sperrbildschirm (G9: sechs optionale Schrittfelder im `ContentState`, `LiveStepFields`, Widget `WorkoutStepContent`). Der Atem-Abspieler (`AtemView`, `ownerId` `AtemTab`) startet eine Live Activity, meldet aber nur Phase und Gesamt-Endzeit.
- **Echter Unterschied:** Atem, Stille, Satz-Meditationen und Halten bis Tippen zeigen Abschnitt, Titel und die richtige Restzeit, abgeleitet aus dem Ablauf. Das ist eine Fähigkeit des Rahmens, kein Einzelfall. Wird gebaut.

## Entwurf und Wortlaut (PO-Freigabe 2026-12-06)

Gewählt laut Freigabe-Kommentar im Issue (Variante ohne Pfeil):

- Anzeige wie die Workout-Anzeige aus G9, **ohne Pfeil**.
- **Orange Zeile:** der Text des Abspielers „Abschnitt %1$d von %2$d · %3$@“, wobei `%3$@` der Titel, „Stille“, das Atemmuster oder „Luft anhalten“ ist (Halten bis Tippen).
- **Groß:** Restzeit des Abschnitts über alle Runden des Abschnitts.
- **Klein:** Restzeit der Sitzung. Sie entfällt, solange noch ein Halten bis Tippen kommt (das aktuelle eingeschlossen), weil die Sitzung dann kein bekanntes Ende hat.
- **Halten bis Tippen:** groß die Zeit seit Beginn, zählt hoch. Die Anzeige wird nicht grau (kein Ablaufdatum).
- **Satz je Abschnitt** (S5) erscheint nicht.
- Dynamic Island (kompakt und erweitert) folgt derselben Logik.

**Neue feste sichtbare Texte: keine.** Genutzt werden die vorhandenen Texte „Abschnitt %1$d von %2$d · %3$@“, „Luft anhalten“ (Schlüssel „Hold your breath“) und „Stille“ (Schlüssel „Silence“). Keine neuen Einträge in `Localizable.xcstrings`.

## Lösung (Variante B)

1. **Reine Funktion** `LiveStepFields.breath(spec: FlowSpec, cursor: FlowCursor, label: String, phaseStart: Date)` in `Meditationstimer iOS/Models/FlowSpec.swift` (Erweiterung von `LiveStepFields`, ohne Zustand und ohne Bundle, Muster `workout(...)`). `label` ist der fertige Abspieler-Text. Sie liefert die Schrittfelder plus das Abschnittsende (Rückgabe als kleines Paar oder zusätzlicher Wert, Festlegung in Phase 5):
   - `stepLabel` = `label`.
   - **Abschnittsende** = `phaseStart` + Rest des aktuellen Schritts + die restlichen Schritte der laufenden Runde + alle weiteren Runden des Abschnitts. Glocken sind Schritte der Dauer 0 und gehen mit 0 s in die Summe ein (auch die Startglocke und Intervallglocken von Stille).
   - Gewöhnlicher Schritt: `stepKind` = `timed`, `totalOpen` = true, solange ab dem aktuellen Schritt noch ein Halten bis Tippen folgt, sonst false.
   - Halten bis Tippen: `stepKind` = `hold` (neu), `stepStartDate` = `phaseStart`, `totalOpen` = true.
   - **Sitzungsende** = `phaseStart` + Restdauer aller noch folgenden Schritte (ohne Halten, das zählt 0). Es ersetzt die heutige Rechnung `start + totalSeconds + held`, die während des Haltens weiterlief.
2. **`staleDate` nil auch bei `hold`** (`LiveActivityController.staleDate(step:isPaused:now:)`), sonst graut iOS die Anzeige nach 15 s aus; Halten hat kein Ende.
3. **AtemView** versorgt drei Aufrufe mit `step:` und `phaseEndDate:` (statt nur Phase und Endzeit): `requestStart` in `beginSessionAfterCountdown`, `update` in `onPhaseChanged`, `forceStart` im Konflikt-Neustart. `onPhaseChanged` feuert bei jedem Nicht-Glocken-Schritt aus `advance()`, auch nach dem Tipp (`endHold()` ruft `advance()`); zusätzliche Updates sind nicht nötig. AtemView kennt keine Pause, also kein Pausen-Zweig. Der Pfeil-Parameter `phase` bleibt für die Rückfallanzeige unverändert.
4. **`sectionName` wird statisch gehoben** (heute `private` in `PhaseProgressView`, `AtemView.swift` um Z. 815) zu einer gemeinsam genutzten Funktion, die der Abspieler (Z. 751) und die Live Activity benutzen; ebenso die Zusammensetzung „Abschnitt %1$d von %2$d · %3$@“. Der Abspieler zeigt danach exakt denselben Text wie der Sperrbildschirm. Form: `AtemView.sectionLabel(preset:cursor:bundle: Bundle = .main) -> String` (Bundle für den Unit-Test auf Deutsch und Englisch, AC-12); die Live Activity bekommt den Text immer, auch bei einem einzigen Abschnitt („Abschnitt 1 von 1 · Muster“, AC-13), der Abspieler zeigt ihn wie bisher nur bei mehreren Abschnitten oder Stille.
5. **Widget additiv** (`MeditationstimerWidgetLiveActivity.swift`): nur im Zweig `stepKind == "hold"` anders. Groß der Aufwärtszähler seit `stepStartDate` (wie bei `reps`, `StepElapsedText`), klein leer. Gilt für Sperrbildschirm, Dynamic Island kompakt und erweitert. `timed`, `reps`, `switch` und der Bestand ohne `stepKind` bleiben unverändert.
6. **Prüfelement (nur DEBUG, nur `enable-testing`):** unsichtbares `atem.session.liveStep` in `AtemView` mit den zuletzt gesendeten Feldern (siehe Acceptance Criteria), damit die Lieferprobe als UI-Test rot/grün messbar ist.
7. **Konsolenzeile:** Die vorhandene Zeile `[LiveActivity] UPDATE … stepKind=…` und die Startzeile `START attempt …` im `LiveActivityController` nennen zusätzlich `stepLabel` und `totalOpen` (Diagnose, zwei Druckzeilen).

**Nicht angefasst:** kein neues Feld in `MeditationAttributes.ContentState` (beide Kopien `Meditationstimer iOS/MeditationActivityAttributes.swift` und `MeditationstimerWidget/MeditationActivityAttributes.swift` bleiben unverändert), keine Datei unter `server/`, die Beispieldateien unter `Contracts/deliveries/valid/` bleiben byte-gleich.

## Entscheidungen und Alternativen

| Variante | Inhalt | Dateien | Zeilen | Entscheidung |
|---|---|---|---|---|
| A | nur Zeile und Abschnittsende | 2 | ca. 60 | verworfen: Halten bleibt falsch (Gesamtzeit, Grau-Werden), AC-1 und AC-2 nicht erfüllt |
| **B** | A + `hold`, Gesamtzeit nur ohne offenes Halten, staleDate nil | 4 | ca. 140 | **gewählt** |
| C | B + Pfeil behalten und Satz zeigen | 5 | ca. 230 | verworfen: nahe der Grenze, mehr Widget-Bau; Pfeil bei Stille ist falsch, Satz ist vom PO ausgeschlossen |

Verworfene Entwurfsalternativen (Entwurfsseite, PO): Pfeil behalten; Satz des Abschnitts zusätzlich zeigen. Kein Modell nötig: alles ist Regelrechnung über den vorhandenen Ablauf.

## Scope

### Affected Files

App-Code (zählt zum Limit; 4 Dateien, geschätzt ca. 140 Zeilen, Grenze 250):

| Datei | Change Type | Zweck | Zeilen (geschätzt) |
|---|---|---|---|
| `Meditationstimer iOS/Models/FlowSpec.swift` | MODIFY | `LiveStepFields.breath(...)` mit Abschnittsende über Runden, Sitzungsende, `totalOpen`, `hold` | 55 |
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY | `sectionName` und Abschnittstext statisch heben; Start, Update und `forceStart` mit `step:` und `phaseEndDate:`; Prüfelement `atem.session.liveStep` (nur DEBUG) | 50 |
| `Meditationstimer iOS/LiveActivityController.swift` | MODIFY | `staleDate` nil bei `hold`; Diagnosezeilen um `stepLabel`, `totalOpen` | 8 |
| `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift` | MODIFY | `hold`-Zweig: groß Aufwärtszähler, klein leer; Dynamic Island kompakt und erweitert | 27 |

Neue Strings: keine. Kein Asset, keine Projektdatei-Änderung, keine Berechtigung, keine `@AppStorage`-Schlüssel.

Vertrag, Doku, Tests (zählen nicht zum Limit):

| Datei | Change Type | Zweck |
|---|---|---|
| `DOCS/vertrag/lieferformat.md` | MODIFY | S11 fortschreiben (siehe „Vertragsfortschreibung“), im selben Änderungssatz |
| `Meditationstimer iOS/CLAUDE.md` | MODIFY | Satz „Atem folgt in #202 (S11)“ durch den Ist-Stand ersetzen |
| `LeanHealthTimerTests/LiveStepFieldsBreathTests.swift` | CREATE | Unit-Tests der reinen Funktion (Annahme A1) |
| `LeanHealthTimerTests/LiveStepFieldsTests.swift` | MODIFY | `staleDate` bei `hold` nil (Bestand unverändert) |
| `LeanHealthTimerUITests/MeditationSperrbildschirmUITests.swift` | CREATE | Lieferprobe und Kette (Annahme A2) |
| `Tests/release/test-202-umfang.sh` | CREATE | Prüfskript AC-4, AC-5, AC-8, AC-9 |

### Estimated Changes

- Dateien: 4 App-Dateien, 6 weitere (Vertrag, Doku, Tests); nach Projektregel zählen für die Grenze von 4–5 Dateien und 250 Zeilen nur App-Dateien
- LoC App-Code: ca. 140 Zeilen geändert (Zugänge und Abgänge zusammen) (Grenze 250 gilt nur für App-Code)

## Vertragsfortschreibung

`DOCS/vertrag/lieferformat.md` (Regel 6 und die S11-Zeile, die schon „ändert nichts am Format“ nennen) bekommt einen Block „S11 (#202): Sperrbildschirm“ mit diesem Inhalt:

- Es gibt **keine neuen Felder** und keine neue Formatfassung; `felder.json` bleibt unverändert.
- Der Sperrbildschirm leitet sich aus dem Ablauf ab: Abschnittszeile aus Abschnittsnummer, Titel, „Stille“, Atemmuster oder „Luft anhalten“; Restzeit des Abschnitts über alle Runden (Glocken zählen 0 s); Restzeit der Sitzung entfällt, solange ein Halten bis Tippen folgt; Halten zählt hoch.
- Der Satz je Abschnitt (S5) erscheint dort nicht.
- Die Lieferprobe `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json` gilt als lieferbar (`deliverableToday` unverändert aus dem Bestand prüfen). `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` bleiben grün.

## Expected Behavior

- **Input:** laufende Atem-Sitzung (jede Vorlage, auch geliefert) im `AtemView`-Abspieler.
- **Output:** Live Activity mit `stepLabel`, `stepKind` (`timed` oder `hold`), `phaseEndDate` = Abschnittsende, `endDate` = Sitzungsende, `stepStartDate` bei `hold`, `totalOpen` wie oben; `staleDate` nil bei `hold`.
- **Side effects:** keine neuen Berechtigungen, keine Info.plist-Änderung, keine SwiftData-Migration, kein neues `ContentState`-Feld. Workout-, Offen- und Bestandsanzeigen unverändert. Die Offene Meditation (`Meditation`-Tab) ist nicht Teil (eigene Activity, kein Abschnitt).

## Beispiele (Bestand, unverändert)

| Datei (`Contracts/deliveries/valid/`) | Zeigt |
|---|---|
| `breath-wim-hof-runden.json` | 3 Abschnitte (30× 2/2, Halten bis Tippen, 5/15/1), Folge ×3, ausgerollt 9 Abschnitte |
| `breath-zazen-25.json` | Stille „Sitzen“ 1500 s mit Glocke alle 5 min, „Ausklang“ 120 s |
| `breath-koerperreise-am-abend.json` | 8 Stille-Abschnitte à 90 s mit Titel und Satz |

Lieferprobe für S11: `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json`. Keine dieser Dateien wird geändert.

## Acceptance Criteria

Nummerierung und Inhalt folgen dem Issue #202 (AC-1 bis AC-9), konkretisiert mit der freigegebenen Gestaltung. Jedes Kriterium ist ein automatischer Test (Unit, UI oder Prüfskript); die Bilder des Sperrbildschirms kommen zusätzlich aus dem registrierten Durchlauf als Nutzer (DoD). UI-Tests prüfen nie festen deutschen Text (CI läuft englisch), sondern Kennungen, Zahlen und Werte aus den Beispieldateien.

**Beleg der Live-Activity-Inhalte im UI-Test:** Widget-Prozess und Konsole sind aus XCUITest nicht lesbar (`LiveActivityStepUITests`, Kopfkommentar). Damit die Lieferprobe ein echter roter UI-Test ist (Projektregel „Lieferprobe zuerst“), legt `AtemView` **nur in DEBUG und nur mit dem Startargument `enable-testing`** ein unsichtbares Element `atem.session.liveStep` an, dessen `accessibilityValue` die zuletzt an die Live Activity gesendeten Felder trägt: `kind=<stepKind>|section=<x>/<y>|total=<open|closed>|ended=<0|1>`. Es spiegelt genau den Wert, den `AtemView` an `LiveActivityController` übergibt, rechnet nichts selbst und ist im Release nicht vorhanden. Die Konsolenzeile `[LiveActivity] UPDATE … stepKind=… stepLabel=… totalOpen=…` bleibt der Beleg im Durchlauf.

- **AC-1 (Lieferprobe, K1/K3, UI):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json` (unverändert) WHEN der UI-Test sie startet und die App in den Hintergrund schickt und zurückholt THEN trägt `atem.session.liveStep` ohne Zutun `kind=timed|section=1/N|total=open`; im Abschnitt mit Halten bis Tippen (Abschnitt 2) `kind=hold|total=open` (Halten bis Tippen statt ablaufender Zeit); nach dem Tipp aus dem Halten (nach der Fehltipp-Sperre von 1 s) wieder `kind=timed` mit dem Folgeabschnitt. Erster roter Test: heute gibt es weder Element noch Schrittfelder für Atem.
- **AC-2 (Zustand aus der Beschreibung, K5, Unit):** GIVEN `breath-wim-hof-runden.json` (ausgerollt 9 Abschnitte) WHEN `LiveStepFields.breath` für die Abschnitte gebildet wird THEN gilt:
  - Abschnitt 1 (30× 2/2), erste Runde, erster Schritt: `stepLabel` = derselbe Text wie der Abspieler („Abschnitt 1 von 9 · <Muster>“ aus der gehobenen Funktion), `stepKind` = `timed`, Abschnittsende = `phaseStart` + 120 s (alle 30 Runden), `totalOpen` = true; nach 10 Runden liegt das Ende 80 s nach Beginn von Runde 11.
  - Abschnitt 2 (Halten bis Tippen): `stepKind` = `hold`, `stepLabel` „Abschnitt 2 von 9 · <Luft anhalten>“, `stepStartDate` = `phaseStart`, `totalOpen` = true; `staleDate(step:isPaused:now:)` mit `hold` = nil.
  - Abschnitt 9 (nach dem letzten Halten): `totalOpen` = false, Sitzungsende = `phaseStart` + Restdauer aller folgenden Schritte (kein weiterlaufendes `held` mehr).
  - Die Beschreibung trägt kein Feld für den Sperrbildschirm (Felder kommen nur aus `FlowSpec`).
- **AC-3 (Raster, K3/K4, Unit + UI):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN „Zazen 25“ und „Körperreise am Abend“ aus ihren Beispieldateien laufen THEN
  - Unit Zazen: Cursor nach der ersten Glocke → `stepLabel` „Abschnitt 1 von 2 · Sitzen“, Abschnittsende = 1500 s nach Abschnittsbeginn (Glocken der Dauer 0 verfälschen die Summe nicht), `totalOpen` = false; ein Stille-Abschnitt ohne Titel heißt „Stille“.
  - Unit Körperreise: Abschnitt 3 → `stepLabel` „Abschnitt 3 von 8 · <Titel von sections[2]>“, enthält den Satz nicht, Abschnittsende = `phaseStart` + Rest der 90 s.
  - UI Zazen (per `uitest-claude-apply`, eigene `deliveryId`): nach Start und Hintergrund trägt `atem.session.liveStep` `kind=timed|section=1/2|total=closed`.
- **AC-4 (kein Dienst- oder Formatwechsel, Prüfskript):** GIVEN die Beispieldateien „Wim-Hof-Runden“, „Zazen 25“ und „Körperreise am Abend“ sowie die Lieferprobe WHEN `Tests/release/test-202-umfang.sh` gegen `origin/main` läuft THEN meldet es Exit 0 nur, wenn `git diff --quiet origin/main -- Contracts/deliveries/valid/breath-wim-hof-runden.json Contracts/deliveries/valid/breath-zazen-25.json Contracts/deliveries/valid/breath-koerperreise-am-abend.json Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json server/ DOCS/vertrag/felder.json 'Meditationstimer iOS/MeditationActivityAttributes.swift' MeditationstimerWidget/MeditationActivityAttributes.swift` leer ist (byte-gleich, nichts unter `server/`, kein neues Format- oder `ContentState`-Feld); zusätzlich ist `Scripts/test-vertrag.sh` grün (Prüfer des Dienstes).
- **AC-5 (Wortlaut):** GIVEN `Localizable.xcstrings` WHEN `Tests/release/test-202-umfang.sh` läuft THEN ist die Datei gegenüber `origin/main` unverändert (kein neuer Schlüssel, kein neuer sichtbarer Text laut Freigabe-Kommentar); GIVEN die Felder aus AC-2/AC-3 WHEN der Unit-Test die Bezeichnungen prüft THEN stammen sie aus den bestehenden Schlüsseln „Abschnitt %1$d von %2$d · %3$@“, „Hold your breath“ („Luft anhalten“) und „Silence“ („Stille“). Die bestehenden Texte des Sperrbildschirms aus G9 bleiben.
- **AC-6 (Bestand, K6):** GIVEN ein laufendes Workout wie vor dem Schritt (G9) WHEN die App im Hintergrund ist THEN gleiche Felder wie vorher: `LiveStepFieldsTests`, `LiveActivityContentStateTests` und `LiveActivityStepUITests` bleiben unverändert grün; `staleDate` für `reps`, `timed`, `switch` und pausiert wie bisher; Widget-Änderung nur im Zweig `hold`; alter JSON-Zustand ohne Schrittfelder bleibt dekodierbar.
- **AC-7 (Beenden, K2, UI):** GIVEN „Wim-Hof-Runden“ (Lieferprobe) läuft mit Live Activity WHEN der Test die Sitzung mit „Beenden“ beendet THEN trägt `atem.session.liveStep` unmittelbar davor `ended=0` und der Abspieler verschwindet; der Aufruf `LiveActivityController.end` bleibt auf dem bestehenden Weg (Unit: kein geänderter Endpfad). Konsolenzeile `[LiveActivity] END` im Durchlauf.
- **AC-8 (K7, keine neue Oberfläche, Prüfskript):** GIVEN der Schritt ist fertig WHEN `Tests/release/test-202-umfang.sh` läuft THEN scheitert es, wenn der Diff gegen `origin/main` eine neue Datei unter `Meditationstimer iOS/` oder `MeditationstimerWidget/` anlegt, eine hinzugefügte Zeile mit `@AppStorage` enthält oder eine Einstellungs-Datei (`*Settings*.swift`) ändert; das Element `atem.session.liveStep` existiert nur in DEBUG mit `enable-testing` (UI-Test ohne `enable-testing` ist nicht vorgesehen; Prüfung im Code über `#if DEBUG`).
- **AC-9 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll mit `Executed N tests`, N ≥ 1; bestehende Suiten grün (`LiveStepFieldsTests`, `LiveActivityContentStateTests`, `LiveActivityStepUITests`, `AtemLieferungUITests`, `AtemSectionsUITests`, `MeditationLieferungUITests`, `MeditationSatzUITests`, `FlowSpecBridgeTests`); höchstens 250 Zeilen App-Code (Tests zählen nicht), nur die vier App-Dateien der Scope-Tabelle (`Tests/release/test-202-umfang.sh`).

### Ergänzte Akzeptanzkriterien (Issue #202, 2026-12-06, Wirkung end-to-end)

Bindend wie AC-1 bis AC-9, übernommen aus dem Issue-Text, konkretisiert:

- **AC-10 (Wirkung je Abschnittsart, D3, Unit + UI):** Für jede Abschnittsart, die eine Meditation laut Vertrag haben kann, zeigt ein Test einen eigenen, benannten Zustand; zwei Lieferungen, die sich nur in der Abschnittsart unterscheiden, führen zu unterschiedlichen Zuständen. Tabelle Abschnittsart → Zustand → Test:

  | Abschnittsart (Vertrag) | Zustand der Live Activity | Test |
  |---|---|---|
  | Atem mit Phasen | `kind=timed`, Bezeichnung = Atemmuster bzw. Titel, Abschnittsende über alle Runden | `LiveStepFieldsBreathTests/testWimHofAbschnitt1EndeNachAllenRunden`, UI `testLieferprobeWimHofMeldetAbschnittUndHalten` |
  | Halten bis Tippen (`untilTap`) | `kind=hold`, Bezeichnung „Luft anhalten“, hochzählend ab `stepStartDate`, `total=open`, `staleDate` nil | `testWimHofHaltenIstHoldMitOffenemEnde`, `LiveStepFieldsTests/testStaleDateNilBeiHold`, UI wie oben |
  | Stille nach Zeit (`type` `silence`, ohne Titel) | `kind=timed`, Bezeichnung „Stille“, Glocken zählen 0 s | `testStilleOhneTitelHeisstStille`, `testZazenGlockenZaehlenNull` |
  | Stille mit Titel | `kind=timed`, Bezeichnung = Titel | `testZazenGlockenZaehlenNull`, UI `testZazenMeldetAbschnittOhneHalten` |
  | Abschnitt mit Satz (`text`) | `kind=timed`, Bezeichnung = Titel, Satz nicht enthalten | `testKoerperreiseZeigtTitelNichtDenSatz` |
  | Paarvergleich | dieselbe Lieferung einmal mit Atem-, einmal mit Halten- und einmal mit Stille-Abschnitt an Stelle 2 → drei verschiedene benannte Zustände (`timed`+Muster, `hold`+„Luft anhalten“, `timed`+„Stille“) | `LiveStepFieldsBreathTests/testNurAbschnittsartVerschiedenGibtVerschiedeneZustaende` |

  „Stille bis Tippen“ kennt der Vertrag nicht (Stille-Abschnitt ohne `untilTap`, `lieferformat.md` Z. 66; einziger Tipp-Abschnitt ist „Halten bis Tippen“); trifft nicht zu.
- **AC-11 (Wirkung über die Zeit, D4, UI):** GIVEN „Zazen 25“ in einer gekürzten Fassung (im UI-Test aus `breath-zazen-25.json` gebildet, Abschnitt 1 auf 20 s und Abschnitt 2 auf 20 s gekürzt, sonst unverändert; eigene `deliveryId`, eigene `itemId`) läuft und die App ist im Hintergrund WHEN der erste Abschnitt im laufenden Ablauf endet THEN trägt `atem.session.liveStep` nach dem Zurückholen ohne Zutun `section=2/2` mit `kind=timed|total=closed` (Test `MeditationSperrbildschirmUITests/testZazenGekuerztWechseltImHintergrundAufAbschnitt2`). Der Wechsel entsteht im Ablauf der App (Ticker im Hintergrund), nicht durch gesetzte Daten.
- **AC-12 (Anzeige, D4/D9, Unit + Durchlauf):** Die Texte, die Sperrbildschirm und Dynamic Island aus dem Zustand bilden, sind durch einen Unit-Test belegt, auf Deutsch und Englisch: `AtemView.sectionLabel(preset:cursor:bundle:)` liefert mit dem Bundle `de.lproj` „Abschnitt 2 von 9 · Luft anhalten“ bzw. „Abschnitt 1 von 2 · Sitzen“ und mit `en.lproj` „Section 2 of 9 · Hold your breath“ bzw. „Section 1 of 2 · Sitzen“ (Vergleichswerte aus den Schlüsseln der App-Bundles gebildet); Restzeiten sind Datumswerte (`phaseEndDate`, `endDate`, `stepStartDate`) aus AC-2/AC-3, die das Widget als System-Zeitanzeige darstellt (Test `LiveStepFieldsBreathTests/testAnzeigetexteDeutschUndEnglisch`). Der Durchlauf enthält ein Bild des echten Sperrbildschirms im Simulator. **Grenze:** Der Widget-Code liegt in keinem Test-Ziel (eigene Erweiterung, Projektdatei unverändert); die Wahl „Halten → hochzählend, klein leer“ belegen das Bild und die Konsolenzeile. Ist das Bild im Simulator nicht herstellbar, steht das im Abschlusskommentar mit der Konsolen-Diagnose.
- **AC-13 (Bestand Atem, D7, UI):** Die eingebaute Atemübung „Box Breathing“ wird mit erfasst und zeigt die neuen Angaben: `atem.session.liveStep` trägt `kind=timed|section=1/1|total=closed` (Test `MeditationSperrbildschirmUITests/testBoxBreathingZeigtNeueAngaben`). Der Abspieler selbst bleibt unverändert (Abschnittszeile dort weiter nur bei mehreren Abschnitten oder Stille); auf dem Sperrbildschirm steht immer „Abschnitt 1 von 1 · Muster“.

### Definition of Done des Epics #160 (D1 bis D14) für diesen Schritt

| Punkt | Beleg in diesem Schritt |
|---|---|
| D1 Lieferprobe | AC-1 (erster roter Test), Raster AC-3 (Zazen, Körperreise), AC-13 |
| D2 Kette | trifft nicht zu: weder Dienst noch Lieferformat ändern sich (AC-4); die Lieferprobe ist das `input` von S2, Kettenprobe allgemein #230 |
| D3 Wirkung je Angabe | AC-10 mit Tabelle; keine neue lieferbare Angabe |
| D4 echter Weg | AC-1, AC-7, AC-11 über echte Sitzungen per Lieferung. Neustart: trifft nicht zu, eine laufende Atem-Sitzung übersteht kein App-Ende; beim nächsten Start räumt `LiveActivityController.endStale` (#15) die alte Anzeige ab (Bestand, unverändert) |
| D5 ältere App | trifft nicht zu: keine neue Angabe, ältere Apps bekommen dieselbe Lieferung und zeigen die alte Anzeige |
| D6 Ablehnung | trifft nicht zu: kein neues Feld, keine neue Grenze; Bestand in `Scripts/test-vertrag.sh` (AC-4) |
| D7 Bestand | AC-6, AC-13 |
| D8 Ändern und Zurücknehmen | Beenden AC-7; `item_update`/`item_withdraw` unverändert (Bestandstests `AtemLieferungUITests`), Rücknahme im Teardown jedes UI-Tests |
| D9 Oberfläche | AC-5, AC-8, AC-12 |
| D10 Vertrag | Vertragsfortschreibung im selben Änderungssatz |
| D11 Tests | AC-9 |
| D12 Durchlauf | Test Plan 9, Bilder im Issue |
| D13 Nebenbefunde | Abschlusskommentar mit Verbleib (Wirkungsnachweis Altschritte #229, Kettenprobe #230) |
| D14 Gegenprüfung | Tech Lead nach Auslieferung, unabhängig |

## Test Plan

Reihenfolge: **Lieferprobe zuerst** (Projektregel). Alle Tests entstehen vor der Umsetzung (TDD, rot), Bestandsschutz vorher grün. UI-Tests nur über `./Scripts/run-uitests.sh Klasse/Methode`; ein Lauf zählt nur mit `Executed N tests`, N ≥ 1; vor jedem UI-Lauf Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen. UI-Tests nutzen `uitest-claude-apply`, je Lauf eine eigene `deliveryId`, Rückzug im Teardown (Muster `AtemLieferungUITests`) und `HealthSheetHelper`.

- [ ] **1. Lieferprobe** (AC-1), `MeditationSperrbildschirmUITests/testLieferprobeWimHofMeldetAbschnittUndHalten` — erster roter Test.
- [ ] **2. Beenden** (AC-7), `MeditationSperrbildschirmUITests/testBeendenBeendetLiveActivity`.
- [ ] **3. Raster UI** (AC-3), `MeditationSperrbildschirmUITests/testZazenMeldetAbschnittOhneHalten`.
- [ ] **4. Unit Wim Hof** (AC-2), `LiveStepFieldsBreathTests/testWimHofAbschnitt1EndeNachAllenRunden`, `testWimHofHaltenIstHoldMitOffenemEnde`, `testWimHofLetzterAbschnittHatGesamtzeit`; `LiveStepFieldsTests/testStaleDateNilBeiHold`.
- [ ] **5. Unit Raster** (AC-3), `LiveStepFieldsBreathTests/testZazenGlockenZaehlenNull`, `testStilleOhneTitelHeisstStille`, `testKoerperreiseZeigtTitelNichtDenSatz`.
- [ ] **6. Wortlaut** (AC-5), `LiveStepFieldsBreathTests/testBezeichnungenAusBestehendenSchluesseln` und `Tests/release/test-202-umfang.sh` (xcstrings unverändert).
- [ ] **7. Bestand** (AC-6), `LiveStepFieldsTests`, `LiveActivityContentStateTests`, `LiveActivityStepUITests` unverändert grün.
- [ ] **8. Prüfskript** (AC-4, AC-5, AC-8, AC-9): `Tests/release/test-202-umfang.sh` (Muster `test-213-umfang.sh`, Testcode): unveränderte Dateien, keine neuen App-Dateien, kein `@AppStorage`, Zeilenzählung ≤ 250 nur über die vier Scope-Dateien; dazu `Scripts/test-vertrag.sh`.
- [ ] **10. Wirkung je Abschnittsart** (AC-10), `LiveStepFieldsBreathTests/testNurAbschnittsartVerschiedenGibtVerschiedeneZustaende`.
- [ ] **11. Wechsel im Hintergrund** (AC-11), `MeditationSperrbildschirmUITests/testZazenGekuerztWechseltImHintergrundAufAbschnitt2`.
- [ ] **12. Anzeigetexte DE/EN** (AC-12), `LiveStepFieldsBreathTests/testAnzeigetexteDeutschUndEnglisch`.
- [ ] **13. Bestand Box Breathing** (AC-13), `MeditationSperrbildschirmUITests/testBoxBreathingZeigtNeueAngaben`.
- [ ] **9. Durchlauf als Nutzer** (DoD): Simulator, Lieferprobe gespielt, Konsolenzeilen und Bilder von Sperrbildschirm und Dynamic Island (orange Zeile, groß Abschnitts-Restzeit, klein Sitzungs-Restzeit außer im Halten, im Halten hochzählend und nicht grau, kein Pfeil, kein Satz) als Artefakt registriert.

Roter Stand: Tests 1 bis 5 und der Unit-Teil von Test 6 sind vor der Umsetzung rot (`atem.session.liveStep`, `LiveStepFields.breath` und `hold` fehlen). Wächter, die vor der Umsetzung grün sind und grün bleiben müssen: Test 7 (Bestand) und Test 8 (Prüfskript).

## Risiken

- **Halten ohne Ende:** `staleDate` muss nil sein, sonst graut iOS die Anzeige aus (AC-2, Test 4).
- **Abschnittsende über Runden:** Rechnung muss Glocken (0 s) und Startglocke einbeziehen (AC-2, AC-3).
- **Viele Updates:** Wim-Hof Abschnitt 1 hat 120 Updates (30 Runden × 4 Phasen); das ist wie heute je Phase und ändert die Zahl nicht.
- **Bestand Workout:** Widget-Änderung nur additiv im Zweig `hold` (AC-6).
- **Beleg der Darstellung:** Widget-Prozess aus XCUITest nicht lesbar; das Prüfelement belegt die gesendeten Felder, die Darstellung belegt der Durchlauf als Nutzer (Test Plan 9), Pflicht und kein Ersatz durch grüne Tests.
- **Prüfelement:** nur `#if DEBUG` und nur mit `enable-testing`, sonst nicht vorhanden; es spiegelt den übergebenen Wert und rechnet nichts selbst.
- **Konflikt-Neustart:** `forceStart` muss dieselben Felder tragen wie der erste Start (Test über denselben Hilfsaufruf).
- **Geräte:** Nur Simulator; nichts auf Hennings Geräten ohne sein ausdrückliches Wort.

## Nicht im Umfang

- Kein Pfeil, kein Satz je Abschnitt, keine Einstellung, keine Pause (Abspieler kennt keine), kein Vorlesen.
- Kein neues `ContentState`-Feld, keine neue Formatfassung, keine Änderung an `server/` oder an den Beispieldateien.
- Keine Änderung an der offenen Meditation, an Workout-Anzeigen oder an der Watch.
- Kein Hinweis „von Claude“ in der App.

## Annahmen (markiert)

- **A1:** Die Unit-Tests liegen in einer neuen Datei `LiveStepFieldsBreathTests.swift` (kein App-Code, zählt nicht).
- **A2:** Die UI-Tests liegen in einer neuen Datei `MeditationSperrbildschirmUITests.swift`.
- **A3:** Die genaue Rückgabeform von `LiveStepFields.breath` (Felder plus Abschnittsende) legt Phase 5 fest; Namen der Tests sind verbindlich, Parameternamen nicht.
- **A4:** Erledigt: Akzeptanzkriterien am 2026-12-06 mit dem Issue-Text abgeglichen (Nummerierung und Inhalt identisch, konkretisiert).
- **A5:** Festgelegt: Das Tippen aus dem Halten im UI-Test geschieht auf `atem.session.holdHint` (vorhandene Kennung, `AtemView.swift` Z. 918; die Fläche darum trägt `onTapGesture { endHold() }`), nach der Fehltipp-Sperre von 1 s.

## Dependencies

| Richtung | Issue | Art |
|---|---|---|
| Vorgänger | G9 #169 (Workout-Schritt auf dem Sperrbildschirm) | gemergt |
| Vorgänger | S4 #211, S5 #212 (Stille, Glocken, Satz) | gemergt |
| Vorgänger | S2 #180, G3 #163 (Abschnitte, Halten bis Tippen) | gemergt |
| Epic | #160 (Umbau, ADR 0002), dies ist Schritt 11 von 11 | – |

Technische Abhängigkeiten: `FlowSpec`/`FlowCursor` (Ablauf), `LiveStepFields`, `LiveActivityController`, `AtemView`, Widget `MeditationstimerWidgetLiveActivity`.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** ADR-0002
- **Rationale:** Keine neue ADR. S11 folgt ADR 0002 (fester Rahmen je Bereich, Anzeige leitet sich aus dem Ablauf ab). Es entsteht kein neues Datenmodell, nur ein neuer Wert `hold` für das vorhandene Feld `stepKind`.

## Definition of Done

- [ ] Alle Tests aus dem Test Plan grün mit `Executed N tests` (N ≥ 1); Bestandssuiten unverändert grün
- [ ] `Scripts/test-vertrag.sh` Exit 0; Beispieldateien byte-gleich; nichts unter `server/` geändert
- [ ] App-Code genau die vier Dateien der Scope-Tabelle und höchstens 250 Zeilen (`Tests/release/test-202-umfang.sh`)
- [ ] App im Simulator gestartet, Lieferprobe gespielt, Konsolenzeilen und Sperrbildschirm-Bilder als Beleg registriert (Test Plan 9)
- [ ] `lieferformat.md` im selben Änderungssatz fortgeschrieben, `Meditationstimer iOS/CLAUDE.md` ergänzt
- [ ] Issue #202 mit Beleg aktualisiert, Epic #160 aktualisiert

## Changelog

- 2026-12-06: Initial spec created (Workflow feat-202-sperrbildschirm, Issue #202)
- 2026-12-06: AC-10 bis AC-13 und D1–D14 des Epics #160 übernommen (Issue-Ergänzung „Wirkung end-to-end“); `sectionLabel` mit Parameter `bundle` für DE/EN
