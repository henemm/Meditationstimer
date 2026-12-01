---
entity_id: feature-63-2-challenge-annahme
type: feature
created: 2026-12-01
updated: 2026-12-01
status: draft
workflow: feat-63-2-challenge-annahme
issue: 63
epic: 44
round: 63-2
parent: openspec/specs/integrations/claude-challenge.md
risk: medium
affected_files:
  - Meditationstimer iOS/Models/ClaudeDelivery.swift
  - Meditationstimer iOS/Models/ClaudeApply.swift
  - Meditationstimer iOS/Models/ClaudeStore.swift
  - LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift
  - LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift
  - LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift
  - openspec/specs/features/claude-annahme.md
---

# Challenge annehmen und zurücknehmen (#63, Runde 63-2 von 7)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Die App nimmt Lieferungen der Art `challenge` an, soweit sie einstufig mit Impulsen sind: Der Rahmen der Challenge (Titel, Symbol, Beschreibung, Startdatum, Impulse) wird dauerhaft abgelegt, bei höherer Revision ersetzt und bei einer Rücknahme (einzeln oder als Paket) entfernt. Mehrstufige Pläne und Ziel-Stufen lehnt die App weiter ganz ab (sie gehören zu #65).

Was Henning merkt: nichts. Diese Runde ist reine Grundlage; Anzeige (63-4), Fortschritt (63-3) und Abschrift (63-7) folgen in den nächsten Runden.

## Source

- Kontext und Analyse dieser Runde: `DOCS/context/feat-63-2-challenge-annahme.md`
- Gesamtplan, Datenentscheidung B (Rahmen in UserDefaults, Fortschritt getrennt), Rundentabelle: `DOCS/context/feat-63-impuls-challenge.md`
- Lieferformat: `openspec/specs/integrations/claude-challenge.md` Abschnitt 2
- Beispiele: `Contracts/deliveries/valid/challenge-*.json` (6), `Contracts/deliveries/invalid/challenge-*.json` (22)
- Format-Vorbilder: `DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md`, `DOCS/specs/features/feature-65-gewohnheiten-von-claude.md`

## Abgrenzung

