# Adversary Dialog — feat-215-vertrag
Spec: DOCS/specs/features/feature-215-vertrag-lieferformat.md
Datum: 2026-12-05 (zweite Prüfrunde nach BROKEN, voriges Protokoll: adversary-dialog-runde1-broken.md)

Belege (alle unter DOCS/artifacts/feat-215-vertrag/): adversary2-full-c2-lauf1/2.txt, adversary2-full-c3-lauf1/2.txt, adversary2-full-c4-lauf1/2.txt, adversary2-full-default-lauf1/2/3.txt, adversary2-ohne-datei-default-lauf1/2/3.txt, adversary2-vertrag-allein.txt, adversary2-gegenprobe-s3.txt, adversary2-script-run.txt.

## Checkliste

- [x] AC-1 PROVEN: sieben `## ` in Reihenfolge (Skript AC-1 ok, adversary2-script-run.txt).
Code reference: DOCS/vertrag/lieferformat.md:5
- [x] AC-2 PROVEN: acht Begriffe mit Feldnamen laut Spec (Skript AC-2 ok).
Code reference: DOCS/vertrag/lieferformat.md:15
- [x] AC-3 PROVEN: Bausteintabellen 7/5/5 je Bereich (Skript AC-3 ok).
Code reference: DOCS/vertrag/lieferformat.md:34
- [x] AC-4 PROVEN: 13 Beispieldateien, acht Schlüssel, S1 bis S11 je einmal, Meditation 5, Workout 3, Gewohnheiten 5; Vertragstest allein 26/26.
Code reference: Contracts/deliveries/vertrag/s4-zazen-25.json:7
- [x] AC-5 PROVEN: Vertragstest 26/26 (adversary2-vertrag-allein.txt); Gegenprobe s3 `deliverableToday` true->false wird von 2 Tests gefangen (adversary2-gegenprobe-s3.txt); die Gesamtsuite ist bei c=2, 3, 4 je 2/2 grün (778/778). F001 behoben.
Code reference: server/test/vertrag.test.ts:126
- [x] AC-6 PROVEN: Skript AC-6 ok (unter server/test/ nur Hinzufügung).
Code reference: Scripts/test-vertrag.sh:268
- [x] AC-7 PROVEN: Nachtrag vorhanden; Z. 81 trägt „(abgelöst durch den Nachtrag 2026-12)“ jetzt direkt hinter dem Werkzeugzuschnitts-Satz, vor „Annahme A-2“ steht ein Punkt (F002 behoben); A-3 mit „entschieden“.
Code reference: DOCS/adr/0002-inhaltsmodell-drei-bereiche.md:81
- [x] AC-8 PROVEN: Satz mit Pfad und Hinweis in der CLAUDE.md.
Code reference: CLAUDE.md:198
- [x] AC-9 PROVEN: Skript AC-9 ok gegen origin/main (kein Swift, nichts unter server/src, Schema, Prüfer, valid, invalid).
Code reference: Scripts/test-vertrag.sh:317
- [x] AC-10 PROVEN: `KEEP_GOING=1 BASE=origin/main Scripts/test-vertrag.sh` Exit 0, „Checks: 10 passed“, sieben Gegenproben wie erwartet.
Code reference: Scripts/test-vertrag.sh:15
- [x] felder.json PROVEN: Rückbezug und Namenspflicht im Vertragstest.
Code reference: DOCS/vertrag/felder.json:16
- [x] server.yml PROVEN: Pfadfilter in beiden Blöcken.
Code reference: .github/workflows/server.yml:14
Code reference: .github/workflows/server.yml:26

## Dialog

### Runde 1
**Adversary:** Behauptung: F001 behoben. Prüfe (a) ob das Diff nur Aufbau ändert und nicht Fälle oder Assertions, (b) ob die Konto-Isolation trägt, (c) ob die ganze Suite wirklich grün ist, nicht nur ein Einzelergebnis.
**Implementierer:** (belegt durch mich)
- (a) `git diff HEAD -- server/test/vertrag.test.ts`: 17 Zeilen hinzu, 8 weg; geändert sind nur Importe (`after`, `randomUUID`), die Konstante `HENNING`, `migrated()` (einmal je Datei, Pool in gemeinsamem Promise, Aufräumen in `after`) und `deliver()` (Konto `vertrag-<uuid>`). Kein `test(...)`-Name, keine Assertion, kein Fall berührt. Die Datei hat weiter 26 Tests (26 pass, 0 skipped, adversary2-vertrag-allein.txt). Gegenprobe s3 in einer Kopie: 2 Tests rot, d. h. die Fälle prüfen weiter.
- (b) Der Dienst trennt je Konto: `snapshot(pool, owner)` liest Abschrift und Lieferungen nur dieses Kontos, `locked` sperrt je Konto (`pg_advisory_xact_lock` mit `'hhhaven:'||owner`), die Erinnerungsgrenze zählt aus dem Schnappschuss des Kontos (server/src/write-tools.ts:90, :135, :182). Jeder Fall bekommt ein eigenes Konto, sieht also nie Lieferungen eines anderen, genau wie vorher mit eigenem Schema. Die Migration hält nur die clusterweite Sperre MIGRATE_LOCK_ID, und das jetzt nur einmal je Datei.
- (c) Ganze Suite (Wegwerf-Postgres, 15 Kerne, Typecheck sauber, 0 skipped, 0 cancelled): c=2 2x, c=3 2x, c=4 2x je 778/778, rc 0. Reihenfolge der Dateien nicht erzwungen, also gleiche Bedingungen wie in der CI.

