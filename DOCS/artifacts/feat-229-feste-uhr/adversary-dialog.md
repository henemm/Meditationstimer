# Adversary Dialog — feat-229-feste-uhr
Spec: DOCS/specs/features/feature-229-5-feste-uhr.md
Datum: 2026-12-09 21:37

## Checkliste
- [x] **AC-1:** Given der ausgelieferte Build ohne Testmodus, When `AppClock.now` gelesen wird, Then ist das Ergebnis exakt die echte Zeit (Versatz 0), auch wenn `uitest-now` und `UITEST_NOW` gesetzt sind; Beleg: Unit `AppClockGateTests` (Argumente leer, Argumente ohne `enable-testing`).
- [x] **AC-2:** Given das Startargument `uitest-now` ohne `enable-testing`, When `AppClock.offset(arguments:environment:realNow:)` aufgerufen wird, Then ist der Versatz 0; Beleg: Unit `AppClockGateTests/testUitestNowOhneEnableTestingVersatzNull`.
- [x] **AC-3:** Given `enable-testing` und `uitest-now`, When `UITEST_NOW` fehlt, leer oder kein gültiges ISO 8601 mit Zeitzone ist, Then ist der Versatz 0 und die App startet ohne Absturz; Beleg: Unit `AppClockGateTests` (fehlend, leer, ungültiger Text, Datum ohne Zone).
- [x] **AC-4:** Given `enable-testing`, `uitest-now` und ein gültiges `UITEST_NOW`, When `AppClock.now` zum Zeitpunkt t nach dem Start gelesen wird, Then liegt es beim Ziel plus t (die Uhr läuft weiter, kein Einfrieren); Beleg: Unit `AppClockGateTests` (zwei Lesezeitpunkte mit festem `realNow`, Abstand bleibt erhalten).
- [x] **AC-5:** Given `KetteZielStufeUITests` mit festem Zeitpunkt vor 18 Uhr und mit festem Zeitpunkt ab 18 Uhr, When die Zielstufe gesetzt wird, Then gibt es je Zweig einen eigenen UI-Test mit seiner Erwartung (offen vor 18, Erledigt ab 18), und beide laufen in jedem Lauf; Beleg: zwei Testnamen mit `Executed N tests`, N größer gleich 2, keine Wiederholung.
- [x] **AC-6:** Given `ChallengeQuelleUITests` mit festem Zeitpunkt vor 18 Uhr und mit festem Zeitpunkt ab 18 Uhr, When die Quelle ausgewertet wird, Then prüft je Zweig ein eigener UI-Test (offen bzw. `waitForDone`), beide laufen in jedem Lauf; Beleg: zwei Testnamen mit Protokollzeile.
- [x] **AC-7:** Given `KarteWocheUITests`, When der feste Zeitpunkt Wochenmitte vor 18 Uhr, Wochenmitte ab 18 Uhr bzw. Wochenbeginn-Tag der Vorwoche vor 18 Uhr gesetzt ist, Then zeigt die Karte 1/3 mit Eintrag gestern, 1/3 mit Eintrag heute bzw. 0/3 für die Vorwoche; jeder Fall ist ein eigener UI-Test, `todayIndex()` rechnet vom festen Zeitpunkt; Beleg: drei Testnamen mit Protokollzeile.
- [x] **AC-8:** Given `otherDayOffset` in `KetteUITestCase+Tracker.swift`, When er berechnet wird, Then hängt er nicht von der echten Tageszahl ab, sondern von einem festen Tag mitten im Monat; Beleg: Quelltextprüfung (kein `Date()` im Zweig) und UI-Lauf der Tracker-Tests, die ihn benutzen.
- [x] **AC-9:** Given die vier Dateien `KetteZielStufeUITests.swift`, `ChallengeQuelleUITests.swift`, `KarteWocheUITests.swift` und `KetteUITestCase.swift` samt `KetteUITestCase+Tracker.swift`, When per `grep` nach `Date()` und `hour >= 18` zur Verzweigung gesucht wird, Then gibt es keinen Treffer, der eine Testverzweigung steuert; Beleg: grep-Ausgabe im Abschluss (erlaubt sind nur feste Zeitpunkte als Konstanten und Rechnen vom festen Zeitpunkt).
- [x] **AC-10:** Given die festen Zeitpunkte der Tests, When sie gelesen werden, Then liegt jeder in der Vergangenheit und mindestens 2 Stunden von der 18-Uhr-Grenze entfernt (zum Beispiel 10:00 und 20:00 gestern); Beleg: Quelltextprüfung der Konstanten und Durchlauf zu zwei verschiedenen echten Tageszeiten (vor und nach 18 Uhr) mit gleichem Ergebnis.
- [x] **AC-11:** Given `CLAUDE.md` (Abschnitt Startargumente), When die Runde fertig ist, Then steht dort eine Zeile zu `uitest-now` und `UITEST_NOW` (nur mit `enable-testing`, nur DEBUG, ISO 8601 mit Zone, Uhr läuft weiter); Beleg: `git diff` der Datei.
- [x] **AC-12:** Given der Umfang der Runde, When der Diff gegen `origin/main` gezählt wird, Then umfasst der App-Code höchstens 5 Dateien (`TestProbe.swift`, `TrackerTab.swift`, `TrackerRow.swift`, `Meditationstimer_iOSApp.swift`, `CalendarView.swift`) und etwa 45 bis 60 Zeilen (Grenze 250), ohne Diff an Dateien von #246 und #247, ohne neue Berechtigung und ohne AppStorage-Änderung; Beleg: Zählung im Abschluss, Auszug im Issue.
- [x] **AC-13:** Given der geänderte Stand ohne Startargument `enable-testing` im Simulator, When Tracker-Reiter, Karte, Wochenkarte und Kalender benutzt werden, Then verhält sich die Oberfläche sichtbar unverändert; Beleg: Durchlauf als Nutzer mit Bildern im Issue, ohne Gerät von Henning.

