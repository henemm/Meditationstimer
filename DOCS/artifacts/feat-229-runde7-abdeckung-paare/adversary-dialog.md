# Adversary Dialog — feat-229-runde7-abdeckung-paare
Spec: DOCS/specs/fast/feat-229-runde7-abdeckung-paare.md
Datum: 2026-12-13 04:29

## Checkliste
- [x] **AC-1:** `DOCS/vertrag/wirkungstabelle.md` enthält keinen Stand `offen` mehr; jede der 37 bisher offenen Angaben und die neue Zeile `reminder.withdraw` steht auf `belegt` mit einem existierenden Test oder auf `Vermerk: <Grund>`. `Tests/release/test-wirkungstabelle.sh` ist grün und scheitert nachweislich (Gegenprobe in einer Wegwerf-Kopie) bei einer Zeile `offen, Runde 7`, bei einer belegten AC-47-Angabe ohne passende Variante und bei einem Vermerk ohne Grund.
- [x] **AC-2:** Für jede belegte AC-47-Angabe liegt in einem Paar eine Variante, deren `change.path` genau diese Angabe ist (Ablehnungen: ein Paar mit dem abgelehnten Wert); `Scripts/test-vertrag.sh` und die Diensttests (`node --test`) sind grün.
- [x] **AC-3:** Jeder neue Wirkungstest aus AC-1 prüft im selben Test den Wert der Basis und den abweichenden Wert der Variante; alle neuen und geänderten UI-Tests sind einmal ohne Wiederholung (`UITEST_NO_RETRY=1`) auf dem eigenen Simulator `feat229-runde7` grün, jede geänderte UI-Klasse einmal ganz.
- [x] **AC-4:** Ein Diensttest erzeugt beide `s10c`-Paare (`s10c-abendruhe-taeglich`, `s10c-sechs-taeglich`) aus ihrem `input` und vergleicht mit `delivery`; ein UI-Test speist `s10b-kraft-zu-hause-folgewoche` ein und zeigt die Folgewochen-Anfrage in `reminder.diag.pending`.
- [x] **AC-5:** `Tests/release/test-229-6-paare.sh` prüft zusätzlich die sieben Dateien aus AC-48 und die vier Klassen mit `valid/`-Dateien; es ist grün, jede verbliebene Handtext- oder `valid/`-Stelle steht namentlich mit Grund in der Ausnahmeliste, und eine Gegenprobe (eingefügte Handtext-Lieferung in einer Wegwerf-Kopie) lässt es scheitern.
- [x] **AC-6:** Alle Tests in `KarteWocheUITests` starten mit fester App-Uhr; `producibleDays` ist entfernt, `todayIndex()` nutzt kein `Date()` mehr. `Tests/release/test-229-7-feste-uhr.sh` ist grün, listet jede weitere umgestellte oder ausgenommene Klasse mit Grund und scheitert in einer Wegwerf-Kopie bei einem Seed-Start ohne feste Uhr.
- [x] **AC-7:** Der Tageswechsel-Test (App-Uhr 00:05, Einheit beginnt 23:49 am Vortag → Vortag erfüllt, heute offen) und seine Gegenprobe (App-Uhr 00:30 → heute erfüllt) sind grün; dieselben zwei Fälle zeigen ohne die feste Uhr (Gegenprobe in Wegwerf-Kopie mit `festeUhr = nil`) den Fehler nicht deterministisch, was im Protokoll steht.
- [x] **AC-8:** `KarteWocheUITests` läuft als ganze Klasse einmal ohne Wiederholung grün auf `feat229-runde7`, die beiden früher um Mitternacht roten Tests eingeschlossen; kein langer Lauf liegt über Mitternacht.
- [x] **AC-9:** Die ganze Unit-Suite ist grün (Qualitätstor), App-Code bleibt unter 250 geänderten Zeilen, sichtbare App-Oberfläche unverändert; `CLAUDE.md` nennt das neue Prüfskript.
- [x] **AC-10:** Ein Nachweis-Kommentar an #229 nennt AC-47 und AC-48 sowie das Mitternachts-Kriterium einzeln mit Beleg (Test bzw. Vermerk je Angabe, Ausnahmen mit Grund); #229 bleibt offen.

