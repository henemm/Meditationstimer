---
entity_id: fix-306-tracker-schema
type: bugfix
created: 2026-12-13
status: draft
workflow: fix-306-tracker-schema
issue: 306
---

# Mini-Spec: Karte mit Frage über die Verbindung lieferbar (#306)

## Problem

Im Gerätelauf S14 (2026-12-13, #241) lehnte der Dienst `tracker_create` mit `text`, `answer {type scale, note true}`,
`fulfilled {rule entered}` ab: „Feld answer/fulfilled muss ein Objekt sein“. Ursache (`server/src/mcp.ts`,
`TRACKER_FIELDS`): das Eingabeschema des Werkzeugs deklariert `text`, `answer`, `fulfilled`, `rhythm` nicht; sie laufen
nur über `additionalProperties: {}`, und der claude.ai-Client schickt nicht deklarierte Objektwerte als Text.
Deklarierte Objektfelder (`target`, `sections`, `steps`) kommen richtig an.

Abgleich aller Lieferwerkzeuge gegen `Contracts/schema/delivery-v1.schema.json` (Eigenschaften je Art ohne die vom
Dienst gesetzten `itemId`, `kind`, `revision`): nur `tracker` hat undeklarierte Felder (genau die vier oben).

## Änderung (nur `server/`)

- `server/src/mcp.ts`: `TRACKER_FIELDS` um `text` (Typ string), `answer`, `fulfilled`, `rhythm` (Typ object) ergänzen,
  mit Beschreibung der erlaubten Werte. Typ nur als Angabe im Werkzeugschema (`.meta({type})`); der Wert geht weiter
  unverändert an `validateDelivery`, damit Gründe und Auswege gleich bleiben.
- Neuer Test `server/test/werkzeug-schema-306.test.ts`.

## Scope

Eine Code-Datei (`server/src/mcp.ts`, etwa 10 Zeilen) plus ein Testdatei; keine App, keine Datenbank, kein Vertrag.

## Test Plan

`server/test/werkzeug-schema-306.test.ts` (node --test gegen Wegwerf-Postgres):
1. Werkzeugliste: Typen und Beschreibungen der vier Felder (AC-1), zuerst rot.
2. Abgleich Vertrag ↔ Eingabeschema für alle sechs Lieferwerkzeuge (AC-2), zuerst rot für tracker.
3. Drei Karten aus `Contracts/deliveries/vertrag/` (s6-schlaf-check, zusatz-s9-dehnen-zweimal-die-woche,
   s9-kraft-dreimal-die-woche) über den MCP-Client liefern (AC-3).
4. answer als Text → Ablehnung mit Grund aus validateDelivery (AC-4).
Danach die ganze Server-Suite; Betrieb: Werkzeugliste über die öffentliche Adresse (AC-5).

## Definition of Done

Alle ACs belegt, ganze Server-Suite grün, CI grün, ausgeliefert und im Betrieb aktiv, Ergebnis als Kommentar an #306.

## Acceptance Criteria

- **AC-1:** Die Werkzeugliste zeigt bei `tracker_create` die Felder `text` (type string) sowie `answer`, `fulfilled` und `rhythm` (type object), jeweils mit Beschreibung.
- **AC-2:** Für jedes Lieferwerkzeug (exercise_define, program_create, breath_create, reminder_create, challenge_create, tracker_create) ist jede Eigenschaft seiner Art im Lieferschema des Vertrags (außer itemId, kind, revision) im Eingabeschema deklariert; ein neues Vertragsfeld ohne Deklaration macht den Test rot.
- **AC-3:** Eine Karte mit Frage (Skala mit Notiz und fulfilled entered), eine Notiz-Karte mit rhythm und eine Karte auto mit goal und rhythm werden über den MCP-Client mit Objektwerten angenommen und landen unverändert als Lieferung.
- **AC-4:** Ungültige Werte (z. B. answer als Text) lehnt der Dienst weiterhin mit dem Grund aus validateDelivery ab, nicht mit einem Schemafehler des Werkzeugs.
- **AC-5 (nachgelagert):** Der geänderte Dienst läuft im Betrieb (henemm.com) und zeigt die neuen Felder in der Werkzeugliste; die Lieferprobe einer Karte im Betrieb macht danach der Tech Lead.

## Nicht im Umfang

App-Code, Contracts-Änderungen (Vertrag ist bereits richtig), Gerätelauf.
