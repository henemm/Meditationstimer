# Adversary Dialog — fix-306-tracker-schema
Spec: docs/specs/fast/fix-306-tracker-schema.md

## Checkliste
- [x] AC-1 PROVEN
- [x] AC-2 PROVEN
- [x] AC-3 PROVEN
- [x] AC-4 PROVEN
- [ ] **AC-5 (nachgelagert):** Dienst im Betrieb, neue Felder in der Werkzeugliste über habits.henemm.com — NACHGELAGERT

## Dialog

### Runde 1
**Adversary:** Test-Datei 6/6 gruen, typecheck sauber, ganze Server-Suite 1598 bestanden, 0 fehlgeschlagen, 0 uebersprungen. Aenderung nur in server/ (git diff: eine Datei, 6 Zeilen; Rest untracked: Spec, Briefing, Test).
Gelieferte Werkzeugliste (eigene Probe): text type string, answer/fulfilled/rhythm type object, je mit description; additionalProperties {} bleibt.
Mutation: Zeile rhythm in mcp.ts entfernt -> AC-1 und AC-2 rot (Meldung tracker_create.rhythm fehlt); danach wiederhergestellt, Diff wieder 6 Zeilen.
**Implementierer:** entfaellt (nur Spec und Code geprueft).

### Runde 2
**Adversary:** Fehlerpfade per eigener Probe: fulfilled als Text, rhythm als Text, text als Objekt, answer null -> jeweils isError, Meldung "falschen Typ ... Ausweg" aus validateDelivery, kein Schemafehler des Werkzeugs (Typ steht nur in .meta, nicht als Zod-Validierung, da z.unknown()). AC-4-Test prueft nur answer; die Probe deckt fulfilled/rhythm ab. AC-2 deckt alle sechs Werkzeuge ueber TOOLS ab und liest die Vertragsdatei live.
Schwaeche (niedrig): AC-3 nutzt als "Notiz-Karte mit rhythm" die Karte scale+note+rhythm; reines {type:"note"} wird in AC-3 nicht geliefert. AC-2 prueft nur Namen, nicht Typ/Beschreibung anderer Werkzeuge.
**Implementierer:** entfaellt.

Confirmation:
AC: AC-1
Code reference: server/src/mcp.ts:118
Evidence: text string, answer/fulfilled/rhythm object in TRACKER_FIELDS (Zeilen 119-121) mit description; Test AC-1 gruen, rot bei Mutation.
Status: CONFIRMED

Confirmation:
AC: AC-2
Code reference: server/src/mcp.ts:64
Evidence: Hilfsfunktion typed; Test AC-2 vergleicht alle sechs Werkzeuge gegen delivery-v1.schema.json, wurde bei entferntem rhythm rot.
Status: CONFIRMED

Confirmation:
AC: AC-3
Code reference: server/src/mcp.ts:119
Evidence: Drei Vertragskarten (scale+note+entered; scale+note+rhythm; auto+goal+rhythm) angenommen, unveraendert gespeichert.
Status: CONFIRMED

Confirmation:
AC: AC-4
Code reference: server/src/mcp.ts:120
Evidence: z.unknown() mit nur .meta(type): Textwerte erreichen validateDelivery; Ablehnung mit "Ausweg", ohne Input validation error; nichts gespeichert.
Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Tests: 1598 bestanden, 0 fehlgeschlagen, 0 uebersprungen; AC-5 nach Auslieferung.

## Geprüfte Dateien

- sha256:411bfcabb45e59abd9226f90665eda64aee00f2f2643801d7ca86cc930c1bfa7  server/src/mcp.ts

## Prüfbasis

- base: 88bf1275d85f2bef34013644b08ebf96a22ffde2
- blob:94729213fb04667e4db196f08033034a64e321a3  server/src/mcp.ts
- fp:2a58b7493ddb495ad4a80b84c1bee09c63223c93523ac55ccae98effa7cda06d  server/src/mcp.ts

## Geprüfte Dateien

- sha256:411bfcabb45e59abd9226f90665eda64aee00f2f2643801d7ca86cc930c1bfa7  server/src/mcp.ts

## Prüfbasis

- base: 88bf1275d85f2bef34013644b08ebf96a22ffde2
- blob:94729213fb04667e4db196f08033034a64e321a3  server/src/mcp.ts
- fp:2a58b7493ddb495ad4a80b84c1bee09c63223c93523ac55ccae98effa7cda06d  server/src/mcp.ts

## Geprüfte Dateien

- sha256:411bfcabb45e59abd9226f90665eda64aee00f2f2643801d7ca86cc930c1bfa7  server/src/mcp.ts

## Prüfbasis

- base: 88bf1275d85f2bef34013644b08ebf96a22ffde2
- blob:94729213fb04667e4db196f08033034a64e321a3  server/src/mcp.ts
- fp:2a58b7493ddb495ad4a80b84c1bee09c63223c93523ac55ccae98effa7cda06d  server/src/mcp.ts

## Geprüfte Dateien

- sha256:411bfcabb45e59abd9226f90665eda64aee00f2f2643801d7ca86cc930c1bfa7  server/src/mcp.ts

## Prüfbasis

- base: 88bf1275d85f2bef34013644b08ebf96a22ffde2
- blob:94729213fb04667e4db196f08033034a64e321a3  server/src/mcp.ts
- fp:2a58b7493ddb495ad4a80b84c1bee09c63223c93523ac55ccae98effa7cda06d  server/src/mcp.ts

## Geprüfte Dateien

- sha256:411bfcabb45e59abd9226f90665eda64aee00f2f2643801d7ca86cc930c1bfa7  server/src/mcp.ts

## Prüfbasis

- base: 88bf1275d85f2bef34013644b08ebf96a22ffde2
- blob:94729213fb04667e4db196f08033034a64e321a3  server/src/mcp.ts
- fp:2a58b7493ddb495ad4a80b84c1bee09c63223c93523ac55ccae98effa7cda06d  server/src/mcp.ts
