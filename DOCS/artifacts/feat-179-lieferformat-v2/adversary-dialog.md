# Adversary Dialog — feat-179-lieferformat-v2
Spec: DOCS/specs/features/feature-179-lieferformat-v2.md
Datum: 2026-12-04 20:07

## Checkliste
- [x] Header `X-Delivery-Formats` beim Claim (`POST /app/deliveries/claim`): kommagetrennte Formatnummern, z. B. `1,2`. Nummer `N` steht für `hhhaven.delivery/N`.
- [x] Lesen (reine Funktion, z. B. `deliveryFormats(request): string[]` in `app-routes.ts`): am Komma teilen, Leerzeichen am Rand je Teil entfernen, nur Teile akzeptieren, die genau `1` oder `2` lauten; alles andere wird ignoriert; Dubletten entfallen.
- [x] Bleibt nach dem Ignorieren nichts übrig (Header fehlt, ist leer oder nur Müll wie `abc`, `;;`, `3`, `-1`): Ergebnis ist `["hhhaven.delivery/1"]`. Nie 400 und nie ein anderer Fehler wegen des Headers.
- [x] Sonst zählt, was gemeldet ist: `2` allein liefert nur v2, `1,2` beides, `1,,2x` nur v1.
- [x] Reihenfolge der Meldung ist ohne Bedeutung; die Auswahl der Lieferung folgt weiter dem Alter.
- [x] Signatur: `claimDelivery(pool, account, device, now = new Date(), formats = ["hhhaven.delivery/1"])`. `formats` steht bewusst hinter `now`, damit alle bestehenden Aufrufer (Tests, `fixtures.ts`, MCP-Tests) unverändert kompilieren und laufen; Abweichung von der Skizze im Kontext (dort `formats` vor `now`), fachlich gleich.
- [x] Die Auswahl in `picked` bekommt zusätzlich `AND doc->>'format' = ANY($5::text[])`. Das Format steht im gespeicherten Dokument, keine Migration.
- [x] Unpassende Lieferungen bleiben `waiting` (nicht verworfen, nicht verändert, kein Ereignis) und blockieren nicht: die nächste passende, ältere oder jüngere, wird gewählt (`ORDER BY created_at, seq` gilt unter den passenden).
- [x] Rückholung nach Timeout (`claimed` älter als 10 min) gilt unverändert, mit demselben Formatfilter: ein zurückgeholtes v2 geht nicht an eine App, die nur v1 meldet.
- [x] Eine Lieferung ohne lesbares `format` im Dokument passt auf keine Meldung und bleibt liegen (kann nicht entstehen, da der Dienst sie vor dem Ablegen prüft).
- [x] `Contracts/validator/src/index.ts`: `const FORMATS = ['hhhaven.delivery/1', 'hhhaven.delivery/2']`; die Prüfung im Umschlag akzeptiert jeden Eintrag. v2 nimmt vorerst dieselben Arten und Felder wie v1 an (Rahmen); es gibt keine eigenen v2-Regeln.
- [x] `messages.ts`: `formatUnknown` nennt beide Fassungen. Meldung: „Das Format ist weder „hhhaven.delivery/1“ noch „hhhaven.delivery/2“.“ Ausweg: „format muss „hhhaven.delivery/1“ oder „hhhaven.delivery/2“ lauten.“ Code und Pfad (`FORMAT_UNKNOWN` an `/format`) unverändert.
- [x] Dienst-Werkzeuge (`write-tools.ts`) schreiben weiter `hhhaven.delivery/1`; keine neuen Werkzeuge in diesem Schritt.
- [x] Kein v2-JSON-Schema und keine v2-Fixtures unter `Contracts/deliveries/valid/` (die Swift-Tests `ClaudeDeliveryDecodingTests` lesen diesen Ordner und würden brechen). Beides entsteht mit der ersten v2-Form in G21, Fixtures dann unter `Contracts/deliveries/v2/`.
- [x] **AC-1 (alte App):** Given je eine wartende v1- und v2-Lieferung im Konto, When eine App den Claim ohne Header `X-Delivery-Formats` sendet, Then erhält sie die v1-Lieferung; ein zweiter Claim ohne Header liefert 204, die v2-Lieferung bleibt `waiting`.
- [x] **AC-2 (neue App):** Given eine wartende v1- und eine wartende v2-Lieferung, When die App mit `X-Delivery-Formats: 1,2` abholt, Then erhält sie beide nacheinander in Altersreihenfolge, danach 204.
- [x] **AC-3 (v2 blockiert nicht):** Given eine ältere v2- und eine jüngere v1-Lieferung, When die App ohne Header (oder mit `1`) abholt, Then bekommt sie die v1-Lieferung; die v2-Lieferung bleibt unverändert `waiting` und ohne neues Ereignis.
- [x] **AC-4 (nur v2):** Given eine wartende v1- und eine wartende v2-Lieferung, When die App mit `2` abholt, Then erhält sie nur die v2-Lieferung.
- [x] **AC-5 (Rückholung):** Given eine v1-Lieferung, abgeholt und länger als 10 Minuten ohne Ergebnis, When ein Gerät mit Meldung `1` abholt, Then bekommt es sie erneut; Given eine zurückholbare v2-Lieferung, When ein Gerät ohne Header oder mit `1` abholt, Then nicht.
- [x] **AC-6 (Header-Müll):** Given beliebige Werte von `X-Delivery-Formats` (`abc`, leer, `1;2`, `-1`, `3`, `1,,2x`, 2000 Zeichen), When abgeholt wird, Then antwortet der Dienst nie mit 400 wegen des Headers, und es gilt nur dann mehr als v1, wenn ein Teil genau `1` oder `2` lautet (`1,,2x` ergibt v1; `3` ergibt v1; `2, 1` ergibt v1 und v2).
- [x] **AC-7 (Konto und Gerät unverändert):** Given fremdes Konto oder fehlende Gerätekennung, Then bleiben die Antworten wie heute (401 bzw. 400 nur wegen `X-Device`, nie wegen des neuen Headers); die Konto-Trennung gilt mit Formatfilter.
- [x] **AC-8 (Validator /2):** Given eine sonst gültige Lieferung mit `format: "hhhaven.delivery/2"`, When `validateDelivery` läuft, Then `valid: true`.
- [x] **AC-9 (Validator /3):** Given `format: "hhhaven.delivery/3"`, Then genau ein Fehler `FORMAT_UNKNOWN` an `/format`, dessen `message` und `hint` beide Fassungen (`/1` und `/2`) nennen; die übrigen Felder werden weiter geprüft (Regel „Fehlt `format` oder ist es unbekannt“ bleibt).
- [x] **AC-10 (v1 unverändert):** Alle bestehenden Beispiele unter `Contracts/deliveries/` und alle bestehenden Validator-Tests bleiben unverändert grün; `rules.test.ts` ist nur an der einen Stelle von `/2` auf `/3` umgestellt.
- [x] **AC-11 (Dienst schreibt v1):** Given ein Werkzeug des Dienstes liefert, Then trägt das abgelegte Dokument `hhhaven.delivery/1`.
- [x] **AC-12 (Regression Dienst):** Die gesamte Dienst-Testsuite (Datenbank-Tests gegen echte Postgres) und der CI-Türtest (`server.yml`) bleiben grün; alle bisherigen `claimDelivery`-Aufrufe kompilieren unverändert.
- [x] **AC-13 (Umfang):** Produktiv-Diff höchstens 250 Zeilen (Ziel ca. 80), 4 Code-Dateien plus Spec; keine Migration, kein Schema, keine neue Abhängigkeit.

