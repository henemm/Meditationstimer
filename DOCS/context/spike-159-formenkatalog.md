# Context: spike-159-formenkatalog (#159, Teil von #44)

## Request Summary
Spike, keine Code-Änderung. Verbindliche Reihenfolge (PO 2026-12-02, „Katalog zuerst“):
1. **Erlebnisformen** der App (Bild, Ablauf, Animation, Klang/Ansage, Erinnerung, Darstellung in Kalender/Fortschritt): Bestand + Wünsche + Recherche.
2. **Inhaltsmodell**: wenige Grundformen, frei befüllbar; Animationen/Klänge als auswählbare Vorgaben.
3. **Abgleich mit der Claude-Verbindung**: welche Werkzeuge/Formate ändern sich, was bleibt.
Ergebnis: Entwurfsseite (Heute vs. Entwurf, Dunkel/Hell, Alternative) unter `DOCS/artifacts/spike-159-formenkatalog/`, Inhaltsmodell als ADR, Folge-Issues je Ziel gebündelt. #65 Runde 2 ruht bis zur Freigabe.

## Bestand: Erlebnisformen heute (Bestandsaufnahme 2026-12-02)
| Form | Ablauf | Bild/Animation | Klang | Inhaltsmodell | Herkunft |
|---|---|---|---|---|---|
| Meditation (Zwei-Phasen-Timer) | Dauer + Ausklang, Countdown, Start/Abbruch | `CircularRing` | gong-dreimal, gong-ende, Hintergrund (Wellen/Quelle/Feuer) | nur `@AppStorage` phase1/phase2 Minuten | fest eingebaut; Watch: gleicher Timer, Haptik |
| Atem | Vorlage → Countdown → Phasen-Ringe | äußerer Ring Sitzung, innerer Ring Phase, Richtungs-Symbol (kein wachsender Kreis) | Klangthema je Phase (5 Themen × in/inhold/out/outhold), gong-ende, Hintergrund | `AtemView.Preset` (4 feste Phasen + Wiederholungen) in UserDefaults `atemPresets`, 6 eingebaute | eingebaut / eigen / Claude |
| Workout frei | Arbeit/Pause/Runden | zwei Ringe, Flamme/Pause, Pause-Knopf | auftakt/ausklang/countdown-transition, Ansage (TTS) | Einstellungen | eingebaut |
| Workout-Programm | Folge von Übungsschritten × Runden | wie frei + Übungsname, Info-Blatt | TTS: nächste Übung, Hinweis, „letzte Runde“ | `WorkoutSet{phases[WorkoutPhase{work,rest,exerciseId,hint}], repetitions}`; Katalog `ExerciseDatabase` (Swift-Literal) + Claude-Übungen | eingebaut / eigen / Claude |
| Gewohnheit (Tracker) | eintragen: Zähler, Ja/Nein, Wahrnehmen, Vermeiden, Stufen | Statustext, Stufen-Chips, Joker, Leiste über Kalender, Haptik | – | SwiftData `Tracker`/`TrackerLog`, Modi/Typen als geschlossene Enums; Sonder-Blätter Mood/Feelings/Gratitude per Name | Vorlagen / eigen / Claude |
| Impuls-Challenge + Heute-Karte | Tagesimpuls abhaken, Notiz, Punkte, Abschluss | Karte, Punkte-Leiste | – | `ClaudeStoredChallenge{days, impulses}`; nur eine Impuls-Stufe, Ziel-/Mehrstufen abgelehnt (`KIND_NOT_SUPPORTED`) | nur Claude |
| Tagebuch (Sitzungen) | Rückmeldung nach Training (zu leicht/passt/zu schwer + Notiz) | – | – | `SessionDiaryEntry{kind meditation|workout|breath}` | automatisch |
| Smarte Erinnerung | Uhrzeit/Wochentage, entfällt bei Aktivität im Rückblickfenster, Antippen öffnet Ziel | Puls-Hervorhebung | Mitteilung | `SmartReminder`, `ReminderTarget{meditation, workout(programId?), breath(id), noalc}` | eigen / Claude (≤6) |
| Kalender/Erfolge | Ringe Meditation/Workout, innerer Kreis NoAlc, Leiste Gewohnheiten/Challenges, Tagesansicht | Ringe | – | aus HealthKit + Tracker | – |
| Live Activity, Kurzbefehle | Timer-Phase auf Sperrbildschirm; Start Meditation/Atem/Workout | generischer Phasen-Timer (`phase: Int`) | – | `MeditationActivityAttributes` | – |

## Hart verdrahtete Stellen (blockieren neue Formen ohne Code)
`AppTab` (4 Reiter), `SessionDiaryEntry.Kind`, `ReminderTarget`/`ActivityType`, `ClaudeItem`-Switch + geschlossenes Schema `Contracts/schema/delivery-v1.schema.json`, Tracker-Enums, Namens-Sonderfälle (Mood/Feelings/Gratitude, NoAlc), `StreakManager` nur Meditation/Workout, je Form eigene Engine (keine gemeinsame Sitzungs-Abstraktion), Klangthemen/Hintergrund als Enums, Übungskatalog als Swift-Literal, feste UUIDs der Vorgaben (Claude kennt sie).

