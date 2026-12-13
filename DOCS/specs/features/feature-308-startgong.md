---
entity_id: feature-308-startgong
type: feature
created: 2026-12-13
updated: 2026-12-13
status: draft
version: "1.0"
workflow: feat-308-startgong
issue: 308
epic: 160
parent: epic-160-inhaltsmodell-umbau
tags: [meditation, glocken, klang]
affected_files:
  - Meditationstimer iOS/Tabs/AtemView.swift
  - LeanHealthTimerTests/KetteMeditationUnitTests.swift
  - LeanHealthTimerUITests/KetteMeditationHilfe.swift
  - LeanHealthTimerUITests/KetteMeditationKlangUITests.swift
  - Contracts/deliveries/vertrag/zusatz-s5-startgong-runden.json
---

# Startgong: erste Glocke einer gelieferten Meditation ist der große Gong (#308)

**Von Claude lieferbar: ja.** Das Lieferformat bleibt unverändert (keine neuen Felder); Claude liefert wie bisher Stille-Abschnitte mit `bell {atStart}`, die App wählt den Klang.

## Approval

- [ ] Approved

## Purpose

Die allererste Glocke einer von Claude gelieferten Meditation (Stille-Abschnitt mit `bell {atStart}` als erster Schritt der Sitzung) soll der große Gong `gong-ende` sein, wie beim Start der offenen Meditation; mit `bell.soft` leiser (Lautstärke 0,35 wie heute bei soft). Heute klingt sie wie jede Glocke als kurzer `takt` und wirkt dadurch nicht wie ein Beginn.

## Source