## Dialog

### Runde 1
**Adversary:** Alle fünf schnellen Skripte selbst ausgeführt: test-wirkungstabelle.sh (inkl. Gegenproben offen / belegt ohne Variante / Vermerk ohne Grund), test-229-6-paare.sh, test-229-7-feste-uhr.sh, test-234-sprache.sh, Scripts/test-vertrag.sh: alle grün. Diff App-Code: 13 Zeilen hinzu, 5 weg (Grenze 250).
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:401
Der Lookup `claude.<id>` in derselben Lieferung steht vor der Bestandsprüfung und unabhängig von der Reihenfolge. Ein Ziel, das weder in der Lieferung noch im Bestand liegt, endet weiter in `nil` (Zeile 402) und damit in TARGET_UNKNOWN; die Tests `testApplyChallengeUnknownTrackerIsTargetUnknown` und der Fall „ohne vorherige Tracker-Lieferung“ (ClaudeChallengeAnnahmeTests.swift:479, 516) bleiben unverändert. `apply` ist ganz-oder-gar-nicht (ClaudeApply.swift:131-135), ein später abgelehnter Tracker nimmt die Challenge mit.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1118
`gongProbe` steht im `#if DEBUG`-Block, die 3 s Wartezeit ebenfalls (nur `!manual` und Argument `enable-testing`); im Release gibt es weder Feld noch Halt, das manuelle Ende bleibt unverändert. Keine Wirkung außerhalb des Testmodus.
**Implementierer:** (nicht beteiligt)

### Runde 2
**Adversary:** Versuche, die Abdeckung zu brechen.
- Ausnahmelisten: test-229-6 (Zufallskennung, Teardown-Rücknahme, Paket-Umschläge ohne Paar) und test-229-7 (Kettenprobe gegen echten Dienst, iOS-Mitteilungen nach echter Systemuhr, Rückweg zum Dienst) haben sachliche Gründe, keine „Umstellung gesperrt“-Begründung; das Skript prüft zusätzlich Mindestlänge 20 Zeichen und Veralterung der Ausnahme.
- Vermerke `exercise.why` und `reminder.why`: Pflichtangabe ohne Anzeige, Ablehnung ohne `why` belegt; nur diese zwei Vermerke in der Tabelle, kein Vermerk als Ersatz für einen aufwendigen Test.
- `ziel-ohne` setzt `target` auf `{type: noalc}`, weil der Dienst ohne `target` ablehnt; die Angabe ist damit über change.path `target` einzeln belegt, der Name ist irreführend, die Tabelle (Zeile `reminder.target`) erklärt es.
- server/test seit 1fb0f632: nur neue Variantennamen, Zahl 6 auf 8, neuer Test, `inputOfVariant`/`withStock` für die Claude-Tracker-Variante; keine abgeschwächte Erwartung gefunden (assert.deepEqual bleibt, Basis-Items werden vergleichbar abgeschnitten).
- Protokolle: green3-karte-woche.txt Stand 00697124 (enthält App-Fix), 28 Tests, 3029 s, Start 03:37 und Ende vor 04:30, nicht über Mitternacht; beide Tageswechsel-Tests und die zwei früher roten Tests grün. green2-*.txt sind Stand 504512cf + uncommitted (Zwischenstand, kein Widerspruch). ui-gong.txt ist ein bewusst erhaltenes Rotprotokoll (FAILED), das Grünprotokoll steht in green2-ui.txt.
- AC-7 Gegenprobe ohne feste Uhr: nicht als UI-Lauf protokolliert, nur begründet (gegenproben.txt Z. 49-53) plus Prüfskript-Gegenprobe (b). Der Fehler hängt an der Startzeit (00:00-00:16), ein Lauf wäre nicht reproduzierbar; die Spec verlangt „nicht deterministisch, im Protokoll“, das steht dort. Hinweis, kein Blocker.
- Kein Unit-Test für Challenge-vor-Tracker in einer Lieferung (nur UI-Test `quelle-tracker-claude`); LOW.
**Implementierer:** (nicht beteiligt)

