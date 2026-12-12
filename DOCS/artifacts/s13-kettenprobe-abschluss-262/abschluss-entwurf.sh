#!/bin/zsh
# Aufruf: kommentar.sh <SHA> <PR> > datei
SHA=$1; PR=$2; B="https://github.com/henemm/Meditationstimer/blob/$SHA/DOCS/artifacts/s13-kettenprobe-230"
cat <<TXT
## Abschluss #262 (S13 Schnitt 4), ausgeliefert mit #$PR, Stand \`$SHA\`

Von Claude lieferbar: ja. Jedes Paar aus \`Contracts/deliveries/vertrag/\` geht über das Werkzeug an den lokalen Dienst, die App holt es ab und zeigt es; die Rückmeldung der App (Abschrift, jetzt auch mit Erinnerungen) kommt beim Dienst an.

### D1 bis D14
- **D1 Lieferprobe:** erster roter Test je Klasse war eine echte Lieferung über das Werkzeug (kein \`uitest-claude-apply\`), Belege \`test-red-*.txt\`.
- **D2 Kette geschlossen:** jedes Paar im Verzeichnis hat eine Probe (AC-9a); der Wächter \`Tests/release/test-kettenprobe-vollstaendig.sh\` wird rot bei einem Paar ohne Probe und ohne Begründung.
- **D3 Wirkung je Angabe:** \`DOCS/vertrag/kettenprobe-tabelle.md\` und \`wirkungstabelle.md\` unverändert gültig; Erinnerungs-Paare über \`KettenprobePaareUITests/testAC09_Erinnerungen\`.
- **D4 echter Weg:** echte Anmeldung, Schlüsselbund und Abgleich gegen den lokalen Prüfdienst; Mitteilung echt angetippt (AC-5), Inhalte echt durchlaufen (AC-13b), Neustart.
- **D5 ältere App:** AC-16, Fassung 1 bekommt Neues nicht, Hinweis auf Fassung 2 (Dienst-Test).
- **D6 Ablehnung:** AC-21, vergebene Kennung, Ablehnung mit \`target.itemId\` und Ausweg.
- **D7 Bestand:** Unit-Suite 1391 (1 übersprungen) grün; Dienst 1532 grün.
- **D8 Ändern und Zurücknehmen:** AC-14 (Uhrzeit ändern, zurücknehmen) und Löschen-Klasse.
- **D9 Oberfläche:** keine neue Oberfläche, kein Hinweis „von Claude“, keine erzwungene Sprache (\`test-234-sprache.sh\`).
- **D10 Vertrag:** Lieferformat unverändert; \`forms\` und Vertrag nennen, dass die Zielkennung aus Antwort oder \`catalog\` kommt (AC-21).
- **D11 Tests:** Unit 1391, Dienst 1532, Kettenprobe-Klassen siehe unten; jedes Protokoll mit \`Executed N tests\`, ohne stille Wiederholung.
- **D12 Durchlauf:** Bildtafeln und Videos unten.
- **D13 Nebenbefunde:** App-Funde #285, #286, #287 (Entscheidung des PO); Abkürzungen der Probe → #241; Grenzen der Erinnerungs-Abschrift bewusst nicht gebaut (unten); aus der Gegenprüfung: Rohprotokolle und Stand in jedem Protokoll nachgeliefert, Umfangsprüfung #202 fest auf ihren Stand; später (Tech Lead): Gegenprobe der Rückweg-Klasse, \`try? context.save()\` in \`TrackerManager.swift:26,32\` (F002), Nachsendung nach 400 ohne \`reminders\`.
- **D14 Gegenprüfung:** beim Tech Lead (Nachricht nach dem Merge).

### Stand der Läufe (Vorbehalt F001)
Die zwei vollen Läufe nach AC-9b (je 40/40 in 7 Klassen plus Rückweg 8/8, \`voll-lauf1.txt\`, \`voll-lauf2.txt\`, ungekürzt \`voll-lauf1-roh.txt\`, \`voll-lauf2-roh.txt\`; Einzelprotokolle von Lauf 1 von Lauf 2 überschrieben) liefen auf \`42a9989e\`, **vor #267 D4/D5**. Danach liefen nur Lesen, Gewohnheiten und Rückweg neu (12/12 auf \`6eac49b1\` mit D5, \`green-kette-d4.txt\`, \`green-kette-d5.txt\`), Unit 1390 + 1, Dienst 1532. Der Tech Lead hat diese Reihenfolge freigegeben. Ein vollständiger Lauf aller Klassen auf dem gemeinsamen Endstand nach #267 D5b steht aus; #230 bleibt bis dahin offen.

### Abkürzungen der Probe (Verbleib: #241, Probe im Betrieb)
- Apples Anmeldefenster wird nicht durchlaufen (Probe-Sitzung im eigenen Schlüsselbund-Eintrag).
- Anmeldung von Claude an \`/mcp\` nicht geprüft; Werkzeugaufrufe gehen direkt an den Dienst.
- Nur http zu \`localhost\`; https und Betriebsadresse nicht geprüft.
- Sperrbildschirm nur über die Konsolenkennung belegt, nicht im Bild.
- Erinnerungsschalter bzw. Mitteilungsfrage per Startargument (\`uitest-notifications-diag\`); der Weg nach einer Neuinstallation ist damit nicht belegt (siehe Fund a, #285).
- Texte aus \`forms\`/\`note\` wirken erst nach dem Ausrollen des Dienstes.

### Grenzen der Erinnerungs-Abschrift (bewusst nicht gebaut)
- Eine Erinnerung, deren Ziel gelöscht ist, wird nicht als solche gemeldet.
- Texte gekürzt auf 40 (Titel) bzw. 200 Zeichen.
- Rückblick über 24 Stunden wird als 24 gemeldet.
- Eine geänderte Erinnerung löst kein eigenes Senden aus; sie geht beim nächsten Anlass mit (App-Start, Vordergrund).

### Funde in der App (Entscheidung des PO 2026-12-12: alle drei als Ticket)
- a) → #285: Erinnerungsschalter nach Neuinstallation gesperrt (\`SmartRemindersView.swift:58\`, Frage erst nach dem Umlegen).
- b) → #286: 30-Tage-Plan macht „Heute“ breiter als der Bildschirm (Punktereihe \`ChallengeTodayCard.swift:390-395\` bricht nicht um).
- c) → #287: Erinnerung an die Karte „Schlaf-Check“ zeigt „… keine Meditation“ (\`SmartReminder.description\`).

### Bildtafeln
TXT
for k in lesen loeschen paare erinnerungen gewohnheiten workout meditation; do
  echo "**$k**"; echo; echo "![$k]($B/kettenprobe-$k-bilder.png?raw=true)"; echo
done
echo "**workout (ruhige Ansicht)**"; echo; echo "![workout-ruhig]($B/kettenprobe-workout-ruhige-bilder.png?raw=true)"; echo
echo "### Videos"
for k in lesen loeschen paare erinnerungen gewohnheiten workout meditation; do echo "- [$k]($B/kettenprobe-$k.mp4?raw=true)"; done
echo "- [Rückweg Gewohnheiten]($B/klasse-RueckwegGewohnheitenUITests.mp4?raw=true)"
echo; echo "Belege: \`DOCS/artifacts/s13-kettenprobe-abschluss-262/\`, \`DOCS/artifacts/s13-kettenprobe-230/\`."
