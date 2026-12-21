---
entity_id: feature-342-1-erinnerung-ohne-ziel
type: feature
created: 2026-12-20
updated: 2026-12-21
status: draft
workflow: feat-342-erinnerung-stufenplan
issue: 342
epic: 326
round: 342-1
parent: openspec/specs/integrations/claude-erinnerung.md
risk: medium
affected_files:
  - Meditationstimer iOS/Models/ClaudeDelivery.swift
  - Meditationstimer iOS/Models/ClaudeApply.swift
  - Meditationstimer iOS/Models/ReminderTranscript.swift
  - Meditationstimer iOS/Claude/ServiceClient.swift
  - Meditationstimer iOS/Claude/ClaudeWiring.swift
  - Meditationstimer iOS/SmartReminderEngine.swift
  - Meditationstimer iOS/Models/SmartReminder.swift
  - Meditationstimer iOS/SmartRemindersView.swift
  - Meditationstimer iOS/Localizable.xcstrings
  - Contracts/validator/src/reminder.ts
  - Contracts/validator/src/index.ts
  - Contracts/validator/src/messages.ts
  - Contracts/schema/delivery-v1.schema.json
  - Contracts/transcript/transcript-v2.schema.json
  - Contracts/deliveries/valid/reminder-ohne-ziel.json
  - Contracts/deliveries/vertrag/reminder-wirkung-ohne-ziel.json
  - Contracts/deliveries/invalid/reminder-target-type-unknown.json
  - DOCS/vertrag/lieferformat.md
  - DOCS/vertrag/wirkungstabelle.md
  - DOCS/vertrag/felder.json
  - server/src/write-tools.ts
  - server/src/app-routes.ts
  - server/src/read-tools.ts
  - server/src/mcp.ts
  - server/src/forms.ts
  - server/src/transcripts.ts
---

# Erinnerung ohne Ziel von Claude (#342, Runde 342-1 von 2)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Claude kann heute nur Erinnerungen liefern, die auf einen Inhalt zeigen (Meditation, Atemübung, Workout, Karte, NoAlc). Neu kann Claude auch eine Erinnerung ohne Kopplung liefern, die einfach an etwas erinnert, wie Henning sie in der App selbst anlegen kann. Dafür wird `target` im Lieferformat optional, der Dienst schreibt solche Lieferungen als neue Fassung 3, und die App nimmt sie an und meldet sie in der Abschrift korrekt zurück.

**Was Henning merkt:** Eine Erinnerung von Claude erscheint ganz normal in der Erinnerungsliste der App („Smart Reminders“), ohne Kopplung. Sie meldet sich zur gelieferten Zeit; ein Antippen öffnet die App ohne Sprungziel. Sie entfällt nie von selbst, weil kein Rückblick auf Einträge stattfindet. Beim Bearbeiten zeigt die App für sie keinen Rückblick-Zeitraum. Stellt er eine Erinnerung von Claude auf eine andere Art um (z. B. Workout), entfällt sie wie bisher, wenn die Aktivität schon erledigt ist.

**Ausblick:** Runde 342-2 macht einen Stufenplan als Ziel einer Erinnerung gültig (`target.type` = `challenge`) und gehört nicht in diese Spec.

## Source

- Kontext und freigegebene Analyse (Variante V1, Fassung 3, zwei Runden): `DOCS/context/feat-342-erinnerung-stufenplan.md`, Abschnitt „Analysis“
- Vertrag: `DOCS/vertrag/lieferformat.md` (Regel „Nur Ergänzen“, Zeile 7; Abschnitt „Erinnerung“ ab Zeile 192; Hinweis bei wartenden Lieferungen Zeile 14) und `DOCS/vertrag/wirkungstabelle.md` (Zeilen 156 bis 177)
- Fachspec Erinnerung: `openspec/specs/integrations/claude-erinnerung.md`
- Formatvorbild mit Runden: `DOCS/specs/features/feature-63-3-challenge-fortschritt.md`, Erinnerungs-Spec `DOCS/specs/features/feature-61-erinnerung-annehmen.md`

## Abgrenzung

### Nicht in dieser Runde

