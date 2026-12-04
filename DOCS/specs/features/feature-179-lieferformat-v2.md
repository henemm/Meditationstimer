---
entity_id: feature-179-lieferformat-v2
type: feature
created: 2026-12-04
updated: 2026-12-04
status: draft
workflow: feat-179-lieferformat-v2
issue: 179
parent: epic-160-inhaltsmodell-umbau
---

# G19 Lieferformat v2: Versionsabgleich und v2-Rahmen (#179)

## Approval

- [ ] Approved

## Purpose

Der Dienst soll Lieferungen im Format `hhhaven.delivery/2` neben `/1` führen können, ohne eine alte App zu stören. Dafür meldet die App beim Abholen, welche Formatnummern sie versteht, und der Dienst liefert nur Passendes. Dieser Schritt legt nur den Abgleich und den Rahmen an (Variante C); jede v2-Form kommt mit ihrem Werkzeug (G21 #181, G22 #182, G23 #183, G26 #186). Nichts davon ist in der App sichtbar.

## Source

- Kontext und Analyse (maßgeblich): `DOCS/context/feat-179-lieferformat-v2.md` (Abschnitte „Analysis“, „Technical Approach (C)“, „Affected Files“)
- Entscheidung: `DOCS/adr/0001-inhaltsmodell-grundformen.md` („v1 bleibt; v2 daneben, Versionsabgleich im Handshake“)
- Bestehende Spec: `openspec/specs/integrations/claude-lieferformat.md` (v1)
- Gewählt: Variante C. Verworfen: A (v2-Schema aller vier Formen jetzt, sprengt Grenzen, Felder ohne App-Abnehmer), B (Abgleich plus Ablauf-Schema, zwei Schritte in einem Issue). Verworfene Meldewege: Feld im Claim-Körper (bricht den Vertrag „Körper wird ignoriert“), Meldung über die Abschrift (kontobezogen, asynchron; ein Konto kann alte und neue Geräte haben).

## Affected Files

- `server/src/app-routes.ts` (MODIFY: Header `X-Delivery-Formats` lesen, Formate an `claimDelivery` geben)
- `server/src/deliveries.ts` (MODIFY: Formatfilter im Claim)
- `Contracts/validator/src/index.ts` (MODIFY: `FORMAT` wird Liste `FORMATS`)
- `Contracts/validator/src/messages.ts` (MODIFY: Text `formatUnknown`)
- `openspec/specs/integrations/claude-lieferformat.md` (MODIFY: Abschnitt „Fassung 2 und Versionsabgleich“)
- Testcode (zählt nicht zum Budget): `server/test/deliveries.test.ts`, `server/test/app-routes.test.ts`, `Contracts/validator/test/rules.test.ts` (Z. 112: `/2` ist dort Negativfall, wechselt auf `/3`), ggf. `Contracts/validator/test/examples|coverage`

Nicht berührt: App (`Meditationstimer iOS/`, folgt in G20 #180), `server/src/write-tools.ts` (schreibt weiter `/1`), `server/src/forms.ts`, `server/Dockerfile`, `Contracts/schema/`, `Contracts/deliveries/valid/` und `invalid/`, Datenbankschema.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| ADR 0001 (#159) | Voraussetzung | erledigt |
| G1 FlowSpec (#161) | Voraussetzung | erledigt |
| G20 #180 (App sendet Header, liest v2) | Folge, braucht zusätzlich G21 #181 (Ablauf-Schema) | offen |
| G21 #181, G22 #182, G23 #183, G26 #186 | Folge: je Form ihr v2-Schema | offen |

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0001 ("v1 bleibt; v2 daneben, Versionsabgleich im Handshake"). Umgesetzt als Header `X-Delivery-Formats` beim Claim und Formatfilter in der Warteschlange; v2 erhält seine Formen schrittweise mit den Werkzeugen G21–G23/G26. Keine neue ADR nötig.

## Scope

- App-/Dienstcode: ca. 80 Zeilen, höchstens 250, 4 Code-Dateien plus Spec-Datei. Jede Funktion unter 50 Zeilen. Keine Datenbank-Migration, keine neue Abhängigkeit, keine neue Berechtigung.
- Keine Schritte, die eine menschliche Sperre (override) brauchen.

## Expected Behavior

### Meldeweg (Header)

- Header `X-Delivery-Formats` beim Claim (`POST /app/deliveries/claim`): kommagetrennte Formatnummern, z. B. `1,2`. Nummer `N` steht für `hhhaven.delivery/N`.
- Lesen (reine Funktion, z. B. `deliveryFormats(request): string[]` in `app-routes.ts`): am Komma teilen, Leerzeichen am Rand je Teil entfernen, nur Teile akzeptieren, die genau `1` oder `2` lauten; alles andere wird ignoriert; Dubletten entfallen.
- Bleibt nach dem Ignorieren nichts übrig (Header fehlt, ist leer oder nur Müll wie `abc`, `;;`, `3`, `-1`): Ergebnis ist `["hhhaven.delivery/1"]`. Nie 400 und nie ein anderer Fehler wegen des Headers.
- Sonst zählt, was gemeldet ist: `2` allein liefert nur v2, `1,2` beides, `1,,2x` nur v1.
- Reihenfolge der Meldung ist ohne Bedeutung; die Auswahl der Lieferung folgt weiter dem Alter.

### Warteschlange

- Signatur: `claimDelivery(pool, account, device, now = new Date(), formats = ["hhhaven.delivery/1"])`. `formats` steht bewusst hinter `now`, damit alle bestehenden Aufrufer (Tests, `fixtures.ts`, MCP-Tests) unverändert kompilieren und laufen; Abweichung von der Skizze im Kontext (dort `formats` vor `now`), fachlich gleich.
- Die Auswahl in `picked` bekommt zusätzlich `AND doc->>'format' = ANY($5::text[])`. Das Format steht im gespeicherten Dokument, keine Migration.
- Unpassende Lieferungen bleiben `waiting` (nicht verworfen, nicht verändert, kein Ereignis) und blockieren nicht: die nächste passende, ältere oder jüngere, wird gewählt (`ORDER BY created_at, seq` gilt unter den passenden).
- Rückholung nach Timeout (`claimed` älter als 10 min) gilt unverändert, mit demselben Formatfilter: ein zurückgeholtes v2 geht nicht an eine App, die nur v1 meldet.
- Eine Lieferung ohne lesbares `format` im Dokument passt auf keine Meldung und bleibt liegen (kann nicht entstehen, da der Dienst sie vor dem Ablegen prüft).

### Validator

- `Contracts/validator/src/index.ts`: `const FORMATS = ['hhhaven.delivery/1', 'hhhaven.delivery/2']`; die Prüfung im Umschlag akzeptiert jeden Eintrag. v2 nimmt vorerst dieselben Arten und Felder wie v1 an (Rahmen); es gibt keine eigenen v2-Regeln.
- `messages.ts`: `formatUnknown` nennt beide Fassungen. Meldung: „Das Format ist weder „hhhaven.delivery/1“ noch „hhhaven.delivery/2“.“ Ausweg: „format muss „hhhaven.delivery/1“ oder „hhhaven.delivery/2“ lauten.“ Code und Pfad (`FORMAT_UNKNOWN` an `/format`) unverändert.
- Dienst-Werkzeuge (`write-tools.ts`) schreiben weiter `hhhaven.delivery/1`; keine neuen Werkzeuge in diesem Schritt.
- Kein v2-JSON-Schema und keine v2-Fixtures unter `Contracts/deliveries/valid/` (die Swift-Tests `ClaudeDeliveryDecodingTests` lesen diesen Ordner und würden brechen). Beides entsteht mit der ersten v2-Form in G21, Fixtures dann unter `Contracts/deliveries/v2/`.

### Spec-Abschnitt

`claude-lieferformat.md` bekommt „Fassung 2 und Versionsabgleich“: Header, Standard v1, Filter, Verhalten bei unpassenden Lieferungen, Validator akzeptiert beide Fassungen; v2 bleibt offen bis zum ersten App-Release, das v2 liest, danach eingefroren. Zeile 30 (`format` genau `/1`) wird auf „`/1` oder `/2`“ angepasst, Zeilen 38–40 verweisen auf den neuen Abschnitt.

## Acceptance Criteria

- **AC-1 (alte App):** Given je eine wartende v1- und v2-Lieferung im Konto, When eine App den Claim ohne Header `X-Delivery-Formats` sendet, Then erhält sie die v1-Lieferung; ein zweiter Claim ohne Header liefert 204, die v2-Lieferung bleibt `waiting`.
- **AC-2 (neue App):** Given eine wartende v1- und eine wartende v2-Lieferung, When die App mit `X-Delivery-Formats: 1,2` abholt, Then erhält sie beide nacheinander in Altersreihenfolge, danach 204.
- **AC-3 (v2 blockiert nicht):** Given eine ältere v2- und eine jüngere v1-Lieferung, When die App ohne Header (oder mit `1`) abholt, Then bekommt sie die v1-Lieferung; die v2-Lieferung bleibt unverändert `waiting` und ohne neues Ereignis.
- **AC-4 (nur v2):** Given eine wartende v1- und eine wartende v2-Lieferung, When die App mit `2` abholt, Then erhält sie nur die v2-Lieferung.
- **AC-5 (Rückholung):** Given eine v1-Lieferung, abgeholt und länger als 10 Minuten ohne Ergebnis, When ein Gerät mit Meldung `1` abholt, Then bekommt es sie erneut; Given eine zurückholbare v2-Lieferung, When ein Gerät ohne Header oder mit `1` abholt, Then nicht.
- **AC-6 (Header-Müll):** Given beliebige Werte von `X-Delivery-Formats` (`abc`, leer, `1;2`, `-1`, `3`, `1,,2x`, 2000 Zeichen), When abgeholt wird, Then antwortet der Dienst nie mit 400 wegen des Headers, und es gilt nur dann mehr als v1, wenn ein Teil genau `1` oder `2` lautet (`1,,2x` ergibt v1; `3` ergibt v1; `2, 1` ergibt v1 und v2).
- **AC-7 (Konto und Gerät unverändert):** Given fremdes Konto oder fehlende Gerätekennung, Then bleiben die Antworten wie heute (401 bzw. 400 nur wegen `X-Device`, nie wegen des neuen Headers); die Konto-Trennung gilt mit Formatfilter.
- **AC-8 (Validator /2):** Given eine sonst gültige Lieferung mit `format: "hhhaven.delivery/2"`, When `validateDelivery` läuft, Then `valid: true`.
- **AC-9 (Validator /3):** Given `format: "hhhaven.delivery/3"`, Then genau ein Fehler `FORMAT_UNKNOWN` an `/format`, dessen `message` und `hint` beide Fassungen (`/1` und `/2`) nennen; die übrigen Felder werden weiter geprüft (Regel „Fehlt `format` oder ist es unbekannt“ bleibt).
- **AC-10 (v1 unverändert):** Alle bestehenden Beispiele unter `Contracts/deliveries/` und alle bestehenden Validator-Tests bleiben unverändert grün; `rules.test.ts` ist nur an der einen Stelle von `/2` auf `/3` umgestellt.
- **AC-11 (Dienst schreibt v1):** Given ein Werkzeug des Dienstes liefert, Then trägt das abgelegte Dokument `hhhaven.delivery/1`.
- **AC-12 (Regression Dienst):** Die gesamte Dienst-Testsuite (Datenbank-Tests gegen echte Postgres) und der CI-Türtest (`server.yml`) bleiben grün; alle bisherigen `claimDelivery`-Aufrufe kompilieren unverändert.
- **AC-13 (Umfang):** Produktiv-Diff höchstens 250 Zeilen (Ziel ca. 80), 4 Code-Dateien plus Spec; keine Migration, kein Schema, keine neue Abhängigkeit.

## Nachweis

Nichts Sichtbares in der App; der Durchlauf als Nutzer ist der Dienst gegen die echte Warteschlange:

- Dienst lokal gegen echte Postgres-Instanz (`npm run test:local` im Verzeichnis `server`, Protokoll mit Testanzahl N ≥ 1 und 0 Fehlern): Claim ohne Header, mit `1`, mit `1,2`, mit Müll; je mit wartender v1- und v2-Lieferung. Erwartung wie AC-1 bis AC-6.
- Validator: `npm test` in `Contracts/validator` grün, mit dem Negativfall `/3`.
- Bestehende v1-Abholung der App im Simulator darf nicht brechen: App unverändert, sendet keinen Header, bekommt weiter v1 (AC-1). Prüfung im Simulator (iPhone 17 Pro, iOS 27.2) gegen den lokal laufenden Dienst: eine v1-Lieferung bereitstellen, App öffnen, Lieferung wird angenommen (Ergebnis `accepted` im Dienst). Nichts auf Hennings Geräten.

## Test Plan

Dienst (Node-Tests, echte Postgres, deutsche Testnamen):

- [ ] Unit Test AC-1/AC-3: `deliveries.test.ts`, Claim mit Standard-Formaten holt v1, v2 bleibt `waiting`, kein neues Ereignis
- [ ] Unit Test AC-2/AC-4: Claim mit `[v1, v2]` bzw. `[v2]`, Altersreihenfolge
- [ ] Unit Test AC-5: Rückholung mit und ohne passendes Format
- [ ] Unit Test AC-6: Header-Auswertung als reine Funktion, Tabelle der Eingaben (inkl. 2000 Zeichen)
- [ ] Route-Test AC-1/AC-2/AC-6/AC-7: `app-routes.test.ts`, Claim über HTTP ohne Header, mit `1,2`, mit Müll (nie 400 wegen des Headers), Konto-Trennung
- [ ] Unit Test AC-11: Dienst-Werkzeug legt `/1` ab (bestehender Test, falls nötig ergänzen)

Validator (Node-Tests):

- [ ] Unit Test AC-8: `/2` gültig
- [ ] Unit Test AC-9: `/3` ergibt `FORMAT_UNKNOWN`, Text nennt beide Fassungen (`rules.test.ts` Z. 112 umgestellt auf `/3`)
- [ ] Unit Test AC-10: Beispielsatz-, Schema- und Coverage-Tests unverändert grün

Gesamt:

- [ ] Vollständige Dienst-Suite und Validator-Suite grün, Anzahl ausgeführter Tests ≥ 1
- [ ] Swift-Regression `LeanHealthTimerTests/ClaudeDeliveryDecodingTests` grün (Beispielordner unverändert)
- [ ] Durchlauf im Simulator (siehe Nachweis)

## Alternativen

- (A) v2-Schema aller vier Formen jetzt: verworfen (Vertragsdesign ohne Abnehmer, über 300 Zeilen, Risiko eines v3).
- (B) Abgleich plus Ablauf-Schema: verworfen (zwei Schritte in einem Issue, Epic-Regel „ein Schritt je Issue“).
- Meldung im Claim-Körper oder über die Abschrift: verworfen (siehe Source). Keine ADR wird gekippt.

## Risiken

- Der Claim-SQL ist der Auslieferweg. Gegenmaßnahmen: Tests gegen echte Postgres für jede Kombination, bestehende Aufrufer unverändert, CI-Türtest unberührt.
- Eine App, die `2` meldet, aber v2 noch nicht lesen kann, bekäme v2: ausgeschlossen, weil die App den Header erst in G20 sendet und erst mit Ablauf-Schema aus G21 v2 liest. Bis dahin legt der Dienst ohnehin nur `/1` ab.
- Keine offenen PO-Fragen.

## Definition of Done

- [ ] AC-1 bis AC-13 nachgewiesen, in den Protokollen Anzahl ausgeführter Tests ≥ 1
- [ ] Dienst- und Validator-Suite grün, Swift-Regression grün
- [ ] Produktiv-Diff höchstens 250 Zeilen, 4 Code-Dateien
- [ ] Spec `claude-lieferformat.md` aktualisiert
- [ ] Durchlauf lokal und im Simulator wie oben
- [ ] Adversary-Prüfung: Verdict VERIFIED

## Changelog

- 2026-12-04: Initial spec created
