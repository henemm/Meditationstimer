# Adversary Dialog — fix-287-karten-erinnerung-text
Spec: DOCS/specs/bugfix/fix-287-karten-erinnerung-text.md
Datum: 2026-12-15
Basis: 94847c92 (Diff: 4 Dateien laut Auftrag plus Doku/Belege)

## Checkliste
- [x] **Input:** Karten-Ziel bei beliebigem lookbackHours und Wochentagen. PROVEN: Zweig prüft nur `target`, nicht `hoursInactive`/Tage; Test mit 1 h, 12 h, täglich und Mo/Mi.
- [x] **Output:** Tage, Uhrzeit, neue Bedingung in App-Sprache. PROVEN: Rahmen `%@ at %@ if %@` unverändert; Bilder liste-de.png ("Täglich um 21:30 wenn an diesem Tag noch kein Eintrag da ist") und liste-en.png ("Daily at 9:30 PM if there is no entry for that day yet").
- [x] **Side effects:** keine. PROVEN: Diff in SmartReminder.swift nur in `description` (+5/-2 netto 7 Zeilen); einziger Aufrufer `SmartRemindersView.swift:362` (Anzeige); keine Änderung an Planung, Mitteilungstext, Speicherung, Berechtigungen, AppStorage.
- [x] **AC-1:** PROVEN. UI-Test grün auf de und en (Rohprotokolle ui-de/ui-en: je "Executed 1 test, with 0 failures"), vorher rot mit altem Text "keine Meditation" (test-red-output.txt). Bilder zeigen die Zeile.
- [x] **AC-2:** PROVEN. Zwei Unit-Tests (täglich, Mo/Mi; je 1 h und 12 h), rot vorher, 5/5 grün nachher.
- [x] **AC-3:** PROVEN. Gegenprobe Meditation, Atem, Workout mit/ohne Programm, NoAlc, ohne Ziel, Tracker, je 1 h und 12 h; vorher und nachher grün.
- [x] **AC-4:** PROVEN. Katalog-Eintrag mit de/en, Wortlaut gleich Spec; Test gegen beide lproj-Bundles mit hart kodiertem Wortlaut, vorher rot.

## Dialog

### Runde 1
**Adversary:** Alle Punkte gegen Code und Belege geprüft.
- Diff gelesen: neuer Zweig `if case .card? = target` steht vor dem `trackerName`-Zweig; übrige Zweige unverändert. Muster `.card?` auf `ReminderTarget?` mit assoziiertem Wert ist korrekt.
- Katalog: ein Schlüssel, `extractionState: manual`, beide Sprachen `translated`, Wortlaut stimmt mit Spec überein.
- Rot-Beleg: Unit rot (AC-2, AC-4 mit Merker "§fehlt§"), AC-3 schon vorher grün (wie Spec verlangt); UI de und en rot mit der alten Meditationsaussage. Die Tests fangen den Fehler also wirklich.
- Grün-Beleg: unit "Executed 5 tests, 0 failures"; ui-de und ui-en je 1 Test, 0 Failures; Tests/release/test-234-sprache.sh und test-229-6-paare.sh von mir ausgeführt: bestanden.
- Bilder angesehen: beide Sprachen zeigen die Schlaf-Check-Zeile mit neuer Bedingung, nichts über Meditation; NoAlc-Zeile daneben unverändert.
- Verwendung von `description`: nur `SmartRemindersView.swift:362` für SmartReminder; die übrigen Treffer gehören zu anderen Typen (Presets, Workout, Atem).
**Implementierer:** keine Rückfrage nötig.

