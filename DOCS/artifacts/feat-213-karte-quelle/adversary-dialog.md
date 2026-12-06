# Adversary Dialog — feat-213-karte-quelle
Spec: DOCS/specs/features/feature-213-karte-quelle.md
Datum: 2026-12-06

## Checkliste
- [x] AC-1 Lieferprobe: Karte zeigt Ziel-Zeile und „füllt sich von selbst“, kein Knopf (Bild adversary-screenshot.png, UI-Test grün)
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:339
- [x] AC-1/2 Annahme: `readChallenge` liest `goal`, je Tag ein Eintrag mit kind goal, Grenze 1 bis 90 je Stufe und Summe höchstens 90
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:438
- [x] AC-2 Summe der Tagesminuten >= Ziel (9 offen, 4+6 erfüllt)
Code reference: Services/ChallengeProgress.swift:106
- [x] AC-2 / Entscheidung 4 `wholeMinutes`: abrunden mit einer Sekunde Toleranz
Code reference: Services/ChallengeProgress.swift:93
- [x] AC-3 Workout zählt nur Workout, Meditation nur Meditation
Code reference: Services/ChallengeProgress.swift:106
- [x] AC-4 / Entscheidung 5: Tracker-Tag gelungen über `effectiveDayAssignment` und `evaluateDayOutcome == .success`
Code reference: Services/TrackerModels.swift:416
- [x] AC-4 / Entscheidung 3: Tracker auflösen `builtin.noalc`, `own.`, `claude.`, sonst `TARGET_UNKNOWN`
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:360
- [x] Entscheidung 3 `own.<uuid>` im Betrieb (knownTrackers)
Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:174
- [x] Entscheidung 3 eigene Tracker als `own.<uuid-klein>`
Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:41
- [x] AC-5 Dienst und Vertrag: `Scripts/test-vertrag.sh` „Checks: 8 passed“, `server/test/karte-s8.test.ts` grün (Lauf GREEN)
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:460
- [x] AC-6 / Entscheidung 6 `sourceDays` Default leer, Bestand unverändert
Code reference: Services/ChallengeProgress.swift:53
- [x] AC-6 Altdaten: gespeicherte Challenges per Codable ohne Tagesgrenze, `kind` und `goal` mit Rückfall
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:94
- [x] AC-7 Keine Quellenwahl, kein Eintragen, „Erledigt“ ohne Wirkung bei `.auto`
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:356
- [x] Entscheidung 7 Laden beim Öffnen und bei scenePhase `.active`, Lesefehler = offen
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:139
- [x] Entscheidung 8 `ChallengeTodayItem.goal` und `AnswerKind.auto`
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:52
- [x] Entscheidung 9 Seed nur DEBUG (Funktion im `#if DEBUG`-Block)
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:145
- [x] Entscheidung 10 / Umfang 250 von 250 (`Tests/release/test-213-umfang.sh` bestanden), `TrackerSchema.swift` unverändert
Code reference: Services/TrackerModels.swift:416
- [x] Neue Texte DE/EN mit `manual` und `translated`, Wortlaut gleich der Spec
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:208
- [x] AC-8 und AC-9: `ChallengeQuelleUITests/` 7 von 7 grün (nach 18 Uhr, mit Tracker-Positivzweig), Bestandsklassen grün, Unit 992 grün
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:131

## Dialog

