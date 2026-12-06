---
entity_id: feature-180-atem-abschnitte
type: feature
created: 2026-12-06
updated: 2026-12-06
status: draft
workflow: feat-180-atem-teile
issue: 180
parent: epic-160-inhaltsmodell-umbau
---

# S2/11 Meditation: Atem mit Abschnitten, Halten bis Tippen, Kreis und Runden von Claude beschreiben (#180)

**Von Claude lieferbar: ja.**

## Approval

- [ ] Approved

## Zusammenfassung

Claude beschreibt eine Atemübung aus bis zu fünf Abschnitten, jeder mit eigenem Atemmuster und eigener Rundenzahl. Ein Abschnitt kann „Halten bis Tippen“ sein. Die Darstellung „Kreis“ ist wählbar, und die ganze Folge lässt sich als Runden wiederholen. Die App liest die Beschreibung, speichert sie und spielt sie ohne Zutun im bestehenden Atem-Abspieler ab. Es gibt keine neuen sichtbaren Texte und keine neue Oberfläche. Eine Atemübung im Bestandsformat (Box 4-4-4-4, vier Zeiten plus `rounds`) läuft unverändert. Prüfer, Schema, Dienst, App-Leser, Vertrag und Beispiele ändern sich im selben Änderungssatz.

## Purpose

