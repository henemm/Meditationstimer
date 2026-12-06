# Kontext: #211 S4/11 Meditation — benannte Meditation mit Stille und Glocken, Liste „Meditationen“

Epic #160 · Schritt 4 von 11 · ADR 0002 · Vorgänger S2 (#180, Atem-Abschnitte) und S3 (#210, Löschen/Beenden)

## Request Summary

Claude liefert eine benannte Meditation als Beschreibung: Folge von Abschnitten (Stille oder Atem) mit Dauer,
Glocke am Anfang und/oder alle N Minuten, Schlussgong ja/nein. Sie steht zusammen mit den Atemübungen in einer
Liste „Meditationen“ (ersetzt die Überschrift „Atemübungen“ im Reiter Meditation) und läuft ohne Zutun mit der
Anzeige „Abschnitt x von y · <Titel>“. Lieferprobe: „Zazen 25“ (Sitzen 25 min Stille, Glocke alle 5 min;
Ausklang 2 min Stille, Glocke am Anfang; Ende Gong). Raster: Gehmeditation mit Glocke zum Wechsel, 20 Minuten
sitzen mit Ausklang, Einschlafen ohne Schlussgong.

## Ziel vor Ticket (Projektregel)

- Bereich: Meditation. Baustein seines Rahmens (ADR 0002 Z. 28): Folge von Abschnitten mit Stille oder Atem,
  Ende nach Zeit, Glocken.
- Was die App schon kann: Atem-Abschnitte von Claude (S2), Intervallglocken nur in der offenen Meditation (G7,
  `IntervalBells`), Löschen gelieferter Einträge (S3), Abschnittsanzeige im Atem-Abspieler.
- Echter Unterschied: Stille als Abschnittsart, Glocken je Abschnitt, Schlussgong wählbar, gemeinsame Liste.
  Kein Einzelfall, sondern eine Fähigkeit des Meditations-Rahmens → wird gebaut.

## Related Files (Bestand)

**Vertrag / Dienst**
- `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` Z. 28, 36–52 (K1–K7), Nachtrag ab Z. 85: Meditation =
  `breath_create` mit `sections`, Format v2, nur Ergänzen.
- `DOCS/vertrag/lieferformat.md` Z. 34–46 (S4: `type: silence`, `seconds`, `bell {atStart, everyMinutes, soft}`,
  `endGong`; „heute lieferbar: nein“), Z. 50–60 (S2-Schärfung: 1–5 Abschnitte, mindestens ein Atem-Abschnitt,
  ≤3600 s, `title` in S2 nicht angenommen), Z. 105–109 (Löschen).
- `DOCS/vertrag/felder.json`: `bell`, `atStart`, `everyMinutes`, `endGong` Status „neu“; `soft`, `title`, `text` → S5.
- `Contracts/deliveries/vertrag/s4-zazen-25.json` (`deliverableToday:false`), `valid/breath-*.json`, `invalid/breath-*.json`.
- `Contracts/validator/src/index.ts` `checkBreath` Z. 255–272, `checkSections` 227–253 (Regel „mindestens ein
  Atem-Abschnitt“ Z. 249), `checkBreathSection` 213–226 (`noUnknown` lehnt `type/seconds/bell/title` ab);
  Meldungen `messages.ts` Z. 145–165.
- `server/src/write-tools.ts` `V2_FIELDS` Z. 110, `envelope` 116–122, `errorLine` 124; `server/src/mcp.ts`
  `BREATH_FIELDS` Z. 84–90, `breath_create` Z. 169–172, `refusal` Z. 39; `server/src/forms.ts` Bauplan.
- Tests: `server/test/atem-abschnitte.test.ts` (Muster S2), `server/test/vertrag.test.ts` (Z. 184/190–194:
  lieferbar ↔ annehmen), `Scripts/test-vertrag.sh`.

**App**
- `Meditationstimer iOS/Meditationstimer_iOSApp.swift` Z. 115–139: `uitest-claude-apply`.
- `Models/ClaudeDelivery.swift` `ClaudeBreathSection` Z. 35, `readBreathSections` Z. 251–278 (strikt, unbekannte
  Felder → `cannotRead`; „kein Atem-Abschnitt“ Z. 275–277).
