# Kontext: #235 S12 Schnitt 3 — Wirkungsnachweis Meditation samt Sperrbildschirm (S2, S4, S5, S11)

Teil von #229 (S12) · Epic #160 · Stand des Codes: `origin/main` 6b8106c (S10 #178 ausgeliefert). Parallel auf dem iMac:
#233 (Gewohnheiten, Zweig `worktree-feat-233-schnitt1`) und #234 (Workout, Zweig `feat/234-schnitt2-workout`).
Grundlage: `DOCS/context/feat-229-wirkungsnachweis.md` (Bestandsaufnahme und Abschnitt „Analysis“, Schnitt 3).

## Ziel vor Ticket

- **Bereich:** Meditation (Abschnitte, Atem, Stille, Glocken, Satz; Liste „Meditationen“; Sperrbildschirm S11).
- **Baustein des Rahmens:** `breath_create` mit `sections`, `display`, `endGong`, `bell`, `text`, `title`, `untilTap`,
  Bestand flache Atemübung; S11 ohne eigenes Feld.
- **Was die App schon kann:** Annahme, Ausrollen, Abspielen, Anzeige aller Angaben; Lieferproben S2/S4/S5/S11 laufen.
- **Echter Unterschied, der bleibt:** kein neuer Baustein. Es fehlen (1) die geschlossene Kette (keine der Dateien
  `s2-`, `s4-`, `s5-`, `s11-` hat `delivery`; die zehn weiteren Rasterbeispiele gibt es nur unter `valid/`),
  (2) Wirkungstests einzelner Angaben (Liste unten), (3) Neustart, ältere App je Angabe, Ändern/Zurücknehmen für
  Meditation, (4) AC-9 bis AC-11 (Zeit-Texte der Live Activity, Naht am ActivityKit-Aufruf, toter Rest), (5) Sprache in
  `MeditationSatzUITests` und `MeditationSperrbildschirmUITests` (AC-17/D9). Kein „abgedeckt“.

## Gerüst (aus Schnitt 0, auf `main`)

- Dienst: `server/test/kette.ts` (`pair`, `applyChange`, `normalized`, `chainOf(t, tool, file)`, `day`).
- App: `LeanHealthTimerUITests/ChainDelivery.swift` (`base()`, `variant(name)`, `update()`, `withdraw()`, `allFiles` aus dem
  Ordner). Paar-Format wie `s9-kraft-dreimal-die-woche.json`: `input`, `delivery`, `variants[{name, change, delivery}]`,
  `update{input, delivery}`, `withdraw{input, delivery}`.
- Vorbild Dienst: `server/test/karte-s9.test.ts` (Kette, Varianten, Update, Withdraw, `onlyForVersion2` mit
  Header `X-Delivery-Formats`).

## Abgrenzung zu den parallelen Schnitten

- #233 ändert `server/test/kette.ts` (+`withStartDates`), `server/test/kette-geruest.test.ts`,
  `LeanHealthTimerUITests/ChainDelivery.swift` (+`startDaysAgo`) und legt `KetteUITestCase.swift` an. Diese Dateien fasst
  #235 nicht an; Meditation braucht kein Startdatum. Eigene Dateien: `server/test/kette-meditation.test.ts`, eigene
  UI-Testklassen `KetteMeditation…UITests`.
- #234 (Workout) hat bisher nur Spec/Briefing; Workout-Dateien (`WorkoutProgramsView`, `s1-*`, `zusatz-s1-*`) tabu.
- S10-Dateien tabu (`server/test/vertrag.test.ts`, `Scripts/test-vertrag.sh`, `LoeschenRueckfrageUITests.swift`,
  `ReminderListUITests.swift`, `s10-*.json`, Erinnerungs-Tests). `vertrag.test.ts` prüft neue `delivery` ohne Änderung mit.

## Sperrbildschirm (AC-9 bis AC-12)

- **Zeit-Texte (AC-9):** Das Widget bildet sie in `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift`:
  `timeString` doppelt (Z. 13–19 und 550–556, `%02d:%02d`), `StepElapsedText` (Z. 344–353: läuft hoch ab
  `stepStartDate`, pausiert `m:ss` aus `stepElapsed`), `WorkoutStepContent.big` (Z. 386–398: `reps` → „N×“, `hold` →
  hochzählend, sonst Countdown bis `phaseEndDate ?? endDate`), `small` (Z. 400–408: `reps` → hochzählend, sonst Countdown
  bis `endDate`, entfällt bei `totalOpen`), `countdown` (Z. 414–416: pausiert fester Text, sonst `.timer`).
  Weg: reine Funktion in `Meditationstimer iOS/MeditationActivityAttributes.swift` (gehört App und Widget,
  `project.pbxproj:142/150`), die je Zustand und Zeitpunkt beschreibt, was groß und klein steht (Countdown bis, hochzählend
  ab, fester Text); Widget und Unit-Test rufen dieselbe Funktion. Der Widget-Prozess ist aus XCUITest nicht lesbar.