## Dialog

### Runde 1
**Adversary:**
Code reference: server/src/app-routes.ts:129 - deliveryFormats: split(","), trim, Abgleich per includes auf exakt "1"/"2"; Rueckfall ["hhhaven.delivery/1"] (Z. 132). "1;2", "-1", "3", "1,,2x", 2000 Zeichen ergeben v1; Dubletten entfallen durch fixe Filterliste; Header-Name case-insensitiv durch Headers-API. Kein Fehlerpfad, also nie 400 wegen des Headers.
Code reference: server/src/deliveries.ts:32 - Signatur formats hinter now mit Default v1; Z. 40 `AND doc->>'format' = ANY($5::text[])` im picked-Block, Z. 47 Parameterliste mit formats als $5 (JS-Array wird von pg als text[] gesendet). Der Filter steht in der UND-Klammer ueber waiting und rueckholbares claimed, gilt also auch fuer die Rueckholung.
Code reference: server/src/app-routes.ts:141 - claim reicht deliveryFormats(request) durch; admitted (Konto 401, X-Device 400) laeuft davor unveraendert.
Code reference: Contracts/validator/src/index.ts:21 - FORMATS-Liste; Z. 59 FORMATS.includes(v), Typ-Pruefung davor unveraendert.
Code reference: Contracts/validator/src/messages.ts:48 - formatUnknown nennt /1 und /2 in Meldung und Hinweis, Code FORMAT_UNKNOWN, Pfad /format unveraendert.
Versuche zu brechen: Header 2000 Zeichen, " 1 , 2 ", "1,1,2,2", "0", "1,,2x", "1;2" (alle in app-routes.test.ts TABLE belegt); Rueckholung v2 durch Geraet mit nur v1 (deliveries.test.ts AC-5, bleibt claimed); aeltere v2 blockiert juengere v1 nicht (AC-3, kein neues Ereignis); Konten getrennt. Kein Defekt gefunden.
Pruefpunkt Format-Negativbeispiel: Contracts/deliveries/invalid/format-unknown.json:3 - /2 auf /3 geaendert und reason/remedy auf beide Fassungen. Sachlich geboten: /2 ist jetzt gueltig, das Beispiel wird gegen Validator und Schema (const /1, schemaRejects) geprueft; ohne Aenderung waeren Beispieltests rot. Formal weicht es von "Nicht beruehrt: invalid/" und AC-10 ("unveraendert") ab (LOW, Spec-Wortlaut; Verhalten korrekt). Swift-Tests ClaudeDeliveryDecodingTests lesen den Ordner und bleiben gruen.
Hinweis AC-13: Ein Diff ist mir nicht erlaubt; Produktivcode der vier Dateien ist nach Lesen klein (ca. 15 Zeilen), keine Migration, kein Schema, keine neue Abhaengigkeit (Contracts/schema unveraendert, delivery-v1.schema.json:18 const /1). write-tools.ts:111 schreibt weiter /1 (AC-11).
**Implementierer:** (Dialog durch Aufrufer; keine Rueckmeldung vorliegend)


