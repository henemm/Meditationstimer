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
- App-Code 60–85 Zeilen geschätzt (Kennungen, reine Zeitfunktion, `contentState`, Klang-Naht); Grenze 250.
- Hauptstand vor Auslieferung einarbeiten (#233 ändert Gerüst-Dateien).
