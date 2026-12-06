---
entity_id: feature-212-meditation-satz
type: feature
created: 2026-12-06
updated: 2026-12-06
status: draft
workflow: feat-212-meditation-satz
issue: 212
epic: 160
parent: epic-160-inhaltsmodell-umbau
affected_files:
  - Meditationstimer iOS/Models/ClaudeDelivery.swift
  - Meditationstimer iOS/Tabs/AtemView.swift
  - Meditationstimer iOS/Models/ClaudeApply.swift
  - Meditationstimer iOS/Models/FlowSpec.swift
---

# S5/11 Meditation: Satz je Abschnitt und leise Glocke (#212)

**Von Claude lieferbar: ja.** Über das vorhandene Werkzeug `breath_create` (Fassung `hhhaven.delivery/2`): neues Feld `text` je Abschnitt (Stille und Atem), neues Feld `bell.soft` im Stille-Abschnitt, mehr als fünf Abschnitte (bis 30).

## Approval

- [ ] Approved

## Zusammenfassung

Claude kann jedem Abschnitt einer Meditation einen Satz mitgeben. Die App zeigt ihn während des Abschnitts unter dem Ring und ersetzt ihn beim Abschnittswechsel. Dazu gibt es eine leise Glocke (`bell.soft`) und mehr Abschnitte je Meditation (bis 30 statt 5), damit Körperreise (8), Metta (4), Muskelentspannung (12) und Leitsatz für den Tag (3) lieferbar sind. Ohne Satz sieht und klingt alles aus wie bisher.

## Purpose

Der Rahmen Meditation (ADR 0002) kennt „optional ein Satz je Abschnitt“. Heute lehnen Prüfer, App-Leser und Dienst `text` und `bell.soft` ab und begrenzen die Folge auf fünf Abschnitte; die Lieferprobe „Körperreise am Abend“ (`Contracts/deliveries/vertrag/s5-koerperreise-am-abend.json`, `deliverableToday: false`, 8 Abschnitte) ist deshalb nicht lieferbar. Der Schritt macht den Satz je Abschnitt, die leise Glocke und längere Folgen lieferbar (K1 bis K7).

## Source

- Kontext und Analyse (verbindlich, Abschnitt „Analysis“): `DOCS/context/feat-212-meditation-satz.md`
- Issue #212 mit AC-1 bis AC-9 und dem Kommentar „Entwurf freigegeben (PO, 2026-12-06)“ (verbindliche Freigabe; wörtliche Übernahme siehe „Entwurf und Wortlaut“). Die Nummerierung der Akzeptanzkriterien weicht vom Issue ab; Zuordnung: Issue AC-1 → AC-1; Issue AC-2 → AC-2 (UI-Wechsel) und AC-3 (Unit-Ablauf); Issue AC-3 → AC-6; Issue AC-4 → AC-4; Issue AC-5 → AC-7; Issue AC-6/AC-7 → AC-9; Issue AC-8 → AC-10; Issue AC-9 → AC-9 (abgeglichen 2026-12-06).
- Entwurfsseite: `DOCS/artifacts/feat-212-meditation-satz/entwurf.html`
- Entscheidung: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (K1 bis K7)
- Vertrag: `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`
- Vorlagen für Aufbau und Ton: `DOCS/specs/features/feature-211-meditation-stille-glocken.md` (S4), `DOCS/specs/features/feature-180-atem-abschnitte.md` (S2)

## Ziel vor Ticket

- **Bereich:** Meditation. **Baustein:** Abschnitt mit Titel und Satz, Glocke je Abschnitt.
- **Was die App schon kann:** Titel je Abschnitt und Anzeige „Abschnitt x von y · Titel“ (S4), Stille mit Glocken (S4), Einstiegstext nur in der offenen Meditation (G8, `@AppStorage("introText")`, 140 Zeichen Eingabegrenze), Glocke `takt`.
- **Echter Unterschied:** ein gelieferter Satz je Abschnitt, der im Ablauf wechselt; eine leise Glocke; mehr als fünf Abschnitte. Das ist eine Fähigkeit des Rahmens und deckt Körperreise, Metta, Muskelentspannung und Leitsatz ab, kein Einzelfall. Wird gebaut.

## Entwurf und Wortlaut (PO-Freigabe 2026-12-06)

Wörtlich aus dem Issue-Kommentar „Entwurf freigegeben (PO, 2026-12-06)“:

- **Gewählt:** Der Satz steht **unter dem Ring**. Die **Restzeit bleibt in der Ringmitte**. Die Abschnittszeile **„Abschnitt x von y · Titel“ bleibt darüber**.
- **Verworfen:** Satz in der Ringmitte (anstelle der Restzeit). Ebenfalls im Entwurf gezeigt und nicht gewählt: Satz über dem Ring.
- **Sichtbarer Text:** Der Satz ist der von Claude gelieferte Text, unverändert. Er hat nur dann einen Platz auf dem Bildschirm, wenn der Abschnitt einen `text` trägt; ohne `text` bleibt der Platz leer und der Bildschirm gleicht dem von S4 (AC-4).

**Neue feste sichtbare Texte (Titel, Knöpfe, Hinweise): keine.** Keine neuen Einträge in `Localizable.xcstrings`.

Anzeige: eigener Text mit Kennung `atem.session.sectionText`, mehrzeilig mittig, `minimumScaleFactor` für lange Sätze (bis 300 Zeichen). VoiceOver liest den Satz als eigenes Element beim Wechsel.

## Entscheidungen (aus der Analyse)

| Punkt | Entscheidung | Verworfen |
|---|---|---|
| Abschnittszahl | 1 bis 30 (= Ausrollgrenze), eine Zahl in Prüfer, App-Leser und Dienst | 16 |
| Ausrollgrenze, Gesamtdauer | bleiben: Runden × Abschnitte höchstens 30; Gesamtzeit höchstens 3600 s | – |
| `text` | in **allen** Abschnitten (Stille und Atem), 1 bis 300 Zeichen; nicht im Abschnitt „Halten bis Tippen“ (bleibt: nur `untilTap`) | nur Stille: zweite Regel für dasselbe Feld |
| Leise Glocke | `bell.soft: true` spielt `takt` mit reduziertem Lautstärkefaktor (Annahme A2: 0,35 × `AudioTestMode.volumeFactor()`) | eigene Klangdatei: Asset, Projektdatei, kein Gewinn |
| Körperreise-Beispiel | leise Glocke zu Beginn **jedes** Abschnitts (`bell: {atStart: true, soft: true}` an allen 8) | nur am ersten Abschnitt |
| Ort des Satzes | unter dem Ring (PO) | Ringmitte, über dem Ring |
| G8-Einstiegstext | unverändert, 140 Zeichen Eingabegrenze, kein neues Eingabefeld (K7) | Vereinheitlichung auf 300: Eingabe wäre nicht Teil der Lieferung |
| Editor | Grenze 5 Abschnitte bleibt; gelieferte Meditationen sind seit S4 nicht bearbeitbar (nur löschen) | Editor anheben: neue Oberfläche, K7 |

**Verworfene Alternativen**

- **Satz in der Ringmitte:** vom PO im Entwurf verworfen. Er würde die Restzeit verdrängen.
- **Satz als gesprochene Ansage statt Anzeige:** ADR 0002 verschiebt „die App liest den Satz vor“ ausdrücklich auf später (Abschnitt „Nicht Teil“). Würde sie kippen und braucht Sprachausgabe mit eigener Prüfung; nicht Teil von S5.
- **Eigene Klangdatei für die leise Glocke:** kein hörbarer Mehrwert gegenüber `takt` leiser, kostet Asset und Projektänderung.

## Vertragsschärfung (Fortschreibung von `lieferformat.md`)

Alle Regeln aus S2 und S4 gelten weiter, soweit hier nichts anderes steht.

| Ebene | Regel |
|---|---|
| `text` im Abschnitt | optional im Atem- und im Stille-Abschnitt, Text 1 bis 300 Zeichen; nicht im Abschnitt „Halten bis Tippen“ |
| `bell.soft` | Wahrheitswert, optional, nur im Stille-Abschnitt innerhalb von `bell`; fehlt = `false` (normale Lautstärke); wirkt auf die Glocke am Anfang und die Intervallglocken des Abschnitts |
| Folge | 1 bis 30 Abschnitte (bisher 1 bis 5); mindestens ein Abschnitt mit Atem oder Stille (S4) |
| ausgerollt | Runden der Folge × Abschnitte höchstens 30 (unverändert) |
| Gesamtzeit | höchstens 3600 s (unverändert) |
| Fassung | `hhhaven.delivery/2` (unverändert; `sections` löst `/2` schon aus) |
| In der App | Abschnitte mit `text` oder `bell.soft` werden immer als `sections` gespeichert |