Abschnitte (G2, #162), Halten bis Tippen (G3, #163) und Kreis (G4, #164) kann die App schon, aber nur über die eingefrorenen Editoren. Claude kann sie nicht liefern: der Prüfer kennt nur vier Atemzeiten und `rounds`. Außerdem gibt es „Runden der ganzen Folge“ in der App nicht. Ohne diesen Schritt bleiben Wim-Hof-Runden, Anhalte-Tabellen und jede mehrteilige Atemfolge für Claude unbeschreibbar. Der Schritt macht die Bausteine Abschnitt, Ende auf Tippen, Darstellung und Runden der Folge des Rahmens Meditation lieferbar (ADR 0002, K1 bis K7).

## Source

- Kontext und Analyse (verbindlich, Abschnitt „Analysis“): `DOCS/context/feat-180-atem-teile.md`
- Entscheidung: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`
- Vertrag: `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json`, Beispiel `Contracts/deliveries/vertrag/s2-wim-hof-runden.json`
- Vorlage (Aufbau, Meldungsstil, Fassung `/2`, Testplan): `DOCS/specs/features/feature-193-workout-teile.md`
- Vorarbeiten: G2 #162, G3 #163, G4 #164, G19 #179 (Fassungsabgleich im Dienst)

## Ziel vor Ticket

- **Bereich:** Meditation. **Baustein:** Abschnitt (`sections`), Ende auf Tippen (`untilTap`), Darstellung (`display: circle`), Runden der Folge (`rounds` an der Folge).
- **Was die App schon kann:** Abschnitte (G2), Halten bis Tippen (G3) und Kreis (G4) im App-Modell `AtemView.Preset` (`sections`, `display`, `withSections`) samt Abspieler; Fassungsabgleich im Dienst und Rücknahme (`item_withdraw`) aus S1 und G19.
- **Echter Unterschied (kein Einzelfall, keine Kosmetik):** (1) Claude kann diese Bausteine liefern; heute lehnt der Prüfer `sections` und `display` als unbekannte Felder ab, der App-Leser kennt nur die flachen Felder. (2) „Runden der ganzen Folge“ gibt es in der App nicht: ein `Preset` mit Abschnitten hat keine äußere Wiederholung. Der Baustein deckt Wim-Hof-Runden, Anhalte-Tabellen und ruhige Mehrteil-Atemübungen ab.

## Entscheidung: Variante A (beim Annehmen ausrollen)

Die Folgerunden werden beim Annehmen zu einer flachen Abschnittsfolge ausgerollt (Runden der Folge × Abschnitte) und über `withSections` in `Preset.sections` geschrieben, wie S1 es bei Workout-Teilen tut. Abspieler, Ansage und Live Activity sehen nur eine flache Abschnittsliste und bleiben unverändert.

| | A: beim Annehmen ausrollen (gewählt) | B: neues Preset-Feld „äußere Runden“ | C: Folgerunden ablehnen |
|---|---|---|---|
| App-Zeilen (Schätzung) | ca. 90 | ca. 220 und mehr | ca. 50 |
| Neue sichtbare Texte | 0 | mindestens 1 („Durchgang“) | 0 |
| Abspieler ändert sich | nein | ja | nein |
| Lieferprobe Wim-Hof (3 × 3 Abschnitte) | läuft (9 Abschnitte) | läuft | scheitert |
| Risiko | niedrig, Muster S1 | mittel | Vertragsbruch (Beispiel `s2-wim-hof-runden.json` nicht lieferbar) |

**Preis von A:** Der eingefrorene Editor zeigt die ausgerollten Abschnitte (Wim-Hof: 9, mehr als die fünf, die er selbst anlegt; er begrenzt nichts und fügt ab fünf nur nichts hinzu). Die Folgerunde „3“ ist danach nicht mehr ablesbar. Der Abspieler zeigt „Abschnitt x von 9“ und „Runde r / n“ wie heute.

**Verworfen:** B (neues Preset-Feld, Änderung in Abspieler und Brücke, über 200 Zeilen, neuer sichtbarer Text, kein Gewinn für die Lieferfähigkeit). C (die Lieferprobe der Epic-Planung wäre nicht lieferbar, Vertragsbruch gegenüber S11, das dieselben Felder nutzt). B würde erst nötig, wenn die Folgerunde sichtbar oder im Editor bearbeitbar sein soll; K7 („Claude konfiguriert, die App spielt ab“) schließt das aus.

## Vertragsschärfung (Fortschreibung von `lieferformat.md`)

Geprüft im Prüfer (`Contracts/validator`) und im App-Leser:

| Ebene | Regel |
|---|---|
| Atemübung | **entweder** flach (Bestand: vier Zeiten und `rounds` 1 bis 99) **oder** `sections`; beides zugleich ist ein Fehler (flache Zeitfelder und `sections` zusammen) |
| `sections` | 1 bis 5 Abschnitte |
| `rounds` an der Folge (nur mit `sections`) | optional, 1 bis 10, fehlt = 1 |
| Abschnitt Atem | `inhaleSeconds` 1 bis 60 (Pflicht), `exhaleSeconds` 1 bis 60 (Pflicht), `holdInSeconds` 0 bis 60 (optional, fehlt = 0), `holdOutSeconds` 0 bis 60 (optional, fehlt = 0), `rounds` 1 bis 99 (optional, fehlt = 1) |
| Abschnitt Halten bis Tippen | nur `untilTap: true`, keine weiteren Felder |
| Folge | mindestens ein Atem-Abschnitt |
| ausgerollt | Folgerunden × Abschnitte höchstens 30 Abschnitte |
| Gesamtzeit | höchstens 3600 s; je Atem-Abschnitt `(inhale + holdIn + exhale + holdOut) × rounds`; Halten bis Tippen zählt 0; mal Folgerunden |
| `display` | nur `circle`, erlaubt mit und ohne `sections`; fehlt es bei einer Aktualisierung (höhere `revision`), bleibt die lokale Darstellung (Verhalten #164) |
| `title` je Abschnitt | in S2 nicht angenommen (die App zeigt keinen Abschnittstitel, K5); der Vertrag verschiebt das Feld zu S5 (Satz je Abschnitt) |
| Fassung | `hhhaven.delivery/2`, sobald `sections` oder `display` vorkommt; flache Atemübungen ohne beide bleiben `/1` |
| In der App | Ausrollen in `Preset.sections` über `withSections`; ein einzelner Atem-Abschnitt mit Folgerunde 1 bleibt flach (Bestandsform, keine `sections`) |

**Fehlermeldungen.** Aufbau wie bisher „`<Feldpfad>`: `<Meldung>` Ausweg: `<Hinweis>`“, der Pfad folgt `ptr()` (zum Beispiel `/items/0/sections/5`). Nichts wird gespeichert. Festgelegte Fälle:

- sechs Abschnitte, `/items/0/sections`: „Die Folge hat 6 Abschnitte, erlaubt sind 1 bis 5. Ausweg: Fasse Abschnitte zusammen oder nutze die Rundenzahl der Folge.“
- `sections` und flache Zeiten, `/items/0`: „„sections“ und die Atemzeiten („inhaleSeconds“, „holdInSeconds“, „exhaleSeconds“, „holdOutSeconds“, „rounds“) gelten nicht zusammen. Ausweg: Nimm entweder „sections“ oder die flachen Atemzeiten.“ (Die Rundenzahl der Folge „rounds“ gilt nur mit „sections“.)
- Halten bis Tippen mit weiteren Feldern, `/items/0/sections/1`: „Ein Abschnitt mit „untilTap“ darf kein weiteres Feld haben („inhaleSeconds“). Ausweg: Lass die weiteren Felder weg oder mache daraus einen Atem-Abschnitt.“
- `untilTap: false`, `/items/0/sections/1/untilTap`: „„untilTap“ darf nur „true“ sein. Ausweg: Lass das Feld weg oder setze „true“.“
- kein Atem-Abschnitt, `/items/0/sections`: „Die Folge hat keinen Atem-Abschnitt. Ausweg: Füge mindestens einen Abschnitt mit „inhaleSeconds“ und „exhaleSeconds“ hinzu.“
- zu viele ausgerollte Abschnitte, `/items/0/sections`: „Die Folge hat ausgerollt 32 Abschnitte, erlaubt sind 30. Ausweg: Weniger Runden der Folge oder weniger Abschnitte.“
- Gesamtzeit über 3600 s: die bestehende Meldung `M.total(base, total, 3600)` mit dem Pfad `/items/0`, Zeit nach der Rechnung oben.
- `display` nicht `circle`, `/items/0/display`: „„display“ darf nur „circle“ sein. Ausweg: Lass das Feld weg (Ringe) oder setze „circle“.“
- unbekanntes Feld, zum Beispiel `title` im Abschnitt, `/items/0/sections/0/title`: Bestandsmeldung „Feld „title“ ist im Format nicht vorgesehen“ (jetzt auch für Abschnitte), Ausweg wie bisher.
- `inhaleSeconds`, `exhaleSeconds`, `holdInSeconds`, `holdOutSeconds`, `rounds` außerhalb der Bereiche, Pflichtfeld fehlt, falscher Typ: die bestehenden Meldungen für Bereich, Typ und Pflichtfeld, mit dem Feldpfad des Abschnitts.

## Scope

Siehe „Affected Files“: zwei App-Dateien (~90 Zeilen), Rest Contracts/Dienst/Tests/Vertrag.

## Affected Files

App-Code (zählt zum Limit, 2 Dateien, geschätzt 90 Zeilen, Grenze 250):

| Datei | Change Type | Zweck | Zeilen (geschätzt) |
|---|---|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY | `ClaudeBreath` + `sections` (`ClaudeBreathSection`: Zeiten, `rounds`, `untilTap`), `display`, `rounds` der Folge; Leser mit Bereichsprüfung; flache Felder dann nicht Pflicht | 45 |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY | `applyBreath`: Folgerunden × Abschnitte ausrollen, `withSections`, `display` setzen (fehlt es: lokale Darstellung bleibt), einzelner Atem-Abschnitt bei Folgerunde 1 bleibt flach | 45 |

Prüfer, Schema, Dienst, Vertrag und Beispiele (zählen nicht zum Limit):

| Datei | Change Type | Zweck |
|---|---|---|
| `Contracts/validator/src/index.ts` (`checkBreath`), `Contracts/validator/src/messages.ts` | MODIFY | `sections`, `untilTap`, `display`, Folgerunden, Gesamtzeit; Meldungen oben |
| `Contracts/schema/delivery-v1.schema.json` (`$defs/breath`) | MODIFY | `sections`, `display`, `rounds` der Folge im Schema (Bauplan `forms`) |
| `server/src/write-tools.ts` (`V2_FIELDS` + `sections`, `display`), `server/src/mcp.ts` (Feldtexte `breath_create`) | MODIFY | Fassung `/2` bei den neuen Feldern; Werkzeugbeschreibung |
| `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json` | MODIFY | siehe „Vertrag“ unten |
| `Contracts/deliveries/vertrag/s2-wim-hof-runden.json` | MODIFY | `deliverableToday: true` (`newFields` bleibt) |
| `Contracts/deliveries/valid/breath-wim-hof-runden.json`, `breath-anhalte-tabelle.json`, `breath-abendatem-kreis.json`, `breath-kreis-flach.json` | CREATE | vollständige Lieferungen (Aufbau `delivery`/`description`/`expected`, `hhhaven.delivery/2`), Inhalt der ersten gleich dem `input` von `s2-wim-hof-runden.json` |
| `Contracts/deliveries/invalid/breath-sections-six.json`, `breath-sections-and-flat.json`, `breath-untiltap-extra-field.json`, `breath-untiltap-false.json`, `breath-no-breath-section.json`, `breath-unrolled-31.json`, `breath-sections-total-too-long.json`, `breath-display-not-circle.json`, `breath-section-title.json` | CREATE | je ein Fehlerfall oben |

Das in der Analyse genannte `breath-fuenf-abschnitte.json` entfällt: `breath-anhalte-tabelle.json` hat bereits fünf Abschnitte.

Tests (zählen nicht zum Limit, werden voll geprüft): siehe „Test Plan“.

## Beispiele

Alle Beispiele nutzen `hhhaven.delivery/2`, `kind: breath`, eigene `itemId` (`claude.<name>`), `revision` 1, Symbol und Beschreibung.

| Datei | Inhalt | Dauer |
|---|---|---|
| `valid/breath-wim-hof-runden.json` | `display: circle`, `rounds: 3`; Abschnitte 30 × (2-0-2), `untilTap`, 5-15-1 × 1; ausgerollt 9 Abschnitte | 3 × (120 + Tippen + 21) = 423 s plus Tippen |
| `valid/breath-anhalte-tabelle.json` | 5 Abschnitte, jeweils einatmen 4, ausatmen 6, halten nach Einatmen 10 / 15 / 20 / 25 / 30, Rundenzahlen 4 / 3 / 3 / 2 / 2 | 80 + 75 + 90 + 70 + 80 = 395 s |
| `valid/breath-abendatem-kreis.json` | `display: circle`, 2 Abschnitte: 4-0-6 × 6 und 4-0-8 × 6 | 60 + 72 = 132 s |
| `valid/breath-kreis-flach.json` | flache Bestandsfelder (z. B. 4-4-4-4, `rounds` 4) plus `display: circle`, ohne `sections`; Fassung `/2` | 64 s |

Die Werte von „Anhalte-Tabelle“ und „Abendatem mit Kreis“ legt Claude fest (PO 05.12.2026). `s2-wim-hof-runden.json` bekommt `deliverableToday: true`.

## Vertrag

- `DOCS/vertrag/lieferformat.md`, Tabelle Meditation: Zeilen „Abschnitt“, „Atem“, „Ende auf Tippen“ werden in der Spalte „heute lieferbar“ zu „ja“ (Zeile „Atem“: „ja“ auch ohne Abschnitte). In der Zeile „Abschnitt“ entfällt `title` (verschoben zu S5, Zeile „Satz je Abschnitt“ nimmt `title` und `text` auf); `rounds` an der Folge und `display` bleiben.
- Neuer Block „Schärfung durch S2 (#180)“ im Abschnitt Meditation, gleicher Aufbau wie „Schärfung durch S1 (#193)“ im Abschnitt Workout, mit den Regeln der Tabelle oben, der Fassung und dem Satz „In der App: Folgerunden werden beim Annehmen zu einer flachen Abschnittsfolge ausgerollt (Folgerunden × Abschnitte).“
- `DOCS/vertrag/felder.json`: gleiche Fortschreibung (Zeilen „heute lieferbar“, `title` von S2 nach S5). Prüfung: `Scripts/test-vertrag.sh`.
- Vor Auslieferung den Hauptstand einarbeiten: S6 (#173) schreibt parallel am Vertrag (Gewohnheiten), Konfliktstellen voraussichtlich `lieferformat.md` und `felder.json`.

## Sichtbarer neuer Text

Keiner, keine neue Oberfläche. Keine neuen Schlüssel in `Localizable.xcstrings`. Der Abspieler zeigt die ausgerollten Abschnitte mit den bestehenden Texten („Abschnitt x von y“, „Runde r / n“).

## Acceptance Criteria

AC-1 bis AC-8 tragen Nummer und Inhalt aus Issue #180 (abgeglichen mit `gh issue view 180`); die Werte sind hier geschärft. AC-9 und AC-10 sind Zusätze. Jedes Kriterium ist ein automatischer Test; kein Kriterium verlangt eine Prüfung von Hand.

- **AC-1 (Lieferprobe, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = `Contracts/deliveries/valid/breath-wim-hof-runden.json` (je Runde: 30 Atemzüge ein 2 / aus 2 s, Luft anhalten bis Tippen, einatmen 5 s und 15 s halten, aus 1 s; 3 Runden der Folge; Kreis) WHEN der UI-Test die Atemübung „Wim-Hof-Runden“ startet, ohne vorher etwas einzustellen THEN zeigt der Abspieler den Kreis statt der Ringe (G4), bleibt nach den 30 Atemzügen im Halten stehen (mindestens 5 s geprüft), bis der Test tippt (G3), hält danach 15 s und endet nach der dritten Runde (9 ausgerollte Abschnitte). Laufzeit etwa 7 Minuten, akzeptiert.
- **AC-2 (Raster, K3/K4):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN nacheinander `breath-anhalte-tabelle.json` und `breath-abendatem-kreis.json` per `uitest-claude-apply` eingespeist und gestartet werden THEN laufen beide bis zum Ende; „Ruhiger Abendatem mit Kreis“ zeigt den Kreis.
- **AC-3 (Grenze, K5):** GIVEN eine Beschreibung mit fünf Abschnitten, jeder mit eigenem Muster und eigener Rundenzahl (`breath-anhalte-tabelle.json`: Halten 10/15/20/25/30 s, Runden 4/3/3/2/2) WHEN sie eingespeist und abgespielt wird THEN laufen alle fünf Abschnitte in der gelieferten Reihenfolge mit ihrer Rundenzahl (Unit-Test am Ablauf über `FlowSpec(preset)`: Reihenfolge, Muster und `rounds` je `FlowSection`).
- **AC-4 (Dienst, K1):** GIVEN `breath-wim-hof-runden.json` WHEN ein Test in `server/test/` ihr `input` an `breath_create` gibt THEN nimmt das Werkzeug sie an (`state: waiting`, Umschlag `/2`); dieselbe Datei ist Eingabe eines Unit-Tests der App, der sie ohne Fehler liest. GIVEN eine Beschreibung mit sechs Abschnitten WHEN sie an `breath_create` geht THEN antwortet der Dienst mit `isError`, der Text nennt den Feldpfad (`sections`) und einen Ausweg, und nichts wird gespeichert. Eine `/2`-Lieferung geht nicht an eine App, die nur `1` meldet (bleibt `waiting`).
- **AC-5 (Bestand, K6):** GIVEN „Box 4-4-4-4“ als Lieferung im bisherigen Format ohne Abschnitte (`inhaleSeconds`, `holdInSeconds`, `exhaleSeconds`, `holdOutSeconds`, `rounds`, wie `Contracts/deliveries/valid/breath.json`) WHEN die App sie annimmt und abspielt THEN läuft sie mit Ringen und denselben Zeiten wie vorher, mit derselben Kennung, flach (ohne `sections`), Umschlag `/1`; `AtemSectionsUITests`, `AtemKreisUITests` und `ClaudeDeliveryDecodingTests` bleiben grün.
- **AC-6 (K7):** GIVEN „Wim-Hof-Runden“ ist geliefert WHEN der Test das eingefrorene Atem-Bearbeiten-Blatt öffnet und ohne Speichern schließt THEN bietet es nichts Neues an (keine neuen Bedienelemente), es gibt keine neue Anlege-Oberfläche, und Abschnitte, Halten bis Tippen, Kreis und Rundenzahlen sind danach unverändert (Abschnittsanzeige im Abspieler weiter „von 9“).
- **AC-7 (Löschen, K2):** GIVEN „Wim-Hof-Runden“ ist geliefert WHEN eine Rücknahme über `item_withdraw` (Lieferung `kind: "withdrawal"` mit der `itemId`) eingespeist wird THEN ist die Atemübung aus der Liste verschwunden; ein Löschweg in der App folgt mit S3 (#210).
- **AC-8 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll enthält `Executed N tests` mit N ≥ 1; der Umfang beträgt höchstens 250 Zeilen App-Code (Tests, `Contracts/` und `server/` zählen nicht).
- **AC-9 (Prüfer, Zusatz):** GIVEN die ungültigen Beispiele aus „Beispiele“ WHEN Prüfer und Dienst sie lesen THEN lehnen beide jede ab, mit Feldpfad, Meldung wie unter „Vertragsschärfung“ und „Ausweg:“; nichts wird gespeichert. Die neuen gültigen Beispiele und `breath.json` bestehen. Eine Aktualisierung derselben `itemId` ohne `display` behält die lokale Darstellung (Unit-Test).
- **AC-10 (Vertrag im selben Änderungssatz, Zusatz):** `lieferformat.md` und `felder.json` tragen die Schärfung, die Meditationszeilen „Abschnitt“, „Atem“, „Ende auf Tippen“ stehen auf „ja“, `title` bei S5, `s2-wim-hof-runden.json` mit `deliverableToday: true`; `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` grün; `/2` bei `sections` oder `display`, flache Atemübungen `/1`.

## Test Plan

Reihenfolge: Lieferprobe zuerst. Alle Tests werden vor der Umsetzung geschrieben; die neuen Fähigkeiten müssen rot sein (TDD). Bestandsschutz (AC-5) ist vorher grün. UI-Tests laufen nur über `./Scripts/run-uitests.sh Klasse/Methode`; ein Lauf gilt nur bei `Executed N tests` mit N ≥ 1. Dienst-Tests mit `node --test --test-concurrency=4` (in `server/`, Wrapper `server/scripts/test-local.sh`). Vor jedem UI-Lauf Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen. UI-Tests nutzen `uitest-claude-apply` mit `UITEST_CLAUDE_DELIVERY` (Muster `WorkoutTeileUITests`, `ClaudeSpeichernUITests`) und `HealthSheetHelper`. Wartezeiten sind echte Zeit; die Tests warten je Abschnitt mit eigener Frist (Abschnittszeit + 20 s) auf das nächste erwartete Element, nie mit festem `sleep`.

- [ ] **1. Lieferprobe** (AC-1), `AtemLieferungUITests/testLieferprobeWimHofLaeuftOhneZutun` in `LeanHealthTimerUITests/AtemLieferungUITests.swift`: `valid/breath-wim-hof-runden.json` einspeisen, Atemübung „Wim-Hof-Runden“ starten ohne Einstellung, Kreis-Darstellung sichtbar, Halten-bis-Tippen-Abschnitt steht mindestens 5 s, bis getippt wird, drei Folgerunden bis zum Ende (etwa 7 Minuten). Erster roter Test (heute: Lieferung wird vom Leser verworfen).
- [ ] **2. Raster** (AC-2), `AtemLieferungUITests/testAnhalteTabelleLaeuftFuenfAbschnitte`, `testAbendatemKreisUndFlachKreis`: je Datei einspeisen, starten, bis zum Ende laufen lassen; Kreis sichtbar bei `breath-abendatem-kreis.json` und `breath-kreis-flach.json`. Dazu `testAktualisierungOhneDisplayBehaeltLokaleDarstellung` (zweite Lieferung mit höherer `revision`, ohne `display`).
- [ ] **2b. Bearbeiten-Blatt eingefroren** (AC-6), `AtemLieferungUITests/testBearbeitenBlattAendertNichts`: Wim-Hof einspeisen, Bearbeiten-Blatt öffnen, keine neuen Bedienelemente, ohne Speichern schließen, Abspieler zeigt weiter „Abschnitt 1 von 9“ und Kreis.
- [ ] **3. Rücknahme** (AC-7), `AtemLieferungUITests/testRuecknahmeEntferntAtemuebung`: einspeisen, dann Rücknahme-Lieferung mit derselben `itemId`; die Zeile verschwindet.
- [ ] **4. Dienst** (AC-4, AC-9, AC-10), `server/test/atem-abschnitte.test.ts` (neu): `breath_create` mit `sections` und/oder `display` wird angenommen und mit `/2` gespeichert; flache Atemübung bleibt `/1`; Claim mit `X-Delivery-Formats: 1` liefert die `/2`-Lieferung nicht (`waiting`), mit `1,2` schon; alle neun Fehlerfälle: `isError` true, Text enthält Feldpfad und „Ausweg:“, Liste bleibt leer; der gespeicherte Eintrag zu `s2-wim-hof-runden.json` gleicht `valid/breath-wim-hof-runden.json` (ohne Kennungen und Zeitstempel).
- [ ] **5. Prüfer** (AC-9), Tests in `Contracts/validator` (neue Fälle für die vier gültigen und neun ungültigen Beispiele; Grenzwerte: 5 gültige / 6 ungültige Abschnitte, Folgerunden 1 und 10 gültig, 0 und 11 ungültig, ausgerollt 30 gültig und 31 ungültig, Gesamtzeit 3600 gültig und 3720 ungültig, `untilTap` zählt 0).
- [ ] **6. Vertrag** (AC-10): `server/test/vertrag.test.ts` mit `deliverableToday: true` für `s2-wim-hof-runden.json` (Annahme, Antwort `waiting`; auch S11 `s11-wim-hof-sperrbildschirm.json` bleibt, wie es ist, sofern es dort steht); `Scripts/test-vertrag.sh` Exit 0.
- [ ] **7. Unit-Tests der App** (AC-1, AC-3, AC-4, AC-5, AC-9), `LeanHealthTimerTests/ClaudeBreathSectionsTests.swift`: `testAusrollenWimHof` (liest `valid/breath-wim-hof-runden.json`; 9 Abschnitte, Abschnitt 2 `untilTap`, `display == .circle`), `testAnhalteTabelleFlowSpecFuenfAbschnitteInReihenfolge`, `testEinzelnerAbschnittBleibtFlach` (ein Atem-Abschnitt, Folgerunde 1: keine `sections`), `testAktualisierungOhneDisplayBehaeltDarstellung`, `testLeserLehntSechsAbschnitteUndBeidesZugleichAb`, `testBestandBoxBleibtUnveraendert`.
- [ ] **8. Bestand grün, vor und nach der Umsetzung** (AC-5): `AtemSectionsUITests`, `AtemKreisUITests`, `ClaudeDeliveryDecodingTests`, `ClaudeApplyTests`, `FlowSpecBridgeTests`.
- [ ] **9. Abschluss** (AC-8): Unit-Suite und UI-Tests des Schritts grün mit `Executed N tests` (N ≥ 1) je Protokoll; Zeilenzählung App-Code höchstens 250.

Zum roten Stand: Tests 1 bis 7 sind vor der Umsetzung rot (Lieferung wird verworfen, Dienst und Prüfer lehnen ab), Test 8 ist Bestandsschutz und grün.

## Nicht im Umfang

- Keine Anlege- oder Bearbeiten-Oberfläche für Abschnitte, Folgerunden oder Darstellung (ADR 0002, K7).
- Kein Löschweg in der App (S3, #210).
- Kein neues Preset-Feld „äußere Runden“ und keine Änderung am Abspieler (Variante B).
- Kein `title` je Abschnitt (S5); keine Stille, kein Ende nach Zeit, keine Glocken (S4).
- Kein Hinweis „von Claude“ in der App.
- Keine Änderung an Watch, Widget oder Live-Activity-Darstellung.
- **Nebenbefund (nicht im Umfang, ohne Ticket an den PO):** Katalogdauer im Dienst (`breathTotal` in `read-tools.ts`) und die Abschrift der App (`TranscriptBuilder`) rechnen bei mehreren Abschnitten nur den ersten; Wim-Hof erscheint im Katalog mit 120 s statt etwa 7 Minuten. Das gilt seit G2. Ein Issue entsteht erst nach dem Ja des PO.

## Seiteneffekte

- Keine neuen Berechtigungen, keine Änderung an Info.plist oder Entitlements, keine `@AppStorage`-Schlüssel, keine SwiftData-Migration. Atemübungen liegen unverändert als `Preset`; `sections` und `display` sind vorhandene Felder.
- Der Dienst schreibt `/2` nur bei `sections` oder `display`; alle heutigen Lieferungen bleiben `/1`.
- Der Header `X-Delivery-Formats: 1,2` ist seit S1 vorhanden; keine Änderung in `ServiceClient.swift`.
- Keine Texttabellen- oder Audio-Änderung.

## Offene Punkte

Keine Produktfrage. Zur Nachprüfung beim Review: Dem Spec-Schreiber stand für `gh issue view 180` keine Shell zur Verfügung; AC-1 bis AC-8 sind aus Analyse und Auftrag abgeleitet. Abgleich erfolgt: Nummern und Inhalt AC-1 bis AC-8 entsprechen dem Issue (AC-6 Bearbeiten-Blatt ergänzt).

## Dependencies

| Richtung | Issue | Art |
|---|---|---|
| Vorgänger | S1 #193 | Fassung `/2`, Header, Ausroll-Muster (im Hauptstand) |
| Vorgänger | G2 #162, G3 #163, G4 #164, G19 #179 | gebaut |
| Parallel | S6 #173 | schreibt am Vertrag, vor Auslieferung Hauptstand einarbeiten |
| Nachfolger | S4 #211, S5, S11 #202 | bauen auf `sections` und `display` auf |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0002

ADR-0002, keine neue ADR. Variante A ändert kein Speichermodell und kippt keine Entscheidung.

## Definition of Done

- [ ] Alle Tests aus dem Test Plan grün, mit `Executed N tests` (N ≥ 1); Bestandssuiten unverändert grün
- [ ] Dienst-Tests grün, `Scripts/test-vertrag.sh` Exit 0
- [ ] App-Code höchstens fünf Dateien (geplant zwei) und höchstens 250 Zeilen
- [ ] App im Simulator gestartet, „Wim-Hof-Runden“ per Lieferung eingespielt und durchgespielt (registrierter Durchlauf)
- [ ] `lieferformat.md` und `felder.json` im selben Änderungssatz fortgeschrieben, Hauptstand (S6) eingearbeitet; `Meditationstimer iOS/CLAUDE.md` um das Ausrollen der Folgerunden ergänzt
- [ ] Issue #180 mit Beleg aktualisiert und geschlossen; Nebenbefund dem PO genannt

## Changelog

- 2026-12-06: Initial spec created (Workflow feat-180-atem-teile, Issue #180)
