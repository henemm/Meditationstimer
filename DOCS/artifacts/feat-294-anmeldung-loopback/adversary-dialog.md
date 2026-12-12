# Adversary Dialog — feat-294-anmeldung-loopback
Spec: DOCS/specs/infra/dienst-anmeldung-loopback.md
Datum: 2026-12-12 13:28

## Checkliste
- [x] **AC-1:** Given `server/src/oauth-provider.ts` / When `configuration()` gelesen wird / Then enthält es `extraClientMetadata` mit genau einer Kunst-Eigenschaft und einem synchronen `validator`, der `application_type = "native"` nur setzt, wenn das Dokument keines nennt und alle `redirect_uris` `http:` mit Host `localhost`, `127.0.0.1` oder `[::1]` sind; der Vergleich der Adressen selbst bleibt bei oidc-provider (kein Überschreiben von `redirectUriAllowed`).
- [x] **AC-2:** Given die Tests aus dem Test Plan sind geschrieben, der Validator fehlt noch / When `npm test` in `server/` läuft / Then sind die Tests für freien Port auf Loopback rot (Ausgabe im Beleg); nach dem Validator läuft die gesamte Server-Testsuite grün, ohne Regression.
- [x] **AC-3:** Given ein Dokument mit Loopback-Adressen ohne Port / When `/auth` mit `http://localhost:<port>/callback`, `http://127.0.0.1:<port>/callback` und `http://[::1]:<port>/callback` (je ein freier Port) aufgerufen wird / Then wird jede Adresse angenommen und nicht mit 400 `invalid_redirect_uri` beantwortet.
- [x] **AC-4:** Given dasselbe Loopback-Dokument / When der Rücksprung einen anderen Pfad, `https://` mit Fremdhost, `http://localhost.evil.example/callback` oder `http://127.0.0.1@evil.example/callback` nennt / Then lehnt der Dienst jeden dieser Fälle mit `invalid_redirect_uri` ab.
- [x] **AC-5:** Given ein Dokument mit `https://evil.example/cb` und `http://localhost/cb` / When `/auth` mit `http://localhost:<port>/cb` aufgerufen wird / Then wird abgelehnt, weil der Client `web` bleibt und der Port nicht ignoriert wird.
- [x] **AC-6:** Given das Dokument des claude.ai-Web-Clients / When `/auth` mit `https://claude.ai/api/mcp/auth_callback` aufgerufen wird / Then wird die Adresse unverändert angenommen, der Client bleibt `web`.
- [x] **AC-7:** Given ein Loopback-Dokument mit ausdrücklichem `application_type` / When `/auth` mit freiem Port aufgerufen wird / Then überschreibt der Validator den Wert nicht und die Adresse mit anderem Port wird abgelehnt, wenn der Wert `web` ist.
- [x] **AC-8:** Given ein Loopback-Client mit freiem Port / When der volle Durchlauf (Auth, Apple-Rückkehr im Test-Fake, Consent-Interaktion, Rücksprung mit Code, Token-Tausch mit demselben Port) läuft / Then wird ein Access-Token ausgestellt, und die erzwungene Consent-Interaktion von `native` ist im Test belegt.
- [x] **AC-9:** Given ein Code, der mit Port A ausgestellt wurde / When der Token-Tausch `redirect_uri` mit Port B sendet / Then scheitert er ohne Token (exakter Vergleich am Token-Endpunkt, im Test gemessen).
- [x] **AC-10:** Given der Validator und die Tests stehen / When eine unabhängige Sicherheitsprüfung (Adversary, Fokus offene Weiterleitung und Aufweichung des Vergleichs über Host-, Userinfo-, Pfad-, Query-, Fragment-, Großschreibungs- und Punycode-Tricks) läuft / Then ist das Ergebnis ohne offenen Befund oder jeder Befund ist behoben und per Test belegt; das Protokoll liegt unter `DOCS/artifacts/feat-294-anmeldung-loopback/`.
- [ ] **AC-11 (nachgelagert):** Given die Tests und die Sicherheitsprüfung sind grün / When der Dienst per `henemm-infra/scripts/deploy-habits.sh` auf dem Server ausgerollt wird (nicht im Backup-Fenster 02:45–03:30) / Then läuft der neue Stand, `https://habits.henemm.com/health` liefert 200 mit `"migrated":true`; Ausgabe als Beleg. — NACHGELAGERT
- [ ] **AC-12 (nachgelagert):** Given der ausgerollte Dienst / When ohne Konto `GET https://habits.henemm.com/oauth/auth` mit Claude-Code-Client-ID und freiem Loopback-Port aufgerufen wird / Then antwortet er 303 (Weiterleitung zur Anmeldung), und die Gegenproben (anderer Pfad, Fremdhost, `localhost.evil.example`, `127.0.0.1@evil.example`) antworten 400; Status und Adresse (ohne Zugangsdaten) im Beleg. — NACHGELAGERT
- [ ] **AC-13 (nachgelagert):** Given `Scripts/probe-vorbedingungen.sh` / When sie gegen den Betrieb läuft / Then enthält sie den Schritt `/oauth/auth` ohne Konto (freier Port → 303, Gegenproben → 400), und `Tests/release/test-241-probe.sh` ist grün. — NACHGELAGERT
- [ ] **AC-14 (nachgelagert):** Given der ausgerollte Dienst, kein Konto von Henning / When der MCP Inspector mit `--client-metadata-url` und `MCP_AUTO_OPEN_ENABLED=true` gegen `https://habits.henemm.com/mcp` die Anmeldung anstößt / Then erreicht der Ablauf die Apple-Anmeldeseite (ohne Eingabe), die tatsächlich gesendete Rücksprungadresse und der Status stehen im Beleg unter `DOCS/artifacts/feat-294-anmeldung-loopback/`. — NACHGELAGERT
- [ ] **AC-15 (nachgelagert):** Given der ausgerollte Dienst, kein Konto von Henning / When echtes Claude Code (`claude mcp add --transport http …`, Anmeldung anstoßen) den Ablauf startet / Then erreicht es die Apple-Anmeldeseite (ohne Eingabe); die tatsächlich gesendete Rücksprungadresse (Host `localhost` oder `127.0.0.1`, Port, Pfad) und die verwendete Client-ID sind protokolliert, und ein Abweichen von der Annahme (etwa `localhost` statt `127.0.0.1`) ist benannt und durch Test oder Probe gedeckt. — NACHGELAGERT
- [ ] **AC-16 (nachgelagert):** Given die Ergebnisse aus AC-12 bis AC-15 / When die Doku gelesen wird / Then enthält `DOCS/probe/geraetelauf.md` die wörtlichen Inspector-Befehle und die Probe, und `DOCS/claude-anmeldung-pruefliste.md` ist in der Zeile Rücksprung fortgeschrieben (mit Verweis auf die Belege). — NACHGELAGERT
- [ ] **AC-17 (nachgelagert):** Given alle vorstehenden Kriterien erfüllt / When die Spec und die Doku die Grenze benennen / Then steht ausdrücklich: Die Apple-Anmeldung selbst (Eingabe bei Apple, Rückkehr in den Dienst, Konto) bleibt bis zum Gerätelauf ungeprüft; die E2E-Läufe enden an der Apple-Anmeldeseite. — NACHGELAGERT
- [ ] **AC-18 (nachgelagert):** Given alle Arbeit an diesem Issue / When Dateien, Belege und Ausgaben durchsucht werden / Then enthalten sie keine Zugangsdaten, es wurde kein Gerät benutzt, nichts gegen Hennings Konto und am Betrieb nur Aufrufe ohne Anmeldung ausgeführt, und es gibt keine dynamische Registrierung. — NACHGELAGERT

