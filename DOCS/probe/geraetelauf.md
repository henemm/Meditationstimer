# Plan des Gerätelaufs (#241, S14)

Spec: `DOCS/specs/features/feature-241-probe-im-betrieb.md` (AC-3, AC-4, AC-5, AC-8), Nachträge
`DOCS/specs/fast/feat-241-nachtraege.md` (AC-5, AC-6), Gerätelauf startklar `DOCS/specs/fast/feat-241-geraetelauf-bereit.md`
(AC-1, AC-5, AC-6). Protokoll nach
`DOCS/probe/protokoll-vorlage.md`. Sätze nach `DOCS/probe/auftragsliste.md`.

Harte Grenzen (gelten für jeden Schritt):

- **Genau ein Durchgang, nur auf Hennings wörtliches „jetzt ist ein Test möglich“.** Vorher wird auf seinem iPhone nichts ausgeführt, auch nichts Lesendes.
- **Erst nach der Eingangsbedingung** (siehe Eingangsprüfung); davor nur Vorbereitung ohne Gerät.
- **Datenbank und Umgebung des Dienstes im Betrieb werden nie gelesen.** Der Dienst-Stand wird nur über `/health` und das Image-Kennzeichen geprüft; alles Weitere nur über die Werkzeuge des Connectors.
- **Keine Zugangsdaten in Dateien oder im Protokoll.** Die Anmeldung läuft im Browser per Sign in with Apple; Kennungen von Konto und Gerät werden nicht notiert.
- **#267 D5 ist ausgenommen:** Ein abgebrochener Stufenplan erscheint im Rückblick noch ohne Vermerk „abgebrochen“. Das wird am Gerät nicht geprüft und im Abschluss als nicht belegt genannt.

## Bekannte Grenzen aus der Gegenprüfung #267 D4

Quelle: Tech-Lead-Kommentar an #241 „Grenzen für die Probe aus der Gegenprüfung #267 D4“ und Kommentar „Gegenprüfung
Tech Lead (D14) – #267 D4“ an #267. Diese Punkte sind erwartete Ergebnisse bzw. bekannte Grenzen, keine Fehler des Laufs.

1. **Beendeter Stufenplan ohne Vermerk „abgebrochen“:** kommt erst mit #267 D5. Erscheint ein beendeter Plan im Rückblick ohne diesen Vermerk, ist das erwartet (Befund „bekannte Grenze D5“).
2. **Einheiten von der Uhr und „Challenge beenden“ melden erst beim nächsten Anstoß:** Sie stehen nicht sofort am Dienst, sondern erst nach dem nächsten Anstoß der App. Erwartung im Protokoll: zunächst nicht in `history`; Zeitpunkt der Handlung und Zeitpunkt, ab dem `history` sie zeigt, beide notieren (gemessene Wartezeit). Fehlt der Eintrag auch nach dem nächsten Anstoß, ist das ein Befund.
3. **Nachholen nach Netzfehler erst beim nächsten Anstoß oder Öffnen der App:** Schlägt eine Meldung wegen fehlenden Netzes fehl, ist sie erst nach dem nächsten Anstoß oder dem nächsten Öffnen der App am Dienst; bisher nur Unit-geprüft. Bis dahin fehlt sie erwartet in `history`.
4. **Health bisher nur im Simulator belegt:** verweigerte Berechtigung und echte Gerätedaten sind ungeprüft, darum im Lauf ausdrücklich mit ansehen (Schritt „Health am Gerät“). Aus der Gegenprüfung (nur gelesen, ungeprüft): Liefert Health bei verweigerter Berechtigung leere Ergebnisse statt eines Fehlers, würde vermutlich 0 statt „unbekannt“ gemeldet.

## Vorbedingungen

Geprüft von `Scripts/probe-vorbedingungen.sh` am 2026-12-12 08:22 CET auf Code 6b91c4ea436b3455b4176054ded6867f7fb9f0f3, mit D4 (27f2286); ohne Gerät und ohne
Hennings Konto, am Betrieb nur `GET /health`. Ergebnis: mindestens eine offen.

