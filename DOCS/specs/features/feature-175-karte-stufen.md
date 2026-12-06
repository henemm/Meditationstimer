---
entity_id: feature-175-karte-stufen
type: feature
created: 2026-12-06
updated: 2026-12-06
status: draft
workflow: feat-175-karte-stufen
issue: 175
epic: 160
step: S7/11
parent: tageskarte
---

# S7 Karte: Stufen nacheinander (#175, Epic #160)

Von Claude lieferbar: ja (nach S7). Der Dienst nimmt Stufenpläne mit Impulsen schon heute an (`challenge_create`, 1 bis 6 Stufen, höchstens 90 Tage, Beispieldatei `Contracts/deliveries/vertrag/s7-dehnen-einfuehren.json` mit `deliverableToday: true`). Nach S7 nimmt auch die App sie an und zeigt auf der Karte unter „Heute“, in welcher Stufe Henning gerade ist. Beleg für „ja“ ist der erste rote Test: eine Lieferung „Dehnen einführen“ (drei Stufen, die es in der App vorher nie gab) läuft ohne Zutun auf der Karte (AC-1).

Quelle der Akzeptanzkriterien: AC-1 bis AC-8 sind wörtlich aus Issue #175 übernommen und nur um die Zahlen der Beispieldateien präzisiert (Dehnen einführen 3/4/7 Tage, also y = 3, z = 4). AC-9 (Frage-Tag in einer Stufe) ergänzt diese Spec, weil die Karte seit #170 Frage-Tage kennt.

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO. Kein Schritt braucht eine Gate-Ausnahme (override).

## Ziel vor Ticket

