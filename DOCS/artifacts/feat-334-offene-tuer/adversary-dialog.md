# Adversary Dialog — feat-334-offene-tuer
Spec: docs/specs/fast/feat-334-offene-tuer.md
Datum: 2026-12-19 08:21

## Checkliste
- [x] **AC-1:** Given die offene Tür mit Grenze 3 und eine leere Datenbank / When sich vier verschiedene neue Apple-Konten anmelden / Then bekommen die ersten drei ein Konto, das vierte wird abgewiesen.
  Beleg: accounts.test 'neue konten bis zur grenze' (3 Konten, 4. null)
- [x] **AC-2:** Given die Grenze ist erreicht / When sich ein bestehendes Konto anmeldet / Then bekommt es sein bisheriges Konto, ohne zweite Zeile in der Datenbank.
  Beleg: 'bestandskonto ueber der grenze' gleiche Id, Zählung 3; admitOpen liest vorhandenes Konto vor der Zählung
- [x] **AC-3:** Given die Grenze ist erreicht / When ein neues Konto abgewiesen wird / Then ist nichts geschrieben und die Datenbankverbindung ist wieder frei, ohne offene Transaktion.
  Beleg: 'ablehnung schreibt nichts': Zeilen identisch, now()=statement_timestamp() auf Verbindung, idleCount=totalCount; ROLLBACK + finally release
- [x] **AC-4:** Given Grenze 2 / When zwei Konten 23 Stunden alt sind, wird ein neues abgewiesen; When sie 25 Stunden alt sind / Then wird es angelegt (gleitendes Fenster nach Datenbankzeit).
  Beleg: 'gleitendes fenster': 23 h lehnt ab, 25 h legt an, DB-Zeit now()
- [x] **AC-5:** Given Grenze 5 / When zwölf neue Konten gleichzeitig kommen / Then entstehen genau fünf; When dasselbe neue Konto achtmal gleichzeitig kommt / Then entsteht genau eines.
  Beleg: 12 parallel -> 5, 8x dasselbe Konto -> 1; pg_advisory_xact_lock
- [x] **AC-6:** Given die Umgebung / When `*` allein steht, gilt offen mit 20 bzw. dem Wert aus `NEW_ACCOUNTS_PER_DAY`; When ein Wert ungültig ist (`*,a`, `0`, `abc`, `10001`, Grenze ohne `*`) / Then endet der Start mit Code 1 und `door invalid: <VARIABLE>`, vor Datenbank und Port und ohne den Wert zu nennen.
  Beleg: doorFromEnv-Test plus main.test 7 Fälle am echten Prozess, DB-Attrappe 0 Treffer; eigene Probe: '5\n', arab. Ziffer, '+5', ' 5' alle abgewiesen
- [x] **AC-7:** Given offene Tür mit Grenze 1 / When sich zwei fremde Konten über die App anmelden / Then bekommt das erste eine Sitzung, das zweite 401 ohne Text, ohne Konto, Sitzung oder Apple-Token; das erste kommt danach erneut hinein.
  Beleg: auth.test offene Tür Grenze 1: 401 ohne Text, keine Zeile/Sitzung/Token
- [x] **AC-8:** Given offene Tür mit Grenze 1 / When zwei fremde Konten den Weg über claude.ai gehen / Then bekommt das erste ein Konto, das zweite `access_denied` ohne Konto und ohne Apple-Token; das Log nennt nur `account refused`.
  Beleg: oauth-return.test: access_denied, Log nur 'account refused'
- [x] **AC-9:** Given der Dienst startet / When Liste, keine Angabe oder `*` gesetzt ist / Then steht genau eine Zeile `door: list`, `door: first account` bzw. `door: open, <N> new accounts per day` im Log, ohne Kontokennung; die bestehenden Tests der geschlossenen Tür bleiben in ihrer Aussage unverändert grün.
  Beleg: main.test Startzeile je Fall genau eine, ohne 'sub-geheim'
- [x] **AC-10:** Given zwei Konten an der offenen Tür, beide mit Abschrift, Lieferung und Wunsch / When Konto B jedes Werkzeug der Werkzeugliste und jeden App-Weg mit eigenen und mit Kennungen von A benutzt / Then sieht und ändert B nichts von A, und Löschen von B lässt alle Daten von A unverändert; ein neues Werkzeug oder ein neuer App-Weg ohne Eintrag in der Prüfung macht den Test rot.
  Beleg: kontotrennung-334: Werkzeug- und Wegetabelle mit Vollständigkeitsprüfung, Löschen von B lässt A unverändert, Gegenprobe gegenprobe-kontotrennung.txt
- [x] **AC-11:** Given die fertige Änderung / When `server/scripts/test-local.sh` und die CI laufen / Then sind beide grün, ohne neue Abhängigkeit und ohne neue Migration.
  Beleg: test-local.sh: 1713 pass, 0 fail, 0 skipped; keine Änderung an migrations/package*.json; CI nachgelagert
