---
spec_file: DOCS/specs/infra/dienst-anmeldung-loopback.md
spec_sha256: 3c4ed0fab11b1d9386725683cdf1f57105e6b2a630e0e3d693309a33c9b3beb0
spec_frozen_sha256: ed49084713e9609c819c6279b92b24715c5ae585d1b26d53271aa81ec0aa3499
---

# PO-Briefing: feat-294-anmeldung-loopback

- **Spec:** DOCS/specs/infra/dienst-anmeldung-loopback.md
- **Issue:** #294
- **Erstellt:** 2026-12-12

## Was gebaut wird

Claude Code und Inspector können sich am Dienst anmelden, auch wenn sie einen freien lokalen Port für den Rückweg nutzen.

## Definition of Done

Im Betrieb nimmt der Dienst den Rückweg ohne Konto an (303), lehnt Fremdadressen ab (400), und beide Programme erreichen die Apple-Seite.

## Wie geprüft wird

Automatische Tests und eine Messung im Betrieb belegen Annahme und Ablehnung; die Apple-Anmeldung selbst bleibt bis zum Gerätelauf ungeprüft.

## Kritische Anmerkungen

- Betriebsmessung, Praxisläufe und Doku folgen erst nach der Übernahme; sie halten den Abschluss auf, nicht die Freigabe.
- Claude Code könnte einen anderen Host senden; das zeigt erst der Praxislauf.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