- **Bereich:** Gewohnheiten (Karte unter „Heute“). **Baustein des Rahmens:** „Verlauf“ (dauerhaft oder bis zu sechs Stufen nacheinander, je Stufe eigene Dauer; Vertrag `DOCS/vertrag/lieferformat.md`, Zeile Verlauf; ADR 0002 K1 bis K7).
- **Was schon geht:** Der Dienst prüft Stufenpläne und schreibt sie in die Lieferung (`server/src/mcp.ts`, `transcripts.ts`, `history.ts`); der Vertrag beschreibt sie (S0 #215); die App kennt die Karte (#155, #170, #173), Fortschritt, Punkte, Beenden (#210) und die Leiste, aber alles nur für eine Stufe: `readChallenge` lehnt jede Lieferung mit mehr als einer Stufe mit `KIND_NOT_SUPPORTED` ab.
- **Echter Unterschied (kein „abgedeckt“):** App-Annahme und Anzeige. Eine Stufenfolge wie „Meditation einüben (7, 7, 14 Tage)“ wird heute abgelehnt; nach S7 läuft sie, und die Karte sagt „Stufe 2 von 3 · Tag 3 von 7“. Das ist ein Baustein-Fall, kein Einzelfall: drei Beispiele mit verschiedener Stufenzahl und -dauer decken das Raster (K4).
- **Nicht enthalten:** Ziel-Stufen (`type: goal`, S8 #213), Stufenanzeige in der Leiste über dem Kalender, neue Anlege- oder Bearbeiten-Oberflächen (K7).

## Purpose

Claude liefert eine Challenge mit bis zu sechs Impuls-Stufen nacheinander, jede mit eigener Dauer und einem Impuls je Tag. Die App nimmt sie an (heute `KIND_NOT_SUPPORTED`) und zeigt auf der Tageskarte „Stufe x von y · Tag x von y“; Fortschritt, Punkte, Antworten und Beenden laufen über die Gesamtdauer wie bei einer Stufe. Eine Challenge mit einer Stufe sieht exakt aus wie heute.

## Source

- Issue #175 (AC-1 bis AC-8), Epic #160, ADR 0002: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`
- Analyse: `DOCS/context/feat-175-karte-stufen.md` (Variante A gewählt, Entscheidungen des Tech Leads)
- Vertrag: `DOCS/vertrag/lieferformat.md` (Zeilen Verlauf und Namen und Begründung), Beispiel `Contracts/deliveries/vertrag/s7-dehnen-einfuehren.json`
- Code (gelesen): `Meditationstimer iOS/Models/ClaudeDelivery.swift` (`readChallenge`, `ClaudeChallenge`), `Meditationstimer iOS/Models/ClaudeApply.swift` (`ClaudeStoredChallenge`, `applyChallenge`), `Services/ChallengeProgress.swift`, `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift`
- Tests (Ausgangslage): `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift` (`testReadChallengeStagePlansAndGoalsNotSupported`), `server/test/karte-s6.test.ts` (Muster)

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue; stützt sich auf ADR 0002 (Baustein Verlauf, nur Ergänzen) und deren Nachtrag 2026-12.
- **Rationale:** Das Stufenfeld ist ein optionales Feld im gespeicherten Challenge-Rahmen (`ClaudeStoredChallenge`). Ergänzung ohne Datenbankänderung, kein `TrackerSchemaVn`, keine ADR gekippt.

**Gewählt: Variante A, flaches Modell plus Stufengrenzen.** `days` ist die Summe aller Stufen, `impulses` sind aneinandergehängt, dazu `stageDays: [Int]?` (nil bei einer Stufe, Altdaten ohne Feld bleiben lesbar). Fortschritt, Punkte, Beenden, Eintrag schreiben und Leiste arbeiten unverändert mit `totalDays`. Eine reine Funktion `position(stageDays:total:day:)` leitet Stufe und Tag in der Stufe ab.

| Variante | App-LoC | Urteil |
|---|---|---|
| **A: flach + `stageDays` + reine Funktion** | ca. 90 bis 120 | **gewählt:** Bestand (eine Stufe) bleibt byte-gleich, Fortschritt, Beenden, Leiste unberührt |
| B: Vorarbeit `feat/63-4-heute-karte` (#65, Stufen) übernehmen | über 250 | verworfen: alter Stand, bringt `DailyTask` und fremden Umfang mit, Rebase-Aufwand größer als Neubau |
| C: echtes Stufenmodell im Fortschritt (`ChallengeProgress` je Stufe) | ca. 200 bis 260 | verworfen: hohes Risiko für Bestand (AC-6) und Beenden (AC-7), kein sichtbarer Nutzen gegenüber A |

Alternative zum Ganzen: Eine Stufenfolge als mehrere hintereinander gelieferte Einzel-Challenges. Verworfen: Henning müsste Folge-Challenges von Hand beginnen lassen, Claude müsste Startdaten rechnen, und „Stufe 2 von 3“ gäbe es nicht. Gekippt würde dadurch keine ADR.

## Entscheidungen (verbindlich)

1. **Annahme:** `readChallenge` durchläuft alle Stufen. Enthält irgendeine Stufe `content.type == "goal"`, ist die ganze Challenge `.unsupported` (vor allen Einzelprüfungen, auch wenn das Ziel erst in Stufe 2 steht). Andere Typen als `impulses` und `goal` bleiben `APP_CANNOT_READ`. Je Stufe muss `impulses.count == days` gelten (sonst `APP_CANNOT_READ`). Mehr als 6 Stufen und mehr als 90 Tage prüft weiter der Dienst; die App prüft sie nicht neu (wie bisher keine Bereichsprüfung von `days`).
2. **Abbildung:** `ClaudeChallenge.days` = Summe der Stufentage, `impulses` = Impulse aller Stufen in Reihenfolge, neu `stageDays: [Int]?` = Dauer je Stufe, `nil` bei genau einer Stufe.
3. **Ablage:** `ClaudeStoredChallenge.stageDays: [Int]? = nil` als letzte Property mit Vorgabe; `applyChallenge` reicht es durch. Gespeicherte Altdaten ohne Feld dekodieren zu `nil` (synthetisiertes Codable); `ClaudeStore` bleibt unverändert.
4. **Position:** reine Funktion `ChallengeStages.position(stageDays:total:day:)` (neue Datei `Services/ChallengeStages.swift`, nur Foundation) liefert `stage` (ab 1), `count`, `dayInStage` (ab 1), `stageLength`. `nil`, wenn `stageDays` nil oder nur ein Eintrag ist, wenn die Summe nicht zu `total` (= `totalDays` der Challenge) passt oder `day < 1`. `day` über der Summe wird auf die Summe begrenzt (`min(day, Summe)`).
5. **Karte:** `ChallengeTodayItem` bekommt `stagePosition` (optional, Vorgabe nil). Kopfzeile bei Position != nil: „Stufe s von n · Tag d von D“, an Frage-Tagen „Frage · Stufe s von n · Tag d von D“; D ist die Länge der laufenden Stufe, d der Tag darin. Ohne Position (eine Stufe, Altdaten) bleiben die Kopfzeilen „Tag x von y“ und „Frage · Tag x von y“ exakt wie heute.
6. **Punkte:** Die Punktereihe unter der Kopfzeile zeigt nur die Tage der laufenden Stufe (passt zu „Tag d von D“); bei einer Stufe unverändert alle Tage.
7. **Vorbereitet:** Die Anzeige „N Tage“ vor dem Start zeigt die Gesamtdauer (Summe).
8. **Abschluss:** Die Challenge schließt nach der Gesamtdauer (Summe); der ruhige Abschlusstext „Die N Tage sind vorbei …“ nennt die Gesamtdauer. Keine eigene Meldung beim Stufenwechsel (kein neuer Text, kein Leistungsdruck).
9. **Unverändert:** `ChallengeProgress.compute`, `ChallengeCompleteSheet`, `ChallengeEntryWriter`, `TrackerDayEntries.question`, Leiste, `ClaudeStore`. `decisions.extendedBy` wird in der App nie gesetzt; die Position nutzt `min(day, Summe)`.
10. **Ziel-Stufen:** `challenge-goal-noalc.json`, `challenge-six-stages.json`, `challenge-stages-plan.json` (alle mit Ziel-Stufen) bleiben in der App `KIND_NOT_SUPPORTED`, auch gemischt mit gültigen Elementen; Annahme folgt in S8 (#213).

## Neue sichtbare Texte (wörtlich, DE / EN)

Der Wortlaut „Stufe x von y · Tag x von y“ steht im Issue aus der Konzeptrunde #209 fest. Er wird mit Platzhaltern im Katalog gespeichert (SwiftUI-Interpolation von `Int` ergibt `%lld`).

| Schlüssel | Deutsch | Englisch | Wann |
|---|---|---|---|
| `Stufe %lld von %lld · Tag %lld von %lld` | „Stufe 2 von 3 · Tag 3 von 7“ | „Stage 2 of 3 · Day 3 of 7“ | Kopfzeile der Karte einer laufenden Challenge mit mindestens zwei Stufen, Tag mit Impuls |
| `Frage · Stufe %lld von %lld · Tag %lld von %lld` | „Frage · Stufe 2 von 3 · Tag 3 von 7“ | „Question · Stage 2 of 3 · Day 3 of 7“ | wie oben, wenn der Tag eine Frage ist (`kind: question`) |

Sonst kein neuer sichtbarer Text. Bei genau einer Stufe bleiben „Tag %lld von %lld“ und „Frage · Tag %lld von %lld“ unverändert. Beide Einträge in `Localizable.xcstrings` mit `"extractionState": "manual"` und `"state": "translated"` (Memory Bug 38).

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S6 #173 Karte (Antwortarten, `ChallengeTodayItem`, `cardItems`) | Voraussetzung | ausgeliefert (2026-12-06) |
| S3 #210 Menü „Challenge beenden“ | Voraussetzung für AC-7 | ausgeliefert |
| #155/#170 Heute-Karte, Frage-Tage | Wiederverwendung | auf main |
| Dienst `challenge_create` mit Stufen | Voraussetzung | vorhanden |
| `Contracts/validator` (gemeinsamer Prüfer) | von App-Tests und Dienst genutzt | vorhanden |
| S4 #211 schreibt parallel am Vertrag (MacBook Pro) | Konflikt-Risiko | vor Auslieferung Hauptstand einarbeiten |
| S8 #213 Ziel-Stufen | nachgelagert | offen |
| S9 Rhythmus | nachgelagert | offen |

## Beispielinhalte (K4: drei benannte, verschiedene Stufenfolgen)

Alle drei als Umschlag `{description, delivery}` wie die bestehenden Dateien in `Contracts/deliveries/valid/` (Format `hhhaven.delivery/1`, wie `challenge-week.json`; `source: claude`, je Datei eine eigene `deliveryId` und `itemId` im Muster `claude.<name>-s7xxxx`, `revision: 1`, `createdAt` 2026-12-06T18:00:00Z, `startDate` fester Tag, den Tests vor dem Einspeisen anpassen). Je Tag genau ein Impuls mit `moment: day`, einladend, ohne Leistungsdruck, keine Schuldzuweisung, höchstens 140 Zeichen.

1. **Dehnen einführen** (`challenge-dehnen-einfuehren.json`): Symbol 🤸, 3 Stufen mit 3, 4 und 7 Tagen, 14 Impulse. Titel, Beschreibung („Drei Stufen, vom Einstieg zur Routine.“), `why` und alle 14 Impulstexte stehen wörtlich in `Contracts/deliveries/vertrag/s7-dehnen-einfuehren.json` und werden unverändert übernommen (Stufe 1: Waden, Oberschenkel, Hüfte je eine Minute; Stufe 2: je zwei Minuten, vier Tage; Stufe 3: drei Minuten zu wechselnden Zeiten, sieben Tage).
2. **Meditation einüben** (`challenge-meditation-einueben.json`): Symbol 🧘, 3 Stufen mit 7, 7 und 14 Tagen (28 Impulse, nur Impulse, kein Ziel). Beschreibung „Von einer ruhigen Minute zur eigenen Gewohnheit.“ Stufe 1 (Ankommen, 7 Tage), Beispiele: „Setz dich heute eine Minute hin und spür, wie du sitzt.“ bis „Atme heute eine Minute ruhig, ohne etwas zu verändern.“; Stufe 2 (Atem begleiten, 7 Tage): „Zähle heute fünf Atemzüge und beginne danach neu, wenn du magst.“ und Varianten mit Zählen, Spüren und Bemerken des Abschweifens ohne Urteil; Stufe 3 (Gewohnheit finden, 14 Tage): je Tag eine Einladung, die Meditation an einen anderen Zeitpunkt oder Ort zu legen („Probiere heute eine Meditation direkt nach dem Aufstehen.“, „Setz dich heute dorthin, wo du dich wohlfühlst.“), die letzten Tage mit Rückblick („Was hat sich beim Sitzen für dich verändert?“). Die 28 Texte schreibt der QA-Writer in der RED-Phase in diesem Ton aus; ab dann ist die Datei die einzige Quelle (Tests lesen Stufenzahl, Tage und Impulsanzahl, nicht den Wortlaut).
3. **Abendroutine aufbauen** (`challenge-abendroutine.json`): Symbol 🌙, 3 Stufen mit 5, 7 und 9 Tagen (21 Impulse, `moment: evening`). Beschreibung „Der Abend wird Schritt für Schritt ruhiger.“ Stufe 1 (Bildschirm weg, 5 Tage): „Lege heute eine halbe Stunde vor dem Schlafen das Handy aus der Hand.“ und Varianten; Stufe 2 (Ruhe schaffen, 7 Tage): „Dimme heute Abend das Licht, sobald es dunkel wird.“, „Trink heute Abend einen Tee in Ruhe.“; Stufe 3 (Ritual, 9 Tage): „Schreibe heute drei Sätze zum Tag auf.“, „Atme vor dem Einschlafen fünf Mal ruhig aus.“ Gleiches Prinzip: Die 21 Texte entstehen in der RED-Phase in diesem Ton, danach ist die Datei die Quelle.

Beispiele für Ablehnung bleiben die bestehenden Dateien (Ziel-Stufen, sieben Stufen, Stufe über 90 Tage) in `Contracts/deliveries/valid/` und `invalid/` und werden nicht verändert.

## Scope

### Affected Files

App-Code, geschätzt **ca. 100 Zeilen** (Spanne 90 bis 120; Grenze 250; Tests, `Contracts/`, `server/` und `DOCS/` zählen nicht). Fünf Dateien (Grenze 4 bis 5).

| Datei | Änderung | App-LoC ca. |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY: `readChallenge` durchläuft Stufen, `goal` in irgendeiner Stufe `.unsupported`, je Stufe Impulszahl prüfen, Summe und Anhängen, `ClaudeChallenge.stageDays` | 28 |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY: `ClaudeStoredChallenge.stageDays`, `applyChallenge` reicht durch | 4 |
| `Services/ChallengeStages.swift` | CREATE: reine Funktion `position(stageDays:total:day:)` | 24 |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: `stagePosition` im Item, Kopfzeile mit Stufe, Punkte der laufenden Stufe | 40 |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY: 2 neue Schlüssel DE/EN (Daten) | Daten |
| `Contracts/deliveries/valid/challenge-dehnen-einfuehren.json`, `challenge-meditation-einueben.json`, `challenge-abendroutine.json` | CREATE | zählt nicht |
| `DOCS/vertrag/lieferformat.md` | MODIFY: Zeile Verlauf (App nimmt Impuls-Stufen an, Ziel-Stufen ab S8) und der Satz in „Namen und Begründung“ zu S7 und S8 | zählt nicht |
| `server/test/karte-s7.test.ts` | CREATE | zählt nicht |
| `LeanHealthTimerTests/*`, `LeanHealthTimerUITests/*` | MODIFY/CREATE | zählt nicht |
| `Meditationstimer iOS/CLAUDE.md` | MODIFY: Abschnitt Tageskarte um Stufen ergänzen | zählt nicht |

Neue Dateien in `Services/` müssen im Xcode-Ziel „Lean Health Timer“ liegen (synchronisierter Ordner wie `TrackerDayEntries`); beim Anlegen prüfen.

### Estimated Changes

- Dateien: 5 App (4 Swift + Katalog), 3 Beispieldateien, Vertrag, Server-Test, Tests
- LoC App-Code: +100/-5 (nur `readChallenge`-Umbau und Kopfzeile ersetzen Zeilen)

Unverändert (Diff muss leer sein): `Services/ChallengeProgress.swift`, `Services/TrackerSchema.swift`, `Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift`, `Services/TrackerDayEntries.swift`, `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift`.

## Implementation Details

**Reihenfolge (Lieferprobe zuerst):** (1) Vertrag und drei Beispieldateien, (2) erster roter Test AC-1: Dehnen einführen per `uitest-claude-apply` ergibt die Karte „Stufe 1 von 3 · Tag 1 von 3“; (3) App nimmt an und zeigt; (4) Dienst-Test (der Dienst kann es schon; der Test belegt es mit denselben Dateien); (5) Vertrag und Doku fortschreiben. Alles im selben Änderungssatz, kein „Lieferung folgt später“.

**readChallenge:** Zuerst `stages` lesen, dann über alle Stufen prüfen, ob eine `goal` ist (dann `.unsupported(kind: "challenge")` ohne weitere Prüfung, wie bisher vor Einzelprüfungen). Danach je Stufe Typ `impulses`, `days`, Impulse lesen (bestehende Einzelprüfung des Impulses als eigene Funktion herausziehen, Funktion unter 50 Zeilen), `impulses.count == days` je Stufe. Summe und flache Impulsliste bilden; `stageDays` nur setzen, wenn es mehr als eine Stufe gibt. Eine Stufe liefert dasselbe Ergebnis wie vorher (Gleichheit von `ClaudeChallenge` bis auf `stageDays == nil`).

**Position:** `position(stageDays:total:day:)` durchläuft die Stufen kumulativ; `day` = Tag laut `ChallengeProgress.day`. Beispiel: `[3,4,7]`, Tag 5 ergibt Stufe 2, Tag 2 von 4; Tag 15 (über der Summe 14) wird auf 14 begrenzt, also Stufe 3, Tag 7 von 7.

**Karte:** `ChallengeTodayState.items` setzt `stagePosition` nur in Phase `running` und bei `frame.stageDays` mit mindestens zwei Einträgen. Die Kopfzeile wählt zwischen vier Texten (Tag/Frage, mit/ohne Stufe). Punkte: die Teilmenge der Gesamtpunkte, die zur Stufe gehört (Bereich aus den kumulierten Stufentagen), bei nil Position alle. Funktionen höchstens 50 Zeilen.

**Dienst:** keine Codeänderung nötig (Prüfung, Verlauf, Abschriften kennen Stufen). Der neue Test belegt das mit den drei Beispieldateien und ist Teil von AC-5. Zeigt der Test eine Lücke, STOP und Rückfrage; kein Dienst-Umbau ohne neue Spec.

**Vertrag:** Zeile „Verlauf“ in `lieferformat.md` ergänzt: „Impuls-Stufen nimmt die App seit S7 an, Ziel-Stufen (`goal`) ab S8.“ Der Satz in „Namen und Begründung“ („dass daraus bei S7 und S8 kein eigener App-Schritt nötig sein könnte, …“) wird ersetzt: S7 war ein App-Schritt (Annahme und Anzeige), S8 bleibt offen. `Scripts/test-vertrag.sh` bleibt grün. S4 #211 ändert denselben Vertrag parallel: vor Auslieferung den Hauptstand einarbeiten.

## Test Plan

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests`, „Server“ = `server/test/`. UI-Tests prüfen nicht fest auf deutschen Text (CI läuft englisch): Sie suchen über Kennungen (`challengeDayLabel`, `challengeCard_<itemId>`) und prüfen Zahlen und Bestandteile (enthält „2“ und „3“ in der erwarteten Reihenfolge) oder den Wert über `accessibilityValue`, nie ein ganzes deutsches Wort. UI-Aufrufe immer als `./Scripts/run-uitests.sh Klasse/Methode` (Einzeltest) oder `Klasse/` (Klasse); Nachweis nur mit `Executed N tests`, N ≥ 1. Startargumente: `enable-testing`, `uitest-claude-apply` mit `UITEST_CLAUDE_DELIVERY` = Beispieldatei (Feld `delivery`), Health-Fenster über `HealthSheetHelper`, Tabs positionsbasiert.

### Automated Tests (TDD RED)

- [ ] **AC-1 (Lieferprobe, ERSTER roter Test):** UI `ChallengeStufenUITests/testDehnenEinfuehrenZeigtStufeEinsVonDrei`: `valid/challenge-dehnen-einfuehren.json` mit Startdatum heute; `challengeCard_<itemId>` unter „Heute“, `challengeDayLabel` enthält die Zahlen 1, 3, 1, 3 in dieser Reihenfolge, der Impuls des ersten Tages steht sichtbar. Unit (`ClaudeChallengeAnnahmeTests`): `testReadChallengeImpulseStagesAreAccepted` (drei Stufen → `days == 14`, `impulses.count == 14`, `stageDays == [3,4,7]`).
- [ ] **AC-2 (nacheinander):** Unit (`ChallengeStagesTests`): `testDehnenLastDayOfStageOne` (Tag 3 → Stufe 1 von 3, Tag 3 von 3), `testDehnenFirstDayOfStageTwo` (Tag 4 → Stufe 2 von 3, Tag 1 von 4), `testPositionLastDayOfStageThree` (Tag 14 → Stufe 3, Tag 7 von 7), `testPositionNilWithoutStageDays`, `testPositionNilForSingleStage`, `testPositionNilWhenSumDoesNotMatchTotal`, `testPositionDayZeroIsNil`. Unit (`ChallengeTodayStateTests`): `testCardEndedAfterLastDayOfStageThree` (Start vor 14 Tagen → kein laufendes Item mehr, Abschluss wie bei einer Stufe), `testItemsDotsOnlyOfRunningStage`, `testUpcomingShowsTotalDaysOfAllStages`. UI `ChallengeStufenUITests/testStufeZweiAmVierenTag`: Start 3 Tage zurück → `challengeDayLabel` mit 2, 3, 1, 4.
- [ ] **AC-3 (Raster):** Unit (`ClaudeChallengeAnnahmeTests`): `testRasterMeditationUndAbendroutineAngenommen` (beide Dateien gelesen, `stageDays == [7,7,14]` bzw. `[5,7,9]`). Unit (`ChallengeStagesTests`): `testMeditationEinuebenTagAchtUndFuenfzehn` (Tag 8 → Stufe 2 von 3, Tag 1 von 7; Tag 15 → Stufe 3 von 3, Tag 1 von 14). UI `ChallengeStufenUITests/testMeditationEinuebenAmAchtenTag`: Start 7 Tage zurück → `challengeDayLabel` mit 2, 3, 1, 7.
- [ ] **AC-4 (Annahme statt Ablehnung):** Unit (`ClaudeChallengeAnnahmeTests`): `testReadChallengeImpulseStagesAreAccepted` (siehe AC-1; heute `KIND_NOT_SUPPORTED`), umgebaut aus `testReadChallengeStagePlansAndGoalsNotSupported` zu `testReadChallengeGoalStagesStillNotSupported` (`challenge-goal-noalc.json`, `challenge-six-stages.json`, `challenge-stages-plan.json` weiter `KIND_NOT_SUPPORTED`, auch gemischt mit gültigem Element; `challenge-stages-plan.json` hat Impuls-Stufe 1 und Ziel ab Stufe 2), `testGoalStageAfterImpulseStageIsNotSupported` (Ziel erst in Stufe 2), `testStageWithWrongImpulseCountIsCannotRead`, `testUnknownStageContentTypeIsCannotRead`, `testStoredChallengeWithoutStageDaysStillDecodes` (Altdaten ohne Feld).
- [ ] **AC-5 (Dienst):** Server `server/test/karte-s7.test.ts` (Muster `karte-s6.test.ts`): „Dehnen einführen“, „Meditation einüben“, „Abendroutine aufbauen“ werden von `challenge_create` angenommen (`isError` falsch, Stufenzahl und Tage wie Datei); `invalid/challenge-stages-seven.json` und `invalid/challenge-stages-91.json` → `isError`, Text nennt Feldpfad und Ausweg, nichts gespeichert. Dieselbe Datei „Dehnen einführen“ ist Eingabe von `testReadChallengeImpulseStagesAreAccepted`. `Scripts/test-vertrag.sh` grün (`s7-dehnen-einfuehren.json` bleibt `deliverableToday: true`).
- [ ] **AC-6 (Bestand):** bestehend `ClaudeChallengeAnnahmeTests/testReadChallengeSingleStageSamples` und `ChallengeHeuteKarteUITests/` unverändert grün; neu Unit `testSingleStageItemHasNoStagePosition` (`challenge-week.json`: kein Stufentext, alle Punkte).
- [ ] **AC-7 (keine Bearbeitung, Beenden in Stufe 2):** UI `ChallengeStufenUITests/testChallengeInStufeZweiBeenden`: Dehnen einführen, Start 4 Tage zurück; `challengeMenu_<itemId>` enthält nur „Challenge beenden“ (kein Anlegen/Ändern von Stufen, Muster `testKarteHatNurBeendenImMenue`); beenden und bestätigen → `challengeCard_<itemId>` weg, in der Gewohnheitsleiste kein `calendar.habit.card` mit dem Titel.
- [ ] **AC-8 (Abschluss):** Prüfskript `Tests/release/test-175-umfang.sh`; dazu Komplett-Unit-Suite, `ChallengeStufenUITests/`, `ChallengeHeuteKarteUITests/`, `ChallengeBeendenUITests/` grün, je Protokoll `Executed N tests`, N ≥ 1; Server-Tests grün; App-Code ≤ 250 Zeilen.
- [ ] **AC-9 (Frage-Tag in Stufe, Spec-Ergänzung):** Unit (`ChallengeTodayStateTests`): `testQuestionDayInLaterStageKeepsNoteAndStagePosition`; Unit `KarteStufenWortlautTests/testKatalogEnthaeltStufenTexteDeutschUndEnglisch` (beide Schlüssel DE/EN, `extractionState` manual, `state` translated).
- [ ] RED-Beleg: neue Tests scheitern zuerst (heute `KIND_NOT_SUPPORTED`, `ChallengeStages` und `stagePosition` fehlen, Beispieldateien fehlen).
- [ ] Walk-Test als Nutzer im Simulator vor Übergabe (iPhone 17 Pro, iOS 27.2; kein Gerät von Henning): Dehnen einführen mit Start heute, Stufe 2 und 3 per Startdatum in der Vergangenheit, Meditation einüben und Abendroutine einspeisen, Beenden in Stufe 2, eine Stufe wie vorher. Screenshots Hell und Dunkel.

## Acceptance Criteria

Wörtlich aus Issue #175; Zahlen in eckigen Klammern sind die Präzisierung dieser Spec.

- [ ] **AC-1 (Lieferprobe, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = Beispieldatei „Dehnen einführen“ aus `Contracts/deliveries/valid/` (drei Stufen mit je eigener Dauer und täglichem Impuls, Starttag heute) WHEN der UI-Test „Heute“ öffnet THEN zeigt die Karte ohne Zutun „Stufe 1 von 3 · Tag 1 von y“ mit y = Dauer der ersten Stufe laut Beispieldatei [y = 3] und den Impuls des ersten Tages.
  - Test: `ChallengeStufenUITests::testDehnenEinfuehrenZeigtStufeEinsVonDrei`, `ClaudeChallengeAnnahmeTests::testReadChallengeImpulseStagesAreAccepted`
- [ ] **AC-2 (nacheinander, K5):** GIVEN „Dehnen einführen“ ist geliefert WHEN ein Unit-Test den Stand für den letzten Tag der ersten Stufe und den Tag danach berechnet THEN lautet er „Stufe 1 von 3 · Tag y von y“ bzw. „Stufe 2 von 3 · Tag 1 von z“ (z = Dauer der zweiten Stufe) [y = 3, z = 4]; nach dem letzten Tag der dritten Stufe ist die Karte beendet.
  - Test: `ChallengeStagesTests::testDehnenLastDayOfStageOne`, `ChallengeStagesTests::testDehnenFirstDayOfStageTwo`, `ChallengeTodayStateTests::testCardEndedAfterLastDayOfStageThree`
- [ ] **AC-3 (Raster, K3/K4):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN die Beispieldateien „Meditation einüben“ (Stufen 7, 7 und 14 Tage) und „Abendroutine aufbauen“ eingespeist werden THEN nimmt die App beide an; „Meditation einüben“ zeigt am 8. Tag „Stufe 2 von 3 · Tag 1 von 7“ und am 15. Tag „Stufe 3 von 3 · Tag 1 von 14“.
  - Test: `ClaudeChallengeAnnahmeTests::testRasterMeditationUndAbendroutineAngenommen`, `ChallengeStagesTests::testMeditationEinuebenTagAchtUndFuenfzehn`, `ChallengeStufenUITests::testMeditationEinuebenAmAchtenTag`
- [ ] **AC-4 (Annahme statt Ablehnung):** GIVEN eine Lieferung mit drei Impuls-Stufen, die die App heute mit `KIND_NOT_SUPPORTED` ablehnt (`ClaudeChallengeAnnahmeTests.testReadChallengeStagePlansAndGoalsNotSupported`) WHEN die App sie liest THEN nimmt sie sie an; Stufen mit Ziel (`Contracts/deliveries/valid/challenge-six-stages.json`, `challenge-stages-plan.json`, beide mit `goal`) lehnt sie bis S8 (#213) weiter mit `KIND_NOT_SUPPORTED` ab. [Dazu bleibt `challenge-goal-noalc.json` abgelehnt (Entscheidung 10). Die Impuls-Stufen-Lieferung ist „Dehnen einführen“; der genannte Test enthält heute nur Ziel-Dateien und wird umgebaut.]
  - Test: `ClaudeChallengeAnnahmeTests::testReadChallengeImpulseStagesAreAccepted`, `ClaudeChallengeAnnahmeTests::testReadChallengeGoalStagesStillNotSupported` (umbenannt aus `testReadChallengeStagePlansAndGoalsNotSupported`), `ClaudeChallengeAnnahmeTests::testGoalStageAfterImpulseStageIsNotSupported`
- [ ] **AC-5 (Dienst, K1):** GIVEN die Beispieldatei „Dehnen einführen“ WHEN ein Test in `server/test/` sie an `challenge_create` gibt THEN nimmt das Werkzeug sie an; dieselbe Datei ist Eingabe eines Unit-Tests der App. GIVEN sieben Stufen (`Contracts/deliveries/invalid/challenge-stages-seven.json`) oder zusammen mehr als 90 Tage (`challenge-stages-91.json`) WHEN sie geliefert werden THEN antwortet der Dienst mit `isError`, der Text nennt den Feldpfad und einen Ausweg, und nichts wird gespeichert.
  - Test: `server/test/karte-s7.test.ts` (fünf Fälle), `ClaudeChallengeAnnahmeTests::testReadChallengeImpulseStagesAreAccepted`
- [ ] **AC-6 (Bestand, K6):** GIVEN eine Challenge mit einer Stufe im bisherigen Format (`Contracts/deliveries/valid/challenge-week.json`, `challenge-one-day.json`) WHEN die App sie annimmt THEN zeigt die Karte sie wie vorher; `ClaudeChallengeAnnahmeTests.testReadChallengeSingleStageSamples` und `ChallengeHeuteKarteUITests` bleiben grün.
  - Test: `ClaudeChallengeAnnahmeTests::testReadChallengeSingleStageSamples`, `ChallengeHeuteKarteUITests/` (Klasse), `ChallengeTodayStateTests::testSingleStageItemHasNoStagePosition`
- [ ] **AC-7 (K7, Löschen K2):** GIVEN „Dehnen einführen“ ist geliefert WHEN der Test die App durchgeht THEN gibt es keine Oberfläche zum Anlegen oder Ändern von Stufen; die Karte lässt sich in Stufe 2 über den Weg aus S3 (#210) beenden und ist danach aus „Heute“ und der Leiste verschwunden.
  - Test: `ChallengeStufenUITests::testChallengeInStufeZweiBeenden`
- [ ] **AC-8 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll enthält `Executed N tests` mit N ≥ 1; der Umfang beträgt höchstens 250 Zeilen App-Code (Tests zählen nicht).
  - Test: `Tests/release/test-175-umfang.sh` (neu, Shell-Prüfung wie `test-testflight-config.sh`: zählt per `git diff --numstat origin/main` nur die App-Dateien laut Scope, scheitert über 250 Zeilen) sowie die automatischen Suite-Läufe `xcodebuild test -only-testing:LeanHealthTimerTests` sowie `./Scripts/run-uitests.sh` mit `ChallengeStufenUITests/`, `ChallengeHeuteKarteUITests/` und `ChallengeBeendenUITests/`, deren Protokoll `Executed N tests` mit N ≥ 1 enthalten muss
- [ ] **AC-9 (Frage-Tag in einer Stufe, Spec-Ergänzung):** GIVEN ein Frage-Tag in einer Stufe ab 2 WHEN die Karte erscheint THEN lautet die Kopfzeile „Frage · Stufe s von n · Tag d von D“ und das Notizfeld bleibt wie in #170; die beiden neuen Texte stehen DE/EN im Katalog.
  - Test: `ChallengeTodayStateTests::testQuestionDayInLaterStageKeepsNoteAndStagePosition`, `KarteStufenWortlautTests::testKatalogEnthaeltStufenTexteDeutschUndEnglisch`

## Seiteneffekte

- Keine neuen Berechtigungen (Info.plist unverändert), keine AppStorage-Änderung, keine Datenbankänderung (kein `TrackerSchemaVn`), keine Audio-Dateien.
- `ClaudeStoredChallenge` (Ablage `claudeChallenges`) bekommt ein optionales Feld; gespeicherte Altdaten bleiben lesbar. Eine ältere App-Version würde neue Daten mit Feld ignorieren.
- Die Challenge verhält sich in Punkten, Fortschritt, Eintrag schreiben und Leiste über die Gesamtdauer wie eine einstufige; die Leiste zeigt keine Stufe (nicht in diesem Schritt).
- Dienst: keine Änderung (nur ein Test).

## Risiken

- **Bestand (AC-6):** Kopfzeile ohne „Stufe“ bei einer Stufe; abgesichert durch `testSingleStageItemHasNoStagePosition` und bestehende Heute-Karten-Tests.
- **Altdaten:** fehlendes `stageDays` muss `nil` bleiben (Test `testStoredChallengeWithoutStageDaysStillDecodes`).
- **Mischpläne:** Ziel-Stufe erst in Stufe 2 darf die Challenge nicht halb annehmen (Test `testGoalStageAfterImpulseStageIsNotSupported`).
- **UI-Test Stufe 2:** Startdatum in der Vergangenheit setzt der Test selbst; die App prüft das nicht, nur der Dienst.
- **CI englisch:** Tests nicht fest auf deutschen Text; Zahlen und Kennungen prüfen.
- **Parallel S4 #211 am Vertrag:** Konflikt in `lieferformat.md` möglich; vor Auslieferung den Hauptstand einarbeiten.
- **Budget:** ca. 100 von 250 Zeilen; bei Überschreitung STOP und Rückfrage mit Schätzung.

## Offene Punkte

- Keine Entscheidung an den PO nötig: Wortlaut der Stufenzeile ist aus der Konzeptrunde #209 festgelegt, die übrigen Punkte sind Tech-Lead-Entscheidungen.

## Definition of Done

- [ ] AC-1 bis AC-9 erfüllt, alle neuen Unit-, UI- und Server-Tests grün (`Executed N tests`, N ≥ 1)
- [ ] Bestandstests aus AC-6 grün
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code höchstens 250 Zeilen, keine Funktion über 50 Zeilen, `ChallengeProgress.swift` und `TrackerSchema.swift` ohne Diff
- [ ] DE/EN-Texte in `Localizable.xcstrings` mit `extractionState` manual und `state` translated
- [ ] Vertrag (`lieferformat.md`) und drei Beispieldateien im selben Änderungssatz, `Scripts/test-vertrag.sh` grün
- [ ] Ablauf im Simulator durchgespielt (Walk-Test), Screenshots Hell und Dunkel
- [ ] `Meditationstimer iOS/CLAUDE.md` (Abschnitt Tageskarte: `stageDays`, Position, Ziel-Stufen erst S8) ergänzt

## Changelog

- 2026-12-06: Initial spec created (Issue #175, Epic #160, S7/11, Variante A flach + `stageDays`)
- 2026-12-06: AC-1 bis AC-8 wörtlich aus Issue #175, AC-9 ergänzt; Signatur `position(stageDays:total:day:)`; Format der Beispieldateien festgelegt (Validierung)
