# Kontext: feat-65-gewohnheiten-von-claude

**Issue:** #65 (B6b), Runde 1 von 2 · **Stand:** 30.11.2026

## Request Summary

Die App nimmt Lieferungen der Art `tracker` an (Werkzeug `tracker_create`, Dienstseite B6a/#64 erledigt):
Claude legt eine neue dauerhafte Gewohnheit an. Sie ist als „von Claude“ gekennzeichnet. Eine Rücknahme
nimmt sie aus der App, die Einträge bleiben erhalten.

**Nicht in dieser Runde** (Auftrag PO 30.11.: „Stufenpläne erst nach #63“): Challenge-Stufen, Tagesziel auf
Tracker in Challenges, `goal.type`. Das folgt in Runde 2 nach #63 (B5b), weil dort die Challenge entsteht.

## Lieferformat `tracker`

- Spec: `openspec/specs/integrations/claude-gewohnheit-stufenplan.md` Abschnitt 1, `claude-lieferformat.md:46`
- Dienst: `server/src/mcp.ts:100-109` (`TRACKER_FIELDS`), Bauplan `server/src/forms.ts:82-84`
- Prüfer: `Contracts/validator/src/tracker.ts`, Schema `Contracts/schema/delivery-v1.schema.json`
- Beispiele: `Contracts/deliveries/valid/tracker-{counter,yesno,awareness,levels-full,goal-bounds}.json`
- Felder: `itemId` (`claude.*`), `revision`, `name`, `symbol` (Emoji), `type` good|saboteur,
  `mode` (good: counter|yesNo|levels; saboteur: awareness|avoidance|levels), `dailyGoal` (nur counter, 1–100),
  `levels` (nur levels, 2–5 Stufen {name, icon, effect success|needsGrace|breaksStreak}, ≥1 success),
  `joker` (nur levels, {earnEveryDays, maxOnHand}), `dayStartHour` (nur levels, 0–23). Keine Apple-Health-Kopplung.

## Related Files

| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:141` | `tracker` heute `.unsupported` → Ablehnung der ganzen Lieferung; hier Leser `readTracker` |
| `Meditationstimer iOS/Models/ClaudeApply.swift:44-78, 176-195` | reiner Annahme-Kern (`ClaudeApplyState`, `apply`, `applyWithdrawal`), UserDefaults-Listen |
| `Meditationstimer iOS/Models/ClaudeStore.swift:132` | lädt/schreibt Listen in UserDefaults, meldet `.claudeStoreDidChange` |
| `Meditationstimer iOS/Claude/ClaudeSync.swift:72` | Aufrufer im Abgleich, hat nur `UserDefaults`, keinen `ModelContext` |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift:37-62, 127/134` | `makeModelContainer()`, Schema `[Tracker, TrackerLog]`; UI-Test-Einspeisung `uitest-claude-apply` |
| `Services/TrackerModels.swift:199-247, 440` | `@Model Tracker` (kein Herkunftsfeld), `logs` mit `deleteRule: .cascade`; `TrackerLog` |
| `Services/TrackerManager.swift:25, 31` | `createTracker` (insert), `deleteTracker` (delete → Logs weg) |
| `Meditationstimer iOS/Tracker/CustomTrackerSheet.swift:364` | `createTracker()`: Vorlage für Abbildung Lieferung → Tracker (Stufen-Keys, RewardConfig, `cutoffHour:N`) |
| `Meditationstimer iOS/Tabs/TrackerTab.swift:22, 80` / `Tracker/TrackerRow.swift` | Liste (`@Query isActive`), Zeile; Ort der Kennzeichnung |
| `Meditationstimer iOS/Views/ExerciseDetailSheet.swift:144` | `ClaudeOriginBadge`, Text aus `ClaudeStore.badgeText(modifiedAt:)` |

## Existing Patterns

- Annahme je Art: Leser in `ClaudeDelivery`, `apply<Art>` im Kern, Herkunft `ClaudeOrigin` (itemId, revision,
  deliveredAt, package, why), Revision gleich/älter → keine Wirkung, auf dem iPhone geändert → `changedOnIphone`.
- Rücknahme: `applyWithdrawal` trifft alle Bausteine mit passender Herkunft; Paket-Rücknahme möglich.
- Kennzeichnung: `ClaudeOriginBadge` („von Claude“ / „von Claude · angepasst“) bei Workouts und Atem.
- Tracker anlegen wie „Eigener Tracker“ (`CustomTrackerSheet`).

## Dependencies / Dependents

- Neu: Annahme muss in SwiftData schreiben; bisher arbeitet der Kern rein auf UserDefaults-Listen.
  Zwei Wege für `/20-analyse`: (a) Kern liefert reine Tracker-Beschreibungen, eine Schicht beim Aufrufer schreibt
  sie mit `ModelContext`; (b) eigener Schritt nach `ClaudeStore.apply` mit Zugriff auf den Container.
- Abschrift an Claude (`trackers[]`, `Contracts/transcript/transcript-v2.schema.json`) braucht `origin: claude`
  (Spec Abschnitt Abschrift, Zeile 48) — prüfen, ob schon erzeugt (#59 Abschrift v2).
- Parallel laufen #61 (Erinnerungen, Runde 3) und #63 (Challenge) in anderen Sitzungen; beide berühren
  `ClaudeDelivery`/`ClaudeApply`. Konfliktpunkt Zeile 141 (`"challenge", "tracker"`) — nur `tracker` herauslösen.

## Existing Specs

- `openspec/specs/integrations/claude-gewohnheit-stufenplan.md` (#64/#65), `claude-lieferformat.md`,
  `openspec/specs/features/claude-annahme.md`, `DOCS/specs/features/feature-51-s2a3-ruecknahme.md`,
  `feature-51-s3-kennzeichen.md`, `feature-61-erinnerung-annehmen.md`, `generic-tracker-system.md`.

## Risks

1. **Datenbank-Umstellung:** Neues Herkunftsfeld am `Tracker` ohne `VersionedSchema`. Nur optionales Feld mit
   Default (leichte Migration). Konzept Zeile 335 fordert Tests auf echten Altbeständen.
2. **Rücknahme darf Einträge nicht löschen:** `delete` kaskadiert auf Logs. Rücknahme = ausblenden
   (`isActive = false`) oder Herkunft lösen, nie `context.delete`.
3. **Ganze Lieferung atomar:** Heute wird bei Ablehnung nichts geschrieben; mit zwei Speichern (UserDefaults +
   SwiftData) muss die Reihenfolge Ablehnung vor jedem Schreiben sicherstellen.
4. Kennung: wiederholte Lieferung derselben `itemId` darf keinen zweiten Tracker anlegen (Revision-Logik).

## Analysis

**Type:** Feature (Runde 1 von #65: Annahme `tracker`)

### Affected Files (Schnitt 1a, Annahme + Rücknahme)

| Datei | Change |
|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY: `case "tracker"` als eigene Zeile, `ClaudeTracker` + `readTracker`; Zeile 141 nur kürzen (Konflikt mit #63 minimal) |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY: `ClaudeApplyState.trackers` (Snapshots itemId/revision/package, Feld ans Ende) + `trackerOps` (upsert/release); `applyTracker`; `applyWithdrawal` trifft Tracker, Leer-Prüfung (:185) schließt Tracker ein |
| `Meditationstimer iOS/Models/ClaudeStore.swift` (+ ggf. neue `ClaudeTrackerGateway.swift`) | MODIFY/CREATE: optionaler Gateway: Snapshots per Fetch lesen, Ops anwenden, `context.save()` VOR UserDefaults; bei Fehler `rollback()` → rejected |
| `Meditationstimer iOS/Claude/ClaudeSync.swift`, `Meditationstimer_iOSApp.swift:51,127,134` | MODIFY: Container durchreichen (Abgleich + UI-Test-Einspeisung) |
| `Services/TrackerModels.swift:199` | MODIFY: `claudeOriginData: Data?` + berechnetes `claudeOrigin` (leichte Migration) |

**Schnitt 1b** (eigene Runde): Kennzeichnung „von Claude“ in `Tracker/TrackerRow.swift` (:88 legacyLayout, :169 levelBasedLayout) mit `ClaudeOriginBadge`; Abschrift `trackers[]` (`TranscriptBuilder.swift:86`, heute nicht erzeugt, Schema optional).

### Scope / Risk

- Gesamt ~7 Dateien / 270–300 LoC App-Code → Schnitt nötig: 1a ~150–160 LoC (5 Dateien + ggf. 1 neue), 1b ~60–80 LoC.
- Risiko **mittel**: Datenbankfeld neu (leichte Migration), zwei Speicher in einer Lieferung.

### Technical Approach (Variante A)

- Kern bleibt rein: Eingang Snapshots, Ausgang Ops. Verworfen: B (Schritt nach `ClaudeStore.apply`) — UserDefaults wäre schon geschrieben, bevor SwiftData ablehnen kann, nicht atomar.
- Reihenfolge: rejected → nichts schreiben; applied → SwiftData `save()` zuerst, bei Fehler `rollback()` + rejected, dann UserDefaults.
- Revision: Treffer über `claudeOrigin.itemId`; `revision <= alt` → noEffect. Höhere Revision überschreibt nur Name, Symbol, Tagesziel; Typ und Modus bleiben (Einträge gehören zum Modus).
- Kein „auf dem iPhone geändert“ für Tracker (kein `modifiedAt`; Rücknahme löscht nie Daten).
- Kein App-Limit für Tracker (Grenze „höchstens zwei neue“ liegt im Dienst).
- Abbildung wie `CustomTrackerSheet.createTracker()` (:364): Stufen-Keys, `RewardConfig` aus `joker`, `dayAssignmentRaw = "cutoffHour:N"` aus `dayStartHour`.

### Pflichttests

Ablehnung schreibt weder UserDefaults noch SwiftData · Doppellieferung legt keinen zweiten Tracker an · Paket-Rücknahme trifft Erinnerung und Tracker · Rücknahme behält alle TrackerLogs · Altbestand-Store (Fixture vom Stand main) öffnet mit neuem Schema, Tracker+Logs vollständig · alle fünf Beispiel-Lieferungen `Contracts/deliveries/valid/tracker-*.json` werden angenommen.

### Rücknahme-Varianten (PO-Entscheidung)

- **Herkunft lösen (Empfehlung):** Gewohnheit bleibt mit allen Einträgen als eigene, Kennzeichen „von Claude“ fällt weg; Henning führt sie weiter oder löscht sie selbst.
- **Ausblenden (`isActive=false`):** verschwindet aus Liste, Wochenleiste, Kalender, Tagesansicht (alle filtern auf `isActive`: `TrackerTab.swift:22`, `CalendarView.swift:30`, `TrackerDayEntries.swift:39`, `HabitStrip.swift:21`); Einträge unsichtbar, kein Weg zurück in der Bedienung.
- Löschen scheidet aus (kaskadiert auf Einträge).

### Open Questions

1. PO: Rücknahme = „gehört jetzt dir“ oder „verschwindet“ (siehe oben).

### Konflikte mit parallelen Sitzungen

#63 ändert `ClaudeDelivery.swift:141` und `ClaudeApply` (switch, State, Withdrawal); #61 Runde 3 berührt `applyWithdrawal`. Neue Felder ans Ende, eigene `case`-Zeile; wer später zusammenführt, löst lokal auf.

### PO-Entscheidung 30.11.2026 (ersetzt Open Question 1 und Schnitt 1b-Kennzeichnung)

Henning: „Grundsätzlich: Es ist der Nutzer der mit Claude interagiert und der Claude beauftragt, das anzulegen.
Daher: KEIN HINWEIS ‚von Claude‘.“

- Gewohnheiten von Claude bekommen **kein** sichtbares Kennzeichen. `TrackerRow` bleibt unverändert.
- Herkunft (`claudeOriginData`) bleibt nur intern, für Revision (Update/Doppellieferung) und Rücknahme.
- Rücknahme = Herkunft lösen: Gewohnheit bleibt mit allen Einträgen als normale eigene (folgt aus „Nutzer hat es beauftragt“).
- Schnitt 1b schrumpft auf die Abschrift `trackers[]` (separat zu entscheiden, nicht Teil dieser Runde).
- Vorhandene Abzeichen bei Workouts/Atem entfallen ebenfalls (PO 30.11.), eigenes Ticket #150, nicht Teil von #65.
