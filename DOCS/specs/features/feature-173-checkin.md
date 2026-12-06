---
entity_id: feature-173-checkin
type: feature
created: 2026-12-05
updated: 2026-12-06
status: draft
workflow: feat-173-checkin
issue: 173
epic: 160
step: S6/11
parent: tageskarte
---

# S6 Karte: Frage und Skala 1–5 mit Notiz (#173, Epic #160)

Von Claude lieferbar: ja (nach S6)

Neuzuschnitt vom 2026-12-06. Diese Spec ersetzt vollständig den früheren Zuschnitt (Vorlage „Check-in“, Bearbeiten-Blatt, `isCheckIn`, `checkInLevels`, Frage = Name). Das alles entfällt (K7). Maßgeblich sind der Issue-Text mit AC-1 bis AC-9, die Analyse (`DOCS/context/feat-173-checkin.md`, Abschnitt „Analysis“ ab „Neuzuschnitt 2026-12-06“) und der freigegebene Wortlaut (Issue-Kommentar 7452632592). PO-Entscheid zum Entfernen der Karte: Issue-Kommentar 7452729248 (Löschen, nicht „Karte beenden“).

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO. Hinweis: AUTARK=off; kein Schritt dieser Spec braucht eine Gate-Ausnahme (override).

## Ziel vor Ticket

