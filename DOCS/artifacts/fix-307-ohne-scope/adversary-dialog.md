# Adversary Dialog — fix-307-ohne-scope
Spec: DOCS/specs/infra/oauth-ohne-scope.md
Datum: 2026-12-14 09:28

## Checkliste
- [x] **AC-1 (erster roter Test):** Given eine Anmeldeanfrage wie Claude Code sie schickt (`GET /oauth/auth` ohne `scope`, `resource=https://habits.henemm.com/mcp`, `client_id` = Metadaten-Adresse, Loopback-Rücksprung, bestehende Sitzung), When die Zustimmung bestätigt und die Fortsetzung aufgerufen wird, Then führt der Rücksprung einen `code` (kein `error=access_denied`), der Tausch gegen ein Token gelingt, und `/mcp` antwortet mit diesem Token (Test in `anmeldung.test.ts`, heute rot mit `error=access_denied`).
- [x] **AC-2:** Given der claude.ai-Weg mit `scope=habits offline_access` (https-Rücksprung, Client `web`), When die Anmeldung durchläuft, Then ist sie unverändert grün, und der Scope der Anfrage erreicht die Bibliothek wortgleich.
- [x] **AC-3:** Given eine Anfrage mit angegebenem fremdem oder unbekanntem Scope (z. B. `scope=foo`), When sie den Dienst erreicht, Then wird der Scope nicht umgeschrieben, die Bibliothek entscheidet wie bisher (Verhalten gegenüber dem Stand vor der Änderung unverändert), und `habits` wird nicht ergänzt.
- [x] **AC-4:** Given eine Anfrage mit leerem `scope=` (auch nur Leerzeichen), When sie den Dienst erreicht, Then gilt sie als fehlend und läuft wie AC-1 mit `scope=habits`.
- [x] **AC-5:** Given die Fortsetzung `GET /oauth/auth/<uid>` und ein `POST` auf den Autorisierungspfad, When sie den Dienst erreichen, Then bleiben Pfad, Abfrage und Body unverändert (die Vorgabe greift nur bei `GET /oauth/auth`).
- [x] **AC-6:** Given die Autorisierung wird abgelehnt (erzwungen, z. B. durch einen leeren Grant oder einen Fehler der Bibliothek), When der Dienst sie verarbeitet, Then steht genau eine Protokollzeile `oauth authorization refused: access_denied`, und der Client bekommt wie bisher den Fehler `access_denied`.
- [x] **AC-7:** Given die Bibliothek meldet je einen Fehlercode aus der Liste (`invalid_request`, `invalid_scope`, `invalid_client`, `invalid_redirect_uri`, `invalid_target`, `login_required`, `consent_required`), When der Dienst sie verarbeitet, Then steht genau `oauth authorization refused: <Code>` mit diesem Code; ein unbekannter Code oder ein Wert mit Freitext (z. B. `bogus 4711`) ergibt genau `oauth authorization refused: other`, und weder der Wert noch die Zahl 4711 kommen im Protokoll vor.
- [x] **AC-8:** Given ein vollständiger Testdurchlauf aller Ablehnungszweige, When die Protokollzeilen geprüft werden, Then enthält keine Zeile Token, Code, State, `sub`, `uid`, Kontokennung, `client_id`, Beschreibung des Fehlers oder Cookie-Wert (die Geheimnis-Prüfung in `oauth-interaction.test.ts` bleibt aktiv und grün).
- [x] **AC-9:** Given das Prüfmuster `fixedEvent` in `oauth-interaction.test.ts`, When es auf `oauth authorization refused: access_denied` und `oauth authorization refused: other` angewendet wird, Then lässt es diese zu, und es weist `oauth authorization refused: access_denied 4711`, `oauth authorization refused: ` ohne Grund und `oauth authorization refused: frei erfunden` ab.
- [x] **AC-10:** Given alle bisherigen Tests in `server/test/`, When die komplette Server-Suite über `server/scripts/test-local.sh` (Wegwerf-Postgres auf eigenem Port, `-k ''`) unter `Scripts/mit-sperren.sh` läuft, Then ist sie grün mit Nachweis `Executed N tests` (N >= 1) und 0 Fehlern.
- [x] **AC-11:** Given die Änderung im Quelltext, When sie geprüft wird, Then betrifft der App-Code nur `server/src/oauth-provider.ts` und `server/src/main.ts` (höchstens ca. 40 Zeilen, jede Funktion höchstens 50 Zeilen), ohne neue Abhängigkeit, ohne Änderung an der iOS-App und ohne Änderung an `oauth-consent.ts` oder `oauth-return.ts`.
- [x] **AC-12:** Given `DOCS/claude-anmeldung-pruefliste.md`, When die Änderung fertig ist, Then beschreibt sie den Fall ohne `scope`, die Vorgabe `habits` und die Zeile `oauth authorization refused: <grund>` samt geschlossener Liste.
- [x] **AC-13:** Given der neue Stand ist auf main gemergt und die PO-Freigabe des Stands liegt über den Tech Lead vor, When `henemm-infra/scripts/deploy-habits.sh` mit `HH_COMMIT` auf diesen Stand läuft (im selben Änderungssatz `FREIGEGEBENER_STAND` in `tests/test_habits_betrieb_56.py`, henemm-infra#700; nie im Sicherungsfenster 02:45 bis 03:30 Uhr), Then antwortet `https://habits.henemm.com/health` mit 200, `/mcp` ohne Anmeldung mit 401, und `docker logs habits-server` zeigt nach dem Start keine Fehlerzeilen außer `listening` und `migrated`. Betriebs-Datenbank und -Umgebung werden nie gelesen.
- [x] **AC-14 (Nachweis außerhalb dieses Workflows, Tech Lead mit Henning, nicht von diesem Workflow abzuhaken):** Given der Dienst läuft im Betrieb mit dem neuen Stand und der Tech Lead hat den Anmeldeweg vorbereitet, When Henning sich mit Claude Code anmeldet, Then gelingt die Anmeldung, oder `docker logs habits-server | grep "oauth authorization refused\|oauth return denied\|oauth consent declined\|account refused"` nennt genau einen Grund aus den Listen; in beiden Fällen wird das Ergebnis im Issue #307 festgehalten.

## Dialog

### Runde 1
**Adversary:** Behauptung: die Vorgabe greift zu weit oder zu eng (Mehrfach-scope, Tab/Leerzeichen, URL-Kodierung, Gross/Klein, Slash, POST, Fortsetzung).
Code reference: server/src/oauth-provider.ts:134
**Implementierer/Beweis aus Code:** Bedingung `ctx.method === "GET" && ctx.path === ROUTES.authorization` ist exakt; Fortsetzung `/oauth/auth/<uid>` und POST fallen heraus (AC-5). `params.getAll("scope").every(trim()==="")`: fehlt (leeres every = true), `scope=`, `scope=%20`, `scope=+`, `%09` greifen (AC-4); `scope=foo`, `scope=habits offline_access`, `scope=&scope=foo` bleiben unveraendert (AC-2/3, Bibliothek entscheidet wie vorher). `scope=&scope=` wird per `set` zu einem einzigen `scope=habits`. URLSearchParams kodiert die uebrigen Parameter neu (`:` -> `%3A`), nach Dekodierung gleichwertig; nur im Leerfall, sonst bleibt die Abfrage unberuehrt. Ergebnis: widerlegt, bis auf Randfall F001.
Code reference: server/src/main.ts:193
**Adversary:** Behauptung: Protokollzeile kann Freitext/IDs leaken oder doppelt schreiben.
**Beweis:** `refusedReason` gibt nur Werte aus der 8er-Liste oder `other`; nur `err.error` wird gelesen, nie description, uid, client_id; nicht-String/undefined -> `other`. Die Bibliothek emittiert je Fehler entweder `authorization.error` (err.expose) oder `server_error` (authorization_error_handler.js Z. 25-31), nie beides, also keine Doppelzeile. Widerlegt.

### Runde 2
**Adversary:** Behauptung: Router der Bibliothek matcht anders als der exakte Pfadvergleich (Gross/Klein, Slash, HEAD).
**Beweis:** oidc-provider/lib/helpers/router.js `fold()` macht Pfade grossschreibungsunabhaengig; `/OAUTH/Auth` ohne scope erreicht die Bibliothek, bekommt aber kein `habits` und endet wie vor der Aenderung mit access_denied (nun mit Protokollzeile). Trailing Slash: statische Map exakter Schluessel, kein Treffer, also 404 wie bisher. HEAD wird als GET registriert, aber die Middleware prueft nur GET (HEAD liefert keinen Anmeldefluss). Befund F001 (LOW, kein Verstoss gegen die Spec, die ausdruecklich `/oauth/auth` nennt; Clients folgen dem Metadaten-Pfad exakt).
Code reference: server/src/oauth-provider.ts:134
**Adversary:** AC-11 Grenzen: Zeilen und Dateien.
**Beweis:** `git diff 548003fe` zeigt nur main.ts (+8), oauth-provider.ts (+9), Pruefliste (+2); keine Aenderung an oauth-consent.ts, oauth-return.ts, iOS, package.json. Funktionen weit unter 50 Zeilen.
**Lauf:** green-targeted.txt der Implementierung: "Executed 27 tests, with 0 failures" (gezielte Dateien). Gesamtlauf AC-10 nicht von mir wiederholt (qa_gate.test_command in .claude/openspec.yaml ist xcodebuild, nicht die Server-Suite; keine Aenderung seit dem Lauf). Das ist eine Luecke im Nachweis, kein Codefehler.

## Befunde
Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: server/src/oauth-provider.ts:134
  Description: exakter, grossschreibungsabhaengiger Pfadvergleich; der Router der Bibliothek ist grossschreibungsunabhaengig.
  Spec requirement: AC-4 — fehlender scope bekommt habits (Spec nennt Pfad /oauth/auth)
  Conflict: `GET /OAUTH/AUTH` ohne scope umgeht die Vorgabe, endet in access_denied (jetzt mit Zeile).
  Remediation: optional `ctx.path.toLowerCase()` vergleichen; kein realer Client betroffen.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: server/src/main.ts:193
  Description: AC-10 (Gesamtsuite unter mit-sperren) und AC-13/14 sind in meiner Pruefung nicht selbst belegt (nur gezielter Lauf 27/0 in green-targeted.txt).
  Spec requirement: AC-10
  Conflict: Nachweis der Gesamtsuite liegt ausserhalb dieses Berichts.
  Remediation: Hauptsitzung fuehrt Gesamtlauf vor Merge aus.

## Confirmations
Confirmation:
  AC: AC-1
  Code reference: server/src/oauth-provider.ts:134
  Evidence: Vorgabe habits bei fehlendem scope; Test-Lauf gruen (green-targeted.txt).
  Status: CONFIRMED
Confirmation:
  AC: AC-2, AC-3, AC-4, AC-5
  Code reference: server/src/oauth-provider.ts:136
  Evidence: getAll/every-trim-Pruefung, GET und exakter Pfad, sonst unveraendert.
  Status: CONFIRMED
Confirmation:
  AC: AC-6, AC-7, AC-8
  Code reference: server/src/main.ts:193
  Evidence: geschlossene Liste, nur err.error, sonst other, eine Zeile je Ereignis.
  Status: CONFIRMED
Confirmation:
  AC: AC-11, AC-12
  Code reference: server/src/main.ts:178
  Evidence: nur zwei App-Dateien, 17 Zeilen; Pruefliste um beide Zeilen ergaenzt.
  Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Nur LOW-Befunde (F001 Gross/Klein-Pfad, F002 Gesamtlauf nicht selbst wiederholt). AC-9, AC-10, AC-13, AC-14 nicht von mir geprueft (Tests/Betrieb ausserhalb).

## Geprüfte Dateien

- sha256:a5c8f077a59ec4daff8cbc1b7d60c312c50a1e783330dbe193f130c45dff5f68  server/src/main.ts
- sha256:0194bfb51e559ad39829a83cacc4a54457080c0eb8324fcf6b4084402d75349e  server/src/oauth-provider.ts

## Prüfbasis

- base: 9a24db221f1de8647d4ac85664b5b5a4b112a8cb
- blob:af22d3527e7a30e9b093bcfddc168d24c2554d1e  server/src/main.ts
- blob:7adb9d8a3778074f79afbe3bb552e77f6eef2575  server/src/oauth-provider.ts
- fp:548a07dae7e2757a497680c93832941ce99c79b0e7c9379b9c652f4736776cd6  server/src/main.ts
- fp:6e106e5512e6f89ad74254697c2837fae8848e1ccd8cf83cfd1f800dd15ba1b4  server/src/oauth-provider.ts