- [ ] **AC-12 (nachgelagert):** Given der neue Stand / When er mit `deploy-habits.sh` und unveränderter Umgebungsdatei ausgerollt ist / Then antwortet `/health` über die öffentliche Adresse mit 200, der Dienst läuft auf dem neuen Stand und das Log zeigt `door: list`. — NACHGELAGERT
  Beleg: nachgelagert, nicht Teil dieser Prüfung
- [ ] **AC-13 (nachgelagert):** Given #318 ist ausgerollt und der Datenschutztext veröffentlicht (#335) / When die Tür geöffnet wird / Then zeigt das Log `door: open, 20 new accounts per day` und `/health` antwortet mit 200. — NACHGELAGERT
  Beleg: nachgelagert, nicht Teil dieser Prüfung
- [ ] **AC-14 (nachgelagert):** Given die Tür ist offen (nach AC-13) / When sich ein bisher unbekanntes Apple-Konto anmeldet, das nicht Hennings ist, und ohne eines von Hennings Geräten / Then bekommt es ein leeres eigenes Konto; womit das geschieht, wird vor dem Öffnen im Issue festgelegt. — NACHGELAGERT
  Beleg: nachgelagert, nicht Teil dieser Prüfung

## Dialog

### Runde 1
**Adversary:** Angriff auf die Tür: Grenzwerte von NEW_ACCOUNTS_PER_DAY (`5\n`, arabische Ziffer, `+5`, ` 5`, `5 `, `00020`, Tab) per Wegwerfskript gegen doorFromEnv. Fehler tragen nur den Variablennamen, Stack überschrieben. `**` ergibt eine Liste mit dem Eintrag `**` (Finding F001, LOW). Alle Anlege-Wege geprüft: INSERT INTO accounts nur in admit-Zweigen und findOrCreate (nicht in src genutzt); auth.ts:71 und oauth-return.ts:119 gehen beide über admit mit derselben Tür. Transaktion: Sperre, Bestandskonto vor Zählung, ROLLBACK auf Ablehnung, release im finally; Fehlerpfad ROLLBACK.
**Implementierer:** keine Antwort (Prüfung ohne Rückfrage).


### Runde 2
**Adversary:** Kontotrennung: Vollständigkeit der Prüfung (uncovered für Werkzeuge und Wege, Gegenprobe mit entferntem Kontofilter in gegenprobe-kontotrennung.txt: Test rot; eine Mutation in supersede nur in deliveries.test rot, über die Türen nicht beobachtbar, dokumentiert). Alle Tabellen mit Konto-Bezug (transcripts, deliveries, wishes, sessions, apple_tokens) mit ON DELETE CASCADE. Volle Suite einmal: 1713 bestanden, 0 fehlgeschlagen, 0 übersprungen, Typecheck grün. git diff vor und nach der Prüfung identisch, Wegwerfskript gelöscht.
**Implementierer:** keine Antwort.


## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Einziges Schreibfeld mit Bedingung: accounts-Zeile in admitOpen; Bedingung davor: Konto nicht vorhanden und weniger als perDay Konten in 24 h unter ACCOUNT_LOCK_ID. Test für diesen Weg: accounts.test 'neue konten bis zur grenze', 'gleichzeitige neue konten'.

## Befunde

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: server/src/accounts.ts:116
  Description: ALLOWED_APPLE_SUBS=`**` (oder `a,**`) wird nicht als Fehler gewertet, sondern als Liste mit dem Literal `**`; nur genau `*` wird geprüft. Die Tür bleibt dabei zu (kein Apple-Sub ist `**`), es öffnet sich nichts.
  Spec requirement: AC-6 — ungültiger Wert endet mit `door invalid`
  Conflict: Fehlbedienung bleibt unbemerkt, Startzeile zeigt `door: list`; kein Sicherheitsrisiko, fail-closed.
  Remediation: optional Einträge mit `*` im Namen als ungültig abweisen.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: server/src/accounts.ts:112
  Description: NEW_ACCOUNTS_PER_DAY mit Leerzeichen (`5 `, ` 5`) wird abgewiesen statt getrimmt, der Start endet mit `door invalid`. Fail-closed und laut Test gewollt; nur Bedienhinweis.
  Spec requirement: AC-6 — nur Ziffern
  Conflict: keiner, Spec sagt nur Ziffern.
  Remediation: keine nötig.

Keine Sicherheitsbefunde: Tür geht nirgends versehentlich auf (nur genau `*`), Ablehnung ohne Spur, Log ohne Kontokennung.

Code reference: server/src/accounts.ts:36
Code reference: server/src/auth.ts:71
Code reference: server/src/main.ts:289
Code reference: server/src/oauth-return.ts:119

## Verdict

**VERIFIED**

Tests: 1713 bestanden, 0 fehlgeschlagen, 0 übersprungen. AC-1 bis AC-11 (lokal) belegt; AC-12 bis AC-14 nachgelagert, nicht Teil dieser Prüfung.

## Geprüfte Dateien