### Runde 2
**Adversary:** Der Standardlauf (14 parallel) scheitert an migrate.test.ts:208. Hat die Änderung das verursacht oder verschlimmert?
**Implementierer:** (belegt durch mich)
- Mit Datei, Standard-Concurrency: 3 von 3 rot, nur migrate.test.ts „AC-3: after a failed run the lock is free…“ (5,2 s, lockIsFree), 777/778.
- Ohne die Datei (Kopie unter dem Scratchpad, Repo unberührt), Standard-Concurrency: 1 von 3 grün (752/752), 2 von 3 rot mit demselben Fehler (751/752). Der Fehler tritt also auch ohne die Datei auf und ist dort nicht stabil reproduzierbar; er ist Vorbestand (Wettlauf um die clusterweite Migrationssperre bei sehr hoher Parallelität).
- Verschlimmert? Stichprobe 3/3 gegen 2/3 reicht statistisch nicht für „verschlimmert“, die Datei migriert jetzt nur noch einmal (vorher 26 Mal), und bei c=2 bis 4 (CI: 4 Kerne, Standard = 3) ist die Suite mit Datei 6/6 grün. Kein Befund dieser Änderung; als Vorbestand zu melden.
- Regression: `KEEP_GOING=1 BASE=origin/main Scripts/test-vertrag.sh` (nach `git fetch origin main`) Exit 0, 10 Checks, Gegenproben 1 bis 7 wie erwartet.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Keine Tabelle angehängt. Die Änderung schreibt keine Produktionsfelder (nur Dokumente, Daten, Testcode, CI-Filter).

## Verdict

**VERIFIED**

Begründung: F001 behoben (Gesamtsuite 6/6 grün bei c=2/3/4, 778/778, 0 skipped; gleiche 26 Fälle und Assertions, Konto-Isolation trägt), F002 behoben, Skript Exit 0 mit 10 Checks. Vorbestand, nicht von dieser Änderung: migrate.test.ts:208 scheitert bei Standard-Concurrency (14 parallel) auch ohne vertrag.test.ts (2 von 3). Er sollte als eigenes Issue erfasst werden; die CI mit 4 Kernen ist davon in den Läufen nicht betroffen.

## Geprüfte Dateien

- sha256:6dde5efb9cf035dc616f4bcaeb08478a0343b80a0a318301359a6bf33192cfd2  .github/workflows/server.yml
- sha256:a85108dae124ab3f96a314355498c471c1d47b365ff71d77846318985c603683  CLAUDE.md
- sha256:6a3705fffdbfb5c81075ef679ae8e7e72e8b6d9a8b4049627cdd6e54485ef306  Contracts/deliveries/vertrag/s4-zazen-25.json
- sha256:e5550402eea465dcc634b1049943f2a4447cf0dba8466806c49fc7b0e6a8bb04  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- sha256:d783424e2bfb2a63e17be5e138a8fd15f9c7abf41eeba0228f661f7ac75a7de6  DOCS/vertrag/felder.json
- sha256:e4fc7f8c6331ae50ef5f6d3cff5aa73999c4c3b473b7c283e134efe1a615a1ff  DOCS/vertrag/lieferformat.md
- sha256:c8f05bbc0b0cb88d541e53cf53f0cf00d175e5437565060bc9447428b724bdc7  Scripts/test-vertrag.sh
- sha256:560e6bf821f7f592214f5e17a1d3070110f56a630709681b84ae51ddd80313f3  server/test/vertrag.test.ts

## Prüfbasis

