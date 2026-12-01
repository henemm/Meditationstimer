# Adversary Dialog — feat-149-kein-claude-hinweis
Spec: DOCS/specs/features/feature-149-kein-claude-hinweis.md
Datum: 2026-12-01 12:57

## Checkliste
- [x] Input: Gelieferte (und ggf. später bearbeitete) Atemübung, Workout-Programm oder Übung von Claude.
- [x] Output: Überall dieselbe Darstellung wie bei eigenen Einträgen; kein Text „von Claude“/„from Claude“ irgendwo in der App. Info-Ansicht von Claude-Einträgen: Überschrift „Empfohlene Anwendung“ (EN „Recommended Application“) mit Claudes `why`-Text; bei leerem `why` der Standardtext wie bei eigenen.
- [x] Side effects: Keine neuen Permissions, AppStorage-Keys, Audio. 8 Lokalisierungsschlüssel entfallen. Keine Änderung an Speicherformat, Revision, Rücknahme.
- [x] **AC-1:** Given eine gelieferte Atemübung, When die Atem-Liste (DE) erscheint, Then trägt ihre Zeile (`atem.row.`) kein Element mit Label `CONTAINS 'von Claude'` oder `'angepasst'`; Entsprechendes in EN (`'from Claude'`).
- [x] **AC-2:** Given ein gelieferter Programm-Satz, When die Programm-Liste (Workout) erscheint, Then trägt die Programmzeile keine Kapsel „von Claude“ (DE) / „from Claude“ (EN).
- [x] **AC-3:** Given eine gelieferte Atemübung oder ein Programm wurde auf dem iPhone bearbeitet (`modifiedAt` gesetzt), When die Zeile erscheint, Then steht dort weder „von Claude“ noch „· angepasst“.
- [x] **AC-4:** Given eine gelieferte Atemübung mit `why`-Text, When die Info-Ansicht geöffnet wird, Then gibt es keinen Abschnitt „Von Claude“, kein Lieferdatum, keinen Paketnamen, keine Überschrift „Warum“; stattdessen die Überschrift „Empfohlene Anwendung“ mit dem `why`-Text.
- [x] **AC-5:** Given ein gelieferter Programm-Satz mit `why`-Text, When die Info-Ansicht geöffnet wird, Then gilt AC-4 entsprechend.
- [x] **AC-6:** Given ein gelieferter Eintrag mit leerem `why`, When die Info-Ansicht geöffnet wird, Then steht unter „Empfohlene Anwendung“ der Standardtext wie bei eigenen Einträgen.
- [x] **AC-7:** Given eigene oder mitgelieferte Atemübungen/Programme, When Zeile und Info geöffnet werden, Then sind sie unverändert (Standardtext, keine Kapsel).
- [x] **AC-8:** Given eine gelieferte Übung, When die Übungsauswahl im Schritt-Editor geöffnet wird, Then steht sie nur mit ihrem Namen im Menü und im Feld, ohne „· von Claude“/„· from Claude“ (DE und EN).
- [x] **AC-9:** Given eine gelieferte Übung mit gleichem Namen wie eine Katalogübung, When die Optionen gebildet werden, Then steht der Katalogeintrag vor dem Claude-Eintrag; Given ein bestehender Schritt mit Claude-Kennung, Then wählt die Auswahl per Kennung den richtigen Eintrag, und das Wählen übernimmt Name und Kennung korrekt.
- [x] **AC-10:** Given das Übungsdetail einer gelieferten Übung, When es geöffnet wird, Then fehlt die Zeile „Von Claude geliefert am …“; Kategorie, Wirkung und Anleitung sind weiter sichtbar.
- [x] **AC-11:** Given eine Lieferung mit höherer Revision, When sie angenommen wird, Then wird der Eintrag aktualisiert (Revision erhöht); Given eine Rücknahme, Then entfällt der Eintrag bzw. wird die Herkunft gelöst wie bisher; beides ohne sichtbaren Hinweis. `CHANGED_ON_IPHONE` und `TranscriptBuilder`-Abschrift (`why`, `packageName`) bleiben unverändert.
- [x] **AC-12:** Given die App-Quellen, When nach den Schlüsseln gesucht wird, Then fehlen die 8 Schlüssel in `Meditationstimer iOS/Localizable.xcstrings`, und `ClaudeOriginBadge`, `ClaudeOriginSection`, `badgeText`, `storedExerciseOrigin` kommen nirgends mehr vor (Grep leer).
- [x] **AC-13:** Given jede Stelle der App (Atem, Workout, Übungsauswahl, Übungsdetail, Info-Ansichten), When mit Lieferungen durchlaufen, Then zeigt keine „von Claude“/„from Claude“ (Sammelprüfung UI, DE/EN).

