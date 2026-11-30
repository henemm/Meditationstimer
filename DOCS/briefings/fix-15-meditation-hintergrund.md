---
spec_file: DOCS/specs/bugfix/fix-15-meditation-hintergrund.md
spec_sha256: 81591689e892d0d221a491b80622e82bbce9be4d04de80eda746a744e139c3fc
spec_frozen_sha256: fb39e69790d29ad39d02242f1c775b720f23dd15ee368357771f66804b1acc4f
---

# PO-Briefing: fix-15-meditation-hintergrund

- **Spec:** DOCS/specs/bugfix/fix-15-meditation-hintergrund.md
- **Issue:** #15
- **Erstellt:** 2026-11-30

## Was gebaut wird

Die Meditation läuft nach Anruf oder Siri weiter, und verwaiste Dynamic-Island-Anzeigen verschwinden beim App-Neustart.

## Definition of Done

Neue Tests für Unterbrechungen und die reparierten Hintergrund-Tests laufen grün, und ein Simulator-Durchlauf zeigt, dass die Zombie-Anzeige nach Neustart weg ist.

## Wie geprüft wird

Automatische Tests prüfen Unterbrechung und Hintergrund-Rückkehr; das Aufräumen prüft nur ein Simulator-Durchlauf, und der ursprüngliche Fehler bleibt unbewiesen.

## Kritische Anmerkungen

- Der gemeldete Fehler wurde nie reproduziert; die Absicherung stützt sich auf Vermutungen (von dir entschieden).
- Ein Zombie bei bloßer Rückkehr ohne Neustart wird nicht abgeräumt (von dir entschieden).

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