### Runde 1
**Adversary:**
- F001 / MEDIUM / spec_violation: `reloadSources` rundete Tagesminuten kaufmännisch; 9 min 30 s erfüllten ein 10-Minuten-Ziel (Spec: Summe >= Zielminuten). Evidence: Meditationstimer iOS/Tabs/TrackerTab.swift:139. Remediation: abrunden oder Rundung festschreiben und testen.
- F002 / MEDIUM / edge_case: `readChallenge`/`readGoal` ohne Obergrenze für `days`; `Array(repeating:count:)` kann bei riesigem Wert abstürzen. Evidence: Meditationstimer iOS/Models/ClaudeDelivery.swift:438. Remediation: Grenze wie im Dienst, sonst `APP_CANNOT_READ`.
- F003 / MEDIUM / anti_pattern: `Tracker.successDays` ohne Unit-Test über den Produktionspfad; UI-Positivfall nur ab 18 Uhr. Evidence: Services/TrackerModels.swift:416. Remediation: In-Memory-Test mit Logs 07:00/19:00, Stichtag 18.
- F004 / LOW / edge_case: inaktiver Ziel-Tracker oder `builtin.noalc` ohne NoAlc-Tracker bleibt still offen; laut Spec gewollt.
- F005 / LOW / edge_case: Sitzung über Mitternacht zählt für den Starttag; konsistent mit Kalender und Streaks.

**Implementierer:**
- F001: `ChallengeSource.wholeMinutes(_:)` rundet mit 1 s Toleranz ab (Services/ChallengeProgress.swift:93), genutzt in TrackerTab; RED belegt (10 statt 9), Test `testWholeMinutesRoundsDownWithOneSecondTolerance`.
- F002: Grenze je Stufe 1 bis 90 und Summe höchstens 90 (Wert `CHALLENGE_MAX_DAYS` aus Contracts/validator/src/challenge.ts), vor dem Anlegen des Speichers; RED belegt (91 angenommen, 10^12 Absturz „failed to allocate“), Test `testGoalStageDaysAreLimitedLikeService`.
- F003: Test `testTrackerSuccessDaysUsesCutoffAndDayRule` mit In-Memory-Container, sofort grün, kein Codefehler.
- F004, F005: gewollt bzw. konsistent, keine Änderung.
- Läufe: `qa_gate.py --run` 992 Tests, 0 Fehler; Umfang 250 von 250.

### Runde 2
**Adversary:**
- F001 behoben, am Code und im Test nachgeprüft (9,5 → 9; 599,5 s → 10; 10 → 10; 0 → 0).
- F002 behoben; Bestandslieferungen unberührt, weil der Dienst dieselbe Grenze setzt (`Scripts/test-vertrag.sh` grün, `ClaudeChallengeAnnahmeTests` 47 grün). Gespeicherte Altdaten über 90 Tage werden weiter gelesen (Grenze nur im Lieferweg).
- F006 / LOW / edge_case (neu): kein Dekodiertest für gespeicherte Challenges über 90 Tage; nach Code sicher. Evidence: Meditationstimer iOS/Models/ClaudeStore.swift:135.
- F003 behoben, Produktionspfad `Tracker.successDays` getestet ([7, 9] wie erwartet).
- Läufe frisch: Unit `ChallengeSourceTests`, `ClaudeChallengeAnnahmeTests`, `ClaudeDeliveryDecodingTests` 77 Tests, 0 Fehler; UI `ChallengeQuelleUITests/` 7 von 7 grün (ui-green-ChallengeQuelleUITests.txt).

**Implementierer:** F004 und F006 bleiben LOW-Hinweise ohne Änderung (Umfang an der Grenze, Verhalten laut Spec bzw. nach Code sicher).

## Herkunft der Vorbedingungen

- testMeditationEinuebenFuelltSichVonSelbst: echter Weg, Lieferung per `uitest-claude-apply`.
- testMeditationSitzungErfuelltTag: echter Weg, Sitzung über `logMindfulness` in Health, produktiver Lesepfad.
- testNeunMinutenErfuellenNichtUndZusammenZehnSchon: echter Weg, zwei echte Sitzungen, Summe über den Lesepfad.
- testBewegungAmTagNurWorkoutZaehlt: echter Weg, Workout über `logWorkout`, zweiter Lauf echte Meditation.
- testTrackerQuelleFuelltKarteAusNoAlcEintrag: echter Weg, NoAlc-Eintrag über den Stufen-Knopf; Positivzweig ab 18 Uhr, uhrzeitunabhängig durch Unit-Test abgedeckt.
- testKarteHatKeineQuellenwahl: Lieferung per `uitest-claude-apply`, Zustand geprüft.
- testBeendenLaesstSitzungenStehen: echter Weg, Sitzung per Seed in Health, Beenden über den S3-Weg, erneute Lieferung.
- Health-Freigabe wird im Test zurückgesetzt und erteilt (`resetAuthorizationStatus`, `allowAllHealthSheets`), Teil des DEBUG-Seeds laut Spec.