- **Übergabe (AC-10):** `LiveActivityController.update` (Z. 152–172) und `start` (Z. 78–80) bauen den `ContentState` inline.
  Weg: `nonisolated static func contentState(…)` nach dem Muster `staleDate` (Z. 219); `start`/`update` bauen nur noch
  darüber. Unit-Test belegt den Zustand für Atem-Schritte (zählend, Halten bis Tippen, pausiert).
- **Toter Rest (AC-11):** `AtemView.liveActivityEndDate` (`Tabs/AtemView.swift:195`), Aufrufer nur
  `BreathSectionsTests.swift:222/224/347–349`.
- **Satz (AC-12):** erscheint bewusst nicht auf dem Sperrbildschirm
  (`LiveStepFieldsBreathTests.testKoerperreiseZeigtTitelNichtDenSatz`); „Stille bis Tippen“ abgewiesen
  (`invalid/breath-untiltap-in-silence.json`, Schnitt 0, S0-9). Nur Vermerk im Abschlusskommentar.

## Bestand Wirkung je Angabe

Siehe Abschnitt „Bestandsaufnahme“ (aus dem Lauf vom 2026-12-07).

## Bestandsaufnahme (2026-12-07)

Dienst: alle Meditations-Tests belegen nur Annahme (Fassung `/1` oder `/2`) oder Ablehnung mit Pfad und Ausweg
(`atem-abschnitte.test.ts`, `meditation-stille.test.ts`, `meditation-satz.test.ts`, `mcp-write.test.ts`). App-Unit belegt
Wirkung auf Ebene `Preset`/`FlowSpec` (Schrittlisten, `soft` an Glocken, `endsWithGong`, `GongPlayer.volume`). UI-Tests
speisen `valid/`-Dateien oder Hand-JSON ein, nie `ChainDelivery`; alle Meditations-UI-Tests erzwingen Deutsch.

| Angabe | Wirkung heute belegt durch | Lücke |
|---|---|---|
| `name` | `ClaudeApplyTests.testAnlegenAtemuebungAusBeispielsatz`, Zeilentitel in `AtemLieferungUITests` (deutsch erzwungen) | Kette |
| `symbol` | nur gespeichert (`p.emoji`) | Anzeige ohne Kennung (`AtemView.swift:377`, `:489`) → fehlt |
| `description` | nicht geprüft | Info-Blatt `AtemView.swift:510–515` ohne Kennung → fehlt |
| flache Zeiten, `rounds` flach | `ClaudeBreathSectionsTests.testBestandBoxBleibtUnveraendert` (FlowSpec), `testAbendatemKreisUndFlachKreis` | Paar „nur diese Angabe verschieden“ fehlt |
| `sections`, Folge-`rounds` | `testAusrollenWimHof`, `testAnhalteTabelleFlowSpec…`, `testLieferprobeWimHofLaeuftOhneZutun` | Kette |
| `display` circle / fehlt | `testLieferprobeWimHofLaeuftOhneZutun` (`atem.session.circle`), `testAnhalteTabelleLaeuftFuenfAbschnitte` (`phaseRing`) | Kette |
| `type` fehlt / `breath` | nur fehlend belegt | `type: breath` ausdrücklich fehlt |
| Atemzeiten, Abschnitts-`rounds`, `title` | FlowSpec-Tests, `sectionLabel` (Text) | Kette |
| `text` im Atem-Abschnitt | `ClaudeMeditationSatzTests` (gespeichert) | am Bildschirm fehlt |
| `untilTap` | `BreathSectionsTests`, `testLieferprobeWimHofLaeuftOhneZutun`, Sperrbildschirm-Test | Kette |
| Stille `seconds`, `title`, `text` | `MeditationStilleFlowTests`, `MeditationSatzUITests` | Sprache erzwungen |
| `bell.atStart` true / fehlt | `testZazenAblauf…`, `testGlockeAmAbschnittsendeEntfaellt` | `atStart: false` ausdrücklich fehlt |
| `bell.everyMinutes` | `IntervalBellsTests`, `bellMark.<i>` | — |
| `bell.soft` | FlowStep `soft`, `GongPlayer.volume(soft:)` | Klangaufruf am Abspielen (`AtemView.swift:635`, `:1029`) fehlt |
| `bell: {}` | nur Prüfer | fehlt |
| `endGong` mit Abschnitten | `endsWithGong` (FlowSpec) | Aufruf `AtemView.swift:1067` fehlt |
| `endGong` an flacher Atemübung | nur Dienst (`/2`) | Wirkung oder Ablehnung fehlt |
| `item_update` / `item_withdraw` Meditation | App: `testAktualisierungOhneDisplayBehaeltLokaleDarstellung`, `testRuecknahmeEntferntAtemuebung` (Hand-JSON) | Dienst fehlt ganz, Kette fehlt |
| Neustart nach gespielter Meditation | keiner | fehlt (AC-4) |
| ältere App je Angabe | `sections` (AA „Claim AC-4“), flache `endGong` (MS) | `text`, `bell.soft`, flaches `display` einzeln fehlen |

