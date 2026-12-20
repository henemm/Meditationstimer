---
entity_id: feat-318-verbindung-haelt
type: bugfix
created: 2026-12-20
updated: 2026-12-20
status: draft
workflow: feat-318-verbindung-haelt
issue: 318
epic: 326
---

# Mini-Spec: Eine genutzte Claude-Verbindung hält (#318)

Von Claude lieferbar: ja, unverändert; geändert wird nur, wie lange die Verbindung gilt. Kein App-Code, kein sichtbarer Text, kein Entwurf nötig.

- [ ] Approved

## Ziel vor Ticket

- **Bereich:** alle drei (Meditation, Workout, Gewohnheiten). **Baustein:** die Verbindung, über die Claude liefert.
- **Gibt es schon:** Anmeldung, Erneuerung, Widerruf und Konto löschen.
- **Echter Unterschied:** Die Verbindung endet heute trotz täglicher Nutzung nach 14 oder 30 Tagen.

## Ursache

1. `expiresWithSession` ist in `server/src/oauth-provider.ts` nicht gesetzt. Die Vorgabe von `oidc-provider` 9.13.3 (`lib/helpers/defaults.js:302`) bindet Zugänge ohne `offline_access` an die Browser-Sitzung (14 Tage). Das Merkmal wandert beim Erneuern mit (`lib/actions/grants/refresh_token.js:132`).
2. Die Zustimmung (`Grant`) endet fest 30 Tage nach dem Verbinden; Erneuern liest sie nur.

Beides ist am Code gelesen; die roten Tests stellen es nach.

## Grundlage

PO-Entscheidung vom 2026-12-20 im Issue: 90 Tage ohne Nutzung, jede Erneuerung verlängert. Vorlage: Restock #393 (Commit `5dafb87`, Spec `claude-dienst-verbindungsdauer.md`), dort im Betrieb.

## Lösung

1. `expiresWithSession: async () => false`.
2. `TTL.Grant` **und** `TTL.RefreshToken` auf 90 Tage. Zugriffs-Token (1 h) und Browser-Sitzung (14 Tage) bleiben.
3. Vor jeder Ausgabe eines Refresh-Tokens (`issueRefreshToken` beim Einlösen des Codes, `rotateRefreshToken` beim Erneuern) setzt der Dienst die Zustimmung auf 90 Tage ab jetzt. Neu dafür: `PgAdapter.extend(id, expiresIn)`, ein reines `UPDATE` auf eine vorhandene, nicht abgelaufene Zeile (`expires_at` und `payload.exp` gemeinsam). Keine Zeile getroffen: `invalid_grant`, das alte Token bleibt unverbraucht. `grant.save()` ist verboten, es würde eine gleichzeitig widerrufene Zustimmung neu anlegen.
4. Migration `011_token_ohne_sitzung.sql` entfernt `expiresWithSession` aus den Zeilen der Modelle `AuthorizationCode`, `AccessToken` und `RefreshToken`, sonst nichts.
5. Widerruf durch das Programm einschalten (`features.revocation`, wie Restock): nur der Client, für den das Token ausgestellt wurde, darf widerrufen; jeder andere erhält 200 ohne Wirkung. Nachtrag 2026-12-20: AC-4 setzt ihn voraus, beim Schreiben der roten Tests zeigte sich, dass der Endpunkt hier nie eingeschaltet war (404).

## Acceptance Criteria

