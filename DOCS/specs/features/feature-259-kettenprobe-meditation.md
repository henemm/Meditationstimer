---
entity_id: feature-259-kettenprobe-meditation
type: feature
created: 2026-12-10
updated: 2026-12-10
status: draft
workflow: s13-kettenprobe-230
issue: 259
epic: 160
step: S13, Schnitt 1 von 4 (Teil von #230)
parent: kettenprobe
---

# S13 Schnitt 1: Kettenprobe am lokalen Dienst, Aufbau und Meditation (#259, Teil von #230, Epic #160)

Von Claude lieferbar: ja, unverändert; die Probe beweist es über die ganze Kette (Werkzeug am laufenden Dienst, Anmeldung, Abholung, Abspielen, Rückmeldung). Kein neuer Inhalt, keine neue Inhaltsart, kein neuer sichtbarer Text. Eine kleine regelbasierte Ergänzung am Dienst (Hinweis bei wartenden Lieferungen der Fassung 2, AC-7/16).

Verbindliche Grundlage: `DOCS/context/s13-kettenprobe-230.md`. Maßstab: Issue #230 (AC-1 bis AC-24), D1 bis D14 im Epic #160.

## Approval

- [ ] Approved

Keine Produktfrage offen: Entscheidungen sind technisch und vom Tech Lead getroffen.

## Ziel vor Ticket

- **Bereich:** Meditation (Schnitt 1); Workout (#260), Gewohnheiten (#261), Rest (#262) folgen.
- **Baustein:** die Lieferkette selbst. Was es schon gibt: Dienst-Tests (Werkzeug → Lieferung) und UI-Tests (Datei → App).
- **Echter Unterschied:** Kein Test verbindet beide über Anmeldung, Abholung und Rückmeldung. Das ist weder Kosmetik noch ein Einzelfall des Bestehenden.

## Purpose

Ein Befehl (`Scripts/kettenprobe.sh`) startet einen Wegwerf-Dienst mit leerer Datenbank, eine Apple-Attrappe und die App im Simulator. Claudes Werkzeuge liefern dort Meditationen aus den Paaren des Vertrags; die App meldet sich echt am lokalen Dienst an, holt ab, spielt ab und meldet zurück. Der Dienst sieht das Ergebnis in `delivery_status` und `history`.

## Source

- Issue #259, #230, Epic #160; ADR 0002 (keine neue ADR)
- Dienst: `server/src/main.ts` (`start()`, Optionen `auth`, `oauth`, `extraRoutes`, :31-33), `server/src/read-tools.ts` (`deliveryStatusDoc` :193), `server/test/auth.test.ts` (Muster Apple-Attrappe), `server/test/mcp-client.ts` (`connect`, `call`, `json`)
- App: `Meditationstimer iOS/Claude/ClaudeWiring.swift` (`serviceURL` :23, `makeAccount` :39, `usesStandIn` :56, `UITestTransport` :68), `Claude/ClaudeSync.swift` (`isSilent` :36), `Claude/ServiceClient.swift` (:65 `X-Delivery-Formats`), `Claude/ClaudeSettingsView.swift` (`signInWithStandIn` :96), `Claude/KeychainSessionStore.swift` (:57), `Meditationstimer_iOSApp.swift` (`makeClaudeSync` :51, `makeModelContainer` :62)

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine (stützt sich auf ADR 0002)
- **Gewählt:** Startargument `uitest-service` mit `UITEST_SERVICE_URL`: nur Debug-Bau, nur zusammen mit `enable-testing`, nur http zu `localhost`/`127.0.0.1`. Echter Netzweg, echter Schlüsselbund (eigener Eintrag), echte Anmeldung `/auth/apple`, echter Abgleich; ersetzt wird nur Apples Anmeldefenster.
- **Alternativen (verworfen):** App ohne `enable-testing` (Prüfwerte fehlen, Anmeldefenster im Simulator nicht bedienbar); Sitzungstoken per Startargument (umgeht die Anmeldung, AC-20); Unit-Test der Abholung gegen den lokalen Dienst (belegt weder Sichtbarkeit noch Ende, AC-2/AC-22). Keine frühere Entscheidung kippt.

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| `start()` in `server/src/main.ts` | module | Dienst unverändert mit Attrappe starten |
| `server/test/mcp-client.ts` | module | Muster für MCP-Aufrufe; der Prüfdienst nutzt einen echten HTTP-Client an `/mcp` |
| `server/scripts/test-local.sh` | tool | Wegwerf-Postgres (nur TCP) |
| `Scripts/run-uitests.sh` | tool | UI-Läufe, `UITEST_NO_RETRY=1` |
| `KetteMeditationHilfe.swift`, `HealthSheetHelper.swift` | module | Hilfen nur nutzen, nicht ändern |
| Paare unter `Contracts/deliveries/vertrag/` | data | `s4-zazen-25`, `s5-koerperreise-am-abend`, `s2-wim-hof-runden`, `s11-wim-hof-sperrbildschirm`, `zusatz-s4-stille-kurz` |

## Grenzen (Tabu)

- Dateien der Sitzung #229 unberührt: `KetteUITestCase*.swift`, `HealthSheetHelper.swift`, `ReminderL*UITests.swift`, `server/test/kette.ts`.
- Kein `uitest-claude-apply` in den Kettenprobe-Dateien; Paare nur als `input` und Vergleich.
- Hennings Geräte tabu; nur Simulator. Vor jedem Lauf die Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` (nimmt `Scripts/kettenprobe.sh` selbst).
- Workout, Gewohnheiten, Erinnerungen, Lesewerkzeuge: spätere Schnitte.

## Acceptance Criteria

Nummern aus #230, soweit Schnitt 1 sie trägt. AC-25 und AC-26 sind neu in diesem Schnitt. Welcher Test welches Kriterium belegt, steht im Test Plan.

- **AC-1:** (Aufbau) GIVEN ein sauberer Rechner WHEN `Scripts/kettenprobe.sh` läuft THEN starten Wegwerf-Postgres (leer), Prüfdienst und App im Simulator; Anmeldung geht nur an die Attrappe (kein echtes Konto, kein Zugriff auf `habits.henemm.com`); jede unbekannte Adresse in der Apple-Attrappe ist ein Fehler, kein Durchgriff.
- **AC-2:** (Zazen 25) GIVEN neues Konto, angemeldet WHEN `breath_create` mit dem `input` von `s4-zazen-25.json` am laufenden Dienst THEN `delivery_status` zeigt davor `waiting`; nach dem Abholen erscheint der Inhalt ohne Zutun unter „Meditationen“, ist startbar, und `delivery_status` zeigt `accepted`. Die Kennung ist die vom Dienst vergebene, nie die feste aus dem Paar.
- **AC-6:** (Ändern und Zurücknehmen, deckt auch AC-14) GIVEN Zazen 25 ist angekommen WHEN `item_update` mit `update.input` des Paars (Name „Zazen 20“, 1200 s) und danach `item_withdraw` THEN zeigt die App nach dem jeweils nächsten Abholen den neuen Namen und die neue Dauer bzw. nichts mehr; Kennung wie in AC-2.
- **AC-7:** (ältere App, deckt auch AC-16) GIVEN die App meldet mit `UITEST_SERVICE_FORMATS=1` nur Fassung 1 WHEN „Körperreise am Abend“ (`s5-koerperreise-am-abend.json`, Satz je Abschnitt, Fassung 2) geliefert wird THEN kommt sie nicht an, `delivery_status` bleibt `waiting` und nennt im Feld `note` den Grund; nach Neustart mit `UITEST_SERVICE_FORMATS=1,2` kommt sie an. Dienst-Ergänzung siehe Implementation Details 7.
- **AC-8:** (Ablehnung) GIVEN ein ungültiger `breath_create` WHEN der Dienst ihn prüft THEN antwortet er mit Feldpfad und Ausweg, `delivery_status` bleibt leer, und die Liste „Meditationen“ ist nach dem Abholen unverändert.
- **AC-10:** (Inhalte über die Kette) GIVEN je eine Lieferung THEN (a) Satz je Abschnitt: `atem.session.sectionText` zeigt den gelieferten Satz (`s5-koerperreise-am-abend`); (b) Wim-Hof-Runden (`s2-wim-hof-runden`): Halten bis Tippen (`atem.session.holdTap`) erscheint, Tippen führt zum nächsten Abschnitt bzw. Rundenwechsel (erste Runde 30×4 s = 120 s; genügt der Weg bis in das Halten, Tippen und der nächste Abschnitt); (c) Sperrbildschirm (`s11-wim-hof-sperrbildschirm`): `liveactivity.held` zeigt den gemeldeten Zustand. Alle erwarteten Werte stammen aus dem Paar, keine festen Texte.
- **AC-15:** (bis zum Ende, Neustart, Rückblick, deckt auch AC-22) GIVEN „Kurze Stille“ (`zusatz-s4-stille-kurz.json`, 70 s + 10 s) WHEN die Sitzung läuft THEN wechselt der Abschnitt 1/2 → 2/2, die Sitzung schließt sich am Ende; nach App-Neustart ohne Reset ist der Inhalt noch da; nach der Abschrift des Neustarts zeigt `history` am Dienst die Einheit (Dauer, Kennung bzw. Name). Die „gefüllte Karte“ aus AC-15 gehört zu Schnitt 3 (#261).
- **AC-18:** (echter Netzweg, deckt auch AC-20) GIVEN `uitest-service` + `UITEST_SERVICE_URL` WHEN die App anmeldet THEN läuft echte Anmeldung `/auth/apple` mit Token der Attrappe, echter Schlüsselbund, echter Abgleich. Statische Prüfung: in `Kettenprobe*.swift` kommt `uitest-claude-apply` nicht vor.
- **AC-19:** (Sprache) GIVEN die Kettenprobe-Tests THEN erzwingen sie keine Sprache (kein `-AppleLanguages`) und suchen über Kennungen; `Tests/release/test-234-sprache.sh` bleibt grün ohne neue Ausnahme.
- **AC-23:** (Netzfehler) GIVEN gültige Sitzung WHEN die App gegen einen toten Port gestartet wird THEN bleibt die Lieferung `waiting`, vorhandene Inhalte bleiben, die App ist bedienbar und die Sitzung bleibt bestehen; danach gegen den richtigen Dienst gestartet kommt die Lieferung an, Status `accepted`.
- **AC-24:** (Beleg) GIVEN ein vollständiger Lauf THEN liegt das Video (`simctl io recordVideo`) unter `DOCS/artifacts/s13-kettenprobe-230/` und ist im Issue eingebettet; keine stillen Wiederholungen (`UITEST_NO_RETRY=1`); die versteckte Wiederholung von `run-uitests.sh` bei „Code=64“ wird als Befund gemeldet, der Lauf gilt dann als fehlgeschlagen.
- **AC-25:** (Sicherheit der Weiche) GIVEN die Weiche in `ClaudeWiring` THEN gilt sie nur im Debug-Bau, nur mit `enable-testing` UND `uitest-service`, nur für http zu `localhost`/`127.0.0.1`; mit `enable-testing`, aber ungültiger Adresse gilt das bisherige Stand-in ohne Netz, nie die Betriebsadresse; Anmeldung und Abholung nutzen nachweislich dieselbe Adresse (eine gemeinsame Stelle); ohne `uitest-service` verhält sich alles wie heute (Bestandstests grün). Unit-Tests.
- **AC-26:** (Prüfdienst in der automatischen Prüfung) GIVEN `server/test/kettendienst.test.ts` WHEN `npm test` läuft (auch in CI) THEN fährt es Anmeldung → Werkzeug über HTTP an `/mcp` → claim → result → `delivery_status`/`history` ohne App.
- **AC-9:** (Lauf) Der Lauf meldet `Executed N tests` mit N ≥ 1 und 0 übersprungen; ein dokumentierter Befehl (CLAUDE.md, Abschnitt XCUITest, Startargumente); höchstens 250 Zeilen App-Code.

## Scope

### Affected Files (App-Code, Grenze ≤250 Zeilen, geschätzt 60 bis 90)

| File | Change Type | Description |
|------|-------------|-------------|
| `Meditationstimer iOS/Claude/ClaudeWiring.swift` | MODIFY | `usesTestService`, `makeClient(info:arguments:environment:)`; `makeAccount` nutzt sie |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY | `makeClaudeSync` nutzt `makeClient`; Reset von UserDefaults und Probe-Eintrag vor dem Lesen von Konto und Einstellungen |
| `Meditationstimer iOS/Claude/ClaudeSettingsView.swift` | MODIFY | Prüfknopf holt im Probe-Modus Token und Code von `/test/apple` |
| `Meditationstimer iOS/Claude/ServiceClient.swift` | MODIFY | Fassungen einstellbar (Vorgabe `1,2`) |
| `Meditationstimer iOS/Claude/KeychainSessionStore.swift` | MODIFY | eigener Eintrag für die Probe |

`ClaudeSync.swift` bleibt unverändert: `isSilent` gilt wie heute; `makeClaudeSync` im App-Struct lässt den Abgleich nur dann trotz `enable-testing` zu, wenn `ClaudeWiring.usesTestService` wahr ist. Der Unit-Test-Host trägt das Startargument nie und bleibt still.

### Affected Files (Dienst, Tests, Skripte, Doku; zählen nicht zur App-Grenze)

| File | Change Type | Description |
|------|-------------|-------------|
| `server/src/read-tools.ts` | MODIFY | `note` in `deliveryStatusDoc` bei wartenden Lieferungen der Fassung 2 |
| `DOCS/vertrag/lieferformat.md` | MODIFY | Feld `note` und Fassungshinweis beschreiben |
| `server/test/kettendienst.ts` | CREATE | Prüfdienst (nur unter `test/`, nie Teil des Betriebs) |
| `server/test/kettendienst.test.ts` | CREATE | AC-26, `note`-Test |
| `server/scripts/test-local.sh` | MODIFY | mit Argumenten deren Befehl statt Typprüfung und Tests |
| `Scripts/kettenprobe.sh` | CREATE | ein Befehl für die ganze Probe |
| `LeanHealthTimerUITests/KettenprobeUITestCase.swift` | CREATE | Basisklasse |
| `LeanHealthTimerUITests/KettenprobeMeditationUITests.swift` | CREATE | Tests je AC |
| `LeanHealthTimerTests/ClaudeWiringTests.swift` | MODIFY/CREATE | Weichen-Tests (AC-25) |
| `CLAUDE.md` | MODIFY | Startargumente und Befehl dokumentieren |

### Estimated Changes

- App-Code: 5 Dateien, ca. +60/-10 Zeilen (Grenze 250).
- Dienst: ca. +10 Zeilen Produktcode (`note`); Tests, Skripte, Doku zählen nicht.

## Implementation Details

Abweichung von Befund 1 der Analyse („am Dienst kein Produktcode“): `deliveryStatusDoc` (`server/src/read-tools.ts:193`) nennt heute keinen Grund für `waiting`. Für AC-7/16 kommt die kleine Ergänzung unter 7 hinzu.

1. **`server/test/kettendienst.ts`:** `start()` mit `auth.config` (Client-ID `henemm.Meditationstimer-iOS`), `auth.fetch` (Attrappe beantwortet Schlüsselabruf und Code-Einlösung, alles andere wirft), `auth.allowedSubs` (vorab erzeugte Menge, z. B. 200 Konten), `oauth.publicUrl` und `oauth.verifier` (Prüf-Token → Konto), `extraRoutes(pool)`: `POST /test/neu` (nächstes Konto, gibt Kennung), `GET /test/apple?konto=&nonce=` (Identity-Token und Code; Nonce wie die App sie schickt), `POST /test/tool` `{konto, name, arguments}` (echter MCP-Client über HTTP an `/mcp`; `server/test/mcp-client.ts` kennt heute nur `connect(t, pool, account)`, der HTTP-Weg ist neu). Bindet nur an 127.0.0.1, schreibt seine Adresse, beendet sich sauber auf SIGTERM.
2. **`server/scripts/test-local.sh`:** mit Argumenten deren Befehl statt typecheck + test.
3. **`Scripts/kettenprobe.sh [Klasse/[test]]`:** nimmt `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` mit Wartegrenze, prüft `/tmp/meditationstimer-uitest.lock`, startet Datenbank und Prüfdienst, ruft `run-uitests.sh` mit `UITEST_NO_RETRY=1` und `TEST_RUNNER_KETTE_URL`, nimmt Video per `simctl io recordVideo` auf, wertet aus (`Executed N tests`, N ≥ 1, 0 übersprungen, Hinweis auf „Code=64“-Wiederholung), räumt per `trap` auf; Zeitgrenze.
4. **App-Weiche:** gemeinsame Stelle in `ClaudeWiring` (`usesTestService(arguments:)`, `makeClient(info:arguments:environment:)`), von `makeAccount` und `makeClaudeSync` genutzt. Ungültige oder fehlende `UITEST_SERVICE_URL` (nicht localhost/127.0.0.1, nicht http) = bisheriges Stand-in ohne Netz. Im Probe-Modus: echtes `URLSession`-Transport, `KeychainSessionStore` mit eigenem Eintrag, `ServiceClient` mit Fassungen aus `UITEST_SERVICE_FORMATS` (Vorgabe `1,2`). `ClaudeSettingsView.signInWithStandIn` holt im Probe-Modus Token und Code von `/test/apple` (Konto aus `UITEST_SERVICE_ACCOUNT`) und ruft dann `completeSignIn`. `uitest-reset-store` leert im Probe-Modus zusätzlich UserDefaults der App und den Probe-Eintrag im Schlüsselbund, BEVOR Konto und Einstellungen gelesen werden (Lieferungen liegen in UserDefaults, `uitest-reset-store` löscht heute nur `uitest.store`).
5. **UI-Tests:** `KettenprobeUITestCase` legt je Test ein neues Konto an, ruft Werkzeuge über `/test/tool`, meldet über `claudeSettings.signInStandIn` an, fragt `delivery_status` ab und wartet mit Grenze. Ohne `KETTE_URL`: `XCTSkip` mit klarer Meldung. App startet mit `enable-testing`, `uitest-service`, für den Neustart-Test mit `uitest-disk-store`; `uitest-reset-store` nur beim ersten Start je Test.
6. **Abholen:** nach Anmeldung oder Werkzeugaufruf durch Neustart oder Aktivieren der App (Weg wie beim Nutzer; die App holt nur beim Start und Aktivwerden ab).
7. **`note` (AC-7/16):** in `deliveryStatusDoc` bekommt jede Lieferung mit Zustand `waiting`, deren Dokument `format` `hhhaven.delivery/2` trägt, das Feld `note`: „Braucht eine App, die Fassung 2 annimmt; eine ältere App bekommt diese Lieferung nicht.“ Rein regelbasiert, additiv, nur bei `waiting`, kein Modell. Vertrag im selben Änderungssatz ergänzt (`Scripts/test-vertrag.sh` grün). Dienst-Test rot zuerst.

## Test Plan

Reihenfolge (TDD, Lieferprobe zuerst): 1. Dienst-Test `note` rot → 2. `kettendienst.test.ts` (AC-26) rot → 3. Weichen-Unit-Tests (AC-25) rot → 4. UI-Test AC-2 (erste Lieferung mit neuem Inhalt über die ganze Kette) rot → übrige ACs → Gesamtlauf mit Video.

### Automated Tests (TDD RED)

- [ ] Dienst `kettendienst.test.ts` (AC-26): GIVEN Prüfdienst WHEN Anmeldung → `breath_create` über HTTP → claim → result THEN `delivery_status` `accepted`, `history` zeigt die Einheit nach Abschrift.
- [ ] Dienst (AC-7/16): GIVEN wartende Lieferung `hhhaven.delivery/2` WHEN `delivery_status` THEN `note` gesetzt; bei Fassung 1 oder Zustand `accepted` fehlt `note`.
- [ ] Dienst (AC-8): GIVEN ungültiger `breath_create` THEN Fehler mit Feldpfad und Ausweg, `delivery_status` leer.
- [ ] Unit (AC-25): GIVEN `uitest-service` ohne `enable-testing`, fremder Host, https, fehlende Adresse oder Release-Bau THEN im Testmodus das bisherige Stand-in ohne Netz, nie die Betriebsadresse; ohne `enable-testing` ist die Weiche wirkungslos; GIVEN gültige Probe-Adresse THEN `makeAccount` und `makeClaudeSync` erhalten dieselbe Basisadresse; GIVEN `enable-testing` allein THEN Verhalten wie heute.
- [ ] Unit: GIVEN Unit-Test-Host THEN kein Abgleich; GIVEN Probe-Modus THEN entsteht der Abgleich mit derselben Adresse wie das Konto.
- [ ] UI AC-1/AC-18/20: GIVEN neues Konto WHEN `claudeSettings.signInStandIn` THEN Anmeldung beim Dienst belegt (Konto am Dienst hat Sitzung); `grep uitest-claude-apply` in `Kettenprobe*.swift` ohne Treffer.
- [ ] UI AC-2: GIVEN angemeldet WHEN `breath_create` (Zazen 25) und Abholen THEN `waiting` davor, Zeile in „Meditationen“, startbar, `accepted` danach.
- [ ] UI AC-6/14: GIVEN Zazen 25 WHEN `item_update`, dann `item_withdraw` und jeweils Abholen THEN neuer Name „Zazen 20“ und 1200 s, dann nichts mehr.
- [ ] UI AC-7/16: GIVEN `UITEST_SERVICE_FORMATS=1` WHEN Körperreise geliefert THEN `waiting` mit `note`, nicht in der Liste; mit `1,2` kommt sie an.
- [ ] UI AC-8: GIVEN ungültige Lieferung THEN Liste unverändert nach dem Abholen.
- [ ] UI AC-10: Satz (`atem.session.sectionText`), Halten bis Tippen (`atem.session.holdTap`, danach nächster Abschnitt), Sperrbildschirm (`liveactivity.held`), Werte jeweils aus dem Paar.
- [ ] UI AC-15/22: GIVEN Kurze Stille WHEN Lauf bis zum Ende, Neustart ohne Reset THEN Abschnittswechsel 1/2 → 2/2, Sitzung schließt, Inhalt da, `history` am Dienst zeigt die Einheit.
- [ ] UI AC-23: GIVEN gültige Sitzung WHEN Start gegen toten Port THEN `waiting`, Inhalte bleiben, App bedienbar, Sitzung bleibt; danach gegen den Dienst `accepted`.
- [ ] Skript AC-19: `Tests/release/test-234-sprache.sh` grün ohne neue Ausnahme.
- [ ] Gesamt AC-24/AC-9: `Scripts/kettenprobe.sh` meldet `Executed N tests` mit N ≥ 1, 0 übersprungen; Video unter `DOCS/artifacts/s13-kettenprobe-230/`.

## Expected Behavior

- Input: ein Aufruf von `Scripts/kettenprobe.sh` (optional `Klasse/Test`).
- Output: Ergebniszeile mit Anzahl der Tests, Übersprungenem und Befund „Code=64“; Video; Exit-Code 0 nur bei vollem Grün.
- Side effects: Wegwerf-Postgres und Prüfdienst nur für die Laufzeit (Aufräumen per `trap`); Sperren am Ende freigegeben. Im Betrieb ändert sich nichts: die Weiche gibt es nur im Debug-Bau, `note` ist additiv.

## Definition of Done

- [ ] Alle Kriterien oben durch automatische Tests belegt, zuerst rot, dann grün; Unit-Suite und Dienst-Tests grün.
- [ ] Voller Lauf von `Scripts/kettenprobe.sh` grün: `Executed N tests`, N ≥ 1, 0 übersprungen, keine Wiederholung; Video versioniert und im Issue eingebettet.
- [ ] D1 bis D14 (Epic #160) einzeln bewertet, soweit sie Schnitt 1 betreffen, im Abschlusskommentar an #259.
- [ ] Vertrag (`Scripts/test-vertrag.sh` grün), `CLAUDE.md` und Issue aktualisiert; höchstens 250 Zeilen App-Code; jeder Commit übersetzt.

## Nebenwirkungen

- Keine neuen Berechtigungen (Info.plist; gemessen: http zu 127.0.0.1 ist ohne Eintrag erlaubt), keine geänderten AppStorage-Schlüssel (nur Probe-Reset der UserDefaults im Probe-Modus), keine neuen Abhängigkeiten, keine Audio-Dateien.
- Neues Feld `note` in der Antwort von `delivery_status` (additiv, im Vertrag beschrieben).

## Risiken

Mittel: Schlüsselbund im Simulator braucht signierten Bau (Ad-hoc reicht; -34018 = Signatur fehlt); die Weiche darf nie in den Betrieb (Unit-Tests für beide Grenzen); lange Simulatorläufe (Zeitgrenze, Sperren); HTTP-Weg im Prüfdienst ist neu (`mcp-client.ts` ist heute nicht HTTP).

## Known Limitations

- Der UI-Teil läuft nicht in der automatischen Prüfung (keine Simulatoren dort); nur der Prüfdienst (AC-26) läuft in CI.
- Workout (#260), Gewohnheiten und gefüllte Karte (#261), Erinnerungen, Lesewerkzeuge, Vollständigkeit aller Paare und Abschluss D1 bis D14 (#262) folgen.
- Ohne laufenden Prüfdienst überspringen sich die Tests mit Meldung; `kettenprobe.sh` wertet Übersprungenes als Fehlschlag.

## Changelog

- 2026-12-10: Initial spec created