### Runde 2
**Adversary:**
Testlaeufe: Validator `npm test` 618 pass, 0 fail (validator-test.log). Dienst `npm run test:local` gegen lokales Postgres 752 pass, 0 fail (server-test.log). Swift ClaudeDeliveryDecodingTests: Executed 13 tests, 0 failures (swift-test.log). Alle Laeufe mit N >= 1.
Zweite Runde Randfaelle: kein Konflikt mit write-tools (Code reference: server/src/write-tools.ts:111 schreibt /1); leere formats-Liste kaeme nur bei direktem Aufruf vor, deliveryFormats liefert nie leer; Lieferung ohne format passt auf nichts (NULL = ANY ergibt NULL, bleibt liegen), wie spezifiziert. Kein weiterer Defekt.
Offen/nicht geprueft: Simulator-Durchlauf der Spec (Nachweis-Abschnitt) nicht von mir ausgefuehrt; AC-13 Zeilenzahl nicht per Diff belegbar (Diff verboten).
**Implementierer:** (keine Rueckmeldung)


## Herkunft der Vorbedingungen

Keine Vorbedingungen ausserhalb des Codes: Tests legen Lieferungen ueber putDelivery/INSERT und echte Postgres selbst an; der Header kommt aus dem Request (app-routes.test.ts:31).

## Verdict

**VERIFIED**

Finding F001 (LOW, spec_violation): Contracts/deliveries/invalid/format-unknown.json wurde entgegen "Nicht beruehrt" geaendert; sachlich geboten (AC-9), Spec-Wortlaut sollte nachgezogen werden.

## Geprüfte Dateien

- sha256:701a9cfeb85d153b164f7142ebc3002f94a3b4bbb1ea830e2a681e8b64ee8615  Contracts/validator/src/index.ts
- sha256:e58cda27f75ac9a720cb964681b638099a012b3284118d7231c1bd376da9c26b  Contracts/validator/src/messages.ts
- sha256:4546eafd4bc65add48d1080d3c90afb3afa9c42a186ad14b1fb2a7f8e01ad492  server/src/app-routes.ts
- sha256:2b277c79929f89d579e186db51b703bacba4ea872adfaec6cd61ee8f8cb74be4  server/src/deliveries.ts

## Prüfbasis

- base: ff053bd89977b9de216161930073cb4b92b06050
- blob:1afe021418caefbe1ccc8cc4c5bd9c7fed8f2e53  Contracts/validator/src/index.ts
- blob:fdfdb3e4757c8f15f73e5b081aa49a29bf260194  Contracts/validator/src/messages.ts
- blob:e6d023191ff0c6c4d2b4501dbef96dbc94639cf8  server/src/app-routes.ts
- blob:019f3b1960932cd764ab36df5b3bdb9c01b6e898  server/src/deliveries.ts
- fp:bc997a182fb2d6984697de75c8e6c9561968ab51844cf66ebcf8d8e22f01a063  Contracts/validator/src/index.ts
- fp:5c72f06ebf04a808ae7d94e6c6cf2833466d60196edae10a1121c4d952e13a87  Contracts/validator/src/messages.ts
- fp:d7adec395da494bf4f8d4226b58062e6bb4367611e3a97385c101dbcb1a1b0e3  server/src/app-routes.ts
- fp:6d5d415f4602516c3541c8b5adaeeecc3c9c25ddb278d051d944956539be000c  server/src/deliveries.ts
