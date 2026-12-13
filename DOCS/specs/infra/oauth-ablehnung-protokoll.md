---
entity_id: oauth-ablehnung-protokoll
type: bugfix
created: 2026-12-13
updated: 2026-12-13
status: draft
workflow: fix-307-oauth-ablehnung
---

# Dienst: Jede Ablehnung der Anmeldung nennt ihren Grund im Protokoll (Issue #307)

## Approval

- [ ] Approved

## Purpose

Die Anmeldung von Claude Code und Inspector am Habits-Dienst (`server/`, `/mcp`) endet nach dem Apple-Fenster mit `access_denied`, und das Dienstprotokoll sagt nicht, warum: Alle Ablehnungszweige des Rückwegs von Apple und die Ablehnung auf der Zustimmungsseite sind still. Die Spec lässt jeden dieser Zweige genau eine feste Zeile mit einem Grund aus einer geschlossenen Liste schreiben (nie Token, Codes, Kennungen oder Freitext), rollt den Dienst aus und bereitet den letzten Nachweis mit einer echten Anmeldung vor. Der Ablauf selbst bleibt unverändert.

## Source

- **File:** `server/src/oauth-return.ts`
- **Identifier:** `outcome()` (Z. 86 bis 104) samt kleinem Helfer; zusätzlich `server/src/oauth-consent.ts`, `decideConsent` (Zweig `abort`, Z. 93 bis 95)
- **Grundlage:** `DOCS/context/fix-307-oauth-ablehnung.md` (Abschnitt Analysis, Variante A, vom PO freigegeben); `server/src/apple-client.ts` (`APPLE_ERRORS`, Gründe von `redeemCode`), `server/src/apple.ts` (Gründe von `verifyIdentityToken`)
- **Auslöser:** Befund aus #307 (Inspector 2.19.0: `initialize` und `tools/list` enden mit `access_denied`), Epic #160

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| `server/src/apple-client.ts` | code | liefert die Gründe der Einlösung (`unavailable`, `apple:<Name>`, `apple_status`, `malformed_response`); bleibt unverändert |
| `server/src/apple.ts` | code | liefert die Gründe der Token-Prüfung; bleibt unverändert |
| `server/test/oauth-return.test.ts` | test | deckt jeden Zweig von `outcome()` ab, heute mit `logged == []` |
| `server/test/oauth-interaction.test.ts` | test | Prüfmuster `EVENTS`/`fixedEvent` (Z. 176 bis 197), Ablehnen-Test (Z. ~845) |
| `server/scripts/test-local.sh` | script | Testlauf mit Wegwerf-Postgres; schwere Läufe über `Scripts/mit-sperren.sh` |
| `henemm-infra/scripts/deploy-habits.sh` | script (Server) | Ausrollen mit `HH_COMMIT`; kein Code in henemm-infra |

## Scope

### Affected Files
| File | Change Type | Description |
|------|-------------|-------------|
| server/src/oauth-return.ts | MODIFY | Präfix-Zeile mit Grund in jedem Ablehnungszweig von `outcome()`; kleiner Helfer mit Filter gegen feste Listen (ca. 30 Zeilen) |
| server/src/oauth-consent.ts | MODIFY | Zeile `oauth consent declined` im Zweig `abort` (ca. 3 Zeilen) |
| server/test/oauth-return.test.ts | MODIFY | Für jeden Zweig die exakte Zeile erwarten (heute `logged == []`); zuerst rot |
| server/test/oauth-interaction.test.ts | MODIFY | `EVENTS`/`fixedEvent` streng um die neuen Zeilen erweitern, Test für Ablehnen |

### Estimated Changes
- Files: 4 (2 App-Code, 2 Tests)
- LoC: App-Code ca. +40, Funktionen höchstens 50 Zeilen; Tests ca. +80
- Keine App-Änderung (iOS), keine neuen Abhängigkeiten, keine neuen Berechtigungen, keine Schemaänderung

## Implementation Details

Jeder Ablehnungszweig von `outcome()` schreibt über `deps.log` genau eine Zeile `oauth return denied: <grund>`. Geschlossene Listen der Gründe:

- `apple_error=<user_cancelled_authorize|other>` (Apple schickt `error` statt `code`)
- `no_web_client` (`webClientId` fehlt)
- `redeem=<unavailable|apple:<invalid_request|invalid_client|invalid_grant|unauthorized_client|unsupported_grant_type|invalid_scope>|apple_status|malformed_response|other>`
- `token=<malformed|alg|unknown_kid|keys_unavailable|signature|iss|aud|expired|iat|nonce|other>`
- `store_gone` (Konto während der Anmeldung gelöscht)

Die Zweige, die ein `temporarily_unavailable`-Ticket schreiben (`redeem=unavailable`, `token=keys_unavailable`), loggen ebenfalls. Weil die Gründe in den Typen als `reason: string` geführt werden und Apples `error` fremde Eingabe ist, läuft jeder Wert durch einen Filter gegen die feste Liste; was nicht darin steht, wird zu `other`. Auf der Zustimmungsseite schreibt „Ablehnen“ die Zeile `oauth consent declined`. Das bestehende `account refused` bleibt. Tickets, Antworten an den Client und der Ablauf bleiben gleich.

