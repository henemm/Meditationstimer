# Adversary Dialog — feat-175-karte-stufen
Spec: DOCS/specs/features/feature-175-karte-stufen.md
Datum: 2026-12-06 11:51

## Checkliste

Eigene Läufe: Unit (ChallengeStagesTests, ClaudeChallengeAnnahmeTests, ChallengeTodayStateTests, KarteStufenWortlautTests): 77 `Test case ... passed`, 0 failed, TEST SUCCEEDED (adversary-unit-run.txt). UI `ChallengeStufenUITests/`: 4 Testfälle passed, Suite passed (adversary-ui-stufen.txt). Server `karte-s7.test.ts` gegen temporäres Postgres: 5/5 pass. `Tests/release/test-175-umfang.sh`: ALLE PRÜFUNGEN BESTANDEN. Abgeschriebene Belege: Komplett-Unit 951 Tests, 0 Fehler; UI Heute 19, Beenden grün.

- AC-1 PROVEN (Annahme, Anzeige, UI-Test grün)
- AC-2 PROVEN
- AC-3 PROVEN
- AC-4 PROVEN
- AC-5 PROVEN (Server 5/5)
- AC-6 PROVEN (Einstufig: stageDays nil, Karte unverändert; ChallengeHeuteKarteUITests 19 grün laut Beleg)
- AC-7 PROVEN (Menü nur Beenden; ChallengeBeendenUITests grün laut Beleg; testChallengeInStufeZweiBeenden in meinem Lauf grün)
- AC-8 PROVEN (Umfangsskript grün, Suiten grün)
- AC-9 PROVEN (Katalog DE/EN manual/translated)

Confirmation:
  AC: AC-1
  Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:381
  Evidence: readChallenge liest alle Stufen, hängt Impulse an, stageDays nur bei >1 Stufe (Z. 408).
  Status: CONFIRMED

Confirmation:
  AC: AC-4
  Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:389
  Evidence: goal in irgendeiner Stufe liefert .unsupported vor allen Einzelprüfungen (auch Ziel erst in Stufe 2); unbekannter Typ und falsche Impulszahl werfen cannotRead (Z. 394, 398).
  Status: CONFIRMED

Confirmation:
  AC: AC-2
  Code reference: Services/ChallengeStages.swift:14
  Evidence: guard liefert nil bei nil/einer Stufe, Summe != total, Tag < 1; min(day,total) begrenzt; Kumulation Z. 16-21 (Tag 3 -> 1/3 Tag 3, Tag 4 -> 2/3 Tag 1).
  Status: CONFIRMED

Confirmation:
  AC: AC-3
  Code reference: Services/ChallengeStages.swift:17
  Evidence: [7,7,14]: Tag 8 -> Stufe 2 Tag 1 von 7, Tag 15 -> Stufe 3 Tag 1 von 14; Unit und UI-Test grün.
  Status: CONFIRMED

Confirmation:
  AC: AC-6
  Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:80
  Evidence: stageDays optional mit Default nil; Altdaten ohne Feld decodieren (testStoredChallengeWithoutStageDaysStillDecodes grün), applyChallenge reicht durch (Z. 358).
  Status: CONFIRMED

Confirmation:
  AC: AC-7
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:59
  Evidence: stagePosition nur im Zweig !isFinished (running); Menü unverändert (endMenu), Kopfzeile dayLabel Z. 238; UI-Tests grün.
  Status: CONFIRMED

Confirmation:
  AC: AC-9
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:238
  Evidence: dayLabel wählt Frage-/Stufen-Variante; Katalog hat beide Schlüssel DE/EN (Localizable.xcstrings Z. 42-43); Notizfeld unverändert.
  Status: CONFIRMED

Confirmation:
  AC: AC-5, AC-8
  Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:354
  Evidence: Dienst unverändert; Server-Test 5/5, Umfangsskript grün, geschützte Dateien ohne Diff.
  Status: CONFIRMED

## Dialog

### Runde 1
**Adversary:** Angriffe: (a) Summe der Stufentage != Gesamttage -> position nil, Karte fällt auf alte Kopfzeile zurück, kein Absturz. (b) Tag 0 und Tag nach Ende -> nil bzw. auf total begrenzt; Karte nach Ende ist .closing/nil, keine Stufenanzeige. (c) Eine Stufe -> stageDays nil, identisch zu vorher. (d) Altdaten ohne stageDays -> Codable-Default nil, Test grün. (e) goal in Stufe 2 oder 6 Stufen -> unsupported; Test grün. (f) Frage-Tag in Stufe 2 -> Kopfzeile Frage · Stufe, Notiz bleibt. (g) Menü: endMenu unverändert, nur Beenden.
**Implementierer:** Unit- und UI-Tests belegen jeden Fall; Belege vorhanden.
Prüfung Adversary: eigene Läufe reproduzieren die Belege (siehe Checkliste); kein Fund.

