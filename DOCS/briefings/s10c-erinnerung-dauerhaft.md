---
spec_file: DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md
spec_sha256: e0a76041171592a3f45f95941aa8c7cdcbb4d06407216bcaf18a879e2f67de83
spec_frozen_sha256: 8453a0860ee1dcb153dd3d095ae319acb4229f5b6b4614b8fb9b3bbff489b34e
---

# PO-Briefing: s10c-erinnerung-dauerhaft

- **Spec:** DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md
- **Issue:** #243
- **Erstellt:** 2026-12-08

## Was gebaut wird

Von Claude lieferbar: ja. Erinnerungen bleiben nach „erledigt“ für mehrere Folgewochen geplant, nicht nur für eine.

## Definition of Done

Nach „heute erledigt“ sind für den Wochentag mehrere Wochen Erinnerungen angemeldet, heute entfällt, die Grenze von 64 wird nie überschritten, der Vertrag beschreibt es.

## Wie geprüft wird

Rechen- und Simulator-Tests lesen die angemeldeten Erinnerungen; ob Mitteilungen auf dem Gerät wirklich erscheinen, zeigt erst der spätere Gerätetest.

## Kritische Anmerkungen

- „Dauerhaft“ ist begrenzt: höchstens 52 Wochen, bei sechs täglichen Erinnerungen nur etwa 4 Wochen, danach hilft nur App-Öffnen.
- Verhalten von iOS bei Überschreitung der Grenze ist ungeklärt; Prüfung erst im Gerätetest (#241).

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
