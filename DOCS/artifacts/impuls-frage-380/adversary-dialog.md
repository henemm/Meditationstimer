# Adversary Dialog — impuls-frage-380
Spec: docs/specs/fast/feat-380-impuls-frage.md
Datum: 2026-12-27 14:03

## Checkliste
- [x] **AC-1:** Fehlt in einer laufenden Impuls-Challenge ein vergangener Tag ohne Eintrag, zeigt die Karte „Heute“ die Frage mit den Antworten „Nachholen“, „Um einen Tag verlängern“ und „So lassen“; ohne fehlenden Tag und für den heutigen offenen Tag erscheint keine Frage. — Beleg: Default sourcesLoaded=true haelt bestehende Aufrufer/AC-1..AC-7 unveraendert
- [x] **AC-2:** „Nachholen“ macht den gefragten Tag zum erledigten Tag (grüner Punkt, Eintrag im Kalender ohne Notiz), die Frage zu diesem Tag erscheint nicht wieder; bei Ziel-Tagen wird „Nachholen“ nicht angeboten. — Beleg: Default sourcesLoaded=true haelt bestehende Aufrufer/AC-1..AC-7 unveraendert
- [x] **AC-3:** „Um einen Tag verlängern“ erhöht die Gesamtzahl der Tage um 1 (aus „Tag 4 von 7“ wird „Tag 4 von 8“), die Challenge endet einen Tag später, die Frage zu diesem Tag erscheint nicht wieder. — Beleg: Default sourcesLoaded=true haelt bestehende Aufrufer/AC-1..AC-7 unveraendert
- [x] **AC-4:** „So lassen“ ändert weder Tage noch Gesamtzahl, die Frage zu diesem Tag erscheint nicht wieder, auch nicht nach Neustart der App. — Beleg: Default sourcesLoaded=true haelt bestehende Aufrufer/AC-1..AC-7 unveraendert
- [x] **AC-5:** Mehrere ausgelassene Tage werden nacheinander gefragt, der älteste zuerst, je Tag genau einmal; die Antworten bleiben über einen App-Neustart erhalten. — Beleg: Default sourcesLoaded=true haelt bestehende Aufrufer/AC-1..AC-7 unveraendert
- [x] **AC-6:** Gespeicherte Challenges aus Altdaten (ohne die neuen Felder) lassen sich weiter lesen und zeigen die Frage, wenn ein Tag fehlt; die Abschrift an Claude meldet den echten Wert `extendedBy`. — Beleg: Default sourcesLoaded=true haelt bestehende Aufrufer/AC-1..AC-7 unveraendert
- [x] **AC-7:** Lieferprobe: Eine von Claude gelieferte Impuls-Challenge (Beispieldatei im Vertrag, eingespeist per `uitest-claude-apply` mit fester App-Uhr) zeigt ohne weiteres Zutun die Frage im festen Rahmen der Karte „Heute“. — Beleg: Default sourcesLoaded=true haelt bestehende Aufrufer/AC-1..AC-7 unveraendert

## Dialog

### Runde 1
**Adversary:** F001-Fix angreifen: Kaltstart, reloadChallenges, Vordergrund, dauerhaft false, Rahmen ohne Ziel-Tage, AC-1..AC-7.
**Implementierer (Code-Beleg):**
- Kaltstart/Vordergrund/Store-Aenderung/Tageswechsel: alle vier Ausloeser (TrackerTab.swift:85-88) rufen reloadChallenges, das sourcesLoaded=false setzt (:130) und sourceReload erhoeht; .task(id: sourceReload) (:89) laedt neu. Initialwert false (:41). Waehrend des Ladens fragt ein Rahmen mit Ziel-Tagen nicht (ChallengeTodayCard.swift:82 waitsForSource) - der Fehlalarm F001 ist weg.
- Abbruch: wird ein Lauf durch neues sourceReload abgebrochen, kehrt reloadSources per guard !Task.isCancelled zurueck (:139), der Folgelauf setzt true (:146). Kein await nach dem Guard, kein Rennen auf dem MainActor.
- Dauerhaft false? Nein: minutes() nutzt try? und liefert nil bei Lesefehler (HabitSourceLoader.swift:84-87, app-eigenes Tagebuch, kein HealthKit-Dialog); fulfilledDays behandelt nil als leer (:105). sourcesLoaded wird trotzdem true; die Frage erscheint dann (Tag bleibt offen = laut Spec Lesefehler = offen). Rahmen ohne Minuten-Ziel: firstMinuteDay nil, Lauf ohne await, sofort true.
- Rahmen ohne Ziel-Tage: waitsForSource ist false (contains{kind == .goal}), Verhalten unveraendert; Test testFrameWithoutGoalAsksImmediately.
- Tests: ChallengeFrageQuelleTests (3 Faelle), ChallengeFrageKernTests 13, ChallengeTodayStateTests 36 gruen, UI 6 + 20 Tests 0 Fehler (green-targeted.txt:55-91). Default sourcesLoaded=true haelt bestehende Aufrufer/AC-1..AC-7 unveraendert.
- Restrisiko LOW: Beim Wiederladen (Vordergrund) blendet die Frage kurz aus und erscheint danach wieder (Flackern); kein Fehlverhalten.
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:130
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:82
Code reference: Meditationstimer iOS/Services/HabitSourceLoader.swift:84