## Verdict
**VERIFIED**
F001 bis F003 sind am Code und im Lauf behoben, keine Regression, alle neun ACs belegt. Offen nur LOW-Hinweise F004 (gewollt) und F006 (optionaler Test).

## Geprüfte Dateien

- sha256:bc463c95ed6c8b1e0248d99e7c5831aeefba8684071e331ce98d42193200c0d6  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:12311b3cabbae92491dde9b11efc20ca01e404bfd9a74cd5d1a5992f974adb9b  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:e5787acab272a037af61f28f28afc4cee9316964ea3271420db329cb09edd1e1  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:6f2d3afc5ffe13215afb69814ca746f82dc6a649241aaa089b6526ada2d00396  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:5ece5b456369edd78e79350c6017aa19f6feb9f0fdfb047067a4cd42717799fc  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:e259eacec0a5654c5be5215583b3a8899bd564d4e08addaa24a31be6fdceeead  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:6cb1e31869a4f6be46446de78b522c1bdba76bf3ea9617b3da5a833e7d671c82  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:dd20817c6081179730586b681a6794019060df1c87a5ab1f9b43051d76b13631  Services/ChallengeProgress.swift
- sha256:1de4e273c9163f2abbd9354598d7b2c130a77580e297d5d92e070261ae3b68e4  Services/TrackerModels.swift

## Prüfbasis

- base: 1a1678c5f47161dd7758b64589329333f1ea67c5
- blob:e102984c4a4cc642025f6d49dd20206b7bdd97b6  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:fec08cd6a1ba15ed1b8b3cd28c627f65d60e32f1  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:46a8e0bd546b4146a0475191f2e4c38432f84ebb  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:a00b5e8a0883114a3ba1125b9f07b6d1cfd42b8b  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:2d96cc93bfab60d1298c6e43a4bd319242cd9f49  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:f06d50be8f5094f377c5631f18f08fd8cd013b38  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:48e9b4c07a0e9aea79f41133b61b3a1c7e914e1b  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:c0d8f94c6bfe299132c43f8e907697a1ce2376de  Services/ChallengeProgress.swift
- blob:399135553dbff611b5aabc85d52757d9b6294118  Services/TrackerModels.swift
- fp:141607cd7ceacdefdfca3ad70a1a42ae05b7a505931e07b96f6b006894feefec  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:d715ce924b495fee2735165d4056f2c5d958cb9b80b5bab9cd5d4a42dff1a7ea  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:7cf6ac1852450f777af28e930c1493d708f6b9e17951a0bf3d569ec3194764da  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:00e2ff672c1877a400f13ed1154549bae5beb31c134ed4e98c75fe3b5af968a2  Meditationstimer iOS/Models/ClaudeStore.swift
- fp:7d7b9536b51d39c1e1d0da5fdaa92d52733213d50b67e0279fe33c801057be75  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:92029681b5b8cf26d68d2ff85d971c285575156630ede9bb7eb4780baf522b89  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:4e83dc607c26af114b61b3ffcb56bf2d7007e6689da5c104f6327b43e2572e55  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:88519212a4d29b826a85df355e1ff9aec2302e02bfd3f192c23a80c320df94e9  Services/ChallengeProgress.swift
- fp:e404cabb8d66f00969a1624aa80159f83119d3b37d8a5d739242cfc6fb4969cf  Services/TrackerModels.swift