### Runde 2
**Adversary:** Nachfassen an den schwächsten Beweisen.
- Schwach 1: Unit-Tests AC-2/AC-3 bilden den Erwartungswert über `appText` im Katalog statt festem Wortlaut; ein falscher Katalogtext würde dort nicht auffallen. Gedeckt durch AC-4 (fester Wortlaut je lproj) und den UI-Test über `UITestCatalog` plus Bilder. Unit-Läufe laufen nur in der Simulatorsprache (de laut Rotprotokoll); Englisch deckt der AC-4-Test über lproj und der UI-Lauf en. Nicht widerlegt (F001, LOW).
- Schwach 2: Der UI-Test prüft nur Karten-Bedingung vorhanden und Meditation-Sätze abwesend, nicht Tage/Uhrzeit. Diese deckt der Unit-Test AC-2 (Mo, Mi, 21:30) und das Bild.
- Randfall: Karten-Ziel zusammen mit `trackerName` (nicht von Claude geliefert; Editor setzt Tracker nur mit trackerID): Karte gewinnt, Spec sagt "zuerst Ziel .card prüfen". Konsistent.
- Randfall hoursInactive 0 oder negativ: Karten-Zweig ignoriert den Wert, keine Formatierung mit Zahl, kein Absturz.
- Randfall Tracker-Gegenprobe: Mehrzahl-Schlüssel ohne deutsche Übersetzung wird im Test über denselben Bundle-Aufruf gebildet; dokumentierte bekannte Einschränkung, nicht Teil von #287.
- Regression Wortlaut: String-Katalog enthält keinen Doppelschlüssel (zwei Treffer = Schlüssel und en-Wert).
**Implementierer:** keine Rückfrage nötig.

## Befunde
Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Description: Unit-Tests AC-2/AC-3 leiten den Sollwert aus dem Katalog der laufenden Sprache ab; englischer Wortlaut der Beschreibung ist nur über AC-4 (lproj) und den en-UI-Lauf belegt.
  Evidence: LeanHealthTimerTests/ReminderKartenTextTests.swift:56-75
  Remediation: Optional; kein Handlungsbedarf, da AC-4 und UI-Lauf den Wortlaut fest prüfen.

Keine Befunde der Stufe MEDIUM oder höher.

## Belege
Code reference: Meditationstimer iOS/Models/SmartReminder.swift:138
Code reference: Meditationstimer iOS/Models/SmartReminder.swift:139
Code reference: Meditationstimer iOS/Localizable.xcstrings:10425
Code reference: LeanHealthTimerTests/ReminderKartenTextTests.swift:117
Code reference: LeanHealthTimerUITests/ReminderListUITests.swift:388

Confirmation: AC-1 CONFIRMED (UI-Test de und en grün, Bilder)
Confirmation: AC-2 CONFIRMED (Unit-Tests Zeilen 56 und 66)
Confirmation: AC-3 CONFIRMED (Unit-Tests Zeilen 80 und 102)
Confirmation: AC-4 CONFIRMED (Unit-Test Zeile 117, Katalog Zeile 10425)

## Herkunft der Vorbedingungen
Kein Sprachprofil-Tabelle angehängt. Herkunft der Ausgangslage der Tests:
- UI-Test: die Lieferung stammt aus dem Vertragspaar `vertrag/s10b-schlaf-check-taeglich.json` (Feld `delivery`), also dem echten Lieferformat, nicht handgeschrieben; Erinnerung wird von `ClaudeApply.applyReminder` mit Ziel `.card` und `activityType = .mindfulness` (Platzhalter) angelegt. Bedingung davor: Produktionscode setzt `target = .card` nur beim Anwenden einer Karten-Erinnerung. Test für diesen Weg: `testKartenErinnerungNenntKartenBedingung` (de und en, über Simulatorsprache gesteuert).
- Unit-Tests: Erinnerungen werden direkt konstruiert (Ziel Karte, Stunden 1/12, Tage); Sprache ist die des Simulators, Wortlaut je Sprache über lproj-Bundles.

## Verdict
**VERIFIED**

Alle Punkte der Checkliste belegt; Tests fangen den Fehler (rot vorher, grün nachher, de und en); keine Nebenwirkungen; nur ein LOW-Hinweis (F001). Die volle Unit-Suite folgt im Qualitätstor und wurde hier nicht erneut gelaufen.

## Geprüfte Dateien

