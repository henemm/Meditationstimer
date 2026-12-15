---
entity_id: fix-286-stufenplan-breite
type: bugfix
created: 2026-12-15
updated: 2026-12-15
status: draft
version: "1.0"
workflow: fix-286-stufenplan-breite
issue: 286
risk: low
affected_files:
  - Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
  - LeanHealthTimerUITests/ChallengeBreiteUITests.swift
---

# Lange Stufenpläne passen auf „Heute“ in den Bildschirm (#286)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Läuft auf „Heute“ ein Plan mit vielen Tagen, setzt die Karte alle Tagespunkte in eine einzige Zeile. Ab 25 Tagen (iPhone 17 Pro) wird diese Zeile breiter als der Bildschirm, die ganze Seite wird mit ihr breiter und ist links und rechts abgeschnitten. Künftig brechen die Punkte um: Die Karte bleibt so breit wie der Bildschirm es zulässt, die Seite rollt nur senkrecht.

**Von Claude lieferbar: ja.** Pläne bis 90 Tage nimmt die App schon an; es ändert sich nur ihre Darstellung. Lieferformat und Dienst bleiben unverändert.

## Source

- **File:** `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift`
- **Identifier:** `ChallengeTodayCard.runningBody`, Punktereihe mit der Kennung `challengeDots` (Zeilen 389–397)

## Ursache

`runningBody` zeichnet je Tag einen Punkt von 8 pt mit 6 pt Abstand in einem `HStack` ohne Umbruch. Breite = 14·n − 6 pt. In der Karte stehen auf dem iPhone 17 Pro 338 pt bereit, das reicht für 24 Punkte; 30 Tage brauchen 414 pt, 90 Tage 1254 pt. Die Überbreite wandert über die Karte in die `ScrollView` von `TrackerTab`. Bestand seit #155.

## PO-Entscheidung

2026-12-15 (Kommentar am Issue): **Variante A, mehrere Zeilen**, Punkte so groß wie bisher, 15 Tage je Zeile. Verworfen: Variante B (eine Zeile, Punkte schrumpfen), weil einzelne Tage bei 90 Tagen kaum zu erkennen sind. Kein neuer sichtbarer Text. Keine ADR betroffen.

Entwurf: `DOCS/artifacts/fix-286-stufenplan-breite/entwurf.html`, Bilder im Issue.

## Scope

| Datei | Änderung | Zeilen (geschätzt) |
|-------|----------|--------------------|
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: Punkte in einer Zeile, sonst in Zeilen zu 15 | ±25 |
| `LeanHealthTimerUITests/ChallengeBreiteUITests.swift` | CREATE: UI-Tests mit gelieferten Plänen | ~130 (Test) |

## Dependencies

| Entity | Typ | Zweck |
|--------|-----|-------|
| `ChallengeTodayItem.dots` | Bestand, unverändert | liefert je Tag einen Punkt; bei Stufen nur die Tage der laufenden Stufe |
| `KetteUITestCase`, `ChainDelivery` | Testhelfer, unverändert | speisen ein Beispielpaar ein und öffnen „Heute“ |
| `Contracts/deliveries/vertrag/zusatz-s8-noalc.json` | Beispielpaar, unverändert | gelieferter Plan mit 30 Tagen in einer Stufe |
| henemm-infra#725 | Voraussetzung der Testphase | `xcodebuild -checkFirstLaunchStatus` muss 0 liefern |

## Implementation Details

1. `ViewThatFits(in: .horizontal)` mit zwei Kandidaten: zuerst die heutige eine Zeile (unverändert: Punkt 8 pt, Abstand 6 pt), danach linksbündige Zeilen zu je 15 Punkten, Zeilenabstand ebenfalls 6 pt. Die letzte Zeile darf kürzer sein.
2. Die Farbe eines Punktes (erledigt grün, heute blau, sonst grau) entsteht an genau einer Stelle, die beide Kandidaten nutzen.
3. Kennung `challengeDots`, zusammengefasste Bedienungshilfe, `.testProbe(…)` und `.probeOnly()` bleiben genau einmal im Quelltext und sitzen außen um `ViewThatFits`. Der Prüfwert bleibt ein Zeichen je Tag (`x`, `o`, `-`) in Tagesreihenfolge, ohne Zeilentrenner.

Die Wochenpunkte (`weekRow`, sieben Punkte), `TrackerTab` und die Berechnung der Punkte werden nicht angefasst.

## Expected Behavior

- **Input:** laufender Plan mit n Tagen in der laufenden Stufe (1 bis 90).
- **Output:** eine Zeile, solange sie in die Karte passt; sonst ⌈n/15⌉ Zeilen (30 Tage: 2, 90 Tage: 6).
- **Side effects:** Die Karte wird bei langen Plänen höher. Keine Änderung an Daten, Berechtigungen, gespeicherten Einstellungen oder Texten.

## Acceptance Criteria

- **AC-1:** Given ein von Claude gelieferter Plan mit 30 Tagen in einer Stufe läuft / When Henning „Heute“ öffnet / Then liegen die Karte, ihr Titel, die Punkte und das Menü „…“ vollständig innerhalb der Bildschirmbreite.
  - Test: UI-Test speist das Paar `zusatz-s8-noalc` ein und vergleicht die Rahmen der Elemente mit dem Fensterrahmen; vor dem Fix rot.
