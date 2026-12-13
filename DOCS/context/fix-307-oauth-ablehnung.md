# Context: fix-307-oauth-ablehnung (#307)

## Auftrag

Tech Lead (Orchestrator), 2026-12-13: Anmeldung von Claude Code/Inspector am Dienst endet nach dem Apple-Fenster mit
`access_denied`. Ursache belegen, jede Ablehnung mit Grund protokollieren (ohne Token, Code, Kennungen), ausrollen,
letzten Nachweis (echte Anmeldung) für Tech Lead und Henning vorbereiten. Nur `server/` und `Contracts/`.

## Befund aus #307

- Inspector 2.19.0 gegen den Betrieb: `initialize` (16 s) und `tools/list` (5 s) enden mit `access_denied`.
- Dienstprotokoll damals: nur `oauth interaction refused` (07:28:24Z), kein `account refused`, kein `oauth return refused`.
- Das Protokoll von damals ist nicht mehr da: Der Container `habits-server` wurde um 14:36Z neu gestartet,
  `docker logs` beginnt dort (drei Zeilen: listening, migrated, oidc-provider NOTICE).

## Betroffene Dateien

- `server/src/oauth-return.ts` `outcome()` (Z. 85–103): stille Zweige, alle enden in einem Ticket `access_denied`
  bzw. `temporarily_unavailable` ohne Protokollzeile:
  1. Apple schickt `error` statt `code` (z. B. Abbruch im Apple-Fenster) oder `webClientId` fehlt.
  2. `redeemCode` scheitert: `unavailable`, `apple:<fehler aus fester Liste>`, `apple_status`, `malformed_response`
     (`server/src/apple-client.ts` Z. 77–105).
  3. `verifyIdentityToken` scheitert: `malformed`, `alg`, `unknown_kid`, `keys_unavailable`, `signature`, `iss`, `aud`,
     `expired`, `iat`, `nonce` (`server/src/apple.ts` Z. 72–111).
  4. `storeRefreshToken` false (Konto während der Anmeldung gelöscht).
  - Nur `admit` → null schreibt `account refused`.
- `server/src/oauth-consent.ts` `decideConsent` Z. 93–95: „Ablehnen“ auf der Zustimmungsseite endet ebenfalls
  in `access_denied`, ohne Zeile.
- `server/src/oauth-interaction.ts` `finishLogin`: gibt das Fehler-Ticket an oidc-provider weiter (Weg zurück zu
  Claude mit `error=access_denied`), ohne Zeile. Seine Ablehnungen (Cookie fehlt, Ticket falsch) loggen
  `oauth interaction refused`, enden aber mit 400, nicht mit `access_denied` beim Client.

## Schlussfolgerung aus dem Code

`access_denied` beim Client entsteht nur über `interactionFinished(..., { error })`: entweder über ein Fehler-Ticket
aus `outcome()` (stille Zweige 1–4) oder über „Ablehnen“ auf der Zustimmungsseite. `account refused` fehlte, also
nicht die Tür. Welcher stille Zweig es war, lässt sich ohne Protokollzeile nicht mehr feststellen.

## Ähnliche Lösung / Herkunft

Code ist wortgleich aus Loose Ends übernommen (`~/Developer/Loose_Ends/server/src/oauth-return.ts`, nur Typ `Door`
weicht ab). Dort funktioniert die Anmeldung; Unterschied liegt also wahrscheinlich in der Einrichtung bei Apple
bzw. der Umgebung des Habits-Dienstes (Services ID, Schlüssel, eingetragene Rückkehradresse), nicht im Code.

## Tests

`server/test/oauth-return.test.ts` deckt jeden Zweig ab (Z. 355 Apple-Fehler, 379 Einlösung, 400 Token, 537 fremde
sub, 575 Konto gelöscht – dort heute `logged == []`), `server/test/oauth-interaction.test.ts` Z. 845 Ablehnen.
Lauf: `server/scripts/test-local.sh` (Wegwerf-Postgres, freier Port, nur TCP), schwer → über `Scripts/mit-sperren.sh`.

## Risiken

- Keine Kennungen ins Protokoll: Apples `error` aus dem Formular ist fremde Eingabe → nur Werte aus fester Liste.
- Ausrollen in den Betrieb: Weg über die bestehende Auslieferung des Dienstes klären (Image `habits-server:<sha>`).

## Analysis

### Art und Ziel

