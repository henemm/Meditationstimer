# Kontext: S14 Probe im echten Betrieb (#241)

Stand 2026-12-11, Workflow `feat-241-probe-betrieb`, Teil von Epic #160 (ADR 0002). Auftrag kommt vom Tech Lead (Orchestrator), nicht vom PO.

## Ziel vor Ticket (Pflicht laut CLAUDE.md)

- **Bereich:** alle drei (Meditation, Workout, Gewohnheiten) plus Erinnerung; S14 baut keine neue Fähigkeit, sondern belegt die gebauten im Betrieb.
- **Baustein:** die ganze Kette „Satz des PO → Claude baut Werkzeugaufruf → Dienst im Betrieb → App holt ab → spielt ab → meldet zurück“.
- **Was die App schon kann:** alles Lieferbare ist gebaut und am lokalen Prüfdienst mit Simulator belegt (S13 #230, Kettenprobe-Klassen).
- **Echter Unterschied:** (1) ein Sprachmodell baut den Aufruf aus Alltagssprache statt eines Skripts, (2) der Dienst im Betrieb mit echter Apple-Anmeldung statt Attrappe, (3) Gerätewirkungen, die der Simulator nicht zeigt (Mitteilung zur Uhrzeit, Sperrbildschirm, Ton, Einfrieren der App beim Verlassen).
- **Von Claude lieferbar:** ja — S14 liefert keine neue Art, nur bestehende Arten über den echten Weg.

## Rahmenbedingungen aus Auftrag und Issue

- Eingangsbedingung für den Geräteteil (PO 11.12.2026 „Früh starten“): #267 D4 ausgeliefert und gegengeprüft, #262 ausgeliefert, voller Lauf aller Kettenprobe-Klassen auf dem Stand mit D4 grün. Meldung darüber kommt vom Tech Lead.
- #267 D5 (abgebrochener Stufenplan) fehlt; bekannte Grenze: beendeter Plan erscheint im Rückblick ohne Vermerk „abgebrochen“. Nicht am Gerät prüfen.
- Hennings Geräte nur nach wörtlich „jetzt ist ein Test möglich“, ein Durchgang.
- AC-3: keine bleibenden Spuren in Hennings echten Daten; `overview` vorher = nachher.
- Schwere Läufe nur unter `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock`, nachrangig hinter #267 auf diesem iMac.
- Fertig-Meldung an Tech Lead: `herdr agent prompt` an Pane `wC:p3Q` (MacBook Pro) bzw. Issue-Kommentar.
- Zusatzprüfungen aus Kommentaren: Leiter der Erinnerungen nach „erledigt“ (#243), Verhalten nahe 60/64 geplanten Mitteilungen, Gewohnheits-Antwort geben und App sofort verlassen → Rückblick des Dienstes zeigt sie innerhalb der Frist.

## Dienst im Betrieb (gelesen 2026-12-11, nur lesend)

- Adresse `https://habits.henemm.com`, `/health` = `{"status":"ok","db":"up","migrated":true}`.
- Container `habits-server` läuft auf Image `9528deb` (D3 Dienst-Teil, #273); Ausrollskript `henemm-infra/scripts/deploy-habits.sh` steht auf `HH_COMMIT=9528deb…`. Seit 9528deb gibt es auf main keine Dienst-Änderung (932e7cd ist reiner App-Teil). Die Vormerkung „Dienst ab e2762eb vor der App“ ist damit erfüllt; vor dem Gerätelauf erneut prüfen (D4/D5 können Dienst-Teile bringen).
- Anmeldung (`server/src/accounts.ts`, `admit`): mit Liste `ALLOWED_APPLE_SUBS` nur diese Apple-Kennungen; ohne Liste nur das erste Konto. Das Konto im Betrieb gehört Henning. Ein eigenes **Testkonto am Betrieb** bräuchte eine zweite Apple-ID samt Eintrag in die Liste — gibt es heute nicht. Zugriff auf Datenbank und Umgebung des Betriebs habe ich nicht gelesen (für die Probe nicht nötig, Sicherheitsgrenze).

## Werkzeuge des Dienstes (`server/src/mcp.ts`)

Lesen: `overview`, `catalog`, `show`, `forms`, `delivery_status`, `history`.
Liefern: `exercise_define`, `program_create`, `breath_create`, `reminder_create`, `challenge_create`, `tracker_create`, `item_update`, `item_withdraw`, `wish_report`.
Grundregeln (INSTRUCTIONS): mit `overview` beginnen, vor dem Liefern `forms` und `catalog`, vor jeder Lieferung bestätigen lassen, „liegt bereit“ bis die App bestätigt, nie löschen, nur Eigenes zurückziehen. `item_withdraw` kann auch ein ganzes Paket (`package`) zurückziehen — das ist der Hebel für AC-3 (alle Probe-Lieferungen in ein Paket).

## Prüfdienst lokal (`server/test/kettendienst.ts`, S13)

- Echter Dienst aus `main.ts` mit Apple-Attrappe, nur 127.0.0.1, 200 Wegwerf-Konten; Start `server/scripts/test-local.sh node test/kettendienst.ts` (Wegwerf-Postgres).
- `/test/neu` (Konto), `/test/apple` (Anmeldung), `/test/tool` (Werkzeugaufruf mit Konto über echtes MCP mit Prüf-Token). Dieselbe Werkzeugbeschreibung wie im Betrieb (gleicher Code-Stand).
- Damit lässt sich AC-2 ohne Gerät und ohne Hennings Daten prüfen: ein Sprachmodell bekommt Werkzeugliste, Bauplan und INSTRUCTIONS, baut aus jedem Satz der Auftragsliste den Aufruf, der Aufruf geht über `/test/tool`, Annahme/Ablehnung wird protokolliert.

## Kettenprobe (Simulator)

`Scripts/kettenprobe.sh` mit fester Sollzahl je Klasse (`soll_tests`); Klassen `KettenprobeMeditationUITests`, `KettenprobeWorkoutUITests`, `KettenprobeGewohnheitenUITests`, `RueckwegGewohnheitenUITests` (nur mit Angabe). Startargument `uitest-service` bindet die App an den lokalen Prüfdienst.

## Vertrag und Beispiele

`DOCS/vertrag/lieferformat.md`, Beispielpaare `Contracts/deliveries/vertrag/` (s1 … s11, zusatz-*). Daraus lässt sich die Auftragsliste je Lieferart ableiten (Meditation mit Satz und Atem: s5/s2; Workout mit eigener Übung: zusatz-s1-programm-eigene-uebung; Karte je Antwortart: s6, zusatz-s6-*; Stufenplan: s7/s8; Wochenrhythmus: s9; Erinnerung an drei Inhaltsarten: reminder-wirkung-ziel-*; Ändern/Zurücknehmen: item_update/item_withdraw).

## App-Seite

- Standardadresse des Dienstes in der App `https://habits.henemm.com` (`Meditationstimer iOS/Claude/ClaudeWiring.swift`).
- Auf Hennings iPhone muss ein Stand mit #267 D3/D4 laufen. TestFlight-Upload ist nicht möglich (kein Apple-Konto in Xcode, Memory `project_testflight-nach-169`); also Installation per Xcode an sein Gerät — erst nach seinem Wort. Vorbereitbar: Gerätebuild bauen und Signatur prüfen.

## Risiken

1. **Datenspuren (AC-3):** Lieferungen landen in Hennings echter App. Rücknahme per Paket; aber gespielte Einheiten (Meditation, Workout) schreiben nach Apple Health und ins App-Tagebuch — „nichts Bleibendes“ verlangt, auch diese zu entfernen oder sie bewusst als Grenze zu nennen. Antworten auf Karten und Stufenplan-Notizen bleiben in Abschrift/Tagebuch.
2. **Claude-Verbindung im Betrieb:** Der „Healthy Habits“-Connector ist in dieser Claude-Code-Sitzung nicht eingebunden; Anmeldung läuft über Sign in with Apple mit Hennings Apple-ID → braucht Henning. Alternative: Henning gibt die Sätze selbst in claude.ai, ich werte `delivery_status`/`overview` aus (dafür bräuchte ich aber selbst Zugriff).
3. **Budget:** höchstens sechs Claude-Erinnerungen, zwei neue Gewohnheiten gleichzeitig (`overview.building`) — die Auftragsliste muss das einhalten oder es als erwartete Ablehnung führen.
4. **Eingangsbedingung offen:** D4 läuft noch in einer Nachbarsitzung; Geräteteil wartet.
5. **Rechnerlast:** iMac ist mit #267 belegt; schwere Läufe nur nachrangig.

## Zu entscheiden in der Analyse

- AC-2-Weg: Testkonto im Betrieb (fehlt) oder lokaler Dienst mit gleicher Werkzeugbeschreibung — Beleg für die Wahl.
- Wie Claude im Gerätelauf an den Dienst im Betrieb kommt (Connector in Claude Code mit Hennings Anmeldung vs. claude.ai).
- Umgang mit Health- und Tagebuch-Einträgen der gespielten Einheiten (AC-3).
- Welche Teile von AC-4 ohne Henning automatisierbar sind (keins am echten Gerät; Simulator-Belege existieren aus S13).

## Analysis

Stand 2026-12-11, Phase 2. Quellen: drei Suchläufe (Dateien, Specs, Dienst) und strategische Bewertung; Kernaussagen selbst gegengeprüft.

### Art und Scope

Feature (Probe, keine neue Fähigkeit). App-Code: **null**. Dienst-Code: **null** (`git diff 9528deb HEAD -- server/src` leer; Betrieb läuft auf 9528deb). Ergebnis sind nur Dateien: Auftragsliste, Prüfskript gegen den lokalen Dienst, Protokollvorlage, Gerätelaufplan.

### Entscheidung AC-2: lokaler Dienst (Variante A) als Hauptbeleg

- Kein Testkonto im Betrieb: `server/src/accounts.ts` `admit()` lässt nur `ALLOWED_APPLE_SUBS` bzw. das erste Konto (Hennings) zu.
- Der lokale Prüfdienst `server/test/kettendienst.ts:10,159` startet den echten Dienst über `start()` aus `src/main.ts`; MCP-Server und `INSTRUCTIONS` sind dieselben (`src/mcp.ts:14`, `:122`). Damit ist „dieselbe Werkzeugbeschreibung“ belegt, nicht nur behauptet.
- „Regeln vor Modell“: Ohne Modell geht es nicht, weil das Prüfziel von AC-2 selbst das Modell ist (Claude baut aus Alltagssprache den Aufruf). Ein Skript würde nur S13 wiederholen.
- Modell: Claude-Teilagent je Satz (Sonnet), bekommt nur Werkzeugliste, INSTRUCTIONS, `forms` und `catalog` aus dem lokalen Dienst, gibt den Aufruf als JSON zurück; das Prüfskript schickt ihn per `/test/tool` und schreibt Annahme/Ablehnung mit Wortlaut ins Protokoll. Kein API-Schlüssel nötig. Nicht deterministisch → Protokoll hält je Satz den gebauten Aufruf fest.
- Grenze von A: wie claude.ai die Werkzeuge einblendet und nach Bestätigung fragt, prüft nur der Gerätelauf.

### Entscheidung Verbindung im Gerätelauf: Claude Code mit Connector am Betrieb (Variante B, kurz)

- Betrieb nimmt Clients nur per Client ID Metadata Document von `claude.ai` an (`server/src/oauth-provider.ts:41`, `:95`; Metadaten `client_id_metadata_document_supported: true`, `token_endpoint_auth_methods_supported: ["none"]`), kein DCR.
- Claude Codes eigenes Dokument `https://claude.ai/oauth/claude-code-client-metadata` (Loopback-Redirect) besteht die Prüfung (abgerufen 2026-12-11). Also `claude mcp add --transport http healthy-habits https://habits.henemm.com/mcp`; Anmeldung einmal per Sign in with Apple mit Hennings Apple-ID im Browser, erst im Gerätelauf.
- In claude.ai ist in diesem Konto kein Connector „Healthy Habits“ verbunden; der Weg über claude.ai bräuchte Henning als Tipper.
- Im Betrieb nur 4–5 Sätze (Meditation, Workout, Karte, Erinnerung, Zurücknehmen); Fehlversuche landen sonst in echten Daten.

### AC-3 (keine Spuren): wörtlich nicht erfüllbar

- `overview` (`server/src/read-tools.ts:114-128`) zählt aus der Abschrift der App. Rücknahme per Paket entfernt Programme, Sätze, Übungen, Erinnerungen, Challenges in der App vollständig (`Meditationstimer iOS/Models/ClaudeApply.swift:249-276`) → Zähler kehren zurück, sobald die App geöffnet war (`waiting == 0`, frische Abschrift).
- **Gewohnheiten:** Rücknahme löst nur die Herkunft (`ClaudeApply.swift:258`, `trackerOps .release`); die Gewohnheit bleibt als eigene samt Einträgen → `overview` zeigt `claude −1, own +1`. Löschen nur in der App (vom PO-Rahmen gedeckt: „Henning nutzt und löscht sie in der App“).
- **Apple Health:** gespielte Meditation/Workout bleiben in Health; die App kann eigene Einträge im Betrieb nicht löschen (einziges `deleteObjects` hinter `UITEST_SEED_RESET`, `Meditationstimer_iOSApp.swift:181`).
- **Dienst-Verlauf:** `deliveries`, `delivery_events`, `history` bleiben (nichts wird gelöscht, `mcp.ts:196`); volle Löschung nur über Kontolöschung (`/auth/delete`) → keine Option.
- → Produktfrage an den PO (seine Daten): Umgang mit Health-Einträgen und Gewohnheit.

### Budgets für die Auftragsliste

Höchstens 6 aktive Claude-Erinnerungen (harte Sperre, `write-tools.ts:17`, `:219`); 2 Gewohnheiten im Aufbau nur Hinweis (`read-tools.ts:81`); Challenge 1–6 Stufen ≤ 90 Tage (`forms.ts:79`). Im Betrieb vorher `overview` lesen und die Liste so schneiden, dass sie passt. Lokal: Budget-Ablehnung als eigener erwarteter Fall.

### Varianten (Schätzung)

| Variante | Aufwand Claude | Gerätezeit PO | Restspuren |
|---|---|---|---|
| A nur lokal | 5–7 h | 0 | keine, aber AC-4/5 offen |
| A + Gerätelauf mit Skript-Lieferung | 7–9 h | 25–35 min | Verlauf, Health, Gewohnheit |
| **A + Gerätelauf mit Connector (4–5 Sätze)** | 8–11 h | 35–50 min | wie oben + widerrufbare Anmeldung |
| nur B | 4–6 h | 45–60 min | Fehlversuche in echten Daten |

**Empfehlung:** A + Gerätelauf mit Connector. Alternative: Gerätelauf mit Skript-Lieferung statt Connector — kippt, wenn die Claude-Code-Anmeldung am Betrieb scheitert (dann gilt der Weg aus S13 mit echtem Konto, AC-2 bleibt lokal belegt).

### Dateien (alle CREATE, kein App-Code)

1. `DOCS/probe/auftragsliste.md` (AC-1): Satz, Lieferart, erwartete Wirkung, Quellpaar aus `Contracts/deliveries/vertrag/` bzw. `Contracts/deliveries/valid/` (Ändern/Zurücknehmen).
2. `Scripts/probe-auftraege.sh` (+ Hilfsteil unter `server/test/probe/`): startet Prüfdienst wie `Scripts/kettenprobe.sh:192`, schickt Aufrufe per `/test/tool`, schreibt Protokoll (AC-2). Unter beiden rechnerweiten Sperren (Postgres).
3. `DOCS/probe/protokoll-vorlage.md` (AC-6).
4. `DOCS/probe/geraetelauf.md`: Eingangsprüfung (D4, #262, Kettenprobe grün, Dienst-Stand per `/health` + Image), Vorabliste für den PO (AC-3), Schritte inkl. Zusatzprüfungen (#243-Leiter, 60/64, App sofort verlassen), Rücknahme, Vergleich `overview`.

### Reihenfolge

1 → 2 (ohne Gerät, sofort) → 3 → 4; Meldung „vorbereitet“ an Tech Lead (Pane `wC:p3Q`); Gerätelauf erst nach Tech-Lead-Meldung Eingangsbedingung **und** Hennings Wort.

### Risiken

Gewohnheit bleibt als eigene; Health-Einträge bleiben; Abschrift veraltet vor Vergleich (erst `waiting == 0`); Budget; Sprachmodell nicht deterministisch; Dienst kann mit D4/D5 neu ausgerollt werden (vor Lauf erneut prüfen); Rechnerlast hinter #267.

### Entscheidung PO (2026-12-11): Reste bleiben stehen

Frage: Umgang mit Health-Einträgen (eine kurze Meditation, ein kurzes Workout) und der zurückgenommenen Gewohnheit nach dem Gerätelauf. Antwort: **„Reste bleiben stehen“**. Verworfen: „Kurz halten, ich räume auf“ (Empfehlung) und „Nichts abspielen“.
Folge für AC-3: Probe-Einheiten kurz halten (1–2 min); Health-Einträge und die Gewohnheit (nach Rücknahme als eigene) bleiben ausdrücklich erlaubt; der Vergleich `overview` vorher/nachher gilt bis auf `own +1` aus der Gewohnheit; Dienst-Verlauf bleibt. Die Vorabliste für den PO nennt diese Reste.