## Claude-Verbindung heute (Bauplan `forms`, Dienst)
Sieben feste Formen: exercise, program, breath (4 Phasen), reminder (Ziel meditation|workout|breath|noalc), challenge (1–6 Stufen; Impulse oder Ziel), tracker (good/saboteur × 5 Modi), withdrawal. Je Form ein Werkzeug (`*_create`) + `item_update`/`item_withdraw`/`wish_report`. Der Dienst nimmt Mehrstufen-Challenges an, die App lehnt sie noch ab (#65 Runde 2 ruht).

## Recherche (Details: `DOCS/artifacts/spike-159-formenkatalog/recherche-apps.md`)
Kandidaten-Grundformen aus Headspace/Calm/Insight Timer/Oak/Wim Hof/Breathwrk/Seven/Down Dog/Fabulous/Stoic/Finch/Streaks: Timer mit Intervallereignissen · Phasenmuster mit Zyklen · Sequenz aus Schritten · Reihe aus Tageskarten · Erfassung (inkl. Prompt/Skala/Notiz) · Erinnerung als Regel. Nicht ausdrückbar heute: wechselnde Muster je Runde, Halten bis Tippen, Wiederholungen statt Zeit, Seitenwechsel, gesprochene Abschnitte, Wochenrhythmus, Check-in mit Frage + Skala.

## Existing Specs / Entscheidungen
- `DOCS/konzept-claude-verbindung.md` §2 (PO-Entscheidungen), §5 Grundprinzip, §6 Baukasten (würde gekippt), §9.1 Kalender (entschieden 28.11.), §10 Werkzeuge, §15 verworfene Wege (offenes Schema wie Frieda verworfen: App muss abspielen können).
- Memory `feedback_generisch-denken-bausteine`: abstraktes Prinzip zuerst; Reihenfolge Erlebnis → Modell → MCP.
- Feste Grenzen: kein Leistungsdruck, Claude startet/trägt nichts ein, ≤6 Claude-Erinnerungen, ≤2 neue Gewohnheiten gleichzeitig, Challenge ≤90 Tage, kein Hinweis „von Claude“ (#149), innerer Kreis = NoAlc.

## Dependencies / Dependents
- Abhängig: Dienst (eigenes Repo/Server), Lieferformat `hhhaven.delivery/1`, Abschrift `Contracts/transcript`.
- Betroffen bei Umsetzung (später, Folge-Issues): Atem-/Workout-/Meditations-Engines, Lieferleser/-anwender, Erinnerungsziele, Tagebuch-Arten, Kalender.
- Wartet: #65 Runde 2.

## Risks
- Großer Umbau zerstört Bewährtes (feste UUIDs, HealthKit-Typen, Live Activity) → Modell muss Bestehendes als Spezialfall abbilden, schrittweise Migration.
- Zu offenes Modell = App kann nicht abspielen (Konzept §15) → nur Grundformen mit festen Abspiel-Regeln, Vorgaben statt Freiwerte für Animation/Klang.
- Scoping: Umsetzung sprengt 250 LoC → in Folge-Issues schneiden.
- Recherche stützt sich auf Store-Texte, nicht Herstellerdoku.

## Analysis (Stand 2026-12-02)

**Type:** Spike (Analyse + Entwurf + ADR), kein App-Code in diesem Workflow.

**Entwurfsseite:** https://claude.ai/artifact/XA4djEpqDJ6SKCnNZ3NmDB · lokal `DOCS/artifacts/spike-159-formenkatalog/entwurf.html` (+ `img/`). Kennungen zum Ankreuzen: A1 Atem (atmender Kreis, Muster je Abschnitt, halten bis Tippen) / A1-alt · A2 Workout (Wiederholungen + „Fertig“, Seitenwechsel) / A2-alt · A3 Meditation (Intervallglocken + Einstiegstext) / A3-alt (nur Glocken); A4 gesprochene Meditation zurückgestellt · B Tageskarte (Impuls, Frage+Notiz, Aufgabe, Ziel mit Fortschritt) / B-alt · C Check-in (Frage, Skala 1–5, Notiz) / C-alt (Ja/Nein+Notiz) · D Plan (≤6 Stufen, täglich oder n×/Woche) / D-alt (nur täglich) · E Erinnerung auf jede Form / E-alt (+ nur Challenge).

### Varianten (Plan-Agent Sonnet, Schätzung aus Dateigrößen)
| | V0 je Baustein | V1 vier Grundformen, schrittweise | V2 offenes Schema |
|---|---|---|---|
| App-LoC | ~2.500 (300–400 je Form, 6–8 Formen) | ~1.800–2.200 (davon ~600 Migration/Brücken) | ~3.000+ |
| Dateien | ~35 | ~20 | ~30 |
| Dienst/MCP | bis 14 Werkzeuge | 4–5 Werkzeuge, Schema v2 daneben | 1–2 generisch |
| Neue Form ohne App-Update | nein | ja, innerhalb der Grundformen | ja, aber nicht sicher abspielbar |
| Risiko Bestand | gering | mittel, testbar | hoch |
| Konzept §15 | konform | konform | gekippt |

**Empfehlung: V1 schrittweise** (vorbehaltlich PO-Auswahl der Formen). Belege: Atem-Preset (4 Ints + Wdh.) und WorkoutSet (Arbeit/Pause × Runden) sind Spezialfälle von „Ablauf“; ChallengeTodayCard = Tageskarte; Mood/Gratitude/Feelings = Erfassung mit Frage.

### Affected Files (für Folge-Issues, nicht in diesem Spike)
MODIFY `Meditationstimer iOS/Tabs/AtemView.swift`, `WorkoutProgramsView.swift`, `WorkoutTab.swift`, `MeditationTab.swift`, `Models/ClaudeApply.swift`, `ClaudeDelivery`, `SmartReminder`/`ReminderTarget`, `SessionDiaryEntry`, Live-Activity-Attribute (2 Kopien: App + `MeditationstimerWidget/`); CREATE Ablauf-Modell (`FlowSpec`), `Contracts/schema/delivery-v2.schema.json`; Doku: ADR Inhaltsmodell, Konzept §6/§10, Bauplan `forms`.

### Risiken / Befunde gegen den Plan
- Feste UUIDs: Leser-Brücke (Vorgabe → Ablauf), je Vorgabe ein Test „gleiche UUID = gleicher Ablauf“.
- Atem/Workout als Codable in UserDefaults: neue Felder optional, Migrationstests (Muster `WorkoutPhaseMigrationTests`).
- TrackerSchemaV3 nur nötig, wenn Tracker/TrackerLog Felder bekommen; Check-in über `.levels` + `note`, Plan als Codable im ClaudeStore → kein V3. Als Entscheidung in die ADR.
- Codable-Enums (`SessionDiaryEntry.Kind`, `ReminderTarget`) brauchen Dekodier-Fallback.
- Dienst (eigenes Repo): v1+v2 gleichzeitig; `additionalProperties:false` → alte App lehnt v2 ab → Versionsaushandlung im Handshake nötig.
- Wochenrhythmus „n× pro Woche“ berührt „kein Leistungsdruck / ausgelassene Tage neutral“ → PO-Aussage nötig.
- `AtemView.swift.backup` eingecheckt → beim Umbau entfernen.

### Schnittfolge V1 (je ≤250 LoC App-Code, gebündelt nach Ziel)
A Üben im Ablauf: A1 Modell + Adapter + Migrationstests (ohne UI, ~200) → A2 Atem-Player (~250) → A3 Darstellungswahl (~200) → A4 Workout Wdh./Seitenwechsel (~250, ggf. a/b) → A5 Live Activity (~120). B1 Tageskarte (~220). C1 Check-in (~250), C2 Sonderblätter als Vorlagen (optional). D1 Stufen nacheinander (= #65 Runde 2, ~200), D2 Wochenrhythmus (~150). E1 Erinnerung `.item(itemId)` (~150). F1 Lieferformat v2 daneben (~250), zuletzt. Vorab: Schema-v2-Entwurf + Dienst-Absprache (nur Spec).

### MCP-Werkzeuge unter V1
bleiben: `exercise_define`, `item_update`, `item_withdraw`, `wish_report`, `overview`/`history` (nur Inhalt). `program_create`+`breath_create` → ein Ablauf-Werkzeug (Alias für alte Namen). `tracker_create` + Check-in. `challenge_create` → Plan mit Stufen/Rhythmus/Tageskarten. `reminder_create` → Ziel jede Form. `forms` aktualisieren.

### PO-Auswahl (2026-12-02, Issue-Kommentar an #159 ist maßgeblich)
Alle vollen Entwürfe gewählt (A1, A2, A3, B, C, D, E), alle Alternativen verworfen. Korrektur D: Plan-/Wochenfortschritt erscheint in der Leiste über dem Kalender (§9.1/#50), keine eigene Wochenkarte; Entwurf Version 2 nachgezogen.

### Open Questions
Keine Formfrage offen. Analyse-Freigabe („stimmt“) steht aus; danach /30-write-spec: ADR Inhaltsmodell (V1), Werkzeug-Abgleich, Folge-Issues.

### Umbau geplant (2026-12-02)
Epic #160 (Teil von #44), 27 Einzel-Issues #161–#187 (G1–G27), ein Schritt je Issue (PO). #65 geschlossen, Runde 2 → #175/#176. In diesem Spike offen: ADR Inhaltsmodell.
