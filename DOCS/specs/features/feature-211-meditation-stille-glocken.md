---
entity_id: feature-211-meditation-stille-glocken
type: feature
created: 2026-12-06
updated: 2026-12-06
status: draft
workflow: feat-211-meditation-s4
issue: 211
epic: 160
parent: epic-160-inhaltsmodell-umbau
affected_files:
  - Meditationstimer iOS/Tabs/AtemView.swift
  - Meditationstimer iOS/Models/FlowSpec.swift
  - Meditationstimer iOS/Models/ClaudeDelivery.swift
  - Meditationstimer iOS/Models/ClaudeApply.swift
  - Meditationstimer iOS/Localizable.xcstrings
---

# S4/11 Meditation: benannte Meditation mit Stille und Glocken, Liste „Meditationen“ (#211)

**Von Claude lieferbar: ja.** Über `breath_create` mit `sections` (Fassung `hhhaven.delivery/2`), neue Abschnittsart `type: "silence"`.

## Approval

- [ ] Approved

## Zusammenfassung

Claude beschreibt eine benannte Meditation als Folge von bis zu fünf Abschnitten. Ein Abschnitt ist Stille (mit Dauer und Glocken) oder Atem (wie seit S2). Jeder Abschnitt darf einen Titel tragen, die Meditation einen Schlussgong oder keinen. Die App liest die Beschreibung, speichert sie als Atem-Vorlage und spielt sie ohne Zutun im bestehenden Atem-Abspieler ab: „Abschnitt x von y · <Titel>“, Restzeit des Abschnitts in der Ringmitte, Glocken als Punkte auf dem inneren Ring. Die Liste im Reiter Meditation heißt künftig „Meditationen“. Gelieferte Meditationen mit Stille lassen sich löschen, nicht bearbeiten. Bestehende Atemübungen und die offene Meditation bleiben unverändert.

## Purpose

Der Rahmen Meditation (ADR 0002) besteht aus einer Folge von Abschnitten mit Stille oder Atem, Ende nach Zeit und Glocken. Stille, Glocken je Abschnitt und ein wählbarer Schlussgong sind heute nicht lieferbar: Prüfer und App-Leser verlangen mindestens einen Atem-Abschnitt und kennen weder `type`, `seconds`, `bell` noch `endGong`. Ohne diesen Schritt kann Claude weder „Zazen 25“ noch eine Gehmeditation oder eine Einschlaf-Stille liefern. Der Schritt macht die Bausteine Stille, Ende nach Zeit, Glocken und Abschnittstitel lieferbar (K1 bis K7).

## Source

- Kontext und Analyse (verbindlich, Abschnitt „Analysis“, Variante A): `DOCS/context/feat-211-meditation-s4.md`
- Issue #211 mit AC-1 bis AC-9 und den Kommentaren „Entwurf“ und „PO-Freigabe 2026-12-06“ (wörtliche Texte); diese Spec stützt sich auf den Freigabe-Kommentar.
- Entwurfsseite: `DOCS/artifacts/feat-211-meditation-s4/entwurf.html` (gewählt: Zeile „2 Abschnitte · 27:00 min“, Ringmitte mit Restzeit und Glockenpunkten, ohne Titel „· Stille“; verworfen: Zeile mit Abschnittsnamen, ruhige Mitte nur mit Glockensymbol, nur „Abschnitt 1 von 2“)
- Entscheidung: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (K1 bis K7, Nachtrag Meditation = `breath_create` mit `sections`)
- Vertrag: `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`, Lieferprobe `Contracts/deliveries/vertrag/s4-zazen-25.json`
- Vorlage (Aufbau, Meldungsstil, Testplan): `DOCS/specs/features/feature-180-atem-abschnitte.md`

## Ziel vor Ticket

