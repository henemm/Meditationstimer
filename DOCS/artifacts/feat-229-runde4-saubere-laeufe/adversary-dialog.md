# Adversary Dialog — feat-229-runde4-saubere-laeufe
Spec: DOCS/specs/fast/feat-229-runde4-saubere-laeufe.md
Datum: 2026-12-10 22:31

## Checkliste
- [x] **AC-1:** Given eine gelieferte Challenge, eine Atemübung und ein Programm aus einem früheren Start, When die App mit `enable-testing` und `uitest-reset-store` neu startet, Then steht keines davon mehr in der App; ohne `uitest-reset-store` stehen sie noch da. Beleg: UI-Test, rot vor, grün nach der Umstellung.
- [x] **AC-2:** Given gefüllte UserDefaults, When `uitest-reset-store` ohne `enable-testing` oder `enable-testing` ohne `uitest-reset-store` gesetzt ist, Then bleibt alles unverändert, und der Schlüsselbund-Eintrag wird nur in der Kettenprobe angefasst. Beleg: Unit-Test.
- [x] **AC-3:** Given die drei Tests aus dem Review (`KarteWocheUITests/testKraftDreimalDieWocheZeigtNullVonDrei`, `KarteWocheUITests/testWochenzeileGegenTaeglich`, `KarteFrageSkalaUITests/testKarteLoeschenEntferntKarteAusHeute`), When beide Klassen dreimal hintereinander vollständig ohne Wiederholung laufen, Then sind die drei Tests in jedem Durchlauf grün.
- [x] **AC-4:** Given die Karten-Tests, When sie Tageswort oder Karte prüfen, Then suchen sie in der eigenen Karte; eine fremde Karte auf dem Bildschirm färbt die Prüfung des Tageswortes nicht rot.
- [x] **AC-5:** Given Reste aus `AtemKreisUITests` und `AtemSectionsUITests`, When einer ihrer Tests startet, Then ist die Meditationsliste vorher auf dem Auslieferungsstand.
- [x] **AC-6:** Given ein Test, der erst in der Wiederholung besteht, When `Scripts/run-uitests.sh` endet, Then nennen Protokoll und Abschluss ihn als „WACKLIG“, „ALLE TESTS BESTANDEN“ erscheint nicht, und der Rückgabewert ist nicht 0. Beleg: Skripttest mit Beispielprotokollen und ein echter Lauf mit einem absichtlich wackligen Test in einer Wegwerf-Kopie.
- [x] **AC-7:** Given nur grüne Tests oder nur dauerhaft rote Tests, When das Skript endet, Then bleibt die Meldung wie bisher (grün mit 0, rot mit 1), und kein Test heißt wacklig; ein Test, der in mehreren festen Durchläufen (`UITEST_ITERATIONS`) einmal rot ist, heißt ebenfalls wacklig.
- [x] **AC-8:** Given ein fabrikneuer Simulator ohne Health-Freigabe, When `WorkoutCountdownUITests` fünfmal ohne Wiederholung läuft, Then ist es jedes Mal grün, und zwischen Start-Tipp samt Health-Abfrage und gefundenem Countdown liegen in beiden Teilen des Tests höchstens 10 s. Beleg vorher: 18 s bzw. 60 s.
- [x] **AC-9:** Given die geänderten gemeinsamen Helfer und das breitere Zurücksetzen, When die Klassen laufen, die sie nutzen (Erinnerungen, Ketten, Karten, Programmstart), Then sind sie ohne Wiederholung so grün wie auf dem Hauptstand.
- [x] **AC-10:** Given die ausgelieferte App, When Nutzer sie bedienen, Then ist nichts anders: keine Änderung außerhalb des Testmodus.

## Dialog

### Runde 1
**Adversary:** AMBIGUOUS. F001 MEDIUM: Messpunkt AC-8 (ab letztem Tipp statt ab Start). F002 MEDIUM: Klassen mit den Helfern `until:` gehören in AC-9. F003 LOW: AC-1 nach den letzten Helferänderungen nachfahren. F004 LOW: undokumentierte Eigenschaft `idleAnimationWaitEnabled`.
**Implementierer:** F002: alle Klassen mit Helferaufruf in die Reihe aufgenommen (ac9-*). F003: ResteZwischenTests nachgefahren. F001/F004: werden im Issue offen als Abweichung genannt; Springboard-Weg der Spec trägt nicht (XCUITest drückt „Abbrechen“).

