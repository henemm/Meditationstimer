# Adversary Dialog — bug-14-zombie-deeplink
Spec: DOCS/specs/fast/bug-14-zombie-deeplink.md
Datum: 2026-12-27 13:05

## Checkliste
- [x] **AC-1:** Programm starten, mindestens 5 s trainieren, App in den Hintergrund, Link `henemm-lht://start?tab=atem&preset=Box%20Breathing` öffnen, zurück auf den Workout-Reiter: Die Trainingskarte (`workout.training.close`) ist weg und `workout.idleTimer` meldet `off` (UI-Test, vorher rot). — Beleg: Code reference
- [x] **AC-2:** Derselbe Ablauf schreibt die Einheit weiter ins Tagebuch bzw. nach Health wie ein manuelles Beenden; nur Bewertungsblatt und Speicherhinweis entfallen (Quelltext-Prüfung im Unit-Test: `onDisappear` nutzt `presentable: false`, `.task` prüft `sessionEnded`). — Beleg: Code reference
- [x] **AC-3:** Die bestehenden Abläufe aus #36 bleiben grün: Abbruch im Startvorlauf und Reiterwechsel im Training nach 2 s (`WorkoutAufraeumenUITests`), sowie manuelles Schließen mit Bewertungsblatt (`SessionFeedbackUITests`). — Beleg: Code reference

## Dialog

### Runde 1
**Adversary:** AC-1: Beweis, dass der Link-Ablauf vorher rot und nachher gruen ist; Angriff: Hintergrund-Guard (isInBackground) koennte onDisappear verschlucken, .task koennte neu starten.
**Implementierer:** red-output.txt: testDeepLinkImHintergrundRaeumtAuf failed (66 s) mit "haelt die App den Bildschirm weiter wach" ohne Codeaenderung; green-targeted.txt: derselbe Test passed (50.9 s). Test wartet 5 s Training (> 3 s meetsMinimum), 2 s nach Rueckkehr, dann idleTimer=off und Karte weg. Der Fix setzt .task-Guard (guard !sessionEnded) und onDisappear mit presentable:false, close() folgt in endSession.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:660
**Adversary:** AC-2: Tagebuch/Health weiter? Angriffe: Doppelaufruf, WorkoutSaveCheck-Fehlerpfad, Health-Fehler.
**Implementierer:** endSession schreibt SessionDiary vor logSession, unabhaengig vom Health-Ergebnis (Zeile ~914). Doppelaufruf: sessionEnded wird vor jedem await gesetzt (906), zweiter Aufruf kehrt zurueck. logSession(presentable:false) ruft WorkoutSessionLog.write und updateStreaks weiter; bei Fehlschlag (WorkoutSaveCheck.failed) gibt es false zurueck -> close() statt Hinweis; im catch-Zweig ebenso. Nur Blatt und Hinweis entfallen. Aufrufer 607/642/685 nutzen die Vorgabe presentable:true, unveraendert. Quelltest-Pruefungen (3 Tests) gruen, rot vorher.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:922

### Runde 2
**Adversary:** AC-3 und Restrisiken: close() bei presentable false; Neustart bei erneutem Erscheinen vor Ende; manuelles Beenden mit Blatt; Reiterwechsel waehrend Blatt.
**Implementierer:** green-targeted.txt: WorkoutAufraeumenUITests 3/3 (Startvorlauf-Abbruch, Reiterwechsel 2 s, neuer Link-Test) und SessionFeedbackUITests 4/4 gruen, Gesamt Executed 10, 0 Failures. Manuelles Schliessen (642) laeuft mit presentable:true, Blatt erscheint (SessionFeedback gruen). .task-Neustart vor Ende ist nicht moeglich, da onDisappear die Sitzung beendet; nach Ende bricht .task ab. Reiterwechsel waehrend sichtbarem Blatt: sessionEnded schon gesetzt, onDisappear no-op (unveraendertes Verhalten). Schwaechen (LOW): Quelltext-Tests sind reine String-Pruefungen; Tagebucheintrag nach Link wird nicht verhaltensmaessig geprueft (AC-2 nur per Quelltext, wie die Spec es vorsieht). Kein Bruch.
Code reference: LeanHealthTimerUITests/WorkoutAufraeumenUITests.swift:86
Code reference: LeanHealthTimerTests/WorkoutAbbauQuelltextTests.swift:33

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict
**VERIFIED**

Alle drei Punkte belegt: rot->gruen fuer AC-1, Speichern bleibt (AC-2), Bestandstests 7/7 gruen (AC-3). Nur LOW-Hinweis zu string-basierten Quelltext-Tests.

## Geprüfte Dateien

- sha256:f3c79d9c2fae32d1eced620b70f772280d9988231d31b7e0d809414578419dea  LeanHealthTimerTests/WorkoutAbbauQuelltextTests.swift
- sha256:4ba60fe432df3a63d4edfd4571557389a5da4b540b827d1996c4bf6bb89739ee  LeanHealthTimerUITests/WorkoutAufraeumenUITests.swift
- sha256:04ccd1361521ff18299febbc825cca2da0f969f1504490c6d863127a1f956a83  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Prüfbasis

- base: e2457ae060842aaffa02c571a13397fc766b5c3d
- blob:27a281bb40960ee131ca6d8463d29e2952ce1a3e  LeanHealthTimerTests/WorkoutAbbauQuelltextTests.swift
- blob:74a7dd405920280c10cdcfb2828f7b43c3209ae0  LeanHealthTimerUITests/WorkoutAufraeumenUITests.swift
- blob:37e8e4086cc507f9d064dee86ad3d507018960c2  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:708e4da2c31211d3e997ed9d8914268a761254a41e3f651085c18477b8b6e12f  LeanHealthTimerTests/WorkoutAbbauQuelltextTests.swift
- fp:52cddfd3fa81cd8cba4e42586f38682f92611e3d73829ee6ab74c35bdb328270  LeanHealthTimerUITests/WorkoutAufraeumenUITests.swift
- fp:cd718f0efe461108648795ba19f9ac7acf55cdc77a8b99835c5fd51275e677ca  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
