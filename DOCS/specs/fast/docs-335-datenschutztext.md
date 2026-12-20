---
entity_id: docs-335-datenschutztext
type: feature
created: 2026-12-19
status: draft
workflow: docs-335-datenschutztext
issue: 335
---

# Mini-Spec: Datenschutztext für die Claude-Verbindung, Deutsch und Englisch (#335)

## Problem

Die öffentliche Datenschutzseite (Stand 6.10.2025, nur Deutsch, alter App-Name) sagt, alle Daten blieben auf dem Gerät.
Wer sich für die Claude-Verbindung anmeldet, schickt aber eine Abschrift an unseren Dienst, und Claude (Anthropic) liest sie.

**Ziel-Einordnung:** kein Baustein, kein App-Code. Von Claude lieferbar: entfällt (Rechtstext).

## Lösung

1. Entwurf `DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md` und `entwurf-en.md`, Aufbau und Ton wie Loose Ends
   (henemm/loose-ends#625). Jede Aussage zum Dienst hat eine Zeile in `belege.md` (Aussage, Codestelle).
2. Der Text beschreibt, was die App **heute** tut, auch dass Serien und Minutensummen aus Einträgen stammen, die die App selbst
   in Apple Health geschrieben hat. Ändert eine spätere Fassung das, folgt ein Nachtrag mit neuer Freigabe.
3. Henning entscheidet per AskUserQuestion: Wortlaut, Umgang mit den Health-Werten, Ergänzung des Hetzner-Vertrags.
   Die Auto-Freigabe dieser Spec ersetzt keine dieser Entscheidungen.
4. Erst danach auf der Website: `/privacy-policy/` (Deutsch, bestehende Adresse bleibt) und `/privacy-policy-en/` (Englisch, neu),
   jede Seite mit Verweis auf die andere.

**Alternative:** Werte aus Health schon im Text weglassen und erst nach einem App-Umbau veröffentlichen. Verworfen, weil die falsche
Aussage „alles bleibt auf dem Gerät“ so lange öffentlich bliebe. Frühere Entscheidungen (ADR) kippen in keinem Fall.

## Acceptance Criteria

- **AC-1:** Given der Entwurf, When man ihn mit dem Code vergleicht, Then nennt er, was ohne und was mit Anmeldung geschieht: Inhalt der Abschrift samt Serien und Summen aus Health-Minuten, Zweck, Lesen durch Claude (Anthropic), Speicherort, Dauer, Löschen und Kontakt, und jede Aussage zum Dienst steht mit Codestelle in `belege.md`.
- **AC-2:** Given beide Sprachfassungen, When man sie nebeneinander liest, Then haben sie dieselben Abschnitte und Aussagen, und die Knöpfe heißen wie in der App („Verbindung trennen“ / “Disconnect”, „Abmelden“ / “Sign out”).
- **AC-3:** Given der fertige Entwurf, When Henning ihn per AskUserQuestion ausdrücklich freigibt, Then stehen Freigabe mit Datum und der volle Wortlaut im Issue, und vorher ist nichts veröffentlicht.
- **AC-4:** Given die Freigabe, When beide Seiten live sind, Then ist ihr Text gleich dem freigegebenen Entwurf (Vergleich der Live-Seiten als Beleg), und die bisherige Adresse funktioniert weiter.
- **AC-5:** Given der Vertrag mit Hetzner vom 22.11.2026, When sein Geltungsbereich diese App nicht nennt, Then liegt Henning der Wortlaut einer Ergänzung vor, und seine Entscheidung steht im Issue.
- **AC-6:** Given Apples Regeln 5.1.2 und 5.1.3 und die HealthKit-Doku, When Henning über die Health-Werte entscheidet, Then steht die Entscheidung im Issue, und nötige App-Änderungen (Health-Werte, Hinweis vor der Anmeldung, Link zur Erklärung in der App) haben nach seinem Ja eigene Issues vor #329.

## Scope

- Neu hier: beide Entwürfe, `belege.md`, `vertrag-hetzner.md` (Vorschlag der Ergänzung), `Tests/release/test-335-datenschutztext.sh`.
- Website (`henemm/henemm-website`): `content/privacy-policy/_index.md` ersetzen, `content/privacy-policy-en/_index.md` neu.
- Nicht dabei: App-Code, Dienst, App-Store-Angaben (#329), Abschluss bei Hetzner ohne Hennings Ja.

## Was darf sich nicht ändern

- Kein App-Code, kein Dienst-Code, keine anderen Website-Seiten.
- Keine Zusage im Text, die der Code nicht hält; insbesondere keine Einwilligung behaupten, die die App nicht einholt.

## Test Plan

1. `Tests/release/test-335-datenschutztext.sh` zuerst rot (Prüfung gegen die heutige Live-Seite), nach der Veröffentlichung grün.
2. Beide Live-Seiten im Browser öffnen, je ein Bild; Wortlaut gegen den Entwurf vergleichen.

## Definition of Done

- Alle sechs Kriterien belegt, Hennings Entscheidungen mit Datum und Wortlaut im Issue, beide Seiten live.

## Inline-Test

- [ ] `Tests/release/test-335-datenschutztext.sh`: Pflichtaussagen und gleiche Abschnitte in beiden Entwürfen; mit `DATENSCHUTZ_LIVE=1` Vergleich der Live-Seiten mit dem Entwurf.
