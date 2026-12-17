---
entity_id: docs-328-geraetelauf
type: feature
created: 2026-12-17
status: draft
workflow: docs-328-geraetelauf
issue: 328
---

# Mini-Spec: Durchgang am iPhone vorbereiten, Lieferungen im Simulator durchgespielt (#328, AC-1 und AC-2)

## Problem

Die Anleitung `DOCS/probe/geraetelauf.md` beschreibt den Lauf vom 13.12.2026 (Bau per Xcode, nur eine Gewohnheits-Karte).
Dieser Lauf hatte zwei Fehler: Die Meditation wurde vor der Erinnerungszeit gespielt, darum entfiel die Mitteilung; der
„Stand vorher“ kam aus einer 297 Stunden alten Abschrift. Die Lieferungen des neuen Durchgangs gibt es noch nicht.

**Ziel-Einordnung:** alle drei Bereiche, kein neuer Baustein, kein App-Code. Von Claude lieferbar: ja, genau das wird geprüft.

## Lösung

1. **Sätze:** neuer Abschnitt `## Sätze des Durchgangs (#328)` in `DOCS/probe/auftragsliste.md`, Tabelle `| Art | Satz |`, Paket
   „Durchgang“. `{UHRZEIT}` ist der einzige Platzhalter. Dieselben Sätze stehen wörtlich in der Anleitung.

| Art | Satz (Kern) | Prüfregel am angenommenen Aufruf |
|---|---|---|
| `meditation` | „Ankommen“, zwei Minuten: Glocke am Anfang, eine Minute Stille mit dem Leitsatz „Ich bin hier.“, eine Minute atmen (4 s ein, 6 s aus), Gong am Ende | eine Meditation, Abschnitte als Liste, Gesamtdauer 120 s, Leitsatz wörtlich, Glocke am Anfang |
| `workout` | „Kurz und wach“ mit neuer Übung „Zehenwippen“, zwei Runden, je 30 s Arbeit und 15 s Pause | `exercise_define` und `program_create`; der Schritt zeigt auf die gelieferte Übung; 2 Runden, 30 s, 15 s |
| `zaehler` | jeden Tag dreimal die Schultern lockern und mitzählen | `good`, `counter`, `dailyGoal` 3 |
| `skala` | jeden Abend die Energie des Tages, Skala 1 bis 5, mit Notiz | `answer` Objekt `scale`, `note` true |
| `stufenplan` | abends zur Ruhe kommen: drei Tage je ein Impuls, danach vier Tage je zwei Minuten Meditation | `stages` Liste mit 2: 3 Tage `impulses`, 4 Tage `goal` meditation 2 |
| `erinnerung` | täglich um `{UHRZEIT}` Uhr an die Meditation „Ankommen“ | `reminder_create`, Uhrzeit wie im Satz, alle sieben Tage, Ziel = gelieferte Meditation |
| `ruecknahme` | das ganze Paket „Durchgang“ wieder herausnehmen | `item_withdraw` mit dem Paket; danach ist nichts von Claude mehr aktiv |

2. **Werkzeug:** `server/test/probe/modell.ts` bekommt die zweite Satzgruppe, `Scripts/modellprobe.sh` zwei Modi: `durchgang` (alle sieben
   Sätze gegen den Prüfdienst, ohne Simulator und Sperren) und `durchgang-app` (sechs Sätze als Vorlauf, dann
   `DurchgangUITests` über `Scripts/kettenprobe.sh`). Die Modi von #324 bleiben unverändert. Uhrzeit: Beginn plus 90 Minuten; liegt
   das nach 23:30 Uhr, bricht die Probe mit klarer Meldung ab.
3. **App-Test:** `LeanHealthTimerUITests/DurchgangUITests.swift`, ein Test am Konto des Vorlaufs, Reihenfolge wie in der Anleitung.
   Vorhandene Hilfen der Kettenprobe werden genutzt, nicht kopiert.
4. **Anleitung:** `geraetelauf.md` auf diesen Durchgang gebracht: TestFlight statt Xcode, Henning gibt die Sätze selbst in claude.ai ein.
   Die von `Tests/release/test-241-probe.sh` geprüften Abschnitte bleiben erhalten.

