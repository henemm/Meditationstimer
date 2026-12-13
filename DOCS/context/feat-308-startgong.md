# Context: feat-308-startgong (#308)

## Auftrag

PO-Entscheidung 2026-12-13 (Kommentar an #308): Die allererste Glocke einer von Claude gelieferten Meditation
ist der große Gong (`gong-ende`) wie beim Start der offenen Meditation; mit `bell.soft` leiser. Glocken beim
Wechsel in spätere Abschnitte und Intervallglocken bleiben `takt`. Lieferformat unverändert. Hebt die
Festlegung aus #211 („Glocke im Abschnitt = Takt“) nur für die allererste Glocke auf; #167 bleibt.

Einordnung (Ziel vor Ticket): Bereich Meditation, Baustein „Glocken“ des festen Rahmens (S4/S5 von Epic #160).
Kein neuer Baustein, sondern Klangwahl im Abspieler.

## Betroffene Stellen

- `Meditationstimer iOS/Tabs/AtemView.swift`
  - `startFirstStep()` (~Z. 650): spielt die Anfangsglocke über `playBell(soft:)`, Ursache des Befunds.
  - `playBell(soft:)` (~Z. 643): immer `gong.play(named: "takt", soft:)`, schreibt `bellProbe` (Klangprotokoll #235).
  - `advance()` (~Z. 1055): Glocken bei Abschnittswechsel und Intervall, bleiben `takt`.
  - `static bellSound(soft:)` (~Z. 199): Eintrag im Klangprotokoll `takt:soft|takt:normal`.
  - Lokaler Player `play(named:soft:)` (~Z. 338): Lautstärke 0,35 bei `soft` — für `gong-ende` schon nutzbar.
- `Meditationstimer iOS/Tabs/MeditationTab.swift:488/554`: offene Meditation startet/endet mit `gong-ende` (Vorbild).
- `Meditationstimer iOS/Models/FlowSpec.swift:91`: Stille-Abschnitt mit `bellAtStart` → erster Schritt `bell`.

## Tests heute

- Unit: `LeanHealthTimerTests/KetteMeditationUnitTests.swift:306` (`bellSound` → `takt:*`).
- UI: `LeanHealthTimerUITests/KetteMeditationKlangUITests.swift` (Klangprotokoll `bells=`), Helfer
  `KetteMeditationHilfe.swift` `expectedStartBells`/`expectedAllBells` — erwarten heute für jede Anfangsglocke `takt:*`.
  Diese Erwartungen ändern sich für die allererste Glocke.

## Beispielpaare (Contracts/deliveries/vertrag/)

- Erste Glocke ganz am Anfang: `s4-zazen-25`, `s5-koerperreise-am-abend` (soft), `zusatz-s4-stille-kurz`,
  `zusatz-s5-leitsatz-tag` (Stille → Atem → Stille mit Anfangsglocke: zweite bleibt `takt`).
- Erster Abschnitt Atem, Glocke erst im zweiten Abschnitt: `zusatz-s4-sitzen-ausklang` → bleibt `takt`.

## Doku

- Vertrag `DOCS/vertrag/lieferformat.md:84` beschreibt „In der App: die leise Glocke ist `takt` …“ → Satz zur
  Anfangsglocke ergänzen (Format bleibt).
- Spec #211 `docs/specs/features/feature-211-meditation-stille-glocken.md` (Festlegung Takt).

## Risiken

- Sitzung mit Folge-Runden: Abschnitt 0 in Runde 2 ist kein „ganz am Anfang“ → `takt` (läuft über `advance()`).
- Gong ist ~6 s lang und klingt in die Stille hinein; parallel zum ersten Ton ist unkritisch (Stille).
- Schlussgong-Prüfwert `gong=` zählt nur Schlussgongs; der Startgong darf ihn nicht erhöhen.

## Analysis

**Art:** Feature (Klangwahl im Abspieler, PO-Entscheidung #308). Von Claude lieferbar: ja, Lieferformat unverändert.

**Ziel vor Ticket:** Bereich Meditation, Baustein „Glocken“ (S4/S5, Epic #160). Die App kann Glocken bereits; der echte
Unterschied ist nur der Klang der allerersten Glocke (gewohnter Startgong statt `takt`). Kein neuer Baustein.

**Root Cause des Befunds:** `AtemView.startFirstStep()` spielt die Anfangsglocke über `playBell(soft:)`, das immer
`takt` spielt (Festlegung #211). Einziger Weg: `startFirstStep` wird nur von `beginSessionAfterCountdown` gerufen;
spätere Glocken (Abschnittswechsel, Folgerunden, Intervall) laufen über die `playBell`-Closure in `advance()`.
Eigene Atemübungen haben keine `bell`-Schritte (Glocken entstehen nur aus `FlowSpec.silence`, `FlowSpec.swift:91`).

**Ansatz (Variante C, empfohlen):**
- App: `playBell(soft:first: Bool = false)` → bei `first` `gong.play(named: "gong-ende", soft:)` (Lautstärke 0,35 über
  `volume(soft:)`), sonst `takt`. `static bellSound(soft:first: Bool = false)` → `gong-ende:soft|gong-ende:normal`.
  `startFirstStep()` ruft mit `first: true`. ca. 10 Zeilen App-Code.
- Lieferprobe zuerst: neues Beispiel in `Contracts/deliveries/vertrag/` mit `rounds` an der Folge (Runde 2 beginnt
  wieder mit Anfangsglocke → muss `takt` bleiben), erster Abschnitt Stille `bell {atStart, soft}`, zweiter Abschnitt
  Stille mit `atStart`; kurze Sekunden, ≤ 30 ausgerollte Abschnitte.
- Tests: Unit `bellSound(first:)`; UI-Helfer `expectedAllBells`/`expectedStartBells` → nur erste Glocke der Sitzung
  `gong-ende:*`; Klang-UI-Test für die neue Lieferprobe (Klangprotokoll `bells=`, `gong=` unverändert).
- Doku: Vertrag `lieferformat.md:84` um Satz zur Anfangsglocke (Format bleibt), Wirkungstabelle-Zeilen zu `bell.atStart`
  / `bell.soft`; Prüfskripte `Scripts/test-vertrag.sh`, `Tests/release/test-wirkungstabelle.sh`,
  `Tests/release/test-229-6-paare.sh` mitlaufen lassen.

**Varianten:** A nur App (~10 Z.), B + Testerwartungen (~40), C + Lieferprobe mit Runden, Doku (~120–160 inkl. Tests),
D eigener Startgong-Pfad außerhalb `playBell` (~60, doppelte Protokollstelle, kein Vorteil). Alternative zur
PO-Entscheidung (kippt #308-Entscheid): Gong bei jedem Abschnittsanfang – verworfen wegen #167.

**Risiken:** Gong (~6 s) klingt in die Stille hinein (gewollt); Abbruch stoppt ihn per `stopAll` (gewollt);
`gong=` zählt nur Schlussgong (`endSession`), bleibt unberührt — UI-Test prüft das. Risiko: niedrig.