- `Models/ClaudeApply.swift` `applyBreath` Z. 197–228 → `AtemView.Preset` (UserDefaults `atemPresets`).
- `Tabs/AtemView.swift` `Preset` Z. 68–148, `BreathSection` Z. 152–167, `cardSummary` Z. 148, `Row` 322–388,
  `SessionCard` ab 500 (FlowCursor, GongPlayer, Ende ~940–955), Abschnittsanzeige `atem.session.sectionLabel`
  ~713–719 (nur bei >1 Abschnitt, drittes Argument heute Muster), Löschen 1085–1092, `isBuiltInPreset` 1253.
- `Models/FlowSpec.swift` `init(_ preset:)` Z. 76–91, `init(meditationMinutes:bellEveryMinutes:)` Z. 118–133
  (Vorlage Stille + Glockenschritte), `bellOffsets` Z. 136.
- `Models/IntervalBells.swift` Z. 10–30 (`offsets`, `bellToPlay`).
- `Tabs/MeditationTab.swift` Überschrift Z. 124–131 (`"Breathing Exercises"`), Liste Z. 140–153, Start
  `runningPreset` Z. 142/287–290, Glocke `playDueBell` Z. 460–465 (`takt`), Gongs `gong-ende`.
- `Localizable.xcstrings` Z. 1651–1668 („Breathing Exercises“/„Atemübungen“), Z. 38 „Section %d of %d · %@“.
  Achtung: eigener Schlüssel „Atemübungen“ in `Views/ReminderTargetPicker.swift:39` (geprüft von
  `ReminderListUITests.swift:313`) — nicht mit umbenennen.

**UI-Tests**: `AtemLieferungUITests.swift` (Muster Lieferung + Rückzug), `LoeschenRueckfrageUITests.swift`,
`DeleteConfirmHelper.swift`, `AtemSectionsUITests`, `IntervalBellsUITests`, `BackgroundMeditationUITests` (AC-7).

## Existing Patterns