## Dialog

### Runde 1
**Adversary:**
Runde 1 (Belege):
Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:106 — `storedExerciseOrigin` und `badgeText` weg, neu `infoText(why:standard:)` (ClaudeStore.swift:116-119), trimmt Leerraum, sonst `why` unveraendert. AC-6 belegt durch Unit `testInfoTextFallsBackToStandardWhenWhyEmpty` (nil, "", "   ") und `testInfoTextUsesWhyWhenPresent` in unit-green.txt (beide passed).
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:330 — `Text(verbatim: ClaudeStore.infoText(why: preset.claude?.why, standard: recommendedUsage))`, Ueberschrift immer "Recommended Application" (AtemView.swift:325). Kapsel (alt Zeile 188-191) entfernt, AtemView.swift:185-187 traegt nur noch den Namen. Alle 7 `NSLocalizedString`-Schluessel der Standardtexte (inkl. "body's" mit Apostroph) per Skript gegen Localizable.xcstrings geprueft: alle vorhanden, DE-Uebersetzung vorhanden ("Empfohlene Anwendung", "Bei akutem Stress ..." usw.). Kein Verlust der Lokalisierung durch den Wechsel LocalizedStringKey -> NSLocalizedString.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:331 — Picker-Label `label: $0.name`, `isClaude: true` bleibt; Sortierung (WorkoutProgramsView.swift:333-337) unveraendert: Katalog vor Claude, dann nach Kennung (AC-9). Info-Ansicht nutzt `infoText(why: set.claude?.why ...)` mit `recommendedUsage`, das schon vorher `NSLocalizedString` war (unveraendert). Kapsel in der Programmzeile (alt 1328-1331) entfernt. Unit `testCatalogBeforeClaudeOnEqualName`, `testOptionLabelIsPlainNameForDelivered` (DE und EN), `testClaudeIdWithOptionIsSelection`, `testApplyClaudeSetsNameAndId` passed.
Code reference: Meditationstimer iOS/Views/ExerciseDetailSheet.swift:24 — `claudeOrigin`, Block "Von Claude geliefert am" und die Typen ClaudeOriginBadge/ClaudeOriginSection geloescht; Kategorie/Wirkung/Anleitung unberuehrt. UI `testClaudeExerciseInfoShowsTextsOnFirstTap` prueft Wirkung und Anleitung per Text (Existenzpruefung vor der Negativpruefung `exerciseDetail.claudeOrigin`).
AC-12: Grep ueber das ganze Repo (Swift, ohne docs): ClaudeOriginBadge/ClaudeOriginSection/badgeText/storedExerciseOrigin kommen nicht mehr vor; die 8 Schluessel fehlen in der xcstrings (Python-Check, JSON gueltig); "Warum"/"Von Claude"/"Geliefert am"/"Paket" kommen in keinem App-Swift mehr als UI-Text vor (nur Test-Fixtures, TranscriptBuilderTests:457 ist ein Programmname im Test). Watch, Widget, Services: keine Fundstelle.
"von Claude" im Repo ausserhalb Tests/Doku: ClaudeApply.swift:299 ist ein Ablehnungsgrund (`reason:`) an Claude ueber den MCP-Weg, kein UI-Text; Bewertung: unkritisch. Rest sind Kommentare, Server (server/src) und Contracts.
AC-11: `git diff origin/main --stat` beruehrt weder ClaudeApply.swift noch TranscriptBuilder.swift noch TrackerTab/pbxproj; Apply-/Revisions-/Rucknahme-Unit-Tests im Gruen-Beleg (687 Tests, 0 Failures, 1 skipped vorbestehend).
Belegalter: Mtime der App-Dateien 11:52-11:54, unit-green 12:01, uitest-green 12:56 (22 Tests, 0 failures, ClaudeKennzeichenUITests 7, ClaudeUebungsauswahlUITests 7, ReminderListUITests 8) — Belege stammen vom aktuellen Stand.
**Implementierer:**