## Dialog

### Runde 1
**Adversary:** Diff gelesen (`git diff 36039cf -- server/`), Bibliothek gelesen (client.js `stripLoopbackPort` Z.36-77, `#redirectAllowed` Z.487-502; client_schema.js `#assign` Z.246-257, `processCustomMetadata` Z.677; grants/authorization_code.js Z.54; defaults.js `RefreshTokenTTL` Z.383; consent.js `native_client_prompt` Z.11). Gesamte Server-Suite selbst gefahren: `cd server && ./scripts/test-local.sh` -> 1585 Tests, 1585 bestanden, 0 fehlgeschlagen, 0 übersprungen. Hinweis: der Gesamtlauf über das QA-Gate startet laut config den iOS-xcodebuild-Lauf, der in dieser Umgebung mit Exit 65 ("test runner exited with code 0 before establishing connection") abbricht; das betrifft keine Server-Datei und kein Merkmal dieser Änderung (Umgebungsproblem, siehe F003).
Angriffsmatrix per Wegwerf-Test (nach dem Lauf gelöscht, `git status` sauber): 22 registrierte Dokumente (localhost, 127.1, [0:0:0:0:0:0:0:1], LOCALHOST, `localhost.`, 127.0.0.2, 0x7f000001, `localhost@evil.example`, `localhost:80@evil.example`, `127.0.0.1\@evil.example`, `localhost%2eevil.example`, Fragment, Userinfo, feste Ports, leerer Port, gemischt, Punycode, `application_type` null / "native" / "", leere `redirect_uris`, Kunst-Eigenschaft gesetzt) gegen je rund 48 Rücksprünge (Port leer/0/65536/99999999, LOCALHOST, `localhost.`, 127.1, 127.0.0.2, 0x7f000001, [0:..:1], Fragment, Query, Großschreibung des Pfads, `%63b`, `/cb/..`, Backslash, Userinfo, `%2e`, doppelter Port, Port mit Buchstabe/Leerzeichen/Plus, Punycode). Ergebnis: angenommen wurde nie ein Rücksprung, dessen Browser-Ziel ausserhalb Loopback liegt, ausser wenn der Angreifer ihn selbst wortgleich als `web` registrierte (z. B. `http://localhost@evil.example/cb` -> Host evil.example; hostname per URL.parse = evil.example, also `web`, exakter Vergleich; ohne die Änderung identisch möglich, kein Gewinn). Native wird nur bei Loopback-Hostname (validator und Bibliothek nutzen dieselbe Menge `localhost`/`127.0.0.1`/`[::1]`, consts/client_attributes.js:160), dort fällt nur der Port weg: abgelehnt wurden anderer Pfad, `/cb/`, `/CB`, `/%63b`, Query, Fragment, `LOCALHOST` gegen `localhost`, 127.1 gegen 127.0.0.1, `localhost.`, 127.0.0.2, Userinfo-Varianten (Userinfo bleibt im Vergleich stehen), Backslash-Varianten, Port 65536 und 99999999 (URL.parse null), Port mit Buchstabe/Plus/Leerzeichen (Regex `^\d*$`).
`application_type: ""` und leere `redirect_uris` werden als ungültige Metadaten abgelehnt; explizites `null` zählt wie "nennt keins" (vertretbar: der Wert ist ohnehin kein gültiger Wert und führt zu "web" oder zu nativ nur bei reinem Loopback); ausdrückliches "native" bleibt unangetastet.
Abweichung `clientDefaults.application_type = null`: bewertet als nötig und sicher. `#assign` nimmt DEFAULTS vor den Dokumentwerten (`omitBy isUndefined` lässt `null` stehen), der validator läuft danach und ersetzt jedes `null`/fehlende durch "web" oder "native"; `#initialize` sieht nie `null` (Probe 100 und 103: kein Absturz). Alle `application_type`-Leser der Bibliothek (`#redirectAllowed`, Schema-Switch Z.624, Consent, `RefreshTokenTTL`) laufen nach dem validator. Die Cast-Zeile `null as unknown as undefined` ist unschön, aber ohne Laufzeitwirkung.
Gewinn durch `native` für einen Angreifer mit eigenem Dokument: Consent wird strenger (`native_client_prompt` fordert immer Interaktion), `issueRefreshToken` hängt nur an grant_types/Auth-Methode `none` (oauth-provider.ts:110), die Refresh-TTL ist fest 30 Tage (oauth-provider.ts:23, `ttl: TTL` Z.100; die web-Sonderregel in defaults.js:383 greift nicht, weil überschrieben), Token-Endpunkt-Auth bleibt `none`, Vergleich dort exakt (authorization_code.js:54). Einziger Zugewinn: beliebiger Port auf dem eigenen Loopback des Opfers, RFC 8252 §7.3-gewollt; ein dort lauschender lokaler Prozess braucht den PKCE-Verifier (`pkce.required` immer wahr, oauth-provider.ts:108). Vorher konnte ein Angreifer mit eigenem Dokument ohnehin jede feste Loopback-Adresse samt Port exakt registrieren.
**Implementierer:** keine Antwort nötig; Befunde unten (nur LOW).