- **Stufenplan als Ziel** (`challenge`, `knownChallenges`, Routing und „heute erledigt“ für Stufenpläne): Runde 342-2.
- **Teil (c) Tagesimpuls im Mitteilungstext: wird nicht gebaut.** Mitteilungen werden bis zu einer Woche vorab geplant; der Text wäre beim Planen eingefroren und passte an späteren Tagen nicht. Claude schreibt den Text der Erinnerung ohnehin selbst. Das Ticket führt (c) als optional; Entscheidung des Tech Leads, dem PO im Abschluss zu nennen.
- Neue Texte in der Oberfläche, neue Rechte, neue Audio-Dateien, neue Oberfläche in der Erinnerungsliste.
- Änderung der Bestandsziele (`meditation`, `breath`, `workout`, `noalc`, `card`) und ihrer Fassungen `/1` und `/2`.

### Fachliche Festlegungen (Tech Lead, aus der Analyse)

- **Ohne `target`** verhält sich die Erinnerung wie eine eigene ungekoppelte Erinnerung der App: kein Rückblick, Antippen öffnet die App ohne Sprungziel, entfällt nie von selbst.
- **`lookbackHours` ohne `target`:** nicht verlangt und, wenn mitgeschickt, ohne Fehler ignoriert. Mit `target` bleibt es Pflicht (1 bis 24). Den Standardwert setzt die App, nicht Claude.
- **„Ungekoppelt“ ist genau definiert (Nachtrag 2):** Erinnerung von Claude, ohne `target`, ohne Tracker, Art `mindfulness` (so legt `applyReminder` sie an). Eine Stelle im Code (`SmartReminder.isUncoupled`), genutzt von Streichen, Listentext, Abschrift und Editor. Eine auf Workout oder NoAlc umgestellte Erinnerung ist damit nie ungekoppelt, auch wenn sie vor dieser Fassung umgestellt wurde.
- **Umstellen auf Meditation (Nachtrag 2):** Wechselt der Nutzer eine Claude-Erinnerung von einer anderen Art oder einem Tracker auf Meditation, bekommt sie beim Speichern das Ziel `.meditation`, weil sie sonst nicht von einer ungekoppelten zu unterscheiden wäre. `targetAfterEdit` (#238 AC-5) bleibt unverändert; Umstellen auf Workout, NoAlc oder Tracker speichert weiter ohne Ziel, Antippen öffnet dort wie bisher die App ohne Sprungziel.
- **Grenze:** Eine Claude-Erinnerung, die schon vor dieser Fassung von Workout oder NoAlc auf Meditation umgestellt wurde, trägt kein Ziel und gilt danach als ungekoppelt (nicht unterscheidbar, kommt trotzdem pünktlich).
- **`target` ohne `type`** bleibt ungültig (`invalid/reminder-target-type-missing.json` bleibt ungültig).
- **Fassung 3:** Der Dienst schreibt `hhhaven.delivery/3`, sobald eine Erinnerung ohne `target` in der Lieferung steht. Bestandslieferungen und Lieferungen mit Ziel bleiben `/1` bzw. `/2`.
- **Abschrift (App → Dienst):** Eine ungekoppelte Erinnerung von Claude steht in der Abschrift ohne Feld `target` (Form im Transcript-Schema: `target` optional, `lookbackHours` ebenso). Die App fällt dafür nicht mehr auf `activityType` zurück. Eigene Erinnerungen der App ohne Ziel und ohne Claude-Herkunft behalten ihr bisheriges Verhalten (nicht Teil dieser Runde).

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Erweiterung des bestehenden Lieferformats nach der Regel „Nur Ergänzen“ mit neuer Fassungsnummer, wie bei `/2` (#193, #178); die Wahl Fassung 3 statt Verbleib bei `/2` steht in der Analyse (Variante V1). Verworfen: V2 (bei `/2` bleiben, die TestFlight-App lehnte die ganze Lieferung ab, `ClaudeDelivery.swift:358`) und V3 (ohne Ziel auf ein vorhandenes Ziel abbilden, fachlich falsch).

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| Prüfer `Contracts/validator` | Bestand | gemeinsam für App-Tests und Dienst; `checkTarget` (`reminder.ts:70-89`) verlangt heute `target` (Zeile 72) |
| Fassungssperre (`X-Delivery-Formats`, `claimDelivery`) | Bestand | App meldet `1,2` (`ServiceClient.swift:34`, `ClaudeWiring.swift:66`); Dienst kennt nur `1` und `2` (`app-routes.ts:128-133`); `claimDelivery` liefert nur passende Fassungen (`deliveries.ts:33-50`) |
| `SmartReminder.target: ReminderTarget?` | Bestand | nil ist dort schon erlaubt |
| Abschrift `reminders` (#262) | Bestand | `ReminderTranscript.swift`, Dienst `transcripts.ts:41,71-82` |
| Runde 342-2 | Dependent | baut auf `target` optional und Fassung 3 auf |

## Befunde (am Code verifiziert)

- Prüfer: `checkTarget` meldet fehlendes `target` als Fehler (`reminder.ts:72`); `checkReminder` verlangt `lookbackHours` immer (`reminder.ts:107`); die Formatliste kennt nur `/1` und `/2` (`index.ts:21`, Meldung `messages.ts:49`).
- Schemata: `lookbackHours` und `target` stehen in der Pflichtliste der Erinnerung (`delivery-v1.schema.json:784,834`, `transcript-v2.schema.json:1226,1272`); die Formatliste kennt `/1` und `/2` (`delivery-v1.schema.json:19-20`).
- App liest: `readReminder` verlangt `lookbackHours` und `target` und lehnt die ganze Lieferung ab, wenn eines fehlt (`ClaudeDelivery.swift:348,358`); `ClaudeReminder` hat `lookbackHours: Int` und `target: Target` ohne Optional (`:60`). Der Lesetyp prüft die Formatzeichenkette nicht.
- App wendet an: `applyReminder` lehnt mit `TARGET_UNKNOWN` ab, wenn `resolveReminderTarget` nil liefert (`ClaudeApply.swift:316-318`); `ActivityType` hängt am Ziel (`:325-330`); `reminder.target = target` (`:336`).
- App meldet: `ReminderTranscript.target` fällt bei `target == nil` auf Gewohnheit bzw. `activityType` zurück (`ReminderTranscript.swift:51-58`) und meldet eine ungekoppelte Erinnerung damit falsch.
- Dienst: `usesV2` kennt nur Fassung 2 (`write-tools.ts:134-144`); `deliveryFormats` zählt nur `"1"` und `"2"` (`app-routes.ts:131`); der Hinweis bei wartender Lieferung gilt nur für `/2` (`read-tools.ts:210-214`); Werkzeugfeld `target` ist als „Pflicht“ beschrieben (`mcp.ts:102`), `lookbackHours` ebenso (`mcp.ts:100`); Bauplan-Notiz `forms.ts:81-85`; die Abschrift-Annahme prüft `reminder.target` ohne Prüfung auf Fehlen (`transcripts.ts:41,78-80`, destrukturiert `reminder.target`, würde bei fehlendem `target` abstürzen).

## Scope

App-Code, Grenze 250 Zeilen und höchstens 4 bis 5 App-Dateien (Tests, `Contracts/`, `server/`, Dokumente und `xcstrings` zählen nicht). Alle App-Pfade unter `Meditationstimer iOS/`.

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Models/ClaudeDelivery.swift` | ändern | `ClaudeReminder.target` und `lookbackHours` optional; `readReminder` liest ohne `target` ohne Fehler, lehnt `target` ohne `type` weiter ab | 15 |
| `Models/ClaudeApply.swift` | ändern | ohne `target`: `SmartReminder` mit `target == nil` anlegen (Standardrückblick der App, `activityType` neutral), Bestandsziele unverändert; Revision, „das iPhone gewinnt“ und Grenze sechs gelten gleich | 15 |
| `Models/ReminderTranscript.swift` | ändern | ungekoppelte Erinnerung mit Claude-Herkunft ohne `target` melden, kein Rückfall auf `activityType`, kein Verwerfen | 10 |
| `Claude/ServiceClient.swift` | ändern | Vorgabe `formats` auf `1,2,3` | 2 |
| `Claude/ClaudeWiring.swift` | ändern | Vorgabe für `UITEST_SERVICE_FORMATS` auf `1,2,3` | 2 |
| `SmartReminderEngine.swift` | ändern | Nachtrag F001 (PO 21.12.2026): `cancelMatchingReminders` lässt ungekoppelte Claude-Erinnerungen aus (kein Streichen nach Art). Nachtrag 2: `merging` setzt beim Wechsel auf Meditation das Ziel `.meditation` | 7 |
| `Models/SmartReminder.swift` | ändern | Nachtrag F001: `description` zeigt für eine Claude-Erinnerung ohne `target` nur Tage und Uhrzeit, ohne Bedingung. Nachtrag 2: `isUncoupled` als einzige Definition | 9 |
| `SmartRemindersView.swift` | ändern | Nachtrag 2 (PO 21.12.2026): Editor blendet Rückblick-Auswahl und Hinweissatz aus, solange die Erinnerung ungekoppelt ist und die Art nicht umgestellt wurde; Kennungen `reminder.editor.lookback`, `reminder.editor.lookbackHint` | 8 |
| `Localizable.xcstrings` | ändern | Nachtrag F001: neuer Satz `%@ at %@` (DE „%1$@ um %2$@“, EN „%1$@ at %2$@“) | – |

Geschätzt rund 45 Zeilen App-Code in 5 Dateien, mit beiden Nachträgen rund 70 Zeilen in 8 Dateien (Grenze 5 Dateien vom PO am 21.12.2026 einmalig auf 7, dann auf 8 angehoben, Issue #342). Jede Funktion bleibt unter 50 Zeilen. Ein neuer Eintrag in `Localizable.xcstrings` (Nachtrag F001); kein neuer Eintrag in `Info.plist`, `@AppStorage` oder UserDefaults.

**Dienst und Vertrag (zählen nicht zum App-Budget):**

| Datei | Änderung | Inhalt |
|---|---|---|
| `Contracts/validator/src/reminder.ts` | ändern | `target` optional; `lookbackHours` nur mit `target` verlangt, sonst ignoriert |
| `Contracts/validator/src/index.ts`, `messages.ts` | ändern | Formatliste um `/3`, Meldung `FORMAT_UNKNOWN` nennt `/3` |
| `Contracts/schema/delivery-v1.schema.json`, `Contracts/transcript/transcript-v2.schema.json` | ändern | `target` und `lookbackHours` aus der Pflichtliste, `/3` in der Formatliste (Lieferung) |
| `Contracts/deliveries/valid/reminder-ohne-ziel.json` (neu), `vertrag/reminder-wirkung-ohne-ziel.json` (neu) | neu | Beispiel gültig, Fassung 3; Wirkungspaar |
| `Contracts/deliveries/invalid/reminder-target-type-unknown.json` | ändern | unbekannte Art erfunden (z. B. `"stufenplan-x"`) statt `"challenge"`; Runde 342-2 macht `challenge` gültig |
| `DOCS/vertrag/lieferformat.md`, `wirkungstabelle.md`, `felder.json` | ändern | Fassung 3, `target` optional, `lookbackHours` bedingt, Zeile `reminder.target` („ohne `target` lehnt der Dienst ab“ entfällt), im selben Änderungssatz |
| `server/src/write-tools.ts` | ändern | `usesV2` um Fassungswahl erweitert: Erinnerung ohne `target` → `/3` |
| `server/src/app-routes.ts` | ändern | `deliveryFormats` nimmt `"3"` an |
| `server/src/read-tools.ts` | ändern | Hinweis (`note`) bei wartender `/3` wie bei `/2`, mit Fassungsnummer |
| `server/src/mcp.ts`, `server/src/forms.ts` | ändern | `REMINDER_FIELDS`, Werkzeugtext, Grundtext und Bauplan-Notiz: `target` darf fehlen, dann kein Rückblick |
| `server/src/transcripts.ts` | ändern | nimmt Erinnerung ohne `target` an |

Tests (nicht im Budget): `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift`, `ClaudeReminderApplyTests.swift`, `ReminderTranscript`-Tests (ändern bzw. ergänzen); `LeanHealthTimerUITests/ReminderLieferungUITests.swift` (Lieferprobe), `KettenprobeErinnerungenUITests.swift` mit `KettenprobeErinnerungenHilfe.swift` (Kettenprobe und Gegenprobe); Server-Tests unter `server/test/` (`mcp-reminder.test.ts`, `reminder-s10.test.ts` ergänzen, ggf. neu `reminder-ohne-ziel.test.ts`). Hinweis: `npm test` in `server/` braucht ein Wegwerf-Postgres.

## Expected Behavior

- **Input:** Lieferung mit einer Erinnerung (`kind: reminder`) ohne `target`, Fassung 3; optional mit überflüssigem `lookbackHours`.
- **Output:** Der Prüfer nimmt sie an; der Dienst legt sie als `hhhaven.delivery/3` ab; eine App, die `3` meldet, holt sie ab und legt eine `SmartReminder` mit `target == nil` an; sie erscheint in der Erinnerungsliste.
- **Side effects:** Mitteilungen werden über die Engine wie bei jeder eigenen ungekoppelten Erinnerung geplant (Wochentage, Uhrzeit). Die Abschrift meldet die Erinnerung ohne `target`.
- **Alte App:** Meldet sie nur `1,2`, bleibt die `/3`-Lieferung `waiting`; `delivery_status` zeigt dazu einen Hinweis statt einer Ablehnung (Regel „Nur Ergänzen“, `lieferformat.md:7`).

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests`, „Server“ = `server/test/`. UI-Tests suchen über Kennungen, nie über Text; tagesabhängige Prüfungen laufen mit fester App-Uhr (`UITEST_NOW`). Ein Testlauf zählt nur mit `Executed N tests` (N ≥ 1). Kein Test läuft an Hennings Geräten.

**Lieferprobe zuerst (erster roter Test)**

- **AC-1:** (UI, `uitest-claude-apply`) Given die Lieferung `Contracts/deliveries/vertrag/reminder-wirkung-ohne-ziel.json` (Fassung 3, Erinnerung ohne `target`) wird als Lieferung von Claude angewendet / When die App die Liste „Smart Reminders“ öffnet / Then steht die Erinnerung mit Titel aus dem Beispiel in der Liste, ohne Kopplung, und die Diagnose (`uitest-reminders-list`) zeigt eine geplante Anfrage zur gelieferten Zeit. Dies ist der erste rote Test der Runde, geschrieben vor jedem Code (Lieferung mit neuem Inhalt).
- **AC-2:** (UI) Given die Erinnerung aus AC-1 und eine Mitteilung dazu / When sie angetippt wird (`ReminderTapUITests`-Weg) / Then öffnet die App ohne Sprungziel, der Reiter bleibt der zuletzt gewählte und keine Hervorhebung erscheint (wie `testOhneZielBleibtAlles`).

**Vertrag und Prüfer**

- **AC-3:** (Vertragstest, `Scripts/test-vertrag.sh`) Given `valid/reminder-ohne-ziel.json` ohne `target` und ohne `lookbackHours` / When der Prüfer läuft / Then ist die Lieferung gültig; dieselbe Erinnerung mit `lookbackHours: 99` und ohne `target` ist ebenfalls gültig (wird ignoriert); mit `target` bleibt `lookbackHours` Pflicht (`invalid/reminder-lookback-zero.json` und `reminder-lookback-25.json` bleiben ungültig).
- **AC-4:** (Vertragstest) Given `invalid/reminder-target-type-missing.json` (`target` ohne `type`) / When der Prüfer läuft / Then bleibt sie ungültig; `invalid/reminder-target-type-unknown.json` nutzt eine andere erfundene Art als `challenge` und bleibt ungültig.
- **AC-5:** (Vertragstest) Given eine Lieferung mit Format `hhhaven.delivery/3` / When der Prüfer läuft / Then wird das Format angenommen; ein unbekanntes Format wie `hhhaven.delivery/4` meldet `FORMAT_UNKNOWN` mit Text, der `/1`, `/2` und `/3` nennt. Beide Schemata (Lieferung und Abschrift) stimmen mit dem Prüfer überein (Schema-Gleichlauf im Vertragstest).

**Dienst**

- **AC-6:** (Server) Given das Werkzeug `reminder_create` ohne `target` / When es aufgerufen wird / Then liegt die Lieferung als `hhhaven.delivery/3` bereit; mit `target.type = meditation` und `itemId` bleibt es `/2`, mit Bestandsziel ohne `itemId` bleibt es `/1`.
- **AC-7:** (Server) Given eine App, die `X-Delivery-Formats: 1,2,3` meldet / When sie `claim` aufruft / Then bekommt sie die wartende `/3`-Lieferung; meldet sie `1,2`, bekommt sie `204` und die Lieferung bleibt `waiting`.
- **AC-8:** (Server) Given eine wartende `/3`-Lieferung / When `delivery_status` aufgerufen wird / Then trägt sie ein `note`, das sagt, dass eine App mit Fassung 3 nötig ist; eine wartende `/1` hat kein `note`, eine `/2` behält ihren bisherigen Text.
- **AC-9:** (Server) Given eine Abschrift mit einer Erinnerung ohne `target` / When sie gesendet wird / Then antwortet der Dienst `204`, ohne Absturz; eine Abschrift mit `target` ohne `type` oder mit unbekanntem Programm wird wie bisher abgelehnt.
- **AC-10:** (Server) Given der Werkzeugtext von `reminder_create`, `forms` und der Grundtext / When sie gelesen werden / Then beschreiben sie `target` als optional und sagen, dass ohne `target` kein Rückblick gilt.

**App**

- **AC-11:** (Unit) Given `ClaudeDeliveryDecodingTests` / When eine Erinnerung ohne `target` gelesen wird / Then entsteht `ClaudeReminder` ohne Ziel; `target` ohne `type` wirft weiter „nicht lesbar“.
- **AC-12:** (Unit) Given `ClaudeReminderApplyTests` / When die Erinnerung ohne `target` angewendet wird / Then ist `SmartReminder.target == nil`, `claude` trägt `itemId` und Revision, und eine erneute Lieferung mit höherer Revision ersetzt sie, mit gleicher bleibt sie ohne Wirkung (`.noEffect`).
- **AC-13:** (Unit) Given eine ungekoppelte Erinnerung von Claude / When `ReminderTranscript.items` baut / Then enthält der Eintrag kein `target`, und der Eintrag besteht die Schemaprüfung der Abschrift; eine Erinnerung mit Ziel meldet sich unverändert.
- **AC-14:** (Unit) Given `SmartReminderEngine.plannedRequests` mit einer ungekoppelten Erinnerung / When das Tagebuch einen Eintrag vom Tag enthält / Then entfällt sie nie von selbst (kein Rückblick).

**Kettenprobe, Gegenprobe**

- **AC-21:** (Unit, Nachtrag F001) Given eine aktive Claude-Erinnerung ohne `target` (Art `mindfulness`, Auslösezeit in den nächsten 24 h) und eine eigene ungekoppelte Erinnerung der App derselben Art / When `SmartReminderEngine.cancelMatchingReminders(for: .mindfulness, completedAt: jetzt)` läuft (wie nach einer Meditation) / Then bleibt die Claude-Erinnerung ungestrichen, die eigene Erinnerung wird wie bisher gestrichen.
- **AC-22:** (Unit, Nachtrag F001) Given eine Claude-Erinnerung ohne `target` / When `SmartReminder.description` gebildet wird / Then nennt der Text Tage und Uhrzeit ohne Bedingung (Wortlaut aus `%@ at %@`, DE „Mo um 08:00“); eine eigene ungekoppelte Erinnerung und eine Erinnerung mit Ziel behalten ihren bisherigen Text mit Bedingung.
- **AC-23:** (Unit, Nachtrag 2) Given eine Claude-Erinnerung, die im Editor umgestellt und über `SmartReminderEngine.updateReminder` gespeichert wurde (Ziel aus `targetAfterEdit`), Fälle: mit Ziel oder ungekoppelt → Workout; ungekoppelt → NoAlc; Workout-Ziel → Meditation; ungekoppelt → Workout → Meditation / When `cancelMatchingReminders` für die neue Art läuft (Aktivität im Rückblick) / Then wird sie wie vor dieser Runde gestrichen, der Listentext nennt die Bedingung der neuen Art, und die Abschrift meldet `target` der neuen Art mit `lookbackHours`. Dasselbe gilt für eine gespeicherte Claude-Erinnerung ohne `target` mit Art Workout (vor dieser Fassung umgestellt). Gegenprobe: ungekoppelt, nur Titel oder Uhrzeit geändert → bleibt ungekoppelt (kein Ziel, kein Streichen, kein Bedingungstext, Abschrift ohne `target`).
- **AC-24:** (UI, Nachtrag 2) Given die gelieferte Erinnerung ohne `target` (Lieferprobe aus AC-1) / When der Editor geöffnet wird / Then fehlen `reminder.editor.lookback` und `reminder.editor.lookbackHint`; nach Umstellen auf Workout (`reminder.editor.activity.workout`) erscheinen beide. Gegenprobe: Bei einer gelieferten Erinnerung mit Ziel sind beide sofort da.

- **AC-15:** (UI-Kettenprobe, `KettenprobeErinnerungenUITests`) Given das Werkzeug `reminder_create` ohne `target` am lokalen Dienst und die App mit `UITEST_SERVICE_FORMATS=1,2,3` / When die App abgleicht / Then erscheint die Erinnerung in der Liste, und `delivery_status` meldet sie als angenommen.
- **AC-16:** (UI-Gegenprobe) Given dieselbe Lieferung und die App mit `UITEST_SERVICE_FORMATS=1,2` / When die App abgleicht / Then erscheint nichts in der Liste, und `delivery_status` zeigt die Lieferung als `waiting` mit Hinweis, nicht als abgelehnt.

**Regression und Bestand**

- **AC-17:** (Unit, UI, Server) Given die Bestandsziele / When die vorhandenen Tests laufen (`ReminderRouteTests`, `ReminderCenterTests`, `ReminderDoneTests`, `ReminderWirkungRunde7Tests`, `ReminderTapUITests`, `ReminderLieferungUITests`, `mcp-reminder`, `reminder-s10`) / Then sind sie grün: Ziele `meditation`, `breath`, `workout`, `noalc`, `card` verhalten sich unverändert, schreiben `/1` bzw. `/2` und lehnen `TARGET_UNKNOWN` wie bisher ab.
- **AC-18:** (Vertrag und Wirkungstabelle) Given der Änderungssatz / When `Scripts/test-vertrag.sh` und `Tests/release/test-wirkungstabelle.sh` laufen / Then sind beide grün; `lieferformat.md` (Fassung 3, Zeile 7, Hinweis Zeile 14, Abschnitt Erinnerung), `wirkungstabelle.md` (Zeile `reminder.target` und `reminder.lookbackHours`) und `felder.json` sind im selben Änderungssatz fortgeschrieben.

**Auslieferung und Umfang**

- **AC-19:** (Betrieb, Beleg) Given der Dienst mit Fassung 3 ist im Betrieb ausgeliefert / When `delivery_status` bzw. der Werkzeugtext dort geprüft wird / Then ist die neue Annahme (Fassung 3, Abschrift ohne `target`) belegt (Ausgabe des Werkzeugs mit Zeitpunkt im Protokoll). **Reihenfolge:** Der Dienst kommt vor der App, weil er die Abschrift ohne `target` annehmen muss, bevor eine App sie sendet; der Dienst schreibt `/3` erst, wenn die App sie lesen kann (alte App lässt die Lieferung nach AC-16 wartend). Kein Schritt an Hennings Geräten.
- **AC-20:** (Umfang) Given der Diff / When geprüft / Then sind es höchstens 8 App-Dateien (die der Tabelle ohne `Localizable.xcstrings`, PO 21.12.2026), App-Code höchstens 250 Zeilen (erwartet rund 70), keine Funktion über 50 Zeilen, in `Localizable.xcstrings` nur der neue Satz `%@ at %@`, kein neuer Eintrag in `Info.plist` oder UserDefaults-Schlüsseln; iOS, Watch und Widget bauen. Nachweis: `git diff --numstat origin/main...HEAD`, Builds.

## Test Plan

- **RED zuerst:** AC-1 (Lieferprobe) und `ClaudeDeliveryDecodingTests` (AC-11) scheitern, solange der Leser `target` verlangt; die Server- und Vertragstests (AC-3, AC-6, AC-7) scheitern, solange der Prüfer `target` verlangt und `/3` fehlt.
- Unit: AC-11 bis AC-14, AC-17, AC-21, AC-22 (Nachtrag F001: zuerst rot), AC-23 (Nachtrag 2: zuerst rot).
- UI: AC-1, AC-2, AC-15, AC-16, AC-17, AC-24 (Nachtrag 2: zuerst rot) (Simulator `iPhone 17 Pro`, `Scripts/run-uitests.sh Klasse/Methode`, feste Uhr `UITEST_NOW` bei tagesabhängigen Fällen).
- Server: AC-6 bis AC-10, AC-17 (`npm test` mit Wegwerf-Postgres).
- Vertrag: AC-3 bis AC-5, AC-18 (`Scripts/test-vertrag.sh`, `Tests/release/test-wirkungstabelle.sh`).
- Betrieb: AC-19 (Beleg der Auslieferung).

## Risiken

- **Alte App und neue Lieferung:** Durch Fassung 3 holt eine App mit `1,2` die Lieferung nie ab (AC-16); `delivery_status` zeigt einen Hinweis statt Ablehnung (AC-8).
- **Abschrift vor App:** Sendet eine neue App eine Erinnerung ohne `target` an einen Dienst ohne Annahme, lehnt dieser die Abschrift ab (`400`). Deshalb Dienst zuerst (AC-19).
- **Prüfer gemeinsam für App und Dienst:** Eine Lockerung bei `target` darf `target` ohne `type` nicht durchlassen (AC-4).
- **`invalid/reminder-target-type-unknown.json`** zeigt heute auf `challenge`; wird in 342-2 gültig und deshalb jetzt umgestellt (AC-4).
- **Budget:** erwartet rund 70 Zeilen in 8 App-Dateien; bei Überschreitung von 250 Zeilen oder der achten Datei STOP.
- **Kein Gerätetest:** alles im Simulator und lokal; keine Änderung an Hennings Geräten.

## Definition of Done

- [ ] AC-1 bis AC-24 nachgewiesen, mit `Executed N tests` und N ≥ 1 (kein Nulllauf).
- [ ] Lieferprobe AC-1 war der erste rote Test.
- [ ] Vertrag und Wirkungstabelle im selben Änderungssatz fortgeschrieben, beide Prüfungen grün.
- [ ] Dienst im Betrieb ausgeliefert, Beleg im Validierungsbericht (vor der App).
- [ ] Build grün für iOS (Simulator `iPhone 17 Pro`), Watch und Widget.
- [ ] Adversary-Prüfung: Verdict VERIFIED.
- [ ] Issue #342 mit Stand der Runde 342-1 aktualisiert (nächste Runde: 342-2 Stufenplan als Ziel); Entscheidung „Teil (c) nicht gebaut“ dem PO genannt.
- [ ] Änderungen am Gerät von Henning: keine.

## Changelog

- 2026-12-20: Initial spec created (Runde 342-1: Erinnerung ohne Ziel, Fassung 3)
- 2026-12-21: Nachtrag F001 der Gegenprüfung (PO-Entscheidung, Issue #342): AC-21 (kein Streichen nach Meditation), AC-22 (Listentext ohne Bedingung), Grenze 7 App-Dateien. Verworfen: Rückblick 0 Stunden (Liste zeigte „in den letzten 0 Stunden“). F003: `felder.json` braucht keine Änderung (`target` und `lookbackHours` stehen schon mit Stand bestand, keine neue Feldform); AC-18 gilt damit für `felder.json` als erfüllt.
- 2026-12-21: Nachtrag 2 der zweiten Gegenprüfung (PO-Entscheidung, Issue #342): AC-23 (Umstellen im Editor wirkt wieder wie bisher), AC-24 (Editor ohne Rückblick bei ungekoppelter Erinnerung), Grenze 8 App-Dateien. Verworfen: nur AC-23 jetzt und AC-24 als eigenes Ticket; Ziel in `targetAfterEdit` setzen (widerspricht #238 AC-5).