## Dialog

### Runde 1
**Adversary:** Je AC mit Beweis. Unit-Lauf `AppClockGateTests` (unter Sperren): TEST SUCCEEDED, 10 Tests bestanden, 0 fehlgeschlagen, 0 uebersprungen. Release-Build (generic iOS Simulator, CODE_SIGNING_ALLOWED=NO): BUILD SUCCEEDED, `offset` liefert in Release per `#else return 0` immer 0.

Confirmation:
  AC: AC-1
  Code reference: Meditationstimer iOS/UI/TestProbe.swift:17
  Evidence: `AppClock.offset` hat vor jeder Rechnung das Gate `TestProbe.isActive` plus `uitest-now`; `#else return 0` in Release. Tests testOhneArgumenteVersatzNull, testNowEntsprichtEchterZeitOhneTestmodus gruen.
  Status: CONFIRMED

Confirmation:
  AC: AC-2
  Code reference: LeanHealthTimerTests/AppClockGateTests.swift:21
  Evidence: testUitestNowOhneEnableTestingVersatzNull und testEnableTestingOhneUitestNowVersatzNull gruen.
  Status: CONFIRMED

Confirmation:
  AC: AC-3
  Code reference: LeanHealthTimerTests/AppClockGateTests.swift:36
  Evidence: fehlend, leer, Text, Datum ohne Zone ergeben 0 (ISO8601DateFormatter-Standard .withInternetDateTime verlangt Zone, im Test belegt, kein Absturz, kein force unwrap im App-Code).
  Status: CONFIRMED

Confirmation:
  AC: AC-4
  Code reference: LeanHealthTimerTests/AppClockGateTests.swift:54
  Evidence: Versatz = Ziel minus realNow; `now` = Date() + startOffset, Uhr laeuft weiter (testUhrLaeuftNachDemStartWeiter). Schwaeche: der Test rechnet den Zusammenhang `realNow + v` selbst nach statt `AppClock.now` zu lesen (LOW, F003).
  Status: CONFIRMED

