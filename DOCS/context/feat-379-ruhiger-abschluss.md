# Kontext: #379 Impuls-Challenge – ruhiger Abschluss am letzten Tag

## Auftrag
Am letzten Tag einer Impuls-Challenge zeigt die App einen ruhigen Abschluss, z. B. „7 von 7 Tagen – geschafft“. Herkunft: PO-Wunsch 13.11.2026 (#63), Entscheidung „beides bauen“ 27.12.2026. Bereich Gewohnheiten (ADR 0002). Keine neue Anlege-Oberfläche, kein Hinweis „von Claude“. Entwurf Heute/Entwurf in /20-analyse.

## Heutiger Stand (Code)
- `Services/ChallengeProgress.swift:13-72` ChallengeProgress (day, totalDays, lastDay, isFinished, dayList mit done/madeUp/skipped/open); `finished = todayKey > last`.
- `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:9-73` ChallengeTodayItem/State: Phase upcoming/running/closing. Abschluss (`closing`) erscheint nur am Tag NACH dem letzten Tag (Z.63-71), kennt nur `totalDays`, keine done-Zahl.
- Z.233-245: Abschluss-Satz hart verdrahtet („Die N Tage sind vorbei …“), Kennung `challengeClosingText`, kein Knopf; nicht in Localizable.xcstrings (EN fehlt).
- Am letzten Tag selbst läuft die Karte als `running` ohne Abschluss.

## Konflikt mit früheren Vorgaben
- `DOCS/specs/features/feature-155-heute-karte.md` Z.34/84/159/177: „Keine Zahl außer Tageszahl, kein Lob, keine Wertung“; Z.70: Abschluss genau einen Tag.
- ADR 0002 Z.82/102: „kein Leistungsdruck“.
→ „x von y – geschafft“ ändert die Spec-Regel; durch PO-Entscheidung vom 27.12. gedeckt, Spec 155 muss fortgeschrieben werden. In der Analyse klären: Wortlaut bei nicht erledigten Tagen (z. B. 5 von 7), ruhig ohne Wertung.

## Betroffene Stellen
App: ChallengeTodayCard.swift (Item/State/Rendering), ChallengeProgress.swift (Zählung aus dayList; Ziel-Tage aus S8 zählen als done, madeUp, Verlängerung extendedBy), Localizable.xcstrings (DE+EN).
Tests: `LeanHealthTimerTests/ChallengeTodayStateTests.swift` (testDayAfterLastDayIsClosing Z.130, testLastDayIsStillRunning); UI `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift` (testQuietClosingOneDayAfterLastDay Z.261, testNoCardTwoDaysAfterEnd Z.275) – Erwartungen ändern sich. Tests nie auf festen deutschen Text (`UITestCatalog.text`).
Vertrag/Lieferung: DOCS/vertrag/lieferformat.md, Contracts/deliveries/, Abschrift `counts.done/made_up` (openspec/specs/integrations/claude-challenge.md Z.74-79). Lieferprobe zuerst: ggf. reicht bestehende Lieferung, da Zahlen aus App-Daten stammen (zu prüfen).
Ähnliche Muster/Artefakte: DOCS/context/feat-155-heute-karte.md, feat-63-impuls-challenge.md, DOCS/artifacts/feat-63-3-challenge-fortschritt/.

## Risiken
- Zahl verfälscht bei ausgelassenen Tagen/Verlängerung/Stufen (Tag über Summe zählt als letzter Tag, ChallengeStages.swift:13).
- Sichtbarkeit: Abschluss am letzten Tag vs. Folgetag – Phasenlogik anfassen, Tests anpassen.
- Nicht geprüft: Kalender-Leiste (63-6), Tagesblatt.

## Offene Fragen für /20-analyse
1. Am letzten Tag selbst oder Folgetag (oder beide)? Ab wann gilt „geschafft“ (letzter Tag erledigt)?
2. Wortlaut bei unvollständiger Zahl; EN-Fassung.
3. Wird Spec 155 (Entscheidung Z.70/84) ersetzt oder ergänzt?
4. Zielbereich-Abgleich: Baustein „Rückmeldung am Ende“ der Gewohnheiten – echter Unterschied zum Bestehenden oder „abgedeckt“?

## Korrektur
Der Abschluss-Satz steht doch in Localizable.xcstrings (Zeile 80, DE+EN, `%lld`); die Aussage „EN fehlt“ oben gilt nicht.

## Analysis
**Ziel vor Ticket:** Bereich Gewohnheiten, Baustein „Rückmeldung/Verlauf der Karte“. Bestehend: Abschluss-Satz einen Tag nach dem letzten Tag, ohne Zahl; am letzten Tag selbst läuft nur die normale Karte. Echter Unterschied: (1) Zahl erledigter Tage („x von y“), (2) Abschluss schon am letzten Tag, sobald dieser erledigt ist. Kein Einzelfall: gilt für jede Impuls-Challenge jeder Länge/Stufe. Von Claude lieferbar: ja, ohne Änderung der Lieferung (Zahl kommt aus `ChallengeProgress.dayList`, Ziel-Tage inklusive); Lieferprobe: bestehende Beispielpaare (challenge-week.json, Ziel-Beispiel) reichen, kein neues Feld.

**Root/Ansatz:** `ChallengeTodayItem` bekommt `doneDays` (Zählung done+madeUp aus `p.dayList`). `ChallengeTodayState.items`: Phase `closing` auch am letzten Tag, wenn `isDone`; Folgetag bleibt `closing`. Rendering: Satz „%lld von %lld Tagen – geschafft“ (nur wenn alle) bzw. „%lld von %lld Tagen“ (sonst, ohne Wertung), darunter bisheriger Kalender-Hinweis. Zwei neue DE/EN-Texte in Localizable.xcstrings. Kennung `challengeClosingText` bleibt, Wert via `.testProbe` = Zählung.

**Varianten:**
| | A: letzter Tag (erledigt) + Folgetag, Zahl | B: nur Folgetag, Zahl im Satz |
|---|---|---|
| Erfüllt Issue („am letzten Tag“) | ja | nein |
| Änderungen | State + Rendering + 2 Texte | Rendering + 1 Text |
| Risiko | Phasenlogik, Tests anpassen | gering |
Empfehlung A. Alternative B kippt nichts, verfehlt aber den Wortlaut des Issues. Zu ändernde frühere Entscheidung: feature-155 Z.70/84 („Abschluss nur Folgetag, keine Zahl, kein Lob“) → per PO-Entscheidung vom 27.12. ersetzt; Spec 155 wird fortgeschrieben.

**Umfang:** ~3 App-Dateien (ChallengeTodayCard.swift, Localizable.xcstrings, Spec 155), < 60 Zeilen App-Code. Tests: Unit in ChallengeTodayStateTests (letzter Tag erledigt → closing mit 7/7; nicht erledigt → running; teilweise → x von y; Folgetag), UI-Test anpassen (testQuietClosingOneDayAfterLastDay) + neu: Abschluss am letzten Tag nach Erledigen.
Risiko: niedrig bis mittel (Phasenlogik, Stufen: letzter Tag über Summe).
