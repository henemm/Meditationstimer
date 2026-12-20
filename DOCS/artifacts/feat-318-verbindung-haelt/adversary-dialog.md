# Adversary Dialog — feat-318-verbindung-haelt
Spec: DOCS/specs/fast/feat-318-verbindung-haelt.md
Datum: 2026-12-20 11:04

## Checkliste
- [x] **AC-1:** GIVEN eine verbundene KI WHEN die Browser-Sitzung abgelaufen ist THEN antwortet `/mcp` weiter 200 und die Erneuerung gelingt, auch mehrfach. Test: #318-T1
  Beleg: #318-T1: alle Session-Zeilen gelöscht, /mcp 200, drei Erneuerungen gelingen; server/src/oauth-provider.ts:121
- [x] **AC-2:** GIVEN eine genutzte Verbindung WHEN der Zugang erneuert oder ein neuer Code eingelöst wird THEN enden Zustimmung und neues Refresh-Token 90 Tage ab diesem Zeitpunkt, beliebig oft, auch über das alte Ende hinaus. Test: #318-T2, #318-T3
  Beleg: #318-T2 (vier Erneuerungen, je 90 Tage ±60 s in Spalte und payload.exp, über das alte Ende hinaus) und #318-T3 (neuer Code)
- [x] **AC-3:** GIVEN eine Verbindung ohne Nutzung WHEN 89 Tage seit der letzten Erneuerung vergangen sind THEN gelingt die Erneuerung noch; WHEN 90 Tage vergangen sind THEN ist sie beendet (`invalid_grant`, `/mcp` 401), und nichts belebt sie wieder. Test: #318-T2, #318-T4
  Beleg: #318-T2 (89 Tage: gelingt) und #318-T4 (90 Tage: invalid_grant, /mcp 401, gültiges Refresh-Token belebt die Zustimmung nicht)
- [x] **AC-4:** GIVEN Konto gelöscht, Zugang vom Programm widerrufen oder Refresh-Token schon verbraucht WHEN die KI erneuert oder anfragt THEN wird sie sofort abgewiesen und nichts wird verlängert, auch nicht bei gleichzeitigem Widerruf; ein fremdes Programm kann nicht widerrufen. Test: #318-T5, #318-T6, #318-T9
  Beleg: #318-T5, #318-T6, #318-T9; eigene Angriffe A1, A2, A5 in Runde 2
- [x] **AC-5:** GIVEN eine gebundene Verbindung aus der Zeit vor der Änderung WHEN Migration 011 läuft THEN ist das Merkmal bei allen drei Modellen weg, alles andere unverändert, und die Verbindung läuft ohne neues Verbinden weiter. Test: #318-T7
  Beleg: #318-T7: Datenbank mit 001 bis 010 und gebundenen Token, nach 011 nur das Merkmal weg, Verbindung läuft weiter
- [x] **AC-6:** GIVEN ein verbundenes Konto WHEN sich der Nutzer in der App abmeldet THEN bleibt die Claude-Verbindung wie bisher bestehen. Test: #318-T8
  Beleg: #318-T8 (von Anfang an grün, sichert Bestehendes ab)
- [x] **AC-7:** GIVEN `openspec/specs/integrations/claude-anmeldung.md` WHEN #318 ausgeliefert ist THEN nennt die Spec dort Dauer, Verlängerung und was die Verbindung beendet. Test: Durchsicht
  Beleg: Durchsicht: Abschnitt 5a nennt 90 Tage, Verlängerung, Endgründe, Migration 011 und das Abmelden
- [ ] **AC-8 (nachgelagert):** GIVEN der Dienst im Betrieb WHEN ausgerollt wurde THEN ist Migration 011 angewandt, kein Token trägt mehr die Bindung, `/health` ist in Ordnung, `/mcp` ohne Zugang antwortet 401, und die Verlängerung auf rund 90 Tage ist an einer echten Erneuerung abgelesen. Nachweis im Issue, nur Zahlen und Daten, keine Kennungen — NACHGELAGERT — NACHGELAGERT
  Beleg: nachgelagert, Nachweis nach dem Ausrollen im Issue

## Dialog

### Runde 1
**Adversary:** Beweis je AC gefordert und selbst erhoben: `server/scripts/test-local.sh`, Exit 0, Typprüfung grün, 1722 Tests, 0 Fehler, 0 übersprungen (adversary-test-output.txt), #318-T1 bis T9 grün. Bibliothek gelesen (refresh_token.js, grant_common.js:106): `rotateRefreshToken` wird nach Konto-, Verbraucht- und Ablaufprüfung und vor `consume()` gefragt; ein verbrauchtes Token erreicht `extend` nie.
**Implementierer:** keine Antwort nötig (Prüfung ohne Rückfrage).

