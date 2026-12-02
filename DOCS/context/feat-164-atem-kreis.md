# Context: feat-164-atem-kreis (#164, Epic #160 G4)

## Request Summary
Je Atemübung wählbare Darstellung „Kreis“ neben den heutigen „Ringen“ (Standard bleibt Ringe). Der Kreis
wächst beim Einatmen, bleibt beim Halten, schrumpft beim Ausatmen. Ist „Bewegung reduzieren“ an, bewegt er
sich nicht in der Größe, sondern ruhiger. Entwurf vor der Spec (PO-Regel 2026-09-22).

## Related Files
| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/Tabs/AtemView.swift` | `Preset` (Codable, Z. 63–141), `PhaseProgressView` (Z. 648–820: zwei `CircularRing`, Mitte Pfeil oder Halte-Uhr #163), `EditorView` (Z. 905ff) |
| `Meditationstimer iOS/Models/FlowSpec.swift` | `FlowLook` (breath/workout) = Grundform, nicht Darstellung; Brücke `FlowSpec(preset)` |
| `Meditationstimer iOS/Models/ClaudeApply.swift:189` | `applyBreath` baut Preset neu → würde gewählte Darstellung bei Claude-Aktualisierung verlieren |
| `Meditationstimer iOS/Tabs/MeditationTab.swift:66,145` | Speichert Vorgaben als JSON unter `atemPresets` (AppStorage) |
| `Meditationstimer iOS/Localizable.xcstrings` | neue Texte DE/EN |
| `LeanHealthTimerTests/BreathSectionsTests.swift`, `FlowSpecBridgeTests.swift` | Muster für Codable-/Alt-Daten-Tests |

## Existing Patterns
- Neue Preset-Felder sind optional (`sections: [BreathSection]?`, `claude`, `modifiedAt`): Alt-JSON ohne Feld bleibt gültig.
- Phasenfortschritt `fractionPhase` (0→1 je Schritt) und `phase` (inhale/holdIn/exhale/holdOut) liegen in `PhaseProgressView` bereits vor → Kreisgröße ist reine Funktion daraus.
- Halten bis Tippen (#163): Mitte zeigt Halte-Uhr, Tippfläche als Overlay – muss im Kreis-Modus gleich funktionieren.
- Entwurfsseiten: `DOCS/artifacts/feat-163-atem-halten/entwurf.html` (Telefon-Attrappen in App-Farben, hell/dunkel).

## Dependencies / Dependents
- Abhängig von #161 (erledigt). Unabhängig von G5–G7.
- Live Activity, Watch, Karte in der Liste: zeigen die Darstellung nicht, bleiben unverändert.

## Recherche
- SwiftUI `@Environment(\.accessibilityReduceMotion)`; Apple: bei Bewegungsauslösern Alternativ-Animationen
  anbieten; Skalieren/Zoomen gilt als solcher Auslöser
  (https://developer.apple.com/help/app-store-connect/manage-app-accessibility/reduced-motion-evaluation-criteria,
  https://www.createwithswift.com/ensure-visual-accessibility-supporting-reduced-motion-preferences-in-swiftui/).
  → Bei „Bewegung reduzieren“: feste Größe, Helligkeit/Deckkraft blendet statt Wachsen.

## Risks
- Claude-Aktualisierung (`applyBreath`) setzt Darstellung zurück → in Spec klären (Darstellung übernehmen).
- Kreis-Modus darf Halte-Tippfläche (#163) und UI-Kennungen (`atem.session.*`) nicht verlieren.
- Zeitgesteuerte Animation im UI-Test schwer prüfbar → Größe als reine Funktion unit-testen, UI-Test prüft Kennung/Auswahl.

## Analysis

**Type:** Feature (Epic #160 G4)

### Affected Files
| Datei | Change | Inhalt |
|---|---|---|
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY | `enum BreathDisplay { rings, circle }`, `Preset.display: BreathDisplay?` (nil = Ringe, auch im init), reine Funktion `AtemView.circleScale(cue:fraction:)`, Kreis statt Ringe in `PhaseProgressView` (Mitte/holdTapArea/Kennungen bleiben), `accessibilityReduceMotion` → feste Größe + Deckkraft, Umschalter „Darstellung“ im `EditorView` (Ringe speichert nil) |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY | `applyBreath` übernimmt beim Update `display` der alten Vorgabe (1 Zeile) |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | Darstellung/Display, Ringe/Rings, Kreis/Circle, ggf. Halten/Hold |
| Tests (`LeanHealthTimerTests/…`, `LeanHealthTimerUITests/…`) | CREATE/MODIFY | Alt-JSON ohne Feld → Ringe; circleScale-Kurve; applyBreath behält display; UI: Umschalter wählen, Sitzung zeigt Kreis-Kennung, Halten-Tippen im Kreis |

### Scope / Risk
~85–110 LoC App-Code, 3 App-Dateien. Risiko niedrig–mittel: zentrale Sitzungsansicht, aber Standard (Ringe) unverändert.

### Technical Approach
Kreisgröße = reine Funktion aus Schritt-Art und Phasenanteil: inhale lerp(min→max), holdIn max, exhale lerp(max→min), holdOut/untilTap min; stetig an Phasengrenzen. Der vorhandene 0,05-s-Timer treibt die Größe; keine zusätzliche withAnimation. Reduce Motion: Maßstab fest, Deckkraft folgt derselben Funktion (Quelle Apple Reduced-Motion-Kriterien).

### Varianten (Plan-Agent)
| Variante | LoC App | Dateien | Alt-Daten | je Übung |
|---|---|---|---|---|
| Feld im Preset (gewählt) | ~100 | 3 | gültig | ja |
| FlowLook erweitern | ~130 | 5 | FlowSpec-Codable betroffen | ja, vermischt Form/Darstellung |
| globale Einstellung | ~50 | 3 | gültig | nein (verfehlt Ticket) |

### Open Questions (PO, per Entwurf)
- Entwurf A (Kreis allein, Sitzungsfortschritt nur über „Runde x / y“) oder B (Kreis im Sitzungsring)? Plan-Agent empfiehlt B (Gesamtfortschritt bleibt sichtbar), Haupt-Agent A (ruhiger). → PO-Entscheidung.
- Entwurf: `DOCS/artifacts/feat-164-atem-kreis/entwurf.html`, https://claude.ai/artifact/738phHjug61Q4LT5UJ76CJ
- Hinweis Spec: Ändern der Darstellung setzt `modifiedAt` → sperrt spätere Claude-Aktualisierung wie jede andere iPhone-Änderung (gewollt).

### PO-Entscheidung (2026-12-02)
Henning wählt **Alternative B: Kreis im Sitzungsring** (äußerer Sitzungsring bleibt, Kreis wächst/schrumpft darin, Phasenwort in der Mitte). Entwurf A (Kreis allein) verworfen; globale Einstellung verworfen. Sonderfälle (Bewegung reduzieren, Halten bis Tippen) und Texte wie im Entwurf.
