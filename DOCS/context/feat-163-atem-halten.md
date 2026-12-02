# Kontext: feat-163-atem-halten (#163, Epic #160 G3)

## Request Summary
Eine Atemübung kann einen Abschnitt „Luft anhalten, bis du tippst“ enthalten. Während des Haltens läuft die Zeit
sichtbar hoch; ein Tipp beendet das Halten und die Übung geht weiter. Die gehaltene Zeit wird angezeigt und im
Tagebuch der Einheit festgehalten. Entwurf (Spike #159, Variante A1): Abschnittsliste mit Zeile
„Abschnitt 3 · Luft anhalten, bis du tippst · gemessen: 1:12“ (`docs/artifacts/spike-159-formenkatalog/entwurf.html`
Z. 97/98, Artefakt https://claude.ai/artifact/XA4djEpqDJ6SKCnNZ3NmDB). Nicht enthalten: atmender Kreis (G4, #164),
Lieferformat v2 / Claude-Abschrift (G19/G20).

## Related Files (MI = `Meditationstimer iOS`)
- `MI/Models/FlowSpec.swift` (79 Z.): `StepCue` (inhale/holdIn/exhale/holdOut/work/rest), `FlowStep {cue, seconds, text?, say?}`,
  `FlowSection {steps, rounds}`, Brücke `FlowSpec(AtemView.Preset)` iteriert `preset.resolved` (Halten 0 s entfällt).
- `MI/Tabs/AtemView.swift` (1037 Z.)
  - `FlowCursor` 42-57: `next(in:)` Schritt → Runde (`max(1, rounds)`) → Abschnitt → nil.
  - `Preset` 63-120: flache Felder + optional `sections: [BreathSection]?`, `resolved`, `withSections` (flache Felder = erster Abschnitt), `totalSeconds`.
  - `BreathSection` 123-135: inhale/holdIn/exhale/holdOut/rounds, `patternString`, `totalSeconds`.
  - `liveActivityEndDate` 138: Ende der Sitzung aus `totalSeconds`.
  - `SessionCard` 421+: `sessionTotal`, `onPhaseChanged` (Live Activity Phase 1–4), `startFirstStep` 491.
  - `PhaseProgressView` 608-730: 0,05-s-Timer `checkPhaseProgress` → `advance()` bei Phasenende; Ringe (außen Sitzung, innen Phase),
    Abschnittszeile „Section %d of %d · %@“, „Round %d / %d“.
  - `endSession` 738-760: `SessionDiary().record(kind: .breath, programId:, startedAt:, durationSeconds:, completed:)` bei > 3 s.
  - `EditorView` 816-997: Abschnittsliste `sectionRow`/`sectionDetail` (vier Räder + Runden), „＋ Add Section“, „Remove Section“.
- `MI/Models/SessionDiary.swift`: `SessionDiaryEntry` (id, startedAt, kind, programId?, durationSeconds, completed, rating?, note?), `record(...)`, Ablage UserDefaults (JSON), 90 Tage / 1000 Einträge.
- `MI/Models/TranscriptBuilder.swift` 181-189: `session(e)` gibt nur erlaubte Felder an Claude (R17); Schema `Contracts/transcript/transcript-v2.schema.json` ist streng.
- Tests: `LeanHealthTimerTests/BreathSectionsTests.swift` (18), `FlowSpecBridgeTests.swift` (Golden-Tests), `LeanHealthTimerUITests/AtemSectionsUITests.swift`.

## Existing Patterns
- ADR 0001: neue Felder in UserDefaults-Codables sind **optional** (Altbestand dekodiert unverändert); Golden-Test je Vorgabe.
- #162: Abschnitte als `BreathSection` (nicht generische FlowSection) — Format vor G19/G20 nicht festlegen.
- Tagebuch-Erweiterung als optionales Feld (Vorbild `rating`/`note` aus #49/#58).

## Dependencies / Dependents
- Abhängig von #162 (gemergt, PR #190).
- Folgeschritte: G4 (#164, Kreis), G9 (#169, Sperrbildschirm mehrstufig), G19/G20 (Lieferformat v2 — erst dort kann Claude „bis Tippen“ liefern und gehaltene Zeiten sehen).

## Existing Specs
- `openspec/specs/` Specs von #161 (Ablauf-Modell) und #162 (Atem-Abschnitte).

## Risks
- **Unbekannte Dauer:** Sitzungsdauer, äußerer Ring, `sessionTotal`, Live-Activity-`endDate` und Editor-Gesamtdauer setzen feste Sekunden voraus. Halten bis Tippen hat keine Dauer → Ring/Endzeit müssen damit umgehen (z. B. Rest ab Tipp neu rechnen, Ring pausiert).
- **Abspieler:** `checkPhaseProgress` beendet Schritte nach Zeit; ein Tipp-Schritt darf nie von selbst enden; Hintergrund/Vordergrund-Wechsel darf das Halten nicht beenden.
- **Datenformat:** `BreathSection` bekommt eine neue Art → nur optionales Feld; Altbestand dekodiert unverändert; Golden-Tests bleiben byte-gleich.
- **Tagebuch:** neues optionales Feld (gehaltene Sekunden je Halten); Abschrift an Claude bleibt unverändert (Schema streng, G19/G20).
- **Klang:** welcher Gong zu Beginn/Ende des Haltens — vorhandene Klänge (`outhold`) wiederverwenden, keine neuen Audiodateien.
- **Sichtbar neu:** Sitzungsanzeige während des Haltens (hochlaufende Zeit, Tipp-Fläche) und Editor-Wahl „bis Tippen“ → Entwurf vor Spec (PO-Regel 2026-09-22), im Spike-Entwurf nur die Listenzeile gezeigt.
- **Umfang:** Modell (~15) + Brücke (~10) + Abspieler/Anzeige (~60) + Editor (~40) + Tagebuch (~15) ≈ 140 App-Zeilen, 4 Dateien.

## Analysis

**Type:** Feature (Epic #160, G3)

### Recherche
Wim-Hof-App (App Store, Rezensionen): Nutzer tippen beim Halten versehentlich auf „Stopp“ und erzeugen 0:01-Messungen;
nach der Einheit fehlt eine Ergebnisansicht; Haltezeiten-Verlauf wird geschätzt. „The Hold – Breathwork Timer“ als
Spezial-App für Haltezeiten. Folgerung: große Tipp-Fläche, kurze Sperre (≈1 s) nach Beginn des Haltens gegen Fehltipps,
gehaltene Zeit sichtbar machen.
Quellen: https://apps.apple.com/app/wim-hof-method/id890471578 · https://apps.apple.com/app/id6751547755

### Affected Files (Change Type)
| Datei | Änderung | App-LoC |
|---|---|---|
| `MI/Models/FlowSpec.swift` | MODIFY: `FlowStep.untilTap: Bool?` (nil = Feld fehlt, Golden byte-gleich); Brücke: `untilTap`-Abschnitt → ein Schritt `holdOut`, seconds 0, `untilTap: true`, rounds 1 | ~10 |
| `MI/Tabs/AtemView.swift` – `BreathSection`/`Preset` | MODIFY: `untilTap: Bool?` (letztes Feld), `totalSeconds` = 0 bei Halten, `patternString` „Hold until tap“; `withSections` behält auch einen einzelnen Halte-Abschnitt | ~12 |
| `MI/Tabs/AtemView.swift` – Abspieler | MODIFY: `checkPhaseProgress` beendet Tipp-Schritt nie; Tipp auf Ring → `endHold()` (Sperre ~1 s), Mitte zeigt hochlaufende Zeit + „Tippen zum Beenden“; Label „Gehalten: m:ss“ nach dem Tipp; äußerer Ring zieht Haltezeit ab (hält an); `liveActivityEndDate(…, held:)` mit Standardwert 0 | ~65 |
| `MI/Tabs/AtemView.swift` – Editor | MODIFY: Knopf „＋ Halten bis Tippen“ (≤5 Abschnitte), Zeile/Detail für Halte-Abschnitt (nur Löschen), „＋ Abschnitt“ kopiert letzten normalen Abschnitt, Gesamtdauer „… + Halten“ | ~30 |
| `MI/Models/SessionDiary.swift` | MODIFY: `holdSeconds: [Int]?`, `record(…, holdSeconds:)` (leer → nil, geklemmt) | ~10 |
| `MI/Localizable.xcstrings` | MODIFY: 4–5 Texte DE/EN | – |

Summe ≈ 125–150 App-Zeilen, 4 Dateien.

### Scope / Risk
- Risiko **mittel**: Abspieler (Zeit-/Ringlogik) geändert; Daten nur optional erweitert (Altbestand dekodiert unverändert).
- Abschrift an Claude bleibt unverändert (TranscriptBuilder baut aus fest benannten Feldern; Test hält das fest). Claude sieht Halte-Abschnitte erst mit G19/G20.
- Sperrbildschirm (Live Activity): während des Haltens ist die Endzeit nur eine Untergrenze und kann auf 0 laufen; nach dem Tipp stimmt sie wieder. Sauber erst mit G9 (#169).
- Hintergrund: Halten läuft über `phaseStart`-Datum korrekt weiter; Tipp-Schritt endet nie von selbst.

### Technical Approach – Varianten
| Variante | Kern | App-LoC Modell+Editor | Urteil |
|---|---|---|---|
| A | eigener Abschnitt „Halten bis Tippen“ (`BreathSection.untilTap`), Runden fest 1 | ~50 | **gewählt**: entspricht Spike-Entwurf A1 („Abschnitt 3 · Luft anhalten, bis du tippst“) |
| B | nur das letzte Halten eines normalen Abschnitts wird „bis Tippen“ | ~42 | verworfen: bei Runden > 1 unklar, Schalter in jedem Abschnitt, passt nicht zum Entwurf |
| C | Abschnittsart als Enum `kind` | ~70 | verworfen: Enum-Dekodierung braucht Rückfall, mehr Code für dieselbe Wirkung |

Wim-Hof-Muster (Atemrunden → Halten → Erholungsatem) mehrfach geht mit A über Abschnitte (bis 5); mehr Wiederholungen
wären ein späteres Thema.

### Open Questions (PO, per Entwurf)
- Anzeige während des Haltens (hochlaufende Zeit in der Ringmitte, Tipp auf den Ring) und Editor-Knopf sind sichtbar neu → Entwurf vor Spec.
- Ist das Halten der letzte Schritt, schließt die Übung sofort nach dem Tipp; die Zeit steht dann nur im Tagebuch. Variante im Entwurf: kurze Ergebnis-Einblendung vor dem Schließen (mehr Eingriff in den Beendigungsablauf).

### PO-Entscheidung (2026-12-02)
Entwurf freigegeben: Tipp auf den Ring beendet das Halten; Halten als letzter Schritt schließt sofort (wie heute). Texte wörtlich im Issue-Kommentar #163.