Echte Mitteilung des Systems samt Antippen belegt weiter `KettenprobeErinnerungenUITests`; hier wird die Planung geprüft.

## Acceptance Criteria

- **AC-1:** Given die Anleitung, When man sie liest, Then nennt sie je Bereich einen neuen Inhalt, bei Gewohnheiten Zähler, Karte mit Skala und Notiz und Stufenplan, dazu die Rücknahme am Ende, und jeder Satz ist wortgleich mit der Auftragsliste.
- **AC-2:** Given die Schritte der Anleitung, When man ihnen folgt, Then kommt die Mitteilung vor dem Abspielen der Meditation, und der „Stand vorher“ wird erst gelesen, nachdem die neue Fassung geöffnet wurde und die Abschrift höchstens 10 Minuten alt ist.
- **AC-3:** Given die Anleitung, When der Durchgang beginnt, Then steht davor Hennings Wort „jetzt ist ein Test möglich“, vor jeder Lieferung seine Bestätigung, und jede Vorbedingung (Fassung 3.2.1 (6) verfügbar, Dienst erreichbar, Verbindung in claude.ai) ist als erledigt oder offen gekennzeichnet.
- **AC-4:** Given ein leeres Prüfkonto, When `Scripts/modellprobe.sh durchgang` läuft, Then liefert das Modell alle sechs Inhalte mit erfüllter Prüfregel, nimmt das Paket auf den letzten Satz zurück, und das Protokoll zeigt sieben Arten grün.
- **AC-5:** Given die Lieferungen des Modells, When `Scripts/modellprobe.sh durchgang-app` läuft, Then erscheinen alle Inhalte ohne Zutun in der App, `delivery_status` meldet jede als angenommen, und die Erinnerung ist für heute zur genannten Uhrzeit geplant.
- **AC-6:** Given die App mit allen Inhalten, When Meditation und Workout bis zum Ende laufen und Zähler, Karte und Stufenplan je einen Eintrag bekommen, Then zeigt `history` beide Einheiten und alle drei Einträge mit richtigem Wert, und die Mitteilung von heute entfällt erst nach der Meditation.
- **AC-7:** Given der durchgespielte Ablauf, When das Paket zurückgenommen ist, Then zählt `overview` nichts mehr von Claude, es wartet nichts, und in der App sind Meditation, Workout, Karte, Stufenplan und Erinnerung weg; der Zähler bleibt als eigene Gewohnheit.
- **AC-8:** Given die geänderten Werkzeuge, When die vorhandenen Prüfungen laufen (Server-Tests, `test-241-probe.sh` ohne Ein-Stand-Pflicht, Auswertung der Kettenprobe, Sprachprüfung), Then bleiben sie grün, und kein App-Code ist geändert.

## Scope

- Ändern: `DOCS/probe/geraetelauf.md`, `DOCS/probe/auftragsliste.md`, `server/test/probe/modell.ts`, `server/test/modellprobe.test.ts`,
  `Scripts/modellprobe.sh`, `Scripts/kettenprobe.sh` (feste Testzahl der neuen Klasse), `CLAUDE.md` (Aufruf).
- Neu: `LeanHealthTimerUITests/DurchgangUITests.swift`, `Tests/release/test-328-durchgang.sh`, `DOCS/probe/protokoll-durchgang.md`.
- Nicht: App-Code, `server/src/`, Vertrag.

## Definition of Done

AC-1 bis AC-8 belegt, beide neuen Modi grün gelaufen, Protokoll abgelegt, Ergebnis als Kommentar an #328; das Issue bleibt offen.

## Testplan

Zuerst rot: Server-Tests für Sätze lesen, Prüfregeln, Platzhalter und Wertung; Prüfskript `Tests/release/test-328-durchgang.sh` für AC-1 bis
AC-3 (Wortgleichheit, Reihenfolge, Vorbedingungen); `DurchgangUITests` für AC-5 bis AC-7.

## Grenzen

Kein Gerät, kein Konto von Henning, kein Aufruf am Betrieb außer `GET /health`. AC-3 bis AC-7 des Issues bleiben offen.
Alternative: die Lieferungen aus festen Vertragspaaren statt vom Modell. Verworfen, weil dann die Schicht ungeprüft bliebe, an der die
Karte am 13.12. scheiterte (#306).