- **Nicht in dieser Runde:** Anzeige (Heute-Karte, 63-4), Fortschritt und Verknüpfung mit einem Tracker (63-3), Kalender-Leiste, Abschrift an Claude (63-7), Stufenpläne und Ziel-Stufen (#65).
- Keine sichtbare Änderung, kein neuer Text in `Localizable.xcstrings`, kein neuer `@AppStorage`-Schlüssel, keine Permission, keine Audio-Datei.
- Kein Schemawechsel der Tracker-Datenbank; `Tracker.challengeItemId` (aus 63-1) wird nicht gelesen oder geschrieben.
- Weitere Grenzen (Länge von Titel, Impuls und Frage, `days` 1–90, Gesamtdauer, Startdatum-Fenster) prüft der Dienst, nicht die App.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine; die Entscheidung (Variante B: Rahmen in UserDefaults, Fortschritt später getrennt) steht in `DOCS/context/feat-63-impuls-challenge.md`.

Festgelegt (Tech Lead):

1. **Leser `readChallenge`** (`ClaudeDelivery`): liest `itemId`, `revision`, `title`, `symbol`, `description?`, `startDate`, genau **eine** Stufe mit `days`, `content.type == "impulses"` und der Impulsliste (`text`, `moment` = `day|evening`, `question?`). Die Impulsliste muss genau `days` Einträge haben. Das Startdatum ist ein Kalendertag `JJJJ-MM-TT`; es wird als **String** abgelegt (nie als `Date` um Mitternacht UTC, Lehre cutoffHour/Bug 37) und muss ein echtes Kalenderdatum sein. Kaputte oder fehlende Felder, unbekannter `moment`, abweichende Impulszahl, Stufenliste leer, `content.type` weder `impulses` noch `goal` → `APP_CANNOT_READ`.
2. **Noch nicht unterstützt:** mehr als eine Stufe oder eine Stufe mit `content.type == "goal"` → die **ganze Lieferung** wird mit `KIND_NOT_SUPPORTED` und dem Grund „Stufenpläne und Ziele kann die App noch nicht annehmen.“ abgelehnt, nichts wird geändert. Diese Prüfung gilt vor den Einzelprüfungen der Impulse.
3. **Kern `applyChallenge`** (rein, nur Foundation): `ClaudeApplyState.challenges: [ClaudeStoredChallenge] = []` (ans Ende der Struktur). `ClaudeStoredChallenge` ist `Codable, Equatable` und trägt den Rahmen (alle gelesenen Felder inklusive Impulse) und `claude: ClaudeOrigin`. Neue `itemId` → anhängen; höhere Revision → Rahmen ersetzen (Position bleibt); gleiche oder ältere → `.noEffect`. Ergebnis sonst `.applied`. Alles-oder-nichts wie bisher: `apply` übernimmt `challenges` nur, wenn kein Element `.rejected` ist.
4. **`applyWithdrawal`** erweitern: Rahmen mit passender `itemId` oder `packageId` werden entfernt, zählen für die Leer-Prüfung (nur Challenge getroffen → `.applied`), **ohne** iPhone-Sperre (Henning ändert Rahmen nicht, sie haben kein `modifiedAt`).
5. **Speicher `ClaudeStore`:** eigener Schlüssel `claudeChallenges` (JSON-Liste, fehlend oder leer = `[]`). Unlesbar → `unreadableResult`, nichts geändert. Geschrieben wird nur bei `.applied` einer neuen Lieferung und nur, wenn sich die Liste geändert hat; `claudeState` bleibt zuletzt. Leser `loadChallenges(from:)` für die Folgerunden (fehlend oder unlesbar → leere Liste, ohne Schreiben). Nach Schreiben erfolgt wie bisher `claudeStoreDidChange`.

**Verworfene Alternativen:**
- Rahmen in `claudeState` (Gedächtnis): vermischt Liste und Gedächtnis, entgegen dem Muster der Erinnerungen.
- Rahmen als SwiftData-Modell (Variante A): macht `apply` unrein, zweiter Speicher; am 2026-11-30 verworfen.
- Alle Challenge-Formen jetzt lesen: eine Annahme ohne Anzeige wäre für Henning eine stille Lieferung, die nie erscheint; deshalb Stufenpläne und Ziele ablehnen, bis #65 sie kann.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `ClaudeDelivery.readItem` (`case "challenge"`) | Bestand | liefert statt `.unsupported` künftig `.challenge`; neuer Fall in `ClaudeItem` |
| `ClaudeApplyState`, `apply`, `applyWithdrawal`, `ClaudeOrigin` | Bestand | erweitert, bleiben rein (Quelltext-Wächter bleibt grün) |
| `ClaudeStore.apply`, `smartRemindersKey`-Muster | Bestand | neuer Schlüssel `claudeChallenges` |
| 63-1 (Tracker-Datenbank versioniert) | erledigt (#152) | keine Berührung |
| #65 (Gewohnheiten von Claude) | erledigt (#151) | Muster `readTracker`, `applyTracker`; `.tracker`-Fälle bleiben unverändert |
| Folgerunden 63-3, 63-4, 63-7 und #65-Stufenpläne | Dependents | lesen `claudeChallenges` über `loadChallenges`; #65 erweitert den Leser |

## Scope

App-Code, Grenze ±250 Zeilen, höchstens 5 Dateien; Tests zählen nicht. Erwartet 3 App-Dateien, etwa 130 Zeilen.

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | ändern | Lesemodell `ClaudeChallenge`, `ClaudeItem.challenge`, `readChallenge`, `case "challenge"` | 60 |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | ändern | `ClaudeStoredChallenge`, `ClaudeApplyState.challenges`, `applyChallenge`, `case .challenge`, `applyWithdrawal` | 40 |
| `Meditationstimer iOS/Models/ClaudeStore.swift` | ändern | Schlüssel `claudeChallenges`, Laden, Schreiben, `loadChallenges` | 30 |

Tests (nicht im Budget): neue `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift`; bewusst angepasst `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift` (`unsupportedKinds`, Erwartung je Beispiel) und `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift` (`testChallengeStaysUnsupported`). Spec nachgezogen: `openspec/specs/features/claude-annahme.md` Z. 16 und Z. 52 (challenge einstufig angenommen ab #63 Runde 63-2).

## Expected Behavior

- Input: eine Lieferung mit einem `challenge` (einstufig, Impulse), im Paket oder gemischt mit anderen Arten; eine Rücknahme (`withdrawal` mit `itemId` oder `packageId`).
- Output: Pro angenommener `itemId` genau ein Rahmen in `claudeChallenges`. Höhere Revision ersetzt den Rahmen, gleiche oder ältere hat keine Wirkung. Rücknahme entfernt den Rahmen.
- Side effects: neuer UserDefaults-Schlüssel `claudeChallenges` (kein `@AppStorage`, nur intern); `claudeStoreDidChange` nach einer Änderung. Eine Ablehnung schreibt nichts.

Beispiele der Lieferdateien:

| Datei | Erwartung |
|---|---|
| `valid/challenge-one-day.json`, `challenge-week.json`, `challenge-ninety-days.json` | gelesen und angenommen |
| `valid/challenge-goal-noalc.json`, `challenge-six-stages.json`, `challenge-stages-plan.json` | `KIND_NOT_SUPPORTED`, nichts geändert |

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`; SwiftData wird nicht gebraucht, UserDefaults läuft über eine eigene Suite. Ein Testlauf zählt nur mit `Executed N tests` bzw. `Test case … passed` mit N ≥ 1.

- **AC-1:** (Unit) **Leser, einstufig.** Given `valid/challenge-one-day.json`, `challenge-week.json` und `challenge-ninety-days.json`, When `ClaudeDelivery.read`, Then entsteht `.challenge` mit `itemId`, `revision`, `title`, `symbol`, `description`, `startDate` (String `JJJJ-MM-TT`, unverändert zur Datei), `days`, Impulsliste genau `days` lang, jeder Impuls mit `text`, `moment` und `question` (falls vorhanden). Tests: `testReadChallengeSingleStageSamples`, `testReadChallengeKeepsStartDateAsCalendarDay`.
- **AC-2:** (Unit) **Leser, Stufenpläne und Ziele.** Given `valid/challenge-goal-noalc.json`, `challenge-six-stages.json` und `challenge-stages-plan.json`, When `ClaudeDelivery.read`, Then wird jede mit Code `KIND_NOT_SUPPORTED` und dem Grund „Stufenpläne und Ziele kann die App noch nicht annehmen.“ abgelehnt; dasselbe gilt für eine Lieferung, in der ein gültiges Element neben so einer Challenge steht (ganze Lieferung abgelehnt). Test: `testReadChallengeStagePlansAndGoalsNotSupported`.
- **AC-3:** (Unit) **Leser, kaputte Felder.** Given je eine Lieferung mit fehlendem `title`, fehlender `itemId`, `revision` keine Zahl, Startdatum im falschen Format oder kein echtes Kalenderdatum (`2026-02-30`), Impulszahl ungleich `days` (zu wenige und zu viele), unbekanntem `moment`, leerer Stufenliste, `content.type` weder `impulses` noch `goal`, When `ClaudeDelivery.read`, Then ist der Code jeweils `APP_CANNOT_READ`. Davon decken die Beispieldateien `invalid/challenge-title-missing.json`, `challenge-impulse-count.json`, `challenge-impulse-extra.json`, `challenge-moment-unknown.json`, `challenge-no-stage.json`, `challenge-content-tracker.json`, `challenge-start-format.json` und `challenge-start-invalid-date.json` ab und werden abgelehnt. Test: `testReadChallengeBrokenFieldsAreCannotRead`.
- **AC-4:** (Unit) **Dienstgrenzen prüft die App nicht.** Given die übrigen Dateien `invalid/challenge-*.json` (z. B. `days-91`, `impulse-text-301`, `question-121`, `start-in-past`, `start-too-late`, `goal-*`, `stages-seven`), Then stürzt `ClaudeDelivery.read` bei keiner ab, und jede Datei endet entweder als gelesen oder mit `APP_CANNOT_READ` bzw. `KIND_NOT_SUPPORTED`; der Test hält die Zuordnung je Datei fest (die App darf Dienstgrenzen lesen, weil der Dienst sie vorher ablehnt). Test: `testInvalidChallengeSamplesNeverCrashAndAreClassified`.
- **AC-5:** (Unit) **Kern: neue Challenge anhängen.** Given ein leerer Zustand und eine Lieferung mit einem `challenge`, When `apply`, Then ist das Ergebnis `.applied`, `challenges` hat genau einen Eintrag mit allen Feldern der Lieferung und `claude` (itemId, revision, why, packageId, packageName, deliveredAt) aus der Lieferung. Test: `testApplyChallengeAppendsNew`.
- **AC-6:** (Unit) **Kern: Revision.** Given ein angenommener Rahmen (Revision 1), When Revision 2 mit anderem Titel, Symbol, Beschreibung, Startdatum, `days` und Impulsen kommt, Then ist der Rahmen ersetzt (an derselben Position, `claude.revision == 2`), die Zahl der Rahmen bleibt 1; bei gleicher oder älterer Revision ist das Ergebnis `.noEffect` und der Zustand unverändert; ein zweites Element mit derselben `itemId` und gleicher Revision in einer Lieferung ist `.noEffect` (kein zweiter Rahmen). Tests: `testApplyChallengeHigherRevisionReplaces`, `testApplyChallengeSameOrOlderRevisionNoEffect`, `testApplyChallengeSameItemIdTwiceInOneDelivery`.
- **AC-7:** (Unit) **Kern: alles oder nichts.** Given eine Lieferung mit gültiger Challenge und einem zweiten Element, das abgelehnt wird (z. B. `exercise` mit unbekannter Kategorie), Then ist das Ergebnis `.rejected`, `challenges` im Zustand ist unverändert (leer). Test: `testRejectedDeliveryKeepsChallengesUntouched`.
- **AC-8:** (Unit) **Rücknahme.** Given ein angenommener Rahmen, When eine Rücknahme mit der `itemId` kommt, Then ist der Rahmen entfernt und das Ergebnis `.applied`; eine Rücknahme mit der `packageId` entfernt alle Rahmen des Pakets (zusammen mit Erinnerung und Tracker desselben Pakets in einer Lieferung); eine Rücknahme, die nur eine Challenge trifft, ist `.applied` (nicht `.noEffect`); eine zweite Rücknahme oder unbekannte `itemId` ist `.noEffect`; Rahmen anderer Kennungen bleiben. Es gibt keine Sperre „auf dem iPhone geändert“ für Challenges. Tests: `testWithdrawalByItemIdRemovesChallenge`, `testWithdrawalByPackageIdRemovesAllChallengesOfPackage`, `testWithdrawalOnlyChallengeIsApplied`, `testWithdrawalWithoutHitIsNoEffect`.
- **AC-9:** (Unit) **Speicher.** Given eine eigene UserDefaults-Suite, When `ClaudeStore.apply` eine Challenge-Lieferung annimmt, Then steht der Rahmen unter `claudeChallenges`, `loadChallenges` liefert ihn, und `claudeStoreDidChange` wurde gesendet; bei `.noEffect` (gleiche Revision, bekannte `deliveryId`) und bei `.rejected` wird `claudeChallenges` nicht geschrieben; nach Rücknahme ist die Liste ohne den Rahmen; ist der Schlüssel unlesbar (kein gültiges JSON), liefert `apply` `LIST_UNREADABLE`, und `claudeChallenges`, die Listen und `claudeState` sind byte-gleich wie vorher. Tests: `testStoreWritesChallengesOnApplied`, `testStoreDoesNotWriteOnNoEffectOrRejected`, `testStoreWithdrawalRemovesFromStore`, `testStoreUnreadableChallengesRejectsAndChangesNothing`.
- **AC-10:** (Unit) **Startdatum bleibt Kalendertag.** Given eine Lieferung mit `startDate` `2026-11-14`, When sie angenommen, gespeichert und mit `loadChallenges` gelesen wird, und zwar unter den Zeitzonen `Pacific/Auckland` und `America/Los_Angeles` (Testprozess), Then ist der gelesene Wert in beiden Fällen der String `2026-11-14`. Test: `testStartDateSurvivesStoreInAnyTimeZone`.
- **AC-11:** (Unit) **Kern bleibt rein, nichts anderes ändert sich.** Given `ClaudeApply.swift`, Then importiert sie weiter nur `Foundation` (Quelltext-Wächter `testApplyDateiIstFoundationOnlyUndOhneSeiteneffekte` grün); `applyChallenge` und `applyWithdrawal` laufen als reine Funktionen auf `ClaudeApplyState` ohne `UserDefaults`; eine Challenge-Lieferung lässt `sets`, `presets`, `exercises`, `reminders`, `trackers` und `trackerOps` unverändert. Tests: `testCoreChallengeIsPure`, `testChallengeLeavesOtherListsUntouched`.
- **AC-12:** (Unit) **Bestehende Tests bewusst angepasst.** Given die geänderten Tests `ClaudeDeliveryDecodingTests` (`unsupportedKinds`, Erwartung je Beispiel: einstufige Impuls-Beispiele werden gelesen, Mehrstufen- und Ziel-Beispiele ergeben `KIND_NOT_SUPPORTED`, alle `invalid/challenge-*` bleiben abgelehnt, soweit die App sie prüft, siehe AC-3 und AC-4) und `ClaudeTrackerAnnahmeTests.testChallengeStaysUnsupported` (kippt: die einstufige Challenge wird angenommen, ein Stufenplan bleibt `KIND_NOT_SUPPORTED`), Then sind sie grün; die übrigen Erwartungen der Bestandstests bleiben unverändert. Nachweis: `Executed N tests` mit N ≥ 1 für beide Klassen.
- **AC-13:** (Unit) **Gesamtsuite grün.** Given die vollständige Unit-Suite, Then ist sie grün (`Executed N tests`, N ≥ 1, 0 Fehler), insbesondere `ClaudeStoreTests`, `ClaudeTrackerAnnahmeTests`, `ClaudeDeliveryDecodingTests`, Erinnerungs- und Tracker-Tests sowie `TrackerSchemaMigrationTests`.
- **AC-14:** (Durchlauf, „App benutzen“, durch Claude im Simulator) **Annahme im Simulator.** Given der Simulator `iPhone 17 Pro` (iOS 27.2) und Start mit `enable-testing` und `uitest-claude-apply`, `UITEST_CLAUDE_DELIVERY` = einstufige Challenge (`challenge-week.json` mit eindeutiger `itemId` und `deliveryId`), When die App startet, Then startet sie ohne Absturz, und `claudeChallenges` in den UserDefaults der App enthält den Rahmen mit der `itemId` (Nachweis per `xcrun simctl spawn … defaults read` oder Konsolenprotokoll); danach zweiter Start mit einer Rücknahme-Lieferung auf dieselbe `itemId`: der Schlüssel enthält den Rahmen nicht mehr. Dazu ein Start mit `challenge-stages-plan.json`: kein Rahmen, App läuft. Belege im Validierungsbericht, kein Gerät von Henning.
- **AC-15:** (Umfang und Build) **Diff.** Given der Diff, Then sind es höchstens die drei App-Dateien dieser Spec, die drei Testdateien, `openspec/specs/features/claude-annahme.md` (Z. 16 und Z. 52 nachgezogen: challenge einstufig angenommen ab #63 Runde 63-2), diese Spec und Workflow-Dokumente; App-Code höchstens 250 Zeilen (erwartet ca. 130), keine Funktion über 50 Zeilen; iOS, Watch und Widget bauen; kein neuer Eintrag in `Localizable.xcstrings`, `Info.plist`, `@AppStorage`; `TrackerModels.swift`, `TrackerSchema.swift` und alle Views unverändert (Diff leer). Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD`, Builds.

## Test Plan

- Unit (neue Datei `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift`): AC-1 bis AC-11
- Unit (angepasst): `ClaudeDeliveryDecodingTests`, `ClaudeTrackerAnnahmeTests` (AC-12), danach vollständige Suite (AC-13)
- Durchlauf: AC-14 im Simulator
- Umfang und Build: AC-15
- RED-Beleg: Die neuen Tests scheitern zuerst (heute liefert `challenge` `KIND_NOT_SUPPORTED`; Typen, Schlüssel und `loadChallenges` fehlen).
- **Kein UI-Test, mit Begründung:** Die Runde ändert nichts Sichtbares (keine Anzeige, kein neuer Text, keine Bedienung); es gibt keine Oberfläche, die ein UI-Test ansprechen könnte. Die Wirkung liegt allein in Leser, Kern und Speicher und ist durch Unit-Tests (AC-1 bis AC-13) und den Durchlauf AC-14 über den echten Startweg `uitest-claude-apply` belegt. Sichtbare Tests beginnen mit 63-4.

## Risiken

- **Stille Lieferung:** Nach 63-2 meldet die App „angenommen“, zeigt aber nichts, bis 63-4 kommt. Vertretbar, weil Claude nur auf Hennings Anstoß liefert und die Runden direkt folgen.
- **Startdatum und Zeitzone:** Kalendertag als String, nie als UTC-`Date` (AC-10); die Umrechnung in einen Kalendertag des Geräts gehört zu 63-3.
- **Konflikt mit Stufenplänen (#65):** #65 erweitert `readChallenge` (mehrere Stufen, Ziele). Der Rahmen hat bewusst eine Stufe; #65 ändert das Lesemodell dann auf eine Stufenliste. Der Speicherschlüssel `claudeChallenges` braucht dann eine Lese-Rückwärtskompatibilität (altes Format mit einer Stufe bleibt lesbar). Bis dahin gilt AC-2.
- **Bestandstests kippen bewusst:** AC-12; sonst keine weiteren Fundstellen (Prüfung Phase 2: außer `ClaudeApply.apply` und `ClaudeDelivery.readItem` schaltet kein App-Code über `ClaudeItem`).
- **Budget:** erwartet ca. 130 Zeilen App-Code; bei Überschreitung von 250 STOP.

## Hinweis für Folgerunden

- **Ab 63-3:** Eine Rücknahme muss den verknüpften Tracker deaktivieren (`isActive = false`), **nie löschen** (`Tracker.logs` mit `deleteRule: .cascade` würde alle Einträge mitnehmen). In 63-2 gibt es noch keinen verknüpften Tracker, die Rücknahme hat daher nur Wirkung auf den Rahmen.
- Eine Revision mit anderer Länge oder anderem Startdatum ersetzt nur den Rahmen; der Fortschritt liegt getrennt (63-3) und wird dadurch nicht verändert.
- #65-Stufenpläne und Ziel-Stufen erweitern den Leser (siehe Risiken).

## Definition of Done

- [ ] AC-1 bis AC-13 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1 (kein Nulllauf).
- [ ] Vollständige Unit-Suite grün; angepasste Bestandstests dokumentiert (AC-12).
- [ ] Durchlauf AC-14 im Simulator, Belege im Validierungsbericht.
- [ ] Build grün für iOS (Simulator `iPhone 17 Pro`, iOS 27.2), Watch und Widget.
- [ ] AC-15 erfüllt: Umfang, keine neuen Texte, Schlüssel (außer `claudeChallenges`) oder Berechtigungen.
- [ ] `openspec/specs/features/claude-annahme.md` Z. 16 und Z. 52 nachgezogen.
- [ ] Adversary-Prüfung: Verdict VERIFIED.
- [ ] Issue #63 mit Stand der Runde 63-2 aktualisiert (nächste Runde: 63-3 Fortschritt).
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten.

## Changelog

- 2026-12-01: Initial spec created (Runde 63-2: einstufige Impuls-Challenge annehmen und zurücknehmen, Rahmen in `claudeChallenges`)
