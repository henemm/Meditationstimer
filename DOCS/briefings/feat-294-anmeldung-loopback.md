---
spec_file: DOCS/specs/infra/dienst-anmeldung-loopback.md
spec_sha256: 80ef8010cfe40bb4c8087876947f0350be6ba41c38864c70de41efe81068f0a3
spec_frozen_sha256: b323a1fee58ea741c519bec9e621ffca914aeee5056298d577f54f3e36ea82e4
---

# PO-Briefing: feat-294-anmeldung-loopback

- **Spec:** DOCS/specs/infra/dienst-anmeldung-loopback.md
- **Issue:** #294
- **Erstellt:** 2026-12-12

## Was gebaut wird

Claude Code und Inspector können sich am Dienst anmelden, auch wenn sie einen freien lokalen Port für den Rücksprung nutzen.

## Definition of Done

Im Betrieb liefert die Anmeldung mit freiem Port ohne Konto 303, Fremdadressen 400, und Inspector sowie Claude Code erreichen die Apple-Seite.

## Wie geprüft wird

Automatische Tests und eine Messung im Betrieb belegen Annahme und Ablehnung; die Apple-Anmeldung selbst bleibt bis zum Gerätelauf ungeprüft.

## Kritische Anmerkungen

- Die beiden Praxisläufe (Inspector, Claude Code) sind nur manuell belegt; Claude Code könnte einen anderen Host senden.
- Apple-Anmeldung bleibt ungeprüft; der Gerätelauf kann trotz Erfolg hier noch scheitern.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