- **AC-1:** GIVEN eine verbundene KI WHEN die Browser-Sitzung abgelaufen ist THEN antwortet `/mcp` weiter 200 und die Erneuerung gelingt, auch mehrfach. Test: #318-T1
- **AC-2:** GIVEN eine genutzte Verbindung WHEN der Zugang erneuert oder ein neuer Code eingelöst wird THEN enden Zustimmung und neues Refresh-Token 90 Tage ab diesem Zeitpunkt, beliebig oft, auch über das alte Ende hinaus. Test: #318-T2, #318-T3
- **AC-3:** GIVEN eine Verbindung ohne Nutzung WHEN 89 Tage seit der letzten Erneuerung vergangen sind THEN gelingt die Erneuerung noch; WHEN 90 Tage vergangen sind THEN ist sie beendet (`invalid_grant`, `/mcp` 401), und nichts belebt sie wieder. Test: #318-T2, #318-T4
- **AC-4:** GIVEN Konto gelöscht, Zugang vom Programm widerrufen oder Refresh-Token schon verbraucht WHEN die KI erneuert oder anfragt THEN wird sie sofort abgewiesen und nichts wird verlängert, auch nicht bei gleichzeitigem Widerruf; ein fremdes Programm kann nicht widerrufen. Test: #318-T5, #318-T6, #318-T9
- **AC-5:** GIVEN eine gebundene Verbindung aus der Zeit vor der Änderung WHEN Migration 011 läuft THEN ist das Merkmal bei allen drei Modellen weg, alles andere unverändert, und die Verbindung läuft ohne neues Verbinden weiter. Test: #318-T7
- **AC-6:** GIVEN ein verbundenes Konto WHEN sich der Nutzer in der App abmeldet THEN bleibt die Claude-Verbindung wie bisher bestehen. Test: #318-T8
- **AC-7:** GIVEN `openspec/specs/integrations/claude-anmeldung.md` WHEN #318 ausgeliefert ist THEN nennt die Spec dort Dauer, Verlängerung und was die Verbindung beendet. Test: Durchsicht
- **AC-8 (nachgelagert):** GIVEN der Dienst im Betrieb WHEN ausgerollt wurde THEN ist Migration 011 angewandt, kein Token trägt mehr die Bindung, `/health` ist in Ordnung, `/mcp` ohne Zugang antwortet 401, und die Verlängerung auf rund 90 Tage ist an einer echten Erneuerung abgelesen. Nachweis im Issue, nur Zahlen und Daten, keine Kennungen

## Scope

- **Geändert:** `server/src/oauth-provider.ts`, `server/src/oauth-adapter.ts` (zusammen rund 40 Zeilen), `server/test/oauth-provider.test.ts`, `openspec/specs/integrations/claude-anmeldung.md`.
- **Neu:** `server/migrations/011_token_ohne_sitzung.sql`.
- **Nicht dabei:** Tür öffnen (#334), Datenschutztext (#335), App-Code, Höchstdauer, einzelne Verbindungen in der App beenden.
- Info.plist, AppStorage, Audio, Abhängigkeiten, Umgebungsvariablen: unverändert.

## Test Plan

Rot zuerst in `server/test/oauth-provider.test.ts`, gegen echtes Postgres und den echten Dienst über HTTP (`server/scripts/test-local.sh`). Die Bibliothek liest `Date.now()`; gealtert wird durch Zurückdatieren der Zeilen.

- #318-T1 bis T8 nach den Tests #393-T1 bis T8 aus Restock, mit 90 statt 30 Tagen und ohne Kontosperre (gibt es hier nicht). T7 legt die Datenbank mit 001 bis 010 an.
- T4 und T6 prüfen zum Teil Verhalten, das schon heute gilt; rot sind sie dort, wo Dauer oder Verlängerung fehlen. Tests, die von Anfang an grün sind (T8 und Teile von T5), sichern das Bestehende ab und werden im Testprotokoll so benannt.
- Danach Typprüfung und alle Dienst-Tests grün, weil die Änderung die Anmeldung betrifft.

## Nebenwirkungen und Grenzen

- Ein vergessener oder gestohlener Zugang bleibt bis zu 90 Tage nutzbar, bei Nutzung länger; Schutz bleibt die Erkennung eines doppelt benutzten Refresh-Tokens.
- Verbindet jemand dasselbe Programm neu, endet die alte Verbindung erst nach 90 Tagen ohne Nutzung.
- Ein bestehendes Refresh-Token behält sein altes Ende (30 Tage ab letzter Erneuerung); erst die nächste Erneuerung gibt 90 Tage.
- **Rückweg:** Der vorige Stand des Dienstes übergeht Migration 011; umgestellte Token gelten dort weiter. Erneuert er während des Wechsels noch ein Token, kann es die Bindung wieder tragen, deshalb nach dem Wechsel zählen und bei Bedarf den Befehl aus 011 wiederholen.

## Alternativen

- **Sehr lange feste Zustimmung statt Verlängerung:** einfacher, lässt ungenutzte Zugänge jahrelang offen und hilft bestehenden nicht. Verworfen.
- **30 Tage ohne Nutzung wie Restock:** vom PO verworfen.
- Keine ADR kippt; es ändert sich nur die Dauer aus der übernommenen Loose-Ends-Vorgabe.

## Definition of Done

- [ ] Alle Dienst-Tests und die Typprüfung grün, lokal und in der CI
- [ ] Migration an einer Wegwerf-Datenbank mit gebundenen Token belegt (#318-T7)
- [ ] Nach einer Sicherung ausgerollt und mit Zahlen belegt (AC-8); die Tür aus #334 bleibt zu
- [ ] Dauer in `openspec/specs/integrations/claude-anmeldung.md` beschrieben
- [ ] Issue erst geschlossen, wenn der Beleg aus dem Betrieb dort steht
