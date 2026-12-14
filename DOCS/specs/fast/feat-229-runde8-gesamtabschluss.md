---
entity_id: feat-229-runde8-gesamtabschluss
type: feature
created: 2026-12-13
updated: 2026-12-13
status: draft
workflow: feat-229-runde8-gesamtabschluss
issue: 229
---

# Mini-Spec: #229 Runde 8 – Gesamtabschluss (AC-8, AC-18, AC-49, AC-50, Reste F001–F003 Runde 2, F001/F002 Runde 7)

Von Claude lieferbar: ja. Diese Runde baut keine neue Fähigkeit; sie belegt am Endstand, dass jede lieferbare Angabe
aller drei Bereiche (Meditation `breath_create`, Workout `program_create`/`exercise_define`, Gewohnheiten
`tracker_create`/`challenge_create`) und der Erinnerung (`reminder_create`) wirkt oder mit Grund abgelehnt wird. Die App
ändert sich nicht sichtbar; App-Code nur für die prüfbare App-Uhr (F003, wenige Zeilen), Grenze 250 Zeilen.

Ziel vor Ticket: Bereiche und Rahmen stehen (ADR 0002); Runden 1 bis 7 haben alle Einzel-ACs geliefert. Es fehlt der
Gesamtbeleg: ein Abschlussdokument, das jede AC von #229 und D1 bis D14 je Bereich mit Beleg führt, ein vollständiger
UI-Lauf am Hauptstand ohne Wiederholung und der Verbleib aller offenen Prüfernotizen.

## Problem

1. **AC-8/AC-18/AC-20/AC-25/AC-26:** Die Nachweise liegen verstreut in Runden-Kommentaren an #229. Es gibt kein
   Dokument, das AC-1 bis AC-51 einzeln mit Beleg, D1 bis D14 je Bereich (Meditation, Workout, Gewohnheiten,
   Erinnerung) und die Tabelle Angabe → Wirkungstest im Endstand enthält, und nichts prüft, dass es vollständig ist.