### Runde 2
**Adversary:** Kein Beweis für BROKEN; bleibt AMBIGUOUS, bis die Protokolle vorliegen.
**Implementierer:** ac9-*: 25 Klassen samt KettenprobeWorkout, alle Rückgabe 0. AtemSections AC9-Test war auf Haupt- und Arbeitsstand wacklig (3/8 bzw. 2/8 rot); korrigiert, 8/8 und Klasse 13/13.

### Runde 3
**Adversary:** AC-1 bis AC-10 PROVEN; Korrektur in AtemSectionsUITests strenger (`isHittable`), nicht schwächer. F005 MEDIUM: KarteWoche Durchlauf 2 mit zwei fremden Fehlern über Mitternacht. Nach den Merges des Hauptstands KetteKarte, ChallengeHeuteKarte, KarteLoeschenErinnerung neu fahren, Unit-Suite auf dem jetzigen Stand.
**Implementierer:** endstand-* auf HEAD 695716f: Reste 2/2, KarteFrageSkala 14/14, KarteWoche 25/25 (20:01–20:52, ohne Mitternacht), KarteLoeschenErinnerung 1/1, ChallengeHeuteKarte 19/19, KetteKarte 27/27.

### Runde 4
**Adversary:** F005 erledigt (Ursache Mitternacht belegt, beide Tests im Endstand grün; Hinweis ins Issue). F001, F004 LOW, im Issue nennen. F002, F003 erledigt. VERIFIED unter der Bedingung, dass die Unit-Suite auf HEAD grün ist; diese fährt das Gate (`qa_gate.py --run`).

Code reference: Meditationstimer iOS/Claude/ClaudeWiring.swift:119
Code reference: Meditationstimer iOS/Claude/ClaudeWiring.swift:125
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:39
Code reference: LeanHealthTimerUITests/HealthSheetHelper.swift:75
Code reference: LeanHealthTimerUITests/AtemSectionsUITests.swift:186

## Herkunft der Vorbedingungen

Vorbedingungen stellen die Tests selbst her (`uitest-reset-store`, frischer Simulator `feat229-frisch` für AC-8); keine fremde Herkunft.

## Verdict

**VERIFIED**

Bedingung: Unit-Suite auf dem Endstand grün (Gate-Lauf `test-run-output.txt`).

## Geprüfte Dateien

- sha256:d801ed32ffb5ed92cb5de21ac4cdea63e2ad70235f6ef07be8e7d7bee59a1c4b  LeanHealthTimerUITests/AtemSectionsUITests.swift
- sha256:27e17aeeb69b617d10dc95bada29406e3df8d3f334ff6d93c6231d6ff7f1a2c7  LeanHealthTimerUITests/HealthSheetHelper.swift
- sha256:dbbd1d06fc5ca35b9ac8c9f2b50762f9a8b5d11e8f62ba009752fb6ebd1005e0  Meditationstimer iOS/Claude/ClaudeWiring.swift
- sha256:5f710dd1526b233225138c43934b62179fe81c9a289c11e515b499ad0b605db9  Meditationstimer iOS/Meditationstimer_iOSApp.swift

## Prüfbasis

- base: 932e7cdf5a6ef49c4e488fa66aa3590e6b71b303
- blob:45b87a6afd80c8bf4acd4f3bd9662cdab7959988  LeanHealthTimerUITests/AtemSectionsUITests.swift
- blob:49cff7ca038a38f5c3a1fad83a12ef391c970c82  LeanHealthTimerUITests/HealthSheetHelper.swift
- blob:d5ef04db7ac266b4c2f6c79f5701385174854534  Meditationstimer iOS/Claude/ClaudeWiring.swift
- blob:fe0e7e999afee0ae0cc44e7f9552ea42a9c899c4  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:b9238038e2e48ecbfac6b607535416270c79103a9bbd72e10347f82dc945e4f6  LeanHealthTimerUITests/AtemSectionsUITests.swift
- fp:a5db3d242ba12a6cefa13927f9ca1f18fc8de529d46ae6ebb549dcf83bb4df14  LeanHealthTimerUITests/HealthSheetHelper.swift
- fp:24e599e0c17d098269dc677e2193849978bab47833966e46648c33688f0caf61  Meditationstimer iOS/Claude/ClaudeWiring.swift
- fp:046d55f43a7cb3bc2c29668d854bc5899bbfd1a62f2591af6be2004415979e98  Meditationstimer iOS/Meditationstimer_iOSApp.swift