- **Apple-Konto in Xcode:** Apple-Konto in Xcode fehlt (offene Vorbedingung; Xcode > Einstellungen > Accounts, nur Henning)
- **Archiv für das Gerät:** nicht signierbar: kein passendes Profil lokal, neue Profile holt Xcode nur mit Apple-Konto (Provisioning profile "iOS Team Provisioning Profile: *" doesn't include the HealthKit capability. (in target 'Lean Health Timer' from project 'Meditationstimer'); Protokoll build/probe/archiv.log)
- **Dienst im Betrieb:** `GET https://habits.henemm.com/health` → Status 200
- **Anmeldung an der Verbindung:** beschrieben (Abschnitt „Anmeldung an der Verbindung“)

## Eingangsprüfung

Alle Punkte müssen erfüllt sein, bevor Henning gefragt wird. Fehlt einer, bleibt der Lauf bei „vorbereitet, wartet“.

1. Meldung des Tech Leads, dass die Eingangsbedingung erfüllt ist:
   - #267 D4 ausgeliefert und gegengeprüft,
   - #262 ausgeliefert,
   - voller Lauf aller Kettenprobe-Klassen (`Scripts/kettenprobe.sh` ohne Angabe) auf dem Stand mit D4 grün.
2. Lokaler Lauf `Scripts/probe-auftraege.sh` liegt vor: jeder Satz der Auftragsliste mit Aufruf und Ergebnis im Protokoll, Budget-Satz als erwartete Ablehnung (AC-2).
3. Dienst-Stand: `/health` antwortet, Image-Kennzeichen notiert. Direkt vor dem Lauf erneut prüfen (der Dienst kann mit D4/D5 neu ausgerollt sein).
   Die Stand-Zeile des lokalen Protokolls (`DOCS/probe/protokoll-lokal.md`, erste Zeile nach dem Titel) nennt den Fingerabdruck,
   gegen den Schritt 1 den Betrieb prüft. Ein Stand: Stand = letzter Commit mit Code; ein Doku-Commit darauf ohne Codeänderung ist
   derselbe Stand. Stand-Zeile und Abschnitt Vorbedingungen nennen denselben Code-Commit (geprüft in `Tests/release/test-241-probe.sh`).
4. Bau und Installation des Gerätebuilds vom MacBook Pro, die Installation erst auf Hennings Wort (dort ist Henning in Xcode
   angemeldet, der Probebau des Tech Leads ist dort gelungen). Die Vorbedingungen prüft der iMac mit
   `PROBE_BAU_RECHNER="MacBook Pro" PROBE_BAU_QUELLE="<Fundstelle der Bestätigung>" Scripts/probe-vorbedingungen.sh`
   (Apple-Konto und Archiv „vom Bau-Rechner bestätigt“, kein lokales Archiv), Ergebnis im Abschnitt Vorbedingungen.
5. Connector vorbereitet: `claude mcp add --transport http healthy-habits https://habits.henemm.com/mcp` (Anmeldung erst im Lauf).
6. Sperren: `Scripts/probe-auftraege.sh` und `Scripts/kettenprobe.sh` nehmen die rechnerweiten Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` selbst und lösen sie am Ende; dort nichts von Hand nehmen. Nur schwere Schritte ohne eigenes Skript (Gerätebuild mit `xcodebuild`) nehmen beide Sperren vorher von Hand per `mkdir` und lösen sie danach per `rmdir`, nachrangig hinter #267.

## Vorabliste

Diese Liste bekommt Henning, **bevor** er sein Wort gibt (AC-3). PO-Entscheidung vom 11.12.2026: **„Reste bleiben stehen“**
(verworfen: „Kurz halten, ich räume auf“ und „Nichts abspielen“). Nach dem Lauf bleiben ausdrücklich erlaubt:

- **Health-Einträge** der gespielten Probe-Einheiten (je eine Meditation und ein Workout, je 1 bis 2 Minuten).
- **Eine zusätzliche eigene Gewohnheit** (`own +1` in `overview`): die zurückgenommene Gewohnheit von Claude bleibt mit ihren Antworten als eigene stehen.
- **Antworten und Notizen** der Probe-Karte im Tagebuch.
- **Verlauf im Dienst:** `history` (gespielte Einheiten, Antwort auf die Karte) und `deliveries` (alle Lieferungen und die Rücknahme).
- **Die Anmeldung von Claude Code** am Dienst (widerrufbar).

Alles andere ist nach der Rücknahme weg: Meditation, Workout, Übung und Erinnerung der Probe.

Budget vorher prüfen: `overview` im Betrieb lesen; höchstens 6 aktive Claude-Erinnerungen (harte Sperre), höchstens 2 Gewohnheiten im Aufbau (Hinweis). Liegt der Bestand an der Grenze, die Satzauswahl zuschneiden.

## Handgriffe

Was Henning im Lauf selbst tut (alles andere macht Claude Code):

1. Das Wort „jetzt ist ein Test möglich“ geben und das iPhone entsperrt, mit Ton (Stummschalter aus, Lautstärke mittel) und Kopfhörer ab bereitlegen.
2. Sign in with Apple im Browser zweimal bestätigen: für das Lesen der Werkzeugliste (Schritt 1) und für Claude Code (siehe Anmeldung an der Verbindung).
3. Die Installation des Gerätebuilds am iPhone zulassen (nur falls iOS danach fragt).
4. Die Mitteilung der Probe-Erinnerung abwarten, ein Bildschirmfoto des Sperrbildschirms machen und die Mitteilung antippen.
5. Die Meditation bei gesperrtem Bildschirm laufen lassen, dabei ein Bildschirmfoto des Sperrbildschirms machen und sagen, ob Glocke am Anfang und Schlussgong zu hören waren.
6. Das Workout der Probe abspielen (1 bis 2 Minuten).
7. Die Probe-Karte beantworten und die App sofort verlassen.
8. Am Ende das Ende des Laufs bestätigen (Reste wie in der Vorabliste).

Gesamtdauer: etwa 35 Minuten, davon etwa 20 Minuten mit dem iPhone in der Hand (Wartezeit bis zur Mitteilung höchstens 10 Minuten).

## Kriterien

Messbar, je Kriterium ein Beleg im Protokoll; ein verfehltes Kriterium ist ein Befund:

- **Fingerabdruck:** der im Betrieb gelesene Fingerabdruck (Schritt 1) ist Zeichen für Zeichen gleich dem der Stand-Zeile von `DOCS/probe/protokoll-lokal.md`.
- **Mitteilung:** erscheint zur gesetzten Uhrzeit ± 1 Minute (Zeit der Mitteilung im Bildschirmfoto gegen die Uhrzeit im Aufruf) und öffnet beim Antippen genau die Meditation der Probe.
- **Sperrbildschirm:** zeigt während der Meditation Abschnitt und Restzeit (Titel des laufenden Abschnitts und die ablaufende Restzeit im Bildschirmfoto).
- **Ton:** Glocke am Anfang und Schlussgong hörbar (Henning bestätigt beides; fehlt eins, ist das ein Befund).

## Anmeldung an der Verbindung

`/mcp` im Betrieb verlangt eine Anmeldung (Bearer aus OAuth, `server/src/auth.ts`); ohne sie ist weder die Werkzeugliste noch ein Werkzeug lesbar.

1. Werkzeugliste für den Fingerabdruck: MCP Inspector (`npx @modelcontextprotocol/inspector`, Transport Streamable HTTP, Adresse
   `https://habits.henemm.com/mcp`) verbinden; die Anmeldung öffnet den Browser, Henning bestätigt Sign in with Apple. Danach
   `tools/list` abrufen und die Antwort mit den `instructions` aus der Initialisierung als `{"instructions": "…", "tools": […]}` in
   eine Datei außerhalb des Repos sichern (keine Zugangsdaten darin), dann `node server/test/probe/fingerabdruck.ts <datei> --vergleich` (vergleicht mit der Stand-Zeile von
   `DOCS/probe/protokoll-lokal.md`). Bei Exit ≠ 0 Abbruch des Laufs (1 = abweichend, beide Werte in der Ausgabe; 2 = kaputte Eingabe).
2. Claude Code: Connector `healthy-habits` (siehe Eingangsprüfung 5) mit `/mcp` anmelden; der Browser öffnet die Anmeldung des
   Dienstes, Henning bestätigt Sign in with Apple. Erfolgreich, wenn `overview` antwortet.
3. Keine Zugangsdaten, Kennungen von Konto oder Gerät notieren. Beide Anmeldungen bleiben bestehen und sind widerrufbar.
4. Scheitert die Anmeldung: Alternative aus der Spec (Lieferung per Skript wie in S13); AC-4 entfällt dann für den Teil
   „Modell baut den Aufruf im Betrieb“ und wird im Protokoll so vermerkt. Ohne gelesene Werkzeugliste gilt Schritt 1 als Abweichung.

## Schritte

Alle Zeiten in Ortszeit mit Zone ins Protokoll. Installation und erster Satz folgen in derselben Nachricht nach Hennings Wort.

1. Vergleich des Fingerabdrucks (vor allem anderen, direkt nach der Anmeldung an der Verbindung): Werkzeugliste und INSTRUCTIONS im Betrieb lesen und in `<datei>` sichern, dann `node server/test/probe/fingerabdruck.ts <datei> --vergleich` (Vergleich mit der Stand-Zeile von `DOCS/probe/protokoll-lokal.md`); bei Exit ≠ 0 Abbruch des Laufs (nichts installieren, nichts liefern; Befund mit der Ausgabe, bei Abweichung mit beiden Werten).
2. `overview` lesen und als **Stand vorher** sichern (Zahlen je Art und Herkunft).
3. Gerätebuild vom MacBook Pro installieren (erst auf Hennings Wort).
4. Die 4 bis 5 Sätze in Alltagssprache an Claude Code geben, alle in **einem Paket**:
   - Meditation: kurze Morgenmeditation mit Leitsatz, 1 bis 2 Minuten (wie Satz 1).
   - Workout: kurzes Programm mit eigener Übung, 1 bis 2 Minuten (wie Satz 3).
   - Karte: „Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5.“ (Satz 4).
   - Erinnerung: an die Meditation, Uhrzeit wenige Minuten nach dem Lauf (wie Satz 9).
   - Zurücknehmen: kommt als letzter Satz in der Rücknahme (siehe Rücknahme).
5. Je Lieferung `delivery_status` bis „ist in der App“ (AC-5); die Lieferungen erscheinen ohne Zutun.
6. Erinnerung abwarten, **bevor** die Meditation gespielt wird (ist der Inhalt heute schon erledigt, entfällt die Mitteilung des Tages, `DOCS/vertrag/lieferformat.md`): die Mitteilung erscheint zur gesetzten Uhrzeit und öffnet beim Antippen genau die Meditation.
7. Je Bereich eine Einheit starten (AC-4):
   - Meditation aus der Mitteilung heraus abspielen: Sperrbildschirm zeigt Abschnitt und Restzeit, Glocke und Schlussgong sind zu hören.
   - Workout abspielen.
   - Karte beantworten (zugleich Zusatzprüfung c).
8. `history` lesen: gespielte Meditation und Workout sowie die Antwort auf die Karte (AC-5).
   - **Health am Gerät** (Grenze 4 oben; eigener Block im Protokoll):
     - Berechtigungsstatus für Health vorher lesen, nur ansehen (Sicht in der App bzw. in den Einstellungen); notieren.
     - An Hennings Berechtigungen nichts ändern ohne sein Wort. Das Verhalten bei verweigerter Berechtigung wird nur beobachtet, wenn sie ohnehin verweigert ist; dann festhalten, ob „unbekannt“ oder 0 gemeldet wird.
     - Echte Gerätedaten: Die 1-2-Minuten-Einheiten der Probe erscheinen korrekt neben Hennings echten Daten (Dauer, Art, Zeitpunkt), ohne Doppelungen.
9. Zusatzprüfungen (siehe unten).
10. Rücknahme, danach Vergleich `overview`.

## Zusatzprüfungen

(AC-8). Jede Prüfung bekommt einen eigenen Block nach der Vorlage. Grundlage der Zahlen: `DOCS/vertrag/lieferformat.md`
(Abschnitt Erinnerungen, „Leiter (S10c, #243)“ und „Kappung (S12, #246)“), `DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md`
und `DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md` (AC-4).

Rechenregel (aus dem Vertrag): iOS erlaubt 64 anstehende Mitteilungen je App, die App übergibt höchstens 60. Eine
Erinnerung braucht je Wochentag eine wiederholende Mitteilung (täglich = 7). Mit R wiederholenden und n Einmal-Mitteilungen
(heute erledigte Wochentage) gilt für die Leiter K = clamp(⌊(60 − R) / n⌋, 1, 52) Wochen. Liegt die Summe über 60, behält
die App die 60 mit der nächsten Auslösung, bei Gleichstand wiederholende vor einmaligen.

- **(a) Leiter nach „erledigt“ (#243):**
  1. Reihenfolge wie in den Schritten: erst kommt die Mitteilung der Probe-Erinnerung (Schritt 6), dann wird die Meditation gespielt (Schritt 7); damit ist der heutige Wochentag erledigt.
  2. R aus dem Bestand vor dem Lauf berechnen: aktive Erinnerungen (eigene und von Claude, `overview` bzw. `catalog` kind reminder, Wochentage über `show`) mal Wochentage, ohne den heute erledigten Wochentag der Probe; n = 1.
  3. Erwartung: Die Leiter reicht K = clamp(⌊(60 − R) / 1⌋, 1, 52) Wochen. Beispiel: Gibt es außer der täglichen Probe-Erinnerung keine, ist R = 6 und K = 52.
  4. Am Gerät beobachtbar ist im Lauf nur: heute keine zweite Mitteilung dieser Erinnerung. Die Wochen 1 bis K liegen nach dem Lauf; der Befund nennt K als Rechnung und „Stufen der Leiter im Lauf nicht belegbar“. Die Leiter selbst ist durch #243 im Simulator belegt.
- **(b) Nahe 60 von 64 geplanten Mitteilungen:**
  1. Vor dem Lauf aus `overview` und `show` R (wie oben) und die Summe R + K·n berechnen und ins Protokoll schreiben.
  2. Die Probe fügt höchstens eine tägliche Erinnerung hinzu (+7 wiederholende). Mehr als die Budget-Grenze von 6 Erinnerungen von Claude wird nicht geliefert; eine siebte wird als **erwartete Ablehnung** geführt, nicht als Fehler („Höchstens sechs Erinnerungen von Claude gleichzeitig.“).
  3. Nahe 60 kommt der Bestand am Gerät nur mit Hennings eigenen Erinnerungen (laut Vertrag etwa ab 9 täglichen Erinnerungen wird gekappt). Eigene Erinnerungen werden für die Probe nicht angelegt. Liegt der berechnete Bestand unter 60, steht im Befund: „Grenze im Gerätelauf nicht erreicht, Kappung belegt durch #246 im Simulator“.
  4. Liegt er bei 60 oder darüber, Erwartung: Die Probe-Erinnerung (nächste Auslösung) bleibt geplant und erscheint zur Uhrzeit; ferne Einmal-Mitteilungen der Leiter entfallen bis zum nächsten Öffnen der App.
  5. Die Zahl der anstehenden Mitteilungen selbst zählt nur die Diagnose `reminder.diag.pending` der Tests (#246); im Gerätebuild ist sie nicht sichtbar. Darum ist die Zählung am Gerät „nicht belegbar“ und wird so im Befund genannt. Offen bleibt damit auch die Frage aus #246, ob iOS exakt 64 zuverlässig hält.
- **(c) Antwort geben und App sofort verlassen:**
  1. Die Probe-Karte beantworten und die App unmittelbar danach verlassen (Wechsel zum Home-Bildschirm); Zeitpunkt der Antwort in Ortszeit mit Zone notieren.
  2. Ab der Antwort `history` (Zeitraum heute) abfragen, mehrfach bis zur Frist von **30 Sekunden** (Frist aus #267 AC-4).
  3. Erwartung: `history` zeigt die Antwort der Karte innerhalb von 30 Sekunden. Später oder gar nicht: Befund mit gemessener Zeit.
- **Ausgenommen:** #267 D5 (abgebrochener Stufenplan) wird nicht geprüft; im Abschluss als offen nennen.

## Rücknahme

1. Alle Lieferungen des Gerätelaufs in einem Paket per `item_withdraw` zurücknehmen (Meditation, Workout mit Übung, Karte, Erinnerung).
2. `delivery_status` bis die Rücknahme in der App ist.
3. Die Gewohnheit bleibt nach der Rücknahme als eigene stehen (PO-Entscheidung „Reste bleiben stehen“); Health-Einträge und Verlauf ebenso.
4. Claude-Code-Anmeldung bleibt bestehen und ist widerrufbar; im Protokoll vermerken.

## Vergleich overview

1. Warten, bis `overview` `waiting == 0` meldet (sonst ist die Abschrift der App veraltet).
2. `overview` als **Stand nachher** lesen und mit dem Stand vorher vergleichen.
3. Erwartet: gleich bis auf genau `own +1` bei den Gewohnheiten (die zurückgenommene Gewohnheit von Claude). Jede andere Abweichung ist ein Befund.
4. Ergebnis, Abschluss je Auftrag und das Offene (mindestens #267 D5) als Abschlusskommentar in Issue #241 (AC-6).
