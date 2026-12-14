---
entity_id: oauth-ohne-scope
type: bugfix
created: 2026-12-14
updated: 2026-12-14
status: draft
workflow: fix-307-ohne-scope
---

# Dienst: Anmeldung ohne `scope` (Claude Code, Inspector) endet nicht mehr mit access_denied (Issue #307, zweite Runde)

## Approval

- [ ] Approved

## Purpose

Claude Code und Inspector melden sich am Habits-Dienst (`server/`, `/mcp`) mit einer Anmeldeanfrage ohne `scope` an. Nach bestätigter Zustimmung entsteht dadurch ein Grant ohne Scope, die Bibliothek bricht mit `access_denied` ab, und das Protokoll schweigt, weil der Dienst das Ereignis `authorization.error` nicht abonniert. Die Spec lässt eine fehlende oder leere Scope-Angabe auf `habits` ergänzen (eine angegebene Liste bleibt wortgleich), schreibt jede Ablehnung der Autorisierung als feste Zeile mit Grund aus einer geschlossenen Liste ins Protokoll und rollt den Dienst aus. Anmeldung über claude.ai darf nicht brechen.

## Source

- **File:** `server/src/oauth-provider.ts`
- **Identifier:** `createProvider` (neue Middleware vor der Bibliothek); zusätzlich `server/src/main.ts`, `mountIssuer` (Abo auf `authorization.error`, ab Z. 185 neben `server_error`/`error`)
- **Grundlage:** `DOCS/context/fix-307-ohne-scope.md` (Abschnitt Analysis, vom PO freigegeben); oidc-provider 9.13.3: `lib/actions/authorization/interactions.js` Z. 65 bis 74, `lib/helpers/interaction_policy/prompts/consent.js` (`native_client_prompt`, `rs_scopes_missing`), `lib/shared/authorization_error_handler.js` Z. 27 bis 29; `server/src/oauth-consent.ts` (`decideConsent`)
- **Auslöser:** AC-17 der ersten Runde (`DOCS/specs/infra/oauth-ablehnung-protokoll.md`) gescheitert: Versuch 2026-12-14 06:46 MEZ mit Inspector/Claude Code endet nach bestätigter Zustimmung mit `access_denied`, ohne Protokollzeile (Issue #307, Epic #160)

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| `server/src/oauth-consent.ts` | code | `decideConsent` gewährt nur angefragte Scopes; bleibt unverändert |
| `server/src/oauth-return.ts` | code | Zeilen `oauth return denied: …` der ersten Runde; bleibt unverändert |
| `server/test/anmeldung.test.ts` | test | Gesamtweg mit Wegwerf-Postgres und gefälschtem Apple/claude.ai-Abruf (`webSignIn`, `confirm`, `follow`) |
| `server/test/oauth-interaction.test.ts` | test | Prüfmuster `EVENTS`/`fixedEvent`, Geheimnis-Prüfung der Protokollzeilen |
| `server/scripts/test-local.sh` | script | Testlauf mit Wegwerf-Postgres auf eigenem Port (`-k ''`); schwere Läufe über `Scripts/mit-sperren.sh` |
| `DOCS/claude-anmeldung-pruefliste.md` | doc | Prüfliste um den Fall ohne `scope` und die neue Zeile ergänzen |
| `henemm-infra/scripts/deploy-habits.sh` | script (Server) | Ausrollen mit `HH_COMMIT`; Stand-Eintrag `FREIGEGEBENER_STAND` in `tests/test_habits_betrieb_56.py` (henemm-infra#700) |

## Scope

### Affected Files
| File | Change Type | Description |
|------|-------------|-------------|
| server/src/oauth-provider.ts | MODIFY | Middleware in `createProvider`: GET auf `/oauth/auth` ohne oder mit leerem `scope` bekommt `scope=habits` (ca. 20 Zeilen) |
| server/src/main.ts | MODIFY | Abo `authorization.error` in `mountIssuer`, feste Zeile mit Grund aus geschlossener Liste (ca. 15 Zeilen) |
| server/test/anmeldung.test.ts | MODIFY | Gesamtweg ohne `scope` (zuerst rot), Gegenproben claude.ai, fremder Scope, leerer `scope=`, erzwungene Ablehnung |
| server/test/oauth-interaction.test.ts | MODIFY | `fixedEvent` um die neue Zeile erweitern, positive und negative Fälle |
| DOCS/claude-anmeldung-pruefliste.md | MODIFY | Doku (kein App-Code, kein Test) |

### Estimated Changes
- Files: 2 App-Code, 2 Tests, 1 Doku
- LoC: App-Code ca. +30 bis +40, jede Funktion höchstens 50 Zeilen; Tests ca. +120
- Keine iOS-App-Änderung, keine neuen Abhängigkeiten, keine neuen Berechtigungen, keine Schemaänderung

## Implementation Details

**Ursache (belegt):** Ohne `scope` ist `requestParamScopes` leer. Der Client ist wegen Loopback-Rücksprung `native` (`extraClientMetadata`), also kommt immer die Zustimmungsseite. `rs_scopes_missing` vergleicht nur angefragte Scopes, `decideConsent` speichert deshalb einen Grant ohne Scope. Bei der Fortsetzung `GET /oauth/auth/<uid>` findet `interactions.js` keinen angefragten und gewährten Scope und wirft `AccessDenied` („no scope was granted“). Der Fehler geht als `authorization.error` hinaus, den der Dienst nicht abonniert. claude.ai schickt `scope=habits offline_access` mit https-Rücksprung (Client `web`) und ist deshalb nie betroffen.

**Fix 1, Scope-Vorgabe (`createProvider`):** Eine Middleware vor der Bibliothek ergänzt `scope=habits` in der Anfrage, wenn alle Bedingungen gelten: Methode `GET`, Pfad genau der Autorisierungspfad `/oauth/auth` (nicht die Fortsetzung `/oauth/auth/<uid>`, die die gespeicherten Parameter der Interaktion liest), `scope` fehlt oder ist leer (auch nur Leerzeichen). Jede angegebene Liste bleibt unverändert, auch eine fremde oder unbekannte (die Bibliothek lehnt sie wie bisher ab). POST wird nicht angefasst. Der Refresh-Token hängt nicht an `offline_access` (`issueRefreshToken` im Dienst), `habits` genügt.

**Fix 2, Protokollzeile (`mountIssuer`):** Abo auf `authorization.error`; jede Ablehnung schreibt genau eine Zeile `oauth authorization refused: <grund>`. Geschlossene Liste: `access_denied`, `invalid_request`, `invalid_scope`, `invalid_client`, `invalid_redirect_uri`, `invalid_target`, `login_required`, `consent_required`; alles andere (auch ein fehlender oder fremder Code) wird zu `other`. Verwendet wird allein der Fehlercode, nie Beschreibung, Token, Code, State, uid, sub, Kontokennung oder client_id.

**Prüfmuster:** `fixedEvent` in `oauth-interaction.test.ts` lässt die neue Zeile nur über geschlossene RegEx durch (feste Liste, kein `.+`) und weist Anhang, fehlenden Grund und Freitext ab.

**Doku:** `DOCS/claude-anmeldung-pruefliste.md` nennt den Fall „Anfrage ohne `scope`“, die Vorgabe `habits` und die Zeile `oauth authorization refused: <grund>`.

## Acceptance Criteria

- **AC-1 (erster roter Test):** Given eine Anmeldeanfrage wie Claude Code sie schickt (`GET /oauth/auth` ohne `scope`, `resource=https://habits.henemm.com/mcp`, `client_id` = Metadaten-Adresse, Loopback-Rücksprung, bestehende Sitzung), When die Zustimmung bestätigt und die Fortsetzung aufgerufen wird, Then führt der Rücksprung einen `code` (kein `error=access_denied`), der Tausch gegen ein Token gelingt, und `/mcp` antwortet mit diesem Token (Test in `anmeldung.test.ts`, heute rot mit `error=access_denied`).
- **AC-2:** Given der claude.ai-Weg mit `scope=habits offline_access` (https-Rücksprung, Client `web`), When die Anmeldung durchläuft, Then ist sie unverändert grün, und der Scope der Anfrage erreicht die Bibliothek wortgleich.
- **AC-3:** Given eine Anfrage mit angegebenem fremdem oder unbekanntem Scope (z. B. `scope=foo`), When sie den Dienst erreicht, Then wird der Scope nicht umgeschrieben, die Bibliothek entscheidet wie bisher (Verhalten gegenüber dem Stand vor der Änderung unverändert), und `habits` wird nicht ergänzt.
- **AC-4:** Given eine Anfrage mit leerem `scope=` (auch nur Leerzeichen), When sie den Dienst erreicht, Then gilt sie als fehlend und läuft wie AC-1 mit `scope=habits`.
- **AC-5:** Given die Fortsetzung `GET /oauth/auth/<uid>` und ein `POST` auf den Autorisierungspfad, When sie den Dienst erreichen, Then bleiben Pfad, Abfrage und Body unverändert (die Vorgabe greift nur bei `GET /oauth/auth`).
- **AC-6:** Given die Autorisierung wird abgelehnt (erzwungen, z. B. durch einen leeren Grant oder einen Fehler der Bibliothek), When der Dienst sie verarbeitet, Then steht genau eine Protokollzeile `oauth authorization refused: access_denied`, und der Client bekommt wie bisher den Fehler `access_denied`.
- **AC-7:** Given die Bibliothek meldet je einen Fehlercode aus der Liste (`invalid_request`, `invalid_scope`, `invalid_client`, `invalid_redirect_uri`, `invalid_target`, `login_required`, `consent_required`), When der Dienst sie verarbeitet, Then steht genau `oauth authorization refused: <Code>` mit diesem Code; ein unbekannter Code oder ein Wert mit Freitext (z. B. `bogus 4711`) ergibt genau `oauth authorization refused: other`, und weder der Wert noch die Zahl 4711 kommen im Protokoll vor.
- **AC-8:** Given ein vollständiger Testdurchlauf aller Ablehnungszweige, When die Protokollzeilen geprüft werden, Then enthält keine Zeile Token, Code, State, `sub`, `uid`, Kontokennung, `client_id`, Beschreibung des Fehlers oder Cookie-Wert (die Geheimnis-Prüfung in `oauth-interaction.test.ts` bleibt aktiv und grün).
- **AC-9:** Given das Prüfmuster `fixedEvent` in `oauth-interaction.test.ts`, When es auf `oauth authorization refused: access_denied` und `oauth authorization refused: other` angewendet wird, Then lässt es diese zu, und es weist `oauth authorization refused: access_denied 4711`, `oauth authorization refused: ` ohne Grund und `oauth authorization refused: frei erfunden` ab.
- **AC-10:** Given alle bisherigen Tests in `server/test/`, When die komplette Server-Suite über `server/scripts/test-local.sh` (Wegwerf-Postgres auf eigenem Port, `-k ''`) unter `Scripts/mit-sperren.sh` läuft, Then ist sie grün mit Nachweis `Executed N tests` (N >= 1) und 0 Fehlern.
- **AC-11:** Given die Änderung im Quelltext, When sie geprüft wird, Then betrifft der App-Code nur `server/src/oauth-provider.ts` und `server/src/main.ts` (höchstens ca. 40 Zeilen, jede Funktion höchstens 50 Zeilen), ohne neue Abhängigkeit, ohne Änderung an der iOS-App und ohne Änderung an `oauth-consent.ts` oder `oauth-return.ts`.
- **AC-12:** Given `DOCS/claude-anmeldung-pruefliste.md`, When die Änderung fertig ist, Then beschreibt sie den Fall ohne `scope`, die Vorgabe `habits` und die Zeile `oauth authorization refused: <grund>` samt geschlossener Liste.
- **AC-13:** Given der neue Stand ist auf main gemergt und die PO-Freigabe des Stands liegt über den Tech Lead vor, When `henemm-infra/scripts/deploy-habits.sh` mit `HH_COMMIT` auf diesen Stand läuft (im selben Änderungssatz `FREIGEGEBENER_STAND` in `tests/test_habits_betrieb_56.py`, henemm-infra#700; nie im Sicherungsfenster 02:45 bis 03:30 Uhr), Then antwortet `https://habits.henemm.com/health` mit 200, `/mcp` ohne Anmeldung mit 401, und `docker logs habits-server` zeigt nach dem Start keine Fehlerzeilen außer `listening` und `migrated`. Betriebs-Datenbank und -Umgebung werden nie gelesen.
- **AC-14 (Nachweis außerhalb dieses Workflows, Tech Lead mit Henning, nicht von diesem Workflow abzuhaken):** Given der Dienst läuft im Betrieb mit dem neuen Stand und der Tech Lead hat den Anmeldeweg vorbereitet, When Henning sich mit Claude Code anmeldet, Then gelingt die Anmeldung, oder `docker logs habits-server | grep "oauth authorization refused\|oauth return denied\|oauth consent declined\|account refused"` nennt genau einen Grund aus den Listen; in beiden Fällen wird das Ergebnis im Issue #307 festgehalten.

## Test Plan

- [ ] Unit Test (rot zuerst): Gesamtweg ohne `scope` wie Claude Code, bis Token und `/mcp` (AC-1)
- [ ] Unit Test: Gegenproben claude.ai-Weg, fremder Scope, leerer `scope=`, Fortsetzung und POST unverändert (AC-2 bis AC-5)
- [ ] Unit Test (rot zuerst): erzwungene Ablehnung schreibt genau `oauth authorization refused: access_denied`; jeder Code der Liste, unbekannter Code und Freitext „4711“ (AC-6, AC-7)
- [ ] Unit Test: `fixedEvent` mit geschlossener RegEx, positive und negative Fälle, Geheimnis-Prüfung (AC-8, AC-9)
- [ ] Regression: komplette Server-Suite über `server/scripts/test-local.sh` unter `Scripts/mit-sperren.sh`, `Executed N tests` (AC-10)
- [ ] Betrieb: Außenprüfung `/health` 200, `/mcp` 401, Containerprotokoll ohne Fehler nach dem Ausrollen (AC-13)
- [ ] Letzter Nachweis: echte Anmeldung mit Claude Code durch Tech Lead und Henning (AC-14, außerhalb des Workflows)
- UI-Test: nicht zutreffend, keine sichtbare App-Änderung

## Risiken und Grenzen

- Die Vorgabe darf eine angegebene Scope-Liste nie verändern; sonst bricht claude.ai. Abgesichert durch AC-2 und AC-3.
- Nur `GET /oauth/auth` wird ergänzt; die Bibliothek liest POST-Bodys selbst, Claude Code nutzt GET. Sollte ein Client per POST ohne `scope` anmelden, bleibt er betroffen, die neue Protokollzeile würde es zeigen (Folgeticket).
- Liegt hinter dem Scope-Fehler eine weitere Ursache (z. B. Apple-Einrichtung), zeigt das Protokoll sie jetzt mit Grund; AC-14 entscheidet.
- Ausrollen ist Teil des Auftrags; ein Fehler betrifft nur den Habits-Dienst, Rückfall auf das vorherige Image `habits-server:<sha>`.
- Fehlercodes der Bibliothek sind fremde Eingabe: nur Werte aus der festen Liste, alles andere `other`.

## Definition of Done

- [ ] AC-1 bis AC-13 erfüllt und belegt; Tests zuerst rot, dann grün (`Executed N tests`, N >= 1), unabhängige Gegenprüfung ohne offenen Befund.
- [ ] Kein Token, Code, State, sub, uid, client_id und kein Freitext im Protokoll (Gegenprobe „4711“ grün).
- [ ] claude.ai-Anmeldung unverändert grün (AC-2).
- [ ] Dienst im Betrieb ausgerollt, Außenprüfung bestanden; Ergebnis als Kommentar an #307; Tech Lead benachrichtigt.
- [ ] AC-14 (echte Anmeldung mit Claude Code) liegt beim Tech Lead mit Henning und wird nicht in diesem Workflow abgehakt.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Kleine Middleware vor der Bibliothek plus ein Ereignis-Abo; Ablauf und Antworten bleiben sonst gleich. Alternativen:
  - **A (verworfen): Scope erst in der Zustimmung gewähren** (`decideConsent` gibt `habits` auch ohne Anfrage). Reicht nicht, weil `interactions.js` den Grant nach den angefragten Scopes filtert; der Abbruch bliebe.
  - **B (verworfen): Vorgabe-`scope` im Client-Metadaten-Dokument.** Die Bibliothek setzt daraus keinen Anfrage-Scope, und Claude Code liefert das Dokument, nicht wir.
  - **C (verworfen): Bibliothek patchen.** Bricht bei jedem Update, keine etablierte Praxis.
  - Kippen würde die Empfehlung, wenn oidc-provider eine Vorgabe für fehlende Scopes einführt; dann Konfiguration statt Middleware.

## Changelog

- 2026-12-14: Initial spec created
