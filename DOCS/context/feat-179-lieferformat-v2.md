# Context: feat-179-lieferformat-v2 (Issue #179, G19, Epic #160)

## Request Summary
Lieferformat v2 neben v1 (Ablauf, Check-in, Plan mit Stufen/Rhythmus/Kartenarten, Erinnerung auf jeden Inhalt). Die App meldet ihre Formatversion, der Dienst liefert passend. Keine neuen Werkzeuge (G21–G23). App-Seite (Version senden, v2 lesen) ist G20 #180.

## Related Files
- `Contracts/schema/delivery-v1.schema.json` — geschlossenes Schema, `format` const `"hhhaven.delivery/1"` (Z. 18), Arten exercise/program/breath/reminder/challenge/tracker/withdrawal
- `openspec/specs/integrations/claude-lieferformat.md` — Spec v1; Z. 30 FORMAT_UNKNOWN, Z. 38 „Neue Felder nur mit neuer Formatfassung", Z. 164
- `Contracts/validator/src/` — `index.ts` validateDelivery, `rules.ts`, `challenge.ts`, `reminder.ts`, `tracker.ts`, `catalog.ts`, `messages.ts:49` (Text fest auf v1)
- `server/src/write-tools.ts:7,111,120` — baut Dokument mit festem `format` v1, validiert
- `server/src/forms.ts:7,67` — Bauplan `forms` aus v1-Schema abgeleitet
- `server/Dockerfile:12` — kopiert v1-Schema einzeln (v2 braucht eigene Zeile)
- `server/src/deliveries.ts` — Warteschlange (jsonb, prüft Format nicht); `app-routes.ts:152-154` Routen transcript / deliveries/claim / deliveries/result
- `server/src/transcripts.ts:24,37,193-200` — Abschrift Fassung 1|2 (eigene Versionierung, kein Lieferformat)
- App: `Meditationstimer iOS/Claude/ServiceClient.swift:63-64,78` (claim mit `{}`), `ClaudeSync.swift:65-89`, `Models/ClaudeDelivery.swift:102,145-168` (liest `format` ungeprüft, scheitert je Eintrag), `Models/TranscriptBuilder.swift:86`
- `Meditationstimer iOS/Models/FlowSpec.swift` — FlowSpec{id,name,look,sections}, FlowSection{steps,rounds}, FlowStep{cue,seconds,text?,say?,untilTap?}
- `DOCS/adr/0001-inhaltsmodell-grundformen.md` — vier Grundformen; „v1 bleibt; v2 daneben, Versionsabgleich im Handshake"

## Existing Patterns
- Abschrift-Versionierung v1/v2 nebeneinander (`Contracts/transcript/transcript-v{1,2}.schema.json`, `Contracts/transcript/v2/`) — Vorbild für Lieferformat v2
- Fixtures je Regel in `Contracts/deliveries/valid|invalid/`, Tests `Contracts/validator/test/*` (examples, schema, rules, coverage, app-generated)

