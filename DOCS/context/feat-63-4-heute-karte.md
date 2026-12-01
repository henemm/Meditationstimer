# Kontext: feat-63-4-heute-karte (#63, Runde 63-4 von 7)

## Request Summary
Im Tracker-Reiter erscheint oben unter „Heute“ eine Karte je laufender (oder bald startender) Impuls-Challenge von Claude:
Titel, Symbol, „Tag X von N“, der Impuls des Tages. Henning schließt den Impuls ab, auf Wunsch mit Notiz (Nachfrage =
`impulse.question`, falls geliefert). Vor dem Start: „startet am …“. Nach dem letzten Tag: ruhiger Abschluss ohne Bewertung.
Ausgelassene Tage (nachholen/verlängern/so lassen) sind **nicht** Teil dieser Runde (63-5), Kalender-Leiste 63-6, Abschrift 63-7.

## Related Files
- `Meditationstimer iOS/Tabs/TrackerTab.swift` (169 Z.): `body` → `VStack(spacing: 20) { trackersSection; addTrackerCard }`;
  Karte kommt als erstes Kind davor. `@Query(filter: ChallengeTrackerFilter.visible …)` blendet Challenge-Tracker aus (63-3).
- `Services/ChallengeProgress.swift` (145 Z., 63-3): `ChallengeProgress.compute(startDate:days:impulseCount:decisions:entryDays:today:calendar:)`
  → `day`, `totalDays`, `startDay`, `lastDay`, `isFinished`, `impulseIndex`, `dayList` (Status done/made_up/skipped/open);
  `ChallengeEntryWriter(context:).complete(itemId:title:symbol:startDate:days:day:note:today:calendar:) -> Bool`,
  `tracker(itemId:)` liefert den versteckten Tracker (dessen `logs` → `entryDays`). `normalizedNote` (≤300, einzeilig).
- `Meditationstimer iOS/Models/ClaudeStore.swift:45,139`: Schlüssel `claudeChallenges`, `loadChallenges(from:)` → `[ClaudeStoredChallenge]`
  (nur angenommene, nicht zurückgezogene Rahmen).
- `Meditationstimer iOS/Models/ClaudeApply.swift:58`: `ClaudeStoredChallenge {title, symbol, description?, startDate, days, impulses, claude: ClaudeOrigin(itemId,…)}`.
- `Meditationstimer iOS/Models/ClaudeDelivery.swift:52`: `ClaudeChallenge.Impulse {text, moment: day|evening, question?}`.
- `Meditationstimer iOS/UI/GlassCard.swift`: Kartenhülle (`.ultraThinMaterial`, Radius 20) — Muster aller Tracker-Karten.
- `Meditationstimer iOS/Tracker/TrackerRow.swift`: Gestaltung der vorhandenen Tracker-Karten (Symbol + Name, Kacheln, „Nicht geloggt“).
- `Meditationstimer iOS/Localizable.xcstrings`: neue Texte DE/EN.
- UI-Test-Einspeisung: `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY`, Beispiel `Contracts/deliveries/valid/challenge-week.json`
  (Datum im Test auf heute umschreiben, wie AC-24 in 63-3).

## Existing Patterns
- Karten in `GlassCard`, Abschnittsüberschrift `.title3` `.secondary` wie „Tracker“.
- Eingabe-Blätter: `.sheet` mit `NavigationStack`, Knöpfe in der Toolbar (z. B. Tracker-Notiz in `TrackerRow`/`LogNoteSheet` prüfen).
- Lieferungen kommen über UserDefaults; Ansichten beobachten Schlüssel per `@AppStorage(<vorhandener Schlüssel>) Data`
  → kein neuer Schlüssel nötig, Karte aktualisiert sich bei neuer Lieferung/Rücknahme.
- Tests: UI-Tests mit `enable-testing` + `uitest-claude-apply`; Health-Blätter über `HealthSheetHelper`.

## Dependencies
- Abhängig: 63-2 (Rahmen), 63-3 (Kern, Brücke, Filter) — beide gemergt (main 23287d9).
- Dependents: 63-5 (Entscheidungen je ausgelassenem Tag erscheinen auf/an der Karte), 63-6 (Kalender), 63-7 (Abschrift).