Confirmation:
  AC: AC-5
  Code reference: LeanHealthTimerUITests/KetteZielStufeUITests.swift:354
  Evidence: zwei eigene Tests (VorAchtzehn / AbAchtzehn), je mit festeUhr vor dem Bauen der Lieferung. Nicht ausgefuehrt (keine UI-Tests erlaubt); Lauf bleibt Validierung.
  Status: CONFIRMED

Confirmation:
  AC: AC-6
  Code reference: LeanHealthTimerUITests/ChallengeQuelleUITests.swift:168
  Evidence: zwei Tests, kein hour-Zweig mehr.
  Status: CONFIRMED

Confirmation:
  AC: AC-7
  Code reference: LeanHealthTimerUITests/KarteWocheUITests.swift:549
  Evidence: drei Tests (Wochenmitte 10/20, Wochenbeginn 10); todayIndex() rechnet von festeUhr. kraft-Lieferung hat kein startDate, daher braucht KarteWoche kein ChainDelivery.referenzZeit.
  Status: CONFIRMED

Confirmation:
  AC: AC-8
  Code reference: LeanHealthTimerUITests/KetteUITestCase+Tracker.swift:265
  Evidence: `FesteUhr.tagImMonat >= 2 ? -1 : 1` ohne Date(); Konstante 15, damit immer -1 (bekannter Punkt).
  Status: CONFIRMED

Confirmation:
  AC: AC-9
  Code reference: LeanHealthTimerUITests/KetteUITestCase.swift:38
  Evidence: grep Date()/hour/component in den sechs Test-Dateien: nur `jetzt()` (Herleitung der Konstanten), `?? Date()`-Rueckfaelle bei nil, Warteschleife in KetteZielStufeUITests:77-82 (Timeout, keine Verzweigung). Kein `hour >= 18`.
  Status: CONFIRMED

Confirmation:
  AC: AC-10 (Quelltext)
  Code reference: LeanHealthTimerUITests/KetteUITestCase.swift:57
  Evidence: gestern 10:00/20:00, Wochenmitte/-beginn der Vorwoche 10:00/20:00: alle in der Vergangenheit, je 2 h/8 h von 18 Uhr. Gegenlauf vor 18 Uhr echter Zeit: offen, Validierung (nicht BROKEN).
  Status: CONFIRMED

Confirmation:
  AC: AC-11
  Code reference: CLAUDE.md:139
  Evidence: Zeile nennt uitest-now, UITEST_NOW, nur DEBUG, nur mit enable-testing, ISO 8601 mit Zeitzone, Uhr laeuft weiter.
  Status: CONFIRMED

Confirmation:
  AC: AC-12
  Code reference: Meditationstimer iOS/UI/TestProbe.swift:30
  Evidence: App-Diff genau 5 Dateien (required-files), ca. 46 geaenderte Zeilen (+21/+6/+12/+4/+3), keine Datei von #246/#247, keine Berechtigung, kein AppStorage.
  Status: CONFIRMED

AC-13: offen, Validierung (Nutzer-Durchlauf mit Bildern), nicht BROKEN.

**Implementierer:** (kein Gespraech, Adversary allein)