### Runde 2
**Adversary:** Nachgefasst auf die Randfälle, die Runde 1 auffällig machte. (a) Leerer Port `http://localhost:/cb` wird angenommen und der Browser landet auf `http://localhost/cb` (Port 80), nicht auf einem fremden Ziel: LOW, F001. (b) Port 0 wird angenommen, nur Loopback: LOW, F001. (c) Zwei registrierte Loopback-Hosts (`localhost` + `[::1]`) im selben Dokument: jeder Host nur gegen seine eigene Registrierung (Probe 15: `[::1]:5000` angenommen, `127.0.0.1` nicht), keine Vermischung. (d) Registrierter fester Port (`localhost:8080`) wird bei Native ebenfalls auf freie Ports ausgeweitet (Probe 13): RFC-konform, aber für solche Dokumente eine Aufweichung, nur Loopback; F002. (e) Dokument mit Mischfall (https + Loopback) bleibt `web` (Test und Probe). (f) Kunst-Eigenschaft `x_loopback_native` im Dokument setzbar, wirkungslos. (g) Die 8 neuen Tests "loopback-port" und der umgedrehte Nr. 13 laufen grün in der Gesamtsuite; sie decken AC-3 bis AC-9 ab, die Matrix deckt die Spec-Randfälle ohne eigenen Test (leerer Port, Port 0, 127.1, LOCALHOST, `localhost.`, Backslash, `%2e`, Punycode); keiner ist ein Befund mit Wirkung.
**Implementierer:** keine Rückfrage.