Kennungen in `Tabs/AtemView.swift`: Zeile ohne Kennung (Titel per Text, Info `atem.row.<name>.info` Z. 416), Satz
`atem.session.sectionText` (Z. 826), Zeile `atem.session.sectionLabel` (Z. 792), Restzeit `atem.session.remaining`,
Kreis/Ring `atem.session.circle`/`phaseRing`, Glockenmarken `atem.session.bellMark.<i>`, Halten `holdTimer`/`holdHint`/
`holdTap`, Prüfelement `atem.session.liveStep` (DEBUG, `ended=1` bei Ende Z. 1087). Kein Kennzeichen für Sitzungsende.

Sprache erzwungen: `MeditationLieferungUITests:97`, `MeditationSatzUITests:117`, `MeditationSperrbildschirmUITests:152`,
`AtemLieferungUITests:89`; dazu feste Texte „Start“, „Beenden“, „Löschen“, „Abschnitt n von m“. Pflicht laut Issue:
`MeditationSatzUITests`, `MeditationSperrbildschirmUITests`.

## Auftrag und Hinweise für die Nachfolgerin

- Auftrag (PO/Tech Lead): #235 im Auto-Modus ohne Halt bis zur Auslieferung; Maßstab Issue samt „Verbindlicher
  Maßstab“, #229 AC-9 bis AC-12 und AC-17, D1 bis D14 im Epic #160, im Abschlusskommentar einzeln mit Beleg. Übergabe
  nach Start-Regel im Epic #160. Dateien von #233 und #234 nicht anfassen; vor Auslieferung Hauptstand einarbeiten. Nur
  Simulator, Bilder nur per `simctl recordVideo` + ffmpeg. Nach Abschluss keine weitere Sitzung starten; #229 und #230
  steuert der Tech Lead.
- Hinweis Tech Lead (2026-12-07): Auf dem MacBook Pro läuft parallel #238 (S10b, Erinnerungen, Worktree
  `feat-238-s10b`). Simulator geteilt: vor jedem UI-Lauf `/tmp/meditationstimer-uitest.lock` prüfen und warten, nie einen
  fremden Lauf beenden. `ReminderLieferungUITests` und `ReminderListUITests` gehören #238.
- Vorgänger-Sitzung (herdr-Arbeitsbereich w10) schließen, sobald die Nachfolgerin arbeitet.

## Risiken

- UI-Laufzeit: Wirkungstests in Echtzeit nur mit kurzen Varianten (1–5 s je Abschnitt); Klang und Ablauf per Unit-Test
  „im Verhalten“ über eine Naht am Klangaufruf.