### Runde 2
**Adversary:**
Runde 2 (Gegenproben an den schwaechsten Stellen):
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:214 — Info-Knopf erscheint bei `description != nil || claude != nil`; Claude-Atemuebung ohne Beschreibung hat damit weiter einen Knopf, und das Blatt zeigt Standardtext (`default: "Regular practice for best results."`, in xcstrings vorhanden). Gegenprobe gegen Falsch-Gruen: `testBreathMinimalDeliveryStillHasInfoButton` prueft nur die Ueberschrift (assertInfoSheet(why: nil)), nicht den Standardtext selbst; die Aussage AC-6 (Text = Standard) ruht allein auf den Unit-Tests von `infoText`. Schwere: niedrig, kein Fehler im Produkt, da `infoText` bewiesen und die Verdrahtung in beiden Views sichtbar ist (AtemView.swift:330, WorkoutProgramsView `infoText(why: set.claude?.why ...)`).
Falsch-Gruen-Pruefung der Negativtests: ClaudeKennzeichenUITests nutzt `assertDelivered` (Existenz des gelieferten Eintrags) vor jeder `claudeHintCount()==0`-Pruefung und scrollt den why-Text vor den Negativen als hittable; ReminderListUITests-Ausnahme `atem.row.` entfernt (Diff geprueft), Test lief gruen (testZielwahl... 8/8).
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:328 — Parameter `bundle` in `pickerOptions` ist jetzt ungenutzt (nur noch Compiler-Hinweis, kein Fehler); Aufrufer (Tests, Picker) uebergeben ihn weiter, Signatur bleibt kompatibel.
Verbatim-Anzeige: `Text(verbatim:)` verhindert Markdown-/Lokalisierungs-Interpretation von Claudes why-Text; leeres/Leerraum-why liefert Standard (ClaudeStore.swift:117). why mit fuehrendem/folgendem Leerraum wird unveraendert angezeigt (nicht getrimmt), nur Anzeige, unkritisch.
Nicht selbst gelaufen: Unit-Suite — zum Zeitpunkt der Pruefung lief ein fremder `xcodebuild test` (PID 19613) im selben Simulator; Lauf waere kollidiert. Ersatz: Gruen-Belege passen zu den Datei-Zeitstempeln (siehe Runde 1).
**Implementierer:**


## Herkunft der Vorbedingungen

Vorbedingung der UI-Tests (Lieferung wird angenommen) per `assertDelivered` im Test selbst hergestellt und geprueft (Lieferung ueber Startargument `uitest-claude-apply`, echter Apply-Pfad), nicht von Hand gesetzt.

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:81dcce94abd5338ae21f777e89c02348dea0f59801fc9d5f347050782c2e1276  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:2eb68e717fabb19e4538facdf9967f2320b9e5a75793add287f9a0e321f05de1  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:5706652849007716a69af00e10e7f98ad58167b5025613e0d483ce538555ed3c  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:3d83bdc279727a920ed2d96dc748bfa4d0deae9dfcdbc0171e1c956dca596575  Meditationstimer iOS/Views/ExerciseDetailSheet.swift

## Prüfbasis

- base: 23287d9d05673e99034ff1272980fd48a3a9c563
- blob:ba39345883644383013935523cfa28b82c979bd2  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:9ab5ce35ca5d8d630fbf9d92c2bc50ab70ac5d7b  Meditationstimer iOS/Tabs/AtemView.swift
- blob:ced3cca0941d986dc7a412089ba6f92d1ae0a1e1  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:910684262f199168bf562e4386862e486354338e  Meditationstimer iOS/Views/ExerciseDetailSheet.swift