**Fehlermeldungen.** Aufbau wie bisher „`<Feldpfad>`: `<Meldung>` Ausweg: `<Hinweis>`“. Nichts wird gespeichert. Festgelegte Fälle:

- `text` leer, `/items/0/sections/0/text`: bestehende Meldung `TEXT_EMPTY`.
- `text` über 300 Zeichen, `/items/0/sections/0/text`: bestehende Meldung `TEXT_TOO_LONG` (Grenze 300).
- `text` kein Text, `soft` kein Wahrheitswert: die bestehenden Typ-Meldungen mit Feldpfad (`/items/0/sections/0/text`, `/items/0/sections/0/bell/soft`).
- `text` im Abschnitt „Halten bis Tippen“: Meldung „Feld „text“ ist im Format nicht vorgesehen“ (Bestandsmeldung für unbekannte Felder), Ausweg wie bisher.
- `bell` (auch mit `soft`) in einem Atem-Abschnitt: unverändert die S4-Meldung „„bell“ gilt nur im Stille-Abschnitt.“
- 31 Abschnitte, `/items/0/sections`: „Die Folge hat 31 Abschnitte, erlaubt sind 1 bis 30. Ausweg: Kürze die Folge oder fasse Abschnitte zusammen.“ (Wortlaut der bestehenden Zählmeldung mit neuer Obergrenze.)
- Ein unbekanntes anderes Feld im Abschnitt (zum Beispiel `voice`) bleibt „nicht vorgesehen“.

## Scope

### Affected Files

App-Code (zählt zum Limit; 4 Dateien, geschätzt ca. 90 bis 130 Zeilen, Grenze 250):

| Datei | Change Type | Zweck | Zeilen (geschätzt) |
|---|---|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY | `ClaudeBreathSection` um `text`; `bell.soft` lesen; Abschnittsgrenze 1…30 (`readBreathSections`); Längenprüfung `text` 1…300; `text`/`soft` nicht mehr `cannotRead` | 25 |
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY | `BreathSection` um optionale `text` und `bellSoft` (Altbestand lesbar); `PhaseProgressView`: Satz unter dem Ring per `if let` (Kennung `atem.session.sectionText`), Restzeit und Abschnittszeile unverändert; `GongPlayer.play(named:)` mit Lautstärkefaktor-Parameter, leise Glocke an den Stellen Z. 596f und 981f (`takt`) | 55 |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY | `applyBreath`: `text` und `bellSoft` in die Abschnitte übernehmen; Abschnitte mit `text`/`soft` immer als `sections` | 15 |
| `Meditationstimer iOS/Models/FlowSpec.swift` | MODIFY (falls nötig) | Glocken-Schritt trägt das Merkmal „leise“, damit der Abspieler es ohne eigene Rechnung erkennt (Annahme A3: nur wenn die Unterscheidung nicht schon über den Abschnitt im Abspieler möglich ist) | 15 |

Neue Strings: keine. Kein Asset, keine Projektdatei-Änderung.

Prüfer, Dienst, Vertrag, Beispiele (zählen nicht zum Limit):