## Dependencies / Dependents
- Abhängig: ADR #159 (erledigt), FlowSpec G1 #161 (erledigt)
- Dependents: G20 #180 (App liest v2, meldet Version), G21 #181 (Ablauf-Werkzeug, `forms`-Ableitung aus v2), G22–G27
- Noch nicht im App-Modell: Seitenwechsel (#166 läuft), Intervallglocken (#167), Einstiegstext (#168), Wiederholungen (#165 läuft) — v2-Schema muss sie vorsehen oder später erweitern

## Existing Specs
- `openspec/specs/integrations/claude-lieferformat.md` (v1)

## Risks
- Alte App lehnt v2 wegen geschlossenem Schema ab → Dienst darf v2 nur liefern, wenn App es gemeldet hat; Meldekanal existiert noch nicht (weder Header noch Feld)
- `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift:7,30` liest `Contracts/deliveries/valid/` — v2-Fixtures dort würden App-Tests brechen; eigener Ordner nötig
- Felder für Wiederholungen/Seitenwechsel hängen an laufenden Sitzungen #165/#166 — Abstimmung der Feldnamen
- Umfang: Schema für vier Formen + Validator + Dienstabgleich kann Scoping-Grenze sprengen → in Analyse prüfen, ggf. schneiden

## Analysis (2026-12-04)

**Type:** Feature (Dienst + Vertrag, nichts Sichtbares in der App)

### Befunde
- Validator ist handgeschrieben (kein Ajv): `Contracts/validator/src/index.ts:21` `FORMAT` fest auf `/1`, `:63` Prüfung im Umschlag; `messages.ts:48-49` `formatUnknown` nennt nur `/1`. `test/rules.test.ts:112` nutzt `/2` als Negativfall.
- Claim ignoriert den Körper bewusst (`server/src/app-routes.ts:128-136`), Gerät kommt per Header `X-Device` (`:60`). `claimDelivery` (`server/src/deliveries.ts:32-44`) filtert nur nach Konto/Zustand. Das Format steht bereits im gespeicherten Dokument (`doc->>'format'`) → **keine Migration nötig**.
- App sendet kein Versionssignal (`ServiceClient.swift:63-65`, Body `{}`), liest `format` ungeprüft (`ClaudeDelivery.swift:102`) → App-Seite ist G20 #180.
- v1 ist faktisch eingefroren (Spec `claude-lieferformat.md:38-40`, App nimmt Lieferungen an).
- Feldnamen der laufenden App-Arbeiten (aus deren Branches/Kontext gelesen, keine Rückfrage nötig): `FlowStep.reps: Int?` (#165), `FlowStep.side: right|left` (#166, `StepSide`), `untilTap`, `FlowSection{steps, rounds}`, `display: rings|circle`. Gelten für das Ablauf-Schema in G21.

### Varianten (LoC ohne Tests/Fixtures)
| | A: v2-Schema aller vier Formen jetzt | B: Abgleich + v2-Rahmen + Ablauf | **C: Abgleich + v2-Rahmen; jede Form kommt mit ihrem Werkzeug** |
|---|---|---|---|
| Code-Dateien | 8+ | 6–7 | **4** |
| LoC | >300 (+ Schema ~1100 Kopie) | ~200 (+ Schema) | **~80** |
| Scoping | gesprengt | gesprengt | **passt (eine Runde)** |
| Risiko späterer Neuschnitt (v3) | hoch (Felder ohne App-Abnehmer, Spike-Draft) | mittel | **niedrig** |

**Empfehlung C.** Jede Formerweiterung von v2 entsteht dort, wo sie zum ersten Mal geliefert wird: Ablauf in G21 #181, Check-in in G22 #182, Plan in G23 #183, Erinnerung mit Ziel in G26 #186. Vorbild: v1 wuchs genauso Art für Art bis zum ersten App-Release. Verworfen: A (Vertragsdesign ohne Abnehmer, sprengt Grenzen), B (zwei Schritte in einem Issue). Alternative zum Meldeweg: Feld im Claim-Körper (bricht den Vertrag „Körper wird ignoriert") oder über die Abschrift (kontobezogen, asynchron; ein Konto kann alte und neue Geräte haben) — beide verworfen.

### Technical Approach (C)
1. **Meldeweg:** Header `X-Delivery-Formats` beim Claim, kommagetrennte Formatnummern (`1,2`). Fehlt er oder ist er unlesbar → nur `hhhaven.delivery/1` (nie 400; alte Apps laufen unverändert). Unbekannte Nummern werden ignoriert.
2. **Warteschlange:** `claimDelivery(pool, account, device, formats, now)` wählt nur Lieferungen mit `doc->>'format' = ANY(formats)`. Unpassende bleiben `waiting` (nicht verworfen, nicht blockierend — die nächste passende wird gewählt). Rückholung nach Timeout bleibt.
3. **Validator:** `FORMATS = ['hhhaven.delivery/1','hhhaven.delivery/2']`; v2 nimmt vorerst dieselben Arten wie v1 an (Rahmen). `formatUnknown` nennt beide. Negativtest auf `/3`.
4. **Dienst-Werkzeuge** schreiben weiter `/1` (keine neuen Werkzeuge, G21–G23).
5. **Spec** `claude-lieferformat.md`: Abschnitt „Fassung 2 und Versionsabgleich“ (Header, Default, Filter; v2 bleibt offen bis zum ersten App-Release, das v2 liest, danach eingefroren).
6. Kein v2-JSON-Schema in diesem Schritt (es entsteht mit der ersten v2-Form in G21, Fixtures dann unter `Contracts/deliveries/v2/`, nicht `valid/`, sonst brechen Swift-Tests).

### Affected Files
| Datei | Change |
|---|---|
| `server/src/app-routes.ts` | MODIFY — Header lesen, Formate an `claimDelivery` |
| `server/src/deliveries.ts` | MODIFY — Formatfilter im Claim |
| `Contracts/validator/src/index.ts` | MODIFY — Formatliste |
| `Contracts/validator/src/messages.ts` | MODIFY — Text `formatUnknown` |
| `openspec/specs/integrations/claude-lieferformat.md` | MODIFY — Spec-Abschnitt |
| Tests: `server/test/app-routes.test.ts`, `server/test/deliveries.test.ts`, `Contracts/validator/test/rules.test.ts`, ggf. `examples/coverage` | MODIFY |

### Scope / Risk
~80 LoC Code, 4 Code-Dateien + Spec. Risiko mittel-niedrig: Claim-SQL ist der Auslieferweg; abgesichert durch Tests „alte App (ohne Header) bekommt nur v1", „neue App bekommt v1 und v2", „v2 wartet, v1 dahinter wird geliefert", Rückholung mit Filter. CI-Türtest (server.yml:107) unberührt.

### Dependencies
Abhängig: nichts Offenes. Folge: G20 #180 (App sendet Header, liest v2) braucht zusätzlich G21 #181 (Ablauf-Schema). Issues #179/#180/#181/#182/#183/#186 werden entsprechend nachgeführt.

### Open Questions
Keine PO-Frage: nichts Sichtbares, reiner technischer Zuschnitt.

### Nachweis „im Simulator durchgespielt"
Nichts Sichtbares; Durchlauf = Dienst lokal (`npm run test:local` / Postgres) mit Claim ohne und mit Header gegen echte Warteschlange. App unverändert → bestehende App-Abholung im Simulator darf nicht brechen (v1-Lieferung wird weiter angenommen).