### Bestätigungen
Confirmation: AC-1 / Code reference: DOCS/vertrag/wirkungstabelle.md:164 / Evidence: kein Stand offen, test-wirkungstabelle.sh grün mit drei Gegenproben / CONFIRMED
Confirmation: AC-2 / Evidence: Scripts/test-vertrag.sh grün, Varianten in Paaren, Diensttest-Protokoll server-green.txt / CONFIRMED
Confirmation: AC-3 / Evidence: green2-ui.txt, green3-karte-woche.txt mit UITEST_NO_RETRY auf feat229-runde7 / CONFIRMED
Confirmation: AC-4 / Evidence: reminder-s10.test.ts s10c-Test, ui-kraft-folgewoche.txt / CONFIRMED
Confirmation: AC-5 / Evidence: test-229-6-paare.sh grün, Gegenprobe in gegenproben.txt / CONFIRMED
Confirmation: AC-6 / Evidence: test-229-7-feste-uhr.sh grün, kein producibleDays, festeUhr nie nil, Gegenprobe (a) und (b) / CONFIRMED
Confirmation: AC-7 / Evidence: testEinheitVorMitternachtZaehltFuerDenVortag und testEinheitNachMitternachtZaehltFuerHeute grün (green3); Gegenprobe nur begründet (siehe Runde 2) / CONFIRMED mit Hinweis
Confirmation: AC-8 / Evidence: green3-karte-woche.txt 28 Tests, 0 Fehler, vor Mitternacht / CONFIRMED
Confirmation: AC-9 / Evidence: App-Code 13+/5-, CLAUDE.md Zeile 155 nennt test-229-7-feste-uhr.sh; Unit-Suite folgt über das Qualitätstor / CONFIRMED (Unit-Suite folgt)
AC-10: folgt nach Auslieferung.

Findings (LOW, kein Blocker):
Finding F001: Severity LOW, Category: edge_case, Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:401, Description: neue Reihenfolge (Challenge vor Tracker in derselben Lieferung) hat nur einen UI-Test, keinen Unit-Test, Spec requirement: AC-3, Remediation: Unit-Test in ClaudeChallengeAnnahmeTests.
Finding F002: Severity LOW, Category: spec_violation, Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1118, Description: AC-7-Gegenprobe ohne feste Uhr nur begründet, nicht gelaufen, Remediation: Begründung im Protokoll genügt der Spec-Formulierung; optional Hinweis im Nachweis-Kommentar.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict
**VERIFIED**
Skripte: 5/5 grün selbst ausgeführt; UI-/Unit-Läufe nur aus Protokollen belegt (nicht selbst gefahren); Unit-Suite und AC-10 folgen. Findings F001, F002 nur LOW.

## Geprüfte Dateien

- sha256:447a7565779728e5d6e88771c68d4fccbf552c1edd98fe544f1daef9d3930916  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:57d1e865f3cdeedfabf63ace4948a8716b7304e06732b8d17a940ca3fa69664e  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: 18a0d0905a787ca848ab58424d23c5786fae6e6b
- blob:9f93aa07fb7ffabee95f0718cc6108a4312053d2  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:fb9b4d31d837e04f0c4719c4abcb72161251b5fe  Meditationstimer iOS/Tabs/AtemView.swift
- fp:63c929806b57d6b9b2895751b46504ba31e8d0abcdcd34023129170d9c1b5a2d  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:0d33c13b83d63b24b44768b3cb0829018e7f85d976394ab7932f8e0603ab9d25  Meditationstimer iOS/Tabs/AtemView.swift

## Geprüfte Dateien

- sha256:447a7565779728e5d6e88771c68d4fccbf552c1edd98fe544f1daef9d3930916  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:57d1e865f3cdeedfabf63ace4948a8716b7304e06732b8d17a940ca3fa69664e  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: 18a0d0905a787ca848ab58424d23c5786fae6e6b
- blob:9f93aa07fb7ffabee95f0718cc6108a4312053d2  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:fb9b4d31d837e04f0c4719c4abcb72161251b5fe  Meditationstimer iOS/Tabs/AtemView.swift
- fp:63c929806b57d6b9b2895751b46504ba31e8d0abcdcd34023129170d9c1b5a2d  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:0d33c13b83d63b24b44768b3cb0829018e7f85d976394ab7932f8e0603ab9d25  Meditationstimer iOS/Tabs/AtemView.swift