- Kontext und Analyse (verbindlich, Variante C): `DOCS/context/feat-308-startgong.md`
- PO-Entscheidung 2026-12-13 (Kommentar an Issue #308): erste Glocke = Gong; Glocken bei späteren Abschnittswechseln und Intervallglocken bleiben `takt`; Lieferformat unverändert. Hebt die Festlegung aus #211 („Glocke im Abschnitt = Takt“, `feature-211-meditation-stille-glocken.md`) nur für die allererste Glocke auf; #167 (Intervallglocken) bleibt.
- Vorbild für den Klang: `Meditationstimer iOS/Tabs/MeditationTab.swift` (offene Meditation startet mit `gong-ende`).

## Ziel vor Ticket

- **Bereich:** Meditation. **Baustein:** Glocken des festen Rahmens (S4/S5 von Epic #160).
- **Was die App schon kann:** Glocken am Abschnittsanfang und als Intervall (`takt`), leise Glocke (`bell.soft`), Klangprotokoll `atem.session.liveStep` mit `bells=` und `gong=` (#235), Gong `gong-ende` als Schlussgong und in der offenen Meditation.
- **Echter Unterschied:** nur die Klangwahl der allerersten Glocke. Kein neuer Baustein, keine neue Eingabe, kein neues Feld. Es ist die Anwendung eines vorhandenen Klangs an der Stelle, an der der Nutzer den Beginn erwartet.

## Scope

### Affected Files

App-Code (zählt zum Limit 250 Zeilen):

| Datei | Change Type | Zweck | Zeilen (geschätzt) |
|---|---|---|---|
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY | `playBell(soft:first: Bool = false)`: bei `first` `gong.play(named: "gong-ende", soft:)`, sonst `takt`; `static bellSound(soft:first: Bool = false)` liefert den Klangprotokoll-Eintrag `gong-ende:soft` bzw. `gong-ende:normal` für die erste Glocke, sonst `takt:soft` bzw. `takt:normal`; `startFirstStep()` ruft mit `first: true` | ca. 10 |

Tests und Beispiele (zählen nicht zum Limit, werden voll geprüft):

| Datei | Change Type | Zweck | Zeilen (geschätzt) |
|---|---|---|---|
| `LeanHealthTimerTests/KetteMeditationUnitTests.swift` | MODIFY | `bellSound(first:)`-Fälle, bestehende Erwartung `takt:*` bleibt für `first: false` | ca. 20 |
| `LeanHealthTimerUITests/KetteMeditationHilfe.swift` | MODIFY | `expectedStartBells`/`expectedAllBells`: nur die erste Glocke der Sitzung `gong-ende:*`, alle anderen `takt:*` | ca. 25 |
| `LeanHealthTimerUITests/KetteMeditationKlangUITests.swift` | MODIFY | neuer Klang-Test für die Lieferprobe, bestehende Beispiele an neue Erwartung | ca. 50 |
| `Contracts/deliveries/vertrag/zusatz-s5-startgong-runden.json` plus `Contracts/deliveries/valid/breath-startgong-runden.json` mit demselben Inhalt (wie bei den Nachbarn `breath-leitsatz-tag.json`, `breath-sitzen-ausklang.json`) | CREATE | Lieferprobe: neues Beispielpaar (Basis und Variante nach dem Schema der Nachbarn, z. B. `zusatz-s5-leitsatz-tag.json`) | ca. 90 |

Dokumentation (zählt nicht):

| Datei | Change Type | Zweck |
|---|---|---|
| `DOCS/vertrag/lieferformat.md` (ca. Z. 84) | MODIFY | Satz ergänzen: die allererste Glocke der Sitzung ist der große Gong (mit `bell.soft` leiser), alle weiteren Glocken `takt`; Format bleibt |
| `DOCS/vertrag/wirkungstabelle.md` (Zeilen `bell.atStart`, `bell.soft`) | MODIFY | Test-Verweise um den neuen Klang-Test ergänzen, Stand bleibt `belegt` |

Gesamt App-Code ca. 10 Zeilen, eine Datei; Grenzen (4 bis 5 Dateien, 250 Zeilen) sind eingehalten.

## Lieferprobe zuerst

Erster roter Test ist die Lieferung mit einem Inhalt, den es vorher nie gab: ein Beispielpaar mit `rounds` an der Folge, erstem Abschnitt Stille mit `bell {atStart, soft}` und zweitem Abschnitt Stille mit `bell {atStart}`; kurze Sekunden (z. B. 6 s und 6 s, `rounds` 2), höchstens 30 ausgerollte Abschnitte, Schlussgong an. Eingespeist per `uitest-claude-apply` (`UITEST_CLAUDE_DELIVERY`), gelesen über das Klangprotokoll `atem.session.liveStep` (`bells=` und `|gong=`). Erwartung des Klangprotokolls: `gong-ende:soft` (erste Glocke), danach `takt:normal` (zweiter Abschnitt Runde 1), `takt:soft` (Abschnitt 0 in Runde 2, Folgerunde, kein „ganz am Anfang“), `takt:normal`; `gong=1` (nur der Schlussgong). Bestehende Paare bleiben gültig und werden nur in der Erwartung angepasst.

## Expected Behavior

- **Input:** Gelieferte Meditation, deren erster Schritt der Sitzung eine Anfangsglocke ist (Stille-Abschnitt mit `bell {atStart}` ganz am Anfang).
- **Output:** Die erste Glocke spielt `gong-ende`; mit `bell.soft` mit Lautstärke 0,35. Das Klangprotokoll führt sie als `gong-ende:soft` bzw. `gong-ende:normal`.
- **Unverändert `takt`:** Glocken bei späteren Abschnittswechseln, Anfangsglocke des Abschnitts 0 in Folgerunden (`rounds`, Runde 2 und mehr), Intervallglocken (`everyMinutes`), eine Anfangsglocke, die erst im zweiten Abschnitt steht (erster Abschnitt Atem, z. B. `zusatz-s4-sitzen-ausklang`), eine zweite Anfangsglocke nach Stille und Atem (z. B. `zusatz-s5-leitsatz-tag`).
- **Side effects:** keine. Schlussgong-Prüfwert `gong=` zählt weiterhin nur Schlussgongs; der Startgong erhöht ihn nicht. Abbruch der Sitzung stoppt einen laufenden Gong wie jeden Ton über `stopAll`.

## Known Limitations

- Der Gong ist etwa 6 s lang und klingt in die Stille hinein. Das ist gewollt (es gibt in dieser Lage keinen anderen Ton), und zugleich beginnt die Stille, ohne auf das Ausklingen zu warten.
- Eine Meditation, die mit Atem beginnt, hat keine Anfangsgong-Wirkung; ihre erste Glocke (falls vorhanden) kommt erst im zweiten Abschnitt und bleibt `takt`.
- Eigene Atemübungen kennen keine Glocken; sie sind nicht betroffen.

## Risiken und Alternativen

**Risiken** (niedrig):

- Gong überdeckt den Beginn der Stille bzw. den ersten Ton: unkritisch, da dort nichts anderes klingt.
- Beim Abbruch (Beenden) darf der Gong nicht weiterklingen: `stopAll` stoppt ihn; Test beendet die Sitzung während des Gongs nur über das Klangprotokoll, kein Ton wird gemessen.
- `gong=` darf nicht steigen: eigener Test an der Lieferprobe (AC-4).
- Folgerunden dürfen nicht doppelt gongen: Abschnitt 0 in Runde 2 läuft über `advance()` und bleibt `takt` (AC-3).

**Alternativen** (verworfen):

- **Variante A:** nur die App-Änderung (ca. 10 Zeilen) ohne Testerwartungen und ohne Lieferprobe: bricht bestehende Klang-Tests und widerspricht der Projektregel „Lieferprobe zuerst“.
- **Variante B:** A plus angepasste Testerwartungen (ca. 40 Zeilen), aber ohne Beleg für Folgerunden und Soft-Fall.
- **Variante D:** eigener Startgong-Pfad außerhalb von `playBell` (ca. 60 Zeilen): zweite Protokollstelle, kein Vorteil.
- **Gong bei jedem Abschnittsanfang:** würde die Intervallglocken-Entscheidung #167 und die Takt-Festlegung #211 kippen; verworfen, weil der Gong nur den Beginn der Sitzung markieren soll.
- Gewählt: **Variante C** (App-Änderung, Testerwartungen, Lieferprobe mit Runden, Doku; ca. 120 bis 160 Zeilen inkl. Tests).

## Test Plan

UI-Tests nur über `Scripts/run-uitests.sh Klasse/Methode`, schwere Läufe über `Scripts/mit-sperren.sh`; ein Lauf zählt nur mit `Executed N tests`, N >= 1. Keine Geräte, kein fester Text in UI-Tests (Kennungen, `UITestCatalog`). Reihenfolge: Lieferprobe zuerst, alle Tests vor der Umsetzung (rot).

- [ ] **1. Lieferprobe** (AC-1 bis AC-4), `KetteMeditationKlangUITests/testStartgongErsteGlockeUndFolgerunden` (neu): Beispielpaar `zusatz-s5-startgong-runden` einspeisen, Sitzung starten und zu Ende laufen lassen, `atem.session.liveStep` lesen. Erster roter Test.
- [ ] **2. Unit** (AC-5), `KetteMeditationUnitTests/testBellSoundErsteGlocke` (neu): `bellSound(soft:first:)` für alle vier Fälle; bestehender Test `bellSound` (`takt:*`) bleibt grün.
- [ ] **3. Bestehende Beispiele** (AC-6), `KetteMeditationKlangUITests` für `s4-zazen-25`, `s5-koerperreise-am-abend` (soft), `zusatz-s4-stille-kurz`, `zusatz-s5-leitsatz-tag`, `zusatz-s4-sitzen-ausklang` mit angepasster Erwartung aus `KetteMeditationHilfe.swift`.
- [ ] **4. Vertrag und Prüfskripte** (AC-7): `Scripts/test-vertrag.sh`, `Tests/release/test-wirkungstabelle.sh`, `Tests/release/test-229-6-paare.sh` Exit 0.
- [ ] **5. Durchspielen im Simulator** (DoD): App im Simulator mit der Lieferprobe starten und den Ablauf als Nutzer durchspielen.

## Acceptance Criteria

- **AC-1:** Given die Lieferprobe `zusatz-s5-startgong-runden` (erster Abschnitt Stille mit `bell {atStart, soft}`) / When die Meditation gestartet und zu Ende gespielt wird / Then beginnt `bells=` im Klangprotokoll `atem.session.liveStep` mit `gong-ende:soft` und enthält diesen Eintrag genau einmal.
  - Test: `LeanHealthTimerUITests/KetteMeditationKlangUITests.swift::testStartgongErsteGlockeUndFolgerunden`
- **AC-2:** Given dieselbe Lieferprobe (zweiter Abschnitt Stille mit `bell {atStart}`) / When die Sitzung läuft / Then ist die Anfangsglocke des zweiten Abschnitts `takt:normal` und kein weiterer Eintrag der Sitzung ist `gong-ende:*`.
  - Test: `LeanHealthTimerUITests/KetteMeditationKlangUITests.swift::testStartgongErsteGlockeUndFolgerunden`
- **AC-3:** Given dieselbe Lieferprobe mit `rounds` 2 / When Runde 2 beginnt (Abschnitt 0 mit Anfangsglocke) / Then ist diese Glocke `takt:soft` und nicht `gong-ende:*`; auch Intervallglocken bleiben `takt`.
  - Test: `LeanHealthTimerUITests/KetteMeditationKlangUITests.swift::testStartgongErsteGlockeUndFolgerunden`
- **AC-4:** Given dieselbe Sitzung / When sie am Ende den Schlussgong spielt / Then steht am Ende des Wertes `|gong=1`, der Startgong hat `gong=` nicht erhöht.
  - Test: `LeanHealthTimerUITests/KetteMeditationKlangUITests.swift::testStartgongErsteGlockeUndFolgerunden`
- **AC-5:** Given die Funktion `AtemView.bellSound(soft:first:)` / When sie mit allen Kombinationen aufgerufen wird / Then liefert sie `gong-ende:soft`, `gong-ende:normal` für `first: true` und `takt:soft`, `takt:normal` für `first: false` (Standard).
  - Test: `LeanHealthTimerTests/KetteMeditationUnitTests.swift::testBellSoundErsteGlocke`
- **AC-6:** Given die bestehenden Beispiele `s4-zazen-25`, `s5-koerperreise-am-abend`, `zusatz-s4-stille-kurz`, `zusatz-s5-leitsatz-tag`, `zusatz-s4-sitzen-ausklang` / When sie im Klang-UI-Test laufen / Then ist die erste Glocke ganz am Anfang `gong-ende:*` (bei `s5-koerperreise-am-abend` `gong-ende:soft`), die zweite Anfangsglocke bei `zusatz-s5-leitsatz-tag` und die erste Glocke im zweiten Abschnitt bei `zusatz-s4-sitzen-ausklang` bleiben `takt:*`.
  - Test: `LeanHealthTimerUITests/KetteMeditationKlangUITests.swift` (bestehende Methoden, Erwartung über `KetteMeditationHilfe.expectedStartBells`/`expectedAllBells`)
- **AC-7:** Given der Änderungssatz / When `Scripts/test-vertrag.sh`, `Tests/release/test-wirkungstabelle.sh` und `Tests/release/test-229-6-paare.sh` laufen / Then enden alle mit Exit 0, `lieferformat.md` nennt den Startgong und das Lieferformat hat keine neuen Felder.
  - Test: `Scripts/test-vertrag.sh`, `Tests/release/test-wirkungstabelle.sh`, `Tests/release/test-229-6-paare.sh`

## Definition of Done

Fertig ist diese Änderung, wenn:

- [ ] Jede Acceptance Criterion oben durch einen automatischen Test belegt ist (Protokolle mit `Executed N tests`, N >= 1)
- [ ] Eine gelieferte Meditation im Simulator mit dem großen Gong beginnt (im Klangprotokoll nachgewiesen), Folgerunden und spätere Abschnitte bleiben `takt`
- [ ] Keine bestehende Funktion ist dabei kaputtgegangen (Unit-Suite, Klang- und Atem-UI-Tests, Vertragsskripte grün); App-Code höchstens 250 Zeilen

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue (Bezug ADR 0002)
- **Rationale:** Klangwahl im Abspieler ohne neues Modell und ohne Formatänderung; die Entscheidung steht im PO-Kommentar von #308 und überschreibt für die erste Glocke nur die Festlegung in Spec #211.

## Changelog

- 2026-12-13: Initial spec created (Workflow feat-308-startgong, Issue #308)
