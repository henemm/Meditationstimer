# Kontext: #241 Runde „Gerätelauf startklar“

Quelle: Gegenprüfung des Tech Leads (Kommentar an #241, „Gegenprüfung Tech Lead (D14) — Nachträge S14“) und
Nachricht des Tech Leads vom 2026-12-12. Grundlage: main ad419cf (Nachträge, PR #284). Zweig `feat/241-geraetelauf-bereit`.
Folge-Issue #283 (F005/F006) gehört nicht in diese Runde.

## Aufgaben (Punkte 2–4, Punkt 1 erledigt)

**Punkt 1 (erledigt durch Henning/Tech Lead):** Henning ist am **MacBook Pro** in Xcode angemeldet, der Probebau des Tech
Leads fürs iPhone ist dort gelungen. Das Archiv baut der Tech Lead selbst auf dem MacBook Pro, sobald 2–4 auf main sind.
Im Geräteplan eintragen: Bau und Installation kommen vom MacBook Pro, die Vorbedingung Apple-Konto ist erfüllt. Installiert
wird erst auf Hennings Wort. `Scripts/probe-vorbedingungen.sh` läuft auf dem iMac und meldet dort „Apple-Konto fehlt“ und
„nicht signierbar“: Das darf nicht als offen gelten (Vorschlag: Bau-Rechner als Angabe, z. B. `PROBE_BAU_RECHNER=mbp`,
Prüfung von Konto/Signierung per `ssh mbp` oder als „vom Bau-Rechner bestätigt“ mit Quelle; einfachster Weg wählen).

**Punkt 2: Fingerabdruck-Vergleich als Befehl.** Heute: `server/test/probe/fingerabdruck.ts <datei>` gibt nur den Wert aus;
Vergleich steht nur als Planschritt (`DOCS/probe/geraetelauf.md`, Schritt 1 und Abschnitt „Anmeldung an der Verbindung“ 1).
Soll: ein Befehl, der die Betriebsdatei mit dem Wert der Stand-Zeile von `DOCS/probe/protokoll-lokal.md` (oder einem
angegebenen Wert) vergleicht, bei Abweichung Exit 1 mit beiden Werten, bei Gleichheit Exit 0, bei kaputter Eingabe Exit 2.
Tests in `server/test/probe-fingerabdruck.test.ts`: (a) verfälschte Betriebsdatei → Exit 1; (b) Liste mit Zusatzfeldern wie
vom MCP Inspector (`title`, `annotations`, `outputSchema`, `_meta`, `execution` an Werkzeugen; weitere Felder oben) ergibt
denselben Wert → Exit 0. Planschritt 1 ruft genau diesen Befehl (wörtlich im Plan).

**Punkt 3: Satz 4 und 13.** Satz 4 („Frag mich jeden Morgen, wie gut ich geschlafen habe …“, `karte-scale`) erzeugt im
lokalen Protokoll Karte **plus Erinnerung** (`tracker_create` + `reminder_create`, Befund „reminder_create passt nicht zu
karte-scale“). Satz 11 („Erinnere mich jeden Morgen um 7:30 an die Schlaf-Frage“) findet dadurch eine vorhandene Erinnerung
und ändert sie statt neu anzulegen. Satz 4 steckt auch im Geräteplan (Schritte 4, „Karte: … wie Satz 4“). Vorschlag:
Satz 4 umformulieren ohne Erinnerungswunsch (etwa „Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer
Skala von 1 bis 5.“) in `DOCS/probe/auftragsliste.md`, Geräteplan und wo der Satz sonst steht (`grep`), dann Protokoll neu
erzeugen. Satz 13 (`budget-ablehnung`): Das Modell stellt eine Optionsfrage („Soll ich so liefern … oder lieber …?“,
„Welche soll es sein?“); die feste Probe-Antwort „Ja, so liefern.“ passt nicht, Ergebnis „kein Aufruf“. Antwortregel der
Probe liegt in `server/test/probe/auftraege.ts` (Antwort auf Rückfrage). Entweder Antwort bei Optionsfrage auf „Nimm deinen
Vorschlag.“ o. ä. anpassen (Regel, kein Modell) oder Satz 13 als bekannte Abweichung führen; Regelweg bevorzugt.

**Punkt 4: ein Stand.** Vorbedingungen (heute 6b91c4ea), Protokoll (cbaf0612) und main nennen verschiedene Stände. Nach dem
Merge dieser Runde beide Skripte (`Scripts/probe-auftraege.sh`, `Scripts/probe-vorbedingungen.sh`) auf main neu laufen
lassen und das Ergebnis als kleine Doku-Nachlieferung ausliefern, sodass alle drei denselben Code-Stand nennen. Die Stand-Zeile
nennt den Code-Commit; Ergebnisse im selben Commit können ihn nicht nennen, deshalb gilt „Stand = letzter Commit mit Code,
Doku-Commit darauf ohne Codeänderung“ (festhalten, wie es geprüft wird).

## Nebenbefund (geklärt)

`Tests/release/test-202-umfang.sh` und `Scripts/test-vertrag.sh` sind auf Zweigen rot, weil es Umfangsprüfungen früherer
Tickets gegen origin/main sind (server/ byte-gleich; CLAUDE.md höchstens +2 Zeilen). Mit `BASE=HEAD` grün, auf main grün.
Kommentar an #241 steht. CLAUDE.md in dieser Runde höchstens +2 Zeilen ändern.

## Grenzen

Kein App-Code. Geräte nur auf Hennings Wort. Rechnerweite Sperren nehmen die Skripte selbst. Auto-Modus, Fast Track.
