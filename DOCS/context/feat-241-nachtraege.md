# Kontext feat-241-nachtraege (#241, Nachträge 1–6 der Gegenprüfung)

Quelle: Issue-Kommentar „Gegenprüfung Tech Lead (D14) – S14 Teil ohne Gerät, Stand 74709be (PR #278)“ vom 12.12.2026 (02:32 Uhr MEZ).
Ziel: fertig und ausgeliefert bis 08:30 Uhr MEZ, danach Zeile an den Tech Lead (`herdr --machine "MacBook Pro" agent prompt wC:p3Q "…"`).
Grenzen: nichts auf Hennings Geräten und nichts gegen sein Konto vor seinem Wort „jetzt ist ein Test möglich“; schwere Läufe
(xcodebuild, Probe-Lauf mit Sperren) auf diesem iMac hinter #267 D5 einreihen (Sperren `/tmp/heavy-build.lock`,
`/tmp/loose-ends-testlauf.lock`); Datenbank/Umgebung des Dienstes im Betrieb nie lesen; keine weiteren Issues starten.

Track: Fast Track (`feature-fast`), Branch `feat/241-nachtraege` ab origin/main 74709be. Vorheriger Workflow
`feat-241-probe-betrieb` ist ausgeliefert (PR #278, ship-status done); #241 bleibt offen (Geräteteil).

## Die sechs Nachträge und Ansatz

1. **Stand-Zeile:** `server/test/probe/auftraege.ts` schreibt in den Protokollkopf Code-SHA (`git rev-parse HEAD`, mit Vermerk
   bei ungesicherten Änderungen) und Dienst-Version (`server/package.json` bzw. Image-Kennzeichen); Wert vom Skript
   `Scripts/probe-auftraege.sh` per Umgebung übergeben. Danach lokalen Lauf auf dem neuen Stand wiederholen
   (`DOCS/probe/protokoll-lokal.md` neu). Beleg alter Lauf: seit Basis 27f2286 bis main 526ce79 nur Doku/Protokolle.
2. **Werkzeugliste im Betrieb vergleichen:** `auftraege.ts` berechnet sha256 über kanonisches JSON aus Werkzeugliste
   (`name`, `description`, `inputSchema`) + INSTRUCTIONS (Funktion `beschreibung`, Zeile ~65) und schreibt ihn in den
   Protokollkopf. Geräteplan `DOCS/probe/geraetelauf.md`: erster Schritt des Laufs = dieselbe Liste über die Verbindung lesen,
   gleichen Hash bilden, bei Abweichung Abbruch. `/mcp` verlangt Bearer (server/src/auth.ts) – Lesen geht erst nach der
   Anmeldung im Lauf; Hash-Werkzeug muss eine eingelesene Liste (JSON-Datei) hashen können, damit dieselbe Rechnung für
   lokal und Betrieb gilt.
3. **Gegenproben und Eckzahlen:** `inhaltPruefen` (Zeile ~152) um Eckzahlen je Satz ergänzen (Runden 3 bei Wim Hof, 40 s und 3
   Sätze beim Wandengel, Skala 1–5, Wochenrhythmus 3 bzw. 2, Uhrzeiten 6:30/18:00/7:30, Wochentage, Änderung auf 07:00 (F007),
   Budget genau 3 angenommen (F008), Stufenzahl 1–6). Gegenproben als roter Test: falsches Werkzeug, falsche Antwortart, falsches
   Ziel, fremde Rücknahme → Befund. Dafür `inhaltPruefen` exportierbar/testbar machen (Selbsttest unter `server/test/probe/`
   oder in `Tests/release/test-241-probe.sh`).
4. **Geräteplan Handgriffe:** Liste der Handgriffe von Henning (so wenige wie möglich), Gesamtdauer, messbare Kriterien für
   Mitteilung zur Uhrzeit (± Toleranz), Sperrbildschirm (Abschnitt und Restzeit sichtbar) und Ton (Glocke/Schlussgong hörbar).
5. **Vorbedingungen prüfbar:** Build für das Gerät mit D4 gebaut und signiert bereitliegend (nicht installiert; Achtung Memory:
   in Xcode fehlte am 05.12. das Apple-Konto – vorher prüfen, ob Signieren geht, sonst als offene Vorbedingung melden),
   Dienst-Version im Betrieb (`/health`, nur das), Anmeldung an der Verbindung beschrieben.
6. **Prompt ohne „bereits bestätigt“** (`auftrag()`, Zeile ~86): Satz streichen; stattdessen prüfen, ob Claude laut INSTRUCTIONS
   vor dem Eintragen nachfragt – im lokalen Lauf als Zug „Rückfrage“ zulassen und mit simulierter Bestätigung weiterführen,
   im Protokoll vermerken.

Später (nicht jetzt): 7 dreifacher Lauf mit Quote, 8 Rückweg-/Health-Auftrag lokal und F007–F010, 9 nach D5.
