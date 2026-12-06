# Context: feat-175-karte-stufen (#175, S7/11 Epic #160)

## Request Summary
Eine Challenge von Claude darf bis zu sechs Stufen nacheinander haben (je eigene Dauer, je Tag ein Impuls).
Heute lehnt die App jede Lieferung mit mehr als einer Stufe als `KIND_NOT_SUPPORTED` ab. Nach S7 nimmt sie
Impuls-Stufen an und die Karte unter „Heute“ zeigt „Stufe x von y · Tag x von y“. Ziel-Stufen (`goal`) bleiben bis
S8 (#213) abgelehnt. Akzeptanzkriterien AC-1…AC-8 stehen im Issue und sind bindend.

## Bereich / Baustein (Ziel vor Ticket)
Bereich Gewohnheiten, Baustein „Verlauf“ (Vertrag Zeile 96: `stages` mit `days`, `content`, bis 6, ≤ 90 Tage).
Der Dienst kann Stufen schon (Prüfung, Verlauf, Abschriften); die App nicht. Echter Unterschied: App-Annahme + Anzeige.

## Related Files
| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:379-416` | `readChallenge`: `stages.count > 1` → `.unsupported`; `goal` → `.unsupported`; liest nur Stufe 1 |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:68-89` | `ClaudeChallenge` (days, impulses flach) |
| `Meditationstimer iOS/Models/ClaudeApply.swift:71-80, 351-364` | `ClaudeStoredChallenge` (Codable, Ablage `claudeChallenges`) + `applyChallenge` |
| `Services/ChallengeProgress.swift` | `compute(startDate:days:impulseCount:…)` → Tag x von total, impulseIndex (flach) |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:30-100, 220-226` | Zustandsfunktion `ChallengeTodayState.items` + Kopfzeile „Tag x von y“ / „Frage · Tag x von y“ |
| `Meditationstimer iOS/Localizable.xcstrings` | neue Texte DE/EN |
| `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift:183-200, 255-280` | AC-4-Ausgangstest `testReadChallengeStagePlansAndGoalsNotSupported`, Zuordnung invalid/ |
| `LeanHealthTimerTests/ChallengeTodayStateTests.swift` | Unit-Tests der Karten-Zustandsfunktion |
| `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift`, `ChallengeBeendenUITests.swift` | UI-Muster: Lieferung per `uitest-claude-apply`, Karte `challengeCard_<id>`; Beenden (S3 #210) |
| `server/test/mcp-challenge.test.ts:105-125` | Dienst lehnt sieben Stufen und Stufe > 90 schon ab (Pfad im Text) |
| `server/test/karte-s6.test.ts`, `vertrag-s6.test.ts` | Muster: Beispieldatei aus Contracts an Werkzeug geben |
| `server/src/mcp.ts:105`, `server/src/transcripts.ts:121-152`, `server/src/history.ts:89-104` | Dienst kennt Stufen bereits |
| `DOCS/vertrag/lieferformat.md:96,101` | Baustein Verlauf; Satz in Z. 101 („kein eigener App-Schritt nötig sein könnte“) wird fortgeschrieben |
| `Contracts/deliveries/valid/` | neu: Dehnen einführen, Meditation einüben (Impulse), Abendroutine aufbauen |

## Existing Patterns
- Stufen lassen sich auf das bestehende flache Modell abbilden: `days` = Summe, `impulses` = aneinandergehängt;
  zusätzlich nur die Stufengrenzen (Dauer je Stufe) speichern (optional im Codable, Bestand ohne Feld = eine Stufe).
- Fortschritt, Punkte, Beenden, Eintrag schreiben, Leiste arbeiten mit `totalDays` und bleiben unverändert.
- Beispieldateien haben die Hülle `{description, delivery}`; die App-Tests lesen `delivery`.

## Dependencies / Dependents
- Upstream: S6 #173 (Karte), S3 #210 (Beenden), Dienst `challenge_create`.
- Downstream: S8 #213 (Ziel-Stufen), S9 hängen an S7.
- Parallel: S4 #211 schreibt am Vertrag (MacBook Pro) → vor Auslieferung Hauptstand einarbeiten.

## Existing Specs
- `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (K1–K7), `DOCS/vertrag/lieferformat.md`
- Vorarbeit Zweig `feat/63-4-heute-karte` (#65 Stufen) bleibt unberührt.

## Risks
- Bestand (eine Stufe) muss exakt gleich bleiben (AC-6): Kopfzeile ohne „Stufe“ bei einer Stufe.
- Gespeicherte Altdaten ohne Stufenfeld müssen lesbar bleiben (Codable optional).
- `challenge-stages-seven.json`/`-91.json` bestehen aus Ziel-Stufen → in der App weiter `KIND_NOT_SUPPORTED`.
- UI-Test für Stufe 2: Lieferung mit Startdatum in der Vergangenheit (App prüft das nicht, nur der Dienst).
- CI läuft englisch: Tests nicht fest auf deutschen Text.

## Analysis

**Type:** Feature (S7/11, Epic #160, Bereich Gewohnheiten, Baustein „Verlauf“)

**Ziel vor Ticket:** Dienst und Vertrag können Stufen schon (S0 #215, `deliverableToday: true` für S7). Echter Unterschied
bleibt in der App: Annahme (heute `KIND_NOT_SUPPORTED`) und Anzeige der Stufe auf der Karte. Kein „abgedeckt“.

### Affected Files (App-Code)
| Datei | Change | Inhalt |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY | `readChallenge`: alle Stufen durchlaufen; irgendeine `goal`-Stufe → `.unsupported` (vor Einzelprüfungen, auch Ziel erst in Stufe 2); je Stufe `impulses.count == days`; `days` = Summe, `impulses` aneinandergehängt; `ClaudeChallenge.stageDays: [Int]? = nil` (nil bei einer Stufe) |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY | `ClaudeStoredChallenge.stageDays: [Int]? = nil` (letzte Property, Default → bestehende Initialisierer/Altdaten unverändert), `applyChallenge` reicht durch |
| `Services/ChallengeProgress.swift` (oder neue `Services/ChallengeStages.swift`) | MODIFY/CREATE | reine Funktion `position(stageDays:day:)` → (stage, count, dayInStage, stageLength); nil bei nil/1 Stufe/Summe passt nicht |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY | `ChallengeTodayItem` + Stufenposition; Kopfzeile „Stufe s von n · Tag d von D“ (Frage-Tage „Frage · Stufe s von n · Tag d von D“); Punkte nur der laufenden Stufe; eine Stufe exakt wie heute |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | 2 neue Schlüssel DE/EN |
Unverändert: `ChallengeProgress.compute`, Beenden (`ChallengeCompleteSheet`, `ChallengeEntryWriter`), `TrackerDayEntries.question`, Leiste, `ClaudeStore` (synthetisiertes Codable liest fehlendes optionales Feld als nil).

### Tests / Lieferung (zählen nicht zur Zeilengrenze)
- `Contracts/deliveries/valid/`: neu `challenge-dehnen-einfuehren.json` (3/4/7 Tage wie Vertrag S7), `challenge-meditation-einueben.json` (7/7/14, Impulse), `challenge-abendroutine.json` (Vorschlag: 3 Stufen 5/7/9).
- Unit: `ClaudeChallengeAnnahmeTests` (`testReadChallengeStagePlansAndGoalsNotSupported` umbauen: Impuls-Stufen angenommen, `challenge-six-stages.json`/`-stages-plan.json` weiter unsupported), `ClaudeDeliveryDecodingTests`/`ClaudeTrackerAnnahmeTests` Erwartungen prüfen, neue Positions- und Zustandstests (AC-2, AC-3), Altbestand ohne `stageDays`.
- UI: `ChallengeHeuteKarteUITests` bzw. neue Klasse: AC-1 (Lieferprobe Starttag heute), AC-7 (Beenden in Stufe 2, Startdatum in der Vergangenheit).
- Server: neuer Test in `server/test/` (AC-5) mit Muster `karte-s6.test.ts`.
- Vertrag: `DOCS/vertrag/lieferformat.md` Z. 96/101 fortschreiben (App nimmt Impuls-Stufen an; Ziel-Stufen ab S8).

### Scope / Risk
- App-Code ca. 90–120 Zeilen, 4–5 Dateien → in den Grenzen.
- Risiko niedrig–mittel: Bestand (eine Stufe) bleibt byte-gleich (stageDays nil); Mischpläne mit Ziel-Stufe müssen weiter abgelehnt werden.
- `decisions.extendedBy` wird in der App nie gesetzt (nur Default/Test) → keine Wechselwirkung; Position nutzt `min(day, Summe)`.
- Parallel S4 #211 am Vertrag → vor Auslieferung Hauptstand einarbeiten.

### Varianten
| Variante | App-LoC | Bewertung |
|---|---|---|
| A flach + `stageDays` + reine Funktion | ~90–120 | gewählt: Fortschritt/Beenden/Leiste unberührt |
| B Vorarbeit `feat/63-4-heute-karte` | >250, alter Stand, `DailyTask` fremder Umfang | verworfen |
| C echtes Stufenmodell im Fortschritt | ~200–260 | hohes Risiko für AC-6/AC-7, verworfen |

### Entscheidungen (Tech Lead)
- Punkte unter der Kopfzeile zeigen nur die Tage der laufenden Stufe (passt zu „Tag d von D“).
- Vorbereitet-Anzeige („N Tage“) zeigt die Gesamtdauer.
- Sichtbarer Text „Stufe x von y · Tag x von y“ ist im Issue aus der Konzeptrunde #209 festgelegt.

### Open Questions
- keine (Inhalte der Beispieldateien legt die Spec fest, Issue lässt sie offen).