- **AC-2:** Given derselbe 30-Tage-Plan ist auf „Heute“ zu sehen / When Henning die Seite nach links und nach rechts wischt / Then bleibt die Karte seitlich an derselben Stelle, die Seite rollt nur senkrecht.
  - Test: UI-Test wischt auf der Seite waagerecht und vergleicht die linke Kante der Karte vor und nach dem Wischen; Gegenprobe: derselbe Zug senkrecht bewegt die Karte. Schon vor dem Fix grün (siehe Befund des roten Laufs).
- **AC-3:** Given ein gelieferter Plan mit 90 Tagen in einer Stufe, dem längsten erlaubten, läuft / When Henning „Heute“ öffnet / Then liegt die Karte vollständig innerhalb der Bildschirmbreite und die Punkte stehen in sechs Zeilen zu 15.
  - Test: UI-Test mit demselben Paar, dessen Stufe auf 90 Tage gesetzt ist; prüft Rahmen und Maße der Punktegruppe (204 × 78 pt, Toleranz 1 pt); vor dem Fix rot.
- **AC-4:** Given ein Plan, dessen Punkte in eine Zeile passen (7 Tage, sowie 24 Tage auf dem iPhone 17 Pro) / When Henning „Heute“ öffnet / Then stehen die Punkte wie bisher in genau einer Zeile mit unveränderter Größe und unverändertem Abstand.
  - Test: UI-Test prüft die Maße der Punktegruppe (7 Tage: 92 × 8 pt, 24 Tage: 330 × 8 pt, Toleranz 1 pt); vor und nach dem Fix grün (Schutz des Bestands).
- **AC-5:** Given ein Plan mit 25 Tagen, dem ersten, der auf dem iPhone 17 Pro nicht mehr in eine Zeile passt / When Henning „Heute“ öffnet / Then stehen die Punkte in zwei Zeilen (15 und 10) und die Karte bleibt in der Bildschirmbreite.
  - Test: UI-Test prüft die Maße der Punktegruppe (204 × 22 pt, Toleranz 1 pt) und den Rahmen der Karte; vor dem Fix rot.
- **AC-6:** Given ein Plan mit umgebrochenen Punkten, gestartet vor einigen Tagen / When die Karte angezeigt wird / Then steht jeder Tag genau einmal und in der richtigen Reihenfolge, mit denselben Zuständen (erledigt, heute, offen) wie bisher.
  - Test: Prüfwert `challengeDots` hat 30 Zeichen mit `o` am heutigen Tag; die bestehenden Tests `KetteZielStufeUITests` und `TestProbeTests` bleiben unverändert grün.

## Test Plan

Neue Klasse `LeanHealthTimerUITests/ChallengeBreiteUITests.swift` (erbt von `KetteUITestCase`), eigener Simulator, Start über die Lieferung, Suche nur über Kennungen, kein fester Text. Pläne mit 7, 24, 25 und 90 Tagen entstehen aus dem Paar `zusatz-s8-noalc`, indem nur `days` der Stufe ersetzt wird.

| Test | AC | vor dem Fix |
|------|----|-------------|
| 30 Tage: Karte und Inhalte im Bildschirm | AC-1 | rot |
| 30 Tage: waagerechtes Wischen verschiebt nichts | AC-2 | grün (Bestand) |
| 90 Tage: im Bildschirm, sechs Zeilen | AC-3 | rot |
| 7 und 24 Tage: eine Zeile, Maße wie bisher | AC-4 | grün (Bestand) |
| 25 Tage: zwei Zeilen, im Bildschirm | AC-5 | rot |
| 30 Tage: Prüfwert je Tag unverändert | AC-6 | grün (Bestand) |

Läufe nur über `Scripts/mit-sperren.sh`, mit `UITEST_NO_RETRY=1`; gültig nur mit `Executed N tests`, N ≥ 1. Danach `KetteZielStufeUITests`, `ChallengeStufenUITests` und die Unit-Tests als Rückfallprüfung.

**Befund des roten Laufs (2026-12-15):** 30 Tage: Karte von -22 bis 424 pt bei 402 pt Fensterbreite, 90 Tage: von -442 bis 844 pt. Die Seite ist also mittig zu breit und auf beiden Seiten abgeschnitten, rollt im Simulator aber nicht seitlich. Die Angabe „lässt sich seitlich verschieben“ im Issue stammt aus einem Standbild; AC-2 bleibt als Schutz.

## Definition of Done

- [ ] Alle Tests aus dem Test Plan grün, die drei roten vorher nachweislich rot.
- [ ] Bestehende Unit-Tests, `KetteZielStufeUITests` und `ChallengeStufenUITests` grün.
- [ ] Ablauf im Simulator mit dem ausgelieferten Stand durchgespielt, Bilder mit 30 und 90 Tagen (hell und dunkel) entsprechen Entwurf A.
- [ ] Belegkommentar am Issue, Issue geschlossen.

## Nicht Teil dieser Änderung

- Breite der Stufen-Knöpfe in `TrackerRow.swift` (eigenes Thema, kein Befund).
- Andere Darstellung langer Pläne (Balken, Wochenraster), neue Texte, neue Felder im Lieferformat.

## Known Limitations

- Die Grenze zwischen einer und mehreren Zeilen hängt von der Bildschirmbreite ab: Schmalere iPhones brechen früher um, auf breiteren Bildschirmen stehen mehr Tage in einer Zeile. Die Zahlen in AC-4 und AC-5 gelten für das iPhone 17 Pro.

## Changelog

- 2026-12-15: Erwartung zu AC-2 nach dem roten Lauf berichtigt (schon vor dem Fix grün); Anforderungen unverändert.
- 2026-12-15: Erste Fassung (#286).