### Runde 2
**Adversary:** Tiefere Proben. Punkte der laufenden Stufe: first = min(day,total) - dayInStage ist der 0-basierte Index des Stufenanfangs, Länge stageLength, Guard i < dayList.count schützt. Eine Stufe mit 0 Tagen und 0 Impulsen ([0,3]) würde als "Stufe 2 von 2" erscheinen; der Vertrag/Dienst verlangt Dauern >= 1 (Server-Schema), die App prüft das nicht eigens, die Einzelstufe war schon vorher so (kein Regress), nur LOW. Lokalisierung: %lld-Formate in DE und EN vorhanden, UI-Tests prüfen Zahlen nicht Wörter. Umfangsskript prüft 250-Zeilen-Grenze. Server-Tests brauchen DATABASE_URL (npm test ohne Postgres schlägt in allen Dateien fehl, Umgebung, kein Fund); mit temporärem Postgres 5/5.
**Implementierer:** Dauer 0 ist durch Lieferformat ausgeschlossen.

Finding F001:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:395
  Description: Stufe mit days 0 und leerer Impulsliste wird von der App akzeptiert (Field.int ohne Untergrenze); Eingabe [0,3] -> Kopfzeile "Stufe 2 von 2". Der Dienst lehnt days < 1 ab, daher nur bei Umgehung des Dienstes erreichbar.
  Spec requirement: AC-4 — Stufen werden gelesen; keine Mindestdauer gefordert
  Conflict: Keine Spec-Verletzung, nur Härtung
  Remediation: Optional days >= 1 prüfen

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Alle neun ACs bewiesen durch eigene Läufe (Unit 77 Fälle grün, UI Stufen 4 grün, Server 5/5, Umfangsskript grün) und Codelesung; nur ein LOW-Befund (F001), kein Blocker.

## Geprüfte Dateien

- sha256:609af84308c23a8981a1cd4246ebc177514691b1a38bd23fa09128f0e24ca30a  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:4185d5a756cb742867291c381984cde9394177e68257c3cdf96d7d7b9fd33056  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:84307ea52631ed630f77af5d8d020c9906073557ce6c0819917a042f28908fb7  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:f51de0f88523bb8d824444fef5c74f2efeee3c8c119f03598d0fc14a9411be14  Services/ChallengeStages.swift

## Prüfbasis

- base: b225b24d1816c35125ee1c9a4572de17aa0ac24f
- blob:2c6bbb76b5002704239c182debd6c53f394b26f0  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:7da3c204b230ca55f7245a39880e3da52cb7de79  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:74cf31b11d1b9bce00057ff4323b0c5662014535  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:4e3df5fefbc70075a604d623c17f0982544b6585  Services/ChallengeStages.swift
- fp:2c229ece304a75329567f4851a8fc15248b3b01bd1616327227b786691cbe78d  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:fd6f331a8188415cd5d85d1aa111908c9ecf5c95d7ceeb4b1f282637e16db6f4  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:7ac1723b756866b1df81b2fd514bc52845381c9f4c27f7d024f459c1de3b76d2  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:5f2a59b776c162d9fb7ebd296cf5e6b6e9371b7b2beab99eb0e204c6664e92c4  Services/ChallengeStages.swift

## Geprüfte Dateien

- sha256:609af84308c23a8981a1cd4246ebc177514691b1a38bd23fa09128f0e24ca30a  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:4185d5a756cb742867291c381984cde9394177e68257c3cdf96d7d7b9fd33056  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:84307ea52631ed630f77af5d8d020c9906073557ce6c0819917a042f28908fb7  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:f51de0f88523bb8d824444fef5c74f2efeee3c8c119f03598d0fc14a9411be14  Services/ChallengeStages.swift

## Prüfbasis

- base: b225b24d1816c35125ee1c9a4572de17aa0ac24f
- blob:2c6bbb76b5002704239c182debd6c53f394b26f0  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:7da3c204b230ca55f7245a39880e3da52cb7de79  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:74cf31b11d1b9bce00057ff4323b0c5662014535  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:4e3df5fefbc70075a604d623c17f0982544b6585  Services/ChallengeStages.swift
- fp:2c229ece304a75329567f4851a8fc15248b3b01bd1616327227b786691cbe78d  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:fd6f331a8188415cd5d85d1aa111908c9ecf5c95d7ceeb4b1f282637e16db6f4  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:7ac1723b756866b1df81b2fd514bc52845381c9f4c27f7d024f459c1de3b76d2  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:5f2a59b776c162d9fb7ebd296cf5e6b6e9371b7b2beab99eb0e204c6664e92c4  Services/ChallengeStages.swift