- **Bereich:** Meditation. **Baustein:** Folge von Abschnitten mit Stille oder Atem, Ende nach Zeit, Glocken, Schlussgong.
- **Was die App schon kann:** Atem-Abschnitte von Claude (S2, #180), Intervallglocken nur in der offenen Meditation (G7, `IntervalBells`), Löschen gelieferter Einträge (S3, #210), Abschnittsanzeige im Atem-Abspieler (nur bei mehr als einem Abschnitt, mit dem Atemmuster).
- **Echter Unterschied:** Stille als Abschnittsart mit Glocken je Abschnitt, Schlussgong wählbar, Titel je Abschnitt, eine gemeinsame Liste „Meditationen“. Das ist eine Fähigkeit des Rahmens und deckt Zazen, Gehmeditation, Sitzen mit Ausklang, Einschlafen und Mischformen mit Atem ab. Kein Einzelfall: wird gebaut.

## Entscheidung: Variante A (Atem-Vorlage erweitern, Stille im Ablauf ausrollen)

| | A: `BreathSection`/`Preset` um optionale Felder erweitern (gewählt) | A': wie A, `title` nur bei Stille | B: eigenes Meditationsmodell und eigener Speicher |
|---|---|---|---|
| App-Zeilen (Schätzung) | ca. 120 | ca. 115 | 350 und mehr |
| App-Dateien | 4 Swift + Strings | 4 Swift + Strings | 8 und mehr |
| Löschen, Erinnerungen | wie Atemübung, unverändert | wie A | neu zu verdrahten |
| Risiko | mittel (Abspieler wird vom Bestand genutzt, AC-7 sichert) | wie A, aber Prüfer/Leser asymmetrisch | hoch, sprengt die Grenze |

**Verworfen:** A' (zwei Regeln für dasselbe Feld, ohne Ersparnis), B (über 250 Zeilen, Löschen und Erinnerungsziele müssten neu gebaut werden). B würde erst nötig, wenn Meditationen andere Eigenschaften als Atemübungen bekämen (eigene Statistik, eigener Health-Typ); das steht in keinem Schritt des Epics.

**Zuschnitt mit S5:** `title` je Abschnitt wird von S5 nach S4 vorgezogen, weil die freigegebene Anzeige „Abschnitt x von y · <Titel>“ ihn braucht. `text` (Satz je Abschnitt) und `bell.soft` bleiben bei S5 und werden in S4 abgelehnt.

## Vertragsschärfung (Fortschreibung von `lieferformat.md`)

Geprüft im Prüfer (`Contracts/validator`), im Schema und im App-Leser. Alle Regeln aus S2 gelten weiter, soweit hier nichts anderes steht.

| Ebene | Regel |
|---|---|
| Abschnittsart | `type` optional: `breath` (Standard, wenn das Feld fehlt) oder `silence`; andere Werte sind ein Fehler |
| Stille-Abschnitt | `type: "silence"`, `seconds` 1 bis 3600 (Pflicht), `bell` (optional), `title` (optional); keine Atemzeiten, kein `rounds`, kein `untilTap` |
| `bell` | Objekt, optional, nur im Stille-Abschnitt; `atStart` Wahrheitswert (optional, fehlt = `false`), `everyMinutes` 1 bis 60 (optional, fehlt = keine Intervallglocke); andere Felder (auch `soft`) sind unbekannt; leeres Objekt erlaubt (keine Glocke) |
| Intervallglocken | bei `everyMinutes` = m klingt die Glocke nach m, 2m, … Minuten ab Abschnittsbeginn, solange die Zeit kleiner als `seconds` ist; eine Glocke genau am Abschnittsende entfällt (dort klingt die Glocke des nächsten Abschnitts oder der Schlussgong) |
| `title` | optional im Atem- und im Stille-Abschnitt, Text 1 bis 40 Zeichen; nicht im Abschnitt „Halten bis Tippen“ (bleibt: nur `untilTap`) |
| `text` im Abschnitt | weiter nicht angenommen (S5) |
| `endGong` | Wahrheitswert an der Meditation, optional, fehlt = `true`; erlaubt mit und ohne `sections` |
| Folge | 1 bis 5 Abschnitte; **mindestens ein Abschnitt mit Atem oder Stille** (eine Folge nur aus „Halten bis Tippen“ bleibt ein Fehler) |
| ausgerollt | Runden der Folge × Abschnitte höchstens 30 (unverändert; Glocken zählen nicht als Abschnitt) |
| Gesamtzeit | höchstens 3600 s; Stille-Abschnitt zählt `seconds`, Atem-Abschnitt wie S2, Halten bis Tippen 0; Summe mal Runden der Folge |
| Fassung | `hhhaven.delivery/2`, sobald `sections`, `display` oder `endGong` vorkommt (`endGong` neu in `V2_FIELDS`, damit eine flache Atemübung mit `endGong: false` nie an eine App geht, die nur `/1` kennt) |
| In der App | Stille-Abschnitte werden immer als `sections` gespeichert (auch ein einzelner); ein einzelner Atem-Abschnitt ohne Titel bei Folgerunde 1 bleibt flach (S2) |

**Fehlermeldungen.** Aufbau wie bisher „`<Feldpfad>`: `<Meldung>` Ausweg: `<Hinweis>`“, Pfad nach `ptr()`. Nichts wird gespeichert. Festgelegte Fälle:

- Meditation ohne Abschnitt (`sections: []`), `/items/0/sections`: „Die Folge hat 0 Abschnitte, erlaubt sind 1 bis 5. Ausweg: Füge mindestens einen Abschnitt mit Stille oder Atem hinzu.“
- kein Abschnitt mit Atem oder Stille, `/items/0/sections` (ersetzt die S2-Meldung „keinen Atem-Abschnitt“): „Die Folge hat keinen Abschnitt mit Atem oder Stille. Ausweg: Füge einen Abschnitt mit „inhaleSeconds“ und „exhaleSeconds“ oder mit „type“: „silence“ und „seconds“ hinzu.“
- `type` mit anderem Wert, `/items/0/sections/0/type`: „„type“ darf nur „breath“ oder „silence“ sein. Ausweg: Lass das Feld weg (Atem) oder setze „silence“.“
- Stille-Abschnitt mit Atemzeiten oder `rounds`/`untilTap`, `/items/0/sections/0`: „Ein Stille-Abschnitt hat keine Atemzeiten („inhaleSeconds“). Ausweg: Lass die Atemzeiten weg oder setze „type“: „breath“.“ (Feldname nach dem ersten gefundenen Feld.)
- `bell` oder `seconds` in einem Atem-Abschnitt, `/items/0/sections/0/bell`: „„bell“ gilt nur im Stille-Abschnitt. Ausweg: Setze „type“: „silence“ oder lass „bell“ weg.“ (gleich für `seconds`)
- Stille ohne `seconds`, `seconds` außerhalb 1 bis 3600, `everyMinutes` außerhalb 1 bis 60, `atStart`/`endGong` kein Wahrheitswert, `title` leer oder über 40 Zeichen: die bestehenden Meldungen für Pflichtfeld, Bereich, Typ und Länge mit dem Feldpfad (`/items/0/sections/0/seconds`, `/items/0/sections/0/bell/everyMinutes`, `/items/0/endGong`, `/items/0/sections/0/title`).
- unbekanntes Feld, zum Beispiel `text` im Abschnitt (`/items/0/sections/0/text`) oder `soft` in `bell` (`/items/0/sections/0/bell/soft`): Bestandsmeldung „Feld „text“ ist im Format nicht vorgesehen“, Ausweg wie bisher.
- Gesamtzeit über 3600 s: die bestehende Meldung `M.total(base, total, 3600)` mit Pfad `/items/0`, Zeit nach der Rechnung oben.

## Scope

### Affected Files

App-Code (zählt zum Limit, 4 Swift-Dateien plus Strings, geschätzt ca. 120 Zeilen, Grenze 250):

| Datei | Change Type | Zweck | Zeilen (geschätzt) |
|---|---|---|---|
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY | `BreathSection`: optionale `silenceSeconds`, `bellAtStart`, `bellEveryMinutes`, `title`; `Preset.endGong` (optional); Gesamtdauer zählt Stille; Zeilentext bei Stille „%d Abschnitte · <Dauer> min“; Abschnittsanzeige mit Titel bzw. „Stille“ (auch bei einem Stille-Abschnitt); Klang: Glocke „takt“, Stille ohne Ton, Endgong „gong-ende“ nur bei `endGong != false`; Restzeit in der Ringmitte und Glockenpunkte bei Stille, keine Zeile „Runde“ bei Stille; Menü bei Vorlagen mit Stille nur „Löschen“ | 55 |
| `Meditationstimer iOS/Models/FlowSpec.swift` | MODIFY | Stille-Abschnitt → [Glocke bei `atStart`] + Stille-Stücke + Glocken-Schritte (Dauer 0) über `IntervalBells.offsets`; Schlussgong nach `endGong` | 20 |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY | Lesemodell `type`, `seconds`, `bell {atStart, everyMinutes}`, `title`, `endGong`; Bereichsprüfung; Regel „mindestens ein Abschnitt mit Atem oder Stille“; `text`/`soft` → `cannotRead` | 30 |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY | `applyBreath`: Stille-Abschnitte und Titel übernehmen, `endGong` setzen, Stille immer als `sections` | 15 |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | „Breathing Exercises“: de „Meditationen“, en „Meditations“; neue Schlüssel „Silence“ (de „Stille“, en „Silence“) und „%lld sections · %@ min“ (de „%lld Abschnitte · %@ min“, en „%lld sections · %@ min“); Schlüssel „Atemübungen“ in `Views/ReminderTargetPicker.swift` bleibt unverändert | kein Swift |

Prüfer, Schema, Dienst, Vertrag und Beispiele (zählen nicht zum Limit):

| Datei | Change Type | Zweck |
|---|---|---|
| `Contracts/validator/src/index.ts` (`checkBreathSection`, `checkSections`, `checkBreath`), `Contracts/validator/src/messages.ts` | MODIFY | Stille-Abschnitt, `bell`, `title`, `endGong`, gelockerte Regel, Gesamtzeit; Meldungen oben |
| `Contracts/schema/delivery-v1.schema.json` (`$defs/breath`) | MODIFY | dieselben Felder im Schema (Bauplan `forms`) |
| `server/src/write-tools.ts` (`V2_FIELDS` + `endGong`), `server/src/mcp.ts` (`BREATH_FIELDS`, Feldtexte `breath_create`) | MODIFY | Fassung `/2`; Werkzeugbeschreibung nennt Stille, Glocken, Titel, Schlussgong |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json` | MODIFY | siehe „Vertrag“ |
| `Contracts/deliveries/vertrag/s4-zazen-25.json` | MODIFY | `deliverableToday: true` |
| `Contracts/deliveries/valid/breath-zazen-25.json`, `breath-gehmeditation.json`, `breath-sitzen-ausklang.json`, `breath-einschlafen-still.json`, `breath-stille-kurz.json` | CREATE | vollständige Lieferungen (`delivery`/`description`/`expected`, `/2`), siehe „Beispiele“ |
| `Contracts/deliveries/invalid/breath-sections-empty.json`, `breath-silence-with-inhale.json`, `breath-silence-seconds-missing.json`, `breath-silence-seconds-3601.json`, `breath-bell-every-61.json`, `breath-bell-soft.json`, `breath-bell-in-breath-section.json`, `breath-type-unknown.json`, `breath-title-41.json`, `breath-endgong-not-bool.json` | CREATE | je ein Fehlerfall oben |
| `Contracts/deliveries/invalid/breath-section-title.json` | MODIFY | Fall auf `text` umstellen (`/items/0/sections/0/text`, „Feld „text“ ist im Format nicht vorgesehen“), Beschreibung „folgt mit S5“ |
| `Contracts/deliveries/invalid/breath-no-breath-section.json` | MODIFY | `reason`/`remedy` auf die neue Meldung „keinen Abschnitt mit Atem oder Stille“ |

Tests (zählen nicht zum Limit, werden voll geprüft): siehe „Test Plan“.

## Beispiele

Alle gültigen Beispiele: `hhhaven.delivery/2`, `kind: breath`, eigene `itemId` (`claude.<name>`), `revision` 1, Symbol und Beschreibung.

| Datei | Inhalt | Dauer |
|---|---|---|
| `valid/breath-zazen-25.json` | Inhalt gleich dem `input` von `s4-zazen-25.json`: „Sitzen“ Stille 1500 s, Glocke am Anfang und alle 5 min; „Ausklang“ Stille 120 s, Glocke am Anfang; `endGong: true` | 1620 s (27:00) |
| `valid/breath-gehmeditation.json` | „Gehmeditation“: „Sitzen“ 600 s, „Gehen“ 600 s, „Sitzen“ 600 s, je Stille mit Glocke am Anfang (Glocke zum Wechsel); Schlussgong | 1800 s |
| `valid/breath-sitzen-ausklang.json` | „20 Minuten sitzen mit Ausklang“: „Ankommen“ Atem 4-0-6 × 10; „Sitzen“ Stille 1200 s, Glocke am Anfang und alle 10 min; „Ausklang“ Stille 120 s, Glocke am Anfang; Schlussgong | 1420 s |
| `valid/breath-einschlafen-still.json` | „Einschlafen“: ein Stille-Abschnitt 900 s ohne Titel, Glocke am Anfang; `endGong: false` | 900 s |
| `valid/breath-stille-kurz.json` | Testvorlage „Kurze Stille“: „Sitzen“ Stille 70 s, Glocke am Anfang und jede Minute; „Ausklang“ Stille 10 s; Schlussgong. Nur für den Durchlauf im UI-Test (echte Zeit) | 80 s |

Die Werte legt Claude fest. Die drei Raster-Beispiele und die Lieferprobe stammen aus Issue #211.

## Vertrag

- `DOCS/vertrag/lieferformat.md`, Tabelle Meditation: Zeilen „Stille“, „Ende nach Zeit“, „Glocken“ werden in „heute lieferbar“ zu „ja“; in der Zeile „Glocken“ entfällt `soft` (wandert zu S5 in die Zeile „Satz je Abschnitt“). `title` wandert aus „Satz je Abschnitt“ (S5) in die Zeile „Abschnitt“ (S4, ja); „Satz je Abschnitt“ behält `text` und nimmt `bell.soft` auf.
- Neuer Block „Schärfung durch S4 (#211)“ unter dem S2-Block mit den Regeln der Tabelle oben, der Fassung und dem Satz „In der App: Stille wird im Ablauf zu Glocke am Anfang, Stille-Stücken und Glocken-Schritten ausgerollt; die Liste heißt „Meditationen“.“ Im S2-Block wird „mindestens ein Atem-Abschnitt“ durch Verweis auf S4 ersetzt und die Zeile „`title` je Abschnitt: in S2 nicht angenommen“ durch „seit S4 angenommen“.
- Regel 1 (Fassung) nennt zusätzlich „seit S4: `endGong`“.
- `DOCS/vertrag/felder.json`: `bell`, `atStart`, `everyMinutes`, `endGong` bleiben S4; `seconds` behält seinen Eintrag; `title` bleibt `bestand` (der Feldname existiert schon), `soft` und `text` bleiben S5. Prüfung: `Scripts/test-vertrag.sh`.
- Vor Auslieferung den Hauptstand einarbeiten (parallele Schritte schreiben am Vertrag).

## Sichtbarer neuer Text

Wortlaut nach dem Freigabe-Kommentar im Issue #211 (PO 2026-12-06):

| Text (de) | en | Wo, wann |
|---|---|---|
| „Meditationen“ | „Meditations“ | Überschrift der Liste im Reiter Meditation (statt „Atemübungen“). Die Auswahl bei Erinnerungen behält „Atemübungen“. |
| „Abschnitt 1 von 2 · Sitzen“ | „Section 1 of 2 · Sitzen“ | im Abspieler, mit dem Titel, den Claude dem Abschnitt gibt (bestehender Schlüssel „Section %d of %d · %@“) |
| „Abschnitt 1 von 1 · Stille“ | „Section 1 of 1 · Silence“ | Stille-Abschnitt ohne Titel; erscheint bei Stille auch, wenn die Meditation nur einen Abschnitt hat. Atem-Abschnitte ohne Titel zeigen wie heute ihren Rhythmus (z. B. „4-0-4“) |
| „2 Abschnitte · 27:00 min“ | „2 sections · 27:00 min“ | Zeilentext in der Liste, sobald die Vorlage einen Stille-Abschnitt hat; bei einem Abschnitt nur „15:00 min“ |
| Restzeit „mm:ss“ | gleich | Ringmitte im Stille-Abschnitt, zählt rückwärts bis 0:00 |

Klang: Glocke im Abschnitt = vorhandener Klang „takt“ der offenen Meditation; Schlussgong = vorhandener „gong-ende“; bei `endGong: false` endet die Meditation still. Keine neuen Audiodateien.

## Expected Behavior

- **Input:** `breath_create`-Beschreibung mit `sections` (Stille und/oder Atem), optional `title`, `bell`, `endGong`; bzw. in der App eine Lieferung `kind: breath` mit diesen Feldern.
- **Output:** gespeicherte Atem-Vorlage (`AtemView.Preset`, UserDefaults `atemPresets`) mit erweiterten Abschnitten; Zeile in der Liste „Meditationen“; Ablauf im Atem-Abspieler mit Stille, Glocken, Restzeit und Schlussgong nach Vorgabe.
- **Side effects:** Dienst speichert die Lieferung als `/2`. Bestehende Vorlagen ohne neue Felder werden unverändert gelesen (alle neuen Felder optional, keine Migration).

## Acceptance Criteria

AC-1 bis AC-9 folgen Issue #211, geschärft; AC-10 bis AC-12 sind Zusätze. Jedes Kriterium ist ein automatischer Test.

- **AC-1 (Lieferprobe, erster roter Test, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = `Contracts/deliveries/valid/breath-zazen-25.json` WHEN der UI-Test in der Liste „Meditationen“ die Zeile „Zazen 25“ antippt und startet, ohne etwas einzustellen THEN zeigt der Abspieler „Abschnitt 1 von 2 · Sitzen“ (`atem.session.sectionLabel`), in der Ringmitte eine Restzeit zwischen 24:00 und 25:00 (`atem.session.remaining`), vier Glockenpunkte (`atem.session.bellMark.0` bis `.3`) und keine Zeile „Runde“ (`atem.session.roundLabel` fehlt); nach „Beenden“ ist die Liste wieder sichtbar. Heute rot: der Leser verwirft die Lieferung.
- **AC-2 (Ablauf und Glocken, Unit, K5):** GIVEN die Vorlage aus `breath-zazen-25.json` WHEN `FlowSpec(preset)` gebildet wird THEN enthält der Ablauf in dieser Reihenfolge: Glocke, Stille bis 300 s, Glocke, … bis Glocke bei 1200 s, Stille bis 1500 s; Glocke, Stille 120 s; Schlussgong. Keine Glocke bei 1500 s innerhalb von „Sitzen“; Gesamtdauer 1620 s. Bei `breath-einschlafen-still.json` endet der Ablauf ohne Schlussgong.
- **AC-3 (Raster, K3/K4):** GIVEN dieselbe App-Fassung WHEN nacheinander `breath-gehmeditation.json`, `breath-sitzen-ausklang.json` und `breath-einschlafen-still.json` eingespeist werden THEN steht jede als Zeile in der Liste („3 Abschnitte · 30:00 min“, „3 Abschnitte · 23:40 min“, „15:00 min“) und startet mit dem passenden Abschnittstext („Abschnitt 1 von 3 · Sitzen“, „Abschnitt 1 von 3 · Ankommen“, „Abschnitt 1 von 1 · Stille“).
- **AC-4 (Liste):** GIVEN Zazen 25 ist geliefert WHEN der Reiter Meditation offen ist THEN heißt die Überschrift „Meditationen“, die Zeile zeigt „2 Abschnitte · 27:00 min“, Bestandszeilen wie „Box Breathing“ zeigen weiter ihren Rhythmus; die Erinnerungsauswahl zeigt weiter „Atemübungen“ (`ReminderListUITests` grün).
- **AC-5 (Wortlaut ohne Titel, Abschnittsanzeige im Durchlauf; Wortlaut laut PO-Freigabe 2026-12-06, Issue-Kommentar 7454789659):** GIVEN `breath-stille-kurz.json` ist geliefert WHEN der Test sie startet und laufen lässt THEN zeigt der Abspieler zuerst „Abschnitt 1 von 2 · Sitzen“ mit einem Glockenpunkt, nach etwa 70 s „Abschnitt 2 von 2 · Ausklang“ mit Restzeit ≤ 0:10, und nach etwa 80 s endet die Sitzung von selbst (Liste wieder sichtbar). GIVEN `breath-einschlafen-still.json` WHEN gestartet THEN „Abschnitt 1 von 1 · Stille“.
- **AC-6 (Dienst, K1):** GIVEN das `input` von `s4-zazen-25.json` WHEN ein Test in `server/test/` es an `breath_create` gibt THEN nimmt das Werkzeug es an (`state: waiting`, Umschlag `/2`), und der gespeicherte Eintrag gleicht `valid/breath-zazen-25.json` (ohne Kennungen, Zeitstempel). GIVEN eine Meditation ohne Abschnitt (`sections: []`) WHEN sie an `breath_create` geht THEN antwortet der Dienst mit `isError`, der Text enthält den Feldpfad `sections`, die Meldung „Die Folge hat 0 Abschnitte“ und „Ausweg:“, und nichts wird gespeichert.
- **AC-7 (Bestand, K6):** GIVEN bestehende Atemübungen (Box 4-4-4-4, Wim-Hof-Runden aus S2) und die offene Meditation WHEN sie gestartet werden THEN laufen sie wie vorher (gleiche Zeiten, gleiche Kennungen, Atem ohne Titel zeigt den Rhythmus, Endgong klingt). Eine in UserDefaults gespeicherte Vorlage im alten Format (ohne neue Felder) wird unverändert gelesen. `AtemSectionsUITests`, `AtemKreisUITests`, `AtemLieferungUITests`, `IntervalBellsUITests`, `BackgroundMeditationUITests`, `ClaudeDeliveryDecodingTests`, `FlowSpecBridgeTests` bleiben grün.
- **AC-8 (Löschen ja, Bearbeiten nein, K2/K7):** GIVEN Zazen 25 ist geliefert WHEN der Test das Menü „…“ der Zeile öffnet THEN gibt es „Löschen“, aber kein „Bearbeiten“; nach Bestätigen der Rückfrage (Weg aus S3, `DeleteConfirmHelper`) ist die Zeile weg. Atemübungen ohne Stille behalten „Bearbeiten“. Es gibt keine neue Anlege-Oberfläche.
- **AC-9 (Abschluss):** Unit-Suite und UI-Tests dieses Schritts grün, jedes Protokoll mit `Executed N tests`, N ≥ 1; höchstens 250 Zeilen App-Code (Tests, `Contracts/`, `server/` zählen nicht).
- **AC-10 (Prüfer, Zusatz):** GIVEN die ungültigen Beispiele aus „Affected Files“ WHEN Prüfer und Dienst sie lesen THEN lehnen beide jede mit Feldpfad, Meldung nach „Vertragsschärfung“ und „Ausweg:“ ab; die fünf neuen gültigen Beispiele und alle bisherigen gültigen Atem-Beispiele bestehen. Der App-Leser lehnt `text` und `bell.soft` ab.
- **AC-11 (Fassung, Zusatz):** Eine flache Atemübung mit `endGong: false` wird als `/2` gespeichert und geht nicht an eine App, die nur `1` meldet; flache Atemübungen ohne `endGong`, `sections`, `display` bleiben `/1`.
- **AC-12 (Vertrag im selben Änderungssatz, Zusatz):** `lieferformat.md` und `felder.json` tragen die Schärfung; Zeilen „Stille“, „Ende nach Zeit“, „Glocken“ auf „ja“, `title` bei S4, `text` und `soft` bei S5; `s4-zazen-25.json` mit `deliverableToday: true`; `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` grün.

## Test Plan

Reihenfolge: Lieferprobe zuerst. Alle Tests werden vor der Umsetzung geschrieben; die neuen Fähigkeiten sind rot (TDD), der Bestandsschutz ist vorher grün. UI-Tests nur über `./Scripts/run-uitests.sh Klasse/Methode`; ein Lauf zählt nur mit `Executed N tests`, N ≥ 1. Vor jedem UI-Lauf Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen. UI-Tests nutzen `uitest-claude-apply` mit `UITEST_CLAUDE_DELIVERY`, je Lauf eine eigene `deliveryId`, Rückzug im Teardown (Muster `AtemLieferungUITests`) und `HealthSheetHelper`. Wartezeiten sind echte Zeit mit eigener Frist je Abschnitt (Abschnittszeit + 20 s), nie fester `sleep`. Ton wird nicht im UI-Test geprüft, sondern über den Ablauf (Unit).

- [ ] **1. Lieferprobe** (AC-1), `MeditationLieferungUITests/testLieferprobeZazen25StartetOhneZutun` in `LeanHealthTimerUITests/MeditationLieferungUITests.swift` (neu): Zazen 25 einspeisen, über die Liste „Meditationen“ starten, Abschnittstext, Restzeit, vier Glockenpunkte, keine Rundenzeile, Beenden. Erster roter Test.
- [ ] **2. Raster** (AC-3), `MeditationLieferungUITests/testRasterGehmeditationSitzenEinschlafen`: drei Lieferungen, Zeilentexte und Abschnittstext beim Start.
- [ ] **3. Durchlauf** (AC-5), `MeditationLieferungUITests/testKurzeStilleWechseltAbschnittUndEndet`: „Kurze Stille“ bis zum Ende (etwa 80 s), Abschnittswechsel und Restzeit.
- [ ] **4. Liste** (AC-4), `MeditationLieferungUITests/testUeberschriftMeditationenUndZeilentext`; dazu `ReminderListUITests` unverändert grün („Atemübungen“ in der Erinnerungsauswahl).
- [ ] **5. Löschen ohne Bearbeiten** (AC-8), `MeditationLieferungUITests/testMeditationMitStilleNurLoeschen`: Menü ohne „Bearbeiten“, Löschen mit Rückfrage entfernt die Zeile; Gegenprobe an einer Atemübung ohne Stille.
- [ ] **6. Unit: Ablauf** (AC-2, AC-7), `LeanHealthTimerTests/MeditationStilleFlowTests.swift` (neu): `testZazenAblaufGlockenUndSchlussgong`, `testGlockeAmAbschnittsendeEntfaellt`, `testEinschlafenOhneSchlussgong`, `testMischungAtemUndStilleReihenfolge` (`breath-sitzen-ausklang.json`), `testAlteVorlageOhneNeueFelderUnveraendert` (gespeichertes JSON im alten Format, gleicher Ablauf wie vorher).
- [ ] **7. Unit: Leser und Übernahme** (AC-1, AC-10), `LeanHealthTimerTests/ClaudeMeditationSilenceTests.swift` (neu): liest alle fünf gültigen Beispiele ohne Fehler; Stille als `sections` auch bei einem Abschnitt; Titel übernommen; `endGong` fehlt = Schlussgong; Leser lehnt `text`, `bell.soft`, leere Folge und Folge nur aus „Halten bis Tippen“ ab.
- [ ] **8. Dienst** (AC-6, AC-10, AC-11), `server/test/meditation-stille.test.ts` (neu, Muster `atem-abschnitte.test.ts`): Annahme Zazen 25 mit `/2` und Gleichheit mit `valid/breath-zazen-25.json`; Meditation ohne Abschnitt `isError` mit Pfad, Meldung, „Ausweg:“, Liste leer; alle neuen Fehlerfälle; flache Atemübung mit `endGong` → `/2`, Claim mit `X-Delivery-Formats: 1` bleibt `waiting`.
- [ ] **9. Prüfer** (AC-10), Tests in `Contracts/validator`: neue gültige und ungültige Beispiele; Grenzwerte `seconds` 1 und 3600 gültig, 0 und 3601 ungültig; `everyMinutes` 1 und 60 gültig, 0 und 61 ungültig; `title` 40 gültig, 41 und leer ungültig; Gesamtzeit Stille + Atem 3600 gültig, 3601 ungültig.
- [ ] **10. Vertrag** (AC-12): `server/test/vertrag.test.ts` mit `deliverableToday: true` für `s4-zazen-25.json`; `Scripts/test-vertrag.sh` Exit 0.
- [ ] **11. Bestand grün, vor und nach der Umsetzung** (AC-7): `AtemSectionsUITests`, `AtemKreisUITests`, `AtemLieferungUITests`, `IntervalBellsUITests`, `BackgroundMeditationUITests`, `LoeschenRueckfrageUITests`, `ClaudeDeliveryDecodingTests`, `ClaudeApplyTests`, `FlowSpecBridgeTests`, `ClaudeBreathSectionsTests`.
- [ ] **12. Abschluss** (AC-9): Unit-Suite und UI-Tests grün mit `Executed N tests` (N ≥ 1); Zeilenzählung App-Code höchstens 250.

Zum roten Stand: Tests 1 bis 10 sind vor der Umsetzung rot, Test 11 ist Bestandsschutz und grün.

## Nicht im Umfang

- Sperrbildschirm, Hintergrund und Live Activity für lange Stille (S11, #202). Wird das Telefon während einer langen Stille gesperrt, verhält sich der Abspieler wie heute bei Atemübungen.
- `text` je Abschnitt und `bell.soft` (S5).
- Bearbeiten-Oberfläche für Meditationen mit Stille, neue Anlege-Oberfläche (K7).
- Eigenes Meditationsmodell (Variante B), Änderung an der offenen Meditation oder an `IntervalBells` selbst.
- Erinnerung direkt an eine Meditation (S10).
- Kein Hinweis „von Claude“ in der App; keine Änderung an Watch oder Widget.

## Seiteneffekte

- Keine neuen Berechtigungen, keine Info.plist- oder Entitlement-Änderung, keine neuen `@AppStorage`-Schlüssel, keine SwiftData-Migration. `atemPresets` in UserDefaults bekommt nur optionale Felder; alte Einträge bleiben lesbar.
- Keine neuen Audiodateien; „takt“ und „gong-ende“ sind vorhanden.
- Der Dienst schreibt `/2` zusätzlich bei `endGong`; alle heutigen Lieferungen ohne die neuen Felder bleiben, wie sie sind.
- Sichtbare Änderung für alle Nutzer: Überschrift „Atemübungen“ im Reiter Meditation heißt „Meditationen“.

## Offene Punkte

Keine Produktfrage; die Entwurfsfragen (Zeilentext, Ringmitte, Wortlaut ohne Titel) sind mit der PO-Freigabe vom 2026-12-06 entschieden (Issue-Kommentar 7454789659). AC-1 bis AC-9 und die Wortlaute sind gegen Issue #211 und diesen Kommentar abgeglichen (Haupt-Agent, 2026-12-06); die Nummern folgen dem Issue. Englische Texte: „Meditations“, „Section %d of %d · Silence“, „%d sections · …“.

## Dependencies

| Richtung | Issue | Art |
|---|---|---|
| Vorgänger | S2 #180, S3 #210, G7 #167 | gemergt |
| Nachfolger | S5 | `text`, `bell.soft` |
| Nachfolger | S10 | Erinnerung an Zazen 25 (`s10-zazen-25-erinnerung.json`) |
| Nachfolger | S11 #202 | Sperrbildschirm für jede Meditation, auch lange Stille |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002

Keine neue ADR. Variante A erweitert das bestehende Speichermodell nur um optionale Felder und folgt dem Nachtrag der ADR 0002 (Meditation = `breath_create` mit `sections`, Format `/2`, nur Ergänzen). Die frühere Vertragsfestlegung „`title` erst in S5“ wird nach S4 vorgezogen und im Vertrag fortgeschrieben.

## Definition of Done

- [ ] Alle Tests aus dem Test Plan grün, mit `Executed N tests` (N ≥ 1); Bestandssuiten unverändert grün
- [ ] Dienst-Tests grün, `Scripts/test-vertrag.sh` Exit 0
- [ ] App-Code höchstens fünf Dateien (geplant vier Swift + Strings) und höchstens 250 Zeilen
- [ ] App im Simulator gestartet, „Zazen 25“ per Lieferung eingespielt, gestartet, „Kurze Stille“ bis zum Ende durchgespielt (registrierter Durchlauf)
- [ ] `lieferformat.md` und `felder.json` im selben Änderungssatz fortgeschrieben, Hauptstand eingearbeitet; `Meditationstimer iOS/CLAUDE.md` um das Ausrollen von Stille und Glocken ergänzt
- [ ] Issue #211 mit Beleg aktualisiert und geschlossen

## Changelog

- 2026-12-06: Initial spec created (Workflow feat-211-meditation-s4, Issue #211)