- sha256:cc810628904d615cd877162b34733cfb52f5255c5e33b40ac1f733dd32387162  LeanHealthTimerTests/ReminderKartenTextTests.swift
- sha256:13a312affeeb7f035717530f03834453cf264d930631aac0287454040a55397a  LeanHealthTimerUITests/ReminderListUITests.swift
- sha256:a9e6af2e2edb294d24a3e4b737122c6a304b7bba9f3850915c60959ff34c0c27  Meditationstimer iOS/Localizable.xcstrings
- sha256:ed81f3062bbe09e309530f171227437248c8224b8af5e07a63e5d75132ca7089  Meditationstimer iOS/Models/SmartReminder.swift

## Prüfbasis

- base: 94847c9292b17fe8e199037db0f8d4cbb8f43078
- blob:8e4845727aaeda5debb1f6e40d035bb32722489b  LeanHealthTimerTests/ReminderKartenTextTests.swift
- blob:e4c7809e248f5e2c50887d90de8820c194a31a01  LeanHealthTimerUITests/ReminderListUITests.swift
- blob:f58a7b0847cc928e83c6d895d50f36a3c0dc4f60  Meditationstimer iOS/Localizable.xcstrings
- blob:8bb46d8138a9e2ec063767726800e2e84fd2a485  Meditationstimer iOS/Models/SmartReminder.swift
- fp:7e01796a2079eb6cc5159dabe54a4d5f2b67c608ad08389816b1c76863e551d4  LeanHealthTimerTests/ReminderKartenTextTests.swift
- fp:6f597ffe2d436eca7611d93c087f516c90380c183bd4aa52383874b94e6622a4  LeanHealthTimerUITests/ReminderListUITests.swift
- fp:ac1744b33be1b38d1b99760f13415ea20b1f8bf76349b028b52e7bea9b9a57a9  Meditationstimer iOS/Localizable.xcstrings
- fp:b3f251655d4819bd32daa4c9e6c6e01bdce2692d4f1584b83a76bd9fb209649a  Meditationstimer iOS/Models/SmartReminder.swift

## Geprüfte Dateien

- sha256:cc810628904d615cd877162b34733cfb52f5255c5e33b40ac1f733dd32387162  LeanHealthTimerTests/ReminderKartenTextTests.swift
- sha256:13a312affeeb7f035717530f03834453cf264d930631aac0287454040a55397a  LeanHealthTimerUITests/ReminderListUITests.swift
- sha256:a9e6af2e2edb294d24a3e4b737122c6a304b7bba9f3850915c60959ff34c0c27  Meditationstimer iOS/Localizable.xcstrings
- sha256:ed81f3062bbe09e309530f171227437248c8224b8af5e07a63e5d75132ca7089  Meditationstimer iOS/Models/SmartReminder.swift

## Prüfbasis

- base: 94847c9292b17fe8e199037db0f8d4cbb8f43078
- blob:8e4845727aaeda5debb1f6e40d035bb32722489b  LeanHealthTimerTests/ReminderKartenTextTests.swift
- blob:e4c7809e248f5e2c50887d90de8820c194a31a01  LeanHealthTimerUITests/ReminderListUITests.swift
- blob:f58a7b0847cc928e83c6d895d50f36a3c0dc4f60  Meditationstimer iOS/Localizable.xcstrings
- blob:8bb46d8138a9e2ec063767726800e2e84fd2a485  Meditationstimer iOS/Models/SmartReminder.swift
- fp:7e01796a2079eb6cc5159dabe54a4d5f2b67c608ad08389816b1c76863e551d4  LeanHealthTimerTests/ReminderKartenTextTests.swift
- fp:6f597ffe2d436eca7611d93c087f516c90380c183bd4aa52383874b94e6622a4  LeanHealthTimerUITests/ReminderListUITests.swift
- fp:ac1744b33be1b38d1b99760f13415ea20b1f8bf76349b028b52e7bea9b9a57a9  Meditationstimer iOS/Localizable.xcstrings
- fp:b3f251655d4819bd32daa4c9e6c6e01bdce2692d4f1584b83a76bd9fb209649a  Meditationstimer iOS/Models/SmartReminder.swift