| Datei | Change Type | Zweck |
|---|---|---|
| `Contracts/validator/src/index.ts` (`checkBreathSection` Z. 216, `checkSilenceSection` Z. 231, Folgenprüfung Z. 267ff), `Contracts/validator/src/messages.ts` | MODIFY | `text` in Atem- und Stille-Abschnitt, `bell.soft`, Grenze 30 |
| `Contracts/schema/delivery-v1.schema.json` (`$defs/breath`) | MODIFY | dieselben Felder im Schema |
| `server/src/mcp.ts` (`BREATH_FIELDS` Z. 84–90, Feldtexte `breath_create` Z. 171 „bis zu fünf Abschnitten“) | MODIFY | Werkzeugbeschreibung nennt Satz je Abschnitt, leise Glocke, bis 30 Abschnitte |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`, `Meditationstimer iOS/CLAUDE.md` | MODIFY | siehe „Vertrag“; CLAUDE.md um Anzeige und leise Glocke ergänzen |
| `Contracts/deliveries/vertrag/s5-koerperreise-am-abend.json` | MODIFY | `deliverableToday: true`; `bell: {atStart, soft}` an allen 8 Abschnitten |
| `Contracts/deliveries/valid/` | CREATE | vollständige Lieferungen, siehe „Beispiele“ |
| `Contracts/deliveries/invalid/` | CREATE/MODIFY | siehe „Bewusst umgestellte Tests und Beispiele“ |
| `Scripts/test-vertrag.sh` (Z. 347–353), `server/test/vertrag.test.ts` (Z. 190–211) | MODIFY | `s5-koerperreise-am-abend.json` gilt als lieferbar |

## Beispiele

Alle gültigen Beispiele: `hhhaven.delivery/2`, `kind: breath`, eigene `itemId` (`claude.<name>`), `revision` 1, Symbol und Beschreibung, vollständige Lieferung (`delivery`/`description`/`expected`) wie bei S4.

| Datei (neu in `valid/`) | Inhalt | Dauer |
|---|---|---|
| `breath-koerperreise-am-abend.json` | Inhalt gleich dem `input` von `s5-koerperreise-am-abend.json`: 8 Stille-Abschnitte à 90 s mit Titel und Satz, Glocke am Anfang jedes Abschnitts leise, `endGong: false` | 720 s (12:00) |
| `breath-metta.json` | „Metta“: 4 Stille-Abschnitte (Sich selbst, Nahestehende, Fremde, alle Wesen) mit je einem Satz, Glocke am Anfang leise, Schlussgong | nach Festlegung durch Claude |
| `breath-muskelentspannung.json` | „Muskelentspannung“: 12 Abschnitte, je Körperteil „Anspannen“ (5 s) und „Lösen“ (20 s) mit Satz, leise Glocke am Anfang; 6 Körperteile | 150 s (2:30) |
| `breath-leitsatz-tag.json` | „Leitsatz für den Tag“: 3 Abschnitte mit je einem Satz, davon ein Atem-Abschnitt mit `text` (Beleg für `text` im Atem-Abschnitt) | nach Festlegung durch Claude |

Die Werte legt Claude fest; Raster und Lieferprobe stammen aus Issue #212. Annahme A4: Die Muskelentspannung hat 12 Abschnitte (6 Körperteile), mindestens 12 laut Analyse; die Zahl der Körperteile ist frei.

## Vertrag

- `DOCS/vertrag/lieferformat.md`, Tabelle Meditation: Zeile „Satz je Abschnitt“ von „nein“ auf „ja“ (`text`, `bell.soft`); Zeile „Abschnitt“: Grenze 1 bis 30. Neuer Block „Schärfung durch S5 (#212)“ unter dem S4-Block mit den Regeln oben und dem Satz „In der App: Der Satz steht unter dem Ring, die Restzeit bleibt in der Ringmitte; die leise Glocke ist `takt` mit reduzierter Lautstärke.“ Im S4-Block entfallen „`text` im Abschnitt: weiter nicht angenommen“ und „1 bis 5 Abschnitte“ (Verweis auf S5). Gemeinsamer Begriff `text`: „bis 300 Zeichen“ gilt jetzt auch im Abschnitt.
- `DOCS/vertrag/felder.json`: `text` (Abschnitt) und `soft` von S5 auf „heute lieferbar“.
- `Contracts/deliveries/vertrag/s5-koerperreise-am-abend.json`: `deliverableToday: true`.
- Prüfung: `Scripts/test-vertrag.sh`. Vor Auslieferung den Hauptstand einarbeiten (parallele Schritte schreiben am Vertrag).

## Bewusst umgestellte Tests und Beispiele

Diese Tests und Beispiele erwarten heute, dass `text`, `bell.soft` oder mehr als fünf Abschnitte abgelehnt werden. Sie werden **bewusst umgestellt** (Erwartung gedreht oder auf einen anderen, weiterhin unbekannten Fall verlegt), nicht gelöscht. Dies ist keine Umgehung der TDD-Regel: Die Umstellung gehört zum roten Stand von Phase 4.

| Datei (Zeilen laut Analyse) | Heute | Neu |
|---|---|---|
| `Contracts/validator/test/atem-abschnitte.test.ts` Z. 62, 150 | `text` bzw. sechs Abschnitte abgelehnt | `text` gültig; Ablehnung bei 31 Abschnitten und `text` über 300 |
| `Contracts/validator/test/meditation-stille.test.ts` Z. 103, 168, 189 | `text`, `soft` abgelehnt | beide gültig; Ablehnung für ein anderes unbekanntes Feld |
| `server/test/atem-abschnitte.test.ts` Z. 118, 126 | `text` bzw. sechs Abschnitte → `isError` | angenommen; 31 Abschnitte → `isError` |
| `server/test/meditation-stille.test.ts` Z. 140f | `text`/`soft` → `isError` | angenommen; anderes unbekanntes Feld → `isError` |
| `LeanHealthTimerTests/ClaudeMeditationSilenceTests.swift` Z. 136–150 | Leser lehnt `text`, `bell.soft` ab | Leser liest beide; lehnt `text` über 300, leer, 31 Abschnitte ab |
| `LeanHealthTimerTests/ClaudeBreathSectionsTests.swift` Z. 128–133 | Leser lehnt `text`/sechs Abschnitte ab | Leser liest; lehnt 31 Abschnitte ab |
| `Contracts/deliveries/invalid/breath-sections-six.json` | sechs Abschnitte, ungültig | **31 Abschnitte** (Datei umbenannt oder Inhalt auf `breath-sections-31`, Meldung „erlaubt sind 1 bis 30“) |
| `Contracts/deliveries/invalid/breath-bell-soft.json` | `soft` ungültig | anderes unbekanntes Feld in `bell` (Annahme A5: `volume`), Meldung „nicht vorgesehen“ |
| `Contracts/deliveries/invalid/breath-section-title.json` | prüft `text` als unbekannt | anderes unbekanntes Feld im Abschnitt (Annahme A5: `voice`) |
| `server/test/vertrag.test.ts` Z. 190–211, `Scripts/test-vertrag.sh` Z. 347–353 | Körperreise „noch nicht lieferbar“ | lieferbar, Beispiel in `valid/` |

Neue ungültige Beispiele: `invalid/breath-text-301.json`, `breath-text-empty.json`, `breath-soft-not-bool.json`, `breath-text-in-untiltap.json`.

## Expected Behavior

- **Input:** `breath_create` mit `sections` (Stille und/oder Atem), je Abschnitt optional `text`; im Stille-Abschnitt optional `bell.soft`; bzw. in der App eine Lieferung `kind: breath` mit diesen Feldern.
- **Output:** gespeicherte Atem-Vorlage (`AtemView.Preset`, `atemPresets`) mit `text`/`bellSoft` je Abschnitt; im Abspieler steht der Satz des laufenden Abschnitts unter dem Ring (`atem.session.sectionText`), beim Abschnittswechsel wird er ersetzt; leise Glocken klingen mit reduzierter Lautstärke; ohne Satz entfällt die Anzeige ersatzlos.
- **Side effects:** keine neuen Berechtigungen, keine Info.plist-/Entitlement-Änderung, keine neuen `@AppStorage`-Schlüssel, keine SwiftData-Migration. `atemPresets` bekommt nur optionale Felder; alte Einträge bleiben lesbar. Keine neuen Audiodateien. Watch, Widget, Live Activity unverändert (keine Abhängigkeit von `BreathSection`/`FlowSpec`).

## Acceptance Criteria

AC-1 bis AC-9 folgen Issue #212, geschärft durch die Analyse (Annahme A1); jedes Kriterium ist ein automatischer Test. UI-Tests prüfen nie festen deutschen Text (CI läuft englisch), sondern Kennungen oder die gelieferten Sätze (Wert aus der Beispieldatei).

- **AC-1 (Lieferprobe, erster roter Test):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = `Contracts/deliveries/valid/breath-koerperreise-am-abend.json` WHEN der UI-Test die Meditation in der Liste startet, ohne etwas einzustellen THEN zeigt der Abspieler den Satz des ersten Abschnitts (Wert gleich `sections[0].text` der Datei) in `atem.session.sectionText`, die Restzeit in `atem.session.remaining` zwischen 1:00 und 1:30, und die Abschnittszeile `atem.session.sectionLabel` zeigt Abschnitt 1 von 8; nach „Beenden“ ist die Liste wieder sichtbar. Geprüft wird nur der erste 90-s-Abschnitt. Heute rot: der Leser verwirft die Lieferung.
- **AC-2 (Wechsel des Satzes):** GIVEN `breath-muskelentspannung.json` (Abschnitte à 5 s und 20 s) WHEN der UI-Test startet und wartet THEN ersetzt der Satz des zweiten Abschnitts nach etwa 5 s den des ersten (Vergleich mit `sections[0].text` und `sections[1].text` der Datei, Frist 5 s + 15 s) und die Abschnittszeile zählt auf Abschnitt 2 von 12; nach weiteren etwa 20 s ersetzt der Satz des dritten Abschnitts (`sections[2].text`) den des zweiten (Abschnitt 3 von 12).
- **AC-3 (Ablauf, Glocke je Abschnitt, Unit):** GIVEN die Vorlage aus `breath-koerperreise-am-abend.json` WHEN `FlowSpec(preset)` gebildet wird THEN hat der Ablauf 8 Stille-Stücke zu je 90 s (Summe 720 s), vor jedem eine Glocke (8 Glocken, alle als „leise“ gekennzeichnet bzw. mit `bellSoft`) und keinen Schlussgong; die Reihenfolge der Sätze entspricht der Datei.
- **AC-4 (Ohne Satz unverändert, Bestand):** GIVEN eine Meditation ohne `text` (z. B. `breath-zazen-25.json`, `breath-stille-kurz.json`) und bestehende Atemübungen WHEN sie gestartet werden THEN existiert `atem.session.sectionText` nicht, Restzeit, Abschnittszeile, Glockenpunkte und Zeiten sind wie in S4 bzw. S2; ein in `atemPresets` gespeichertes Altformat ohne `text`/`bellSoft` wird unverändert gelesen. Bestehende Suiten bleiben grün: `MeditationLieferungUITests`, `AtemSectionsUITests`, `AtemKreisUITests`, `AtemLieferungUITests`, `IntervalBellsUITests`, `BackgroundMeditationUITests`, `IntroTextUITests`, `MeditationStilleFlowTests`, `ClaudeDeliveryDecodingTests`, `FlowSpecBridgeTests`.
- **AC-5 (leise Glocke, Unit):** GIVEN eine leise und eine normale Glocke WHEN die Lautstärke für das Abspielen berechnet wird THEN ist der Faktor der leisen Glocke kleiner als der der normalen und größer als 0 (Sollwert nach A2: 0,35 × `AudioTestMode.volumeFactor()`); beide spielen den Klang `takt`. „Leise“ wird nicht im UI-Test geprüft (nicht hörbar prüfbar).
- **AC-6 (Raster, App-Leser und Prüfer):** GIVEN die vier gültigen Beispiele (Körperreise 8, Metta 4, Muskelentspannung 12, Leitsatz 3 Abschnitte) WHEN Prüfer und App-Leser sie lesen THEN bestehen alle; `text` in Atem- und Stille-Abschnitt wird übernommen; Dauer und Zahl der Abschnitte entsprechen der Datei. GIVEN dieselbe App-Fassung WHEN der UI-Test „Metta“ und „Leitsatz für den Tag“ einspeist und startet THEN zeigt `atem.session.sectionText` jeweils genau `sections[0].text` der Datei (Muskelentspannung siehe AC-2).
- **AC-7 (Dienst, K1):** GIVEN das `input` von `s5-koerperreise-am-abend.json` WHEN ein Test in `server/test/` es an `breath_create` gibt THEN nimmt das Werkzeug es an (`state: waiting`, Umschlag `/2`), und der gespeicherte Eintrag gleicht `valid/breath-koerperreise-am-abend.json` (ohne Kennungen, Zeitstempel). GIVEN 31 Abschnitte oder `text` über 300 Zeichen oder `text` nur aus Leerzeichen WHEN sie an `breath_create` gehen THEN antwortet der Dienst mit `isError` (Code `TEXT_TOO_LONG` bzw. `TEXT_EMPTY` für den Satz), Feldpfad, Meldung und „Ausweg:“, nichts wird gespeichert. Dieselbe Datei `valid/breath-koerperreise-am-abend.json` liest ein Unit-Test der App ohne Fehler (AC-6). Die Werkzeugbeschreibung nennt nicht mehr „bis zu fünf Abschnitten“.
- **AC-8 (Grenzen, Prüfer):** GIVEN die Grenzwerte WHEN der Prüfer sie liest THEN gilt: `text` mit 1 und 300 Zeichen gültig, leer und 301 ungültig; 30 Abschnitte gültig (innerhalb Gesamtzeit), 31 ungültig; Gesamtzeit 3600 s gültig, 3601 ungültig; `soft` Wahrheitswert gültig, anderer Typ ungültig; `bell.soft` im Atem-Abschnitt ungültig.
- **AC-9 (Bestand G8 und Abschluss):** GIVEN die offene Meditation WHEN der Einstiegstext eingegeben wird THEN gilt weiter die Grenze von 140 Zeichen (`IntroText.maxLength`), es gibt kein neues Eingabefeld, und der Editor für Atemübungen bleibt bei höchstens 5 Abschnitten. `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` grün; Unit-Suite und UI-Tests dieses Schritts grün, jedes Protokoll mit `Executed N tests`, N ≥ 1; höchstens 250 Zeilen App-Code (Tests, `Contracts/`, `server/` zählen nicht).
- **AC-10 (Löschen, K2):** GIVEN „Körperreise am Abend“ ist geliefert WHEN der UI-Test sie über das Menü „…“ der Zeile mit „Löschen“ entfernt (Weg aus S3, #210) THEN ist sie aus der Liste „Meditationen“ verschwunden. Test `MeditationSatzUITests/testKoerperreiseLaesstSichLoeschen` (Knopf über Kennung bzw. Lokalisierung, nicht über festen deutschen Text).

## Test Plan

Reihenfolge: **Lieferprobe zuerst** (Projektregel). Der erste rote Test ist die Lieferung „Körperreise am Abend“ aus `Contracts/deliveries/valid/` per `uitest-claude-apply`. Alle Tests entstehen vor der Umsetzung (TDD, rot); der Bestandsschutz ist vorher grün. UI-Tests nur über `./Scripts/run-uitests.sh Klasse/Methode`, ein Lauf zählt nur mit `Executed N tests`, N ≥ 1; vor jedem UI-Lauf Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen. UI-Tests nutzen `uitest-claude-apply`, je Lauf eine eigene `deliveryId`, Rückzug im Teardown (Muster `AtemLieferungUITests`, `MeditationLieferungUITests`) und `HealthSheetHelper`. Texte werden aus der Beispieldatei gelesen, nie als deutsche Literale geprüft. Wartezeiten sind echte Zeit mit eigener Frist je Abschnitt (Abschnittszeit + 20 s), nie fester `sleep`.

- [ ] **1. Lieferprobe** (AC-1), `MeditationSatzUITests/testLieferprobeKoerperreiseZeigtSatzUnterDemRing` in `LeanHealthTimerUITests/MeditationSatzUITests.swift` (neu, Annahme A6): nur der erste Abschnitt, kein Warten auf 90 s. Erster roter Test.
- [ ] **2. Wechsel** (AC-2), `MeditationSatzUITests/testMuskelentspannungWechseltSatzNachFuenfSekunden`.
- [ ] **3. Ohne Satz** (AC-4), `MeditationSatzUITests/testMeditationOhneTextHatKeineSatzAnzeige` (Zazen 25: `atem.session.sectionText` fehlt) und Bestandsläufe unverändert.
- [ ] **4. Unit: Ablauf und Glocke** (AC-3, AC-5), `LeanHealthTimerTests/MeditationSatzFlowTests.swift` (neu): `testKoerperreiseAchtStueckeUndAchtLeiseGlocken`, `testKeinSchlussgongBeiEndGongFalse`, `testLeiseGlockeHatKleinerenLautstaerkefaktor`, `testAlteVorlageOhneTextUnveraendert`.
- [ ] **5. Unit: Leser und Übernahme** (AC-6, AC-8), `ClaudeMeditationSilenceTests` und `ClaudeBreathSectionsTests` (umgestellt, siehe Liste) plus neu `ClaudeMeditationSatzTests`: liest alle vier Beispiele; `text` im Atem- und Stille-Abschnitt übernommen; `bell.soft` übernommen; 30 Abschnitte gelesen, 31 abgelehnt; `text` 300 gelesen, 301 und leer abgelehnt.
- [ ] **6. Dienst** (AC-7), `server/test/meditation-satz.test.ts` (neu, Muster `meditation-stille.test.ts`) und die umgestellten `atem-abschnitte.test.ts`, `meditation-stille.test.ts`: Annahme Körperreise mit `/2`, Gleichheit mit `valid/breath-koerperreise-am-abend.json`; 31 Abschnitte und `text` über 300 `isError` mit Pfad, Meldung, „Ausweg:“, nichts gespeichert; Werkzeugbeschreibung ohne „fünf Abschnitten“.
- [ ] **7. Prüfer** (AC-6, AC-8), Tests in `Contracts/validator` (umgestellt und neu): vier neue gültige und die neuen ungültigen Beispiele; Grenzwerte aus AC-8.
- [ ] **8. Vertrag** (AC-9): `server/test/vertrag.test.ts` und `Scripts/test-vertrag.sh` mit `deliverableToday: true` für `s5-koerperreise-am-abend.json`, Exit 0.
- [ ] **9. Bestand G8 und Editor** (AC-9): `IntroTextUITests` und die Editor-Tests `AtemSectionsUITests/test_AC10_hoechstensFuenfAbschnitte` und `AtemSectionsUITests/test_AC12_163_hoechstensFuenfAbschnitteMitHalten` unverändert grün (Eingabegrenze 140, Editor 5).
- [ ] **9b. Raster in der Sitzung und Löschen** (AC-6, AC-10), `MeditationSatzUITests/testMettaUndLeitsatzZeigenErstenSatz`, `MeditationSatzUITests/testKoerperreiseLaesstSichLoeschen`.
- [ ] **10. Abschluss** (AC-9): Unit-Suite und UI-Tests grün mit `Executed N tests` (N ≥ 1); Zeilenzählung App-Code höchstens 250.

Zum roten Stand: Tests 1 bis 8 sind vor der Umsetzung rot (die umgestellten Altfälle zusätzlich), Tests 3 (Gegenprobe) und 9 sind Bestandsschutz und grün.

## Nicht im Umfang

- Vorlesen des Satzes (Sprachausgabe), siehe ADR 0002 „Nicht Teil“.
- Neue Eingabefelder und Bearbeiten-Oberfläche für gelieferte Meditationen (K7); Anhebung der Editor-Grenze 5.
- Änderung am G8-Einstiegstext (140 Zeichen) oder an der offenen Meditation; an der Logik von `IntervalBells` (Zeitpunkte) ändert sich nichts, durchgereicht wird nur der Lautstärkefaktor für `bell.soft`.
- Sperrbildschirm, Hintergrund und Live Activity für lange Stille (S11, #202); Erinnerung an eine Meditation (S10).
- Eigene Klangdatei für die leise Glocke.
- Kein Hinweis „von Claude“ in der App; keine Änderung an Watch oder Widget.

## Annahmen (markiert)

- **A1:** erledigt — Akzeptanzkriterien gegen Issue #212 und Freigabe-Kommentar abgeglichen (2026-12-06); Raster in der Sitzung, 20-s-Wechsel, Fehlercodes und Löschen (AC-10) ergänzt.
- **A2:** Lautstärkefaktor der leisen Glocke 0,35 × `AudioTestMode.volumeFactor()` (Wert aus der Analyse „z. B. 0,35“); Test prüft das Verhältnis, nicht die Zahl allein.
- **A3:** `FlowSpec.swift` wird nur geändert, wenn der Abspieler „leise“ nicht schon aus dem Abschnitt kennt; sonst entfällt die Datei (dann 3 App-Dateien).
- **A4:** Muskelentspannung hat 12 Abschnitte (6 Körperteile, 5 s und 20 s); Dauer von Metta und Leitsatz legt Claude fest.
- **A5:** Ersatz-Unbekanntfelder für die umgestellten ungültigen Beispiele: `volume` in `bell`, `voice` im Abschnitt.
- **A6:** Die neuen UI-Tests liegen in einer neuen Datei `MeditationSatzUITests.swift` (kein App-Code, zählt nicht).

## Dependencies

| Richtung | Issue | Art |
|---|---|---|
| Vorgänger | S4 #211 (gemergt 2026-12-06), S2 #180, G8 #168 | gemergt |
| Nachfolger | S10 | Erinnerung an eine Meditation |
| Nachfolger | S11 #202 | Sperrbildschirm für jede Meditation |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002

Keine neue ADR. S5 erweitert das bestehende Speichermodell um optionale Felder und folgt ADR 0002 (Meditation = `breath_create` mit `sections`, Satz je Abschnitt als Baustein des Rahmens). „Satz als Ansage“ bleibt ausdrücklich außerhalb.

## Definition of Done

- [ ] Alle Tests aus dem Test Plan grün, mit `Executed N tests` (N ≥ 1); Bestandssuiten unverändert grün
- [ ] Dienst-Tests grün, `Scripts/test-vertrag.sh` Exit 0
- [ ] App-Code höchstens vier Dateien und höchstens 250 Zeilen
- [ ] App im Simulator gestartet, „Körperreise am Abend“ per Lieferung eingespielt, gestartet, Satz unter dem Ring sichtbar; „Muskelentspannung“ bis zum Wechsel durchgespielt (registrierter Durchlauf)
- [ ] `lieferformat.md` und `felder.json` im selben Änderungssatz fortgeschrieben, Hauptstand eingearbeitet; `Meditationstimer iOS/CLAUDE.md` ergänzt
- [ ] Issue #212 mit Beleg aktualisiert und geschlossen

## Changelog

- 2026-12-06: Initial spec created (Workflow feat-212-meditation-satz, Issue #212)
