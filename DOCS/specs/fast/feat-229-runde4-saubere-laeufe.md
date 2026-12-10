---
entity_id: feat-229-runde4-saubere-laeufe
type: feature
created: 2026-12-10
updated: 2026-12-10
status: draft
workflow: feat-229-runde4-saubere-laeufe
issue: 229
epic: 160
step: S12/11, Restabschluss Runde 4 (AC-44, AC-45, AC-46)
---

# S12 Runde 4: Prüfungen starten sauber und verdecken kein Rot (#229, Epic #160)

Von Claude lieferbar: ja, unverändert. Diese Runde baut keine neue Fähigkeit; sie macht die Nachweise für die Lieferungen verlässlich.

## Problem

1. Das Zurücksetzen vor einem Test (`uitest-reset-store`) löscht nur die Tracker-Datenbank. Gelieferte Challenges, Programme, Atemübungen und Erinnerungen liegen in den UserDefaults und bleiben stehen. Fremde Reste färben spätere Tests rot (drei Karten-Tests) oder stehen in der Liste („Kreis 4299“, „Abschn 5650“).
2. `Scripts/run-uitests.sh` wiederholt rote Tests bis zu dreimal und meldet danach „ALLE TESTS BESTANDEN“. Wacklige Tests sehen grün aus.
3. Der Countdown-Test war im Review rot, obwohl der Countdown lief.

## Ursache zu 3 (belegt)

Zwei Verzögerungen, beide im Prüfmittel, kein Fehler der App:

- **60 s nach „Trotzdem starten“:** Das Protokoll des roten Laufs vom 2026-12-09 zeigt nach dem Tipp (45,94 s) „Wait for … to idle“ und bei 105,97 s „App animations complete notification not received, will attempt to continue“. XCUITest wartet nach jedem Tipp auf das Ende aller Animationen, höchstens 60 s. Der Countdown-Ring startet jede Sekunde eine neue Animation von einer Sekunde (`CountdownOverlayView.swift:48`); eine Ruhepause gibt es nur zufällig. Trifft das Warten sie nicht, ist der Countdown von 20 s längst vorbei.
- **18 s nach „Erlauben“:** Auf einem fabrikneuen Simulator (2026-12-10) sucht `handleProgramStartHealthPrompts()` nach dem Ablehnen noch 18 s nach weiteren Health-Blättern (101,6 s bis 120,2 s), weil der Aufruf die Abbruchbedingung `until` nicht setzt. Der Countdown wurde zwei Sekunden vor seinem Ende gefunden.

## Ziel vor Ticket

- **Bereich:** alle drei (Meditation, Workout, Gewohnheiten). **Baustein:** Prüfmittel, keine neue Form.
- **Was es schon gibt:** Die Kettenprobe leert bei `uitest-reset-store` bereits alle UserDefaults der App. **Echter Unterschied:** Das gilt künftig für jeden Testlauf, nicht nur für die Kettenprobe.

## Lösung

1. **Ein Zurücksetzen für alle:** `uitest-reset-store` leert zusammen mit `enable-testing` immer die UserDefaults der App, vor dem ersten Lesen, mit und ohne `uitest-disk-store`. Die vorhandene Funktion in `ClaudeWiring` wird dafür verallgemeinert; nur der Schlüsselbund-Eintrag bleibt an der Kettenprobe. Ohne `enable-testing` und im ausgelieferten Bau passiert nichts.
2. **Tests räumen selbst:** `AtemKreisUITests` und `AtemSectionsUITests` (Quelle der beobachteten Reste) starten mit `uitest-reset-store`. Die Karten-Tests suchen das Tageswort in der eigenen Karte; beim Löschen prüft der Test zuerst das Verschwinden der eigenen Karte, dann den leeren Abschnitt „Heute“.
3. **Wacklig ist nicht grün:** Eine Auswertung (`Scripts/lib/uitest-auswertung.sh`) findet Tests, die im selben Aufruf rot und grün waren, auch über den zweiten Versuch nach Code 64 hinweg. `run-uitests.sh` nennt jeden als „WACKLIG“, meldet nicht „ALLE TESTS BESTANDEN“ und endet mit Code 3.
4. **Countdown-Test ohne Ruhepause:** Tipps, nach denen oder während derer der Countdown läuft, gehen über den Startbildschirm-Prozess, der keine Animation der App abwartet; die Suche nach Health-Blättern endet, sobald der Countdown steht. Der Test misst die Zeit vom Start bis zum gefundenen Countdown.

**Alternative (verworfen):** Nur die Claude-Schlüssel einzeln löschen. Das wäre enger, aber jede neue Ablage müsste nachgetragen werden, und es gäbe zwei verschiedene Zurücksetzen. Für den Countdown: die Animation im Testmodus abschalten; verworfen, weil der Test dann nicht mehr die echte App prüft. Keine ADR betroffen.

## Acceptance Criteria

