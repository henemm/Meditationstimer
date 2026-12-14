---
spec_file: DOCS/specs/infra/oauth-ohne-scope.md
spec_sha256: 4304c77d3f3e22c1924abb7dc5d6ecd85004b149ca24a215ec595aeb869f8f1f
spec_frozen_sha256: 8d5f09a5a668114c2643ff6231d768c420ea311620b2e4f7f4d0f04c7c437a8d
---

# PO-Briefing: fix-307-ohne-scope

- **Spec:** DOCS/specs/infra/oauth-ohne-scope.md
- **Issue:** #307
- **Erstellt:** 2026-12-14

## Was gebaut wird

Claude Code und Inspector können sich nach bestätigter Zustimmung am Habits-Dienst anmelden, und jede Ablehnung hinterlässt eine Protokollzeile mit Grund.

## Definition of Done

Der Dienst läuft im Betrieb mit neuem Stand, und Henning meldet sich mit Claude Code an oder sieht einen benannten Ablehnungsgrund.

## Wie geprüft wird

Automatische Tests spielen die Anmeldung ohne Scope und den claude.ai-Weg durch; die echte Anmeldung im Betrieb prüfen sie nicht.

## Kritische Anmerkungen

- Die echte Anmeldung im Betrieb liegt außerhalb des Workflows; erst sie zeigt, ob eine weitere Ursache (etwa Apple-Einrichtung) existiert.
- Meldet sich ein Client per POST ohne Scope an, bleibt er betroffen; dafür wäre ein Folgeticket nötig.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