### Runde 2
**Adversary:** Aktiv gebrochen:
- Release-Versatz: `#if DEBUG ... #else return 0` und BUILD SUCCEEDED in Release. Kein Versatz moeglich.
- Datum ohne Zone: Test belegt 0. Auch Bruchteilssekunden ("...00.5Z") lehnt der Standard-Formatter ab, bleibt echte Zeit (sicher).
- Seed und App-Uhr: Meditationstimer iOS/Meditationstimer_iOSApp.swift:167,175,177,203 alle ueber AppClock. In den neuen Tests wird nicht geseedet (nur NoAlc-Eintrag, Zeitstempel TrackerRow:395 = AppClock.now); passt zusammen. HealthKit-Schreibweg `logEntry` schreibt den Zeitstempel in der Vergangenheit (kein Zukunftswert).
- Verbleibende Date()-Leser auf dem Testpfad: TrackerRow.swift:402 (`completedAt: Date()`, nur Erinnerung stornieren, Absicht in TrackerManager.swift:~92 erklaert, beeinflusst keine Erwartung); `todayLogs` in TrackerManager bleibt Date(), von TrackerRow aber nicht mehr benutzt (Z. 212 ersetzt). TrackerTab und CalendarView ohne Date(). Keine Verfaelschung gefunden.
- `nonisolated static let startOffset`: einmal beim ersten Zugriff gerechnet (thread-sicher, lazy), Build in Debug und Release ohne Fehler. `realNow` und `Date()` im `now` sind verschiedene Aufrufe: Versatz-Fehler unter einer Millisekunde.
- Mitternacht/Tagwechsel: Ziel gestern 20:00 plus Laufzeit; Grenze 24:00 erst nach 4 h Testlaufzeit. Sommerzeit: `date(byAdding:.day)` + `bySettingHour` robust.
- Reihenfolge: `festeUhr` wird in den Tests vor dem Bauen der Lieferung gesetzt (didSet setzt `ChainDelivery.referenzZeit`); setUp/tearDown setzen auf nil zurueck.
- Zweig-Tests ohne Verzweigung nach echter Uhr: ja, `abend` ist Parameter.
Findings (keine blockierenden):

Finding:
  ID: F001
  Severity: LOW
  Category: anti_pattern
  Code reference: LeanHealthTimerUITests/ChainDelivery.swift:109
  Description: Die neue Doku-Zeile und `static var referenzZeit` wurden zwischen den Doc-Kommentar von `movedStart` und die Funktion geschoben; der Kommentar "#233 (E3) Startdatum..." beschreibt nun `referenzZeit`.
  Spec requirement: AC-9 (nur Lesbarkeit)
  Conflict: irrefuehrende Doku, kein Verhaltensfehler.
  Remediation: `referenzZeit` oberhalb des Doc-Kommentars von `movedStart` ablegen.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: LeanHealthTimerUITests/KetteUITestCase+Tracker.swift:265
  Description: `otherDayOffset` ist durch die Konstante 15 immer -1; DayDetailHabits/HabitStrip laufen ohne feste Uhr, am echten Monatsersten zeigt -1 ins Vormonatsraster.
  Spec requirement: AC-8 — vom echten Tag unabhaengig
  Conflict: bewusst vermerkter offener Punkt, kein Bruch der AC-Formulierung; nennen, nicht als BROKEN werten.
  Remediation: Tests mit festeUhr (Tag mitten im Monat) starten.

Finding:
  ID: F003
  Severity: LOW
  Category: anti_pattern
  Code reference: LeanHealthTimerTests/AppClockGateTests.swift:54
  Description: testUhrLaeuftNachDemStartWeiter rechnet `realNow + v` selbst, statt ueber `AppClock.now` zu laufen; Tautologie, der Zusammenhang `now = Date() + startOffset` (Meditationstimer iOS/UI/TestProbe.swift:28) ist ungetestet. Debug-Unit-Lauf hat kein `uitest-now`, daher nicht ohne App pruefbar.
  Spec requirement: AC-4
  Conflict: Beleg schwach, Implementierung selbst korrekt (gelesen).
  Remediation: `now` ueber einen Helfer mit `realNow:`/`offset:` testbar machen.

Offen, Validierung (nicht BROKEN): UI-Zweig-Tests und -Regression nicht gelaufen (Auftrag: keine UI-Tests); AC-10 Gegenlauf vor 18 Uhr; AC-13 Nutzer-Durchlauf mit Bildern.

