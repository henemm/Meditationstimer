---
entity_id: feat-336-datenschutz-manifest
type: feature
created: 2026-12-20
updated: 2026-12-20
status: draft
workflow: feat-336-datenschutz-manifest
issue: 336
epic: 326
---

# Mini-Spec: Datenschutz-Manifest und neue Testfassung zum Einreichen (#336)

Teil von #326, Voraussetzung für #329. Von Claude lieferbar: nein (Angaben an Apple, kein neuer Inhalt).

- [ ] Approved

## Für den PO

Die App erklärt Apple künftig in einer mitgelieferten Datei, welche Daten sie an unseren Dienst überträgt. In der App
ändert sich nichts Sichtbares. Danach geht eine neue Testfassung zu TestFlight, und die am 2026-12-20 freigegebenen
Absätze zur Zustimmung (#338) gehen auf der Website online. Eingereicht wird hier nichts; das ist #329 und braucht
Hennings ausdrückliches Ja.

## Problem

Es gibt kein `PrivacyInfo.xcprivacy`. Die App nutzt UserDefaults, wofür Apple einen Grund verlangt, und überträgt nach
der Anmeldung Daten, die der Dienst speichert. Für die Store-Angaben fehlt eine Vorlage, die zum Datenschutztext passt.

## Entscheidungen

1. **Maßstab ist Apples Definition von „collect“:** vom Gerät übertragen und länger gespeichert als für die Antwort
   nötig. Daten, die nur manche nach Anmeldung senden, sind anzugeben; Daten nur auf dem Gerät nicht
   (https://developer.apple.com/app-store/app-privacy-details/).
2. **Angaben der App**, alle mit der Person verknüpft, kein Tracking, einziger Zweck „App Functionality“:

   | Apples Datentyp | Was es hier ist | Beleg (Code / Datenschutztext Abschnitt 4) |
   |---|---|---|
   | User ID | Kennung, die Apple für das Konto vergibt | `ServiceClient.signIn`, `accounts` / Anmeldung |
   | Device ID | zufällige Kennung der Installation | Kopfzeile `X-Device` / Kennung dieser Installation |
   | Health | NoAlc, Gewohnheiten, Antworten, soweit sie etwas über die Gesundheit sagen | `HabitTranscript` / Angaben zu deiner Gesundheit |
   | Fitness | Workout-Einheiten, Bewertung, Serien | `TranscriptBuilder` (history, streaks) / Deine Einheiten, Deine Serien |
   | Other User Content | Notizen, eigene Übungen, Programme, Erinnerungen, Wünsche | `TranscriptBuilder`, `ReminderTranscript`, `wishes` / Die Abschrift, Lieferungen und Wünsche |
   | Other Diagnostic Data | Server-Protokoll mit IP-Adresse und App-Version, 14 Tage | Webserver / Server-Protokolle |

   Health ist anzugeben, obwohl keine Werte aus Apple Health übertragen werden: Apples Definition umfasst auch
   „any other user provided health or medical data“. Für IP-Adressen verlangt Apple den Typ nach ihrer Verwendung, hier
   Fehlersuche und Missbrauchsabwehr. Name und E-Mail fragt die App nicht ab (`requestedScopes = []`).
3. **Begründungspflichtige Schnittstellen:** nur UserDefaults, Grund `CA92.1` (nur eigene Daten der App), in App und
   Watch. Im Widget keine. Andere Schnittstellen aus Apples Liste hat die Suche im Code nicht gefunden.
4. **Drei Dateien**, je eine im Ordner von App, Widget und Watch; Widget und Watch geben keine gesammelten Daten an, weil
   sie nichts an den Dienst senden. Die Watch-App gehört laut Projektdatei zu einem getrennten Behälter und liegt
   vermutlich nicht im hochgeladenen Archiv. Ihr Manifest kommt trotzdem dazu, damit es nicht fehlt, wenn sie ausgeliefert
   wird. Das Archiv zeigt, ob sie dabei ist; das Ergebnis kommt als Feststellung ins Issue und an #329, ein Umbau
   gehört nicht hierher.
5. **Build-Nummer 8**, weil 7 am 2026-12-18 hochgeladen wurde (#332). Version bleibt 3.2.1.
6. **Vorlage für den Store** als versionierte Datei `DOCS/store/datenschutzangaben.md`; eingetragen wird sie erst mit #329.

**Alternative:** Health und Diagnose weglassen wie Loose Ends (nur User ID, Device ID, Other User Content). Verworfen:
Der eigene Datenschutztext nennt Gesundheitsangaben und Server-Protokolle ausdrücklich, die Store-Angaben widersprächen
ihm. Keine ADR betroffen (ADR 0002 regelt Inhalte).

## Scope

Kein Swift-Code, keine neue Berechtigung, kein AppStorage-Schlüssel, keine Abhängigkeit, kein neuer Text in der App.

- Neu: drei `PrivacyInfo.xcprivacy`, `Scripts/pruefe-datenschutz-archiv.sh`, `DOCS/store/datenschutzangaben.md`,
  `Tests/release/test-336-datenschutz-manifest.sh`
- Geändert: `Scripts/testflight-upload.sh`, `project.pbxproj` (nur Build-Nummer), `Tests/release/test-testflight-config.sh`,
  `CLAUDE.md` (Abschnitt Dev-Tools)
- Anderes Repo: `henemm/henemm-website`, zwei Absätze je Sprache aus den Entwürfen

## Acceptance Criteria

- **AC-1:** Given die drei Manifeste / When die Release-Prüfung sie liest / Then sind sie gültig, nennen kein Tracking, die App genau die sechs Datentypen aus der Tabelle (verknüpft, Zweck App Functionality) und App und Watch für UserDefaults den Grund CA92.1.
- **AC-2:** Given der Quelltext von App, Widget und Watch / When die Release-Prüfung ihn nach Schnittstellen aus Apples Liste durchsucht / Then hat jede gefundene im Manifest ihres Ziels einen Grund, und ein Manifest nennt keine, die der Code nicht benutzt.
- **AC-3:** Given ein fertiges Archiv / When `Scripts/testflight-upload.sh` es vor dem Hochladen prüft / Then bricht es ab, wenn in der App, im Widget oder in einer enthaltenen Watch-App das Manifest fehlt oder vom Quellstand abweicht; mit nachgebauten Archiven für beide Fälle getestet.
- **AC-4:** Given die Build-Nummer 8 und `HHClaudeEnabled = true` / When der Bau archiviert und hochgeladen wird / Then meldet das Werkzeug den Upload von 3.2.1 (8) als erfolgreich, und der Beleg (Manifeste im Archiv, Schalter an, Watch-App enthalten ja oder nein) steht im Issue.
- **AC-5:** Given die Vorlage für die Store-Angaben / When die Release-Prüfung sie mit dem Manifest der App vergleicht / Then nennt sie genau dieselben Datentypen mit denselben Angaben zu Verknüpfung, Tracking und Zweck, und je Datentyp den passenden Absatz, der im Datenschutztext wörtlich als Überschrift vorkommt.
- **AC-6:** Given der erfolgreiche Upload / When die freigegebenen Absätze „Deine Zustimmung“ und „Zustimmung widerrufen“ online gestellt sind / Then besteht `DATENSCHUTZ_LIVE=1 Tests/release/test-335-datenschutztext.sh` für beide Sprachen; vor dem Upload ändert sich die Website nicht.

## Was darf sich nicht ändern

- Verhalten, Texte und übertragene Daten der App; Wortlaut des Datenschutztexts außer den zwei freigegebenen Absätzen.
- Keine Einreichung bei Apple, keine Eingaben in App Store Connect, nichts auf Hennings Geräten.

## Test Plan

1. `Tests/release/test-336-datenschutz-manifest.sh` zuerst rot, dann grün (AC-1, AC-2, AC-3, AC-5).
2. `Tests/release/test-testflight-config.sh` mit Build-Nummer 8 und Aufruf der Archivprüfung (AC-3, AC-4).
3. Bau für den Simulator, App starten und Manifeste im Bündel nachsehen; danach das echte Archiv (AC-4).
4. Live-Vergleich der Website nach dem Veröffentlichen (AC-6).

## Definition of Done

- [ ] Alle Prüfungen oben grün, Ausgabe nennt die Zahl der ausgeführten Prüfungen
- [ ] Testfassung 3.2.1 (8) hochgeladen, Beleg im Issue
- [ ] Beide Absätze auf der Website online und verglichen
- [ ] Vorlage für die Store-Angaben und Feststellung zur Watch-App an #329 gemeldet