- sha256:c6f8c34ce4ebb0d44097a6e7f3aadebe88e2a9165cfc922a52bbde2e9a813803  server/src/accounts.ts
- sha256:db012660f25797a9e1bfe211066e31ab6e8c71c48f5c463e2218ad12cf953298  server/src/auth.ts
- sha256:3d901990906aafde1376f38282f9ec49cdc2827ea957580211b8760554737a2d  server/src/main.ts
- sha256:dda77f7aeb85d3eef0d5ce765054bac0b5c1ebedac5dab442d453931046ca519  server/src/oauth-return.ts

## Prüfbasis

- base: 8a4d3f832ed17a34a77113b90612c01dc1aab5b1
- blob:f1b9fcc8a4e74a8435c77e64950fffc938594c31  server/src/accounts.ts
- blob:62f1b9e384323641b771de94f53a5783172ecbd7  server/src/auth.ts
- blob:6566b762f3e3e659fab01e52cec169e1a9425029  server/src/main.ts
- blob:6a5d2b2add281ba1050108612f3704e3f3f3301a  server/src/oauth-return.ts
- fp:c5b4e19f4a6fd7985871cac5041914ca449bdcd7a86da670c7b2feef28836dd9  server/src/accounts.ts
- fp:d99f3307dc0af81baa888d0abee3c859b10cc4e6d05c8527b7aef2da804d7491  server/src/auth.ts
- fp:47364c4fb74ce0ab7de1735ac42db8b1685c77708a6f96f4a766dccb6dc6c6f9  server/src/main.ts
- fp:04f7aa72c9b3155eeca67610100f46c89350602964b9e78eccf8b31ab3f18d80  server/src/oauth-return.ts

## Geprüfte Dateien

- sha256:c6f8c34ce4ebb0d44097a6e7f3aadebe88e2a9165cfc922a52bbde2e9a813803  server/src/accounts.ts
- sha256:db012660f25797a9e1bfe211066e31ab6e8c71c48f5c463e2218ad12cf953298  server/src/auth.ts
- sha256:3d901990906aafde1376f38282f9ec49cdc2827ea957580211b8760554737a2d  server/src/main.ts
- sha256:dda77f7aeb85d3eef0d5ce765054bac0b5c1ebedac5dab442d453931046ca519  server/src/oauth-return.ts

## Prüfbasis

- base: 8a4d3f832ed17a34a77113b90612c01dc1aab5b1
- blob:f1b9fcc8a4e74a8435c77e64950fffc938594c31  server/src/accounts.ts
- blob:62f1b9e384323641b771de94f53a5783172ecbd7  server/src/auth.ts
- blob:6566b762f3e3e659fab01e52cec169e1a9425029  server/src/main.ts
- blob:6a5d2b2add281ba1050108612f3704e3f3f3301a  server/src/oauth-return.ts
- fp:c5b4e19f4a6fd7985871cac5041914ca449bdcd7a86da670c7b2feef28836dd9  server/src/accounts.ts
- fp:d99f3307dc0af81baa888d0abee3c859b10cc4e6d05c8527b7aef2da804d7491  server/src/auth.ts
- fp:47364c4fb74ce0ab7de1735ac42db8b1685c77708a6f96f4a766dccb6dc6c6f9  server/src/main.ts
- fp:04f7aa72c9b3155eeca67610100f46c89350602964b9e78eccf8b31ab3f18d80  server/src/oauth-return.ts

## Geprüfte Dateien

- sha256:c6f8c34ce4ebb0d44097a6e7f3aadebe88e2a9165cfc922a52bbde2e9a813803  server/src/accounts.ts
- sha256:db012660f25797a9e1bfe211066e31ab6e8c71c48f5c463e2218ad12cf953298  server/src/auth.ts
- sha256:3d901990906aafde1376f38282f9ec49cdc2827ea957580211b8760554737a2d  server/src/main.ts
- sha256:dda77f7aeb85d3eef0d5ce765054bac0b5c1ebedac5dab442d453931046ca519  server/src/oauth-return.ts

## Prüfbasis

- base: 8a4d3f832ed17a34a77113b90612c01dc1aab5b1
- blob:f1b9fcc8a4e74a8435c77e64950fffc938594c31  server/src/accounts.ts
- blob:62f1b9e384323641b771de94f53a5783172ecbd7  server/src/auth.ts
- blob:6566b762f3e3e659fab01e52cec169e1a9425029  server/src/main.ts
- blob:6a5d2b2add281ba1050108612f3704e3f3f3301a  server/src/oauth-return.ts
- fp:c5b4e19f4a6fd7985871cac5041914ca449bdcd7a86da670c7b2feef28836dd9  server/src/accounts.ts
- fp:d99f3307dc0af81baa888d0abee3c859b10cc4e6d05c8527b7aef2da804d7491  server/src/auth.ts
- fp:47364c4fb74ce0ab7de1735ac42db8b1685c77708a6f96f4a766dccb6dc6c6f9  server/src/main.ts
- fp:04f7aa72c9b3155eeca67610100f46c89350602964b9e78eccf8b31ab3f18d80  server/src/oauth-return.ts