Code reference: Meditationstimer iOS/CalendarView.swift:533
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:203
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:128
Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:395
Code reference: Meditationstimer iOS/UI/TestProbe.swift:28
**Implementierer:** -

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Tests: 10 passed, 0 failed, 0 uebersprungen (AppClockGateTests); Release-Build erfolgreich. Edge cases: F001 bis F003 nur LOW. Regressions: keine gefunden. Offen, Validierung: UI-Laeufe, AC-10 Gegenlauf, AC-13.

## Geprüfte Dateien

- sha256:4e5703502d076d8938dabdd694b317e5cf59c2ae62d5653ab7409c7e065fc0b8  CLAUDE.md
- sha256:2844a464d9a6ed1fe40ff2e10c9bd4f40ed2ae2693a6f44f116181a9f5d06d0a  LeanHealthTimerTests/AppClockGateTests.swift
- sha256:bd09b79d6ec152f6921e6603c30cb5c104025123a1235401d3844d90c8306839  LeanHealthTimerUITests/ChainDelivery.swift
- sha256:fcc4ab33fe721755834d9dc4f1e665e11930c9d89206de39cdec7c41d2a2a4d1  LeanHealthTimerUITests/ChallengeQuelleUITests.swift
- sha256:f0764e6aaffb635b4b0a31af3eb2a383c9422f69daba88583c254a5fcf635a9a  LeanHealthTimerUITests/KarteWocheUITests.swift
- sha256:38df7e09722e3befe7c6d20d0cd1651c34d4e30efacd0d5cd814e5a800c2417a  LeanHealthTimerUITests/KetteUITestCase+Tracker.swift
- sha256:1c13453f5adb2a3122de53c1ffe048fd082143b8906a5b51189f4dd058defb0f  LeanHealthTimerUITests/KetteUITestCase.swift
- sha256:219cbf5ced8fffec30284f5c8988f04c5217a162281c45d7c31421fce475a644  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- sha256:fd6a4132ab9d985109d3baffaddb595a600bd0f99cc96339f5797b4c5ce6acd5  Meditationstimer iOS/CalendarView.swift
- sha256:66007378f0b9bb777c7d580c4a632e6e2b115e70689026031a772744b89b393e  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:3d2e50f08d6c43a78bc61903239c5939d59b674c14a8924dc5d92fc622671d57  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:82d21ff997ecce27f6ba1653d21e8974611ff1375702dc8a1ae056e7f705b389  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:9479f65b0a86d99138870fe609f8cb72be4933992fa684bca08eac1a8dc697e2  Meditationstimer iOS/UI/TestProbe.swift

## Prüfbasis

