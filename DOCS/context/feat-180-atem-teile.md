# Kontext: feat-180-atem-teile (Issue #180, Epic #160 S2)

## Request Summary

Claude soll Atemübungen beschreiben können, die aus bis zu fünf Abschnitten mit eigenem Muster und eigener
Rundenzahl bestehen, einen Abschnitt „Halten bis Tippen“ enthalten, die Darstellung Kreis wählen und die ganze
Folge als Runden wiederholen. Die App nimmt die Beschreibung an und spielt sie ohne Zutun im festen Rahmen der
Meditation ab. Bestand (Box 4-4-4-4 im Format ohne Abschnitte) läuft unverändert. App, Prüfer, Dienst und
Vertrag ändern sich im selben Schritt. Lieferprobe: „Wim-Hof-Runden“.

**Ziel vor Ticket (CLAUDE.md, PO 05.12.2026):**
- Bereich: Meditation.
- Baustein: Abschnitt (`sections`), Ende auf Tippen (`untilTap`), Darstellung (`display: circle`), Runden der Folge (`rounds`).
- Was die App schon kann: Abschnitte (G2 #162), Halten bis Tippen (G3 #163), Kreis (G4 #164) – alles im
  App-Modell `AtemView.Preset` (`sections`, `display`), aber nur über die eingefrorenen Editoren erreichbar.
- Echter Unterschied: (1) Claude kann diese Bausteine liefern (heute nimmt der Prüfer nur die vier Atemzeiten und
  `rounds` an); (2) „Runden der ganzen Folge“ gibt es in der App nicht – ein `Preset` mit Abschnitten hat keine
  äußere Wiederholung (`repetitions` spiegelt nur den ersten Abschnitt).

## Related Files

| Datei | Rolle |
|---|---|
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json` | Vertrag; S2-Zeilen „Abschnitt“, „Atem“, „Ende auf Tippen“ heute „nein“ |
| `Contracts/deliveries/vertrag/s2-wim-hof-runden.json` | Lieferprobe S2 (`deliverableToday: false`, `newFields: sections, display`) |
| `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json` | S11 nutzt S2-Felder |
| `Contracts/deliveries/valid/breath.json` u. a. `breath-*.json` | Bestand-Beispiele ohne Abschnitte |
| `Contracts/validator/src/index.ts` (`checkBreath`, Z. 196–211), `messages.ts` | Prüfer: nur flache Zeiten + `rounds`, Gesamtzeit ≤ 3600 s |
| `Contracts/schema/delivery-v1.schema.json` (`$defs/breath`, Z. 485) | JSON-Schema |
| `server/src/write-tools.ts` (`V2_FIELDS`, Z. 110) | Fassung `/2` nur bei `parts`, `reps`, `bothSides` |
| `server/src/mcp.ts` (Z. 165 `breath_create`) | Werkzeugbeschreibung und Feldtexte |
| `server/src/read-tools.ts` (`breathTotal`, Z. 142) | Katalogdauer aus flachen Feldern |
| `server/test/vertrag.test.ts`, `server/test/workout-teile.test.ts` | Muster für Dienst-Tests (S1) |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` (`ClaudeBreath` Z. 34, Lesen Z. 161) | App-Leser: nur flache Felder |
| `Meditationstimer iOS/Models/ClaudeApply.swift` (`applyBreath` Z. 197) | Abbildung auf `Preset`; behält `display` aus Bestand |
| `Meditationstimer iOS/Tabs/AtemView.swift` (`Preset` Z. 68, `BreathSection` Z. 152, Abspieler Z. 713/746, Editor ab Z. 1001) | App-Modell, Abspieler, eingefrorener Editor |
| `Meditationstimer iOS/Models/FlowSpec.swift` (`init(_ preset:)` Z. 70) | Brücke Preset → Ablauf |
| `Meditationstimer iOS/Models/TranscriptBuilder.swift` (Z. 126) | Abschrift an den Dienst: flache Felder (erster Abschnitt) |
| `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift`, `ClaudeApplyTests.swift`, `FlowSpecBridgeTests` | Bestandstests |
| `LeanHealthTimerUITests/AtemSectionsUITests`, `AtemKreisUITests`, `WorkoutTeileUITests.swift` | UI-Bestand und Muster (S1) |

## Existing Patterns

- **S1 (#193) ist die Vorlage:** Format `/2` bei neuen Feldern (`V2_FIELDS`), App meldet `X-Delivery-Formats: 1,2`,
  Teile werden **beim Annehmen ausgerollt** (Teil × Runde × Schritt) zu einer flachen Folge im Bestandsmodell.
  Prüfer, Schema, Dienst, App-Leser, Vertrag und Beispiele im selben Änderungssatz; Tests: Unit
  (`ClaudeProgramPartsTests`), UI (`WorkoutTeileUITests`), Dienst (`workout-teile.test.ts`), `Scripts/test-vertrag.sh`.
- Einspeisung im UI-Test: Startargument `uitest-claude-apply`, Umgebung `UITEST_CLAUDE_DELIVERY` (JSON der Lieferung).
- `Preset.sections` ab zwei Abschnitten oder bei Halten-bis-Tippen gesetzt; flache Felder = erster Abschnitt (`withSections`).
- Halten bis Tippen: `BreathSection(inhale:0, holdIn:0, exhale:0, holdOut:0, rounds:1, untilTap:true)`.
- `Preset.display == .circle` = Kreis, `nil` = Ringe.

## Dependencies / Dependents

- Abhängig von S1 (#193, im Hauptstand). S11 (#202) nutzt die S2-Felder. S4 (#211) baut Stille/Glocken auf `sections` auf.
- Parallel: S6 (#173) schreibt auf dem iMac am Vertrag (Gewohnheiten-Abschnitt) → vor Auslieferung Hauptstand einarbeiten,
  Konfliktstellen voraussichtlich `lieferformat.md`, `felder.json`, ggf. Prüfer/Schema.

## Existing Specs

- `DOCS/specs/features/feature-193-workout-teile.md` (S1, Aufbau übernehmen)
- `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (K1–K7)
- `openspec/specs/integrations/claude-lieferformat.md`

## Risks

1. **Runden der ganzen Folge** fehlen im App-Modell. Ausrollen (Muster S1) ergibt bei Wim-Hof 9 Abschnitte, mehr als die
   5 des Editors; der Editor zeigt sie, fügt aber keine hinzu. Alternative: neues Feld im `Preset` (äußere Runden) –
   mehr Code in Abspieler und Brücke.
2. Gesamtzeit-Grenze: Halten bis Tippen zählt 0; Grenze 3600 s muss über Abschnitte × Runden gerechnet werden.
3. Katalog-Dauer im Dienst (`breathTotal`) rechnet aus der App-Abschrift nur den ersten Abschnitt (Altbefund seit G2).
4. `title` je Abschnitt steht im Vertrag (S2-Zeile), die App hat dafür keine Anzeige (K5).
5. Vertragskonflikt mit S6 beim Einarbeiten des Hauptstands.
6. UI-Tests mit Halten bis Tippen und 30 Atemzügen à 4 s dauern lange (Wim-Hof ≈ 3 × (120 + Tippen + 21) s ≈ 7 min).

## Analysis

**Type:** Feature (Epic #160, Schritt S2, Bereich Meditation).

**Von Claude lieferbar nach dem Schritt:** ja – `breath_create` nimmt `sections`, `untilTap`, `display` und Runden der Folge an.

### Varianten „Runden der ganzen Folge“

| | A: beim Annehmen ausrollen | B: neues Preset-Feld | C: ablehnen |
|---|---|---|---|
| App-Zeilen (Schätzung) | ~90 | ~220+ | ~50 |
| Neue sichtbare Texte | 0 | ≥1 („Durchgang“) | 0 |
| Abspieler ändert sich | nein | ja | nein |
| Lieferprobe Wim-Hof (3 × 3 Abschnitte) | läuft (9 Abschnitte) | läuft | scheitert |
| Risiko | niedrig, Muster S1 | mittel | Vertragsbruch |

**Entscheidung: A** (wie S1 bei Workout-Teilen). Preis: Der eingefrorene Editor zeigt 9 Abschnitte (fügt ab 5 keine hinzu, begrenzt aber nichts), die Folgerunde „3“ ist danach nicht mehr ablesbar; Abspieler zeigt „Abschnitt x von 9“ und „Runde r / n“ wie heute.

### Affected Files (Change Type)

| Datei | Änderung |
|---|---|
| `Contracts/deliveries/vertrag/s2-wim-hof-runden.json` | MODIFY (`deliverableToday: true`) |
| `Contracts/deliveries/valid/breath-wim-hof-runden.json`, `breath-anhalte-tabelle.json`, `breath-abendatem-kreis.json`, `breath-fuenf-abschnitte.json`, `breath-kreis-flach.json` | CREATE |
| `Contracts/deliveries/invalid/breath-sections-six.json` u. a. Grenzfälle | CREATE |
| `Contracts/validator/src/index.ts` (`checkBreath`), `messages.ts`, Tests | MODIFY |
| `Contracts/schema/delivery-v1.schema.json` (`$defs/breath`) | MODIFY |
| `server/src/write-tools.ts` (`V2_FIELDS` + `sections`, `display`), `server/src/mcp.ts` (Feldtexte `breath_create`) | MODIFY |
| `server/test/atem-abschnitte.test.ts` | CREATE |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`, `Scripts/test-vertrag.sh` (falls Prüfung nötig) | MODIFY |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` (`ClaudeBreath` + Leser) | MODIFY |
| `Meditationstimer iOS/Models/ClaudeApply.swift` (`applyBreath`: ausrollen, `display`) | MODIFY |
| `LeanHealthTimerTests/ClaudeBreathSectionsTests.swift` | CREATE |
| `LeanHealthTimerUITests/AtemLieferungUITests.swift` | CREATE |

### Regeln (für die Spec)

- Atem-Lieferung: **entweder** flach (Bestand: vier Zeiten + `rounds` 1–99) **oder** `sections` (1–5); beides zugleich ist ein Fehler.
- Mit `sections`: `rounds` an der Folge optional, 1–10, fehlt = 1.
- Abschnitt Atem: `inhaleSeconds` 1–60, `exhaleSeconds` 1–60 (Pflicht), `holdInSeconds`/`holdOutSeconds` 0–60 (optional, fehlt = 0), `rounds` 1–99 (optional, fehlt = 1).
- Abschnitt Halten: nur `untilTap: true`, keine weiteren Felder; mindestens ein Atem-Abschnitt in der Folge.
- Ausgerollt (Folgerunden × Abschnitte) höchstens 30 Abschnitte; Gesamtzeit höchstens 3600 s (Halten bis Tippen zählt 0).
- `display`: nur `circle`, erlaubt mit und ohne `sections`. Fehlt es bei einer Aktualisierung, bleibt die lokale Darstellung (Verhalten #164).
- `title` je Abschnitt: in S2 **nicht** angenommen (App zeigt keinen Abschnittstitel, K5); Vertrag verschiebt ihn zu S5 (Satz je Abschnitt).
- Fassung `/2`, sobald `sections` oder `display` vorkommt; flache Atemübungen bleiben `/1`.
- App: Ausrollen in `Preset.sections` über `withSections`; ein einzelner Atem-Abschnitt mit Folgerunde 1 bleibt flach (Bestandsform).

### Scope / Risk

~90 App-Zeilen (Grenze 250), 2 App-Dateien, Rest Contracts/Dienst/Tests. Risiko mittel: Schnittstelle Dienst↔App, Bestand (Box) muss unverändert bleiben.

### Reihenfolge

1. Lieferprobe zuerst: Beispieldateien + roter Dienst-, Prüfer-, Unit- und UI-Test (Wim-Hof aus `Contracts/deliveries/valid/`).
2. Prüfer, Schema, Dienst (`V2_FIELDS`, Feldtexte).
3. App-Leser und Ausrollen.
4. Vertrag fortschreiben, `Scripts/test-vertrag.sh`, Hauptstand (S6) einarbeiten.

### Dependencies

S1 (#193) im Hauptstand. Parallel S6 (#173) am Vertrag → vor Auslieferung Hauptstand einarbeiten.

### Nebenbefund (nicht im Umfang, PO-Meldung ohne Ticket)

Katalogdauer im Dienst und Abschrift der App rechnen nur den ersten Abschnitt (seit G2). Wim-Hof erscheint im Katalog mit 120 s statt ~7 min.

### Open Questions

Keine Produktfrage. Werte der Beispiele „Anhalte-Tabelle“ und „Ruhiger Abendatem mit Kreis“ legt Claude fest (PO 05.12.2026: Claude konfiguriert):
- Anhalte-Tabelle: 5 Abschnitte ein 4 / halten 10, 15, 20, 25, 30 / aus 6, je 3 Runden – deckt zugleich AC-3 (fünf Teile mit eigenem Muster und eigener Rundenzahl: Rundenzahl 4, 3, 3, 2, 2).
- Ruhiger Abendatem mit Kreis: Kreis, 2 Abschnitte 4-0-6 × 6 und 4-0-8 × 6.
- AC-1 bleibt bei der echten Wim-Hof-Datei (bindend); UI-Test dauert ~7 min.
