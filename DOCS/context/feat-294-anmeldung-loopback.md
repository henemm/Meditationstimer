# Kontext: #294 Anmeldung von Claude Code (Loopback-Rücksprung mit freiem Port)

Bereich: Dienst `server/` (Anmeldung für `/mcp`), Teil von Epic #160, Befund aus S14 (#241, Kommentar 7651326718).

## Problem
`/oauth/auth` lehnt `http://127.0.0.1:<port>/callback` mit 400 `invalid_redirect_uri` ab, weil das Client-ID-Metadaten-Dokument
von Claude Code (`https://claude.ai/oauth/claude-code-client-metadata`) nur `http://localhost/callback` und
`http://127.0.0.1/callback` (ohne Port) führt. Claude Code und der Inspector lauschen auf einem freien Port.

## Gemessenes Metadaten-Dokument (12.12.2026, öffentlich)
```json
{"client_id":"https://claude.ai/oauth/claude-code-client-metadata","client_name":"Claude Code","client_uri":"https://claude.ai",
 "redirect_uris":["http://localhost/callback","http://127.0.0.1/callback"],"grant_types":["authorization_code","refresh_token"],
 "response_types":["code"],"token_endpoint_auth_method":"none"}
```
Kein `application_type` → oidc-provider setzt die Vorgabe `web`.

## Recherche: wie die Bibliothek das vorsieht (oidc-provider 9.13.3, `node_modules/oidc-provider/lib/models/client.js`)
- `redirectUriAllowed(value)` → `#redirectAllowed`: zuerst exakter Vergleich; ist `applicationType !== 'native'` → abgelehnt.
  Nur bei `native` greift `stripLoopbackPort`: `URL.parse`, Protokoll muss `http:` sein, `hostname` in `LOOPBACKS`
  (`localhost`, `127.0.0.1`, `[::1]`), dann wird nur der Port aus der rohen Adresse entfernt und der Rest zeichengleich
  mit den registrierten Adressen (ebenfalls ohne Port) verglichen. RFC 8252 §7.3 ist damit in der Bibliothek umgesetzt.
- `http://127.0.0.1@evil.example/...` → `hostname` = `evil.example` → nicht Loopback → abgelehnt. `localhost.evil.example`
  ebenso. Anderer Pfad → Rest nicht gleich → abgelehnt.
- `client_schema.js` (native): `http:` nur mit Loopback-Host, `https:` nicht auf Loopback — das Claude-Code-Dokument erfüllt das.
- Die Einstufung `native` kommt nur aus den Metadaten. Offizielle Stelle, Metadaten beim Anlegen des Clients anzupassen:
  `extraClientMetadata.validator(ctx, key, value, metadata)` (synchron, läuft in `processCustomMetadata` **vor** der Prüfung
  `#initialize`, auch für CIMD-Clients über `addClient`). Damit kann der Dienst `application_type = "native"` setzen, wenn
  **alle** `redirect_uris` Loopback-`http`-Adressen sind (= Definition einer nativen App nach RFC 8252 §7.3).
- Token-Endpunkt: oidc-provider vergleicht `redirect_uri` beim Tausch exakt mit der im Code gespeicherten Adresse
  → anderer Port scheitert ohne eigenes Zutun.

## Betroffene Stellen
- `server/src/oauth-provider.ts` (`configuration()`): Ergänzung `extraClientMetadata`; heute `allowFetch` nur claude.ai.
- `server/test/oauth-provider.test.ts`: CIMD-Fake (`cimd()`), Tests „cimd und resource streng“, voller Durchlauf.
- `Scripts/probe-vorbedingungen.sh`: heute nur `GET /health`; neuer Schritt `/oauth/auth` ohne Konto (303/400).
- `DOCS/probe/geraetelauf.md` Schritte 1–2 (Inspector-Befehl, Claude Code `/mcp`), `Tests/release/test-241-probe.sh`.
- Ausrollen: `henemm-infra/scripts/deploy-habits.sh` auf dem Server (Vorbild `DOCS/artifacts/feat-267-…/deploy-d1-dienst.txt`).
- `DOCS/claude-anmeldung-pruefliste.md` Zeile 4 (Rücksprung) fortschreiben.

## Alternativen
1. **(Empfehlung) `extraClientMetadata.validator` stuft reine Loopback-Clients als `native` ein** — nutzt die Bibliotheks-Logik.
2. `clientDefaults: { application_type: "native" }` — trifft auch den claude.ai-Web-Client (Einstufung falsch, breiter).
3. `Client.prototype.redirectUriAllowed` überschreiben — Eigenbau, umgeht die geprüfte Bibliothekslogik.