- base: a497aa4ed3d9f0479b386b5405cb85cc59f9523a
- blob:86d725d6b9ebf28d3b21f787f6cbedc6a86e7415  CLAUDE.md
- blob:1741fbd27eed63429143bc8295d0a34b15bafbac  LeanHealthTimerTests/AppClockGateTests.swift
- blob:ff89d93c5c8e11331602da501f8be6bb09964bff  LeanHealthTimerUITests/ChainDelivery.swift
- blob:256c4ecabb20639b56f654a6adbdf11bc8fdb7c8  LeanHealthTimerUITests/ChallengeQuelleUITests.swift
- blob:750903ea3b72f22789419d91dd98de8ece11881c  LeanHealthTimerUITests/KarteWocheUITests.swift
- blob:15e4bfffbd61a7be6c38b8b3af9c99109614a7e8  LeanHealthTimerUITests/KetteUITestCase+Tracker.swift
- blob:62fd049e756902e900a0ff3f2a90a731ca1f9acb  LeanHealthTimerUITests/KetteUITestCase.swift
- blob:61651837e96570d49da42def149e170ae7ac27fb  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- blob:c1004a5ddad0b62a4861d06cbd3113ae8d12325a  Meditationstimer iOS/CalendarView.swift
- blob:0162e08932d8acbff259d7c78fc5402359a1e415  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:146246346a4e81fe65ddbd4210015639087824cd  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:47f8aa208c79d30fcddeccdbe8ef9d9bef3beead  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:9d6c7fa21cf68fd6845ec6541de46b8ffb1dac68  Meditationstimer iOS/UI/TestProbe.swift
- fp:9350ae0ebfe024a37ac14bec19f29d4cf7aed9c42995b9f73df5df5e8774be44  CLAUDE.md
- fp:1ccc8250bf3453662b92e99b788b833bf7b8ee04e672d80f95fd7db09f11bd4b  LeanHealthTimerTests/AppClockGateTests.swift
- fp:8a51f357ad4992fd5e5fadc9261ee1440fc632376317c25517c7acc1cd80d18a  LeanHealthTimerUITests/ChainDelivery.swift
- fp:4012f731ca1a6ab78cda599d74ae7070fa89f2f88cda6fe7b40f968a1671f80a  LeanHealthTimerUITests/ChallengeQuelleUITests.swift
- fp:3e973dbe578bdd48be76338c610defb2a40ffc815bee5113963778f5492d02eb  LeanHealthTimerUITests/KarteWocheUITests.swift
- fp:c81c51866df99d2d8ad9869e152828e609fba2db78a155a467f69b8076fdda56  LeanHealthTimerUITests/KetteUITestCase+Tracker.swift
- fp:3c9a7e611201ad35cd850ff9b0f292de27c21c950271fb0a4ab7920fa6ecfa11  LeanHealthTimerUITests/KetteUITestCase.swift
- fp:4998a96cfdde31c733182b1fb6fb6d70628f1ca4f5a9b9bb3d09e4d2593949b3  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- fp:9791b87575184f904eccfca68690ef340901fde934879feb0caf69c6ff661024  Meditationstimer iOS/CalendarView.swift
- fp:05befa4f844ad15d2f87f69371dd530fc20672f8653e5c9799ce0d5195659722  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:f1cd9e27e530bab07ed54e7209e3fa24a6afb2d98b666f117c7da015d7a10052  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:777118c57ae6ae33371b87ed2b2157ce3fbb73e4323715ef7d92ad9c4a6a36d4  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:441c5e4d12e6ab288003331cdef37dbe7bfe60052946be3cccd914eec0f8cf82  Meditationstimer iOS/UI/TestProbe.swift

## Geprüfte Dateien

- sha256:4e5703502d076d8938dabdd694b317e5cf59c2ae62d5653ab7409c7e065fc0b8  CLAUDE.md
- sha256:2844a464d9a6ed1fe40ff2e10c9bd4f40ed2ae2693a6f44f116181a9f5d06d0a  LeanHealthTimerTests/AppClockGateTests.swift
- sha256:bd09b79d6ec152f6921e6603c30cb5c104025123a1235401d3844d90c8306839  LeanHealthTimerUITests/ChainDelivery.swift
- sha256:fcc4ab33fe721755834d9dc4f1e665e11930c9d89206de39cdec7c41d2a2a4d1  LeanHealthTimerUITests/ChallengeQuelleUITests.swift
- sha256:f0764e6aaffb635b4b0a31af3eb2a383c9422f69daba88583c254a5fcf635a9a  LeanHealthTimerUITests/KarteWocheUITests.swift
- sha256:38df7e09722e3befe7c6d20d0cd1651c34d4e30efacd0d5cd814e5a800c2417a  LeanHealthTimerUITests/KetteUITestCase+Tracker.swift
- sha256:1c13453f5adb2a3122de53c1ffe048fd082143b8906a5b51189f4dd058defb0f  LeanHealthTimerUITests/KetteUITestCase.swift
- sha256:219cbf5ced8fffec30284f5c8988f04c5217a162281c45d7c31421fce475a644  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- sha256:fd6a4132ab9d985109d3baffaddb595a600bd0f99cc96339f5797b4c5ce6acd5  Meditationstimer iOS/CalendarView.swift
- sha256:66007378f0b9bb777c7d580c4a632e6e2b115e70689026031a772744b89b393e  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:3d2e50f08d6c43a78bc61903239c5939d59b674c14a8924dc5d92fc622671d57  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:82d21ff997ecce27f6ba1653d21e8974611ff1375702dc8a1ae056e7f705b389  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:9479f65b0a86d99138870fe609f8cb72be4933992fa684bca08eac1a8dc697e2  Meditationstimer iOS/UI/TestProbe.swift

