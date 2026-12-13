---
entity_id: feat-229-runde7-abdeckung-paare
type: feature
created: 2026-12-12
updated: 2026-12-12
status: draft
workflow: feat-229-runde7-abdeckung-paare
issue: 229
---

# Mini-Spec: #229 Runde 7 – Abdeckung neu bewerten, Paare vollständig, Mitternacht auf fester App-Uhr (AC-47, AC-48, Kriterium vom 11.12.)

Von Claude lieferbar: ja. Jeder neue Wirkungstest speist eine Beschreibung aus einem Paar in
`Contracts/deliveries/vertrag/` ein (Basis und Variante, die genau eine Angabe ändert), keine neue Anlege- oder
Bearbeiten-Oberfläche. Die App ändert sich nicht sichtbar; App-Code höchstens dort, wo ein Testwert fehlt (Prüfwert
über `.testProbe(_:)`), Grenze 250 Zeilen.

Ziel vor Ticket: alle drei Bereiche (Meditation `breath_create`, Workout `program_create`/`exercise_define`,
Gewohnheiten `tracker_create`/`challenge_create`) und Erinnerung (`reminder_create`). Die App kann alles schon; es fehlt
der Beleg, dass jede lieferbare Angabe einzeln wirkt, dass die Tests echte Paare statt Handtext nutzen und dass die
Wochenkarten-Tests nicht von der echten Uhrzeit abhängen.

## Problem

1. **AC-47:** `DOCS/vertrag/wirkungstabelle.md` führt 37 Angaben mit Stand `offen, Runde 7`: Für sie gibt es keinen Test,
   der aus einem Paar genau diese eine Angabe ändert und die Wirkung zeigt (entweder gar keinen Test, z. B.
   `reminder.title`, oder nur Tests, die mehrere Angaben zugleich ändern, z. B. flache Atemzeiten). Die Rücknahme einer
   Erinnerung fehlt in der Tabelle ganz.
2. **AC-48:** Die `s10c`-Paare werden im Dienst nicht aus ihrem `input` erzeugt (nur `s10b` in
   `server/test/reminder-s10.test.ts:314`); `s10b-kraft-zu-hause-folgewoche` hat keinen UI-Test. Sieben UI-Testdateien
   bauen Lieferungen von Hand (`ChallengeHeuteKarteUITests.swift:66-88`, `ClaudeGewohnheitUITests.swift:58-61`,
   `ClaudeUebungsauswahlUITests.swift:85-112`, `ClaudeKennzeichenUITests.swift:80-125`,
   `MeditationSperrbildschirmUITests.swift:70-88`, `WorkoutTeileUITests.swift:86-93`,
   `ReminderLieferungUITests.swift:370-440`), vier Klassen lesen Dateien aus `Contracts/deliveries/valid/`, die vom
   `input` der Paare abweichen (`ChallengeStufenUITests`, `ChallengeQuelleUITests`, `ChallengeBeendenUITests`,
   `KarteFrageSkalaUITests`). `Tests/release/test-229-6-paare.sh` prüft nur zwei Dateien.
