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

## Geprüfte Dateien

- sha256:71123b09fabf359823a7220cc28d75224a30c4194b18c882277d8e6fff94c676  DOCS/artifacts/docs-335-datenschutztext/belege.md
- sha256:59358a617f74d71f83f2806ccd18b711dcbc23adccb6f2a41603ddfe08c6964b  DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md
- sha256:d48b606698d9448a47b62f7e0f207a459a15635de72006b5b9834a73b80b7faf  DOCS/artifacts/docs-335-datenschutztext/entwurf-en.md
- sha256:64e2c5eaab1a003530cba4038c0bc6c681edecb2778d6fc8c0eeb25926399d3f  DOCS/artifacts/docs-335-datenschutztext/vertrag-hetzner.md
- sha256:a51271e6e83707043b17e4968e6b339b83ff997ad40c376e120ef7eca1c71d07  DOCS/specs/fast/docs-335-datenschutztext.md
- sha256:56450e3e0b49588a921a94e4f8e2bed0b3b7040dadb5eb9592efdfdf10d6904d  Tests/release/test-335-datenschutztext.sh
- sha256:a5c8f077a59ec4daff8cbc1b7d60c312c50a1e783330dbe193f130c45dff5f68  server/src/main.ts

## Prüfbasis

- base: 8a4d3f832ed17a34a77113b90612c01dc1aab5b1
- blob:de1cf7df95254f81afe6fc2a3d16b0e93ad86654  DOCS/artifacts/docs-335-datenschutztext/belege.md
- blob:f13da3224e72da91dcf8287848a68f1af2a6fc60  DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md
- blob:687f395402c353082165d875f5fffadd0152b6ce  DOCS/artifacts/docs-335-datenschutztext/entwurf-en.md
- blob:67f4c3847e6390765e1fbb6d3c9d63330803ed0e  DOCS/artifacts/docs-335-datenschutztext/vertrag-hetzner.md
- blob:75655a025a3ed1b4b9cdd083b6ae0752e2e77c12  DOCS/specs/fast/docs-335-datenschutztext.md
- blob:7f95111e7a7dfdb1919c8f4dabfebc96a37061af  Tests/release/test-335-datenschutztext.sh
- blob:af22d3527e7a30e9b093bcfddc168d24c2554d1e  server/src/main.ts
- fp:3bbcc6d5f19fdab94a547f936754517f8c530aa07efc19c2309955b8c08d7bec  DOCS/artifacts/docs-335-datenschutztext/belege.md
- fp:34fff232e2446a7c8cd18c72c99014d52cb486a368d6269fe1fa495c92840258  DOCS/artifacts/docs-335-datenschutztext/entwurf-de.md
- fp:ca437e631ab8143c03e77119ff92b73a4043d16f02a1b198621e4fdff689a3f3  DOCS/artifacts/docs-335-datenschutztext/entwurf-en.md
- fp:89ae90a2a6d303cc93b611cc17ee7a63c1f8dea6b7758515b96d6f8c700b5c6e  DOCS/artifacts/docs-335-datenschutztext/vertrag-hetzner.md
- fp:a43007f2cf04ed4e64cb2294f9c93ce6965d48a371dc96af635cd4d42757d73c  DOCS/specs/fast/docs-335-datenschutztext.md
- fp:3ec8d3b9393a005ba0eba4bc05bfe3c0f639de7638ef4ad255864df7b8e59500  Tests/release/test-335-datenschutztext.sh
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  server/src/main.ts
