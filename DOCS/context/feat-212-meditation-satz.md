# Kontext: #212 S5/11 Meditation — Satz je Abschnitt

Epic #160 · Schritt 5 von 11 · ADR 0002 · Vorgänger S4 (#211, gemergt 2026-12-06), G8 (#168 Einstiegstext)

## Request Summary

Jeder Abschnitt einer gelieferten Meditation kann neben dem Titel (seit S4) einen Satz (`text`) tragen, den der
Abspieler während des Abschnitts zeigt und beim Abschnittswechsel ersetzt. Dazu eine leise Glocke (`bell.soft`).
Lieferprobe „Körperreise am Abend“ (8 Stille-Abschnitte à 90 s mit Satz, leise Glocke am Anfang, kein Schlussgong).
Raster: Metta, Muskelentspannung (5 s anspannen / 20 s lösen je Körperteil), Leitsatz für den Tag.

## Ziel vor Ticket (Projektregel)

- Bereich: Meditation. Baustein: Abschnitt mit Titel und Satz (ADR 0002, Meditationsrahmen).
- Schon da: Titel je Abschnitt und Anzeige „Abschnitt x von y · Titel“ (S4), Einstiegstext nur in der offenen
  Meditation (G8, ein Satz vor dem Start, `@AppStorage("introText")`), Glocke `takt`.
- Echter Unterschied: gelieferter Satz je Abschnitt, wechselt im Ablauf; leise Glocke. Fähigkeit des Rahmens → wird gebaut.

## Related Files (Bestand nach S4)

**Vertrag / Prüfer / Dienst** (zählen nicht als App-Code)
- `DOCS/vertrag/lieferformat.md` Meditation-Tabelle Zeile „Satz je Abschnitt … S5 … nein“; S4-Schärfung: `text` unbekannt,
  `soft` unbekannt, 1–5 Abschnitte; Gemeinsamer Begriff `text`: „ein Satz oder eine Frage, bis 300 Zeichen“.
- `DOCS/vertrag/felder.json` (`text`, `soft` → S5).
- `Contracts/deliveries/vertrag/s5-koerperreise-am-abend.json` (`deliverableToday:false`, 8 Abschnitte!).
- `Contracts/validator/src/index.ts`: `checkBreathSection` Z. 216, `checkSilenceSection` Z. 231 (bell nur atStart/everyMinutes),
  Folge 1–5 Abschnitte Z. 267ff, `MAX_SECTIONS_ROLLED_OUT = 30` Z. 200; `messages.ts` hat `TEXT_EMPTY`, `TEXT_TOO_LONG`.
- Ungültige Beispiele, die S5 berührt: `invalid/breath-bell-soft.json`, `invalid/breath-section-title.json` (prüft heute `text`?),
  `invalid/breath-sections-six.json` (6 Abschnitte — Körperreise hat 8).
- `server/src/mcp.ts` `BREATH_FIELDS` Z. 84–90, `breath_create` Z. 171 („bis zu fünf Abschnitten“); `server/test/meditation-stille.test.ts` (Muster S4), `vertrag.test.ts`.

**App**
- `Models/ClaudeDelivery.swift` `ClaudeBreathSection` Z. 38–39, `readBreathSections` Z. 258–271 (1…5), `readSection` Z. 276–300,
  `readSilenceSection` Z. 302–319.
- `Tabs/AtemView.swift` `BreathSection` Z. 164–187 (`title` da, `text`/`bellSoft` fehlen), `Preset.withSections` Z. 122,
  `PhaseProgressView` Z. 714ff (Abschnittsanzeige Z. 740–746, `sectionName` Z. 797), Glocke Z. 596–597 und 981–982 (`takt`),
  `GongPlayer.play(named:)` Z. 310 (Lautstärke `AudioTestMode.volumeFactor()`).
- `Models/ClaudeApply.swift` `applyBreath` (Übernahme der Abschnittsfelder).
- `Models/FlowSpec.swift` Z. 85–92 Stille-Ausrollen; `FlowStep` hat kein Lautstärke-Merkmal.
- G8: `Models/IntroText.swift` (`maxLength` 140), `Tabs/MeditationTab.swift` Z. 41, 392–410, 471.