2. **AC-49:** Übersprungene Tests (`XCTSkip`) stehen in `LeanHealthTimerUITests.swift` (→ #248),
   `BackgroundMeditationUITests.swift`, `KettenprobeUITestCase.swift`, `TrackerSchemaMigrationTests.swift`; die im Issue
   genannten bedingten Stellen sind teils schon entfernt. Eine Liste mit Grund und Verbleib fehlt.
3. **AC-50:** Seit Runde 4 lief nie die ganze UI-Suite am Hauptstand ohne Wiederholung; `BackgroundMeditationUITests`
   war auf dem Hauptstand dreimal rot (#124, #30). Die Kettenprobe lief seit Runde 6 nicht.
4. **Reste Runde 2** (issuecomment-7565296701): F001 Kommentar von `movedStart` steht über `referenzZeit`
   (`LeanHealthTimerUITests/ChainDelivery.swift:109-112`); F002 `otherDayOffset`
   (`KetteUITestCase+Tracker.swift:279`) nutzt `FesteUhr.tagImMonat`, aber `DayDetailHabitsUITests` und
   `HabitStripUITests` starten ohne feste Uhr; F003 `AppClockGateTests.swift:54` rechnet `Date() + offset` selbst nach,
   statt `AppClock.now` (`TestProbe.swift:33`) zu prüfen.
5. **Reste Runde 7** (issuecomment-7665771522): F001 Reihenfolge „Challenge vor Tracker in derselben Lieferung“
   (`Models/ClaudeApply.swift:401`) nur per UI-Test belegt; F002 Gegenprobe ohne feste Uhr nur begründet, nicht gelaufen.
6. **Doppelte Speicherprüfung:** `Scripts/kettenprobe.sh:368-369` prüft vor jeder Klasse `simulator_speicher` (2 GB, #262)
   und `poster_speicher_pruefen` (1 GB, AC-51) für denselben Ordner (Runde 5, zum Zusammenlegen in Runde 8 vermerkt).

## Lösung

**Abschlussdokument** `DOCS/abschluss/229-gesamtabschluss.md`, Quelle des Abschlusskommentars an #229 (gleicher Text):
Abschnitt je AC-1 bis AC-51 mit Stand (`erfüllt`, `Issue #N`, `verworfen: <Grund>`) und Beleg (Test, Protokoll unter
`docs/artifacts/…`, Kommentar-Link); Abschnitt D1 bis D14 je Bereich; Tabelle Angabe → Wirkungstest erzeugt aus
`DOCS/vertrag/wirkungstabelle.md`; Liste übersprungener Tests; Liste aller Prüfernotizen der Runden und Schnitte mit
Verbleib; Ergebnis je UI-Klasse aus dem Gesamtlauf. Prüfskript `Tests/release/test-229-8-abschluss.sh` (rot zuerst).

**Gesamtlauf** über `Scripts/mit-sperren.sh` mit `UITEST_NO_RETRY=1` auf eigenem Simulator `feat229-runde8`, je
UI-Klasse einzeln (`Klasse/`), am Hauptstand nach Einarbeitung; Rohprotokolle mit Stand (Commit, Zeit) in Zeile 1.
Rote Klasse: Ursache benennen, im Rahmen dieser Runde beheben, wenn Testschuld unter 250 Zeilen App-Code, sonst Issue
mit Nummer; ein Neulauf nach Behebung zählt nur als ganzer Klassenlauf ohne Wiederholung.

**Reste** als kleine, getestete Korrekturen (Details in den ACs).

## Acceptance Criteria

- **AC-1:** `Tests/release/test-229-8-abschluss.sh` scheitert, solange `DOCS/abschluss/229-gesamtabschluss.md` fehlt oder eine der Angaben AC-1 bis AC-51 ohne Stand und Beleg ist, ein Bereich (Meditation, Workout, Gewohnheiten, Erinnerung) nicht alle D1 bis D14 führt, eine Angabe aus `DOCS/vertrag/wirkungstabelle.md` in der Tabelle fehlt, ein `XCTSkip` aus den Testordnern nicht in der Liste übersprungener Tests steht oder eine UI-Testklasse ohne Ergebnis aus dem Gesamtlauf ist; mit vollständigem Dokument ist es grün (Gegenprobe: je eine Lücke entfernt → rot).
- **AC-2 (AC-49):** Die Liste übersprungener Tests nennt jede Stelle mit Datei, Grund und Verbleib (Issue-Nummer, z. B. #248, oder „bleibt bedingt, weil …“); `server/test/vertrag.test.ts` enthält kein `skip`/`todo` mehr (AC-19), belegt durch eine Zeile im Prüfskript.
- **AC-3 (AC-50):** Alle UI-Testklassen laufen je einmal am Hauptstand ohne Wiederholung (`UITEST_NO_RETRY=1`), über `Scripts/mit-sperren.sh` auf `feat229-runde8`; das Dokument führt je Klasse `Executed N tests, with M failures` und den Protokollpfad; `KetteGeruestUITests/testAllFilesLiestDenOrdnerUndNurPaareMitDelivery` ist grün. Jede rote Klasse hat Ursache und Verbleib (behoben mit grünem Neulauf der ganzen Klasse oder Issue mit Nummer).
- **AC-4 (Kettenprobe):** `Scripts/kettenprobe.sh` ohne Angabe läuft am Endstand einmal über alle `Kettenprobe*UITests`-Klassen; Ergebnis je Klasse im Dokument (Postgres-Prüfdienst auf eigenem Port 54371, nur TCP).
- **AC-5 (AC-8):** Unit-Suite, Diensttests (`server/`, `node --test`) und alle Skripte unter `Tests/release/` plus `Scripts/test-vertrag.sh` sind am Endstand grün; je Suite `Executed N tests` mit N ≥ 1 bzw. Exit 0 als Protokoll mit Stand in Zeile 1.
- **AC-6 (D1–D14, AC-18/20/25/26):** Das Dokument führt für Meditation, Workout, Gewohnheiten und Erinnerung D1 bis D14 einzeln mit Beleg, und jede Prüfernotiz aus Schnitt 0 (F001, F003–F006, Ursache `test_AC16_163`), #233, #234, #235, #243 und den Runden 1–7 hat einen Verbleib; die Vermerke aus AC-12/AC-21 (Satz auf dem Sperrbildschirm, „Stille bis Tippen“ abgewiesen) stehen darin.
- **AC-7 (F001 Runde 2):** In `ChainDelivery.swift` steht `referenzZeit` mit eigenem Kommentar oberhalb des Doc-Kommentars von `movedStart`; der Kommentar „#233 (E3) Startdatum …“ steht unmittelbar über `movedStart`.
- **AC-8 (F002 Runde 2):** `DayDetailHabitsUITests` und `HabitStripUITests` starten mit fester App-Uhr (Tag mitten im Monat über `FesteUhr`), sodass `otherDayOffset` nie ins Vormonatsraster zeigt; `Tests/release/test-229-7-feste-uhr.sh` prüft beide Dateien und scheitert, wenn eine davon ohne `FesteUhr` startet.
- **AC-9 (F003 Runde 2):** `AppClock` bietet eine reine Funktion `now(realNow:offset:)`, auf die `AppClock.now` zurückgreift; ein Unit-Test prüft sie mit festem `realNow` und Versatz (positiv, null, ungültiger Start = 0) und ein zweiter, dass `AppClock.now` ohne `uitest-now` höchstens 1 s von `Date()` abweicht.
- **AC-10 (F001 Runde 7):** Ein Unit-Test in `ClaudeChallengeAnnahmeTests` liefert in einer Lieferung eine Challenge mit Ziel-Stufe auf einen Tracker und diesen Tracker (Tracker in der Liste nach der Challenge) und belegt, dass beide angenommen werden und die Stufe auf den Tracker zeigt; mit vertauschter Reihenfolge ebenso.
- **AC-11 (F002 Runde 7):** Die Gegenprobe ohne feste Uhr läuft einmal in einer Wegwerf-Kopie (git archive im Scratchpad, Wechsel auf echte Uhr in `KarteWocheUITests`) zu einer Uhrzeit, an der sie rot sein muss, oder das Dokument belegt mit dem Protokoll, warum der rote Zweig ohne feste Uhr zu keiner Tageszeit vor 23:59 herstellbar ist; der Hauptstand bleibt grün.
- **AC-12 (Speicherprüfung zusammengelegt):** `Scripts/kettenprobe.sh` prüft den Poster-Speicher vor jeder Klasse genau einmal über `poster_speicher_pruefen` (Grenze 1 GB, `POSTER_GRENZE_KB`); `simulator_speicher` entfällt; `Tests/release/test-229-5-poster.sh` und `test-kettenprobe-*.sh` sind grün und eine neue Zeile dort scheitert, wenn `simulator_speicher` wieder auftaucht.
- **AC-14 (Nachträge Gegenprüfung Runde 7):** (a) Der Gesamtlauf aus AC-3 enthält ausdrücklich `ClaudeGewohnheitUITests` und `ReminderLieferungUITests` am Stand nach der letzten App-Änderung (00697124 oder später); (b) das Dokument nennt unter AC-45 den Fehlschlag aus `green2-ui.txt` an `HealthSheetHelper.swift:321` (`isHittable`) als wacklig mit belegter Ursache; (c) jedes Endprotokoll dieser Runde, auch `test-run-output.txt`, `build-for-testing.txt` und `qa-gate-console.txt`, trägt in Zeile 1 den Stand (Commit und Zeit) eines sauberen Arbeitsbaums ohne Zusatz „uncommitted“; `test-229-8-abschluss.sh` prüft das für alle Protokolle unter `docs/artifacts/feat-229-runde8-gesamtabschluss/`.
- **AC-13 (Auslieferung):** PR mit „Teil von #229“; #229 bleibt offen bis zur Gegenprüfung durch den Tech Lead; der Abschlusskommentar an #229 ist der Text des Dokuments; Simulator `feat229-runde8` ist am Ende gelöscht.

## Scope

- App-Code: `Meditationstimer iOS/UI/TestProbe.swift` (AppClock, AC-9), sonst nur bei Behebung roter Klassen (AC-3), gesamt unter 250 Zeilen.
- Tests: `ChainDelivery.swift`, `DayDetailHabitsUITests.swift`, `HabitStripUITests.swift`, `AppClockGateTests.swift`, `ClaudeChallengeAnnahmeTests.swift`, neues `Tests/release/test-229-8-abschluss.sh`, `test-229-7-feste-uhr.sh`, `test-229-5-poster.sh`.
- Skripte: `Scripts/kettenprobe.sh` (AC-12).
- Doku: `DOCS/abschluss/229-gesamtabschluss.md`, Protokolle unter `docs/artifacts/feat-229-runde8-gesamtabschluss/`.

## Test Plan

- Rot zuerst: `test-229-8-abschluss.sh` (Dokument fehlt), `test-229-7-feste-uhr.sh` mit beiden Dateien, Poster-Prüfung gegen `simulator_speicher`, Unit-Tests `AppClockGateTests` (Funktion fehlt) und `ClaudeChallengeAnnahmeTests` (Reihenfolge).
- Grün: obige Tests, danach Gesamtlauf aller UI-Klassen und Kettenprobe (AC-3, AC-4), Unit-, Dienst- und Release-Suiten (AC-5).
- Gegenproben: je eine Lücke im Dokument → Skript rot; AC-11 Wegwerf-Kopie.

## Definition of Done

- AC-1 bis AC-14 erfüllt, alle Suiten grün mit `Executed N tests` (N ≥ 1), Adversary VERIFIED, `/60-validate` PASS.
- Abschlusskommentar an #229 gepostet, #229 offen, Simulator `feat229-runde8` gelöscht.

## Grenzen

Kein Start von #230 oder anderen Issues; Hennings Geräte tabu; schwere Läufe nur über `Scripts/mit-sperren.sh`;
#267 hat auf dem Rechner Vorrang; kein langer Lauf über Mitternacht; kein Force-Push.
