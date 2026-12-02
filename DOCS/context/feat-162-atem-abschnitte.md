# Kontext: feat-162-atem-abschnitte (#162, Epic #160 G2)

## Request Summary
Eine Atemübung kann aus mehreren Abschnitten bestehen (z. B. erst Box-Atmung, dann 4-7-8), je Abschnitt eigenes
Muster und eigene Runden. Anzeige während der Übung: „Abschnitt 2 von 3 · 4-7-8“ über den Ringen, darunter
„Runde x / y“ (Entwurf A1-alt in `docs/artifacts/spike-159-formenkatalog/entwurf.html`, Artefakt
https://claude.ai/artifact/XA4djEpqDJ6SKCnNZ3NmDB). Eigene Vorgaben können Abschnitte bekommen. Bestehende Vorgaben
laufen unverändert. Nicht enthalten: Halten bis Tippen (G3, #163), atmender Kreis (G4, #164), Lieferformat v2 (G19/G20).

Hinweise aus #161 (Adversary): Abspieler klemmt `rounds` auf ≥ 1 (F001); Schlusspause der letzten Runde entfällt (F002) –
bei Abschnitten: nur nach der letzten Runde des letzten Abschnitts? Heute: nach exhale/holdOut der letzten Runde
`finished`, d. h. holdOut der letzten Runde wird gespielt. Zu klären in der Analyse.

## Related Files (MI = `Meditationstimer iOS`)
- `MI/Models/FlowSpec.swift` – FlowSpec/FlowSection/FlowStep + Leser-Brücke `FlowSpec(AtemView.Preset)` (48-55). Noch kein Verbraucher.
- `MI/Tabs/AtemView.swift`
  - `Preset` 43-80: flache Pflichtfelder inhale/holdIn/exhale/holdOut/repetitions, synthetisiertes Codable; `rhythmString` 71, `cycleSeconds` 72, `totalSeconds` 73.
  - Liste `Row` 206, `PresetInfoSheet` 307/309 (zeigen Rhythmus, Runden, Dauer).
  - `SessionCard` 350+: `duration(for:)` 389-395, Live Activity `requestStart`/`update` (~413, ~446, ~795, endDate = ganze Sitzung, nur Phase 1–4, keine Runde), `sessionTotal` 442.
  - Zwei `advance()`: `SessionCard.advance` ~459-490 (vermutlich tot) und `PhaseProgressView.advance` ~683-720 (aktiv, aus 0,05-s-Timer `checkPhaseProgress`). `setPhase` in PhaseProgressView baut ein Wegwerf-`SessionCard` für `duration(for:)`.
  - Rundentext 626: `"Round %d / %d"` (Localizable.xcstrings).
  - `EditorView` 804-890: Emoji, Name, „Rhythm (Seconds)“ vier Räder 0…60, „Repetitions“ 1…99, Gesamtdauer, Löschen, Abbrechen/Sichern.
- `MI/Tabs/MeditationTab.swift`: Liste `presets` 26-30, `defaultPresets` 66-71, AddPresetCard 145, `SessionCard(preset:)` 276, laden/sichern 491-518 (`migratingPresets` 503-512).
- `MI/Models/ClaudeStore.swift` 23-32 (`Preset.loadStored`, unlesbar → Sicherung `atemPresetsBackup.` + Standardliste), 72-78.
- `MI/Models/ClaudeApply.swift` 189-205 `applyBreath` (Claude-Lieferung → Preset, flach; Update ersetzt ganzes Preset, `id` bleibt).
- `MI/Models/ClaudeDelivery.swift` 28-32/151-158 `ClaudeBreath` (flache Felder).
- `MI/Models/TranscriptBuilder.swift` 126-133 `breath(_:)` – Abschrift an Claude, flache Felder.
- Contracts/ + server/ (Lieferformat v1, `breath_create`) – NICHT Teil von G2 (G19–G21).
- `MI/Models/BreathPreset.swift` – anscheinend unbenutzt.
- Unberührt: Watch, Widget, Shortcuts/AppIntents (namensbasiert), Erinnerungen (nur `breathId`), SessionDiary (nur Id + Dauer).

## Existing Patterns
- ADR 0001: neue Felder in UserDefaults-Codables sind **optional**; Bestand läuft über die Leser-Brücke unverändert.
- Golden-Tests je Vorgabe in `LeanHealthTimerTests/FlowSpecBridgeTests.swift` („gleiche UUID = gleicher Ablauf“).
- Unlesbare Listen werden gesichert, nie überschrieben (ClaudeStoreTests AC-6b/AC-8).

## Dependencies / Dependents
- Abhängig von #161 (gemergt, PR #189).
- G3 (#163) baut auf G2 auf (halten bis Tippen als Abschnitt); G9 (#169) Sperrbildschirm mehrstufig – Live Activity bleibt in G2 wie heute.

## Existing Specs
- `openspec/specs/` Spec von #161 (Ablauf-Modell) – im Ordner der Feature-Specs.

## Risks
- **Datenverlust:** Pflichtfeld oder falsches Format im Preset → alte Daten unlesbar → Standardliste. Neues Feld nur optional (z. B. `sections: [FlowSection]?`), flache Felder bleiben = erster Abschnitt bzw. Rückfall.
- **Abschrift an Claude:** `TranscriptBuilder` meldet nur flache Felder; eine eigene Übung mit Abschnitten erscheint für Claude als ihr erster Abschnitt (bzw. was in den flachen Feldern steht). Format v2 ist G19/G20 – in der Analyse entscheiden, was die flachen Felder dann enthalten.
- **Claude-Update überschreibt** ein Preset komplett (`applyBreath`) – Abschnitte, die Henning einer Claude-Übung gegeben hat, gingen verloren; Überschreibschutz `modifiedAt` greift aber bereits.
- **Umfang:** Modell (~30) + Abspieler auf FlowSpec (~80) + Anzeige (~15) + Editor für Abschnitte (~100) ≈ 225–250 Zeilen App-Code, knapp an der Grenze. Toter `SessionCard.advance` darf zusätzlich entfallen (Löschen zählt nicht).
- **Editor-UI ist sichtbar neu** und im Entwurf nicht gezeigt → Entwurf vor der Spec (PO-Regel 2026-09-22).
- Kein bestehender UI-Test fährt die Atem-Sitzung bis zum Phasenwechsel oder den Editor-Rhythmus; außer `test_breathingExercise_backgroundForeground_sessionStillRunning` (#161).

## Analysis

**Type:** Feature (Epic #160, G2)

### Affected Files (Change Type)
| Datei | Änderung | App-LoC (Schätzung) |
|---|---|---|
| `MI/Tabs/AtemView.swift` – `Preset` | MODIFY: optionales `sections: [BreathSection]?`, `resolved` (= sections ?? flache Felder als ein Abschnitt), `totalSeconds` = Summe über `resolved` (rounds auf ≥ 1 geklemmt) | ~20 |
| `MI/Tabs/AtemView.swift` – `BreathSection` (oder eigene Datei `MI/Models/BreathSection.swift`) | CREATE: inhale/holdIn/exhale/holdOut/rounds, Codable/Hashable | ~12 |
| `MI/Tabs/AtemView.swift` – `PhaseProgressView` | MODIFY: spielt `FlowSpec(preset)` ab (Cursor Abschnitt/Runde/Schritt), `setPhase(step)`, Anzeige „Abschnitt n von m · Muster“ bei >1 Abschnitt, „Runde x / y“ je Abschnitt | ~45 netto |
| `MI/Tabs/AtemView.swift` – `SessionCard` | DELETE: toter `advance`/`setPhase`/`soundName`/`duration(for:)` soweit unbenutzt (zählt nicht) | 0 |
| `MI/Tabs/AtemView.swift` – `EditorView` | MODIFY: lokales `[BreathSection]`, je Abschnitt die heutigen Räder + Runden, „Abschnitt hinzufügen“, Abschnitt löschen; 1 Abschnitt ⇒ exakt wie heute, speichert flach mit `sections = nil` | ~75 |
| `MI/Models/FlowSpec.swift` | MODIFY: Brücke iteriert `resolved`; für `sections == nil` byte-gleich | ~12 |
| `MI/Localizable.xcstrings` | MODIFY: „Abschnitt %d von %d · %@“, „Abschnitt hinzufügen“, Löschen-Label (DE/EN) | ~3 Einträge |

Summe ≈ 165–215 Zeilen App-Code in 2–3 Dateien → passt in eine Runde. Schnitt-Reserve: G2a (Modell+Brücke+Abspieler ~90) / G2b (Editor ~75), falls nach dem Abspieler > 200.

### Scope / Risk
- Risiko **mittel**: zentraler Abspieler der Atemübung wird ersetzt; gespeicherte Daten berührt (nur optionales Feld).
- Datenverlust ausgeschlossen, solange `sections` optional ist (synthetisiertes Codable nutzt decodeIfPresent); Test „alte JSON ⇒ sections == nil“.
- Flache Felder spiegeln bei Abschnitten den **ersten Abschnitt** (nur beim Sichern geschrieben) → Listenzeile, Info-Blatt, `TranscriptBuilder`, `applyBreath` unverändert lauffähig; Claude sieht bis G19/G20 nur Abschnitt 1.
- `applyBreath` ersetzt ein Preset ganz (sections = nil); Überschreibschutz `modifiedAt` schützt von Henning bearbeitete.
- `Preset`-Gleichheit umfasst künftig `sections` – Vergleiche in ClaudeStore/MeditationTab prüfen.

### Technical Approach (Variante A, gewählt)
| Variante | Kern | App-LoC | Urteil |
|---|---|---|---|
| A | `sections: [BreathSection]?` (4 Sekunden + Runden) | ~25 Modell | gewählt: entspricht Editor, verlustfrei |
| B | `sections: [FlowSection]?` (generische Schritte) | ~35 + verlustbehaftete Abbildung im Editor | verworfen: legt Format vor G19/G20 fest |
| C | flache Felder durch Abschnitte ersetzen | hoch | verworfen: ADR-Regel, Unlesbar-Risiko |

Abspieler: erster echter Verbraucher von `FlowSpec`. Cursor: nächster Schritt → sonst nächste Runde (`max(1, rounds)`, F001) → sonst nächster Abschnitt (Runde 1) → sonst fertig. Halten mit 0 s fehlt in der Brücke wie im alten `advance`; Ein-/Ausatmen immer. **Letztes Halten (holdOut) der letzten Runde wird weiter gespielt** – F002 (Schlusspause auslassen) gilt nur für Workout-`rest`, nicht für Atem. `onPhaseChanged` nach jedem Schrittwechsel (statt `phase != oldPhase`; gleichwertig für alle heutigen Vorgaben). Klang, `sessionTotal`, Live-Activity-`endDate` über `preset.totalSeconds` – für Ein-Abschnitt-Vorgaben identisch zu heute. Live Activity bleibt Phase 1–4 (mehrstufig = G9).

Alternative Editor: Zeile „Abschnitte“ → Unterliste → Unter-Editor je Abschnitt (~+60 LoC, optisch sicherer). Entscheidung per Entwurf (PO-Regel 2026-09-22).

### Dependencies
- #161 gemergt. Folgeschritte G3 (#163) bauen auf dem Abschnitt-Abspieler auf.
- Nicht berührt: Contracts/, server/ (Lieferformat v1), Watch, Widget, Shortcuts, Erinnerungen, SessionDiary.

### Open Questions (PO)
1. Entwurf Editor freigeben: Abschnitte direkt im Formular vs. eigene Unterseite.
2. Anzeige-Muster: „4-7-8“ (Halten 0 weggelassen, wie Entwurf) – Annahme: abschließende 0 entfällt in der Abschnitts-Zeile.
3. Höchstzahl Abschnitte: Annahme 5.

### Tests (Plan)
- Unit: alte JSON dekodiert (sections nil); Abschnitte Round-Trip; `totalSeconds` = Summe; Brücke N Abschnitte; Abspielreihenfolge Golden (Ein-Abschnitt = heute; Mehr-Abschnitt in Reihenfolge); Spiegelung erster Abschnitt beim Sichern.
- UI: Editor Abschnitt hinzufügen → Sichern → Sitzung zeigt „Abschnitt 1 von 2 · …“ und wechselt zu Abschnitt 2 (kurze Sekunden).

### Entwurf Editor (PO-Freigabe 2026-12-02: Aufklappen, Kommentar an #162)
- Seite (kontounabhängig im Issue-Kommentar #162 eingebettet, Commit 3be8db9): Repo: `docs/artifacts/feat-162-atem-abschnitte/entwurf.html` (+ `img/heute-editor-*.png`, echte Simulator-Screenshots 2026-12-02)
- Empfehlung: Abschnitte zum Aufklappen (ein Muster ⇒ wie heute + Zeile „＋ Abschnitt hinzufügen“; ab 2: Liste „Abschnitt n · 4-7-8 · 4 Runden“, aufgeklappt Räder + Runden + „Abschnitt entfernen“; neuer Abschnitt kopiert den letzten; max. 5)
- Alternative: alle Abschnitte offen untereinander („Abschnitt n · Rhythmus (Sekunden)“, „Abschnitt n · Runden“)
- Nach Freigabe: Kommentar ans Issue #162 mit gewählter Variante und wörtlichen neuen Texten.
