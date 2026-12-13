# Adversary Dialog — feat-308-startgong
Spec: DOCS/specs/features/feature-308-startgong.md
Datum: 2026-12-13 22:42

## Checkliste
- [x] **Input:** Gelieferte Meditation, deren erster Schritt der Sitzung eine Anfangsglocke ist (Stille-Abschnitt mit `bell {atStart}` ganz am Anfang).
- [x] **Output:** Die erste Glocke spielt `gong-ende`; mit `bell.soft` mit Lautstärke 0,35. Das Klangprotokoll führt sie als `gong-ende:soft` bzw. `gong-ende:normal`.
- [x] **Unverändert `takt`:** Glocken bei späteren Abschnittswechseln, Anfangsglocke des Abschnitts 0 in Folgerunden (`rounds`, Runde 2 und mehr), Intervallglocken (`everyMinutes`), eine Anfangsglocke, die erst im zweiten Abschnitt steht (erster Abschnitt Atem, z. B. `zusatz-s4-sitzen-ausklang`), eine zweite Anfangsglocke nach Stille und Atem (z. B. `zusatz-s5-leitsatz-tag`).
- [x] **Side effects:** keine. Schlussgong-Prüfwert `gong=` zählt weiterhin nur Schlussgongs; der Startgong erhöht ihn nicht. Abbruch der Sitzung stoppt einen laufenden Gong wie jeden Ton über `stopAll`.
- [x] **AC-1:** Given die Lieferprobe `zusatz-s5-startgong-runden` (erster Abschnitt Stille mit `bell {atStart, soft}`) / When die Meditation gestartet und zu Ende gespielt wird / Then beginnt `bells=` im Klangprotokoll `atem.session.liveStep` mit `gong-ende:soft` und enthält diesen Eintrag genau einmal.
- [x] **AC-2:** Given dieselbe Lieferprobe (zweiter Abschnitt Stille mit `bell {atStart}`) / When die Sitzung läuft / Then ist die Anfangsglocke des zweiten Abschnitts `takt:normal` und kein weiterer Eintrag der Sitzung ist `gong-ende:*`.
- [x] **AC-3:** Given dieselbe Lieferprobe mit `rounds` 2 / When Runde 2 beginnt (Abschnitt 0 mit Anfangsglocke) / Then ist diese Glocke `takt:soft` und nicht `gong-ende:*`; auch Intervallglocken bleiben `takt`.
- [x] **AC-4:** Given dieselbe Sitzung / When sie am Ende den Schlussgong spielt / Then steht am Ende des Wertes `|gong=1`, der Startgong hat `gong=` nicht erhöht.
- [x] **AC-5:** Given die Funktion `AtemView.bellSound(soft:first:)` / When sie mit allen Kombinationen aufgerufen wird / Then liefert sie `gong-ende:soft`, `gong-ende:normal` für `first: true` und `takt:soft`, `takt:normal` für `first: false` (Standard).
- [x] **AC-6:** Given die bestehenden Beispiele `s4-zazen-25`, `s5-koerperreise-am-abend`, `zusatz-s4-stille-kurz`, `zusatz-s5-leitsatz-tag`, `zusatz-s4-sitzen-ausklang` / When sie im Klang-UI-Test laufen / Then ist die erste Glocke ganz am Anfang `gong-ende:*` (bei `s5-koerperreise-am-abend` `gong-ende:soft`), die zweite Anfangsglocke bei `zusatz-s5-leitsatz-tag` und die erste Glocke im zweiten Abschnitt bei `zusatz-s4-sitzen-ausklang` bleiben `takt:*`.
- [x] **AC-7:** Given der Änderungssatz / When `Scripts/test-vertrag.sh`, `Tests/release/test-wirkungstabelle.sh` und `Tests/release/test-229-6-paare.sh` laufen / Then enden alle mit Exit 0, `lieferformat.md` nennt den Startgong und das Lieferformat hat keine neuen Felder.

## Dialog

### Runde 1
**Adversary:** Diff gegen 27b433ab gelesen (AtemView.swift +9/-8). Alle Aufrufwege von playBell gesucht: nur 3 Stellen. startFirstStep (first: true), advance() ueber Closure `{ playBell(soft: $0) }` (first false, deckt Abschnittswechsel, Folgerunden, Intervallglocken, weil alle als Schritt `.bell` laufen) und die Closure selbst. Pause/Fortsetzen, Neustart, Sperrbildschirm rufen startFirstStep nicht; beginSessionAfterCountdown wird nur aus dem direkten Start oder dem Countdown-onComplete gerufen (exklusiv). Zweiter Abschnitt/Atem-Start: startFirstStep spielt first nur wenn Schritt 0 eine Glocke ist. gong-ende laeuft ueber dieselbe GongPlayer-Instanz `gong`, die endSession bei Abbruch per stopAll stoppt. gong= wird nur in endSession gesetzt, Startgong beruehrt es nicht. Lautstaerke: GongPlayer.volume(soft:) = 0,35 bei soft, play(named:soft:) uebergibt soft fuer beide Namen. gong-ende.caf liegt im Bundle. Lieferpaar zusatz-s5-startgong-runden.json: rounds 2, 6 s + 6 s, soft nur im ersten Abschnitt; valid-Kopie hat (wie die Nachbarn) anderes Raster.
**Implementierer:** (nicht beteiligt)