- **Bereich:** Gewohnheiten (Karte unter „Heute“). **Baustein des Rahmens:** „Antwort“ (Skala, Notiz) und „Text des Tages“ (immer derselbe `text`, oder je Tag eine Frage).
- **Was die App schon kann:** Karte unter „Heute“ für Challenges; Frage-Tage mit Notiz (`kind: question`, #170) in App und Karte; Stufen-Tracker mit Wert je Tag und Notiz (`TrackerLog.value`, `.note`); Lieferung von Trackern (`tracker_create`, #65).
- **Echter Unterschied:** (1) Eine dauerhafte Gewohnheit von Claude mit fester Frage erscheint als Karte unter „Heute“ und nimmt Skala 1–5 mit Notiz oder nur Notiz an. (2) Der Dienst nimmt `text`, `answer`, `fulfilled` bei `tracker_create` und `kind: question` bei `challenge_create` an (heute abgelehnt). Kein Einzelfall: deckt Schlaf-Check, Dankbarkeit, Abendrückblick und künftige Fragen ab (K4).
- **Von Claude lieferbar:** heute nein, nach S6 ja.

## Purpose

Claude liefert eine tägliche Frage („Wie erholt bist du aufgewacht?“) mit Antwort Skala 1–5 und freiwilliger Notiz, oder eine Frage mit Notiz. Die Frage steht danach ohne Zutun als Karte unter „Heute“; Henning antwortet dort, die Antwort steht im Kalender-Tagesblatt am jeweiligen Tag. Es gibt keine Anlege- oder Bearbeiten-Oberfläche (K7): Henning nutzt und löscht die Karte, mehr nicht.

Es ist keine neue Kartenart. Die Tageskarte (`ChallengeTodayCard`) kennt dann drei Antwortarten: keine (Impuls), Notiz (Frage), Skala mit Notiz. Weitere Antwortarten kommen als neuer Fall dazu, nie als neue Kartenart.

## Source

- Issue #173 (Text mit AC-1 bis AC-9, K-Regeln), Epic #160, ADR 0002: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`
- Analyse: `DOCS/context/feat-173-checkin.md`, letzter Abschnitt „Analysis“
- Vertrag: `DOCS/vertrag/lieferformat.md` (Zeilen Antwort, Erfüllt-Regel, Text des Tages), Beispiel `Contracts/deliveries/vertrag/s6-schlaf-check.json`, Schema `Contracts/schema/delivery-v1.schema.json`
- Wortlaut: PO-Freigabe 2026-12-06, Issue-Kommentar 7452632592 (steht unten wörtlich); Löschen statt „Karte beenden“: Issue-Kommentar 7452729248
- Entwurf: `DOCS/artifacts/feat-173-checkin/index.html` (Variante B gewählt, A verworfen)
- Vorarbeit (nur Muster, nicht Vorlage): `DOCS/artifacts/feat-173-checkin/impl-wip.patch`; #170 `DOCS/specs/features/feature-170-tageskarte-frage.md` (Notizfeld `challengeInlineNote`, `submitInlineNote`, `ChallengeProgress.normalizedNote`)

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue; stützt sich auf ADR 0002 und deren Nachtrag 2026-12 (nur Ergänzen, nie Brechen; Vorhandene Werkzeuge erweitern; kein Tracker-Schema ohne neue `TrackerSchemaVn`).
- **Rationale:** Die Kartenangaben sind ein optionales JSON-Feld in der bestehenden Herkunft (`ClaudeOrigin.card`). Das ist eine Ergänzung ohne Datenbankänderung und kippt keine ADR.

**Speicherort der Kartenangaben (Ansatz B gewählt):**

| Variante | App-LoC Speicher | Migrationsrisiko | Urteil |
|---|---|---|---|
| A: `TrackerSchemaV3` mit neuen Feldern | ca. 100 | hoch | verworfen: 40 % des Budgets ohne Nutzen |
| **B: `ClaudeOrigin.card` (JSON)** | ca. 8 | keins | **gewählt** |
| C: eigene Ablage je itemId (UserDefaults) | ca. 25 | keins | verworfen: Waisen beim Löschen, außerhalb der Datenbank |
| D: Frage = Name | 0 | keins | verworfen: Name ist nicht die Frage, AC-1 schlüge fehl |

Alternative zum Ganzen: Karte nur über `challenge_create` mit 90 Tagen gleicher Frage statt dauerhaftem Tracker. Verworfen: „dauerhaft“ endet dann nach 90 Tagen, und die Frage stünde je Tag doppelt. Gekippt würde dadurch keine ADR.

## Entscheidungen (verbindlich)

1. **`ClaudeOrigin.card`** (optional, `Codable`, alte gespeicherte Herkunft ohne Feld bleibt lesbar): `text` (Frage), `answer` {`type` `scale` oder `note`, `note` (Wahrheitswert, nur bei `scale`, Vorgabe true), `min`, `max` (nur bei `scale`, wenn angegeben genau 1 und 5)}, `fulfilled` {`rule` `entered`, `atLeast` oder `atMost`; `value` nur bei `atLeast`/`atMost`, 1 bis 5, nur bei `scale`}. Karte erkannt an `tracker.claudeOrigin?.card != nil`. Zurückziehen (`.release`) setzt `claudeOriginData = nil`, die Karte ist dann weg.
2. **Kein `TrackerSchemaV3`, keine Datenbankänderung, keine neue Berechtigung, kein neuer AppStorage-Schlüssel.**
3. **Die App erzeugt die Stufen** beim Anlegen: `answer.type == scale` ergibt einen `.levels`-Tracker mit genau fünf Stufen (ids 1…5, Schlüssel `scale1`…`scale5`, Symbol und Bezeichnung „1“…„5“, alle `.success`). `answer.type == note` ergibt einen `.yesNo`-Tracker; der Abschluss ist ein Eintrag mit Notiz. Mit `answer` sind `mode`, `levels`, `dailyGoal`, `joker` in der Lieferung verboten (die Antwort bestimmt den Modus); `mode` ist dann nicht Pflicht. Ohne `answer` bleibt alles wie bisher (K6).
4. **Frage = `card.text`** (1 bis 300 Zeichen, bei `answer` Pflicht, sonst verboten), nie der Name. Anzeige mit `Text(verbatim:)`, nicht übersetzt.
5. **Ein Eintrag je Kalendertag:** eine neue Antwort am selben Tag ersetzt die alte, frühere Tage bleiben. Zuordnung nach dem Kalendertag des Zeitstempels (`Date()` beim Abschließen), `dayAssignmentRaw == nil`, kein `cutoffHour` (Memory „cutoffHour DOUBLE SHIFT“). Schreiben über `TrackerManager.shared.logEntry`; Notiz über `ChallengeProgress.normalizedNote` (eine Zeile, höchstens 300, leer ist nil).
6. **Eine Tageskarte, zwei Quellen:** `ChallengeTodayItem` bekommt `answer` (`none`, `note`, `scale`), `trackerID: UUID?` (nil bei Challenge) und `scaleValue: Int?`. Challenge-Items: `note` bei Frage-Tag, sonst `none` (Verhalten unverändert). Karten-Items (neu): `itemId = "card-<claude itemId>"`, `phase = .running`, `day = 0`, `totalDays = 0`, `title = card.text`, `symbol = tracker.icon`, `isDone` und `scaleValue` aus dem spätesten Log des heutigen Kalendertags, `todayNote` dessen normalisierte Notiz.
7. **Reihenfolge der Karten:** erst Challenge-Karten in gespeicherter Reihenfolge, danach Karten-Tracker nach `displayOrder` (dann `createdAt`). „Heute“ erscheint, sobald es mindestens eine Karte gibt.
8. **Liste ohne Doppelung:** `TrackerTab` filtert Karten-Tracker aus der Tracker-Liste (Liste, Höhe, Sortier-Knopf, Verschieben). `ChallengeTrackerFilter.visible` bleibt unverändert, damit Kalender und Tagesblatt die Karten-Tracker weiter zeigen.
9. **Tagesblatt:** Bei Skala-Karten zeigt `TrackerDayEntries` „%lld von 5“ statt „Symbol Bezeichnung“, die Notiz darunter (freie Notiz, nicht der automatische Stufentext). Zeilenname bleibt der Trackername. `DayDetailSheet` bleibt unverändert. Andere Stufen-Tracker (Stimmung, NoAlc) unverändert.
10. **Löschen (PO-Entscheid 2026-12-06, Issue-Kommentar 7452729248; „Karte beenden“ / „End card“ ist verworfen):** Das „…“-Menü der Karte (`challengeMenu_<itemId>`) zeigt bei Karten-Gewohnheiten (Tracker mit `claudeOrigin.card`) den Eintrag „Löschen“ / „Delete“ (bestehender Schlüssel `Delete`). Danach folgt der `confirmationDialog` mit bestehendem Titel `Delete Tracker?` und den bestehenden Knöpfen `Delete` (destructive) / `Cancel`, genau wie im Bearbeiten-Blatt (`TrackerEditorSheet.swift` Z. 86–91, 204–210). Aktion: `TrackerManager.shared.deleteTracker(tracker, from: modelContext)`. Die Gewohnheit ist samt Einträgen gelöscht; die Karte verschwindet aus „Heute“, die Antworten aus dem Kalender. Liefert Claude dieselbe `itemId` erneut, legt der Upsert sie neu an. Kein neuer sichtbarer Text. Bei Challenge-Karten bleibt das Menü aus #210 unverändert („Challenge beenden“). Es gibt keine Vorlage „Check-in“ und kein Bearbeiten-Blatt (K7).
11. **Erfüllt-Regel in S6:** wird gelesen, geprüft und mitgespeichert, hat in der App aber noch keine sichtbare Wirkung (Verbraucher sind S7 und S9). Annahme, mit der Spec-Freigabe zu bestätigen.
12. **Antwortart nachträglich ändern:** Dieselbe `itemId` mit anderer Antwortart als der Modus des vorhandenen Trackers wird vom Gateway abgelehnt (`perform` gibt `false`, nichts halb angenommen); Text und Symbol dürfen sich ändern.

## Neue sichtbare Texte (wörtlich, PO-Freigabe 2026-12-06, DE / EN)

- Überschrift der Karte: die gelieferte Frage (`text`), z. B. „Wie erholt bist du aufgewacht?“; nicht übersetzt
- Zusatz unter der Überschrift: „täglich“ / „daily“ (Kennung `challengeDayLabel`)
- Knöpfe: „1“ „2“ „3“ „4“ „5“ (nur bei Antwort Skala)
- Eingabefeld: „Notiz …“ (Platzhalter, bestehender Text)
- Knopf: „Abschließen“ (bestehender Text)
- Nach dem Abschließen auf der Karte: „✓ %lld von 5“ / „✓ %lld of 5“ (z. B. „✓ 4 von 5“)
- Tagesblatt im Kalender: „%lld von 5“ / „%lld of 5“, darunter die Notiz

Wann: Die Karte erscheint unter „Heute“, sobald eine Lieferung mit Frage (`text`) und Antwort (`answer`) angekommen ist; sie verschwindet, wenn Claude sie zurückzieht oder Henning sie löscht.

Menü der Karte (PO-Entscheid 2026-12-06, Kommentar 7452729248): der Eintrag „Löschen“ / „Delete“ ist ein bestehender Text (Schlüssel `Delete`), ebenso Rückfragetitel `Delete Tracker?` und die Knöpfe `Delete` / `Cancel`. Es kommt kein neuer sichtbarer Text dazu und kein offener Wortlaut-Punkt. Alle Einträge in `Localizable.xcstrings` mit `"extractionState": "manual"` und `"state": "translated"` (Memory Bug 38).

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S1 #193 (Lieferformat Fassung 2, Programm-Teile) | Voraussetzung | zu |
| S3 #210 Menü der Karte (`challengeMenu_<itemId>`) | Voraussetzung für AC-8 | ausgeliefert |
| #170 Tageskarte Frage (Notizfeld, `submitInlineNote`, Kennungen) | Wiederverwendung | auf main |
| #65 Gewohnheiten von Claude (`ClaudeTrackerGateway`, `uitest-claude-apply`) | Wiederverwendung | auf main |
| `TrackerManager.logEntry`, `TrackerManager.deleteTracker`, `ChallengeProgress.normalizedNote` | bestehend, unverändert | ja |
| gemeinsamer Validator `Contracts/validator` | von App-Tests (Beispieldateien) und Dienst genutzt | ja |
| S7, S9 (Verlauf, Rhythmus; Verbraucher der Erfüllt-Regel) | nachgelagert | offen |

## Beispielinhalte (K4: drei benannte, Raster statt Einzelfall)

Eingaben im Format der Werkzeuge liegen unter `Contracts/deliveries/vertrag/`, die Umschläge für die App unter `Contracts/deliveries/valid/`.

1. **Schlaf-Check** (`tracker_create`, dauerhaft): Name „Schlaf-Check“, Symbol 😴, `text` „Wie erholt bist du aufgewacht?“, `answer` {`type: scale`, `note: true`}, `fulfilled` {`rule: entered`}. Vorhanden als `vertrag/s6-schlaf-check.json` (`deliverableToday` wird `true`, ohne `mode`); Umschlag `valid/tracker-schlaf-check.json`.
2. **Abendrückblick** (`challenge_create`, 14 Tage, eine Stufe, je Tag eine eigene Frage): Titel „Abendrückblick“, Symbol 🌙, jeder Tag ein Impuls mit `kind: question` und `moment: evening`; die Frage steht in `text`, das Feld `question` ist bei `kind: question` verboten. Dateien `vertrag/s6-abendrueckblick.json`, `valid/challenge-abendrueckblick.json` (Start `startDate` setzt der Test auf heute). Die 14 Fragen, wörtlich:
   1. Was hat dich heute zum Lächeln gebracht?
   2. Welcher Moment des Tages war ruhig oder schön?
   3. Wofür bist du heute dankbar, und sei es etwas Kleines?
   4. Wem bist du heute begegnet, und wie hat sich das angefühlt?
   5. Was hat dir heute Kraft gegeben?
   6. Was hat dich heute beschäftigt, und was darf jetzt losgelassen werden?
   7. Was hast du heute gesehen, gehört oder gespürt, das dir aufgefallen ist?
   8. Wo hast du dir heute etwas Gutes getan?
   9. Was hat dich heute überrascht?
   10. Was ist heute gut gelaufen, und was hat dazu beigetragen?
   11. Was möchtest du von diesem Tag mit in die Nacht nehmen?
   12. Welches Gefühl war heute am stärksten da, und wo hast du es gespürt?
   13. Was würdest du dir morgen gern gönnen?
   14. Was aus diesen vierzehn Abenden möchtest du behalten?
3. **Dankbarkeit mit Notiz** (`tracker_create`, dauerhaft): Name „Dankbarkeit“, Symbol 🙏, `text` „Wofür bist du heute dankbar?“, `answer` {`type: note`}, `fulfilled` {`rule: entered`}. Dateien `vertrag/s6-dankbarkeit.json`, `valid/tracker-dankbarkeit.json`.

Fehlerbeispiele (`Contracts/deliveries/invalid/`): `tracker-scale-max-7.json` (Skala bis 7), `tracker-scale-min-0.json`, `tracker-answer-type-unknown.json`, `tracker-text-without-answer.json`, `tracker-answer-with-mode.json`, `tracker-fulfilled-value-without-rule.json`, `challenge-question-with-question-field.json`.

## Scope

### Affected Files

App-Code, geschätzt **ca. 168 Zeilen** (Spanne 158 bis 178; Grenze 250; Tests, `Contracts/`, `server/` und `DOCS/` zählen nicht). Sechs Swift-Dateien: eine über der Richtzahl 5, Grund ist die Tagesblatt-Anzeige „n von 5“ (sonst Rohwert); mit der Spec-Freigabe bestätigt.

| Datei | Änderung | App-LoC ca. |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY: `ClaudeOrigin.card`, Typ `ClaudeCard`, Herkunft beim Annehmen eines Trackers mit `card` füllen | 10 |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY: `ClaudeTracker` liest `text`, `answer`, `fulfilled`; Prüfung von Bereich, Pflicht und Verbot; `mode` nur ohne `answer` Pflicht | 22 |
| `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift` | MODIFY: `card` schreiben, Stufen 1…5 erzeugen, `.yesNo` bei Notiz, Upsert, Ablehnen bei wechselnder Antwortart | 15 |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: Antwortart und Quelle im Item, Karten-Items, Schreiber (Ersetzen am Tag), Skala-Eingabe, Zustand „✓ n von 5“, Menüeintrag „Löschen“ mit `confirmationDialog` (`Delete Tracker?`) und `deleteTracker` für Karten-Tracker | 103 |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY: Karten einspeisen, Karten-Tracker aus der Liste filtern | 12 |
| `Services/TrackerDayEntries.swift` | MODIFY: „n von 5“ für Skala-Karten, freie Notiz | 6 |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY: Texte (Daten) | Daten |
| `Contracts/schema/delivery-v1.schema.json`, `Contracts/validator/src/`, `Contracts/deliveries/{vertrag,valid,invalid}/` | MODIFY/CREATE | zählt nicht |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json` | MODIFY (Zeilen Antwort, Erfüllt-Regel, Text des Tages; Spalte „heute lieferbar“) | zählt nicht |
| `server/src/forms.ts`, `server/src/mcp.ts`, `server/test/` | MODIFY/CREATE | zählt nicht |
| `LeanHealthTimerTests/*`, `LeanHealthTimerUITests/*` | MODIFY/CREATE | zählt nicht |

### Estimated Changes

- Dateien: 6 Swift (App), 1 Katalog, Vertrag, Server, Tests
- LoC App-Code: +168/-0 (Löschen: nichts; nur Ergänzen)

Unverändert (Diff muss leer sein): `Services/TrackerSchema.swift`, `Services/ChallengeProgress.swift`, `Services/TrackerManager.swift`, `Meditationstimer iOS/Views/DayDetailSheet.swift`, `Meditationstimer iOS/CalendarView.swift`, `Meditationstimer iOS/Tracker/TrackerRow.swift`, `Meditationstimer iOS/Tracker/TrackerEditorSheet.swift`, `Meditationstimer iOS/Tracker/AddTrackerSheet.swift`, `Services/TrackerModels.swift`, `Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift`.

### Entfällt aus der Vorarbeit (nicht übernehmen)

Vorlage „Check-in“ und `PresetCategory.checkIn` (`TrackerModels`, `AddTrackerSheet`); Bearbeiten-Blatt und „•••“-Knopf `checkinMenu` (`TrackerEditorSheet`); `TrackerLevel.checkInLevels`, `Tracker.isCheckIn`; Standardfrage „Wie geht es dir heute?“; Untertitel „Eigene Frage, Antwort 1 bis 5“; Texte „Check-in“ und „Frage“ als Titel; Frage aus dem Trackernamen; `CheckInWriter` als Name (der Schreiber heißt `CardAnswerWriter` und gilt nur für Karten-Tracker).

## Implementation Details

**Reihenfolge je Schritt (Lieferprobe zuerst):** (1) Vertrag und Beispiele, (2) die App nimmt an und zeigt, erster roter Test ist AC-1, (3) Dienst (`server/`), (4) Abschluss (K7, Löschen). Kein App-Schritt mit „Lieferung folgt später“; alles im selben Änderungssatz.

**Vertrag:** Schema `tracker` bekommt `text`, `answer`, `fulfilled`; `mode` ist ohne `answer` Pflicht, mit `answer` verboten (zusammen mit `levels`, `dailyGoal`, `joker`). Schema `impulse` erlaubt `kind` (`impulse`, `question`); bei `question` ist `question` verboten, `text` 1 bis 300. Der Prüfer in `Contracts/validator/src/` setzt die Regeln um und nennt Feldpfade (z. B. `items[0].answer.max`). `lieferformat.md` und `felder.json` schreiben Spalte „heute lieferbar“ für Skala, Notiz, Erfüllt-Regel, `text` auf „ja“; Prüfung `Scripts/test-vertrag.sh`.

**App-Lesen und Anlegen:** `ClaudeDelivery.readTracker` liest die neuen Felder und bildet sie auf `ClaudeCard` ab; Bereichsfehler werfen `APP_CANNOT_READ` mit Feldpfad. Alte Lieferungen ohne `answer` laufen durch denselben Weg wie vorher. Das Gateway baut aus `answer` Modus und Stufen (Entscheidung 3), setzt `claudeOrigin` samt `card`.

**Karte:** Sie nutzt die vorhandene `ChallengeTodayCard`. Bei `answer == .scale` zeigt sie unter der Frage die Knöpfe 1 bis 5 (`checkinScale_1`…`checkinScale_5`, gewählt = Trait `isSelected`), Notizfeld `challengeInlineNote` (nur wenn `answer.note != false`) und `challengeCompleteButton`; ohne Auswahl ist „Abschließen“ deaktiviert. Tippen auf eine Zahl wählt nur aus; gespeichert wird erst mit „Abschließen“. Danach zeigt die Karte `challengeDoneState` („✓ 4 von 5“) und, falls vorhanden, `challengeDoneNote` mit `„<Notiz>“`; Zahlenreihe, Notizfeld und Knopf sind weg. Bei `answer == .note` zeigt sie Frage, Notizfeld und „Abschließen“ wie die Frage-Karte aus #170 und danach „Erledigt“ mit Notiz (bestehendes Verhalten). Schreiben nur über `CardAnswerWriter` (`@MainActor`, Init mit `context` und `save` für den Fehlerfall-Test): Wert in 1…5 prüfen (sonst `false`), Notiz normalisieren, alle Logs des Trackers am Kalendertag von `now` entfernen, genau ein Log über `TrackerManager.shared.logEntry` schreiben, speichern; bei Fehler `rollback()` und `false`. Entscheidung über Feld und Zustand: `ChallengeTodayState.submitInlineNote(_:write:)` (nur bei `true` ändern). Neuer Tag: `NSCalendarDayChanged` setzt die Karte wieder offen (nur Logs des heutigen Kalendertags zählen). Funktionen höchstens 50 Zeilen: die Skala-Eingabe als eigene Struct-View in `ChallengeTodayCard.swift`.

**Löschen der Karte:** Das Menü `challengeMenu_<itemId>` zeigt bei Items mit `trackerID != nil` („Karten-Gewohnheit“) statt des Challenge-Eintrags „Challenge beenden“ den Eintrag „Löschen“; Tipp setzt einen Zustand, der den `confirmationDialog` („Delete Tracker?“, Knöpfe `Delete` destructive und `Cancel`) zeigt. `Delete` ruft `TrackerManager.shared.deleteTracker(tracker, from: modelContext)`; der Tracker wird über `trackerID` im Kontext gesucht. Die Karte verschwindet, weil die Datenabfrage den Tracker nicht mehr liefert; Einträge und damit Kalenderantworten sind mit dem Tracker gelöscht. Challenge-Items behalten ihr Menü aus #210 unverändert.

**Karten-Tracker im Tracker-Reiter:** `TrackerTab` filtert mit `tracker.claudeOrigin?.card == nil` in Liste, `calculateListHeight`, Sichtbarkeit des Sortier-Knopfs und `moveTrackers`; ist die Liste leer, entfällt sie samt „Trackers“ wie bisher. Karten-Items hängen hinter den Challenge-Items an `ChallengeTodaySection`.

**Dienst:** `server/src/forms.ts` (Bauplan Tracker und Impuls: `text`, `answer`, `fulfilled`, `kind`), `server/src/mcp.ts` (Beschreibung von `tracker_create` und `challenge_create`, Hinweise in `overview`), Prüfung über den gemeinsamen Validator. Lehnt der Dienst ab, ist die Antwort `isError` mit Feldpfad und Ausweg, nichts wird gespeichert. Fassung: `hhhaven.delivery/2`, sobald `answer`, `text` oder `fulfilled` oder `kind` vorkommen; nur an Apps, die `2` melden.

## Test Plan

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests`, „Server“ = `server/test/`. UI-Aufrufe immer als `./Scripts/run-uitests.sh Klasse/Methode`; Nachweis nur mit `Executed N tests`, N ≥ 1. UI-Startargumente: `enable-testing`, `uitest-claude-apply` mit `UITEST_CLAUDE_DELIVERY` = Beispieldatei, Sprache Deutsch; Health-Fenster über `HealthSheetHelper`; Tabs positionsbasiert. Beim Abendrückblick setzt der Test `startDate` vor dem Einspeisen auf heute.

### Automated Tests (TDD RED)

- [ ] **AC-1 (Lieferprobe, ERSTER roter Test):** `KarteFrageSkalaUITests/testSchlafCheckErscheintAlsKarteUnterHeute`. GIVEN App startet mit `uitest-claude-apply` und `valid/tracker-schlaf-check.json` WHEN Tracker-Reiter THEN `challengeTodaySection`, Karte `challengeCard_card-…` mit `challengeQuestionText` „Wie erholt bist du aufgewacht?“, `challengeDayLabel` „täglich“, `checkinScale_1`…`checkinScale_5`, `challengeInlineNote`, `challengeCompleteButton`; die Frage steht genau einmal im Reiter (nicht zusätzlich in der Liste). Dazu Unit (`ClaudeTrackerAnnahmeTests`): `testSchlafCheckBeispieldateiWirdZuKartenTracker` (Datei lesen, anlegen: `.levels`, Stufen 1…5 alle `.success`, `claudeOrigin.card.text` gesetzt, `card.answer.type == .scale`).
- [ ] **AC-2 (Antwort):** UI `testAntwortVierOhneNotizUndNotizSpaeter`: GIVEN Karte WHEN `checkinScale_4`, „Abschließen“ THEN `challengeDoneState` „✓ 4 von 5“, kein `challengeDoneNote`; WHEN erneute Antwort mit Notiz am selben Tag THEN `challengeDoneNote` zeigt die Notiz. UI `testAntwortUeberstehtNeustart` (`uitest-disk-store`, `uitest-reset-store` nur beim ersten Start): nach Neustart `challengeDoneState` „✓ 4 von 5“ und Notiz da. Unit (`CardAnswerWriterTests`, umgeschrieben aus `CheckInTests`): `testAnswerWritesLevelAndNormalizedNote`, `testEmptyNoteIsStoredAsNil`, `testLongNoteIsCutTo300`, `testInvalidLevelIsRejected`, `testSecondAnswerSameDayReplacesFirst`, `testAnswerKeepsLogsOfEarlierDays`, `testAnswersAcrossMidnightAreSeparateDays`, `testWriteFailureKeepsPreviousAnswer`, `testDeactivatedUntilScaleChosen` (Auswahl-Logik: ohne Zahl kein Schreiben). UI-Nutzenbeweis: `testCompleteDisabledWithoutScale`, `testSelectedScaleHasOnlyOneSelected`.
- [ ] **AC-3 (Frage-Tage, zweiter Test):** UI `testAbendrueckblickZeigtFrageDesTages` mit `valid/challenge-abendrueckblick.json` (Start heute): Karte zeigt die erste der 14 Fragen („Was hat dich heute zum Lächeln gebracht?“) in `challengeQuestionText` mit `challengeInlineNote`; Abschließen mit Notiz zeigt `challengeDoneNote`. Ohne Codeänderung gegenüber AC-1. Unit (`ClaudeChallengeAnnahmeTests`): `testAbendrueckblickBeispieldateiHatVierzehnFragenAlsQuestion` (14 Impulse, alle `kind == .question`, `moment == .evening`, `question == nil`), `testKindMissingReadsAsImpulse` bleibt grün.
- [ ] **AC-4 (dritter Inhalt):** UI `testDankbarkeitMitNotizSchliesstAb` mit `valid/tracker-dankbarkeit.json`: Karte mit Frage „Wofür bist du heute dankbar?“, Notizfeld, kein `checkinScale_1`; Abschließen mit Notiz zeigt `challengeDoneNote`. Unit: `testDankbarkeitBeispieldateiWirdZuJaNeinTracker` (`.yesNo`, `card.answer.type == .note`).
- [ ] **AC-5 (Wortlaut):** UI-Tests prüfen genau diese Texte: „täglich“ (`challengeDayLabel`), Knopf-Beschriftungen „1“…„5“, Platzhalter „Notiz …“, „Abschließen“, „✓ 4 von 5“ (`testWortlautKarteSkala`). Unit (`LocalizationTests` oder neue `KarteWortlautTests`): `testKatalogEnthaeltTexteDeutschUndEnglisch` (Schlüssel „✓ %lld von 5“, „%lld von 5“, „täglich“, jeweils DE und EN, `extractionState` manual, state translated). Tagesblatt: UI `testTagesblattZeigtNVonFuenfUndNotiz` (Kalender-Tab, heutiger Tag, `dayDetail.habitRow.<uuid>` mit Trackername, `dayDetail.habitValue.<uuid>` „4 von 5“, `dayDetail.habitNote.<uuid>` `„Lange geschlafen.“`); Unit (`TrackerDayEntriesTests`): `testSkalaKarteDisplaysNOfFive`, `testSkalaKarteNoteIsFreeNote`, `testSkalaKarteWithoutNoteHasNoNote`, `testMoodDisplayUnchanged`, `testSkalaKarteLatestLogOfDayWins`. Der Wortlaut des Issue-Kommentars 7452632592 ist der Soll.
- [ ] **AC-6 (Dienst):** Server (`server/test/karte-s6.test.ts`): `testSchlafCheckWirdAngenommenTrackerCreate`, `testAbendrueckblickMitQuestionWirdAngenommenChallengeCreate` (heute abgelehnt), `testDankbarkeitWirdAngenommen`, `testSkalaMax7WirdAbgelehntMitFeldpfadUndAusweg` (`isError`, Text nennt `answer.max` und einen Ausweg, nichts gespeichert), `testUnbekannteAntwortartWirdAbgelehnt`, `testTextOhneAnswerWirdAbgelehnt`, `testQuestionFeldBeiKindQuestionWirdAbgelehnt`, `vertrag.test.ts`: `deliverableToday` der drei S6-Beispiele ist `true`. Unit der App liest dieselben Dateien: `ClaudeTrackerAnnahmeTests.testBeispieldateienAusValidLesbar` und `testInvalidBeispieleWerdenAbgelehnt` (Skala ≠ 1–5, unbekannte Antwortart). Dazu Prüfskript `Scripts/test-vertrag.sh`.
- [ ] **AC-7 (Bestand):** Bestehende Tests bleiben unverändert grün: `ClaudeTrackerAnnahmeTests` (mit `tracker-counter.json`, `tracker-yesno.json`), `ClaudeChallengeAnnahmeTests` (mit `challenge-week.json`, `testKindMissingReadsAsImpulse`), `ChallengeTodayStateTests`, `ChallengeTrackerFilterTests` (neu: `testChallengeFilterStillIncludesCardTracker`), `HabitStripTests` (neu: `testHabitStripExcludesCardTracker`), `TrackerSchemaMigrationTests`, UI-Klassen `ChallengeHeuteKarteUITests/`, `DayDetailHabitsUITests/`, und die UI-Tests, die über `customTrackerButton` laufen. Neu Unit: `testClaudeOriginWithoutCardStillDecodes` (gespeicherte Herkunft ohne `card`), `testChallengeItemAnswerKindNoneForImpulse`, `testChallengeItemAnswerKindNoteForQuestion`, `testListTrackersExcludeCardTrackers`. Die zwei bisherigen UI-Tests, die im Tagesblatt die Stimmungs-Zeile statt der Karten-Zeile lasen, werden dabei korrigiert.
- [ ] **AC-8 (K7, Löschen):** UI `testKeineVorlageCheckInUndKeinBearbeitenBlatt`: Tracker hinzufügen durchgehen, es gibt keine Zeile `addTrackerPreset_Check-in` und auf der Karte kein `checkinMenu`; das „…“-Menü der Karte öffnet kein Bearbeiten-Blatt. Unit: `testPresetsContainNoCheckIn`. UI `testKarteLoeschenEntferntKarteAusHeute`: `challengeMenu_card-…` → „Löschen“ → Rückfrage „Delete Tracker?“ → „Delete“ → `challengeCard_card-…` fehlt, `challengeTodaySection` fehlt. UI-Nutzenbeweis `testKarteLoeschenAbbrechenBehaeltKarte`: Menü → „Löschen“ → „Cancel“ → Karte steht noch. UI `testChallengeKarteMenueBleibtUnveraendert` (Challenge-Karte zeigt weiter „Challenge beenden“, kein „Löschen“). Unit (`ClaudeTrackerAnnahmeTests`): `testDeleteCardTrackerRemovesTrackerAndLogs` (Tracker und Einträge nach `deleteTracker` weg), `testRedeliverySameItemIdRecreatesCard` (nach Löschen legt dieselbe `itemId` die Karte neu an, ohne alte Einträge), `testChangingAnswerTypeIsRejected`, `testWithdrawalReleasesCard`. Kalender: UI `testGeloeschteKarteHatKeineAntwortImTagesblatt` (Antwort gegeben, Karte gelöscht, Tagesblatt zeigt die Zeile nicht mehr).
- [ ] **AC-9 (Abschluss):** Komplette Unit-Suite und die UI-Klassen dieses Schritts (`KarteFrageSkalaUITests/`, `ChallengeHeuteKarteUITests/`, `DayDetailHabitsUITests/`) grün, jedes Protokoll mit `Executed N tests`, N ≥ 1; Server-Tests und `Scripts/test-vertrag.sh` grün; iOS-, Watch- und Widget-Build ohne Fehler; App-Code-Diff höchstens 250 Zeilen (erwartet ca. 168).
- [ ] RED-Beleg: neue Tests scheitern zuerst (Typ `ClaudeCard`, `CardAnswerWriter`, Kennungen `checkinScale_n`, Dienst lehnt `text`/`answer` ab, Menüeintrag „Löschen“ fehlt bei Karten).
- [ ] Walk-Test als Nutzer im Simulator vor Übergabe (iPhone 17 Pro, iOS 27.2; kein Gerät von Henning): Schlaf-Check einspeisen, antworten, erneut antworten, Kalender-Tagesblatt öffnen, Abendrückblick und Dankbarkeit einspeisen, Karte löschen (Menü → „Löschen“ → Rückfrage → „Delete“; Karte aus „Heute“ und Antwort aus dem Tagesblatt weg), dieselbe Lieferung erneut einspeisen (Karte wieder da); Screenshots Hell und Dunkel (Video-Verfahren laut Memory „Simulator-Bilder per Video“).

### Neu zu schreiben aus den alten RED-Tests

| Alte Datei | Neu |
|---|---|
| `CheckInTests` | wird `CardAnswerWriterTests` plus Items-Tests: Bezug `isCheckIn`/`checkInLevels`/Vorlage entfällt, Tracker entstehen aus den Beispieldateien mit `card` |
| `TrackerDayEntriesTests` | Check-in-Fälle auf Karten-Tracker (`claudeOrigin.card.answer.type == .scale`) umgestellt |
| `ChallengeTrackerFilterTests` | Bezug auf Karten-Tracker statt Check-in |
| `HabitStripTests` | Bezug auf Karten-Tracker statt Check-in |
| `CheckInKarteUITests` | wird `KarteFrageSkalaUITests`: Anlegen nur per `uitest-claude-apply`, kein Vorlagen-Weg, kein Bearbeiten |

### Festlegungen aus TDD RED (2026-12-06, verbindlich für die Umsetzung)

Die RED-Tests legen folgende Namen und Details fest, die die Spec offen ließ:

- **Vertrag-Dateien:** Die Beispiele Abendrückblick und Dankbarkeit heißen `Contracts/deliveries/vertrag/zusatz-s6-abendrueckblick.json` und `zusatz-s6-dankbarkeit.json` (nicht `s6-…`), weil `vertrag.test.ts` und `Scripts/test-vertrag.sh` je Schritt genau eine `s<N>-*.json` verlangen. Bei der Umsetzung `deliverableToday` in `s6-schlaf-check.json` und beiden `zusatz-s6-*` auf `true` setzen.
- **Vertrag-Felder:** `DOCS/vertrag/felder.json` und `lieferformat.md` brauchen zusätzlich `kind` (sowie `min`, `max`, falls die Feldprüfung sie verlangt); Fassung `/2` greift über `V2_FIELDS` in `server/src/write-tools.ts`, dort `answer`, `text`, `fulfilled`, `kind` ergänzen.
- **Fehlerbeispiele:** Der Prüfer meldet Pfade wie `/items/0/answer/max`; die erwarteten Codes in `Contracts/deliveries/invalid/` (`OUT_OF_RANGE`, `VALUE_NOT_ALLOWED`, `FIELD_UNKNOWN`, `FIELD_MISSING`) sind aus dem bestehenden Satz gewählt und mit dem Prüfer abzustimmen.
- **App-API:** `ClaudeCard` (`text`, `answer.type` `.scale`/`.note`, `answer.note: Bool?`, `fulfilled?.rule`), `ClaudeOrigin.card: ClaudeCard?` (Init ohne `card` unverändert), `ChallengeTodayItem.AnswerKind` (`.none`, `.note`, `.scale`) mit `answer`, `trackerID`, `scaleValue`, `ChallengeTodayState.cardItems(trackers:today:calendar:)`, `ChallengeTodayState.listTrackers(from:)`, `CardAnswerWriter(context:save:)` mit `answer(tracker:level:note:now:calendar:) -> Bool` (`level == nil` → `false`, nichts geschrieben). Antwortart-Wechsel bei gleicher `itemId`: `ClaudeStore.apply` liefert `.rejected`.
- **Tagesblatt:** `TrackerDayEntries` liefert bei Skala-Karten die Notiz bereits in Anführungszeichen („Lange geschlafen.“), weil `DayDetailSheet` unverändert bleibt.
- **Löschen-Rückfrage:** deutscher Wert von `Delete Tracker?` ist „Tracker löschen?“, Bestätigen „Löschen“.

## Acceptance Criteria

Aus dem Issue (AC-1 bis AC-9), jeweils als automatischer Test belegt (siehe Test Plan).

- [ ] **AC-1 (Lieferprobe, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = Beispieldatei „Schlaf-Check“ aus `Contracts/deliveries/valid/` (dauerhaft, Text „Wie erholt bist du aufgewacht?“, Antwort Skala 1 bis 5, Notiz freiwillig) WHEN der UI-Test „Heute“ öffnet THEN steht dort ohne weiteres Zutun eine Karte mit „Wie erholt bist du aufgewacht?“ und einer Skala mit den Werten 1 bis 5.
- [ ] **AC-2 (Antwort):** GIVEN die Karte „Schlaf-Check“ WHEN der Test den Wert 4 wählt und ohne Notiz abschließt THEN ist der Tag mit Wert 4 gespeichert; WHEN er am selben Tag eine Notiz ergänzt THEN ist sie mit dem Wert gespeichert und nach Neustart mit `uitest-disk-store` wieder da.
- [ ] **AC-3 (zweiter Test, Frage-Tage):** GIVEN die Beispieldatei „Abendrückblick“ (14 Tage, je Tag eine andere Frage, abends, Antwort Notiz) WHEN sie per `uitest-claude-apply` eingespeist wird THEN zeigt die Karte unter „Heute“ die Frage des aktuellen Tages mit Notizfeld, ohne Codeänderung gegenüber AC-1.
- [ ] **AC-4 (dritter Inhalt, K4):** GIVEN die Beispieldatei „Dankbarkeit mit Notiz“ WHEN sie eingespeist wird THEN erscheint die Karte unter „Heute“ mit Notizfeld und lässt sich mit Notiz abschließen, ohne Codeänderung.
- [ ] **AC-5 (Wortlaut):** Der Wortlaut von Skala und Notiz steht nach PO-Freigabe als Kommentar im Issue (7452632592) und wörtlich in dieser Spec (Abschnitt „Neue sichtbare Texte“), und der Test prüft genau diesen Wortlaut.
- [ ] **AC-6 (Dienst, K1):** GIVEN die Beispieldateien „Schlaf-Check“ und „Abendrückblick“ WHEN ein Test in `server/test/` sie an das zuständige vorhandene Werkzeug gibt (`tracker_create` für die Skala, `challenge_create` mit Fragen statt Impulsen) THEN nimmt der Dienst beide an, auch `kind: question`, das er heute ablehnt; dieselben Dateien sind Eingabe eines Unit-Tests der App. GIVEN eine Skala mit anderem Bereich als 1 bis 5 WHEN sie geliefert wird THEN antwortet der Dienst mit `isError`, der Text nennt den Feldpfad und einen Ausweg, und nichts wird gespeichert.
- [ ] **AC-7 (Bestand, K6):** GIVEN Lieferungen im bisherigen Format (`Contracts/deliveries/valid/tracker-counter.json`, `tracker-yesno.json`, `challenge-week.json`) WHEN die App sie annimmt THEN verhalten sie sich wie vorher; ein Impuls ohne `kind` bleibt Impuls (`ClaudeChallengeAnnahmeTests.testKindMissingReadsAsImpulse`), und `ClaudeTrackerAnnahmeTests`, `ChallengeHeuteKarteUITests` und `TrackerSchemaMigrationTests` bleiben grün.
- [ ] **AC-8 (K7, Löschen):** GIVEN der Schritt ist fertig WHEN der Test die Vorlagen und Bearbeiten-Wege der App durchgeht THEN gibt es keine Vorlage „Check-in“ und kein Bearbeiten-Blatt für die Karte; GIVEN die Karte „Schlaf-Check“ mit einer Antwort WHEN der Test im „…“-Menü der Karte „Löschen“ wählt und die Rückfrage „Delete Tracker?“ mit „Delete“ bestätigt THEN ist die Gewohnheit samt Einträgen gelöscht, die Karte aus „Heute“ verschwunden und die Antwort aus dem Kalender; „Cancel“ lässt alles stehen; eine erneute Lieferung derselben `itemId` legt die Karte neu an; bei Challenge-Karten bleibt das Menü („Challenge beenden“) unverändert.
- [ ] **AC-9 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll enthält `Executed N tests` mit N ≥ 1; der Umfang beträgt höchstens 250 Zeilen App-Code (Tests zählen nicht).

## Seiteneffekte

- Keine neuen Berechtigungen (Info.plist unverändert), keine AppStorage-Änderung, keine Datenbankänderung (kein `TrackerSchemaVn`), keine Audio-Dateien.
- `TrackerManager.logEntry` bricht passende Smart Reminders des Trackers ab (bestehendes Verhalten, gewollt). Kein HealthKit, kein Widget.
- `TrackerManager.deleteTracker` löscht den Tracker samt Einträgen (bestehendes Verhalten, wie im Bearbeiten-Blatt); das Löschen einer Karte ist damit endgültig, nur eine erneute Lieferung legt sie leer neu an.
- `ClaudeOrigin` ist für alle Bausteine gemeinsam; das neue Feld ist optional, gespeicherte Herkunft ohne `card` bleibt lesbar.
- Formatfassung: Lieferungen mit neuen Feldern tragen `hhhaven.delivery/2`.

## Risiken

- **Gemeinsame Herkunft:** Änderung an `ClaudeOrigin` trifft alle Claude-Bausteine; abgesichert durch `testClaudeOriginWithoutCardStillDecodes` und die bestehenden Annahme-Tests.
- **Heute-Karte:** Challenge-Tests (`ChallengeTodayStateTests`, `ChallengeHeuteKarteUITests`) müssen unverändert grün bleiben; die Antwortart-Felder haben Vorgaben, die das alte Verhalten ergeben; das Challenge-Menü bleibt unverändert (`testChallengeKarteMenueBleibtUnveraendert`).
- **Tracker-Liste:** `List` hat feste Höhe (`calculateListHeight`) und ist `scrollDisabled`; Filter in Höhe, Anzahl und `moveTrackers` müssen identisch sein, sonst Lücken oder abgeschnittene Zeilen (AC-1 prüft, dass die Frage nicht doppelt steht; der Walk-Test prüft die Höhe mit und ohne Karte).
- **Zielmitgliedschaft (geklärt 2026-12-06):** `Services/TrackerDayEntries.swift` gehört nur zum Ziel „Lean Health Timer“ (eigener Eintrag in dessen Sources-Phase, nicht Watch/Widget); `claudeOrigin` liegt im selben Ziel (synchronisierter Ordner). Kein Rückfall über Stufen-Schlüssel nötig.
- **Altfehler im Bearbeiten-Blatt (`saveLevelsToTracker`, ids 0-basiert):** Karten-Tracker stehen weder in der Liste noch gibt es nach dem Löschen einen Rest-Tracker, der im Bearbeiten-Blatt erreichbar wäre; der Weg „nach Beenden in der Liste“ entfällt. Kein Bezug zu diesem Schritt.
- **Löschen ist endgültig:** Einträge gehen mit der Karte verloren (PO-Entscheid, Rückfrage `Delete Tracker?` schützt). Ein Test belegt, dass „Cancel“ nichts ändert.
- **`TrackerManager.shared` in Unit-Tests:** `logEntry` ruft `SmartReminderEngine.shared` auf; Tests laufen mit In-Memory-Container wie `TrackerModelTests`.
- **Budget:** ca. 168 von 250 Zeilen; größter Posten ist die Karte (ca. 103). Bei Überschreitung STOP und Rückfrage mit Schätzung; Schnittvorschlag: Runde 2 = Menüeintrag „Löschen“ samt Rückfrage und erneuter Lieferung.
- **Tastatur über der Karte:** wie #170 (Prüfung im Walk-Test).

## Offene Punkte

- **PO-Bestätigung mit der Spec-Freigabe:** Annahme, dass die Erfüllt-Regel in S6 nur gelesen und gespeichert wird; sechste Swift-Datei (`TrackerDayEntries`).
- Kein offener Punkt zum Wortlaut der Karte (freigegeben am 2026-12-06) und zum Entfernen der Karte (Löschen, Kommentar 7452729248, nur bestehende Texte). Die Zielmitgliedschaft von `TrackerDayEntries` ist geklärt.

## Definition of Done

- [ ] AC-1 bis AC-9 erfüllt, alle neuen Unit-, UI- und Server-Tests grün (`Executed N tests`, N ≥ 1)
- [ ] Bestandstests aus AC-7 grün
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code höchstens 250 Zeilen, keine Funktion über 50 Zeilen, `TrackerSchema.swift` ohne Diff
- [ ] DE/EN-Texte in `Localizable.xcstrings` mit `extractionState` manual und `state` translated
- [ ] Vertrag (`lieferformat.md`, `felder.json`, Beispiele) im selben Änderungssatz fortgeschrieben, `Scripts/test-vertrag.sh` grün
- [ ] Ablauf im Simulator durchgespielt (Walk-Test), Screenshots Hell und Dunkel
- [ ] `Meditationstimer iOS/CLAUDE.md` (Abschnitt Tageskarte: Antwortart `none`/`note`/`scale`, `ClaudeOrigin.card`, Karten-Tracker aus der Liste gefiltert, Löschen über das Karten-Menü) ergänzt

## Changelog

- 2026-12-05: Initial spec created (Issue #173, Epic #160 G13, früherer Zuschnitt mit Vorlage „Check-in“)
- 2026-12-06: Neuzuschnitt S6/11 (Ansatz B `ClaudeOrigin.card`, Lieferprobe zuerst, Dienst im selben Schritt, Vorlage und Bearbeiten-Blatt entfallen); Wortlaut aus Issue-Kommentar 7452632592 übernommen
- 2026-12-06: PO-Entscheid (Issue-Kommentar 7452729248): „Karte beenden“ verworfen, stattdessen „Löschen“ im Karten-Menü mit bestehender Rückfrage `Delete Tracker?` und `TrackerManager.deleteTracker`; Entscheidung 10, Wortlaut, Dateien, Tests AC-8, Walk-Test, Risiken, Budget und offene Punkte angepasst; App-LoC 165 auf 168