Bugfix im Dienst (nur `server/`, keine App-Änderung). Bereich: Anmeldung von Claude am Habits-Dienst (Voraussetzung
dafür, dass Claude überhaupt liefern kann; Epic #160). Kein Umbau-Schritt, daher keine Lieferprobe.

### Root Cause (belegt, soweit ohne Protokoll möglich)

- `access_denied` beim Client entsteht nur über `interactionFinished(…, { error })`: Ticket aus `outcome()`
  (`server/src/oauth-return.ts` Z. 89, 92, 94, 102) oder „Ablehnen“ (`server/src/oauth-consent.ts` Z. ~93).
  Keiner dieser Zweige schreibt eine Protokollzeile; nur `account refused` (Z. 97) tut es, und die fehlte.
- Die Zeile `oauth interaction refused` (07:28:24Z) endet immer mit 400/405 im Browser, nie mit `access_denied`
  beim Client (unabhängig bestätigt durch Bug-Intake). Sie stammt von einem zweiten Aufruf (z. B. erneutes `/finish`
  mit verbrauchtem Ticket) und ist nicht die Ursache.
- **Ursache des Schweigens:** Die Ablehnungszweige sind still (Code wortgleich aus Loose Ends). **Ursache der
  Ablehnung selbst:** ein stiller Zweig; welcher, ist ohne Protokoll nicht mehr feststellbar (Protokoll durch Neustart
  14:36Z weg). Der Code ist logikgleich zu Loose Ends, wo die Anmeldung läuft; der Unterschied liegt daher in der
  Einrichtung bei Apple bzw. der Umgebung (Services ID `henemm.habits.web`, Schlüssel, Rückkehradresse).
- Apple hat die Rückkehradresse beim Autorisieren angenommen (#294: Apple-Seite 200, und Henning landete danach wieder
  beim Dienst), sonst gäbe es kein `access_denied` über den Rückweg. Wahrscheinlichste Kandidaten: Einlösen des Codes
  abgelehnt (`apple:invalid_client` – Schlüssel nicht mit Services ID verbunden; `apple:invalid_grant` –
  redirect_uri beim Einlösen abweichend) oder Abbruch im Apple-Fenster (`user_cancelled_authorize`).
- Recherche: Apple dokumentiert für `form_post` als einzigen `error`-Wert `user_cancelled_authorize`
  ([Apple: Request an authorization](https://developer.apple.com/tutorials/data/documentation/signinwithapplerestapi/request-an-authorization-to-the-sign-in-with-apple-server..md));
  `invalid_client` beim Token-Tausch trotz angenommener Autorisierung ist ein bekannter Einrichtungsfehler
  ([Forum 820967](https://developer.apple.com/forums/thread/820967), [Forum 786191](https://developer.apple.com/forums/thread/786191)).

### Ansatz (Empfehlung: Variante A)

Jeder Ablehnungszweig schreibt eine feste Zeile mit Grund aus geschlossener Liste, nie Werte:
- `oauth return denied: apple_error=<user_cancelled_authorize|other>`
- `oauth return denied: no_web_client`
- `oauth return denied: redeem=<unavailable|apple:<6 Namen aus APPLE_ERRORS>|apple_status|malformed_response|other>`
- `oauth return denied: token=<malformed|alg|unknown_kid|keys_unavailable|signature|iss|aud|expired|iat|nonce|other>`
- `oauth return denied: store_gone`
- `oauth consent declined` (Ablehnen auf der Zustimmungsseite)
Auch `temporarily_unavailable`-Zweige (redeem `unavailable`, `keys_unavailable`) loggen. Die Gründe gehen durch einen
Filter gegen feste Listen (sonst `other`), weil die Typen `reason: string` sind.

| Variante | Dateien | App-Code | Tests | Bewertung |
|---|---|---|---|---|
| A: Präfix + fester Grund, Prüfmuster als geschlossene RegEx | 4 | ~40 | ~80 | einfach, grep-bar, streng — **empfohlen** |
| B: ~25 getrennte Ereignisnamen | 4 | ~45 | ~100 | streng, viel Aufzählung |
| C: A + Probe der Apple-Zugangsdaten ohne Henning | 6–7 | ~130 | ~120 | über der Grenze; nur Folgeticket, falls der Versuch unklar bleibt |

Regel vor Modell: rein deterministisch, kein Modell nötig.

### Betroffene Dateien

- `server/src/oauth-return.ts` MODIFY (`outcome()` + kleiner Helfer, bleibt < 50 Zeilen)
- `server/src/oauth-consent.ts` MODIFY (Zweig `abort`)
- `server/test/oauth-return.test.ts` MODIFY (Z. 355, 379, 400, 575–594 exakte Zeilen; heute `logged == []`)
- `server/test/oauth-interaction.test.ts` MODIFY (Ablehnen Z. ~845; Ereignis-Liste `EVENTS`/`fixedEvent` Z. 176–196
  muss die neuen Zeilen streng zulassen, „… 4711“-Gegenprobe bleibt rot)

### Ausrollen und letzter Nachweis

Über henemm-infra `scripts/deploy-habits.sh` (`HH_COMMIT` auf den neuen Stand), per SSH `rennwienix`, nie im
Backup-Fenster 02:45–03:30. Danach Außenprüfung (`/health`, 401 an `/mcp`). Letzter Nachweis (Tech Lead mit Henning):
ein Anmeldeversuch; danach nennt `docker logs habits-server | grep "oauth return denied\|oauth consent declined\|account refused"`
den Grund, oder die Anmeldung gelingt.

### Risiken

- Niedrig: nur zusätzliche Protokollzeilen, keine Verhaltensänderung des Ablaufs.
- Geheimnisse: nie Code, State, sub, uid, Token; Apples `error` nur aus fester Liste (Test mit Freitext „…4711“).
- Der Fix allein macht die Anmeldung nicht grün; er macht die Ursache im nächsten Versuch sichtbar. Liegt sie in der
  Apple-Einrichtung, folgt die Korrektur dort (Tech Lead mit Henning) bzw. ein Folgeticket.