- base: cf412202e9125425dcc3383a63c6590054b22e03
- blob:b953562f9b7161fc5d9f89d04115d96e228c866e  .github/workflows/server.yml
- blob:0a842d2d0586d190400e3e26fe6df06b93d65cc5  CLAUDE.md
- blob:e27d24ec1aa95e99b4398ac449a0f3462c4d6c07  Contracts/deliveries/vertrag/s4-zazen-25.json
- blob:d5f1e7b1e7d0222ff689abb93887d7cda8e19500  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- blob:b99f8e1de8536d4c2a437659aba92bff03709059  DOCS/vertrag/felder.json
- blob:2a66aa21c3937b91c4da108516756a2bbee02492  DOCS/vertrag/lieferformat.md
- blob:ec3400eaf6d64d1a4f47f3eba6ec4afe352a7d49  Scripts/test-vertrag.sh
- blob:090d3b4b2bb0740eec5a2e2aa13efc811c467a24  server/test/vertrag.test.ts
- fp:9bdfea4add9619d274e6023562ce76085782e7f90668915de3aaaca86da6cc38  .github/workflows/server.yml
- fp:57f0a5825ba16d846525e652698b676de1068dd2181017e07c3f1f20b0c284a9  CLAUDE.md
- fp:45380c4b48e016227aa3704f6a1d995e94572ac7921aec37cecd8e3d710532b2  Contracts/deliveries/vertrag/s4-zazen-25.json
- fp:6a52e2d4036b1dd044c03fc2dcedb5f3197b21fcae429ffd4f4fee4245fe4615  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- fp:2271d47afdc35fdb3c5b3547b860b58cd862c8d86815bcde8697b2037f1dbd05  DOCS/vertrag/felder.json
- fp:7469a591475ac66fc08130d2f6251012ea76ebf64ea2679bde45627f02d2052e  DOCS/vertrag/lieferformat.md
- fp:bb6207e575a91ca155bdc272f14e6bf222d9125a5244b1d90cae515825ec3e70  Scripts/test-vertrag.sh
- fp:500b16e4c44a7106515bc77595f54c41a329fb9d2ddb266199b33c8b770ae13b  server/test/vertrag.test.ts

## Geprüfte Dateien

- sha256:6dde5efb9cf035dc616f4bcaeb08478a0343b80a0a318301359a6bf33192cfd2  .github/workflows/server.yml
- sha256:a85108dae124ab3f96a314355498c471c1d47b365ff71d77846318985c603683  CLAUDE.md
- sha256:6a3705fffdbfb5c81075ef679ae8e7e72e8b6d9a8b4049627cdd6e54485ef306  Contracts/deliveries/vertrag/s4-zazen-25.json
- sha256:e5550402eea465dcc634b1049943f2a4447cf0dba8466806c49fc7b0e6a8bb04  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- sha256:d783424e2bfb2a63e17be5e138a8fd15f9c7abf41eeba0228f661f7ac75a7de6  DOCS/vertrag/felder.json
- sha256:e4fc7f8c6331ae50ef5f6d3cff5aa73999c4c3b473b7c283e134efe1a615a1ff  DOCS/vertrag/lieferformat.md
- sha256:c8f05bbc0b0cb88d541e53cf53f0cf00d175e5437565060bc9447428b724bdc7  Scripts/test-vertrag.sh
- sha256:560e6bf821f7f592214f5e17a1d3070110f56a630709681b84ae51ddd80313f3  server/test/vertrag.test.ts

## Prüfbasis

- base: cf412202e9125425dcc3383a63c6590054b22e03
- blob:b953562f9b7161fc5d9f89d04115d96e228c866e  .github/workflows/server.yml
- blob:0a842d2d0586d190400e3e26fe6df06b93d65cc5  CLAUDE.md
- blob:e27d24ec1aa95e99b4398ac449a0f3462c4d6c07  Contracts/deliveries/vertrag/s4-zazen-25.json
- blob:d5f1e7b1e7d0222ff689abb93887d7cda8e19500  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- blob:b99f8e1de8536d4c2a437659aba92bff03709059  DOCS/vertrag/felder.json
- blob:2a66aa21c3937b91c4da108516756a2bbee02492  DOCS/vertrag/lieferformat.md
- blob:ec3400eaf6d64d1a4f47f3eba6ec4afe352a7d49  Scripts/test-vertrag.sh
- blob:090d3b4b2bb0740eec5a2e2aa13efc811c467a24  server/test/vertrag.test.ts
- fp:9bdfea4add9619d274e6023562ce76085782e7f90668915de3aaaca86da6cc38  .github/workflows/server.yml
- fp:57f0a5825ba16d846525e652698b676de1068dd2181017e07c3f1f20b0c284a9  CLAUDE.md
- fp:45380c4b48e016227aa3704f6a1d995e94572ac7921aec37cecd8e3d710532b2  Contracts/deliveries/vertrag/s4-zazen-25.json
- fp:6a52e2d4036b1dd044c03fc2dcedb5f3197b21fcae429ffd4f4fee4245fe4615  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- fp:2271d47afdc35fdb3c5b3547b860b58cd862c8d86815bcde8697b2037f1dbd05  DOCS/vertrag/felder.json
- fp:7469a591475ac66fc08130d2f6251012ea76ebf64ea2679bde45627f02d2052e  DOCS/vertrag/lieferformat.md
- fp:bb6207e575a91ca155bdc272f14e6bf222d9125a5244b1d90cae515825ec3e70  Scripts/test-vertrag.sh
- fp:500b16e4c44a7106515bc77595f54c41a329fb9d2ddb266199b33c8b770ae13b  server/test/vertrag.test.ts