- App-Code 95–125 Zeilen geschätzt (siehe „Umfang“ in Analysis; Kennungen, reine Zeitfunktion, `contentState`, Klang-Naht); Grenze 250.
- Hauptstand vor Auslieferung einarbeiten (#233 ändert Gerüst-Dateien).

## Analysis

Art: Feature (Nachweis, kein neuer Baustein). Erkundung 3× Explore, Bewertung Plan/Sonnet, Stichproben im Code (2026-12-07).

### Befunde, die den Plan bestimmen

- Dienst: `item_update`/`item_withdraw` sind generisch (`server/src/write-tools.ts:246`, `:312`) und gelten für
  Atemübungen, aber kein Test belegt das. Fassung entsteht am Inhalt (`V2_FIELDS` `write-tools.ts:128`, enthält
  `endGong`, `sections`, `display`): flache Atemübung /1, flach mit `endGong` /2 → ältere App bekommt sie nicht (204).
- App: `endGong` wirkt auch an flacher Übung (`AtemView.swift:1067` `if !manual, preset.endGong != false`). Damit ist
  „wirkt oder wird abgelehnt“ entschieden: **wirkt**; Beleg über Entscheidungsfunktion (unten), ältere App per Header.
- Klang: `GongPlayer` (verschachtelte Klasse, `@State` Z. 572) ohne Naht; Aufrufe Z. 634, 1029, 1067. Der Schlussgong
  fällt direkt vor `close()`; das Prüfelement `atem.session.liveStep` verschwindet mit der Ansicht, `ended=1` liest
  heute kein UI-Test.
- Anzeige ohne Kennung: `emoji` (Z. 377, 489), `description` (Z. 510–515). `text` hat `atem.session.sectionText`.
- `liveActivityEndDate` (Z. 195) toter Code, nur `BreathSectionsTests` (Z. 222–349) → AC-11 entfernen samt Testzeilen.
- `LiveActivityController.start` (Z. 65) / `update` (Z. 152) bauen `ContentState` inline; Muster `staleDate` (Z. 219).

### Varianten Klang-Nachweis

| | App-Zeilen | Aussage | Haken |
|---|---|---|---|
| A Protokoll-Naht + Unit-Test | 25–35, faktisch ~60 | hoch | Ablauf hängt an der View, Unit-Test kann ihn nicht treiben ohne Umbau |
| B Klangprotokoll im Prüfelement + UI-Test | 12–18 | hoch für Glocken | Schlussgong nicht lesbar (Ansicht schließt) |
| C reine Entscheidungsfunktion + Unit-Test | 15–20 | mittel–hoch | Aufrufstelle selbst nicht belegt |
| **C + B nur für Glocken (gewählt)** | 25–30 | Glocken auf echtem Weg, Schlussgong über Funktion | Grenze offen im Abschluss (D4) |

Regel-Nulllinie: alles deterministisch (Funktionen, Kennungen), kein Modell beteiligt.
Alternative: A, falls ein späterer Umbau den Ablauf aus `AtemView` in ein eigenes Modell zieht (kippt keine ADR,
nur die Rundengrenze dieses Schnitts).

### Entscheidungen (Tech Lead)

1. **Paar-Dateien:** `delivery` für s2, s4, s5, s11 plus 10 `zusatz-…`-Paare aus den `valid/breath-*`-Beispielen
   (wie im Issue; Daten kosten keinen App-Code, und die Kette ist so für jedes Rasterbeispiel geschlossen).
   Varianten konzentriert: s2 (`display`, Abschnitts-`rounds`, Atemzeiten, `title`, `untilTap`, `text`),
   Kreis flach (`symbol`, `description`, flache Zeiten, flache `rounds`, `type: breath`, `endGong` flach),
   s4 (Stille `seconds`, `bell.soft`, `bell.atStart:false`, `bell.everyMinutes`, `bell: {}`, `endGong` false),
   s5 (`text`/`title` an Stille). `update`/`withdraw` je Schritt (S2, S4, S5, S11) einmal.
2. **Dienst-Test** `server/test/kette-meditation.test.ts` nach `karte-s9.test.ts`: Kette je Paar, Varianten,
   `item_update` Revision 2, `item_withdraw`, ältere App (`X-Delivery-Formats: 1` → 204) je /2-Angabe einzeln.
3. **App-Unit:** Klang-Entscheidung (C), `contentState(…)` (AC-10), Zeit-Textfunktion (AC-9),
   Varianten gegen `Preset`/`FlowSpec` aus `ChainDelivery`-Lieferungen.
4. **App-UI:** neue Klassen `KetteMeditation…UITests` (Anzeige-Unterschiede, kurze Abläufe 1–5 s, ein Neustart-Test
   nach gespielter Meditation, Ändern/Zurücknehmen), Sprache bereinigt in `MeditationSatzUITests` und
   `MeditationSperrbildschirmUITests` (Kennungen statt „Beenden“/„Löschen“, kein `-AppleLanguages`).
5. **AC-9 bis AC-11 bleiben im Schnitt.** Abtrennung nur, falls die Zeit-Textfunktion über ~50 Zeilen wächst; dann
   vorher eigenes Issue im Epic #160 (Pflicht laut Issue).

### Umfang

App-Code ca. 95–125 Zeilen (Kennungen 4, Klang 25–30, AC-11 −8, AC-10 30–40 verschoben, AC-9 40–55) in 4–5 Dateien:
`Tabs/AtemView.swift`, `LiveActivityController.swift`, `MeditationActivityAttributes.swift`,
`MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift`. Unter 250. Keine neue Berechtigung, kein
AppStorage-Schlüssel, keine Audio-Datei, keine Abhängigkeit. Tests: ~25 Dienst, ~20 Unit, ~15 UI.

### Risiken

- **Mittel.** UI-Suite +5–10 min; nur kurze Varianten, ein Neustart-Test. Sperrdatei vor jedem Lauf prüfen (#238 auf
  diesem Rechner, #233/#234 iMac).
- Wirkungstests können echte Fehler zeigen (`bell: {}` am Anfangsklang, flaches `display`); dann wächst der App-Code.
- Tabu: `kette.ts`, `kette-geruest.test.ts`, `ChainDelivery.swift`, `KetteUITestCase.swift`, S10-Dateien,
  Workout-Dateien. Beim Einarbeiten des Hauptstands mögliche Kollision in `Contracts/deliveries/vertrag/`.
- Keine Produktfrage offen: kein neuer sichtbarer Text, kein neues Design (Kennungen sind unsichtbar).

## Übergabe RED → GREEN (2026-12-07, Tech Lead)

RED belegt (Artefakte unter `DOCS/artifacts/feat-235-schnitt3-meditation/`): Dienst RED1 48/56 rot, danach Dienst grün
(1043/1044, 1 bestehendes skip); Unit-Build rot nur an neuen APIs; UI 39 ausgeführt, 10 rot (Kennungen, `bells=`).

Feste API (Tests verwenden genau diese Signaturen):
- `AtemView.endGongPlays(manual: Bool, endGong: Bool?) -> Bool` (static); Aufruf `AtemView.swift` ~Z. 1067 darüber.
- `AtemView.bellSound(soft: Bool?) -> String` (static): `takt:soft` / `takt:normal`; Lautstärke bleibt `GongPlayer.volume(soft:)`.
- Klangprotokoll: `atem.session.liveStep`-Wert bekommt `|bells=<liste>` angehängt (alle gespielten Glocken der Sitzung,
  kommagetrennt, leer wenn keine); eigenes Protokoll neben `liveProbe`, da `liveStep()` den Wert neu setzt (nur DEBUG).
- `LiveActivityController.contentState(endDate:phase:ownerId:isPaused:phaseEndDate:step:)` nonisolated static →
  `MeditationAttributes.ContentState`; `start`/`update` bauen darüber.
- In `MeditationActivityAttributes.swift`: `MeditationAttributes.TimeLine` (`countdown(until:)`, `countUp(since:)`,
  `text(String)`), `MeditationAttributes.timeString(_:)` (`%02d:%02d`), `ContentState.bigLine(now:)`,
  `ContentState.smallLine(now:)` (nil bei `totalOpen`); Widget nutzt sie, `timeString`-Kopien entfallen.
- Kennungen `atem.row.<name>.symbol` (Label = Symbol) und `atem.row.<name>.infoText` (Label = Beschreibung).
- `liveActivityEndDate` entfernen (Testzeilen schon entfernt).

Abweichungen der Paar-Dateien von der Spec-Tabelle (Spec-Regel „nächste Variante“): `type-breath` liegt in
`zusatz-s2-abendatem-kreis` (flach mit `type` lehnt der Dienst ab); `zusatz-s5-muskelentspannung` `bell-soft-false`,
`zusatz-s5-leitsatz-tag` `endgong-false` (Basis hatte schon true); `untiltap-weg` = Stille 5 s (festes Halten im Format
nicht ausdrückbar); `zusatz-s4-gehmeditation` ohne Intervallglocke in der Basis. Kein Paar hat Stille 1–5 s: Neustart- und
Glocken-Ablauftest nutzen `zusatz-s4-stille-kurz` (~80 s). Englischlauf von Satz/Sperrbildschirm steht noch aus (AC-S3-11).
Umfang-Skript `Tests/release/test-229-3-umfang.sh` ist erwartet rot bis zur Umsetzung.