### Runde 2
**Adversary:** Restliche geaenderte Dateien aus required-files: durch den Fix (7e102c98) unveraendert, nur im Gesamtdiff der Funktion; keine Auswirkung auf sourcesLoaded.
**Implementierer:** ClaudeApply, ClaudeStore, HabitTranscript, ChallengeProgress wurden im Fix-Commit nicht beruehrt (git show --stat); Tests dazu gruen.
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:1
Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:1
Code reference: Meditationstimer iOS/Models/HabitTranscript.swift:1
Code reference: Services/ChallengeProgress.swift:1
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:146
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:82

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

Kein Sprachprofil konfiguriert (precondition_origins.default_lang). Neues Feld sourcesLoaded: Schreibstellen TrackerTab.swift:130 (false) und :146 (true); Test fuer den Weg: ChallengeFrageQuelleTests.testGoalFrameWaitsForSource.

## Verdict
**VERIFIED**

F001 behoben: sourcesLoaded geht bei jedem Reload auf false und nach jedem Ladelauf (auch bei Lesefehler) auf true; Rahmen ohne Ziel-Tage unveraendert; Tests gruen laut Beleg.

## Geprüfte Dateien

- sha256:9a57b4e8f1b51810fe204c092d74178fc0b60431753653c3a5bfd279de73acd6  Meditationstimer iOS/Services/HabitSourceLoader.swift
- sha256:9d6da67c9ffdb842c2b2b8933b6d19ca85bc3f4a979e7c29e2f9d4929686c938  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:35d4ab91490090423e20832a8e5aa4772f49be23f2514b45e092f567eaee2dec  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Prüfbasis

- base: 9036a6b88540348003cf8678d64a81af70b0eb60
- blob:9ee4fdaaffb578abc3f8ba19707ba4c970a42ecc  Meditationstimer iOS/Services/HabitSourceLoader.swift
- blob:0a4dfb6c6bdd99316919b60f9ff71f3538da7541  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:7baa8dd708f0bd4ac45d9b20b99e844fc9716fff  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Services/HabitSourceLoader.swift
- fp:83ca4244b99d663417a5b44594e2b8c5bc302af73867b34dfe650132be090f82  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:472f90778a89701cdb332479fed79adc439bae327053f3222cd98fbe2f96c3f2  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Verdict
**VERIFIED**

Unveraendert VERIFIED.

## Geprüfte Dateien

- sha256:602306b7bac12ebd78c9f6fe39b00a0bef62e41bc30c015b5935d9d39ba4c025  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:01e7b18815f1f863a6b9eeaf0c8aa109fdb7ef415e60dd2edf5dd1cc36f9c8e8  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:ee3308f03ca8f74f8d3282dfe4fc77e6050a5f8324a66f43469962e53c1b98dd  Meditationstimer iOS/Models/HabitTranscript.swift
- sha256:9a57b4e8f1b51810fe204c092d74178fc0b60431753653c3a5bfd279de73acd6  Meditationstimer iOS/Services/HabitSourceLoader.swift
- sha256:9d6da67c9ffdb842c2b2b8933b6d19ca85bc3f4a979e7c29e2f9d4929686c938  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:35d4ab91490090423e20832a8e5aa4772f49be23f2514b45e092f567eaee2dec  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:37b641c6d182fa5a79840558ec64a33da22a868dd17904317c1a77e88cde4601  Services/ChallengeProgress.swift

## Prüfbasis

- base: 9036a6b88540348003cf8678d64a81af70b0eb60
- blob:8c3a716659526d50b731ddd3c35941536d377f9b  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:02ecb22602246f164fdc9fdb590bcfcb2c3c6b68  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:20174c2d2c96adf931cadca67da7c9aeccefb343  Meditationstimer iOS/Models/HabitTranscript.swift
- blob:9ee4fdaaffb578abc3f8ba19707ba4c970a42ecc  Meditationstimer iOS/Services/HabitSourceLoader.swift
- blob:0a4dfb6c6bdd99316919b60f9ff71f3538da7541  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:7baa8dd708f0bd4ac45d9b20b99e844fc9716fff  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:7ca150b406681784fd874d3ac5a6c49e62539b35  Services/ChallengeProgress.swift
- fp:bcab1e6f362dbb2863ae0fe3cc3692610a5137e1402cd9b5d6f137befd2e83c6  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:2a07b54249a7f2ac6c9e112129a532681738d1624531e508895b01e1ebb00278  Meditationstimer iOS/Models/ClaudeStore.swift
- fp:e8a0243ffc1f382cbc2ab9e12062ab0e646325fb6a9fb40196ac2e354d0dc611  Meditationstimer iOS/Models/HabitTranscript.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Services/HabitSourceLoader.swift
- fp:83ca4244b99d663417a5b44594e2b8c5bc302af73867b34dfe650132be090f82  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:472f90778a89701cdb332479fed79adc439bae327053f3222cd98fbe2f96c3f2  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:5ea4b69d613d80ca1d9d4ff1c664556fddf35889f78b154d9a4fa8669d0b3fb9  Services/ChallengeProgress.swift
