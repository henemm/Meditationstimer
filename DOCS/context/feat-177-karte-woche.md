# Context: feat-177-karte-woche (#177, S9/11 Epic #160, Spur Gewohnheiten)

## Request Summary
Eine Gewohnheit bekommt den Rhythmus „N-mal pro Woche“ statt täglich. Die Karte unter „Heute“ zeigt
„x von y diese Woche“, ausgelassene Tage bleiben neutral. Lieferprobe: „Kraft dreimal die Woche“ (dauerhaft,
3-mal pro Woche, füllt sich nach einem Workout ab 15 Minuten). AC-1…AC-9 im Issue sind bindend.

## Bereich / Baustein (Ziel vor Ticket)
Bereich Gewohnheiten, Baustein „Rhythmus“ (Vertrag: `rhythm` mit `unit`, `times`, Werkzeug `tracker_create`, Schritt S9,
heute lieferbar: nein). Die Lieferprobe im Vertrag (`Contracts/deliveries/vertrag/s9-kraft-dreimal-die-woche.json`)
nutzt `tracker_create` mit `answer.type = auto`, `goal {workout, 15}` und `rhythm {week, 3}`.

## Related Files
| Datei | Rolle |
|---|---|
| `Contracts/deliveries/vertrag/s9-kraft-dreimal-die-woche.json` | Lieferprobe des Vertrags (`input`, `deliverableToday: false`) |
| `DOCS/vertrag/lieferformat.md:24,107`, `DOCS/vertrag/felder.json:7-9` | `rhythm`, `unit`, `times` als „neu“, S9 |
| `Contracts/validator/src/tracker.ts:10,12,90-138` | `ALLOWED` ohne `rhythm` (streng → Ablehnung), `LATER_ANSWERS` enthält `auto` |
| `Contracts/validator/src/challenge.ts` | `checkGoal` (Minuten 1–180, Tracker bekannt) – Muster für `answer.goal` |
| `Contracts/schema/delivery-v1.schema.json:1150ff,1243` | Tracker-Schema, `answer`-Enum `scale`, `note` |
| `server/src/write-tools.ts:109-122` | `V2_FIELDS` ohne `rhythm` |
| `server/src/mcp.ts:29-32,108-116,182-185`, `server/src/forms.ts:82-84` | Werkzeugtexte, Bauplan |
| `Meditationstimer iOS/Models/ClaudeApply.swift:24` | `ClaudeCard.Answer.Kind` nur `scale`, `note`; `fulfilled` gespeichert, nie ausgewertet |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:362-422` | `readTracker`, `readCard`: `auto` → `APP_CANNOT_READ`; `rhythm` wird still ignoriert |
| `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:61-93` | Tracker in SwiftData, Herkunft samt Karte als JSON (`claudeOriginData`) – kein Schemawechsel nötig |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:9-87,193-387` | eine Karten-View; `cardItems` für Karten-Tracker (S6), `AnswerKind.auto` + Ziel-Zeile aus S8 |
| `Meditationstimer iOS/Tabs/TrackerTab.swift:125-189` | `reloadSources` lädt Minuten nur für Challenge-Rahmen mit Ziel |
| `Services/ChallengeProgress.swift:84-116` | `ChallengeSource.fulfilledDays`, `wholeMinutes` (S8) |
| `Services/HealthKitManager.swift:614` | `fetchDailyMinutesFiltered` (app-eigene Sitzungen je Kalendertag) |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift:142-171` | `uitest-seed-session`: Sitzungen nur heute, kein Datumshaken |
| `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift:28` | jede Datei in `valid/` muss die App lesen können |
| `LeanHealthTimerUITests/ChallengeQuelleUITests.swift`, `KarteFrageSkalaUITests.swift` | UI-Muster (Lieferung, Sitzung einspeisen, Karte) |
| `server/test/karte-s8.test.ts`, `karte-s6.test.ts:20-23` | Muster Dienst-Test (valid/-Datei bzw. `vertragInput`) |

## Existing Patterns
- Karten-Tracker (S6): `tracker_create` mit `answer`; Karte `card-<itemId>`, Kopfzeile rechts „täglich“, Menü „Löschen“.
- Selbstfüllen (S8): Ziel → Minuten je Kalendertag aus HealthKit → Menge erfüllter Tage; Karte ohne Knopf.
- Rechenkerne sind rein (`today:`, `calendar:` als Parameter) → Wochenwechsel als Unit-Test.
- Wortlaut: Key = deutscher Text mit `%lld`, DE/EN, `manual`/`translated`, eigener Wortlauttest.

## Dependencies / Dependents
- Upstream: S6 #173, S7 #175, S8 #213, S3 #210 – alle im Hauptstand.
- Parallel: #212 (S5 Meditation, PR offen) schreibt am Vertrag (Abschnitt Meditation) → vor Auslieferung Hauptstand einarbeiten.

## Risiken
- Keine Wochenlogik im App-Code; Wochenbeginn (Montag vs. Gerätekalender) ist zu entscheiden.
- Kein Haken für „heute“ in UI-Tests; Sitzungen lassen sich nur für heute einspeisen → AC-4 nur als Unit-Test am Rechenkern.
- `auto` am Tracker ist in App und Dienst neu (bisher nur Ziel-Stufe der Challenge).
- AC-8 spricht von „beenden über den Weg aus S3“; Tracker-Karten haben „Löschen“ (PO 2026-12-06), Challenge-Karten „beenden“.
- „Wochenrückblick am Sonntag“: Rhythmus 1-mal pro Woche oder fester Wochentag (offen laut Issue).
- Umfang ≤ 250 Zeilen App-Code bei 5–6 App-Dateien.

## Analysis

### Ziel vor Ticket
- Bereich Gewohnheiten, Baustein „Rhythmus“ (ADR 0002 Z. 28/30). Die App kann heute: Karten-Gewohnheit täglich (S6),
  Stufen (S7), Selbstfüllen nur an Challenge-Ziel-Tagen (S8). Echter Unterschied: Rhythmus „N-mal pro Woche“ mit
  Wochenstand, dazu `auto` an der dauerhaften Karten-Gewohnheit. Keine Kosmetik, kein Einzelfall → wird gebaut.
- Von Claude lieferbar: heute nein (Dienst lehnt `rhythm` und `auto` am Tracker ab, App liest beides nicht); nach S9 ja.

### Type
Feature (App und Dienst im selben Änderungssatz).

### Affected Files (with changes)
| Datei | Art | Änderung |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY ~10 | `Answer.Kind.auto`, `Answer.goal`, `ClaudeCard.rhythm` (optional, Alt-Daten gültig) |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY ~25 | `readCard`: `auto` + `goal` (nur meditation/workout), `rhythm {week, 1…7}`; Hilfsfunktionen, je ≤ 50 Zeilen |
| `Services/ChallengeProgress.swift` | MODIFY ~28 | reiner Kern `weekProgress(fulfilledDays:times:today:calendar:)` + Tageshelfer für Karten-Ziel |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY ~35 | `cardItems` (auto, Wochenstand, Punkte), Kopfzeile ohne „täglich“ bei Woche, Wochenzeile |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY ~35 | `reloadSources` lädt Minuten auch für auto-Karten (ab Wochenbeginn), ohne Challenge-Rahmen |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | „%lld von %lld diese Woche“ DE/EN (zählt nicht als App-Code) |
| `Contracts/validator/src/tracker.ts`, `challenge.ts`, `Contracts/schema/delivery-v1.schema.json` | MODIFY | `rhythm`, `auto` + `goal` am Tracker; `times` 1…7 |
| `server/src/write-tools.ts`, `mcp.ts`, `forms.ts` | MODIFY | `V2_FIELDS` + `rhythm`, Werkzeugtexte, Bauplan |
| `Contracts/deliveries/valid/` (3 neu), `invalid/` (2 neu), `vertrag/s9-…json` | CREATE/MODIFY | Kraft, Wochenrückblick, Dehnen; 0-mal, 8-mal; `deliverableToday: true` |
| `DOCS/vertrag/lieferformat.md`, `felder.json` | MODIFY | S9 lieferbar: ja |
| Tests: Unit (Wochenstand, Lesen), UI (Lieferprobe, Raster, Löschen), `server/test/karte-s9.test.ts`, Validator | CREATE | zählen nicht |

`ClaudeTrackerGateway.swift` und `HealthKitManager.swift` bleiben unverändert (auto → Ja/Nein-Tracker über die vorhandene Ableitung).

### Scope Assessment
- App-Dateien: 5 · App-Code geschätzt ~135 Zeilen (Spanne 120–170), Grenze 250 · Risiko: mittel.

### Varianten
| | V1 Rhythmus für jede Antwortart (empfohlen) | V2 nur auto-Karten | V3 zwei Schritte (erst auto, dann Rhythmus) |
|---|---|---|---|
| App-Code | ~135 | ~120 | ~135, zwei Änderungssätze |
| AC-5 (drei Beispiele ohne Codeänderung) | erfüllt | verfehlt (Wochenrückblick = Notiz) | erst nach Schritt 2 |
| Risiko | mittel | hoch | niedrig je Teil, Epic-Schritt wird geteilt |

Verworfen: Wochenkarte als Challenge-Rahmen (höchstens 90 Tage, gefordert ist „dauerhaft“).

### Technical Approach (V1)
- Rechenkern rein: Woche = `calendar.dateInterval(of: .weekOfYear, for: today)`; gezählt werden erfüllte Tage der Woche
  bis heute; kein „verfehlt“, keine Serie im Typ (AC-3). Wochenwechsel als Unit-Test über `today:`/`calendar:` (AC-4).
- Erfüllte Tage: auto = Tagessumme Minuten ≥ Ziel (`wholeMinutes`, Kalendertag); Skala/Notiz = Kalendertage mit Eintrag
  (wie `cardItems` heute, ohne `cutoffHour` – Karten-Gewohnheiten nutzen den 18-Uhr-Wechsel nicht).
- Karten-Ziel nur `meditation`/`workout`; Quelle „Tracker“ an der Karte ist nicht Teil von S9.
- Keine Serienanzeige an Karten-Gewohnheiten vorhanden; nichts anzufassen.
- Reihenfolge: Beispiele + Validator/Schema rot → Dienst grün → App liest → Rechenkern → Karte → UI-Tests → Vertrag.
- Erster roter Test: Lieferprobe per `uitest-claude-apply` mit `valid/tracker-kraft-dreimal-die-woche.json`,
  erwartet „0 von 3 diese Woche“.

### Risiken
- PR #228 (#212) ändert dieselben Dateien (Schema, Vertrag, `ClaudeApply`, `ClaudeDelivery`, `mcp.ts`) → vor Auslieferung Hauptstand einarbeiten.
- `uitest-seed-session` schreibt nur heute → AC-2 im UI nur „heute zählt“, AC-4 nur Unit.
- Bekannter Wackeltest `server/test/migrate.test.ts` AC-3, nicht Teil.

### PO-Entscheidungen (2026-12-06, Entwurf freigegeben, Issue-Kommentar „Entwurf freigegeben“)
- Darstellung E1: sieben Tagespunkte der Woche + Text; „täglich“ entfällt bei Wochenkarten. E2/E3 verworfen.
- Wochenbeginn wie am iPhone (Gerätekalender).
- „Wochenrückblick am Sonntag“ = 1-mal pro Woche, Tag frei; fester Wochentag nicht Teil von #177.
- Soll erreicht: grün mit Haken, Karte ohne Eingabe bis zum Wochenwechsel, Zählung nicht über das Soll hinaus.
- AC-8 „beenden“ = vorhandenes „Löschen“ der Karten-Gewohnheit (PO 2026-12-06).
- Hauptstand enthält #228 (#212) seit 2026-12-06; das Konfliktrisiko ist erledigt.

### Nachtrag: Gegenprüfung S0–S8 gegen ADR 0002 (PO/Tech Lead, 2026-12-06) – Teil des Umfangs
1. **Fassung absichern:** `server/src/write-tools.ts` `V2_FIELDS` enthält weder `stages` noch `goal`; Stufenpläne (S7)
   und Ziel-Stufen (S8) gehen als Fassung `/1` auch an Apps, die sie nicht lesen. S9 nimmt `stages`, `goal` und `rhythm`
   gemeinsam auf, je mit Dienst-Test „App mit Header 1 bekommt es nicht“ (Muster der vorhandenen `/2`-Tests).
2. **Nichts annehmen und still ignorieren:** `fulfilled` (S6) wird gelesen und gespeichert, wirkt aber nicht.
   Ab S9 gilt: Bei Wochenrhythmus bestimmt `fulfilled`, welcher Tag zählt (`entered`, `atLeast`, `atMost` auf den
   Skalenwert; ~10 Zeilen im Rechenkern). Wo eine Angabe keine Wirkung hat (z. B. `atLeast`/`atMost` an einer
   täglichen Karte, `fulfilled` bei `auto`), lehnt der Dienst mit Grund und Ausweg ab, und der Vertrag sagt es.
   In der Spec je Feld festhalten: wirkt / wird abgelehnt. Bestand in `valid/` vorher prüfen (keine Datei darf kippen,
   ohne dass der Vertrag es nennt).
3. Reicht der Umfang nicht: im Abschlusskommentar an #177 genau benennen, was offen bleibt.
Umfang neu: App-Code ~150 Zeilen (Grenze 250), Dienst/Prüfer/Tests zählen nicht.