## Befunde

- F001: severity LOW, category edge_case, description: Leerer Port (`http://localhost:/cb`) und Port 0 werden von der Bibliothek akzeptiert (stripLoopbackPort Regex `\d*`), der Rücksprung geht auf Loopback-Port 80 bzw. undefiniert. evidence: Probe-Matrix (Client e-0: `localhost:/cb` und `localhost:0/cb` angenommen, Rücksprung `http://localhost/cb`); node_modules/oidc-provider/lib/models/client.js:73. remediation: keine nötig (Bibliothekslogik, nur Loopback, PKCE erzwungen).
- F002: severity LOW, category anti_pattern, description: Ein Native-Dokument mit festem Port (`http://localhost:8080/cb`) akzeptiert jetzt jeden Port auf diesem Host (RFC 8252 7.3-konform, aber Aufweichung für solche Dokumente). evidence: Probe-Matrix Client e-13; server/src/oauth-provider.ts:85-92. remediation: in Doku/Spec als bekannte Folge erwähnen; kein Code.
- F003: severity LOW, category anti_pattern, description: Der Gesamtlauf des QA-Gates führt laut config den iOS-xcodebuild-Lauf aus (Exit 65, Simulator-Verbindung), nicht die Server-Suite; kein Laufstempel für diese Änderung. evidence: Ausgabe des Gate-Laufs; Server-Suite separat 1585/1585 grün. remediation: Hauptsitzung entscheidet, ob test_command für diesen Workflow die Server-Suite aufrufen soll.

## Confirmations

- AC-1 CONFIRMED: validator synchron, eine Kunst-Eigenschaft, setzt nur bei fehlendem application_type, `every(isLoopback)` mit `http:` und genau drei Hosts; kein redirectUriAllowed-Override. Zusätzliche clientDefaults-Zeile bewertet (Runde 1).
- AC-2 CONFIRMED: test-red-output.txt vorhanden; Gesamtsuite eigen gefahren 1585 bestanden, 0 fehlgeschlagen.
- AC-3 CONFIRMED: Test "loopback-port frei angenommen" grün; Matrix e-0, e-2.
- AC-4 CONFIRMED: Test "gegenproben abgelehnt" grün; Matrix.
- AC-5 CONFIRMED: Test "gemischtes dokument bleibt web" grün.
- AC-6 CONFIRMED: Test "claude.ai-web-client unverändert" grün.
- AC-7 CONFIRMED: Test "ausdrückliches web nicht überschrieben" grün; Probe 101 (native) und 102 ("" abgelehnt).
- AC-8 CONFIRMED: Test "voller durchlauf bis token, consent erzwungen" grün.
- AC-9 CONFIRMED: Test "token-tausch mit anderem port scheitert" grün; authorization_code.js:54.
- AC-10 CONFIRMED: Runden 1 und 2, keine offene Weiterleitung, kein Aufweichen ausser Port; nur LOW-Befunde F001-F003.
- AC-11 bis AC-18: ausstehend Phase 7 (Ausrollen, Betrieb, E2E, Doku), nicht bewertet.

## Geprüfte Dateien (Coverage)