**Tests (Muster)**: `LeanHealthTimerUITests/MeditationLieferungUITests.swift` (S4), `IntroTextUITests.swift`,
`LeanHealthTimerTests/MeditationStilleFlowTests.swift`, `ClaudeMeditationSilenceTests.swift`.

## Existing Patterns

- Neue Lieferfähigkeit = Vertrag + Prüfer + Dienst + App-Leser + Abspieler im selben Schritt (S1, S2, S4).
- Optionale Codable-Felder an `BreathSection` → Altbestand bleibt lesbar.
- Lieferprobe im UI-Test mit Datei aus `Contracts/deliveries/valid/`, je Lauf neue `deliveryId`.

## Risks / offene Punkte für die Analyse

1. **Abschnittszahl:** Körperreise hat 8, Muskelentspannung braucht ≥ 12 Abschnitte; Grenze heute 1–5 (Prüfer, App-Leser,
   Dienst-Text). Muss in S5 angehoben werden (ausgerollt bleibt ≤ 30).
2. **Höchstlänge:** Vertrag (Gemeinsamer Begriff) sagt 300 Zeichen, G8 kürzt auf 140.
3. **Leise Glocke:** keine eigene Datei; Möglichkeit: `takt` mit geringerer Lautstärke.
4. **Ort des Satzes** im Abspieler (Ringmitte zeigt bei Stille die Restzeit) → Entwurf für den PO nötig.
5. UI-Test mit 90-s-Abschnitten: Wechsel dauert 90 s; Muskelentspannung (5 s) taugt für den Wechsel-Test.
6. Ungültige Beispiele `breath-bell-soft`, `breath-sections-six` werden gültig → umstellen.

## Analysis

**Von Claude lieferbar: ja** (über das vorhandene Werkzeug `breath_create`, neue Felder `text` je Abschnitt und `bell.soft`).

### Ziel vor Ticket
Bereich Meditation, Baustein „Abschnitt“ des Meditationsrahmens (ADR 0002: „optional ein Satz je Abschnitt“). Die App kann
Titel je Abschnitt (S4) und einen Einstiegstext nur für die offene Meditation (G8). Echter Unterschied: gelieferter Satz je
Abschnitt, der im Ablauf wechselt, plus leise Glocke und mehr als 5 Abschnitte. Fähigkeit des Rahmens, kein Einzelfall → wird gebaut.

### Befunde (3 Explore + Plan)
- Abschnittsgrenze 1…5 an drei Orten: Prüfer `Contracts/validator/src/index.ts:273`, App-Leser `ClaudeDelivery.swift:269`,
  Dienstbeschreibung `server/src/mcp.ts:89/171`. Ausrollgrenze 30 und Gesamtdauer ≤ 3600 s bleiben.
- `text` und `bell.soft` werden heute überall abgelehnt; Tests, die das erwarten: Validator `atem-abschnitte.test.ts:62,150`,
  `meditation-stille.test.ts:103,168,189`; Server `atem-abschnitte.test.ts:118,126`, `meditation-stille.test.ts:140f`;
  iOS `ClaudeMeditationSilenceTests:136-150`, `ClaudeBreathSectionsTests:128-133`. Fixtures `invalid/breath-sections-six.json`,
  `breath-bell-soft.json`, `breath-section-title.json` werden gültig → umstellen (auf 31 Abschnitte, anderes unbekanntes Feld).
- `server/test/vertrag.test.ts:190-211` und `Scripts/test-vertrag.sh:347-353` behandeln `s5-koerperreise-am-abend.json` als
  „noch nicht lieferbar“ → `deliverableToday: true`, Beispiel nach `valid/` übernehmen.
- Vertragsbeispiel trägt die leise Glocke nur am ersten Abschnitt; Issue AC-2 verlangt eine Glocke zu Beginn jedes Abschnitts
  → Beispiel bekommt `bell: {atStart, soft}` an allen 8 Abschnitten (Station wechselt hörbar, Augen bleiben zu).
