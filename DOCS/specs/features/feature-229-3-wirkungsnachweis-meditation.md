---
entity_id: feature-229-3-wirkungsnachweis-meditation
type: feature
created: 2026-12-07
updated: 2026-12-07
status: draft
workflow: feat-235-schnitt3-meditation
issue: 235
epic: 160
step: S12/11, Schnitt 3 von 4 (Teil von #229)
parent: wirkungsnachweis
---

# S12 Wirkungsnachweis, Schnitt 3: Meditation samt Sperrbildschirm (S2, S4, S5, S11) (#235, Teil von #229, Epic #160)

Von Claude lieferbar: ja, unverändert. Dieser Schnitt führt keine neue Inhaltsart, kein neues Feld und keinen neuen sichtbaren Text ein. Er belegt, dass jede Angabe einer Meditationslieferung (`breath_create`) beim Abspielen etwas bewirkt, was ohne die Angabe anders wäre, und dass die Zeit-Texte und die Übergabe der Live Activity (Sperrbildschirm) prüfbar sind.

**Lieferprobe dieses Schnitts (Projektregel „Lieferprobe zuerst“).** Der erste rote Test jedes Teils ist eine Claude-Lieferung aus einem Paar `input`/`delivery` unter `Contracts/deliveries/vertrag/`: Der Dienst baut aus `input` die `delivery` (Kette), und die App speist genau diese `delivery` ein und spielt sie ohne Zutun im festen Rahmen Meditation ab. Die Paare fehlen heute für S2, S4, S5, S11 (kein `delivery`) und für die zehn Rasterbeispiele (nur unter `valid/`); daher sind Dienst-Test und UI-Test zuerst rot, bevor App-Code geändert wird.

Quelle der Akzeptanzkriterien: Issue #229 (AC-1 bis AC-6, AC-9 bis AC-12; Maßstab D1 bis D14 im Epic #160) und Abschnitt „Verbindlicher Maßstab“ in #235 (D2 Kette, D3 Wirkung je Angabe, D4 echter Weg, D5 ältere App, D8 Ändern/Zurücknehmen, D9 Oberfläche/Sprache, kein stilles Überspringen, D13 Nebenbefunde). Bestandsaufnahme und Entscheidungen: `DOCS/context/feat-235-schnitt3-meditation.md` (Abschnitt „Analysis“, verbindlich) und `DOCS/context/feat-229-wirkungsnachweis.md`. Formvorlage: `feature-229-0-ketten-geruest-nebenbefunde.md`. Nummern und Wortlaut von AC-1 bis AC-6 und AC-9 bis AC-12 am 2026-12-07 gegen Issue #229 abgeglichen (Tech Lead).

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO. Eine Produktfrage ist nicht offen: kein neues Design, kein neuer sichtbarer Text, keine neue Oberfläche (Kennungen sind unsichtbar). Alle Entscheidungen sind technisch und vom Tech Lead getroffen (Kontext, Abschnitt „Entscheidungen“).

## Ziel vor Ticket

- **Bereich:** Meditation (Abschnitte, Atem, Stille, Glocken, Satz je Abschnitt; Liste „Meditationen“; Sperrbildschirm S11).
- **Baustein des Rahmens:** `breath_create` mit `sections`, `display`, `endGong`, `bell`, `text`, `title`, `untilTap`, `symbol`, `description`, `type`; Bestand flache Atemübung. S11 hat kein eigenes Feld. Kein neuer Baustein.
- **Was die App schon kann:** Annahme, Ausrollen zu `FlowSpec`, Abspielen, Anzeige aller Angaben; Lieferproben S2/S4/S5/S11 laufen (UI-Tests mit `valid/`-Dateien oder Hand-JSON); Wirkung auf Ebene `Preset`/`FlowSpec` ist in Unit-Tests belegt.
- **Echter Unterschied, der bleibt (kein „abgedeckt“):** (1) Die Kette ist nicht geschlossen: keine der Dateien `s2-`, `s4-`, `s5-`, `s11-` hat `delivery`, die zehn weiteren Rasterbeispiele gibt es nur unter `valid/`. (2) Mehrere Angaben haben keinen Wirkungstest „nur diese Angabe verschieden“ (Tabelle unten). (3) Neustart nach gespielter Meditation, ältere App je Angabe, Ändern und Zurücknehmen fehlen für Meditation. (4) Zeit-Texte der Live Activity, Übergabe an ActivityKit und toter Rest (AC-9 bis AC-11). (5) Sprache in `MeditationSatzUITests` und `MeditationSperrbildschirmUITests` (D9).

## Purpose

Für jede Angabe einer Meditationslieferung gibt es einen Test, der zeigt, dass sie wirkt (Paar mit und ohne die Angabe, erwartetes unterschiedliches Ergebnis); die Kette Eingabe → Dienst → Lieferung → App ist für alle Rasterbeispiele der Meditation geschlossen; Zeit-Texte und Übergabe der Live Activity sind ohne Gerät prüfbar. Nicht Teil: Workout (#234), Gewohnheiten (#233), neue Felder.

## Source

- Issue #235, #229, Epic #160 (D1 bis D14), ADR 0002 `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (keine neue ADR, keine Schemaänderung, kein `TrackerSchemaVn`)
- Vertrag `DOCS/vertrag/lieferformat.md` (Meditationsabschnitt, Fassung `/2`)
- Vorbild Dienst: `server/test/karte-s9.test.ts` (Kette, Varianten, `onlyForVersion2` mit Header `X-Delivery-Formats`); Gerüst `server/test/kette.ts`; App `LeanHealthTimerUITests/ChainDelivery.swift` (`base()`, `variant(name)`, `update()`, `withdraw()`, `allFiles` = Paare mit `delivery`)
- Code (gelesen): `Meditationstimer iOS/Tabs/AtemView.swift` (`liveActivityEndDate` Z. 195, `GongPlayer` Z. 314, `Text(preset.emoji)` Z. 377 und 489, Info-Blatt Z. 510 bis 515, `@State gong` Z. 572, `soundName` Z. 607 und 1007, `liveStep()` Z. 619, `atem.session.liveStep` Z. 703, `endSession` Z. 1042, Schlussgong Z. 1067, `ended=1` Z. 1087), `Meditationstimer iOS/LiveActivityController.swift` (`start` Z. 65, `update` Z. 152, `staleDate` Z. 219), `Meditationstimer iOS/MeditationActivityAttributes.swift` (`ContentState`), `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift` (`timeString` Z. 13 und 550, `StepElapsedText` Z. 344, `WorkoutStepContent.big` Z. 386, `small` Z. 400, `countdown` Z. 414), `server/src/write-tools.ts` (`V2_FIELDS` Z. 128, `item_update` Z. 246, `item_withdraw` Z. 312)

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002 (keine neue ADR, stützt sich auf ADR-0002). Gekippt wird keine frühere Entscheidung. Dateien unter `valid/` und `invalid/` bleiben unverändert (K6/D7).

## Entscheidungen (verbindlich, vom Tech Lead im Kontext getroffen)

1. **Paar-Dateien.** `delivery` kommt zu `s2-`, `s4-`, `s5-`, `s11-` (Abschnitt „Paar-Dateien“) und zehn neue `zusatz-…`-Paare mit Quelle `valid/breath-*`. Varianten konzentriert dort, wo die Angabe liegt.
2. **Dienst-Test** `server/test/kette-meditation.test.ts` nach `karte-s9.test.ts`.
3. **App-Unit** für Klang-Entscheidung, `contentState(…)`, Zeit-Textfunktion, Varianten gegen `Preset`/`FlowSpec` aus `ChainDelivery`-Lieferungen.
4. **App-UI** in neuen Klassen `KetteMeditation…UITests` (Anzeige-Unterschiede, kurze Abläufe 1 bis 5 s, ein Neustart-Test, Ändern/Zurücknehmen); Sprache bereinigt in `MeditationSatzUITests` und `MeditationSperrbildschirmUITests`.
5. **AC-9 bis AC-11 bleiben in diesem Schnitt.** Abtrennung nur, wenn die Zeit-Textfunktion über etwa 50 Zeilen wächst; dann vorher eigenes Issue im Epic #160 (Pflicht laut Issue).
6. **Klang-Nachweis: Variante „C + B nur für Glocken“.** (C) reine Entscheidungsfunktion mit Unit-Test, die sagt, ob und wie Schlussgong und Glocken klingen; (B) Klangprotokoll der Glocken im DEBUG-Prüfelement `atem.session.liveStep`, im UI-Test lesbar. Der Schlussgong ist nur über die Funktion belegt (bekannte Grenze, siehe Risiken).
7. **`endGong` an flacher Atemübung wirkt** (`AtemView.swift:1067`: `if !manual, preset.endGong != false`); belegt über Entscheidungsfunktion, ältere App per Header (flach mit `endGong` ist Fassung `/2`, `V2_FIELDS`).
8. **Dienstseitig nichts zu ändern:** `item_update` und `item_withdraw` sind generisch (`write-tools.ts:246`, `:312`); es fehlt nur der Beleg für Atemübungen.

## Paar-Dateien (Daten, zählen nicht zur App-Grenze)

Ordner `Contracts/deliveries/vertrag/`, Format wie `s9-kraft-dreimal-die-woche.json`: `input`, `delivery` (Fassung `hhhaven.delivery/2`, Element `kind: breath`, feste `itemId` und `deliveryId`), `variants[{name, change{path,value}, delivery}]`, `update{input, delivery}` (Revision 2), `withdraw{input, delivery}` (`kind: withdrawal`).

**Zu erweitern (vorhandener `input` bleibt unverändert):**

| Datei | Zusatz | Varianten (`name` = geänderte Angabe) |
|---|---|---|
| `s2-wim-hof-runden.json` | `delivery`, `variants`, `update`, `withdraw` | `display-fehlt` (Ringe statt Kreis), `abschnitts-rounds-1` (30 → 1 Atemzüge im ersten Abschnitt), `atemzeiten-3-3` (Ein-/Ausatmen 2/2 → 3/3), `titel-gesetzt` (`title` am ersten Abschnitt), `untiltap-weg` (zweiter Abschnitt wird 5 s Halten), `folge-rounds-1` (Folge `rounds` 3 → 1), `text-gesetzt` (`text` am Atem-Abschnitt) |
| `s4-zazen-25.json` | wie oben | `stille-seconds-60` (Stille `seconds` 1500 → 60), `titel-anders`, `bell-soft-true`, `bell-atstart-false`, `bell-everyminutes-fehlt`, `bell-leer` (`bell: {}`), `endgong-false`, `text-gesetzt` (Stille mit `text`) |
| `s5-koerperreise-am-abend.json` | wie oben | `text-fehlt` (ein Abschnitt ohne `text`), `titel-fehlt`, `bell-soft-false` (ausdrücklich), `endgong-true` |
| `s11-wim-hof-sperrbildschirm.json` | `delivery`, `update`, `withdraw`; Varianten nur die für den Sperrbildschirm wirksamen | `untiltap-weg` (Halten bis Tippen entfällt: `totalOpen` entfällt), `abschnitts-rounds-1` |

`s11` hat denselben Inhalt wie `s2` (anderer `why`); eine eigene `itemId` verhindert Kollision. `update` und `withdraw` gibt es je Schritt (S2, S4, S5, S11) einmal.

**Neu (10 Paare `zusatz-…`, `input` aus dem Inhalt der Quelle, `delivery` aus dem Dienst):**

| Neue Datei | Quelle | Schritt | Varianten |
|---|---|---|---|
| `zusatz-s2-anhalte-tabelle.json` | `valid/breath-anhalte-tabelle.json` | S2 | `rounds-1`, `display-circle` |
| `zusatz-s2-abendatem-kreis.json` | `valid/breath-abendatem-kreis.json` | S2 | `display-fehlt`, `exhale-laenger` |
| `zusatz-s2-kreis-flach.json` | `valid/breath-kreis-flach.json` | S2 (flach) | `symbol-anders`, `description-fehlt`, `zeiten-flach-anders`, `rounds-flach-1`, `type-breath` (ausdrücklich), `endgong-false` (flach) |
| `zusatz-s4-gehmeditation.json` | `valid/breath-gehmeditation.json` | S4 | `bell-everyminutes-anders`, `bell-atstart-false` |
| `zusatz-s4-sitzen-ausklang.json` | `valid/breath-sitzen-ausklang.json` | S4 | `endgong-false`, `titel-anders` |
| `zusatz-s4-einschlafen-still.json` | `valid/breath-einschlafen-still.json` | S4 | `bell-leer`, `stille-seconds-anders` |
| `zusatz-s4-stille-kurz.json` | `valid/breath-stille-kurz.json` | S4 | `bell-soft-true`, `endgong-false` |
| `zusatz-s5-metta.json` | `valid/breath-metta.json` | S5 | `text-fehlt`, `bell-soft-false` |
| `zusatz-s5-muskelentspannung.json` | `valid/breath-muskelentspannung.json` | S5 | `titel-fehlt`, `bell-soft-true` |
| `zusatz-s5-leitsatz-tag.json` | `valid/breath-leitsatz-tag.json` | S5 | `text-anders`, `endgong-true` |

Nicht aufgenommen, weil Grenzfälle ohne eigene Angabe: `valid/breath-bounds.json`, `breath-bounds-2.json`, `breath-minimal.json`, `breath-total-1h.json` (bleiben Annahme-Tests des Prüfers). Wo ein neues Paar eine Variante verlangt, die das Rasterbeispiel nicht tragen kann (Feld bereits vorhanden), tauscht der Test die Variante gegen die nächste der Liste aus und vermerkt das im Abschlusskommentar; ein Paar ohne wirkende Variante gibt es nicht.

Der Vertrag `DOCS/vertrag/lieferformat.md` wird im selben Änderungssatz fortgeschrieben: Abschnitt Meditation nennt die 14 Paare und das Paar-Format (siehe AC-S3-14); der Abschnitt „Erinnerung“ und alles zu S10 bleibt unberührt. `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` werden nicht geändert und müssen grün bleiben (neue `delivery` prüft `vertrag.test.ts` ohne Änderung mit).

## Wirkung je Angabe (AC-1, AC-2, D3)

„Paar/Variante“ nennt die Datei und den Variantennamen aus dem Abschnitt „Paar-Dateien“. „Ebene“: Dienst = `kette-meditation.test.ts`, Unit = `LeanHealthTimerTests`, UI = `LeanHealthTimerUITests`. Jeder Test vergleicht Basis und Variante und fordert ein **verschiedenes** Ergebnis; ignoriert die App die Angabe, schlägt er fehl.

| Angabe | Paar / Variante | Erwartetes unterschiedliches Ergebnis | Testname / Ebene |
|---|---|---|---|
| `name` | s2 Basis ↔ `update` (anderer Name in `update.input`) | Zeilentitel der Liste wechselt | UI `KetteMeditationAendernUITests/testNameAendernZeigtNeuenTitel` |
| `symbol` | `zusatz-s2-kreis-flach` Basis ↔ `symbol-anders` | Symbol der Zeile (`atem.row.<name>.symbol`, neu) trägt das andere Zeichen | UI `KetteMeditationAnzeigeUITests/testSymbolErscheintInDerZeile` |
| `description` | `zusatz-s2-kreis-flach` Basis ↔ `description-fehlt` | Info-Blatt zeigt Text (`atem.row.<name>.infoText`, neu) bzw. keinen | UI `KetteMeditationAnzeigeUITests/testBeschreibungImInfoBlatt` |
| flache Zeiten | `zusatz-s2-kreis-flach` ↔ `zeiten-flach-anders` | `FlowSpec`: Dauer der Schritte und Gesamtdauer verschieden | Unit `KetteMeditationUnitTests/testFlacheZeitenAendernFlowSpec`; UI `KetteMeditationAblaufUITests/testFlacheZeitenAendernPhasenzeit` (Abschnittsrestzeit) |
| flache `rounds` | `zusatz-s2-kreis-flach` ↔ `rounds-flach-1` | Zahl der Runden, Sitzung endet nach 1 Runde | Unit `testFlacheRoundsAendernFlowSpec`; UI `testFlacheRoundsEndeNachEinerRunde` |
| `type: breath` ausdrücklich | `zusatz-s2-kreis-flach` ↔ `type-breath` | Gewollte Ausnahme von „verschiedenes Ergebnis“: `type: breath` ist der Standard, daher Gleichheit der `FlowSpec` mit der Lieferung ohne `type` und Annahme; der Unterschied wird über die Gegenprobe `type: silence` (s4, Stille-Schritt statt Atemphasen) belegt | Dienst `testTypeBreathAusdruecklichGleichOhneType`; Unit `testTypeBreathErgibtGleicheFolge` |
| `sections`, Folge-`rounds` | s2 Basis ↔ `folge-rounds-1` | Schrittzahl 3-mal bzw. 1-mal die Folge | Unit `testFolgeRoundsAendertSchrittzahl`; UI `testFolgeRoundsEineRundeEndetNachDerFolge` |
| `display` | s2 Basis ↔ `display-fehlt` | Kreis (`atem.session.circle`) bzw. Ringe (`atem.session.phaseRing`) | UI `KetteMeditationAnzeigeUITests/testDisplayKreisGegenRinge` |
| Atemzeiten | s2 ↔ `atemzeiten-3-3` | Phasenzeit des ersten Schritts 2 s bzw. 3 s | Unit `testAtemzeitenAendernSchrittdauer`; UI `testAtemzeitenAendernDieAbschnittsrestzeit` |
| Abschnitts-`rounds` | s2 ↔ `abschnitts-rounds-1` | Zeile „Abschnitt 1“ endet nach 1 Atemzug; Sitzungsrestzeit verschieden | UI `testAbschnittsRoundsVerkuerztDenAbschnitt` |
| `title` (Atem und Stille) | s2 ↔ `titel-gesetzt`; s4 ↔ `titel-anders`; s5 ↔ `titel-fehlt` | Abschnittszeile `atem.session.sectionLabel` trägt den Titel bzw. den Standardtext | UI `testTitelErscheintInDerAbschnittszeile` |
| `text` im Atem-Abschnitt | s2 ↔ `text-gesetzt` | `atem.session.sectionText` vorhanden bzw. fehlt | UI `KetteMeditationAnzeigeUITests/testTextImAtemAbschnitt` |
| `text` in Stille | s5 ↔ `text-fehlt`; `zusatz-s5-metta` ↔ `text-fehlt`; `zusatz-s5-leitsatz-tag` ↔ `text-anders` | `atem.session.sectionText` zeigt den Satz bzw. nichts bzw. den anderen | UI `testTextInStilleErscheintUnterDemRing` |
| `untilTap` | s2 ↔ `untiltap-weg` | Halten bis Tippen (`holdTap`, `holdTimer`) bzw. festes Halten; Gesamtdauer 0 s bzw. 5 s; `totalOpen` auf dem Sperrbildschirm | UI `testHaltenBisTippenGegenFestesHalten`; Unit `testUntilTapFlowStepHatKeineDauer` |
| Stille `seconds` | s4 ↔ `stille-seconds-60`; `zusatz-s4-einschlafen-still` ↔ `stille-seconds-anders` | Abschnittsrestzeit (`atem.session.remaining`) und Gesamtdauer verschieden | Unit `testStilleSecondsAendernGesamtdauer`; UI `testStilleSekundenKurzerAblauf` |
| `bell.atStart` true | s4 Basis ↔ `bell-atstart-false` | Glockenprotokoll zu Beginn des Abschnitts: ein Eintrag bzw. keiner | UI `KetteMeditationKlangUITests/testGlockeAmAbschnittsanfang` |
| `bell.atStart: false` ausdrücklich | `zusatz-s4-gehmeditation` ↔ `bell-atstart-false` | keine Glocke am Anfang, Intervallglocken bleiben | UI `testAtStartFalseOhneAnfangsglocke`; Unit `testAtStartFalseOhneGlockenschritt` |
| `bell.everyMinutes` | s4 ↔ `bell-everyminutes-fehlt`; `zusatz-s4-gehmeditation` ↔ `bell-everyminutes-anders` | `bellMark.<i>` Zahl und Lage verschieden | UI `testGlockenmarkenFolgenEveryMinutes` (Marken); Unit `testEveryMinutesBellOffsets` |
| `bell.soft` true / false | s5 Basis (true) ↔ `bell-soft-false`; `zusatz-s4-stille-kurz` ↔ `bell-soft-true` | Klangprotokoll: `takt:soft` bzw. `takt:normal`; Lautstärke 0,35 bzw. 1,0 | UI `testLeiseGlockeImKlangprotokoll`; Unit `testKlangEntscheidungSoft` |
| `bell: {}` | s4 ↔ `bell-leer`; `zusatz-s4-einschlafen-still` ↔ `bell-leer` | s4 (Glocke am Anfang) ↔ `bell-leer`: Klangprotokoll mit Anfangsglocke bzw. leer, keine `bellMark`. Leeres `bell` wirkt wie ohne `bell` (App: `atStart` fehlt = `false`, `ClaudeDelivery.swift:332`; kein `everyMinutes`); Gleichheitsprobe gegen „ohne `bell`“ (gleiche `FlowSpec`) ist gewollte Ausnahme wie `type: breath`. Weicht ein Ergebnis davon ab, ist es ein Fund (Risiken) | Unit `testLeeresBellWirktWieImCode`; UI `testLeeresBellKlangprotokoll` |
| `endGong` mit Abschnitten | s4 (true) ↔ `endgong-false`; s5 (false) ↔ `endgong-true`; `zusatz-s4-sitzen-ausklang` ↔ `endgong-false` | Entscheidungsfunktion `endGongPlays`: true / false | Unit `testSchlussgongEntscheidungMitAbschnitten` |
| `endGong` an flacher Übung | `zusatz-s2-kreis-flach` ↔ `endgong-false` | wirkt: Schlussgong entfällt; Fassung `/2`; ältere App bekommt sie nicht | Unit `testSchlussgongEntscheidungFlach`; Dienst `testEndGongFlachNurFuerFassung2` |
| manuelles Beenden | Entscheidungsfunktion mit `manual: true` | kein Schlussgong unabhängig von `endGong` | Unit `testManuellBeendenOhneSchlussgong` |
| `item_update` / `item_withdraw` | s2, s4, s5, s11 `update`/`withdraw` | Revision 2 ersetzt, Rücknahme entfernt aus der Liste | Dienst `testUpdateUndWithdrawJeSchritt`; UI `KetteMeditationAendernUITests` (siehe AC-S3-6) |
| Neustart nach gespielter Meditation | s4 oder `zusatz-s4-stille-kurz` | Lieferung und Folge überstehen den Neustart | UI `KetteMeditationNeustartUITests/testGespielteMeditationUeberstehtNeustart` |
| ältere App je Angabe | siehe AC-S3-5 | 204 je /2-Angabe | Dienst `testAeltereAppJeAngabe_text`, `_bellSoft`, `_displayFlach`, `_endGongFlach`, `_sections`, `_stille`, `_bell` |

Zeile „fehlt“ am Ende gibt es nicht: jede Zeile der Bestandsaufnahme (name, symbol, description, flache Zeiten, flache `rounds`, `sections`, Folge-`rounds`, `display`, `type`, Atemzeiten, Abschnitts-`rounds`, `title`, `text` im Atem-Abschnitt, `untilTap`, Stille `seconds`/`title`/`text`, `bell.atStart` true/false, `bell.everyMinutes`, `bell.soft`, `bell: {}`, `endGong` mit Abschnitten und flach, `item_update`/`item_withdraw`, Neustart, ältere App) hat ein Paar, ein erwartetes unterschiedliches Ergebnis und einen Test. `bell.everyMinutes` hatte keine Lücke und bleibt als Teil der Kette.

## Acceptance Criteria

Nummern AC-S3-n; „Issue-AC“ ist das Kriterium in #229. Test-Art: Dienst = `server/test/` (`npm run test:local`), Unit = `LeanHealthTimerTests`, UI = `LeanHealthTimerUITests`.

- **AC-S3-1 (Kette geschlossen, AC-3, D2):** Given jedes der 14 Paare (s2, s4, s5, s11, 10 `zusatz-…`) mit `input` und `delivery`, When der Dienst `breath_create` mit `input` aufruft, Then die gespeicherte Lieferung ist nach `normalized` gleich `delivery`, und When die App genau diese `delivery` einspeist, Then sie wird angenommen und erscheint in der Liste „Meditationen“. Beleg: Dienst `kette-meditation.test.ts/testKetteJedesPaarInputErzeugtDelivery` (je Paar ein Unterlauf mit Dateinamen); UI `KetteMeditationAnzeigeUITests/testJedePaarLieferungWirdAngenommen` (über `ChainDelivery.allFiles`, gefiltert auf `area: meditation`).
- **AC-S3-2 (Wirkung je Angabe, AC-1, AC-2, D3):** Given Basis und Variante eines Paares, When beide abgespielt oder ausgerollt werden, Then das Ergebnis unterscheidet sich wie in der Tabelle „Wirkung je Angabe“. Beleg: die dort genannten Tests, Dienst: `testVariantenErgebenAndereLieferung` (je Variante gespeicherte Lieferung gleich `variants[i].delivery`).
- **AC-S3-3 (Klang, D3, D4):** Given eine gespielte Meditation mit Glocken, When die Sitzung läuft, Then das Klangprotokoll im Prüfelement `atem.session.liveStep` nennt je gespielte Glocke `takt` mit `soft` oder `normal` in der Reihenfolge des Ablaufs; Given `endGong` und Art des Endes, Then `AtemView.endGongPlays(manual:endGong:)` liefert: `endGong` true → true, fehlt (nil) → true, false → false, `manual: true` → false bei jedem `endGong`; die Glocken-Entscheidung liefert `soft: true` → `takt:soft` (Lautstärke 0,35), `soft` false/fehlt → `takt:normal` (1,0). Beleg: UI `KetteMeditationKlangUITests/testGlockenProtokollNachAblauf` (Stille 2 bis 5 s je Abschnitt, `bell.atStart`, `soft`), `testLeiseGlockeImKlangprotokoll`; Unit `testSchlussgongEntscheidungMitAbschnitten`, `testSchlussgongEntscheidungFlach`, `testManuellBeendenOhneSchlussgong`, `testKlangEntscheidungSoft`. Kein Ton wird gemessen (UI-Läufe sind stumm); belegt ist die Entscheidung am Aufruf.
- **AC-S3-4 (Echter Weg mit Neustart, AC-4, D4):** Given eine über die Kette gelieferte kurze Meditation (Stille 1 bis 5 s), When sie in der App gestartet und bis zum Ende gespielt wird (Ende belegt durch Rückkehr zur Liste: Info-Knopf der Zeile `atem.row.<name>.info` wieder erreichbar, Sitzungsansicht `atem.session.liveStep` verschwunden), und die App danach mit `uitest-disk-store` neu gestartet wird, Then Lieferung, Name, Symbol und Folge sind unverändert vorhanden und lassen sich ein zweites Mal starten. Beleg: UI `KetteMeditationNeustartUITests/testGespielteMeditationUeberstehtNeustart` (genau ein langer Test).
- **AC-S3-5 (Ältere App, AC-5, D5):** Given eine Angabe mit Fassung `/2` (`sections`, `display`, `endGong`, `bell.soft`, `text`, Stille, flaches `display: circle`, flaches `endGong`), When eine ältere App mit Header `X-Delivery-Formats: 1` abholt, Then sie bekommt für diese Lieferung 204 (nichts), Angaben ohne /2-Feld bekommen sie mit Fassung /1. Beleg: Dienst `kette-meditation.test.ts/testAeltereAppJeAngabe_<angabe>` je /2-Angabe **einzeln** (eigener Test je `text`, `bell.soft`, flaches `display`, flaches `endGong`, `sections`, `type`/Stille, `bell`); Gegenprobe flache Atemübung ohne /2-Feld = Fassung /1 und wird abgeholt (`testFlacheUebungOhneNeueAngabeIstFassung1`).
- **AC-S3-6 (Ändern und Zurücknehmen, AC-6, D8):** Given eine gelieferte Meditation (s2, s4, s5, s11), When `item_update` mit `basedOnRevision: 1` Revision 2 liefert, Then der Dienst speichert Revision 2 gleich `update.delivery`, die App zeigt die geänderte Angabe, und When `item_withdraw` folgt, Then die Meditation verschwindet aus der Liste, und nichts davon bleibt geplant (Erinnerung nicht Teil). Beleg: Dienst `testUpdateRevision2JeSchritt`, `testWithdrawJeSchritt`; UI `KetteMeditationAendernUITests/testAendernZeigtGeaenderteAngabe`, `testZuruecknehmenEntferntMeditation`.
- **AC-S3-7 (Zeit-Texte der Live Activity, AC-9, D3):** Given ein Zustand der Live Activity (Atem-Schritt zählend, Halten bis Tippen, pausiert, Stille, `totalOpen`; die Workout-Zweige `reps`/`hold` des gemeinsamen Widgets laufen über dieselbe Funktion und werden nur als unverändert belegt, `testWorkoutZweigeUnveraendert`; keine Workout-Datei aus #234 wird angefasst) und ein Zeitpunkt, When die reine Funktion in `MeditationActivityAttributes.swift` aufgerufen wird, Then sie liefert je Zeile (groß/klein), was steht: Countdown bis Datum, hochzählend ab Datum oder fester Text (`m:ss` bei Pause), und das Widget bildet seine Zeilen über dieselbe Funktion. Beleg: Unit `MeditationZeitTextTests/testGrossKleinJeZustand`, `testHaltenZaehltHoch`, `testPausiertFesterText`, `testTotalOpenKeineKleineZeile`, `testZeitFormatDeutschUndEnglisch` (DE und EN, `%02d:%02d` einmal statt doppelt).
- **AC-S3-8 (Übergabe an ActivityKit, AC-10, D4):** Given `LiveStepFields` für einen Atem-Schritt, When `LiveActivityController.contentState(…)` (`nonisolated static`) den Zustand baut, Then `endDate`, `phase`, `ownerId`, `isPaused`, `phaseEndDate` und die sechs Schrittfelder stehen wie erwartet; `start` und `update` bauen nur noch darüber. Beleg: Unit `LiveActivityContentStateTests/testContentStateZaehlenderAtemSchritt`, `testContentStateHaltenBisTippen`, `testContentStatePausiert`, `testStartUndUpdateNutzenDieselbeFunktion` (gleicher Zustand für gleiche Eingabe).
- **AC-S3-9 (Toter Rest, AC-11, D7):** Given `AtemView.liveActivityEndDate` ohne Aufrufer im App-Code, When der Rest entfernt wird, Then die Funktion und ihre Testzeilen in `BreathSectionsTests` (Z. 222, 224, 347 bis 349) entfallen, und Suche in App-Code und Tests findet sie nicht mehr. Beleg: `BreathSectionsTests` übrige Tests grün (Anpassung, Testart Unit); Skript `Tests/release/test-229-3-umfang.sh` (Fund `liveActivityEndDate` = 0).
- **AC-S3-10 (Satz auf dem Sperrbildschirm, AC-12, nur Vermerk):** Given eine Meditation mit `text`, Then der Satz steht nicht auf dem Sperrbildschirm (bewusst), und „Stille bis Tippen“ ist abgewiesen. Beleg-Testnamen im Abschlusskommentar: Unit `LiveStepFieldsBreathTests/testKoerperreiseZeigtTitelNichtDenSatz`; Dienst `meditation-stille.test.ts/testStilleBisTippenWirdAmDienstAbgelehnt` und Datei `Contracts/deliveries/invalid/breath-untiltap-in-silence.json` (Schnitt 0, S0-9). Kein neuer Test, keine Änderung.
- **AC-S3-11 (Sprache, D9):** Given `MeditationSatzUITests` und `MeditationSperrbildschirmUITests`, Then sie erzwingen keine Sprache (`-AppleLanguages`/`-AppleLocale` entfallen), suchen keinen festen deutschen Text für „Start“, „Beenden“, „Löschen“, „Abschnitt n von m“ (Kennungen oder `accessibilityValue`), und laufen deutsch und englisch grün. Beleg: UI beide Klassen, einmal mit englischer Sprache des Simulators; Skript `test-229-3-umfang.sh` prüft Abwesenheit von `AppleLanguages` und festen Texten in diesen zwei Dateien und den neuen `KetteMeditation…`-Klassen.
- **AC-S3-12 (Bestand, Umfang, D7, D11, D13):** Given der Schnitt ist fertig, Then App-Code höchstens 250 Zeilen (Schätzung 95 bis 125) in höchstens 5 Dateien, keine Funktion über 50 Zeilen, keine neue Berechtigung, kein AppStorage-Schlüssel, keine Audio-Datei, keine Abhängigkeit, kein neuer sichtbarer Text; die „Tabu“-Dateien ohne Diff gegen `origin/main`; Unit-Suite, UI-Klassen der Meditation, Dienst-Suite, Prüfer-Suite, `Scripts/test-vertrag.sh` grün mit `Executed N tests`, N ≥ 1. Beleg: Skript `Tests/release/test-229-3-umfang.sh` (Muster `test-229-0-umfang.sh`) und die genannten Läufe.
- **AC-S3-13 (Kein stilles Überspringen):** Given eine Angabe, deren Wirkung sich in diesem Schnitt nicht auf dem gewünschten Weg belegen lässt, Then die Grenze steht im Abschlusskommentar mit dem nächstbesten Beleg (D4). Bekannte Grenze: Schlussgong nur über Entscheidungsfunktion, Aufrufstelle `AtemView.swift:1067` nicht im UI-Test lesbar (Ansicht schließt sich, Prüfelement verschwindet).
- **AC-S3-14 (Vertrag, D10):** Given neue Beispiele, Then `lieferformat.md` nennt im Abschnitt Meditation (S2, S4, S5, S11) im selben Änderungssatz die 14 Paare unter `Contracts/deliveries/vertrag/` und das Paar-Format (`input`, `delivery`, `variants`, `update`, `withdraw`), wie es der Abschnitt S9 bereits tut; `Scripts/test-vertrag.sh` grün.

## Reihenfolge (Lieferprobe zuerst)

1. Pull des Hauptstands prüfen (Kollision in `Contracts/deliveries/vertrag/` und `lieferformat.md` mit #233/#234 möglich).
2. **Erster roter Test:** Paare ohne `delivery` (s2, s4, s5, s11, 10 `zusatz-…` als Daten mit `input`, `delivery` zunächst leer/fehlend); `kette-meditation.test.ts` (Kette je Paar) rot; UI `testJedePaarLieferungWirdAngenommen` rot. Rot-Protokolle sichern.
3. `delivery` und Varianten aus dem Dienst erzeugen, Dienst-Test grün (Kette, Varianten, Update, Withdraw, ältere App).
4. Rot: App-Unit (Klang-Entscheidung, `contentState`, Zeit-Text, Varianten gegen `Preset`/`FlowSpec`), UI-Anzeige und Ablauf (Kennungen fehlen), UI-Klang, Neustart, Ändern/Zurücknehmen, Sprache; vorab benennen, welche schon grün starten.
5. Grün machen: Kennungen und Klang in `AtemView`; `contentState` im Controller; Zeit-Textfunktion in `MeditationActivityAttributes` und Widget; `liveActivityEndDate` entfernen samt Testzeilen.
6. Sprach-Bereinigung der zwei Klassen; Vertrag; Umfang-Skript.
7. Komplettläufe (Unit, Meditation-UI-Klassen, Dienst, Prüfer, `test-vertrag.sh`), Durchlauf im Simulator.

## Scope

Grenze: App-Code höchstens 250 Zeilen (Schätzung **95 bis 125**: Kennungen 4, Klang 25 bis 30, AC-11 −8, `contentState` 30 bis 40 verschoben, Zeit-Text 40 bis 55); Tests, `Contracts/`, `server/`, `Scripts/`, `DOCS/` zählen nicht; Funktionen höchstens 50 Zeilen; höchstens 5 App-Dateien (hier vier).

### App-Code (zählt)

| Datei | Änderung |
|---|---|
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY: Kennungen für Symbol (`atem.row.<name>.symbol`) und Beschreibung (`atem.row.<name>.infoText`); Klang-Entscheidungsfunktion (`static func endGongPlays(manual:endGong:)`, Klang `soft`/`normal` je Glocke); Klangprotokoll der Glocken im DEBUG-Prüfelement `atem.session.liveStep`; `liveActivityEndDate` entfernen |
| `Meditationstimer iOS/LiveActivityController.swift` | MODIFY: `nonisolated static func contentState(…)` nach Muster `staleDate`; `start` und `update` bauen darüber |
| `Meditationstimer iOS/MeditationActivityAttributes.swift` | MODIFY: reine Zeit-Textfunktion (was groß und klein steht: Countdown bis, hochzählend ab, fester Text); gehört App und Widget (`project.pbxproj:142/150`) |
| `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift` | MODIFY: nutzt die Funktion; `timeString` einmal statt doppelt |

### Tests App

`LeanHealthTimerTests/KetteMeditationUnitTests.swift`, `LiveActivityContentStateTests.swift`, `MeditationZeitTextTests.swift` (CREATE); `BreathSectionsTests.swift` (MODIFY, AC-11); `LeanHealthTimerUITests/KetteMeditationAnzeigeUITests.swift`, `KetteMeditationAblaufUITests.swift`, `KetteMeditationKlangUITests.swift`, `KetteMeditationNeustartUITests.swift`, `KetteMeditationAendernUITests.swift` (CREATE); `MeditationSatzUITests.swift`, `MeditationSperrbildschirmUITests.swift` (MODIFY, Sprache). Wirkungstests in Echtzeit nur mit kurzen Varianten (1 bis 5 s je Abschnitt).

### Dienst und Daten

`server/test/kette-meditation.test.ts` (CREATE, Muster `karte-s9.test.ts`: Kette je Paar, Varianten, `item_update` Revision 2, `item_withdraw`, ältere App mit Header `X-Delivery-Formats: 1` → 204 je /2-Angabe einzeln). `server/src/` unverändert. Paar-Dateien (siehe „Paar-Dateien“); `Tests/release/test-229-3-umfang.sh` (CREATE); `DOCS/vertrag/lieferformat.md` falls nötig; `Meditationstimer iOS/CLAUDE.md` (neue Kennungen und Klangprotokoll unter „Stille und Glocken“, kein neuer Abschnitt).

## Nicht anfassen (Tabu)

- `server/test/kette.ts`, `server/test/kette-geruest.test.ts`, `LeanHealthTimerUITests/ChainDelivery.swift`, `LeanHealthTimerUITests/KetteUITestCase.swift` (existiert auf `main` noch nicht, #233 legt sie an; #233 ändert die übrigen; Meditation braucht kein Startdatum; eigene Hilfen in den neuen Klassen)
- Workout-Dateien: `WorkoutProgramsView`, `s1-*`, `zusatz-s1-*` (#234)
- S10-Dateien: `server/test/vertrag.test.ts`, `Scripts/test-vertrag.sh`, `LoeschenRueckfrageUITests.swift`, `ReminderListUITests.swift`, `s10-*.json`, alle Erinnerungs-Tests; `ReminderLieferungUITests` und `ReminderListUITests` gehören #238
- `DeleteConfirmHelper.swift`, `HealthSheetHelper.swift` (nur nutzen)

`Tests/release/test-229-3-umfang.sh` prüft die Tabu-Dateien ohne Diff gegen `origin/main`. Der Hauptstand wird vor jeder Auslieferung eingearbeitet.

## Durchlauf (D12)

Im Simulator (iPhone 17 Pro, iOS 27.2), als Nutzer, mit dem auszuliefernden Stand; nichts auf Geräten von Henning; Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen (#238 läuft parallel, nie fremden Lauf beenden); Bilder nur per `simctl recordVideo` + ffmpeg:

1. Zazen 25 aus dem Paar einspeisen, Liste „Meditationen“ mit Symbol und Beschreibung, Kurzvariante starten, Glockenmarken sehen, bis Ende spielen.
2. Wim-Hof-Runden (s2/s11): Kreis, Halten bis Tippen, Live Activity im Simulator nur per Konsolen-Diagnose belegbar (#15), Zustand über `atem.session.liveStep`.
3. Körperreise: Satz unter dem Ring, leise Glocke im Klangprotokoll.
4. Neustart nach gespielter Meditation, Ändern (`update`), Zurücknehmen (`withdraw`).
5. Zwei Klassen in englischer Sprache des Simulators.

## Test Plan

Alle Läufe `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; Lauf zählt nur mit `Executed N tests`, N ≥ 1; UI-Tests prüfen nie festen deutschen Text (CI läuft englisch). UI-Suite plus 5 bis 10 Minuten; nur kurze Varianten, ein Neustart-Test. Dienst: `npm run test:local` in `server/`.

### Automated Tests (TDD RED)

- [ ] **RED 1 (Lieferprobe):** `kette-meditation.test.ts/testKetteJedesPaarInputErzeugtDelivery` und UI `testJedePaarLieferungWirdAngenommen` (Paare ohne `delivery`); Protokolle gesichert
- [ ] Dienst: `testVariantenErgebenAndereLieferung`, `testUpdateRevision2JeSchritt`, `testWithdrawJeSchritt`, `testAeltereAppJeAngabe_text`, `_bellSoft`, `_displayFlach`, `_endGongFlach`, `_sections`, `_stille`, `_bell` (einzeln), `testFlacheUebungOhneNeueAngabeIstFassung1`, `testEndGongFlachNurFuerFassung2`, `testTypeBreathAusdruecklichGleichOhneType`
- [ ] Unit: Klang (`testSchlussgongEntscheidungMitAbschnitten`, `testSchlussgongEntscheidungFlach`, `testManuellBeendenOhneSchlussgong`, `testKlangEntscheidungSoft`), Varianten gegen `Preset`/`FlowSpec` (Zeiten, `rounds`, `untilTap`, `seconds`, `everyMinutes`, `atStart`, leeres `bell`), `contentState`, Zeit-Text samt `MeditationZeitTextTests/testWorkoutZweigeUnveraendert`, angepasste `BreathSectionsTests`
- [ ] UI: `KetteMeditationAnzeigeUITests`, `…AblaufUITests`, `…KlangUITests`, `…NeustartUITests`, `…AendernUITests`; `MeditationSatzUITests`, `MeditationSperrbildschirmUITests` ohne Sprachzwang (deutsch und englisch)
- [ ] Skript `Tests/release/test-229-3-umfang.sh`; `Scripts/test-vertrag.sh`; Prüfer-Suite
- [ ] RED-Beleg: Rot-Protokolle im Issue; benannt, welche Tests schon grün starten (z. B. Dienst-Varianten, Teile der Anzeige-Tests)

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S0 #229 Schnitt 0 (Gerüst `kette.ts`, `ChainDelivery`, Abweisung „Stille bis Tippen“) | Vorgänger, ausgeliefert | `origin/main` |
| S2 #180, S4 #211, S5 #212, S11 #202 | Vorgänger, ausgeliefert | `origin/main` |
| #233 (Gewohnheiten), #234 (Workout) | parallel, keine gemeinsame Datei (Tabu) | in Arbeit |
| #238 (S10b Erinnerungen) | parallel auf demselben Rechner, geteilter Simulator | in Arbeit |

Keine neue Bibliothek.

## Definition of Done

- [ ] AC-S3-1 bis AC-S3-14 einzeln belegt (Testname und Protokollzeile), im Kommentar am Issue #229 und #235
- [ ] Build ohne Fehler; Unit-Suite, Meditation-UI-Klassen, Dienst-Suite, Prüfer-Suite, `Scripts/test-vertrag.sh` grün mit `Executed N tests`, N ≥ 1
- [ ] Tabelle „Angabe → Wirkungstest“ im Abschlusskommentar, ohne „fehlt“
- [ ] Rot-Protokolle vor der Umsetzung gesichert; benannt, was grün startete
- [ ] Vermerk AC-12 (Satz nicht auf dem Sperrbildschirm; „Stille bis Tippen“ abgewiesen) mit Beleg-Testnamen; Grenze D4 (Schlussgong) vermerkt
- [ ] `Tests/release/test-229-3-umfang.sh` grün (App-Code ≤ 250 Zeilen, ≤ 5 Dateien, Tabu ohne Diff)
- [ ] Durchlauf im Simulator mit dem ausgelieferten Stand, Belege im Issue (D12)
- [ ] Hauptstand eingearbeitet; PR-Text „Teil von #229“ (nicht „Closes #229“); #229 bleibt offen bis nach Schnitt 3 (AC-8)

## Nicht Teil

- Workout (#234), Gewohnheiten (#233), Erinnerungen (#238), Schnitt 0
- Neue Felder, neue Inhaltsarten, Änderung der Fassungsregeln, neue Anlege- oder Bearbeiten-Oberfläche, neues Design, neuer sichtbarer Text, Hinweis „von Claude“
- Änderungen an Tabu-Dateien; Messung echten Tons

## Seiteneffekte

- Keine neue Berechtigung (Info.plist), kein geänderter AppStorage-Schlüssel, keine Audio-Datei, keine neue Abhängigkeit, kein neuer sichtbarer Text.
- Neue unsichtbare Kennungen `atem.row.<name>.symbol` und `atem.row.<name>.infoText`; im DEBUG-Prüfelement `atem.session.liveStep` kommt das Klangprotokoll der Glocken hinzu (nur DEBUG).
- `liveActivityEndDate` entfällt samt Testzeilen. `timeString` im Widget entfällt als Doppelung. Sonst ändert sich das Verhalten der App nicht.

## Risiken

- **Mittel.** Wirkungstests können echte Fehler zeigen (`bell: {}` am Anfangsklang, flaches `display`); dann wächst der App-Code, bleibt aber weit unter 250 Zeilen; der Fund kommt mit Beleg in den Abschlusskommentar.
- **UI-Laufzeit und Simulator:** Suite wächst um 5 bis 10 Minuten; nur kurze Varianten, ein Neustart-Test; Sperrdatei prüfen, #238 teilt den Simulator, nie zwei Läufe zugleich.
- **Zeit-Textfunktion:** wächst sie über etwa 50 Zeilen, wird AC-S3-7 mit eigenem Issue im Epic #160 abgetrennt (vorher anlegen).
- **Grenze Klang (D4):** Schlussgong nur über Entscheidungsfunktion belegt, die Aufrufstelle ist im UI-Test nicht lesbar; Vermerk im Abschluss. Glocken laufen auf dem echten Weg.
- **Widget-Prozess** ist aus XCUITest nicht lesbar; belegt wird die gemeinsame reine Funktion, nicht das gerenderte Widget.
- **Hauptstand:** #233 ändert Gerüst-Dateien; mögliche Kollision in `Contracts/deliveries/vertrag/` und `lieferformat.md` beim Einarbeiten.
- **Ton:** UI-Läufe sind stumm; Mac nie selbst stumm schalten.

## Alternativen

- **Klang-Nachweis (gewählt: C + B nur für Glocken).** Alternative A: Protokoll-Naht mit Unit-Test (hoch, aber faktisch etwa 60 Zeilen, und der Ablauf hängt an der View; ein Unit-Test könnte ihn ohne Umbau nicht treiben). Alternative B allein: kein Beleg für den Schlussgong (Ansicht schließt). Alternative C allein: Aufrufstelle nicht belegt. Kippen würde die Wahl, wenn ein späterer Umbau den Ablauf aus `AtemView` in ein eigenes Modell zieht: dann wird A billig und die Grenze D4 entfällt; keine ADR kippt, nur die Rundengrenze dieses Schnitts.
- **Paare nur für s2, s4, s5, s11 (ohne die 10 `zusatz-…`).** Verworfen: die Kette wäre für die übrigen Rasterbeispiele offen (D2); Daten kosten keinen App-Code.
- **AC-9 bis AC-11 abtrennen.** Verworfen, solange die Zeit-Textfunktion klein bleibt (Entscheidung 5).
- **`endGong` an flacher Übung ablehnen statt wirken lassen.** Verworfen: die App wertet es heute (`AtemView.swift:1067`); Ablehnen wäre eine neue Regel ohne Nutzen.
- **Regel-Nulllinie:** alles deterministisch (Funktionen, Kennungen, Paare), kein Modell beteiligt.

## Changelog

- 2026-12-07: Initial spec created (Issue #235, Teil von #229, Epic #160, Schnitt 3 von 4: Wirkungsnachweis Meditation samt Sperrbildschirm S2, S4, S5, S11; AC-9 bis AC-12)