### Runde 2
**Adversary:** Eigene Angriffe mit einer Wegwerf-Kopie der Testdatei. A1: dasselbe Refresh-Token dreimal parallel, alle abgewiesen, keine Zustimmung und kein lebendes Token übrig. A2: eingelöster Code erneut, 400 invalid_grant, nichts verlängert. A5: Widerruf und Erneuerung gleichzeitig, achtmal, jedes Mal Widerruf 200 und Erneuerung invalid_grant, nichts übrig. A8: nach Anmeldung und Erneuerung trägt keine Zeile `expiresWithSession`. Nicht erzwingbar war der Fall, dass die Erneuerung knapp gewinnt; am Code begründet: `extend` ist ein UPDATE ohne Anlegen, ein späterer Widerruf löscht Zustimmung und Token.
**Implementierer:** keine Antwort nötig.

## Herkunft der Vorbedingungen

Ausgangszustand aus dem echten Ablauf: Anmeldung mit PKCE, Zustimmung und Code über HTTP gegen echtes Postgres und den echten Dienst. Von Hand gesetzt sind nur das Zurückdatieren (Spalte und Payload gemeinsam), das Löschen der Session-Zeilen und in T7 die gebundenen Token auf dem Stand 001 bis 010. Restlücke: echter Zeitablauf; die Verlängerung zeigt AC-8 im Betrieb.

## Befunde

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: server/src/oauth-provider.ts:123
  Description: Zwei gleichzeitige Erneuerungen mit demselben Refresh-Token beenden die ganze Verbindung (Wiederverwendungserkennung der Bibliothek, Altbestand).
  Spec requirement: Nebenwirkungen und Grenzen, Schutz bei doppelt benutztem Refresh-Token
  Conflict: keiner, so gewollt.
  Remediation: keine.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: server/src/oauth-provider.ts:123
  Description: `extend` läuft vor dem Verbrauchen des alten Tokens; scheitert das Verbrauchen danach, kann die Zustimmung verlängert sein, ohne dass ein neues Token entstand.
  Spec requirement: AC-4
  Conflict: keiner, nur bei einer ohnehin gültigen Erneuerung.
  Remediation: keine.

Code reference: server/src/oauth-adapter.ts:83
Code reference: server/src/oauth-adapter.ts:91
Code reference: server/src/oauth-provider.ts:98
Code reference: server/src/oauth-provider.ts:121
Code reference: server/src/oauth-provider.ts:127
Code reference: server/src/oauth-provider.ts:143
Code reference: server/migrations/011_token_ohne_sitzung.sql:5
Code reference: .github/workflows/server.yml:87

## Verdict

**VERIFIED**

AC-1 bis AC-7 mit Test und Codestelle belegt, keine blockierenden Befunde. AC-8 ist nachgelagert.

## Geprüfte Dateien

- sha256:1cf194c23fdd0c86cbc65c217628643c09cc47fc563505ff70ee3a8e8abe4c90  .github/workflows/server.yml
- sha256:0dc086f28a387b894c6b3e462b08e7c432395d78621c420487a4556b71bd0a46  server/migrations/011_token_ohne_sitzung.sql
- sha256:a05375127cebc56fe25abdd428201dbdffdcdbed770b125ffb3ef0656b2a9f2c  server/src/oauth-adapter.ts
- sha256:76fe4ce2c9f651f549349ec795f8bfb092ed59d0cec717ccf294622b34af3224  server/src/oauth-provider.ts

## Prüfbasis

- base: 072eb82ee989f6056d79820452328d41f02703b1
- blob:70d5f94a79ed4ca131cc10a7ea3e8db21edb4418  .github/workflows/server.yml
- blob:d5d844e164feed0367756f0627a10b66f7ae242e  server/migrations/011_token_ohne_sitzung.sql
- blob:b0c10ad68b03918e5d69f5ac03e48974b950721d  server/src/oauth-adapter.ts
- blob:3b9060a6c06600df4eb66769b219c541bfa1bfee  server/src/oauth-provider.ts
- fp:9810923e2e62d00461185e39b439bdafb4d5db77bb98e17963f60fec13a6a8fb  .github/workflows/server.yml
- fp:1c2f6a102a7f2c6485c98fc3bf141a3b45a1a711a54d3387eee2a748ed7ae994  server/migrations/011_token_ohne_sitzung.sql
- fp:5c0ea8a924e496f42c389baa9b6d9aa8eb258c3953c67eca71c723167e21f24a  server/src/oauth-adapter.ts
- fp:1afb516857cdc85220e67619b70c208e311bef5b97f28c6bdf72eb70ae6c0d48  server/src/oauth-provider.ts