- **AC-1:** Given eine gelieferte Challenge, eine Atemübung und ein Programm aus einem früheren Start, When die App mit `enable-testing` und `uitest-reset-store` neu startet, Then steht keines davon mehr in der App; ohne `uitest-reset-store` stehen sie noch da. Beleg: UI-Test, rot vor, grün nach der Umstellung.
- **AC-2:** Given gefüllte UserDefaults, When `uitest-reset-store` ohne `enable-testing` oder `enable-testing` ohne `uitest-reset-store` gesetzt ist, Then bleibt alles unverändert, und der Schlüsselbund-Eintrag wird nur in der Kettenprobe angefasst. Beleg: Unit-Test.
- **AC-3:** Given die drei Tests aus dem Review (`KarteWocheUITests/testKraftDreimalDieWocheZeigtNullVonDrei`, `KarteWocheUITests/testWochenzeileGegenTaeglich`, `KarteFrageSkalaUITests/testKarteLoeschenEntferntKarteAusHeute`), When beide Klassen dreimal hintereinander vollständig ohne Wiederholung laufen, Then sind die drei Tests in jedem Durchlauf grün.
- **AC-4:** Given die Karten-Tests, When sie Tageswort oder Karte prüfen, Then suchen sie in der eigenen Karte; eine fremde Karte auf dem Bildschirm färbt die Prüfung des Tageswortes nicht rot.
- **AC-5:** Given Reste aus `AtemKreisUITests` und `AtemSectionsUITests`, When einer ihrer Tests startet, Then ist die Meditationsliste vorher auf dem Auslieferungsstand.
- **AC-6:** Given ein Test, der erst in der Wiederholung besteht, When `Scripts/run-uitests.sh` endet, Then nennen Protokoll und Abschluss ihn als „WACKLIG“, „ALLE TESTS BESTANDEN“ erscheint nicht, und der Rückgabewert ist nicht 0. Beleg: Skripttest mit Beispielprotokollen und ein echter Lauf mit einem absichtlich wackligen Test in einer Wegwerf-Kopie.
- **AC-7:** Given nur grüne Tests oder nur dauerhaft rote Tests, When das Skript endet, Then bleibt die Meldung wie bisher (grün mit 0, rot mit 1), und kein Test heißt wacklig; ein Test, der in mehreren festen Durchläufen (`UITEST_ITERATIONS`) einmal rot ist, heißt ebenfalls wacklig.
- **AC-8:** Given ein fabrikneuer Simulator ohne Health-Freigabe, When `WorkoutCountdownUITests` fünfmal ohne Wiederholung läuft, Then ist es jedes Mal grün, und zwischen Start-Tipp samt Health-Abfrage und gefundenem Countdown liegen in beiden Teilen des Tests höchstens 10 s. Beleg vorher: 18 s bzw. 60 s.
- **AC-9:** Given die geänderten gemeinsamen Helfer und das breitere Zurücksetzen, When die Klassen laufen, die sie nutzen (Erinnerungen, Ketten, Karten, Programmstart), Then sind sie ohne Wiederholung so grün wie auf dem Hauptstand.
- **AC-10:** Given die ausgelieferte App, When Nutzer sie bedienen, Then ist nichts anders: keine Änderung außerhalb des Testmodus.

## Scope

App (2, etwa 20 Zeilen, nur DEBUG): `Meditationstimer iOS/Claude/ClaudeWiring.swift`, `Meditationstimer iOS/Meditationstimer_iOSApp.swift`

Tests und Skripte (zählen nicht): `Scripts/run-uitests.sh`, `Scripts/lib/uitest-auswertung.sh` (neu), `Tests/release/test-229-4-wacklig.sh` (neu), `ResteZwischenTestsUITests.swift` (neu), `ClaudeWiringTests.swift`, `KarteWocheUITests.swift`, `KarteFrageSkalaUITests.swift`, `AtemKreisUITests.swift`, `AtemSectionsUITests.swift`, `WorkoutCountdownUITests.swift`, `HealthSheetHelper.swift`, Kommentare in `KetteUITestCase.swift`, `KetteKarteUITests.swift`, `KarteLoeschenErinnerungUITests.swift`; Doku `CLAUDE.md`

## Test Plan

- [ ] Test 1 (UI, zuerst rot): Lieferung, Neustart mit Zurücksetzen, nichts mehr da; Gegenstück ohne Zurücksetzen (AC-1)
- [ ] Test 2 (Unit, zuerst rot): Bedingungen des Zurücksetzens (AC-2)
- [ ] Test 3 (Skript, zuerst rot): Auswertung mit Beispielprotokollen (AC-6, AC-7), danach echter wackliger Lauf in Wegwerf-Kopie
- [ ] Test 4 (UI, zuerst rot auf fabrikneuem Simulator): Countdown mit Zeitmessung (AC-8)
- [ ] Test 5 (UI): drei Klassenläufe hintereinander (AC-3, AC-4), Atem-Klassen (AC-5), Nachbarklassen (AC-9)
- [ ] Test 6 (Unit): ganze Suite (AC-10)

## Definition of Done

- [ ] AC-1 bis AC-10 einzeln belegt im Kommentar an #229, AC-44 bis AC-46 des Issues damit erledigt
- [ ] Jeder zählende Testlauf zeigt `Executed N tests` mit N ≥ 1
- [ ] Eigener Simulator gelöscht, Sperren frei
- [ ] Ausgeliefert als „Teil von #229“, #229 bleibt offen