### Runde 2
**Adversary:** Gezielte Nachpruefung der Zweifel. (a) Doppeltes first:true: nur ein Aufruf mit first im gesamten Code, startFirstStep einmal je Sitzung; Folgerunde (Abschnitt 0, Runde 2) laeuft ueber advance() -> takt. (b) Abbruch waehrend des ca. 6 s langen Gongs: stopAll im manual-Zweig, gleiche Instanz. Ein natuerliches Ende kurz nach dem Startgong ist bei Sitzungen unter 6 s theoretisch moeglich (Schlussgong ueberlagert), vom Format ausgeschlossen (Mindestdauer). (c) AC-6: Klang-UI-Tests nennen nur s4-zazen-25, s5-koerperreise-am-abend, zusatz-s4-stille-kurz (und gehmeditation); zusatz-s5-leitsatz-tag und zusatz-s4-sitzen-ausklang kommen in KetteMeditationKlangUITests nicht vor, ihre `takt`-Erwartung ist nicht per Klangprotokoll belegt (Code ist richtig, Testluecke, siehe F001). (d) Laufe: test-vertrag.sh, test-wirkungstabelle.sh, test-229-6-paare.sh Exit 0; UI-Klasse KetteMeditationKlangUITests alle 7 Tests passed ("ALLE TESTS BESTANDEN"), darunter testStartgongErsteGlockeUndFolgerunden.
**Implementierer:** (nicht beteiligt)

## Befunde

Finding:
  ID: F001
  Severity: LOW
  Category: spec_violation
  Code reference: LeanHealthTimerUITests/KetteMeditationKlangUITests.swift:178
  Description: Die Klang-UI-Tests decken zusatz-s5-leitsatz-tag und zusatz-s4-sitzen-ausklang nicht ab (Datei nennt nur s4-zazen-25, s5-koerperreise-am-abend, zusatz-s4-stille-kurz, zusatz-s4-gehmeditation, die Lieferprobe).
  Spec requirement: AC-6 - die fuenf Beispiele laufen im Klang-UI-Test, zweite Anfangsglocke (leitsatz-tag) und erste Glocke im zweiten Abschnitt (sitzen-ausklang) bleiben takt.
  Conflict: Die Verhaltensbehauptung ist fuer diese zwei Faelle nur durch Codelesen (startFirstStep, AtemView.swift:654-657), nicht durch Test belegt; die Lieferprobe belegt takt im zweiten Abschnitt, aber nicht den Fall Atem als erster Abschnitt.
  Remediation: Test mit Paaren leitsatz-tag und sitzen-ausklang ergaenzen (erste Glocke bzw. Gesamtfolge gegen expectedAllBells).

## Bestaetigungen

Confirmation:
  AC: AC-1, AC-4, Output
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:657
  Evidence: startFirstStep ruft playBell(first: true); Zeile 645 spielt gong-ende mit soft-Lautstaerke 0,35 (Zeile 335-337), Protokoll Zeile 200-201; Test testStartgongErsteGlockeUndFolgerunden passed, gong=1.
  Status: CONFIRMED

Confirmation:
  AC: AC-2, AC-3, Unveraendert takt
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1056
  Evidence: advance() spielt jede weitere Glocke (Abschnittswechsel, Folgerunde, Intervall) ohne first -> takt; Test passed.
  Status: CONFIRMED

Confirmation:
  AC: AC-5
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:200
  Evidence: bellSound(soft:first:) liefert vier Faelle; testBellSoundErsteGlocke (in LeanHealthTimerTests/KetteMeditationUnitTests.swift:328) deckt sie; Unit-Lauf nicht von mir wiederholt, Logik trivial.
  Status: CONFIRMED

Confirmation:
  AC: Side effects (Abbruch)
  Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1110
  Evidence: gong.stopAll() auf derselben GongPlayer-Instanz, die gong-ende abspielt (Zeile 645).
  Status: CONFIRMED