## Existing Specs
- `openspec/specs/integrations/claude-challenge.md` (§3/§4 Regeln, §4a App-Seite)
- `docs/specs/features/feature-63-3-challenge-fortschritt.md` (Kern/Brücke, ACs)
- `docs/konzept-claude-verbindung.md` §6.5 Z. 154: „Der Tracker-Reiter zeigt oben ‚Heute‘ mit dem Impuls des Tages und ‚Tag 5 von 14‘.
  Antippen schließt ab, auf Wunsch mit Notiz. … Am Ende steht ein ruhiger Abschluss.“
- Produktgrundsatz: „Wahrnehmen vor Handeln, kein Urteilen“; keine Kennzeichnung „von Claude“ (PO 30.11.).

## Risks
- **Sichtbare UI → Entwurf vor Spec Pflicht** (PO-Regel 22.09.): Heute-Karte in den Zuständen „startet am“, „offen“, „erledigt“,
  „Abschluss“, Notiz-Blatt; mindestens eine Alternative.
- **PO-Fragen im Entwurf:** wie lange der ruhige Abschluss sichtbar bleibt (ohne neuen Schlüssel: nur am Tag nach dem Ende;
  mit Schlüssel: bis „Ausblenden“), Wortlaut des Abschlusses, ob die Karte Tagespunkte zeigt.
- **Höhe der Tracker-Liste** ist fest berechnet (`calculateListHeight`); die Karte liegt außerhalb der `List`, berührt das nicht.
- **Zeitzone/Mitternacht:** Karte wechselt den Tag beim Öffnen; Kern rechnet mit `Calendar.current` (63-3 AC-12).
- **Budget:** neue Karten-Datei + Notiz-Blatt + TrackerTab + pbxproj + xcstrings = 5 Dateien, ca. 200–240 Zeilen App-Code; knapp.
- Kein Hinweis „von Claude“ auf der Karte.
- Mehrere gleichzeitige Challenges möglich (bis 20) → je eine Karte, sortiert nach Start.

## Analysis

**Type:** Feature (sichtbare UI), Runde 63-4 von 7. Score 3.

### Affected Files
| Datei | Change | Inhalt |
|---|---|---|
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | CREATE | Abschnitt „Heute“, Karte je Challenge (Zustände: vor Start, offen, erledigt, Abschluss), Notiz-Blatt (Muster `GratitudeLogView`), Schreiben über `ChallengeEntryWriter.complete` (~200 Z.) |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY | Abschnitt als erstes Kind im VStack, außerhalb der `List` (~4 Z.) |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | ~10 neue Texte DE/EN |
| `LeanHealthTimerUITests/ChallengeTodayUITests.swift` | CREATE (Test) | UI-Tests, zählen nicht |

**Befund gegen Kontext:** `Meditationstimer iOS/` und `LeanHealthTimerUITests/` sind synchronisierte Ordner, `project.pbxproj` bleibt unverändert → 3 App-Dateien.

### Technical Approach (Empfehlung A + C1)
- Daten: `@AppStorage("claudeChallenges") Data` (vorhandener Schlüssel `ClaudeStore.challengesKey`, kein neuer), Dekodierung in Hilfsfunktion; Einträge über `@Query` auf `Tracker` mit `challengeItemId != nil` (reaktiv nach dem Schreiben).
- Tag: `@State today`, aktualisiert bei `scenePhase == .active` und `.NSCalendarDayChanged`; `ChallengeProgress.compute(... today:, calendar: .current)`.
- Zustände: `day == 0` → „Startet am <Datum>“ + Beschreibung; läuft → „Tag X von N“, Impuls, „am Abend“ bei `moment == evening`, Knopf „Abschließen“; heute Eintrag → Haken „Heute abgeschlossen“, Notiz, „Notiz ändern/hinzufügen“; `isFinished` und heute == `lastDay + 1` → ruhiger Abschluss; später keine Karte.
- Ein `sheet(item:)` für alle Karten; „Fertig“ ruft `complete`, bei `false` bleibt das Blatt offen. Leere Notiz = keine Notiz (auch beim Ändern).
- Sortierung nach Start, `id: claude.itemId`. Kein Hinweis „von Claude“.

