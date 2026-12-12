---
entity_id: dienst-anmeldung-loopback
type: bugfix
created: 2026-12-12
updated: 2026-12-12
status: draft
workflow: feat-294-anmeldung-loopback
---

# Dienst: Loopback-Rücksprung mit freiem Port (Issue #294)

## Approval

- [ ] Approved

## Purpose

Claude Code und der MCP Inspector lauschen für den Rücksprung der Anmeldung auf einem freien Port (`http://127.0.0.1:<port>/callback`). Der Dienst (`server/`, Anmeldung für `/mcp`) lehnt das heute mit 400 `invalid_redirect_uri` ab, weil das Metadaten-Dokument von Claude Code die Adressen ohne Port führt und keine `application_type` nennt. Die Spec macht reine Loopback-Clients zu nativen Clients im Sinn von RFC 8252 §7.3, sodass die Bibliothek nur den Port ignoriert, und weist das im Betrieb und mit echten Clients bis zur Apple-Anmeldeseite nach.

## Source

- **File:** `server/src/oauth-provider.ts`
- **Identifier:** `configuration()` (Ergänzung `extraClientMetadata`)
- **Grundlage:** `DOCS/context/feat-294-anmeldung-loopback.md` (Abschnitt Analysis, Variante A); oidc-provider 9.13.3, `lib/models/client.js` (`redirectUriAllowed`, `stripLoopbackPort`), `lib/helpers/client_schema.js`
- **Auslöser:** Befund aus S14 (#241), Epic #160

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| oidc-provider 9.13.3 | library | `extraClientMetadata.validator`, `stripLoopbackPort` bei `application_type = native` |
| `https://claude.ai/oauth/claude-code-client-metadata` | extern, öffentlich | Metadaten-Dokument von Claude Code (nur `http://localhost/callback`, `http://127.0.0.1/callback`) |
| `server/test/oauth-provider.test.ts` (`cimd()`-Fake) | test | Vorhandene Testbasis für Client-ID-Metadaten und vollen Durchlauf |
| `henemm-infra/scripts/deploy-habits.sh` | script (Server) | Ausrollen; Vorbild `DOCS/artifacts/feat-267-…/deploy-d1-dienst.txt` |
| `Scripts/probe-vorbedingungen.sh`, `Tests/release/test-241-probe.sh` | script | Probe der Vorbedingungen und ihr Test |
| `DOCS/probe/geraetelauf.md`, `DOCS/claude-anmeldung-pruefliste.md` | doc | Gerätelauf-Ablauf und Prüfliste |
| MCP Inspector (`--client-metadata-url`, `MCP_AUTO_OPEN_ENABLED=true`), Claude Code (`claude mcp add --transport http`) | extern | E2E-Clients ohne Hennings Konto |
| Epic #160, Issue #241 | issue | Zusammenhang; Gerätelauf (Apple-Anmeldung) bleibt dort |

## Scope

### Affected Files
| File | Change Type | Description |
|------|-------------|-------------|
| server/src/oauth-provider.ts | MODIFY | `extraClientMetadata` mit einer Kunst-Eigenschaft und synchronem `validator` (ca. 15 Zeilen) |
| server/test/anmeldung-rand.test.ts | MODIFY | Test Nr. 13 schrieb die Ablehnung des Ports fest (alter Fehler); umgedreht: freier Port → 303 zur Anmeldung, anderer Pfad → 400 |
| server/test/oauth-provider.test.ts | MODIFY | Neue Tests „loopback-port“, `cimd()`-Fake um Loopback-Dokumente inkl. `[::1]` und Mischfall; zuerst rot |
| Scripts/probe-vorbedingungen.sh | MODIFY | Schritt `/oauth/auth` ohne Konto: freier Port → 303, Gegenproben → 400 |
| DOCS/probe/geraetelauf.md | MODIFY | Wörtliche Inspector-Befehle und Probe |
| Tests/release/test-241-probe.sh | MODIFY | Probe-Test auf den neuen Schritt erweitert, grün |
| DOCS/claude-anmeldung-pruefliste.md | MODIFY | Zeile Rücksprung fortgeschrieben |
| DOCS/artifacts/feat-294-anmeldung-loopback/ | CREATE | Belege (Messung im Betrieb, E2E Inspector, E2E Claude Code), ohne Zugangsdaten |
| Betrieb `https://habits.henemm.com` | ausrollen | per `henemm-infra/scripts/deploy-habits.sh` auf dem Server, kein Code in henemm-infra |

### Estimated Changes
- Files: 6 geändert, 1 Beleg-Ordner neu
- LoC: ca. +150/-5 (überwiegend Tests)

## Implementation Details

**Root Cause:** `redirectAllowed` (oidc-provider `client.js:487–502`) ignoriert den Loopback-Port nur bei `applicationType === 'native'`. Das Dokument von Claude Code nennt keine `application_type`, die Bibliothek setzt `web`, der Vergleich ist exakt, `http://127.0.0.1:<port>/callback` fällt durch.

**Ansatz (Variante A):** In `configuration()` kommt `extraClientMetadata` mit genau einer Kunst-Eigenschaft (keine echte Metadaten-Angabe, ihr Wert wird ignoriert; die Bibliothek verlangt mindestens eine Eigenschaft in `properties`) und einem synchronen `validator`. Der `validator` läuft in `processCustomMetadata` vor `#initialize`, auch für Client-ID-Metadaten-Clients über `addClient`. Er setzt `metadata.application_type = "native"` nur, wenn

1. das Dokument kein `application_type` nennt und
2. **alle** `redirect_uris` per `URL.parse` Protokoll `http:` haben und `hostname` genau `localhost`, `127.0.0.1` oder `[::1]` ist.

Den Rest übernimmt `stripLoopbackPort` der Bibliothek: nur der Port fällt weg, alles andere (Pfad, Query) muss zeichengleich zur registrierten Adresse sein. **Kein Eigenbau des Vergleichs.** Der Token-Endpunkt vergleicht `redirect_uri` exakt mit der im Code gespeicherten Adresse, ein anderer Port scheitert dort ohne eigenes Zutun.

**Nebenwirkungen von `native` (geprüft):** Der Consent-Check `native_client_prompt` verlangt immer eine Interaktion; der Dienst hat ohnehin Apple- und Consent-Interaktion (S5), im Test bis zum Token-Tausch belegt. Refresh-TTL (fest 30 Tage) und `issueRefreshToken` bleiben unverändert. Der claude.ai-Web-Client (https-Rücksprung) bleibt `web`.

**Verworfene Alternativen:**
- **B** `clientDefaults.application_type = "native"`: zieht auch den claude.ai-Web-Client mit, Einstufung falsch und breiter (Risiko mittel).
- **C** `Client.prototype.redirectUriAllowed` überschreiben: Eigenbau, umgeht die geprüfte Bibliothekslogik, ca. 25 Zeilen (Risiko hoch).

**Reihenfolge:** Tests rot → Validator → Tests grün → unabhängige Sicherheitsprüfung → Ausrollen → Messung im Betrieb und Probe-Schritt → E2E Inspector und Claude Code bis Apple-Seite (tatsächlich gesendete Rücksprungadresse protokollieren) → Doku und Prüfliste → Grenze benennen.

**Grenzen des Auftrags:** Kein Gerät. Nichts gegen Hennings Konto. Keine Zugangsdaten in Dateien, Belegen oder Nachrichten. Am Betrieb nur Aufrufe ohne Anmeldung (`/health`, `/oauth/auth`, öffentliche Auskunftsseiten). Keine dynamische Registrierung.

**Risiken:** Offene Weiterleitung, falls der Vergleich lockerer würde als der Port (durch Bibliothekslogik und Gegenproben begrenzt). Claude Code sendet evtl. `localhost` statt `127.0.0.1` oder eine andere Client-ID: wird im E2E gemessen und protokolliert.

## Test Plan

### Automated Tests (TDD RED)

In `server/test/oauth-provider.test.ts`, zuerst rot (Nachweis der Fehlschläge vor dem Validator):

- [ ] Test 1: GIVEN Loopback-Dokument mit `http://<host>/callback` für `localhost`, `127.0.0.1` und `[::1]` WHEN `/auth` mit freiem Port THEN Rücksprung angenommen (Weiterleitung, kein `invalid_redirect_uri`).
- [ ] Test 2: GIVEN dasselbe Dokument WHEN anderer Pfad, `https://evil.example/callback`, `http://localhost.evil.example/callback` oder `http://127.0.0.1@evil.example/callback` THEN abgelehnt (`invalid_redirect_uri`).
- [ ] Test 3: GIVEN Dokument mit `https://evil.example/cb` und `http://localhost/cb` WHEN `/auth` mit freiem Port THEN abgelehnt (bleibt `web`, Port nicht ignoriert).
- [ ] Test 4: GIVEN Dokument mit `https://claude.ai/api/mcp/auth_callback` WHEN `/auth` mit genau dieser Adresse THEN unverändert angenommen.
- [ ] Test 5: GIVEN Loopback-Dokument mit ausdrücklichem `application_type: "web"` WHEN `/auth` mit freiem Port THEN abgelehnt (nicht überschrieben).
- [ ] Test 6: GIVEN Loopback-Client WHEN voller Durchlauf bis Token-Tausch mit gleichem Port (inkl. Consent-Interaktion) THEN Token ausgestellt.
- [ ] Test 7: GIVEN Code mit Port A WHEN Token-Tausch mit `redirect_uri` Port B THEN `invalid_grant` o. ä., kein Token.
- [ ] Test 8 (Betrieb): GIVEN ausgerollter Dienst WHEN `Tests/release/test-241-probe.sh` läuft THEN grün, einschließlich des neuen `/oauth/auth`-Schritts.

## Acceptance Criteria

Die sieben Punkte der Definition of Done aus Issue #294 sind so abgebildet: (1) Dienst AC-1, (2) Tests im Dienst zuerst rot AC-2 bis AC-9, (3) unabhängige Prüfung AC-10, (4) im Betrieb ausgerollt und ohne Konto gemessen samt Probe-Schritt AC-11 bis AC-13, (5) End-to-end Inspector und Claude Code bis zur Apple-Seite AC-14 und AC-15, (6) Plan korrigiert AC-16 (mit AC-13), (7) Grenze benannt AC-17; AC-18 gilt übergreifend.

- **AC-1:** Given `server/src/oauth-provider.ts` / When `configuration()` gelesen wird / Then enthält es `extraClientMetadata` mit genau einer Kunst-Eigenschaft und einem synchronen `validator`, der `application_type = "native"` nur setzt, wenn das Dokument keines nennt und alle `redirect_uris` `http:` mit Host `localhost`, `127.0.0.1` oder `[::1]` sind; der Vergleich der Adressen selbst bleibt bei oidc-provider (kein Überschreiben von `redirectUriAllowed`).
- **AC-2:** Given die Tests aus dem Test Plan sind geschrieben, der Validator fehlt noch / When `npm test` in `server/` läuft / Then sind die Tests für freien Port auf Loopback rot (Ausgabe im Beleg); nach dem Validator läuft die gesamte Server-Testsuite grün, ohne Regression.
- **AC-3:** Given ein Dokument mit Loopback-Adressen ohne Port / When `/auth` mit `http://localhost:<port>/callback`, `http://127.0.0.1:<port>/callback` und `http://[::1]:<port>/callback` (je ein freier Port) aufgerufen wird / Then wird jede Adresse angenommen und nicht mit 400 `invalid_redirect_uri` beantwortet.
- **AC-4:** Given dasselbe Loopback-Dokument / When der Rücksprung einen anderen Pfad, `https://` mit Fremdhost, `http://localhost.evil.example/callback` oder `http://127.0.0.1@evil.example/callback` nennt / Then lehnt der Dienst jeden dieser Fälle mit `invalid_redirect_uri` ab.
- **AC-5:** Given ein Dokument mit `https://evil.example/cb` und `http://localhost/cb` / When `/auth` mit `http://localhost:<port>/cb` aufgerufen wird / Then wird abgelehnt, weil der Client `web` bleibt und der Port nicht ignoriert wird.
- **AC-6:** Given das Dokument des claude.ai-Web-Clients / When `/auth` mit `https://claude.ai/api/mcp/auth_callback` aufgerufen wird / Then wird die Adresse unverändert angenommen, der Client bleibt `web`.
- **AC-7:** Given ein Loopback-Dokument mit ausdrücklichem `application_type` / When `/auth` mit freiem Port aufgerufen wird / Then überschreibt der Validator den Wert nicht und die Adresse mit anderem Port wird abgelehnt, wenn der Wert `web` ist.
- **AC-8:** Given ein Loopback-Client mit freiem Port / When der volle Durchlauf (Auth, Apple-Rückkehr im Test-Fake, Consent-Interaktion, Rücksprung mit Code, Token-Tausch mit demselben Port) läuft / Then wird ein Access-Token ausgestellt, und die erzwungene Consent-Interaktion von `native` ist im Test belegt.
- **AC-9:** Given ein Code, der mit Port A ausgestellt wurde / When der Token-Tausch `redirect_uri` mit Port B sendet / Then scheitert er ohne Token (exakter Vergleich am Token-Endpunkt, im Test gemessen).
- **AC-10:** Given der Validator und die Tests stehen / When eine unabhängige Sicherheitsprüfung (Adversary, Fokus offene Weiterleitung und Aufweichung des Vergleichs über Host-, Userinfo-, Pfad-, Query-, Fragment-, Großschreibungs- und Punycode-Tricks) läuft / Then ist das Ergebnis ohne offenen Befund oder jeder Befund ist behoben und per Test belegt; das Protokoll liegt unter `DOCS/artifacts/feat-294-anmeldung-loopback/`.
- **AC-11 (nachgelagert):** Given die Tests und die Sicherheitsprüfung sind grün / When der Dienst per `henemm-infra/scripts/deploy-habits.sh` auf dem Server ausgerollt wird (nicht im Backup-Fenster 02:45–03:30) / Then läuft der neue Stand, `https://habits.henemm.com/health` liefert 200 mit `"migrated":true`; Ausgabe als Beleg.
- **AC-12 (nachgelagert):** Given der ausgerollte Dienst / When ohne Konto `GET https://habits.henemm.com/oauth/auth` mit Claude-Code-Client-ID und freiem Loopback-Port aufgerufen wird / Then antwortet er 303 (Weiterleitung zur Anmeldung), und die Gegenproben (anderer Pfad, Fremdhost, `localhost.evil.example`, `127.0.0.1@evil.example`) antworten 400; Status und Adresse (ohne Zugangsdaten) im Beleg.
- **AC-13 (nachgelagert):** Given `Scripts/probe-vorbedingungen.sh` / When sie gegen den Betrieb läuft / Then enthält sie den Schritt `/oauth/auth` ohne Konto (freier Port → 303, Gegenproben → 400), und `Tests/release/test-241-probe.sh` ist grün.
- **AC-14 (nachgelagert):** Given der ausgerollte Dienst, kein Konto von Henning / When der MCP Inspector mit `--client-metadata-url` und `MCP_AUTO_OPEN_ENABLED=true` gegen `https://habits.henemm.com/mcp` die Anmeldung anstößt / Then erreicht der Ablauf die Apple-Anmeldeseite (ohne Eingabe), die tatsächlich gesendete Rücksprungadresse und der Status stehen im Beleg unter `DOCS/artifacts/feat-294-anmeldung-loopback/`.
- **AC-15 (nachgelagert):** Given der ausgerollte Dienst, kein Konto von Henning / When echtes Claude Code (`claude mcp add --transport http …`, Anmeldung anstoßen) den Ablauf startet / Then erreicht es die Apple-Anmeldeseite (ohne Eingabe); die tatsächlich gesendete Rücksprungadresse (Host `localhost` oder `127.0.0.1`, Port, Pfad) und die verwendete Client-ID sind protokolliert, und ein Abweichen von der Annahme (etwa `localhost` statt `127.0.0.1`) ist benannt und durch Test oder Probe gedeckt.
- **AC-16 (nachgelagert):** Given die Ergebnisse aus AC-12 bis AC-15 / When die Doku gelesen wird / Then enthält `DOCS/probe/geraetelauf.md` die wörtlichen Inspector-Befehle und die Probe, und `DOCS/claude-anmeldung-pruefliste.md` ist in der Zeile Rücksprung fortgeschrieben (mit Verweis auf die Belege).
- **AC-17 (nachgelagert):** Given alle vorstehenden Kriterien erfüllt / When die Spec und die Doku die Grenze benennen / Then steht ausdrücklich: Die Apple-Anmeldung selbst (Eingabe bei Apple, Rückkehr in den Dienst, Konto) bleibt bis zum Gerätelauf ungeprüft; die E2E-Läufe enden an der Apple-Anmeldeseite.
- **AC-18 (nachgelagert):** Given alle Arbeit an diesem Issue / When Dateien, Belege und Ausgaben durchsucht werden / Then enthalten sie keine Zugangsdaten, es wurde kein Gerät benutzt, nichts gegen Hennings Konto und am Betrieb nur Aufrufe ohne Anmeldung ausgeführt, und es gibt keine dynamische Registrierung.

## Definition of Done

- [ ] AC-1 bis AC-18 erfüllt und belegt; Belege ohne Zugangsdaten unter `DOCS/artifacts/feat-294-anmeldung-loopback/`.
- [ ] Server-Testsuite grün, Tests zuerst rot belegt; unabhängige Sicherheitsprüfung ohne offenen Befund.
- [ ] Dienst im Betrieb ausgerollt, Messung ohne Konto (303/400) bestanden und als Schritt in `Scripts/probe-vorbedingungen.sh`.
- [ ] Inspector und echtes Claude Code erreichen ohne Hennings Konto die Apple-Anmeldeseite; gesendete Rücksprungadresse protokolliert.
- [ ] `DOCS/probe/geraetelauf.md` und Prüfliste fortgeschrieben, `Tests/release/test-241-probe.sh` grün; Tech Lead per herdr benachrichtigt; #241 bleibt offen.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Kleine Korrektur im Dienst über den von der Bibliothek vorgesehenen Erweiterungspunkt (`extraClientMetadata.validator`) nach RFC 8252 §7.3; keine neue Architektur. Alternativen B und C sind oben als verworfen begründet.

## Changelog

- 2026-12-12: Initial spec created (Variante A, 18 Acceptance Criteria)
- 2026-12-12 (GREEN): oidc-provider setzt `clientDefaults.application_type = "web"` vor dem `validator` ein (`client_schema.js` `#assign`), ein fehlender Wert war daher nicht von ausdrücklichem `web` zu unterscheiden. Deshalb zusätzlich `clientDefaults.application_type = null` (der Konfigurations-merge verwirft `undefined`); der `validator` setzt danach immer `web` oder `native`, Standard bleibt `web` (nicht Variante B). Randfall: ausdrückliches `application_type: null` im Dokument gilt als „nennt keins“. Alter Test `anmeldung-rand.test.ts` Nr. 13 schrieb den Fehler fest und ist umgedreht. AC-11 bis AC-18 als nachgelagert markiert: Ausrollen braucht den Stand auf main (`deploy-habits.sh` baut an festem Commit), Messung, E2E und Doku folgen darauf; sie halten den Abschluss auf, nicht die Übernahme.
