---
spec_file: DOCS/specs/features/feature-210-loeschen-beenden.md
spec_sha256: ecc9db6ed15fe5cb59aea88875ddc5a081c996ea895cd951132b662ab6bb3655
spec_frozen_sha256: 27543900f8269c75a480a2318aaec77eef3cea96446d34fee0e26fa9fc2a8578
---

# PO-Briefing: feat-210-loeschen

- **Spec:** DOCS/specs/features/feature-210-loeschen-beenden.md
- **Issue:** #210
- **Erstellt:** 2026-12-05

## Was gebaut wird

Von Claude lieferbar: ja – Henning beendet gelieferte Challenges in der App, Löschen fragt nach, Mitgeliefertes bleibt.

## Definition of Done

Eine gelieferte Challenge lässt sich beenden, verschwindet aus „Heute“ auch nach Neustart, Kalendertage bleiben; Löschen fragt nach, Mitgeliefertes hat keinen Löschen-Knopf.

## Wie geprüft wird

Automatische Tests prüfen Beenden samt Neustart, Rückfragen, Wortlaut und Mitgeliefertes; nicht geprüft wird das Verhalten auf Hennings Geräten.

## Kritische Anmerkungen

- Liefert Claude dieselbe Challenge nach dem Beenden erneut, erscheint sie wieder; bewusst kein Schutz dagegen, per Test festgehalten.
- Issue nennt „Box 4-4-4-4“; mitgeliefert heißt die Übung „Box Breathing“, Erkennung per Kennung – inhaltlich dieselbe.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
