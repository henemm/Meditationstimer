# Adversary Dialog — docs-335-datenschutztext
Spec: DOCS/specs/fast/docs-335-datenschutztext.md
Datum: 2026-12-20

## Checkliste
- [x] **AC-1:** Given der Entwurf, When man ihn mit dem Code vergleicht, Then nennt er, was ohne und was mit Anmeldung geschieht: Inhalt der Abschrift samt Serien und Summen aus Health-Minuten, Zweck, Lesen durch Claude (Anthropic), Speicherort, Dauer, Löschen und Kontakt, und jede Aussage zum Dienst steht mit Codestelle in `belege.md`.
- [x] **AC-2:** Given beide Sprachfassungen, When man sie nebeneinander liest, Then haben sie dieselben Abschnitte und Aussagen, und die Knöpfe heißen wie in der App („Verbindung trennen“ / “Disconnect”, „Abmelden“ / “Sign out”).
- [x] **AC-3:** Given der fertige Entwurf, When Henning ihn per AskUserQuestion ausdrücklich freigibt, Then stehen Freigabe mit Datum und der volle Wortlaut im Issue, und vorher ist nichts veröffentlicht.
- [x] **AC-4:** Given die Freigabe, When beide Seiten live sind, Then ist ihr Text gleich dem freigegebenen Entwurf (Vergleich der Live-Seiten als Beleg), und die bisherige Adresse funktioniert weiter.
- [x] **AC-5:** Given der Vertrag mit Hetzner vom 22.11.2026, When sein Geltungsbereich diese App nicht nennt, Then liegt Henning der Wortlaut einer Ergänzung vor, und seine Entscheidung steht im Issue.
- [x] **AC-6:** Given Apples Regeln 5.1.2 und 5.1.3 und die HealthKit-Doku, When Henning über die Health-Werte entscheidet, Then steht die Entscheidung im Issue, und nötige App-Änderungen (Health-Werte, Hinweis vor der Anmeldung, Link zur Erklärung in der App) haben nach seinem Ja eigene Issues vor #329.

## Dialog

### Runde 1
**Adversary:** Je Kriterium Beleg gesucht: Entwürfe gegen App- und Dienst-Code (App-Code stichprobenartig), Deutsch gegen Englisch, Entwurf gegen Live-Seiten, Betriebsaussagen gegen henemm-infra. Live-Lauf selbst gefahren: 117 OK, 0 FAIL. Alle sechs Kriterien erfüllt.
**Implementierer:** Keine Antwort nötig.

### Runde 2
**Adversary:** Die drei berichtigten Sätze sind gedeckt: Protokollformat „combined“ enthält die App- oder Browserkennung; die Löschregel zählt ab dem jüngsten Stand; der Widerruf bei Apple ist nur ein Versuch, das Konto wird gelöscht. Offen: Frist des Fehlerprotokolls, Inhalt der Dienst-Protokolle, Standortbeleg des Sicherungsrechners, Reihenfolge der Folge-Issues.
**Implementierer:** Fehlerprotokoll: dieselbe Regel `*.log`, 14 Tage, live gelesen. Dienst: nur feste Ereignistexte ohne personenbezogene Angaben, alle Aufrufe gelesen und live ausgezählt. Folge-Issues: #329 ist in GitHub von #337 und #338 blockiert.

## Befunde (alle niedrig, keiner blockiert)
- F001 LOW anti_pattern: Fehlerprotokoll und Dienst-Protokolle nicht belegt. Nach der Prüfung geklärt, zwei Zeilen in belege.md ergänzt.
Code reference: server/src/main.ts:40
- F002 LOW edge_case: Standort des Sicherungsrechners nur durch den freigegebenen Wortlaut belegt, offen vermerkt.
Code reference: DOCS/artifacts/docs-335-datenschutztext/belege.md:1
- F003 LOW ambiguity: Reihenfolge vor #329 vom Prüfer nicht gelesen. Nach der Prüfung in GitHub bestätigt.
Code reference: DOCS/specs/fast/docs-335-datenschutztext.md:40

## Bestaetigungen
Confirmation: AC-1
Code reference: DOCS/artifacts/docs-335-datenschutztext/belege.md:1
Evidence: Entwurf Abschnitte 3 und 4 nennen alle Pflichtpunkte; jede Dienstaussage hat eine Belegzeile; Betriebsaussagen gegen henemm-infra gelesen.
Status: CONFIRMED

Confirmation: AC-2
Code reference: DOCS/artifacts/docs-335-datenschutztext/entwurf-en.md:69
Evidence: Gleicher Aufbau beider Fassungen; Knopfnamen wie in ClaudeSettingsView.swift.
Status: CONFIRMED

Confirmation: AC-3
Code reference: DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md:1
Evidence: Freigaben im Issue vom 2026-12-19 und 2026-12-20, jeweils vor der Veröffentlichung.
Status: CONFIRMED

Confirmation: AC-4
Code reference: Tests/release/test-335-datenschutztext.sh:1
Evidence: Live-Vergleich 117 OK, 0 FAIL; Gegenprobe mit geändertem Datum rot; alte Adresse 200.
Status: CONFIRMED

Confirmation: AC-5
Code reference: DOCS/artifacts/docs-335-datenschutztext/vertrag-hetzner.md:1
Evidence: Wortlaut liegt vor, Entscheidung „Ja, ergänzen“ im Issue.
Status: CONFIRMED

Confirmation: AC-6
Code reference: DOCS/artifacts/docs-335-datenschutztext/belege.md:1
Evidence: Entscheidung „Aus App-Tagebuch rechnen“ im Issue; #337 und #338 offen, #329 ist von beiden blockiert.
Status: CONFIRMED

## Verdict

**VERIFIED**