### Varianten (Plan-Agent, geschätzt)
| | A: eine Datei | B: getrennte Dateien | C1: Abschluss 1 Tag | C2: Abschluss bis Wegtippen |
|---|---|---|---|---|
| App-Dateien | 3 | 4 | +0 | +0 |
| App-Zeilen | ~215–290 inkl. xcstrings | ~230–305 | −15 | +25 |
| Neue Schlüssel | 0 | 0 | 0 | 1 |
Empfehlung A + C1; Karte-Variante A (Impuls ausgeschrieben) vs. B (kompakte Zeile mit Punkten) entscheidet der PO im Entwurf.

### Entwurf (PO-Freigabe offen)
https://claude.ai/artifact/2VLBtZhV5mxVtMZap96yTe · Repo: `docs/artifacts/feat-63-4-heute-karte/index.html`.
Offene PO-Fragen: (1) Karte A oder B, (2) Abschluss nur einen Tag (C1) oder bis Wegtippen (C2), (3) Wortlaut der neuen Texte (Tabelle im Entwurf).

### Risks
- Budget knapp, wenn `Localizable.xcstrings` voll zählt (~60–80 JSON-Zeilen); Rückfall: Abschluss-Text/Fallback-Frage kürzen, Funktionen ≤50 Z. durch Aufteilen.
- UI-Tests: `startDate` relativ zu heute umschreiben (heute−2 läuft, heute+3 vor Start, heute−7 Abschluss), eindeutige itemId je Test.
- Rücknahme schreibt den Schlüssel neu → Karte verschwindet; Einträge bleiben (gewollt).

### Recherche
Keine unbekannte Schnittstelle: `@AppStorage(Data)`, `@Query` mit optionalem Predicate (in 63-3 belegt, AC-20/21), `sheet(item:)`, `NSCalendarDayChanged` sind etablierte SwiftUI/Foundation-Bausteine.

## PO-Entscheidung 2026-12-01 (nach Entwurf) — Kurswechsel

PO: „A ist schön. Aber … Denke generisch! Wie ist das abstrakte Prinzip, mit dem sich BELIEBIGE Dinge wie ZUM BEISPIEL eine
Impuls-Challenge umsetzen lassen. … Das ist Teil des ADR!“ Bestätigt (AskUserQuestion) wurde dieses Prinzip:

**ADR „Heute zeigt Tagesaufgaben“:** Jede Tagesaufgabe stammt aus einem Zeitraum (Challenge aus Stufen) und hat eine feste Form:
Name + Symbol · Stelle im Zeitraum (Tag X von N, bei mehreren Stufen Stufe k von m) · Inhalt von heute (Impulstext oder Ziel) ·
Erledigungsart (selbst abhaken mit optionaler Notiz | von selbst, wenn Ziel erreicht) · Zustand (startet am / offen / erledigt / vorbei).
Die Karte kennt nur diese Form; je Inhaltsart eine kleine Übersetzung. Impuls = erste Art, Tagesziel (#65) = zweite.
Erledigtes immer als Tracker-Eintrag (Konzept 6.5).

**Befund (Verengung 63-2/63-3):** Annahme lehnt >1 Stufe und Ziel-Stufen ab (`ClaudeDelivery.swift:240,246`), Rahmen flach
`days`+`impulses` (`ClaudeStoredChallenge`), Kern liefert `impulseIndex` statt Stufe/Tagesinhalt.

**Neuer Schnitt:**
- **63-4a Prinzip und Ablage:** Rahmen als Stufen ablegen (Altformat `days`+`impulses` weiter lesbar), Kern liefert Stufe und
  Tagesinhalt generisch, Modell „Tagesaufgabe“ + Übersetzung Impuls. Annahme weiterhin nur Impuls-Stufen. Keine sichtbare Änderung.
- **63-4b Heute-Karte:** Karte nach Entwurf A, gebaut auf „Tagesaufgabe“. Offen für 63-4b: Dauer des Abschlusses (C1 Vorschlag),
  Wortlaut der Texte (PO hat noch nicht entschieden).
- Entwurf A (Form) vom PO als „schön“ angenommen; B verworfen.
