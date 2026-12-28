# Adversary Dialog — feat-191-mantra
Spec: docs/specs/fast/feat-191-mantra.md
Datum: 2026-12-28 10:47

## Checkliste
- [x] **AC-1:** Given das Eingabefeld der offenen Meditation / When es leer ist / Then zeigt es „Satz oder Mantra hinzufügen“ (aus `UITestCatalog`), und ein eingetippter Text von 400 Zeichen wird auf 300 Zeichen gekürzt; das Feld zeigt bis zu 6 Zeilen. — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [x] **AC-2:** Given ein Satz von 300 Zeichen / When die Meditation läuft (Phase 1) und danach der Ausklang (Phase 2) / Then trägt `meditation.runIntro` in beiden Phasen den vollen Satz, ist sichtbar, und der Knopf „Beenden“ bleibt antippbar; im Ausklang steht zusätzlich die Zeile „Ausklang“ (`meditation.runPhase`). — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [x] **AC-3:** Given Sätze mit 2, 50 und 200 Zeichen / When `IntroText.size(for:)` sie einstuft / Then ergibt das groß, normal und klein; Grenzen genau bei 20 und 80 Zeichen. — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [x] **AC-4:** Given eine offene Meditation ohne Satz / When sie läuft / Then zeigt die Karte wie heute den Titel der Phase und kein `meditation.runIntro`. — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [x] **AC-5:** Given eine offene Meditation, die länger als 5 s lief / When sie endet (natürlich oder mit „Beenden“) / Then erscheint das Blatt `meditation.topic.sheet` mit „Welches Thema hatte diese Meditation?“; nach Eingabe „Dankbarkeit“ und „Speichern“ steht in der letzten Tagebuch-Sitzung (`kind=meditation`) `note=Dankbarkeit`. — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [x] **AC-6:** Given das Themenblatt / When „Überspringen“ getippt wird oder leer gespeichert wird / Then schließt es, und die Sitzung hat keine Notiz; Given eine Meditation unter 5 s / When sie mit „Beenden“ endet / Then erscheint kein Blatt. — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [x] **AC-7:** Given eine Meditation mit Thema „Dankbarkeit“ / When die Tagesansicht dieses Tages geöffnet wird / Then steht „Dankbarkeit“ in der Zeile dieser Meditation; Workouts und Meditationen ohne Thema zeigen keine zweite Zeile. — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [x] **AC-8:** Given Tagebuch-Einträge Meditation mit Notiz, Meditation ohne Notiz und Workout mit Bewertung / When `TranscriptBuilder` die Abschrift baut / Then hat nur die erste Meditation `topic`, kein Workout und keine Atemübung trägt `topic`, und die Abschrift besteht die Prüfung gegen `transcript-v2.schema.json`. — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [x] **AC-9:** Given eine Abschrift mit `topic` an einer Meditation / When der Server sie annimmt und den Verlauf liefert / Then steht `topic` in der Sitzung im Verlauf; `topic` an einem Workout oder über 200 Zeichen wird mit Schemafehler abgelehnt (Server-Tests). — Beleg: Prüfer: Läufe Unit (IntroTextTests
- [ ] **AC-10 (nachgelagert):** Given der neue Server-Stand / When er im Betrieb ausgerollt ist / Then antwortet `GET /health` und eine Abschrift mit `topic` wird angenommen (Beleg per `workflow.py nachweis`). — NACHGELAGERT

## Dialog

### Runde 1
Prüfer: Läufe Unit (IntroTextTests, SessionDiaryTests, TranscriptBuilderTests) 84 Test-cases passed, 0 failed; UI MantraThemaUITests 10 von 10 passed mit UITEST_NO_RETRY=1; Server npm test mit Wegwerf-Postgres 1789 pass, 0 fail (inkl. topic-191.test.ts); Scripts/test-vertrag.sh 8 Checks passed.
Code reference: Meditationstimer iOS/Models/IntroText.swift:17 — size(for:) trennt bei 20 und 80 Zeichen (AC-3 belegt, Test testSizeBoundariesAt20And80), clamped kürzt auf 300 (AC-1).
Code reference: Meditationstimer iOS/Models/SessionDiary.swift:94 — setTopic nur für kind meditation, cleanNote macht Umbrüche zu Leerzeichen, trimmt, 200 Zeichen, leer entfernt (AC-5, AC-6).
Code reference: Meditationstimer iOS/Models/TranscriptBuilder.swift:243 — topic nur bei kind meditation ohne Bewertung; Workout und Atemübung tragen kein topic (AC-8), Steuerzeichen entfernt durch clean.
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:546 — Tagebuch-Sitzung nur bei ran größer 5 s, setzt topicSessionId; Beenden und natürliches Ende laufen beide durch endSession; Wegwischen setzt nur nil ohne Speichern (AC-5, AC-6); RunCard zeigt runIntro in Phase 1 und 2 (Zeile 672, AC-2).
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:194 — Zuordnung über Startzeit mit höchstens 2 s Abweichung, nur Meditation (AC-7).
Code reference: server/src/transcripts.ts:12 — HistorySession.topic additiv (AC-9, Server-Tests topic-191 grün: Annahme, Workout abgelehnt, 201 abgelehnt, 200 erlaubt, leer abgelehnt).
Code reference: server/src/history.ts:60 — topic wird im Verlauf weitergegeben.

### Runde 2
Prüfer: gezielter Bruchversuch. Zwei Meditationen am Tag werden über first mit höchstens 2 s Abweichung getrennt; Atemübungen (ebenfalls Health-Typ mindfulness) fallen über kind meditation heraus. Bestehende Beispiele ohne topic bleiben gültig (Serversuite 1789 grün). Die Umfeld-Änderungen release-test-lauf.sh (Zählung auch klein ok/fail) und oauth-provider.test.ts (Stunden statt Tage) sind harmlos. AC-10: nichts in server/ verhindert das Ausrollen, topic ist additiv; nachgelagert.
Restrisiko LOW, kein Spec-Verstoß: bei eingeschalteter Einstellung Meditation als Yoga-Workout loggen (MeditationTab.swift:553) ist der Health-Typ nicht mindfulness; dort zeigt die Tagesansicht das Thema nicht (guard in DayDetailSheet.swift:194). Die Spec fordert die Tagesansicht nur für den Standardfall.
Ergebnis: kein Bruch gefunden.

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

Vorbedingungen der Prüfung stammen aus eigenen Läufen: Tagebuch im Test über enable-testing/uitest-reset-store (UserDefaults leer), Server-Tests gegen eigenes Wegwerf-Postgres, Spec-Zitate aus docs/specs/fast/feat-191-mantra.md. Keine Annahmen aus Entwicklerberichten.

## Verdict
**VERIFIED**

Alle AC-1 bis AC-9 durch Läufe belegt (Unit 84 passed, UI 10/10, Server 1789 pass, Vertrag 8 Checks), AC-10 nachgelagert. Kein Bruch gefunden; Restrisiko LOW: Thema fehlt in der Tagesansicht, wenn Meditation als Yoga-Workout geloggt wird.

## Geprüfte Dateien

- sha256:23b32b65ffdc7cfd1158818c1c9b1b13d64b485f89f23ae461be038a80b43026  Meditationstimer iOS/Models/IntroText.swift
- sha256:937f8498c5558d7582ef5ab68a94ca13ef4d12163dc9edde0b30f5f10d909ec7  Meditationstimer iOS/Models/SessionDiary.swift
- sha256:425d995f160845449596339c08b3f43001109d3e0a8400bdbfb07e2f9ee3c9b4  Meditationstimer iOS/Models/TranscriptBuilder.swift
- sha256:b3a50704844b075b8297f464e4780717c65c0ed4a9b9452ffacba909ea6a0e7f  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:74afc5430994e22c1f3e58d3e3952ade5d150b3f117e50bd9e7e94eb4870eb78  Meditationstimer iOS/Views/DayDetailSheet.swift
- sha256:6ad50a4f70528a5f837eb0e0e673096ab3cc29c1998650a2830dd1dab939a7d4  server/src/history.ts
- sha256:18869e0384c9c65202e76fe3f1ef0df02ae4442da94bb27cf5c0cb8ab860f937  server/src/transcripts.ts

## Prüfbasis

- base: f0b5310ee7f488411cce93ffc9dd4c6d9d89ab3a
- blob:69c68487a2cdea010cfeb3649960d61d081ed79e  Meditationstimer iOS/Models/IntroText.swift
- blob:59794ac856b2bceb358702ebd580e4efe8ced679  Meditationstimer iOS/Models/SessionDiary.swift
- blob:9dfeab0c9fbb4ef2adf04c3b5aeb8a009dc3479b  Meditationstimer iOS/Models/TranscriptBuilder.swift
- blob:05c8d0f669a039f6194d1d6438c85a332b8652f1  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:9d3b3adcc7bdf09999e4cb6bf13fd213e8e71789  Meditationstimer iOS/Views/DayDetailSheet.swift
- blob:fd7a7f9dc6336e290d54cf3a02e34f4f633461e7  server/src/history.ts
- blob:470fbe1f06317c16001557bd673aed10c1dc9ebc  server/src/transcripts.ts
- fp:4eceea9a68034db0a5ed103003ed0ce464890678740424ea94950eb51f5969ed  Meditationstimer iOS/Models/IntroText.swift
- fp:4ba5a533c18720d70b3a6b11db5d5c82028ed8c37ff1c9b02a0ee88201de685e  Meditationstimer iOS/Models/SessionDiary.swift
- fp:d737f30f45d3dd2d876af08f96763c8a599c3b72d931dbed9e126ddc9684cd8d  Meditationstimer iOS/Models/TranscriptBuilder.swift
- fp:554ef097ee346739ac620653fb1cbf7dca0ce8b308d85fc6ae98a7c4f2aee630  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:b106d8d6cc9939fe115de0a2012101e7dc2353bf0aca2fa968adfb28adce29b4  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:c5d535d0ea3642bafd73500e97c10bebe3ba97a7092ba5454d3e98c7bca26848  server/src/history.ts
- fp:835067752cff3d63edfdb3ea265f717919e8997036b4c8b7ddf764295520d928  server/src/transcripts.ts