Das Prüfmuster in `oauth-interaction.test.ts` lässt die neuen Zeilen nur über geschlossene RegEx durch (feste Listen, kein `.+`), nimmt `oauth consent declined` und `account refused` auf, und die Gegenprobe „Ereignis mit Wert“ (`… 4711`) bleibt rot.

## Acceptance Criteria

- **AC-1:** Given Apple schickt im Formular `error=user_cancelled_authorize` statt `code`, When der Rückweg verarbeitet wird, Then steht genau eine Protokollzeile `oauth return denied: apple_error=user_cancelled_authorize`, und das Ticket ist weiterhin `access_denied`.
- **AC-2:** Given Apple schickt einen `error`-Wert mit Freitext (z. B. `bogus 4711`), When der Rückweg verarbeitet wird, Then steht genau die Zeile `oauth return denied: apple_error=other`, und weder der Wert noch die Zahl 4711 kommen im Protokoll vor.
- **AC-3:** Given `webClientId` ist in der Konfiguration nicht gesetzt, When der Rückweg einen `code` bekommt, Then steht genau die Zeile `oauth return denied: no_web_client`, ohne dass Apple angefragt wird.
- **AC-4:** Given Apple lehnt das Einlösen des Codes mit einem Namen aus `APPLE_ERRORS` ab (je ein Test für alle sechs Namen), When der Rückweg verarbeitet wird, Then steht genau die Zeile `oauth return denied: redeem=apple:<Name>` mit genau diesem Namen und das Ticket ist `access_denied`.
- **AC-5:** Given die Einlösung scheitert mit unbekanntem Apple-Status, kaputter Antwort oder unbekanntem Fehlernamen, When der Rückweg verarbeitet wird, Then steht `oauth return denied: redeem=apple_status`, `redeem=malformed_response` bzw. `redeem=other`, nie ein Wert aus Apples Antwort.
- **AC-6:** Given Apple ist beim Einlösen nicht erreichbar, When der Rückweg verarbeitet wird, Then steht `oauth return denied: redeem=unavailable` und das Ticket bleibt `temporarily_unavailable` (Verhalten unverändert).
- **AC-7:** Given die Prüfung des Identitäts-Tokens scheitert mit jedem der Gründe `malformed`, `alg`, `unknown_kid`, `signature`, `iss`, `aud`, `expired`, `iat`, `nonce` (je ein Test), When der Rückweg verarbeitet wird, Then steht genau `oauth return denied: token=<Grund>` mit diesem Grund und das Ticket ist `access_denied`.
- **AC-8:** Given Apples Schlüssel sind nicht abrufbar (`keys_unavailable`), When der Rückweg verarbeitet wird, Then steht `oauth return denied: token=keys_unavailable` und das Ticket bleibt `temporarily_unavailable`; ein Grund außerhalb der Liste ergibt `token=other`.
- **AC-9:** Given das Konto wird während der Anmeldung gelöscht (`storeRefreshToken` liefert false), When der Rückweg verarbeitet wird, Then steht genau `oauth return denied: store_gone` (der bisherige Test mit `logged == []` erwartet nun diese Zeile), und das Ticket nennt kein Konto.
- **AC-10:** Given ein Konto wird von der Tür abgewiesen (`admit` gibt null), When der Rückweg verarbeitet wird, Then steht weiterhin genau die Zeile `account refused` und keine zweite Ablehnungszeile.
- **AC-11:** Given der Nutzer tippt auf der Zustimmungsseite „Ablehnen“, When die Anfrage verarbeitet wird, Then steht genau die Zeile `oauth consent declined`, der Client bekommt wie bisher `access_denied`, und das Formular selbst (Felder, Freitext) kommt nicht ins Protokoll.
- **AC-12:** Given ein vollständiger Testdurchlauf aller Ablehnungszweige, When die Protokollzeilen geprüft werden, Then enthält keine Zeile Token, Code, State, `sub`, `uid`, Kontokennung oder Cookie-Wert (die Geheimnis-Prüfung in `oauth-interaction.test.ts` bleibt aktiv und grün).
- **AC-13:** Given das Prüfmuster `fixedEvent` in `oauth-interaction.test.ts`, When es auf `oauth return denied: redeem=apple:invalid_client`, `oauth consent declined` und `account refused` angewendet wird, Then lässt es diese zu, und es weist `oauth return denied: redeem=apple:invalid_client 4711`, `oauth return denied: token=` ohne Grund, `oauth return denied: frei erfunden` und `oauth consent declined 4711` ab.
- **AC-14:** Given alle Ablehnungszweige vor und nach der Änderung, When Tickets, HTTP-Antworten und Weiterleitungen verglichen werden, Then sind sie unverändert, und alle bisherigen Tests in `server/test/` bleiben grün (Lauf über `server/scripts/test-local.sh`, schwer über `Scripts/mit-sperren.sh`, Nachweis `Executed N tests` mit N >= 1 und 0 Fehlern).
- **AC-15:** Given die Änderung im Quelltext, When sie geprüft wird, Then betrifft sie nur `server/src/oauth-return.ts` und `server/src/oauth-consent.ts` (App-Code höchstens ca. 40 Zeilen, jede Funktion höchstens 50 Zeilen), ohne neue Abhängigkeiten und ohne Änderung an der iOS-App.
- **AC-16:** Given der neue Stand ist auf main gemergt, When `henemm-infra/scripts/deploy-habits.sh` mit `HH_COMMIT` auf diesen Stand läuft (nie im Sicherungsfenster 02:45 bis 03:30 Uhr), Then antwortet `https://habits.henemm.com/health` mit 200, `/mcp` ohne Anmeldung mit 401, und `docker logs habits-server` zeigt nach dem Start keine Fehlerzeilen außer `listening` und `migrated`.
- **AC-17 (Nachweis außerhalb dieses Workflows, Tech Lead mit Henning, nicht von diesem Workflow abzuhaken):** Given der Dienst läuft im Betrieb mit dem neuen Stand und der Tech Lead hat Dienst und Anmeldeweg so vorbereitet, dass ein Versuch genügt, When Henning einen echten Anmeldeversuch mit Apple macht, Then gelingt die Anmeldung, oder `docker logs habits-server | grep "oauth return denied\|oauth consent declined\|account refused"` nennt danach genau einen Grund aus den Listen; in beiden Fällen wird das Ergebnis im Issue #307 festgehalten.

