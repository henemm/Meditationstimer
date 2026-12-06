# Adversary Dialog — feat-212-meditation-satz
Spec: DOCS/specs/features/feature-212-meditation-satz.md
Datum: 2026-12-06 15:25

## Checkliste
- [x] **Input:** `breath_create` mit `sections` (Stille und/oder Atem), je Abschnitt optional `text`; im Stille-Abschnitt optional `bell.soft`; bzw. in der App eine Lieferung `kind: breath` mit diesen Feldern. Beleg: ClaudeDelivery.swift:271/289/306, index.ts:215-250, mcp.ts:83; Prüfer 861/861, Dienst 918/918.
- [x] **Output:** gespeicherte Atem-Vorlage (`AtemView.Preset`, `atemPresets`) mit `text`/`bellSoft` je Abschnitt; im Abspieler steht der Satz des laufenden Abschnitts unter dem Ring (`atem.session.sectionText`), beim Abschnittswechsel wird er ersetzt; leise Glocken klingen mit reduzierter Lautstärke; ohne Satz entfällt die Anzeige ersatzlos. Beleg: ClaudeApply.swift:229, AtemView.swift:783-789 (sectionText), MeditationSatzUITests testMuskelentspannungWechseltSatzNachFuenfSekunden passed, testMeditationOhneTextHatKeineSatzAnzeige passed.
- [x] **Side effects:** keine neuen Berechtigungen, keine Info.plist-/Entitlement-Änderung, keine neuen `@AppStorage`-Schlüssel, keine SwiftData-Migration. `atemPresets` bekommt nur optionale Felder; alte Einträge bleiben lesbar. Keine neuen Audiodateien. Watch, Widget, Live Activity unverändert (keine Abhängigkeit von `BreathSection`/`FlowSpec`). Beleg: nur optionale Felder (AtemView.swift:178-180), keine neuen Strings/Assets; Unit testAlteVorlageOhneTextUnveraendert passed (test-adversary-unit.txt).
- [x] **AC-1 (Lieferprobe, erster roter Test):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = `Contracts/deliveries/valid/breath-koerperreise-am-abend.json` WHEN der UI-Test die Meditation in der Liste startet, ohne etwas einzustellen THEN zeigt der Abspieler den Satz des ersten Abschnitts (Wert gleich `sections[0].text` der Datei) in `atem.session.sectionText`, die Restzeit in `atem.session.remaining` zwischen 1:00 und 1:30, und die Abschnittszeile `atem.session.sectionLabel` zeigt Abschnitt 1 von 8; nach „Beenden“ ist die Liste wieder sichtbar. Geprüft wird nur der erste 90-s-Abschnitt. Heute rot: der Leser verwirft die Lieferung. Beleg: MeditationSatzUITests testLieferprobeKoerperreiseZeigtSatzUnterDemRing passed (test-bestand-ui-MeditationSatzUITests.txt).
- [x] **AC-2 (Wechsel des Satzes):** GIVEN `breath-muskelentspannung.json` (Abschnitte à 5 s und 20 s) WHEN der UI-Test startet und wartet THEN ersetzt der Satz des zweiten Abschnitts nach etwa 5 s den des ersten (Vergleich mit `sections[0].text` und `sections[1].text` der Datei, Frist 5 s + 15 s) und die Abschnittszeile zählt auf Abschnitt 2 von 12; nach weiteren etwa 20 s ersetzt der Satz des dritten Abschnitts (`sections[2].text`) den des zweiten (Abschnitt 3 von 12). Beleg: MeditationSatzUITests testMuskelentspannungWechseltSatzNachFuenfSekunden passed.
- [x] **AC-3 (Ablauf, Glocke je Abschnitt, Unit):** GIVEN die Vorlage aus `breath-koerperreise-am-abend.json` WHEN `FlowSpec(preset)` gebildet wird THEN hat der Ablauf 8 Stille-Stücke zu je 90 s (Summe 720 s), vor jedem eine Glocke (8 Glocken, alle als „leise“ gekennzeichnet bzw. mit `bellSoft`) und keinen Schlussgong; die Reihenfolge der Sätze entspricht der Datei. Beleg: MeditationSatzFlowTests testKoerperreiseAchtStueckeUndAchtLeiseGlocken und testKeinSchlussgongBeiEndGongFalse passed (test-adversary-unit.txt); FlowSpec.swift:90.
- [x] **AC-4 (Ohne Satz unverändert, Bestand):** GIVEN eine Meditation ohne `text` (z. B. `breath-zazen-25.json`, `breath-stille-kurz.json`) und bestehende Atemübungen WHEN sie gestartet werden THEN existiert `atem.session.sectionText` nicht, Restzeit, Abschnittszeile, Glockenpunkte und Zeiten sind wie in S4 bzw. S2; ein in `atemPresets` gespeichertes Altformat ohne `text`/`bellSoft` wird unverändert gelesen. Bestehende Suiten bleiben grün: `MeditationLieferungUITests`, `AtemSectionsUITests`, `AtemKreisUITests`, `AtemLieferungUITests`, `IntervalBellsUITests`, `BackgroundMeditationUITests`, `IntroTextUITests`, `MeditationStilleFlowTests`, `ClaudeDeliveryDecodingTests`, `FlowSpecBridgeTests`. Beleg: Bestandssuiten MeditationLieferung 5/5, AtemSections 13/14 (eine wacklige Altprobe beim 2. Versuch grün, F001), AtemKreis 6/6, AtemLieferung 6/6, IntervalBells 9/9, BackgroundMeditation 5/5, IntroText 9/9 (test-bestand-ui-*.txt); Unit 974 passed, 0 failed.
- [x] **AC-5 (leise Glocke, Unit):** GIVEN eine leise und eine normale Glocke WHEN die Lautstärke für das Abspielen berechnet wird THEN ist der Faktor der leisen Glocke kleiner als der der normalen und größer als 0 (Sollwert nach A2: 0,35 × `AudioTestMode.volumeFactor()`); beide spielen den Klang `takt`. „Leise“ wird nicht im UI-Test geprüft (nicht hörbar prüfbar). Beleg: Unit testLeiseGlockeHatKleinerenLautstaerkefaktor passed; AtemView.swift:315, 606, 999.
- [x] **AC-6 (Raster, App-Leser und Prüfer):** GIVEN die vier gültigen Beispiele (Körperreise 8, Metta 4, Muskelentspannung 12, Leitsatz 3 Abschnitte) WHEN Prüfer und App-Leser sie lesen THEN bestehen alle; `text` in Atem- und Stille-Abschnitt wird übernommen; Dauer und Zahl der Abschnitte entsprechen der Datei. GIVEN dieselbe App-Fassung WHEN der UI-Test „Metta“ und „Leitsatz für den Tag“ einspeist und startet THEN zeigt `atem.session.sectionText` jeweils genau `sections[0].text` der Datei (Muskelentspannung siehe AC-2). Beleg: MeditationSatzUITests testMettaUndLeitsatzZeigenErstenSatz passed; Unit ClaudeMeditationSatzTests passed; Prüfer-Beispiele valid/ (861/861).
- [x] **AC-7 (Dienst, K1):** GIVEN das `input` von `s5-koerperreise-am-abend.json` WHEN ein Test in `server/test/` es an `breath_create` gibt THEN nimmt das Werkzeug es an (`state: waiting`, Umschlag `/2`), und der gespeicherte Eintrag gleicht `valid/breath-koerperreise-am-abend.json` (ohne Kennungen, Zeitstempel). GIVEN 31 Abschnitte oder `text` über 300 Zeichen oder `text` nur aus Leerzeichen WHEN sie an `breath_create` gehen THEN antwortet der Dienst mit `isError` (Code `TEXT_TOO_LONG` bzw. `TEXT_EMPTY` für den Satz), Feldpfad, Meldung und „Ausweg:“, nichts wird gespeichert. Dieselbe Datei `valid/breath-koerperreise-am-abend.json` liest ein Unit-Test der App ohne Fehler (AC-6). Die Werkzeugbeschreibung nennt nicht mehr „bis zu fünf Abschnitten“. Beleg: server/test meditation-satz (Dienst 918/918); mcp.ts:83 ohne „fünf Abschnitten“.
- [x] **AC-8 (Grenzen, Prüfer):** GIVEN die Grenzwerte WHEN der Prüfer sie liest THEN gilt: `text` mit 1 und 300 Zeichen gültig, leer und 301 ungültig; 30 Abschnitte gültig (innerhalb Gesamtzeit), 31 ungültig; Gesamtzeit 3600 s gültig, 3601 ungültig; `soft` Wahrheitswert gültig, anderer Typ ungültig; `bell.soft` im Atem-Abschnitt ungültig. Beleg: Prüfer-Grenzwerttests (861/861), index.ts:215-250, messages.ts:145, invalid/breath-text-301, -empty, -soft-not-bool, -sections-31.
- [x] **AC-9 (Bestand G8 und Abschluss):** GIVEN die offene Meditation WHEN der Einstiegstext eingegeben wird THEN gilt weiter die Grenze von 140 Zeichen (`IntroText.maxLength`), es gibt kein neues Eingabefeld, und der Editor für Atemübungen bleibt bei höchstens 5 Abschnitten. `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` grün; Unit-Suite und UI-Tests dieses Schritts grün, jedes Protokoll mit `Executed N tests`, N ≥ 1; höchstens 250 Zeilen App-Code (Tests, `Contracts/`, `server/` zählen nicht). Beleg: IntroTextUITests 9/9, AtemSectionsUITests test_AC10/test_AC12_163 (Editor 5), Scripts/test-vertrag.sh 8 passed, Unit 974 passed, ca. 79 Zeilen App-Code.
- [x] **AC-10 (Löschen, K2):** GIVEN „Körperreise am Abend“ ist geliefert WHEN der UI-Test sie über das Menü „…“ der Zeile mit „Löschen“ entfernt (Weg aus S3, #210) THEN ist sie aus der Liste „Meditationen“ verschwunden. Test `MeditationSatzUITests/testKoerperreiseLaesstSichLoeschen` (Knopf über Kennung bzw. Lokalisierung, nicht über festen deutschen Text). Beleg: MeditationSatzUITests testKoerperreiseLaesstSichLoeschen passed.

## Dialog

### Runde 1
**Adversary:** Code gelesen, Suiten selbst gelaufen. Belege je Datei:

Code reference: Contracts/validator/src/index.ts:215 — `sectionTextCheck = single(300)`, `MAX_SECTIONS = 30` (Z. 216); `text` in checkBreathSection und checkSilenceSection, `soft` in `bellKeys` (Z. 250); `bell` im Atem-Abschnitt weiter über SILENCE_ONLY verboten.
Code reference: Contracts/validator/src/messages.ts:145 — `sectionsCount(path, count, max)` meldet „erlaubt sind 1 bis 30“, Ausweg „Kürze die Folge oder fasse Abschnitte zusammen.“ (AC-8, Spec-Wortlaut).
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:271 — `(1...30).contains(list.count)`; `readSectionText` Z. 306 (<= 300, nicht leer); `text` in „untilTap“ bleibt abgelehnt (`o.count == 1`, Z. 281); `bell` im Atem-Abschnitt fällt durch die Schlüsselmenge (Z. 295).
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:229 — `text: $0.text, bellSoft: $0.bellSoft ? true : nil` wird in `BreathSection` übernommen.
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:90 — alle Glocken eines Abschnitts (Anfang und Intervall) tragen `soft`, AC-3.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:606 — leise Glocke am Start (`gong.play(named: "takt", soft: step.soft == true)`); Z. 999 beim Wechsel/Intervall; `GongPlayer.volume(soft:)` Z. 315 = 0,35 × Testfaktor; Satz unter dem Ring Z. 783–789 (`atem.session.sectionText`); `withSections` Z. 122 speichert Abschnitte mit Satz/leiser Glocke als Folge; Alt-Daten lesbar (nur optionale Felder).
Code reference: server/src/mcp.ts:83 — Werkzeugbeschreibung nennt `text`, `soft`, „1 bis 30 Abschnitte“; „bis zu fünf Abschnitten“ ist weg (grep ohne Treffer).

Eigene Läufe (Worktree-Stand): Prüfer `npm test` 861/861; Dienst `test:local` 918/918; `Scripts/test-vertrag.sh` „Checks: 8 passed“; Unit-Suite 974 „Test case … passed“, 0 failed (davon 12 aus MeditationSatzFlowTests/ClaudeMeditationSatzTests). UI: MeditationLieferung 5/5, AtemSections 13 passed + 1 failed (siehe F001), AtemKreis 6/6, AtemLieferung 6/6, IntervalBells 9/9, BackgroundMeditation 5/5, IntroText 9/9, MeditationSatz 5/5 (jeweils `** TEST SUCCEEDED **`, Protokolle `test-bestand-ui-<Klasse>.txt`).

Befunde:
- F001 LOW/edge_case — AtemSectionsUITests.test_AC16_163_letzterAbschnittOhneEntfernen schlug im ersten Versuch fehl (AtemSectionsUITests.swift:408, `editButton(belowTitleAt:)` nil) und war im Wiederholungsversuch grün (97 s). Der Test legt eine eigene Vorlage ohne `text` im Editor an; kein Bezug zu S5-Code, bekannte wacklige Knopfsuche (#163). Kein Beleg für Regression.
- F002 LOW/spec_violation (Doku) — Spec Z. 148 verlangt `text`/`soft` in `DOCS/vertrag/felder.json` „auf heute lieferbar“. Die Datei kennt nur `status` neu/bestand, die S4-Felder stehen ebenfalls auf „neu“; `lieferformat.md` führt „heute lieferbar: ja“ (Z. 47). Keine Änderung nötig; Spezifikationstext ungenau.
- F003 LOW/edge_case — Zeichenzählung: Prüfer zählt Codepoints, App `String.count` (Grapheme). Die App ist nie strenger als der Prüfer (Grapheme ≤ Codepoints), also lehnt sie nichts ab, was der Prüfer annimmt; umgekehrt (Emoji-Folge mit > 300 Codepoints, ≤ 300 Graphemen) nimmt nur die App an, Prüfer weist es ab. Keine Lücke in Gefahrrichtung. Prüfer ist einzeilig (keine Zeilenumbrüche), App akzeptiert Zeilenumbrüche – ebenfalls unkritisch.
- F004 LOW/edge_case — Eine geliefert Meditation nur aus Atem-Abschnitten mit `text` (ohne Stille) öffnet den normalen Editor (`draft.hasSilence` entscheidet, AtemView.swift:1113); der Editor kopiert `text` beim „＋ Abschnitt“ mit und kann ihn nicht bearbeiten, speichert ihn aber unverändert. Kein Datenverlust, Satz bleibt. Spec fordert Editor-Grenze 5 (bleibt, Z. 1248/1261). Nicht belegt als Fehler.
- F005 LOW — langer Satz (300 Zeichen) hat `minimumScaleFactor(0.6)` aber kein `lineLimit`; Überlauf auf kleinen Geräten nicht per Screenshot geprüft (UNKLAR, kein Beweis).

**Implementierer:** (nicht beteiligt, Prüfer liest nur Spec und Code)

### Runde 2
**Adversary:** Gegenprobe der Risikopunkte: (a) Altbestand — `BreathSection.text`/`bellSoft` sind optionale Felder mit Default nil, Codable liest alte JSON ohne sie (Unit `testAlteVorlageOhneTextUnveraendert` grün); (b) `bell.soft` im Atem-Abschnitt verboten — Prüfer: SILENCE_ONLY (index.ts:219ff), App: Schlüsselmenge (ClaudeDelivery.swift:295), Schema: `soft` nur in `silenceSection`; (c) `text` in „Halten bis Tippen“ verboten — App `o.count == 1`, Prüfer/Schema unbekanntes Feld, Beispiel `invalid/breath-text-in-untiltap.json` vorhanden; (d) Leise Glocke an allen drei Abspielstellen: Start (AtemView.swift:606), Wechsel/Intervall (Z. 999), beide über `FlowStep.soft`; MeditationTab.swift:464 (`takt` der offenen Meditation) bleibt bewusst normal; (e) App-Codezeilen: 4 Dateien, ca. 79 Zeilen ± (Limit 250). Die in Runde 1 genannten Befunde ändern sich nicht; keiner ist ein Beleg für ein falsches Verhalten.
**Implementierer:** (nicht beteiligt)

## Herkunft der Vorbedingungen

Keine Vorbedingung aus fremder Quelle: Beispiele stammen aus `Contracts/deliveries/valid/` (vier neue Dateien im Stand), Unit/UI-Läufe laufen gegen den Worktree-Stand.

## Verdict

**VERIFIED**

Begründung: Alle 13 Punkte belegt (siehe Checkliste), alle Bestandssuiten grün; offene Punkte F001 bis F005 sind niedrig und kein Nachweis eines Fehlers.

## Geprüfte Dateien

- sha256:3dd37d5110366db34c81d4a06d265e74a778922f44047ded988822cc95da99cc  Contracts/validator/src/index.ts
- sha256:a3432e0f1a301b909b85ceb6ed20faacf09ea68b6df137dbd63f0e9547a8dc4e  Contracts/validator/src/messages.ts
- sha256:60bdd7860def143ad3b7cd04273456b3bbe8773a2fe44b00e41d40c1ed9c5871  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:f4350045a1b94ff1cbdec14240496dba5daa5f43c0627b9a07df040445e21472  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:780db5295d77342f5916560078fcff70303be4e231dc5864de64e91c126e234b  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:d3218a7745cfb72272727ccf8f3df803caa0025251704fde0b3625f914ec9a82  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:324da44904fa857c208a6845794a6aea8dd029f906873036dc8dbc59243a6436  server/src/mcp.ts

## Prüfbasis

- base: 1a1678c5f47161dd7758b64589329333f1ea67c5
- blob:d78c61a1bc8ca03a577f70e30cfbcc1b73245a25  Contracts/validator/src/index.ts
- blob:374100d9cea13f1add6c26a1a6ed8b7f5dc3899c  Contracts/validator/src/messages.ts
- blob:051aeabc28c91c2acd0e52aca783da39ee346e71  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:de7ba1c6efb673c0f05ccc46292253746b665fc5  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:81a81fd00271e29b36731a938237248c34909935  Meditationstimer iOS/Models/FlowSpec.swift
- blob:dd251a17c5c84dc771e65a174bb8aad108ca6655  Meditationstimer iOS/Tabs/AtemView.swift
- blob:9e8a1837824eac03f5e0a7d8587375a0d05dba23  server/src/mcp.ts
- fp:d9305f896197342b0a8e50f6ab5f9ada51d49af1cf76df841da0d6559e12aad1  Contracts/validator/src/index.ts
- fp:9f93718c9a02f23978973f86e109ab842e796887128ced507b99a39ed44425b3  Contracts/validator/src/messages.ts
- fp:e2d9464d3ffeaaf4418f76927d8585c4b8bb6367c8f51e4032326ef62de5e2fc  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:d0e5aa694266e7424fcbab1c534643852accb2070333c1d0f7c16e3bfd203f4e  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:1983f5b596c7d382b19994b683263a1ff9775b429e8d3ab9c77a335eeed0b76b  Meditationstimer iOS/Models/FlowSpec.swift
- fp:013e75c46d1414c5b52262194ae091df768e9dce60689309c5c6da922629f9ea  Meditationstimer iOS/Tabs/AtemView.swift
- fp:f4ec8e892290c459a83e32cdf6aa16923d4c1eeed9d4800d729f1faf146aac0a  server/src/mcp.ts

## Geprüfte Dateien

- sha256:3dd37d5110366db34c81d4a06d265e74a778922f44047ded988822cc95da99cc  Contracts/validator/src/index.ts
- sha256:a3432e0f1a301b909b85ceb6ed20faacf09ea68b6df137dbd63f0e9547a8dc4e  Contracts/validator/src/messages.ts
- sha256:60bdd7860def143ad3b7cd04273456b3bbe8773a2fe44b00e41d40c1ed9c5871  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:f4350045a1b94ff1cbdec14240496dba5daa5f43c0627b9a07df040445e21472  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:780db5295d77342f5916560078fcff70303be4e231dc5864de64e91c126e234b  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:d3218a7745cfb72272727ccf8f3df803caa0025251704fde0b3625f914ec9a82  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:324da44904fa857c208a6845794a6aea8dd029f906873036dc8dbc59243a6436  server/src/mcp.ts

## Prüfbasis

- base: 1a1678c5f47161dd7758b64589329333f1ea67c5
- blob:d78c61a1bc8ca03a577f70e30cfbcc1b73245a25  Contracts/validator/src/index.ts
- blob:374100d9cea13f1add6c26a1a6ed8b7f5dc3899c  Contracts/validator/src/messages.ts
- blob:051aeabc28c91c2acd0e52aca783da39ee346e71  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:de7ba1c6efb673c0f05ccc46292253746b665fc5  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:81a81fd00271e29b36731a938237248c34909935  Meditationstimer iOS/Models/FlowSpec.swift
- blob:dd251a17c5c84dc771e65a174bb8aad108ca6655  Meditationstimer iOS/Tabs/AtemView.swift
- blob:9e8a1837824eac03f5e0a7d8587375a0d05dba23  server/src/mcp.ts
- fp:d9305f896197342b0a8e50f6ab5f9ada51d49af1cf76df841da0d6559e12aad1  Contracts/validator/src/index.ts
- fp:9f93718c9a02f23978973f86e109ab842e796887128ced507b99a39ed44425b3  Contracts/validator/src/messages.ts
- fp:e2d9464d3ffeaaf4418f76927d8585c4b8bb6367c8f51e4032326ef62de5e2fc  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:d0e5aa694266e7424fcbab1c534643852accb2070333c1d0f7c16e3bfd203f4e  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:1983f5b596c7d382b19994b683263a1ff9775b429e8d3ab9c77a335eeed0b76b  Meditationstimer iOS/Models/FlowSpec.swift
- fp:013e75c46d1414c5b52262194ae091df768e9dce60689309c5c6da922629f9ea  Meditationstimer iOS/Tabs/AtemView.swift
- fp:f4ec8e892290c459a83e32cdf6aa16923d4c1eeed9d4800d729f1faf146aac0a  server/src/mcp.ts