Code reference: server/src/oauth-provider.ts:85
Code reference: server/test/oauth-provider.test.ts:641
Code reference: server/test/anmeldung-rand.test.ts:91

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:1eeaeb1aef278c86edf9b92f8cd1638e0757b408d01c6dd1ddaf7e16295605e0  server/src/oauth-provider.ts
- sha256:09a8afd3d9ba4fb3b34c93283568d3bf51034241354f671fac3f715c2ff02a74  server/test/anmeldung-rand.test.ts
- sha256:d4ce33b4a61ae3e1fa2a5894ca952d8d1b0560ecf9be7eddd889d350829e361a  server/test/oauth-provider.test.ts

## Prüfbasis

- base: 36039cf2ee090bcc6a76ddab17c8a0804670dd60
- blob:75e0d7441b7c249731a3a2d8d472ad34765040cf  server/src/oauth-provider.ts
- blob:f8764bf4a359477839138fcf55e6d186d2519d00  server/test/anmeldung-rand.test.ts
- blob:e2fbdf0dfd47d046829f22b079fd41b1a322a653  server/test/oauth-provider.test.ts
- fp:55eeceb70be4d05e535cdef026b7c636486a3c5f1a796d8b9103eecd90efcd95  server/src/oauth-provider.ts
- fp:2863950d417435ab2df3b2183a6341a686cc475b03c0d5efa393893548ba2203  server/test/anmeldung-rand.test.ts
- fp:4c11e155741a723701abd71389e4de9a31aec77dadcea3db8c5b18c29417fbe9  server/test/oauth-provider.test.ts

## Geprüfte Dateien

- sha256:1eeaeb1aef278c86edf9b92f8cd1638e0757b408d01c6dd1ddaf7e16295605e0  server/src/oauth-provider.ts
- sha256:09a8afd3d9ba4fb3b34c93283568d3bf51034241354f671fac3f715c2ff02a74  server/test/anmeldung-rand.test.ts
- sha256:d4ce33b4a61ae3e1fa2a5894ca952d8d1b0560ecf9be7eddd889d350829e361a  server/test/oauth-provider.test.ts

## Prüfbasis

- base: 36039cf2ee090bcc6a76ddab17c8a0804670dd60
- blob:75e0d7441b7c249731a3a2d8d472ad34765040cf  server/src/oauth-provider.ts
- blob:f8764bf4a359477839138fcf55e6d186d2519d00  server/test/anmeldung-rand.test.ts
- blob:e2fbdf0dfd47d046829f22b079fd41b1a322a653  server/test/oauth-provider.test.ts
- fp:55eeceb70be4d05e535cdef026b7c636486a3c5f1a796d8b9103eecd90efcd95  server/src/oauth-provider.ts
- fp:2863950d417435ab2df3b2183a6341a686cc475b03c0d5efa393893548ba2203  server/test/anmeldung-rand.test.ts
- fp:4c11e155741a723701abd71389e4de9a31aec77dadcea3db8c5b18c29417fbe9  server/test/oauth-provider.test.ts

## Geprüfte Dateien

- sha256:1eeaeb1aef278c86edf9b92f8cd1638e0757b408d01c6dd1ddaf7e16295605e0  server/src/oauth-provider.ts
- sha256:09a8afd3d9ba4fb3b34c93283568d3bf51034241354f671fac3f715c2ff02a74  server/test/anmeldung-rand.test.ts
- sha256:d4ce33b4a61ae3e1fa2a5894ca952d8d1b0560ecf9be7eddd889d350829e361a  server/test/oauth-provider.test.ts

## Prüfbasis

- base: 36039cf2ee090bcc6a76ddab17c8a0804670dd60
- blob:75e0d7441b7c249731a3a2d8d472ad34765040cf  server/src/oauth-provider.ts
- blob:f8764bf4a359477839138fcf55e6d186d2519d00  server/test/anmeldung-rand.test.ts
- blob:e2fbdf0dfd47d046829f22b079fd41b1a322a653  server/test/oauth-provider.test.ts
- fp:55eeceb70be4d05e535cdef026b7c636486a3c5f1a796d8b9103eecd90efcd95  server/src/oauth-provider.ts
- fp:2863950d417435ab2df3b2183a6341a686cc475b03c0d5efa393893548ba2203  server/test/anmeldung-rand.test.ts
- fp:4c11e155741a723701abd71389e4de9a31aec77dadcea3db8c5b18c29417fbe9  server/test/oauth-provider.test.ts