## Test Plan

- [ ] Unit Test (rot zuerst): `oauth-return.test.ts` erwartet für jeden Zweig die exakte Zeile (AC-1 bis AC-10), darunter Freitext-Gegenprobe „4711“ (AC-2)
- [ ] Unit Test (rot zuerst): `oauth-interaction.test.ts` Ablehnen schreibt `oauth consent declined` (AC-11)
- [ ] Unit Test: `fixedEvent` mit geschlossener RegEx, positive und negative Fälle (AC-13), Geheimnis-Prüfung (AC-12)
- [ ] Regression: komplette Server-Suite über `server/scripts/test-local.sh` unter `Scripts/mit-sperren.sh` (AC-14)
- [ ] Betrieb: Außenprüfung `/health` 200, `/mcp` 401 und Containerprotokoll ohne Fehler nach dem Ausrollen (AC-16)
- [ ] Letzter Nachweis: echte Apple-Anmeldung durch Tech Lead und Henning (AC-17, außerhalb des Workflows)
- UI-Test: nicht zutreffend, keine sichtbare App-Änderung

## Risiken und Grenzen

- Der Fix macht die Ursache der Ablehnung sichtbar, nicht die Anmeldung grün. Liegt sie in der Apple-Einrichtung (Services ID `henemm.habits.web`, Schlüssel, eingetragene Rückkehradresse), folgt die Korrektur dort durch Tech Lead und Henning; bleibt der Versuch unklar, kommt eine Probe der Apple-Zugangsdaten (Variante C der Analyse) als Folgeticket.
- Das Protokoll vom Befund ist durch den Neustart des Containers um 14:36Z verloren; der damalige stille Zweig lässt sich nicht mehr bestimmen.
- Apples `error` und alle Gründe sind fremde Eingabe: nur Werte aus den festen Listen, alles andere `other`.
- Ausrollen ist Teil des Auftrags; ein Fehler dabei betrifft nur den Habits-Dienst, Rückfall auf das vorherige Image `habits-server:<sha>`.

## Definition of Done

- [ ] AC-1 bis AC-16 erfüllt und belegt; Tests zuerst rot, dann grün (`Executed N tests`, N ≥ 1), unabhängige Gegenprüfung ohne offenen Befund.
- [ ] Kein Token, Code, State, sub, uid und kein Freitext aus dem Formular im Protokoll (Gegenprobe „4711“ grün).
- [ ] Dienst im Betrieb ausgerollt, Außenprüfung bestanden; Ergebnis als Kommentar an #307; Tech Lead benachrichtigt.
- [ ] AC-17 (echter Anmeldeversuch) liegt beim Tech Lead mit Henning und wird nicht in diesem Workflow abgehakt.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Nur zusätzliche Protokollzeilen mit festen Gründen in zwei bestehenden Funktionen; Ablauf und Antworten bleiben gleich. Alternativen B (getrennte Ereignisnamen) und C (Probe der Apple-Zugangsdaten) in der Analyse verworfen bzw. als Folgeticket vorgemerkt.

## Changelog

- 2026-12-13: Initial spec created
- 2026-12-13 (TDD RED): Befund beim Testschreiben: `apple-client` meldet einen unbekannten Apple-Fehlernamen als `apple_status` (nicht als Grund außerhalb der Liste); AC-5 wird daher als `redeem=apple_status` geprüft, der Name erscheint nie im Protokoll. `token=iss`/`token=aud` sind über den Rückweg nicht erreichbar (die Einlösung lehnt solche Tokens schon als `malformed_response` ab); `redeem=other`/`token=other` entstehen nur bei Gründen außerhalb der Liste, die die Zulieferer heute nie senden, und bleiben als Schutzfilter im Code.