- Neue Lieferfähigkeit = Vertrag + Prüfer + Dienst + App-Leser im selben Schritt (S1 #193, S2 #180).
- Gelieferte Atemübung wird zu `AtemView.Preset`, ausgerollt in `sections`; FlowSpec ist das gemeinsame Ablaufmodell.
- Intervallglocken als `bell`-Schritte (Dauer 0) im FlowSpec der offenen Meditation.
- Lieferprobe im UI-Test: Datei aus `Contracts/deliveries/valid/`, `deliveryId` je Lauf, Rückzug im Teardown.

## Dependencies / Dependents

- Abhängig: S2 (#180, gemergt), S3 (#210, gemergt), G7 (#167).
- Dependents: S5 (Satz je Abschnitt, `title`/`text`, `soft`), spätere Schritte des Epics.

## Risks / offene Punkte für die Analyse

1. Regel „mindestens ein Atem-Abschnitt“ (Prüfer, App-Leser) widerspricht reinen Stille-Meditationen.
2. `title` je Abschnitt ist laut Vertrag S5, die Anzeige „Abschnitt x von y · <Titel>“ braucht ihn aber in S4;
   ebenso liegt `soft` im S4-Beispiel. Zuschnitt mit S5 klären.
3. Atem-Abspieler kennt weder Stille noch Glocken; Zeilentext (`cardSummary`) passt nicht für Stille.
4. Abschnittsanzeige heute nur bei >1 Abschnitt und mit Muster als drittem Argument; Wortlaut ohne Titel offen (AC-5).
5. Umfang: sechs Stellen (Vertrag, Prüfer, Dienst, Leser, Modell/FlowSpec, Tab/Abspieler) — 250-Zeilen-Grenze
   App-Code knapp; ggf. Schnitt nötig.
6. UI-Tests mit 25-Minuten-Meditation brauchen Zeitraffer/kurze Beispielvarianten oder Prüfung nur des Starts.
7. Überschrift umbenennen ohne den Erinnerungs-Schlüssel „Atemübungen“ zu treffen.

## Analysis

**Type:** Feature (Epic #160, S4). Von Claude lieferbar nach diesem Schritt: ja (über `breath_create` mit `sections`).

**Ziel vor Ticket:** Bereich Meditation, Baustein „Folge von Abschnitten mit Stille oder Atem, Glocken, Ende“.
Vorhanden: Atem-Abschnitte (S2), Intervallglocken nur offene Meditation (G7), Löschen (S3). Echter Unterschied:
Abschnittsart Stille mit Glocken, Schlussgong wählbar, Titel je Abschnitt, gemeinsame Liste → wird gebaut.

### Varianten

| Variante | App-LoC (Schätzung) | App-Dateien | Bewertung |
|---|---|---|---|
| A: `AtemView.Preset`/`BreathSection` um optionale Felder erweitern, Stille im FlowSpec ausrollen | ~120 | 5 | **empfohlen** |
| A': wie A, `title` nur für Stille | ~115 | 5 | asymmetrisch in Prüfer/Leser |
| B: eigenes Meditationsmodell + eigener Speicher | ≥350 | ≥8 | sprengt Grenze, Löschen/Erinnerungen neu verdrahten |

### Affected Files (Change Type)

App (zählt):
- `Meditationstimer iOS/Tabs/AtemView.swift` MODIFY — `BreathSection` + `silenceSeconds/bellAtStart/bellEveryMinutes/title` (optional), `Preset.endGong`, `totalSeconds`, `cardSummary` „%d Abschnitte · …“, Abschnittsanzeige mit Titel/„Stille“ (auch bei 1 Stille-Abschnitt), Klang-Weiche (`.bell` → „takt“, `.rest` → still), Endgong nur bei `endGong != false`, Restzeit in Ringmitte bei Stille, Glockenpunkte, Editor bei Stille nur Löschen (~45–60)
- `Meditationstimer iOS/Models/FlowSpec.swift` MODIFY — Stille-Abschnitt → [bell?] + rest-Stücke + bell-Schritte über `IntervalBells.offsets`; `endGong` (~16)
- `Meditationstimer iOS/Models/ClaudeDelivery.swift` MODIFY — Lesemodell `type/seconds/bell/title`, `endGong`, Regel „mindestens ein Abschnitt mit Atem oder Stille“ (~30)
- `Meditationstimer iOS/Models/ClaudeApply.swift` MODIFY — Übernahme, `withSections` bei einzelnem Stille-Abschnitt (~10)
- `Meditationstimer iOS/Localizable.xcstrings` MODIFY — „Breathing Exercises“ de → „Meditationen“, neue Schlüssel (kein Swift)

Nicht App (zählt nicht): `Contracts/validator/src/index.ts` + `messages.ts` (Stille-Abschnitt, Regel gelockert, `title` zugelassen, `text`/`soft` weiter abgelehnt),
`Contracts/deliveries/vertrag/s4-zazen-25.json` (`deliverableToday:true`), neue `valid/breath-*.json` (Zazen 25, Gehmeditation, 20 Minuten sitzen,
Einschlafen ohne Schlussgong), `invalid/breath-section-title.json` → auf `text` umstellen, neues invalid „Meditation ohne Abschnitt“ (AC-6),
`DOCS/vertrag/lieferformat.md` + `felder.json` (S4 lieferbar, `title` nach S4), `server/src/mcp.ts` (Feldtexte), `server/test/` (AC-6), Tests.
`V2_FIELDS` bleibt (sections hebt schon auf /2).

**Scope/Risk:** ~120 App-Zeilen in 4 Swift-Dateien + Strings → unter 250, kein Schnitt nötig. Risiko mittel: Atem-Abspieler und Prüfer werden von Bestand genutzt (AC-7 muss grün bleiben).

### Technical Approach

1. Vertrag + Beispiele zuerst (Lieferprobe Zazen 25 rot), Prüfer + Dienst nehmen an (AC-6).
2. App liest und speichert als Preset (Codable optional → Altbestand lesbar), FlowSpec rollt Stille + Glocken aus (AC-2/3 Unit).
3. Abspieler: Anzeige, Glocken, Endgong; Liste: Überschrift + Zeilentext (AC-1/4 UI), Löschen ohne Bearbeiten (AC-8).

### Dependencies

S2 (#180), S3 (#210), G7 (#167) gemergt. S5 übernimmt `text`/`soft`. Sperrbildschirm/Hintergrund für lange Stille: S11, nicht Teil von S4.

### Open Questions (PO, per Entwurf)

- Freigabe Entwurf: Zeilentext, Ringmitte (Restzeit vs. ruhig), Wortlaut ohne Titel (AC-5). Kommentar: #211 issuecomment-7454491820.