## Risiken
- Sicherheit: offene Weiterleitung, wenn der Vergleich lockerer würde als Port. Bibliothek vergleicht Rest zeichengleich.
- `extraClientMetadata` braucht mindestens eine Eigenschaft in `properties`; die gewählte darf keine echte Metadaten-Angabe sein.
- Claude Code sendet in Wirklichkeit evtl. `localhost` statt `127.0.0.1` oder eine andere Client-ID → in E2E messen.

## Analysis

**Art:** Bugfix im Dienst (`server/`), Bereich Anmeldung für `/mcp` (Epic #160, kein App-Code). Von Claude lieferbar: nicht betroffen (keine Lieferung, Voraussetzung für jede Lieferung über Claude Code).

**Root Cause:** `Client#redirectAllowed` (oidc-provider 9.13.3, `lib/models/client.js:487–502`) ignoriert den Loopback-Port nur bei `applicationType === 'native'`. Das Metadaten-Dokument von Claude Code nennt kein `application_type`; `#assign` (`lib/helpers/client_schema.js`) setzt die Vorgabe `web` → exakter Vergleich → `http://127.0.0.1:<port>/callback` = 400 `invalid_redirect_uri`.

**Ansatz (Variante A, bestätigt durch unabhängige Bewertung):** In `configuration()` `extraClientMetadata` mit genau einer Kunst-Eigenschaft (keine echte Metadaten-Angabe, Wert wird ignoriert) und synchronem `validator`: Stand im Dokument kein `application_type` und sind **alle** `redirect_uris` `http:` mit Host `localhost`, `127.0.0.1` oder `[::1]` (Prüfung per `URL.parse`/`hostname`), dann `metadata.application_type = "native"`. Reihenfolge belegt: Konstruktor `#assign` (Vorgaben + Dokument) → `processCustomMetadata` → `#initialize`; CIMD nutzt denselben Konstruktor (`client.js:382`). Danach greift `stripLoopbackPort` der Bibliothek (nur Port weg, Rest zeichengleich).

| Variante | App-Code | Risiko |
|---|---|---|
| A `extraClientMetadata.validator`, nur reine Loopback-Clients `native` | ~15 Zeilen in `oauth-provider.ts` | gering, Bibliothekslogik |
| B `clientDefaults.application_type = native` | 1 | mittel, zieht claude.ai-Web-Client mit |
| C `redirectUriAllowed` überschreiben | ~25 | hoch, Eigenbau |

**Nebenwirkungen von `native` (geprüft):**
- Consent-Check `native_client_prompt` (`prompts/consent.js:11–14`) verlangt immer eine Interaktion; der Dienst hat ohnehin die Produkt-Interaktion mit Apple + Consent (S5) → Durchlauf im Test bis Token-Tausch belegen.
- Refresh-TTL: `TTL.RefreshToken` ist feste Zahl (30 Tage, `oauth-provider.ts:23`) → keine Änderung.
- `issueRefreshToken` hängt nur an Grant-Typ und Auth-Methode → unverändert.
- claude.ai-Web-Client (https-Rücksprung) bleibt `web` → per Test belegen.

**Sicherheit:** `127.0.0.1@evil.example` → hostname `evil.example` → abgelehnt; `localhost.evil.example` abgelehnt; anderer Pfad/Query abgelehnt (Rest zeichengleich). Mischfall `https://evil/cb` + `http://localhost/cb` bleibt `web` (Gegenprobe). Token-Endpunkt vergleicht `redirect_uri` exakt mit der im Code gespeicherten Adresse → anderer Port scheitert (im Test messen).

**Betroffene Dateien:**
- MODIFY `server/src/oauth-provider.ts` (App-Code-Grenze unkritisch)
- MODIFY `server/test/oauth-provider.test.ts` (neuer Test „loopback-port“, `cimd()`-Fake um Loopback-Dokumente inkl. `[::1]` und Mischfall)
- MODIFY `Scripts/probe-vorbedingungen.sh` (Schritt `/oauth/auth` ohne Konto: freier Port → 303, Gegenproben → 400; nach Ausrollen)
- MODIFY `DOCS/probe/geraetelauf.md`, `Tests/release/test-241-probe.sh`, `DOCS/claude-anmeldung-pruefliste.md`
- CREATE Beleg E2E unter `DOCS/artifacts/feat-294-anmeldung-loopback/`

**Reihenfolge:** Dienst-Tests rot → Validator → unabhängige Sicherheitsprüfung → Ausrollen (`henemm-infra/scripts/deploy-habits.sh`) → Messung im Betrieb + Probe-Schritt → E2E Inspector und echtes Claude Code bis Apple-Seite (tatsächlich gesendete Rücksprungadresse protokollieren) → Plan/Doku → Grenze benennen (Apple-Anmeldung selbst ungeprüft bis Gerätelauf).

**Risiko:** Niedrig bis mittel (Sicherheitsrelevanz der Anmeldung; durch Bibliothekslogik und Gegenproben begrenzt).
