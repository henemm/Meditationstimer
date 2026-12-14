# Context: fix-307-ohne-scope (#307, zweite Runde)

## Auftrag

Tech Lead (Orchestrator), 2026-12-14: AC-17 von #307 gescheitert. Anmeldeversuch 06:46 MEZ mit Inspector/Claude Code
endet nach bestätigter Zustimmung mit `access_denied`, ohne Protokollzeile. Lokal nachstellen (kein `scope`,
`resource` gesetzt, `client_id` = Metadaten-Adresse von Claude Code, Loopback-Rücksprung, bestehende Sitzung,
Zustimmung bestätigt), Ursache im Provider belegen, mit zuerst rotem Test beheben, diese Ablehnung mit Grund
protokollieren (ohne Token, Code, Kennungen). Anmeldung über claude.ai darf nicht brechen. Nur `server/` und
`Contracts/`, Ausrollen gehört dazu.

## Befund aus #307 (Kommentar 2026-12-14 05:48Z)

Zugriffsfolge: `POST /mcp` 401 → `GET /oauth/auth?…` 303 → `GET /oauth/interaction/<uid>` 200 (Sitzung besteht,
direkt Zustimmungsseite) → `POST …/confirm` 303 → `GET /oauth/auth/<uid>` 303 → Rücksprung `error=access_denied`.
Anfrage ohne `scope`, mit `resource=https://habits.henemm.com/mcp`.

## Ursache (im Bibliothekscode belegt, Nachweis per Test folgt)

oidc-provider 9.13.3:

1. `lib/helpers/interaction_policy/prompts/consent.js` Z. 11–21 `native_client_prompt`: Claude Code meldet nur
   Loopback-Rücksprünge, unser `extraClientMetadata` (`server/src/oauth-provider.ts`) macht den Client `native`
   → Zustimmungsseite kommt immer.
2. `rs_scopes_missing` (consent.js ab Z. 64) vergleicht nur **angefragte** Scopes (`requestParamScopes`). Ohne
   `scope` ist die Liste leer → `missingResourceScopes` leer → `decideConsent` (`server/src/oauth-consent.ts`
   Z. 105–107) speichert einen Grant **ohne** Scope.
3. Fortsetzung `GET /oauth/auth/<uid>`: kein Prompt mehr offen → `lib/actions/authorization/interactions.js`
   Z. 66–74: weder OIDC- noch Resource-Scope gefiltert nach `requestParamScopes` gewährt →
   `AccessDenied('… no scope was granted')`.
4. Fehler geht über `lib/shared/authorization_error_handler.js` Z. 27–29: `provider.emit('authorization.error')`,
   den der Dienst nicht abonniert → keine Protokollzeile (`server/src/main.ts` `mountIssuer` hört nur auf
   `server_error` und `error`).

claude.ai: schickt `scope=habits offline_access` (so in `server/test/anmeldung.test.ts` `webSignIn`), Client ist
`web` (https-Rücksprung) → Grant mit `habits` → kein Abbruch. Erklärt, warum claude.ai geht und Claude Code nicht.

## Betroffene Dateien

- `server/src/oauth-provider.ts`: Middleware in `createProvider` (Vorgabe-Scope, wenn die Anfrage keinen trägt).
- `server/src/main.ts` `mountIssuer`: Abo auf `authorization.error` mit fester Protokollzeile.
- Tests: `server/test/anmeldung.test.ts` (Gesamtweg mit Wegwerf-Postgres und gefälschtem Apple/claude.ai-fetch),
  `server/test/oauth-interaction.test.ts` (`fixedEvent`-Prüfer der Protokollzeilen).
- Doku: `docs/specs/infra/oauth-ablehnung-protokoll.md` (Spec der ersten Runde), `DOCS/claude-anmeldung-pruefliste.md`.

## Ähnliche Lösungen

- `oauth return denied: <art>=<grund>` mit geschlossener Grundliste (`server/src/oauth-return.ts` Z. 85–103) als
  Muster für die neue Zeile.
- Test-Muster für den ganzen Weg: `webSignIn`/`confirm`/`follow` in `server/test/anmeldung.test.ts`.

## Risiken

- Die Vorgabe darf eine **angegebene** Scope-Liste nie verändern (claude.ai bleibt wortgleich).
- Nur GET auf `/oauth/auth` wird ergänzt; POST-Anfragen liest die Bibliothek selbst (Body), Claude Code nutzt GET.
- Refresh-Token hängt nicht an `offline_access` (`issueRefreshToken` im Dienst), Vorgabe `habits` reicht.