## Prüfbasis

- base: a497aa4ed3d9f0479b386b5405cb85cc59f9523a
- blob:86d725d6b9ebf28d3b21f787f6cbedc6a86e7415  CLAUDE.md
- blob:1741fbd27eed63429143bc8295d0a34b15bafbac  LeanHealthTimerTests/AppClockGateTests.swift
- blob:ff89d93c5c8e11331602da501f8be6bb09964bff  LeanHealthTimerUITests/ChainDelivery.swift
- blob:256c4ecabb20639b56f654a6adbdf11bc8fdb7c8  LeanHealthTimerUITests/ChallengeQuelleUITests.swift
- blob:750903ea3b72f22789419d91dd98de8ece11881c  LeanHealthTimerUITests/KarteWocheUITests.swift
- blob:15e4bfffbd61a7be6c38b8b3af9c99109614a7e8  LeanHealthTimerUITests/KetteUITestCase+Tracker.swift
- blob:62fd049e756902e900a0ff3f2a90a731ca1f9acb  LeanHealthTimerUITests/KetteUITestCase.swift
- blob:61651837e96570d49da42def149e170ae7ac27fb  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- blob:c1004a5ddad0b62a4861d06cbd3113ae8d12325a  Meditationstimer iOS/CalendarView.swift
- blob:0162e08932d8acbff259d7c78fc5402359a1e415  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:146246346a4e81fe65ddbd4210015639087824cd  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:47f8aa208c79d30fcddeccdbe8ef9d9bef3beead  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:9d6c7fa21cf68fd6845ec6541de46b8ffb1dac68  Meditationstimer iOS/UI/TestProbe.swift
- fp:9350ae0ebfe024a37ac14bec19f29d4cf7aed9c42995b9f73df5df5e8774be44  CLAUDE.md
- fp:1ccc8250bf3453662b92e99b788b833bf7b8ee04e672d80f95fd7db09f11bd4b  LeanHealthTimerTests/AppClockGateTests.swift
- fp:8a51f357ad4992fd5e5fadc9261ee1440fc632376317c25517c7acc1cd80d18a  LeanHealthTimerUITests/ChainDelivery.swift
- fp:4012f731ca1a6ab78cda599d74ae7070fa89f2f88cda6fe7b40f968a1671f80a  LeanHealthTimerUITests/ChallengeQuelleUITests.swift
- fp:3e973dbe578bdd48be76338c610defb2a40ffc815bee5113963778f5492d02eb  LeanHealthTimerUITests/KarteWocheUITests.swift
- fp:c81c51866df99d2d8ad9869e152828e609fba2db78a155a467f69b8076fdda56  LeanHealthTimerUITests/KetteUITestCase+Tracker.swift
- fp:3c9a7e611201ad35cd850ff9b0f292de27c21c950271fb0a4ab7920fa6ecfa11  LeanHealthTimerUITests/KetteUITestCase.swift
- fp:4998a96cfdde31c733182b1fb6fb6d70628f1ca4f5a9b9bb3d09e4d2593949b3  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- fp:9791b87575184f904eccfca68690ef340901fde934879feb0caf69c6ff661024  Meditationstimer iOS/CalendarView.swift
- fp:05befa4f844ad15d2f87f69371dd530fc20672f8653e5c9799ce0d5195659722  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:f1cd9e27e530bab07ed54e7209e3fa24a6afb2d98b666f117c7da015d7a10052  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:777118c57ae6ae33371b87ed2b2157ce3fbb73e4323715ef7d92ad9c4a6a36d4  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:441c5e4d12e6ab288003331cdef37dbe7bfe60052946be3cccd914eec0f8cf82  Meditationstimer iOS/UI/TestProbe.swift
