# Durchgang am iPhone (#328)

- **Durchgang abgeschlossen:** 2026-12-18 (#328)

Henning hat den Durchgang nach Schritt 6 beendet; was belegt ist und was nicht mehr geprüft wurde, steht im
[Ergebnis in #328](https://github.com/henemm/Meditationstimer/issues/328#issuecomment-7854008560). Solange die Zeile oben steht, darf
sich die App gegenüber den Vorbedingungen ändern (`Tests/release/test-241-probe.sh`, AC-9). Ein neuer Durchgang entfernt die Zeile
und prüft die Vorbedingungen neu.

Henning benutzt die umgebaute App auf seinem iPhone, mit Inhalten, die Claude über claude.ai neu liefert: eine Meditation, ein
Workout und bei den Gewohnheiten ein Zähler, eine Karte mit Skala und Notiz und ein Stufenplan, dazu eine Erinnerung. Am Ende wird
alles wieder herausgenommen. Danach ist klar: so gewollt, oder welche Einwände er hat.

Für Claude: Spec `DOCS/specs/fast/docs-328-geraetelauf.md`, Sätze wortgleich mit `DOCS/probe/auftragsliste.md`, Abschnitt „Sätze des
Durchgangs (#328)“, Protokoll nach `DOCS/probe/protokoll-vorlage.md`. Geprüft von `Tests/release/test-328-durchgang.sh` und
`Tests/release/test-241-probe.sh`.

Feste Grenzen:

- **Es beginnt erst, wenn Henning wörtlich „jetzt ist ein Test möglich“ schreibt.** Vorher passiert auf seinem iPhone und in seinem Konto nichts, auch nichts Lesendes.
- **Jede Lieferung schickt Henning selbst ab.** Davor sagt Claude in einem Satz, was kommt.
- **Datenbank und Umgebung des Dienstes im Betrieb werden nie gelesen**, nur `/health` und die Werkzeuge der Verbindung.
- **Keine Zugangsdaten und keine Kennungen von Konto oder Gerät** in Dateien oder im Protokoll.

Was am 13.12.2026 schiefging (Ergebnis in #241) und hier anders ist:

- Die Meditation lief vor der Erinnerungszeit, darum kam keine Mitteilung. Jetzt kommt erst die Mitteilung, dann die Meditation.
- Der Stand vorher war 297 Stunden alt. Jetzt wird erst die neue Fassung geöffnet und dann gelesen.
- Die Karte aus Satz 4 („Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5.“) ließ sich nicht liefern. Der Fehler ist behoben (#306); die Karte mit Skala ist wieder dabei.

## Vorbedingungen

Geprüft von `Scripts/probe-vorbedingungen.sh` am 2026-12-16 02:18 CET auf Code 789759c75ebe96f53cbce9dc7b846f6cc46f6473, mit D4 (27f2286); ohne Gerät und ohne
Hennings Konto, am Betrieb nur `GET /health` und `GET /oauth/auth` ohne Anmeldung. Ergebnis: alle erfüllt.

- **Apple-Konto in Xcode:** vom Bau-Rechner MacBook Pro bestätigt (Quelle Tech Lead, Archiv 3.2.0 (5) zuletzt auf Stand 91970e00 gebaut am 2026-12-12 21:54 MEZ; Neubau auf Stand 789759c7 vor dem Gerätelauf beim Tech Lead); lokal nicht geprüft
- **Archiv für das Gerät:** vom Bau-Rechner MacBook Pro bestätigt (Quelle Tech Lead, Archiv 3.2.0 (5) zuletzt auf Stand 91970e00 gebaut am 2026-12-12 21:54 MEZ; Neubau auf Stand 789759c7 vor dem Gerätelauf beim Tech Lead); kein lokales Archiv
- **Dienst im Betrieb:** `GET https://habits.henemm.com/health` → Status 200
- **Anmeldung im Betrieb:** `GET https://habits.henemm.com/oauth/auth` ohne Konto → erfüllt: freier Port 57225 auf localhost und 127.0.0.1 → 303, vier Gegenproben → 400
- **Anmeldung an der Verbindung:** beschrieben (Abschnitt „Anmeldung an der Verbindung“)

### Vorbedingungen des Durchgangs (#328)

Von Hand gepflegt; `Scripts/probe-vorbedingungen.sh` schreibt nur die Zeilen darüber neu und lässt diesen Teil stehen.

- **Testfassung 3.2.1 (6):** hochgeladen am 17.12.2026 um 09:57 MEZ; dass sie in TestFlight bereitsteht, wird nach Hennings Entscheidung vom 17.12.2026 erst beim Durchgang belegt, in Schritt 2 (#327, AC-3) → offen
- **Dienst erreichbar:** `GET https://habits.henemm.com/health` antwortet mit 200 (17.12.2026) → erledigt
- **Verbindung in claude.ai:** ob Healthy Habits in Hennings claude.ai noch eingerichtet ist, ist nicht geprüft und geht nur mit seinem Konto; wird in Schritt 3 vor dem ersten Satz belegt → offen

## Eingangsprüfung

Alle Punkte müssen erfüllt sein, bevor Claude Henning ruft.

1. Alle „Vorbedingungen des Durchgangs (#328)“ stehen auf erledigt; nur die Testfassung und die Verbindung in claude.ai dürfen offen sein, sie werden in Schritt 2 und 3 belegt.
2. `Scripts/modellprobe.sh durchgang` und `Scripts/modellprobe.sh durchgang-app` sind grün (`DOCS/probe/protokoll-durchgang.md`).
3. `/health` direkt vor dem Durchgang noch einmal gelesen: 200. Die Stand-Zeile in `DOCS/probe/protokoll-lokal.md` passt zum Dienst im Betrieb.
4. Gebaut und hochgeladen wurde vom MacBook Pro; die Installation aus TestFlight geschieht erst auf Hennings Wort.
5. Uhrzeit: Beginn spätestens um 21:30 Uhr, damit die Mitteilung noch am selben Tag kommt.

## Vorabliste

Das bekommt Henning zu lesen, **bevor** er sein Wort gibt. Nach dem Durchgang bleiben stehen:

- **Zwei Gewohnheiten als deine eigenen:** der Zähler „Schultern lockern“ und die Gewohnheit zur Energie-Frage (ohne Karte unter „Heute“), beide mit ihren Einträgen. Die Namen wählt Claude, sie können leicht anders lauten. Du kannst sie in der App löschen.
- **Einträge in Apple Health:** eine Meditation von zwei Minuten und ein Workout von gut einer Minute (75 Sekunden).
- **Der Verlauf:** was geliefert, gespielt und zurückgenommen wurde.
- **Die neue Testfassung** auf dem iPhone und die Anmeldung von Claude Code (jederzeit widerrufbar).

Alles andere ist danach weg: Meditation, Workout samt Übung, Karte, Stufenplan und Erinnerung. Willst du etwas behalten, sag es vor
der Rücknahme.

Für Claude: höchstens sechs Erinnerungen von Claude gleichzeitig. Nennt `overview` beim Stand vorher schon sechs, erst mit Henning klären.

## Handgriffe

Was Henning selbst tut (alles andere macht Claude):

1. „jetzt ist ein Test möglich“ schreiben. Das iPhone ist entsperrt, der Ton ist an, Kopfhörer sind ab.
2. Zweimal im Browser „Mit Apple anmelden“ bestätigen, damit Claude mitlesen kann.
3. In TestFlight die Fassung 3.2.1 (6) laden und die App öffnen.
4. In claude.ai nachsehen, ob Healthy Habits verbunden ist, dann sechs Sätze abschicken, einen nach dem anderen. Claude sagt vorher jeweils, was kommt.
5. Auf die Mitteilung warten, den Sperrbildschirm fotografieren und die Mitteilung antippen.
6. Die Meditation und das Workout bis zum Ende laufen lassen.
7. Beim Zähler, auf der Karte und im Stufenplan je einen Eintrag machen.
8. Den letzten Satz abschicken, die App noch einmal öffnen und sagen, ob es so gewollt ist.

Gesamtdauer: etwa 45 Minuten (geschätzt), darin bis zu 10 Minuten Warten auf die Mitteilung.

## Kriterien

Je Kriterium ein Beleg im Protokoll; ein verfehltes Kriterium ist ein Befund:

- **Fingerabdruck:** der im Betrieb gelesene Wert ist gleich dem der Stand-Zeile von `DOCS/probe/protokoll-lokal.md`.
- **Lieferungen:** `delivery_status` meldet jede als angenommen, ohne weiteres Zutun außer dem Öffnen der App.
- **Mitteilung:** erscheint zur Uhrzeit im Satz ± 1 Minute und öffnet beim Antippen genau die Meditation „Ankommen“.
- **Sperrbildschirm:** zeigt während der Meditation Abschnitt und Restzeit.
- **Ton:** Glocke am Anfang und Schlussgong hörbar (Henning sagt es). Die erste Glocke ist seit #308 der große Gong.
- **Verlauf:** `history` zeigt beide Einheiten und alle drei Einträge mit dem richtigen Wert.
- **Rücknahme:** danach ist nichts von Claude mehr aktiv.
- **Urteil:** Hennings Worte stehen wörtlich in #328.

## Anmeldung an der Verbindung

Claude braucht zwei Anmeldungen zum Mitlesen; geliefert wird nur über claude.ai.

1. Werkzeugliste für den Fingerabdruck, mit MCP Inspector, vom Repo-Wurzelordner aus. `<ordner>` liegt außerhalb des Repos,
   `<datei>` ist `<ordner>/beschreibung.json`:

   ```bash
   export MCP_AUTO_OPEN_ENABLED=true   # ohne Terminal öffnet der Inspector die Anmeldung sonst nicht (#294)
   I="npx -y @modelcontextprotocol/inspector@2.19.0 --cli https://habits.henemm.com/mcp --transport http --client-metadata-url https://claude.ai/oauth/claude-code-client-metadata --callback-url http://localhost:6276/callback"
   $I --method initialize --output <ordner>/init.json     # erster Aufruf öffnet die Anmeldung im Browser (Sign in with Apple, Henning)
   $I --method tools/list --output <ordner>/tools.json    # nutzt die gespeicherte Anmeldung
   jq -s '{instructions: .[0].instructions, tools: .[1].tools}' <ordner>/init.json <ordner>/tools.json > <datei>
   node server/test/probe/fingerabdruck.ts <datei> --vergleich
   ```

   Bei Exit ≠ 0 Abbruch des Durchgangs (1 = abweichend, 2 = kaputte Eingabe). Den Ordner danach löschen. Die Anmeldung im
   Browser ist seit #307 belegt (14.12.2026, beide Aufrufe Exit 0).
2. Claude Code: `claude mcp add --transport http healthy-habits https://habits.henemm.com/mcp`, dann mit `/mcp` anmelden; Henning
   bestätigt im Browser. Erfolgreich, wenn `overview` antwortet. Es muss dasselbe Konto sein wie in claude.ai und in der App.
3. Scheitert eine Anmeldung: Abbruch, bevor etwas geliefert ist, und Befund mit der Meldung.

## Installation aufs iPhone

Erst nach Hennings Wort, über TestFlight, ohne Kabel und ohne Xcode:

1. TestFlight auf dem iPhone öffnen, „Healthy Habits“ wählen, „Aktualisieren“ bzw. „Installieren“ tippen.
2. In TestFlight muss 3.2.1 (6) stehen; das ist zugleich der Beleg für #327 (Bildschirmfoto oder Hennings Wort, mit Uhrzeit dort eintragen und #327 schließen). Steht dort eine andere Nummer oder nichts: Abbruch vor dem ersten Satz, Befund an #327.
3. App öffnen. Fragt sie nach der Anmeldung oder nach Mitteilungen, bestätigen; ohne Mitteilungen kann die Erinnerung nicht erscheinen.

## Schritte

Alle Zeiten in Ortszeit mit Zone ins Protokoll. Davor steht Hennings Wort.

1. **Fingerabdruck** vergleichen (vor allem anderen): Werkzeugliste lesen und in `<datei>` sichern (Befehle in „Anmeldung an der Verbindung“, Punkt 1), dann `node server/test/probe/fingerabdruck.ts <datei> --vergleich`; bei Exit ≠ 0 Abbruch, nichts installieren und nichts liefern.
2. **Fassung öffnen:** Henning lädt 3.2.1 (6) aus TestFlight und öffnet die App (siehe „Installation aufs iPhone“). Beim Öffnen schickt sie ihre Abschrift an den Dienst.
3. **Stand vorher** lesen, erst jetzt: Claude liest `overview`. Das Feld `generatedAt` (Zeitpunkt der Abschrift, in UTC) darf höchstens 10 Minuten alt sein und muss nach dem Öffnen in Schritt 2 liegen. `transcriptAgeHours` reicht dafür nicht, es zählt nur ganze Stunden.
   Ist die Abschrift älter: App schließen, erneut öffnen, eine Minute warten, neu lesen. Nie mit einer alten Abschrift weitermachen; hilft
   auch der dritte Versuch nicht, Abbruch mit Befund. Danach die Zahlen je Art und Herkunft sichern.
   Dann die Verbindung belegen: Henning öffnet in claude.ai die Einstellungen, Bereich „Connectors“, und schaut, ob Healthy Habits dort
   verbunden ist. Fehlt es, fügt er es dort als eigenen Connector mit der Adresse `https://habits.henemm.com/mcp` hinzu und meldet sich mit
   demselben Apple-Konto an wie in der App. Gelingt das nicht, Abbruch vor dem ersten Satz mit Befund.
4. Sechs Sätze: Henning gibt sie selbst in claude.ai ein, einen nach dem anderen im selben Gespräch. Fragt claude.ai nach, ob es das
   Werkzeug benutzen darf, erlaubt er es. Nach jedem Satz öffnet er kurz die App, Claude liest `delivery_status` bis „angenommen“.
   Wird etwas abgelehnt, nichts nachbessern: Befund mit Wortlaut, weiter mit dem nächsten Satz. Ohne gelieferte Meditation entfällt der Satz der Erinnerung.

   - Meditation. Claude sagt vorher: „Gleich geliefert: eine Meditation von zwei Minuten kommt in die App, mit Glocke, einem Leitsatz, ruhigem Atmen und Gong.“ Hennings Bestätigung ist, dass er den Satz selbst abschickt:

     > Ich hätte gern eine Meditation „Ankommen“ von genau zwei Minuten: am Anfang eine Glocke, dann eine Minute Stille mit dem Leitsatz „Ich bin hier.“, danach eine Minute atmen, vier Sekunden ein und sechs Sekunden aus, und am Ende ein Gong. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.

   - Workout. Claude sagt vorher: „Gleich geliefert: ein Workout von gut einer Minute (75 Sekunden) mit einer neuen Übung kommt in die App.“ Hennings Bestätigung ist, dass er den Satz selbst abschickt:

     > Stell mir ein kurzes Workout „Kurz und wach“ zusammen: zwei Runden mit einer einzigen Übung, je 30 Sekunden Arbeit und 15 Sekunden Pause. Die Übung ist neu und heißt „Zehenwippen“: im Stehen langsam auf die Zehenspitzen und wieder herunter. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.

   - Zähler. Claude sagt vorher: „Gleich geliefert: eine Gewohnheit zum Mitzählen kommt in die App, dreimal am Tag.“ Hennings Bestätigung ist, dass er den Satz selbst abschickt:

     > Ich will jeden Tag dreimal die Schultern lockern und jedes Mal mitzählen. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.

   - Karte. Claude sagt vorher: „Gleich geliefert: eine Karte mit einer Frage am Tag kommt in die App, mit Skala und Platz für eine Notiz.“ Hennings Bestätigung ist, dass er den Satz selbst abschickt:

     > Ich möchte jeden Abend festhalten, wie viel Energie ich am Tag hatte, auf einer Skala von 1 bis 5, mit Platz für eine kurze Notiz. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.

   - Stufenplan. Claude sagt vorher: „Gleich geliefert: ein Plan über sieben Tage kommt in die App, erst Impulse, dann kurze Meditationen.“ Hennings Bestätigung ist, dass er den Satz selbst abschickt:

     > Hilf mir ab heute in zwei Stufen, abends zur Ruhe zu kommen: erst drei Tage lang jeden Tag ein kleiner Impuls, danach vier Tage lang jeden Tag zwei Minuten Meditation. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.

   - Erinnerung. Claude sagt vorher: „Gleich geliefert: eine tägliche Erinnerung an die Meditation kommt in die App, die erste heute in zehn Minuten.“ Hennings Bestätigung ist, dass er den Satz selbst abschickt:

     > Erinnere mich jeden Tag um {UHRZEIT} Uhr an die Meditation „Ankommen“. Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.

   `{UHRZEIT}` setzt Claude erst direkt vor diesem Satz ein: 10 Minuten nach dem Abschicken, zum Beispiel 14:40, wenn es 14:30 ist. Die
   App muss danach gleich einmal geöffnet werden, sonst kennt das iPhone die Erinnerung nicht.
5. **Mitteilung abwarten**, bei gesperrtem iPhone, und antippen. Die Meditation „Ankommen“ bis dahin nicht abspielen: Ist sie kurz vorher schon gelaufen, lässt die App die Mitteilung von heute weg. Kommt bis 2 Minuten nach der Uhrzeit nichts, ist das ein Befund, und es geht weiter.
6. **Meditation abspielen**, aus der Mitteilung heraus und bis zum Ende: einmal den Bildschirm sperren und ansehen, auf Glocke und Gong achten. Heute kommt keine zweite Mitteilung.
7. **Workout abspielen**, bis zum Ende: zweimal 30 Sekunden Zehenwippen, je 15 Sekunden Pause.
8. **Einträge** machen: beim Zähler einmal zählen, auf der Karte einen Wert wählen und eine kurze Notiz schreiben (beides für das Protokoll merken), im Stufenplan den Impuls von heute abhaken.
9. **Verlauf lesen:** App kurz öffnen, dann liest Claude `history` für heute: Meditation, Workout und die drei Einträge mit den Werten aus Schritt 8. Das muss vor der Rücknahme geschehen, danach gehen die Einträge der beiden Gewohnheiten nicht mehr mit.
10. Henning fragen, ob er etwas behalten will. Zusatzprüfungen, dann Rücknahme und Vergleich `overview`.

## Zusatzprüfungen

Nur ansehen, nichts verstellen; je Prüfung ein Block im Protokoll:

- **Apple Health:** Beide Einheiten stehen dort mit richtiger Dauer und Zeit, ohne Doppelungen. An den Berechtigungen ändert sich nichts.
- **Keine zweite Mitteilung heute:** Nach der Meditation bleibt es still. Dass die Erinnerung an den nächsten Tagen weiterläuft, ist im Simulator belegt (#243), hier nicht.

Einheiten können kurz verzögert im Verlauf stehen. Fehlt etwas, die App noch einmal öffnen und neu lesen, erst dann ist es ein Befund.

## Rücknahme

1. Claude sagt: „Gleich geht alles aus dem Durchgang wieder heraus; deine Einträge und die beiden Gewohnheiten bleiben.“ Henning
   bestätigt, indem er den Satz in claude.ai abschickt:

   > Nimm das ganze Paket „Durchgang“ wieder heraus, du brauchst nicht nachzufragen.

2. App öffnen, dann liest Claude `delivery_status`, bis die Rücknahme angenommen ist.
3. In der App sind Meditation, Workout, Karte, Stufenplan und Erinnerung weg. Der Zähler ist noch da, als eigene Gewohnheit.
4. Will Henning etwas behalten, wird nicht das ganze Paket zurückgenommen, sondern jeder andere Inhalt einzeln; im Protokoll vermerken.

## Vergleich overview

1. Warten, bis `overview` `waiting` 0 meldet und `generatedAt` nach der Rücknahme liegt.
2. Als **Stand nachher** lesen und mit dem Stand vorher vergleichen.
3. Erwartet: `claude` überall wie vorher, bei den Gewohnheiten genau `own +2` (Zähler und die Gewohnheit zur Energie-Frage), sonst alles gleich. Jede andere Abweichung ist ein Befund.
4. Ergebnis, Befunde und Hennings Urteil wörtlich als Kommentar in #328. Jeder Einwand, den er behoben haben will, wird ein eigenes Unter-Issue von #326.