## Analysis

### Art und Ziel

Bugfix im Dienst (Bereich: Anbindung Claude ↔ Healthy Habits, kein App-Baustein). Claude Code/Inspector kommen
nach bestätigter Zustimmung nicht an, weil ihre Anmeldeanfrage keinen `scope` trägt.

### Root Cause (belegt, Codestellen in dieser Sitzung erneut gelesen)

- `oidc-provider/lib/actions/authorization/interactions.js` Z. 65–74: ohne offenen Prompt wird geprüft, ob ein
  **angefragter** Scope (`requestParamScopes`) gewährt ist; leer → `AccessDenied('… no scope was granted')`.
- Unsere Zustimmung (`server/src/oauth-consent.ts` Z. 110) gewährt nur `missingResourceScopes`, die ebenfalls aus den
  angefragten Scopes stammen → ohne `scope` bleibt der Grant leer.
- `oidc-provider/lib/shared/authorization_error_handler.js` Z. 27–29: `err.expose` → `authorization.error`;
  `server/src/main.ts` Z. 185–187 hört nur auf `server_error`/`error` → keine Protokollzeile.

### Ansatz (Empfehlung)

1. `createProvider` (`server/src/oauth-provider.ts`): Middleware vor der Bibliothek — nur `GET` auf den
   Autorisierungspfad ohne `scope`-Parameter (fehlend oder leer) bekommt `scope=habits` angehängt. Eine angegebene
   Liste bleibt unangetastet (claude.ai wortgleich). Die Fortsetzung `GET /oauth/auth/<uid>` liest die gespeicherten
   Parameter der Interaktion und braucht nichts.
2. `mountIssuer` (`server/src/main.ts`): Abo auf `authorization.error` mit fester Zeile
   `oauth authorization refused: <grund>` aus geschlossener Liste (`access_denied`, `invalid_request`,
   `invalid_scope`, `invalid_client`, `invalid_redirect_uri`, `invalid_target`, `login_required`,
   `consent_required`, sonst `other`), nur der Fehlercode, nie Beschreibung, Token, Code, Kennungen.

### Alternativen

- **A (verworfen): Scope erst in der Zustimmung gewähren** (`decideConsent` gibt `habits` auch ohne Anfrage). Reicht
  nicht: `interactions.js` filtert den Grant nach den *angefragten* Scopes, der Abbruch bliebe.
- **B (verworfen): Client-Metadaten-Vorgabe `scope`** im Client-Dokument — die Bibliothek setzt daraus keinen
  Anfrage-Scope; zudem liefert Claude Code das Dokument, wir nicht.
- **C (verworfen): Bibliothek patchen** — bricht bei jedem Update, nicht etablierte Praxis.
- Kippen würde die Empfehlung, wenn die Bibliothek eine Vorgabe für fehlende Scopes einführt (dann Konfiguration statt
  Middleware).

### Tests (erster roter Test)

- `server/test/anmeldung.test.ts`: ganzer Weg **ohne** `scope`, `resource` gesetzt, `client_id` = Metadaten-Adresse,
  Loopback-Rücksprung, bestehende Sitzung, Zustimmung bestätigt → Rücksprung mit `code`, Tausch gegen Token,
  `/mcp` antwortet. Heute rot (`error=access_denied`).
- Gegenprobe: claude.ai-Weg mit `scope=habits offline_access` unverändert grün; Anfrage mit fremdem Scope wird
  nicht umgeschrieben.
- Protokoll: erzwungene Ablehnung schreibt genau `oauth authorization refused: access_denied`, ohne Kennungen.

### Umfang und Risiko

2 Quelldateien (~30 Zeilen), 1–2 Testdateien, Spec/Doku. Risiko niedrig bis mittel: Anmeldeweg im Betrieb; claude.ai
wird durch Gegenprobe abgesichert. Keine App-Änderung, keine neue Abhängigkeit, keine Berechtigung.

### Ausrollen

henemm-infra `deploy-habits.sh` mit `HH_COMMIT`; im selben Änderungssatz `FREIGEGEBENER_STAND` in
`tests/test_habits_betrieb_56.py` (henemm-infra#700). PO-Freigabe des Stands kommt über den Tech Lead. Danach AC-16;
AC-17 macht der Tech Lead mit Henning.