- App: `BreathSection` (AtemView.swift:164) bekommt `text` und `bellSoft` (optional, Altbestand lesbar); `ClaudeApply.swift:223-229`
  übernimmt sie; `PhaseProgressView` (AtemView.swift:715ff) liest schon `preset.resolved[cursor.section]` → Satz per `if let`
  unter dem Ring (Kennung `atem.session.sectionText`), ohne Satz unverändert (AC-4). `FlowStep.text` existiert, wird nicht gebraucht.
- Glocke: `GongPlayer.play(named:)` (AtemView.swift:310) setzt die Lautstärke fest auf `AudioTestMode.volumeFactor()`; Aufrufe
  Z. 597/982 spielen `takt`. Leise = Lautstärkefaktor-Parameter (z. B. 0,35 × Faktor), keine neue Klangdatei.
- Editor (Grenze 5) bleibt; gelieferte Meditationen sind seit S4 nicht bearbeitbar (nur löschen).
- Watch, Widget, Live Activity: keine Abhängigkeit von `BreathSection`/`FlowSpec`.

### Varianten (Plan/Sonnet, Zahlen geschätzt)
| Punkt | Varianten | Empfehlung |
|---|---|---|
| Abschnittszahl | 16 / 30 (= Ausrollgrenze) | 30: eine Zahl überall, ~0 LoC Unterschied |
| `text` wo | nur Stille (~35 LoC) / alle Abschnitte (~45 LoC) | alle: Vertrag nennt `text` als gemeinsamen Begriff, keine Sonderregel |
| Satzlänge | 300 (Vertrag) / 140 (G8-Eingabe) | 300; Anzeige mit `minimumScaleFactor`; 140 bleibt Eingabegrenze von G8 |
| leise Glocke | `takt` leiser (~15 LoC) / eigene Datei (Asset + Projektdatei) | `takt` leiser |
| Ort des Satzes | unter dem Ring / Ringmitte statt Restzeit / über dem Ring | unter dem Ring (Platz der Zeile „Runde“, Restzeit bleibt) → PO-Entwurf |

Alternative zum Ganzen (Projektregel „in Alternativen denken“): Satz nur als gesprochene Ansage statt Anzeige — von ADR 0002
ausdrücklich auf später verschoben („die App liest den Satz vor“); würde ADR 0002 Abschnitt „Nicht Teil“ kippen.

### Umfang
App-Code ~90–130 Zeilen in 4 Dateien (`ClaudeDelivery.swift`, `AtemView.swift`, `ClaudeApply.swift`, ggf. `FlowSpec.swift`);
dazu Prüfer, Dienst, Vertrag, Beispiele, Tests (zählen nicht). Unter 250.

### Reihenfolge (Lieferprobe zuerst)
1. Beispiele `valid/`: Körperreise (8), Metta (4), Muskelentspannung (12, 5 s/20 s), Leitsatz (3); RED: Prüfer-, Dienst-, App-Leser-Test,
   Ablauf-Unit-Test (8 Sätze, je 90 s, Glocke je Abschnitt, kein Endgong), UI-Lieferprobe (AC-1: erster Abschnitt; Wechsel im
   UI-Test über Muskelentspannung, 5 s).
2. Prüfer + Dienst, 3. App-Leser, Abschnitt, Abspieler, Glocke, 4. Vertrag `lieferformat.md`/`felder.json` fortschreiben.

### Risiken
- Niedrig bis mittel: bekanntes Muster aus S2/S4; viele bestehende „wird abgelehnt“-Tests müssen bewusst umgedreht werden.
- UI-Test-Dauer: 90-s-Abschnitte nur im ersten Abschnitt prüfen, Wechsel per Muskelentspannung.
- „Leise“ ist im UI-Test nicht hörbar prüfbar → Unit-Test am Lautstärkefaktor.
- Barrierefreiheit: Satz als eigener Text mit Kennung, VoiceOver liest ihn beim Wechsel.

### Entwurf
`DOCS/artifacts/feat-212-meditation-satz/entwurf.html` (Heute | Satz unter dem Ring hell/dunkel | Alternative Ringmitte; drei weitere Beispiele).