3. **Mitternacht (Kriterium Tech Lead, Kommentar an #229 vom 2026-12-11):** `KarteWocheUITests/testZweiGegenDreiMalZeigtVonZweiGegenVonDrei`
   und `testZweiMalErreichtNachZweiTagenAufEchtemWeg` waren um 00:01/00:03 MEZ rot: Die Seed-Einheit von 15 Minuten
   endet eine Minute vor jetzt (`seedEnd`, `Meditationstimer_iOSApp.swift:203`), beginnt also am Vortag, und die App
   ordnet Einheiten dem Tag ihres Beginns zu (`HealthKitManager.fetchDailyMinutesFiltered`, `Services/HealthKitManager.swift:663`,
   `startOfDay(for: sample.startDate)`). Die meisten Tests der Klasse laufen mit echter Uhr (`festeUhr = nil`), und
   `producibleDays` (`KarteWocheUITests.swift:79`) hängt am echten Wochentag.

## Lösung

**AC-47 Abdeckung.** Für jede offene Angabe gilt einer von zwei Wegen:

- *Wirkungstest aus einem Paar:* Ein bestehendes Paar bekommt eine Variante (`variants[]` mit `change.path` gleich der
  Angabe und vollständiger `delivery`), die nur diese Angabe ändert. Ein Test speist Basis und Variante ein und zeigt den
  Unterschied (je ein Wert für Basis und Variante, damit die Gegenprobe im selben Test steckt). Ablehnungen (z. B.
  `answer.min`/`answer.max`, `joker.earnEveryDays` 0/31) belegt ein Diensttest, der genau diesen Wert aus einem Paar
  ändert und die Ablehnung mit Grund prüft.
- *Begründeter Vermerk:* Hat die Angabe keine sichtbare oder messbare Wirkung (z. B. `why` an Übung und Erinnerung:
  Pflichtangabe ohne Anzeige), steht in der Tabelle Stand `Vermerk: <Grund>` und in der Spalte Test der Test, der das
  belegte Verhalten zeigt (z. B. Ablehnung ohne `why`). Ein Vermerk ist nur für Angaben zulässig, deren Wirkung es in der
  App nicht gibt, nicht als Ersatz für einen aufwendigen Test.

Welche Angabe welchen Weg nimmt, entscheidet die rote Phase je Angabe und schreibt es in die Tabelle; die Liste der 37
Angaben und die Rücknahme einer Erinnerung (neue Zeile `reminder.withdraw`) stehen fest im Prüfskript.
`Tests/release/test-wirkungstabelle.sh` wird geschärft: Stand `offen` ist nicht mehr zulässig; für jede AC-47-Angabe mit
Stand `belegt` muss in einem Paar unter `Contracts/deliveries/vertrag/` eine Variante mit genau diesem `change.path`
liegen (bzw. für Ablehnungen ein Paar mit dem abgelehnten Wert); ein Vermerk braucht einen Grund von mindestens 20
Zeichen. Neue Varianten folgen dem Vertrag (`DOCS/vertrag/lieferformat.md`, `Scripts/test-vertrag.sh` grün).

**AC-48 Paare vollständig.** (a) Ein Diensttest in `server/test/reminder-s10.test.ts` erzeugt die beiden `s10c`-Paare aus
ihrem `input` und vergleicht mit `delivery` (wie `s10b pairs: delivery is built from input`). (b) Ein UI-Test speist
`s10b-kraft-zu-hause-folgewoche` ein und prüft dessen Wirkung (geplante Folgewochen-Anfrage in der Diagnose
`reminder.diag.pending`). (c) Jede genannte Handtext-Stelle wird auf `ChainDelivery` mit einem Paar umgestellt oder in
`Tests/release/test-229-6-paare.sh` namentlich mit Grund als Ausnahme geführt; die vier Klassen mit `valid/`-Dateien laden
statt dessen das Paar mit gleichem Inhalt oder stehen ebenso namentlich mit Grund in der Ausnahmeliste. Das Prüfskript
nimmt die sieben Dateien und die vier Klassen in seine Liste auf und erkennt `valid/`-Pfade wie Handtext.

**Mitternacht auf fester App-Uhr.** Alle Tests in `KarteWocheUITests` laufen mit fester App-Uhr (`FesteUhr`, Weg aus
#261/AC-33): Standard ist die Wochenmitte der Vorwoche um 20:00 (`FesteUhr.wochenmitte2000`), Fälle, die einen anderen
Tag brauchen, setzen ihren Zeitpunkt selbst. `todayIndex()` rechnet nur noch von der festen Uhr; `producibleDays` entfällt
(Wochenmitte = Index 2, also drei herstellbare Tage), die Tests erwarten feste Werte. Dasselbe gilt für weitere
UI-Klassen, deren Erwartung vom echten Kalendertag abhängt und die `uitest-seed-session` für heute oder `todayIndex()`
nutzen; die rote Phase listet sie (Suche nach `uitest-seed-session` und `todayIndex`), stellt sie um oder führt sie mit
Grund als Ausnahme in einem neuen Prüfskript `Tests/release/test-229-7-feste-uhr.sh`. Das Skript scheitert, wenn eine
geprüfte Datei `Date()` außerhalb von `FesteUhr` für den Tagesindex nutzt oder einen Start mit `uitest-seed-session`
ohne `FesteUhr.anwenden` enthält (außer genannte Ausnahmen).

**Tageswechsel als eigener Fall.** Neuer Test in `KarteWocheUITests`: App-Uhr Wochenmitte der Vorwoche um 00:05, Seed
eine Workout-Einheit von 15 Minuten (Beginn 23:49 am Vortag) → Tagespunkt beim Vortag (Index 1) erfüllt, heute (Index 2)
offen. Gegenprobe im selben Test bzw. Nachbartest: App-Uhr 00:30, dieselbe Einheit (Beginn 00:14) → Punkt heute erfüllt,
Vortag grau. Die Regel „Tag des Beginns“ bleibt unverändert; der Test hält sie fest.

## Acceptance Criteria

- **AC-1:** `DOCS/vertrag/wirkungstabelle.md` enthält keinen Stand `offen` mehr; jede der 37 bisher offenen Angaben und die neue Zeile `reminder.withdraw` steht auf `belegt` mit einem existierenden Test oder auf `Vermerk: <Grund>`. `Tests/release/test-wirkungstabelle.sh` ist grün und scheitert nachweislich (Gegenprobe in einer Wegwerf-Kopie) bei einer Zeile `offen, Runde 7`, bei einer belegten AC-47-Angabe ohne passende Variante und bei einem Vermerk ohne Grund.
- **AC-2:** Für jede belegte AC-47-Angabe liegt in einem Paar eine Variante, deren `change.path` genau diese Angabe ist (Ablehnungen: ein Paar mit dem abgelehnten Wert); `Scripts/test-vertrag.sh` und die Diensttests (`node --test`) sind grün.
- **AC-3:** Jeder neue Wirkungstest aus AC-1 prüft im selben Test den Wert der Basis und den abweichenden Wert der Variante; alle neuen und geänderten UI-Tests sind einmal ohne Wiederholung (`UITEST_NO_RETRY=1`) auf dem eigenen Simulator `feat229-runde7` grün, jede geänderte UI-Klasse einmal ganz.
- **AC-4:** Ein Diensttest erzeugt beide `s10c`-Paare (`s10c-abendruhe-taeglich`, `s10c-sechs-taeglich`) aus ihrem `input` und vergleicht mit `delivery`; ein UI-Test speist `s10b-kraft-zu-hause-folgewoche` ein und zeigt die Folgewochen-Anfrage in `reminder.diag.pending`.
- **AC-5:** `Tests/release/test-229-6-paare.sh` prüft zusätzlich die sieben Dateien aus AC-48 und die vier Klassen mit `valid/`-Dateien; es ist grün, jede verbliebene Handtext- oder `valid/`-Stelle steht namentlich mit Grund in der Ausnahmeliste, und eine Gegenprobe (eingefügte Handtext-Lieferung in einer Wegwerf-Kopie) lässt es scheitern.
- **AC-6:** Alle Tests in `KarteWocheUITests` starten mit fester App-Uhr; `producibleDays` ist entfernt, `todayIndex()` nutzt kein `Date()` mehr. `Tests/release/test-229-7-feste-uhr.sh` ist grün, listet jede weitere umgestellte oder ausgenommene Klasse mit Grund und scheitert in einer Wegwerf-Kopie bei einem Seed-Start ohne feste Uhr.
- **AC-7:** Der Tageswechsel-Test (App-Uhr 00:05, Einheit beginnt 23:49 am Vortag → Vortag erfüllt, heute offen) und seine Gegenprobe (App-Uhr 00:30 → heute erfüllt) sind grün; dieselben zwei Fälle zeigen ohne die feste Uhr (Gegenprobe in Wegwerf-Kopie mit `festeUhr = nil`) den Fehler nicht deterministisch, was im Protokoll steht.
- **AC-8:** `KarteWocheUITests` läuft als ganze Klasse einmal ohne Wiederholung grün auf `feat229-runde7`, die beiden früher um Mitternacht roten Tests eingeschlossen; kein langer Lauf liegt über Mitternacht.
- **AC-9:** Die ganze Unit-Suite ist grün (Qualitätstor), App-Code bleibt unter 250 geänderten Zeilen, sichtbare App-Oberfläche unverändert; `CLAUDE.md` nennt das neue Prüfskript.
- **AC-10:** Ein Nachweis-Kommentar an #229 nennt AC-47 und AC-48 sowie das Mitternachts-Kriterium einzeln mit Beleg (Test bzw. Vermerk je Angabe, Ausnahmen mit Grund); #229 bleibt offen.

## Scope

- Tests: neue und geänderte UI-Tests (Wirkungstests der AC-47-Angaben, Umstellung der AC-48-Stellen, `KarteWocheUITests`
  samt Tageswechsel), Unit-Tests nur wo eine Wirkung ohne Oberfläche belegt wird, Diensttests in `server/test/`.
- Paare: neue Varianten in `Contracts/deliveries/vertrag/*.json`, bei Bedarf Beschreibung in `DOCS/vertrag/lieferformat.md`.
- Prüfskripte: `Tests/release/test-wirkungstabelle.sh`, `Tests/release/test-229-6-paare.sh`, neu
  `Tests/release/test-229-7-feste-uhr.sh`.
- Doku: `DOCS/vertrag/wirkungstabelle.md`, `CLAUDE.md` (Prüfskript).
- App-Code: nur fehlende Prüfwerte über `.testProbe(_:)` oder Kennungen, höchstens 250 Zeilen; keine sichtbare Änderung,
  keine neuen Abhängigkeiten, keine neuen Berechtigungen, keine AppStorage-Schlüssel.
- Nicht im Scope: AC-49, AC-50, AC-8/AC-18 (Runde 8), #230.

## Test Plan

1. Rot zuerst: geschärfte Prüfskripte (`test-wirkungstabelle.sh`, `test-229-6-paare.sh`, `test-229-7-feste-uhr.sh`)
   scheitern am Stand 7218bc1 mit den offenen Angaben, Handtext-Stellen und Seed-Starts ohne feste Uhr; neue
   Wirkungstests scheitern, solange die Variante fehlt; Tageswechsel-Test rot, solange die Klasse ohne feste Uhr läuft.
2. Grün: Varianten, Umstellungen und feste Uhr; Prüfskripte grün; Diensttests `node --test` mit Wegwerf-Postgres;
   `Scripts/test-vertrag.sh`.
3. UI-Läufe auf `feat229-runde7` über die Skripte mit Sperren, `UITEST_NO_RETRY=1`: jede geänderte Klasse einmal ganz,
   `KarteWocheUITests` ganz (nicht über Mitternacht), Tageswechsel-Gegenprobe in Wegwerf-Kopie.
4. Unit-Suite über das Qualitätstor.

## Definition of Done

- AC-1 bis AC-10 erfüllt und einzeln mit Protokoll belegt (`DOCS/artifacts/feat-229-runde7-abdeckung-paare/`).
- Adversary VERIFIED, Qualitätstor grün, `/60-validate` PASS.
- Ausgeliefert mit „Teil von #229“, #229 offen, Nachweis-Kommentar gesetzt, Simulator `feat229-runde7` gelöscht.

## Grenzen

Nur Runde 7. Kein Beginn von #230. Schwere Läufe nur über `Scripts/mit-sperren.sh` (bzw. die Skripte, die die Sperren
selbst nehmen); #267 hat Vorrang, zwischen eigenen langen Läufen mindestens 2 Minuten Lücke; keine langen Läufe über
Mitternacht. Gemeinsamen Simulator „iPhone 17 Pro“ nie leeren; eigener Simulator `feat229-runde7`, am Ende löschen.
Unversionierte Dateien unter `.claude/` nicht einchecken.