Confirmation:
  AC: AC-6 (teilweise)
  Code reference: LeanHealthTimerUITests/KetteMeditationKlangUITests.swift:60
  Evidence: s5-koerperreise (gong-ende:soft), stille-kurz, zazen-25 durch bestehende Tests mit angepasster Erwartung (KetteMeditationHilfe.swift:198-217) belegt, 7/7 passed; leitsatz-tag/sitzen-ausklang nur per Code (F001).
  Status: CONFIRMED

Confirmation:
  AC: AC-7
  Code reference: Contracts/deliveries/vertrag/zusatz-s5-startgong-runden.json:1
  Evidence: drei Skripte Exit 0; lieferformat.md nennt Startgong; newFields leer, keine neuen Felder.
  Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Tests: Klang-UI 7 passed, 0 failed; Vertragsskripte Exit 0. App-Code +9/-8 Zeilen, keine Funktion ueber 50 Zeilen neu, keine Aenderung ausserhalb der Spec. Restpunkt F001 (LOW, Testluecke AC-6).

## Nachtrag nach Runde 2 (Orchestrator, 2026-12-13)

F001 (AC-6-Lücke) geschlossen: zwei Klangprotokoll-Tests ergänzt und grün, je einzeln unter Sperren gelaufen:
`KetteMeditationKlangUITests/testLeitsatzZweiteAnfangsglockeBleibtTakt` (zweite Anfangsglocke bleibt `takt:normal`) und
`KetteMeditationKlangUITests/testSitzenAusklangErsteGlockeImZweitenAbschnittBleibtTakt` (erste Glocke im zweiten Abschnitt nach Atem bleibt `takt:normal`).
Zusätzlich Server-Prüfliste `server/test/kette-meditation.test.ts` um das neue Paar ergänzt (15 Paare); `npm test` auf frischer Wegwerf-Datenbank: 1602 bestanden, 0 Fehler.
App-Code unverändert seit Runde 2.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:657

## Nachpruefung AC-6 (Adversary, nach Nachtrag)

Gelesen, nicht erneut gelaufen (Lauf laut Orchestrator gruen):
Code reference: LeanHealthTimerUITests/KetteMeditationKlangUITests.swift:176
testLeitsatzZweiteAnfangsglockeBleibtTakt: erwartet `expectedAllBells` = Startgong aus Abschnitt 0 plus zweite Anfangsglocke (Abschnitt 2) und prueft, dass nur die erste `gong-ende:` ist, die zweite `takt:`.
Code reference: LeanHealthTimerUITests/KetteMeditationKlangUITests.swift:190
testSitzenAusklangErsteGlockeImZweitenAbschnittBleibtTakt: Abschnitt 0 ohne bell, erwartet genau eine Glocke `takt:*`, kein `gong-ende`. Beide stuetzen sich auf Code AtemView.swift:654-657 (first nur, wenn Schritt 0 eine Glocke ist). F001 damit geschlossen; AC-6 belegt.
Alle Checklistenpunkte sind abgehakt, weil jeder mit Test oder Codestelle belegt ist; die zwei neuen Tests habe ich nur gelesen, nicht selbst ausgefuehrt.

## Geprüfte Dateien

- sha256:3fc6071beea3d26a9d8ea364358224da12aebcd2a2fdbab6617467c3d63d29a3  Contracts/deliveries/vertrag/zusatz-s5-startgong-runden.json
- sha256:aab2ea83f3131c23504d47ae0d0e8190fdbdff252a5ed628e1a7c4ebd7139cd9  LeanHealthTimerUITests/KetteMeditationKlangUITests.swift
- sha256:4ccff668d0054b602b6d77a4fd8c201703fff6998d3a8d886b79867ec6439015  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: 27b433ab34f5672a3f760ef5a0aa0fa0c31c5b62
- blob:f01b734c441bdeb893cd8832e0469a4110c0a045  Contracts/deliveries/vertrag/zusatz-s5-startgong-runden.json
- blob:cfb1e0e78d5a7db85448ed991ea711babb3a9547  LeanHealthTimerUITests/KetteMeditationKlangUITests.swift
- blob:d3ac4f8b30774f898133e592534c30d780e6729f  Meditationstimer iOS/Tabs/AtemView.swift
- fp:e053705f4a45f4441c0c4f3bd01f2e7a6968522293944eff390acea7b19d47c4  Contracts/deliveries/vertrag/zusatz-s5-startgong-runden.json
- fp:13d37ae9fab8fcf13155486370e5dfbd231ccf76091a809d007b45a2cf789ca4  LeanHealthTimerUITests/KetteMeditationKlangUITests.swift
- fp:2462b2e6b485ae9b00f2b4f12f960c4a70699a17e990046906fc7083a6ab8f3c  Meditationstimer iOS/Tabs/AtemView.swift
