---
entity_id: feat-324-modellprobe
type: feature
created: 2026-12-16
status: draft
workflow: feat-324-modellprobe
issue: 324
---

# Mini-Spec: Probe ohne PO, das Modell liefert Gewohnheiten, die App zeigt sie (#324)

## Problem

Kein Nachweis deckt den ganzen Weg ab: Ein Satz in Alltagssprache → das Modell ruft die Werkzeuge der Verbindung selbst
auf → der Dienst nimmt an → die App zeigt die Gewohnheit und meldet Einträge zurück. Die Kettenprobe schickt von Hand
gebaute Aufrufe, die Auftragsprobe (#241) lässt das Modell nur Text schreiben. Die Schicht dazwischen (der Client baut die
Argumente nach dem Eingabeschema) bleibt ungeprüft; genau dort lag #306.

**Ziel-Einordnung:** Bereich Gewohnheiten, kein neuer Baustein. Geprüft wird nur Vorhandenes. Von Claude lieferbar: Das ist
die Frage, die diese Probe beantwortet.

## Belegt im Wegwerf-Versuch (16.12.2026, je ein Lauf)

`claude -p` verbindet sich per HTTP mit Bearer-Token und ruft nativ auf. Angenommen: Skala mit Notiz, Stufen mit Joker,
Stufenplan (Impuls- und Ziel-Stufe). Ohne `answer` im Eingabeschema kam `answer` als Text an und wurde zweimal abgelehnt
(Muster #306). Nicht gelaufen: Zähler, Ja/Nein, Bewusstsein, Vermeiden, Notiz, pro Woche, selbstfüllend; nichts in der App.

## Lösung (nur Prüfwerkzeug)

1. **Prüf-Token:** `server/test/kettendienst.ts` bekommt `GET /test/token?konto=` für ein angemeldetes Prüfkonto
   (unbekannt oder nie angemeldet: 404). Sonst bleibt der Prüfdienst unverändert.
2. **Modell-Lauf:** `server/test/probe/modell.ts`. Ein Prüfkonto, je Satz ein eigener `claude -p`-Lauf ohne Vorwissen:
   `--tools ""`, `--strict-mcp-config`, `--mcp-config` (nur der Prüfdienst), `--setting-sources ""`, nur dessen Werkzeuge
   erlaubt, leerer Arbeitsordner, keine Sitzung auf Platte. Ein Vorsatz zwischen Client und `/mcp` schreibt jeden
   Werkzeugaufruf so mit, wie er über die Leitung geht; für die Gegenprobe kürzt er `tools/list`.
3. **Skript:** `Scripts/modellprobe.sh`
   - `dienst` (Vorgabe): alle Sätze gegen den Prüfdienst, ohne Simulator und ohne rechnerweite Sperren.
   - `gegenprobe`: nur der Skala-Satz, `answer` fehlt im Eingabeschema von `tracker_create`.
   - `app`: ruft `Scripts/kettenprobe.sh ModellGewohnheitenUITests/` mit Vorlauf auf; die Sperren nimmt `kettenprobe.sh`.
4. **Vorlauf in `Scripts/kettenprobe.sh`:** Ist `KETTE_VORLAUF` gesetzt, läuft dieser Befehl nach dem Start des Prüfdienstes
   und vor den UI-Tests gegen denselben Dienst. Konto und Lieferungen gehen per `TEST_RUNNER_…` an den Test. Ohne die
   Variable ändert sich nichts.
5. **UI-Test:** `LeanHealthTimerUITests/ModellGewohnheitenUITests.swift` (Name nicht „Kettenprobe…“, damit der Gesamtlauf ihn
   nicht ohne Vorlauf fährt) meldet die App an genau dem Konto des Modell-Laufs an. Die Bedienhelfer aus
   `RueckwegGewohnheitenUITests.swift` wandern in die gemeinsame Basis, keine Kopien.
6. **Protokoll:** `DOCS/probe/protokoll-modell.md` mit Stand (Code, `server/`, Fingerabdruck), Modell und Client-Version; ohne
   Token, Rechnerpfade und echte Personendaten.

**Sätze** (neuer Abschnitt in `DOCS/probe/auftragsliste.md`, die bestehende Tabelle bleibt unverändert). Jeder Satz nennt das
gemeinsame Paket „Probe“ und die Bestätigung gleich mit („leg es direkt an, auch wenn schon andere laufen“), weil im
Einzellauf niemand eine Rückfrage beantwortet. Kein Satz nennt Werkzeug oder Feldnamen.

| Art | Prüfregel am angenommenen Aufruf | Eintrag in der App |
|---|---|---|
| Zähler | `good`, `counter`, `dailyGoal` wie im Satz | einmal Plus |
| Ja/Nein | `good`, `yesNo` | Ja |
| Stufen mit Joker | `levels` (Liste, Zahl wie im Satz), `joker` (Objekt, Werte wie im Satz) | eine Stufe |
| Bewusstsein | `saboteur`, `awareness` | ein Vermerk |
| Vermeiden | `saboteur`, `avoidance` | ein Eintrag |
| Karte Skala mit Notiz | `answer` Objekt `scale`, `note: true` | Wert und Notiz |
| Karte Notiz | `answer` Objekt `note` | Notiz |
| Karte pro Woche | `rhythm` Objekt `week`, `times` wie im Satz | Eintrag, Wochenstand steigt |
| Selbstfüllende Karte | `answer` Objekt `auto` mit `goal`, `rhythm` wie im Satz | Einheit im Simulator-Health, füllt sich selbst |
| Stufenplan | `stages` (Liste) mit Impuls- und Ziel-Stufe, Tage und Minuten wie im Satz | Impuls von heute abschließen |

**Wertung je Satz:** grün = angenommen, Prüfregel erfüllt, genau eine Lieferung. Kommt ein Objekt- oder Listenfeld als Text an,
ist der Lauf rot, auch wenn sich das Modell danach selbst verbessert. Andere Ablehnungen vor der Annahme stehen mit Wortlaut
im Protokoll. Ein roter Satz darf genau einmal wiederholt werden; was der erste Lauf angelegt hat, nimmt die Probe vorher
zurück. „Grün im zweiten Lauf“ ist ein eigenes Ergebnis und wird nicht als glattes Grün geführt.

**Alternative, verworfen:** die Auftragsprobe aus #241 auf native Aufrufe umstellen. Das würde ihren abgenommenen Nachweis
verändern. Keine frühere Entscheidung (ADR) kippt.

## Reihenfolge

1. Token, Modell-Lauf, `dienst` und `gegenprobe`; Zwischenstand als Kommentar an #324.
2. `app` auf dem iMac, sobald die rechnerweiten Sperren frei sind.
3. Abschlusskommentar. #324 bleibt offen bis zum Bescheid des Tech Leads.

Ein Fehler in Dienst, Schema oder App ist ein Ergebnis: Befund mit Beleg an #324. Prüfregeln und Sätze werden nicht
nachträglich passend gemacht; jede Änderung daran nach dem ersten Lauf steht mit Grund im Protokoll.

## Acceptance Criteria

- **AC-1:** Given ein leeres Prüfkonto am Prüfdienst / When das Modell je einen Satz für die zehn Arten der Tabelle bekommt und die Werkzeuge nativ aufruft / Then nimmt der Dienst je Art genau eine Lieferung an, die ihre Prüfregel erfüllt, und das Protokoll nennt je Satz jeden gesendeten Lieferaufruf wörtlich.
- **AC-2:** Given die zehn Lieferungen aus demselben Modell-Lauf liegen bereit / When sich die App im Simulator an diesem Konto anmeldet und öffnet / Then erscheint jede Gewohnheit ohne weiteres Zutun unter ihrem gelieferten Namen und nimmt je Art den Eintrag aus der Tabelle an, mit einem Bild je Art.
- **AC-3:** Given je Art ein Eintrag in der App / When `history` und `overview` gelesen und danach das Paket per `item_withdraw` zurückgenommen wird / Then zeigt `history` jeden Eintrag mit richtigem Wert, und nach dem nächsten Öffnen ist in App und `overview` keine Gewohnheit und kein Stufenplan von Claude mehr aktiv.
- **AC-4:** Given das Eingabeschema von `tracker_create` ohne `answer` (Zustand vor #306) / When derselbe Skala-Satz läuft / Then ist die Probe rot, und der Befund nennt als Grund, dass `answer` als Text ankam; bleibt sie grün oder wird sie aus anderem Grund rot, gilt die Gegenprobe als nicht bestanden.
- **AC-5:** Given ein Satz ist im ersten Lauf rot / When die Probe ihn wiederholt / Then geschieht das höchstens einmal, das Protokoll führt beide Läufe mit Aufrufen und Befund, und die Übersicht unterscheidet „grün“, „grün im zweiten Lauf“ und „rot“.
- **AC-6:** Given der Modell-Lauf startet / When der Client seine Verbindungen meldet / Then ist der Prüfdienst auf 127.0.0.1 die einzige, sonst bricht die Probe ab; im ganzen Änderungssatz sind App-Code, `server/src/` und `Contracts/` unverändert (0 Zeilen).
- **AC-7:** Given die Auswertung mit festen Mitschriften ohne Modell / When sie eine richtige Lieferung, ein Objekt als Text, falsche Werte, keine Lieferung und eine doppelte Lieferung bewertet / Then ist nur die richtige grün, und jeder andere Befund nennt seinen Grund.

## Was darf sich nicht ändern

- App, Dienst im Betrieb, Vertrag, die bestehende Auftragsliste mit ihren 14 Sätzen und `Scripts/probe-auftraege.sh`.
- `Scripts/kettenprobe.sh` ohne `KETTE_VORLAUF`: gleiche Klassen, Testzahlen, Belege und Rückgabewerte.
- Das Prüf-Token gibt es nur im Prüfdienst unter `server/test/`, nie im ausgelieferten Dienst.
- Kein Zugriff auf Betrieb, Hennings Konto bei der Verbindung oder Hennings Geräte.

## Test Plan

Jeder Test ist zuerst rot.

- [ ] `server/test/modellprobe.test.ts`: Token-Route, Mitschrift, Schemakürzung, Wertung und Wiederholregel (AC-4 bis AC-7), ohne Modell, läuft in der CI
- [ ] `Tests/release/test-kettenprobe-auswertung.sh`: Testzahl der neuen Klasse, Verhalten mit und ohne Vorlauf
- [ ] `Scripts/modellprobe.sh` mit `dienst` und `gegenprobe`: AC-1, AC-4
- [ ] `ModellGewohnheitenUITests` über `Scripts/modellprobe.sh app`: AC-2, AC-3 (nur mit `Executed N tests`, N ≥ 1)

Danach: ganze Server-Suite, `Tests/release/alle.sh` und wegen der verschobenen Helfer einmal `RueckwegGewohnheitenUITests/`.

## Scope

Kein App-Code. Prüfcode: zwei neue Dateien unter `server/test/`, ein Skript, ein UI-Test; kleine Ergänzungen in
`kettendienst.ts`, `kettenprobe.sh`, der UI-Test-Basis und der Auftragsliste. Keine neuen Abhängigkeiten, Berechtigungen oder
Einstellungen der App.

## Definition of Done

Jedes Kriterium ist entweder belegt oder als Befund mit Beleg an #324 gemeldet. Server-Suite, Release-Prüfungen und CI sind
grün, Protokoll und Bilder sind abgelegt, die Änderung ist ausgeliefert, der Abschlusskommentar steht. Schließen darf #324
erst der Bescheid des Tech Leads.

## Grenzen des Nachweises

- Geprüft wird Claude Code als Client, nicht der Client von claude.ai, und nicht die Anmeldung im Betrieb. Wie claude.ai die
  Argumente schickt, belegt erst ein Lauf mit Hennings Konto.
- Ein grüner Satz ist eine Stichprobe, keine Erfolgsquote.
- Simulator statt iPhone.
