# Kontext: feat-155-heute-karte (#155 = #63 Runde 63-4)

## Request Summary
Die angenommene Impuls-Challenge (63-2) wird in der App sichtbar: Im Tracker-Reiter steht oben eine Karte „Heute“ mit
Titel/Symbol der Challenge, „Tag X von N“ und dem Impuls des Tages (Text, Moment Tagsüber/Abends). Antippen schließt
den Tag ab, auf Wunsch mit Notiz (bei vorhandener Nachfrage `question` erscheint sie beim Abschließen). Vor dem Start:
„startet am …“. Nach dem letzten Tag: ruhiger Abschluss (keine Bewertung, keine Punktzahl).
PO-Auftrag 2026-12-01: parallel zu 63-3 (läuft in anderer Sitzung, Workflow `feat-63-3-challenge-fortschritt`, an #63
registriert) **bis zum Entwurf** arbeiten; gebaut wird erst, wenn 63-3 gemergt ist. Deshalb eigenes Issue #155
(Sub-Issue von #63), damit die Registrierung an #63 nicht kollidiert.

## Quellen
- Rundenplan und Datenentscheid: `DOCS/context/feat-63-impuls-challenge.md` (Runde 63-4 ~200 App-LoC, Entwurf Pflicht;
  Variante B: Rahmen in UserDefaults `claudeChallenges`, Antworten als `TrackerLog` an einem Tracker mit
  `challengeItemId`, Tracker entsteht beim ersten Abschließen).
- Konzept `docs/konzept-claude-verbindung.md` §6.5: „Der Tracker-Reiter zeigt oben ‚Heute‘ mit dem Impuls des Tages und
  ‚Tag 5 von 14‘. Antippen schließt ab, auf Wunsch mit Notiz. … Am Ende steht ein ruhiger Abschluss.“
- Format: `openspec/specs/integrations/claude-challenge.md` (Impuls: `text`, `moment` day|evening, `question?`).
- Entwurf „Challenges im Kalender“ (Leiste, 63-6): https://claude.ai/artifact/W4pXWkVtaFxeGfKMQgHAsP — Bildsprache für
  Challenges übernehmen.
- Entwurf-Vorbild für App-Farben: `docs/artifacts/feat-50-innerer-kreis/`.

## Related Files
- `Meditationstimer iOS/Tabs/TrackerTab.swift` — `body` (Z. 32–64): `ScrollView` → `VStack(spacing: 20)` mit
  `trackersSection` und `addTrackerCard`; die Karte kommt als erstes Kind davor.
- `Meditationstimer iOS/Models/ClaudeApply.swift:57–66` — `ClaudeStoredChallenge` (title, symbol, description,
  startDate „JJJJ-MM-TT“, days, impulses, claude).
- `Meditationstimer iOS/Models/ClaudeDelivery.swift:50–57` — `ClaudeChallenge.Impulse` (text, moment, question).
- `Meditationstimer iOS/Models/ClaudeStore.swift:45` — Schlüssel `claudeChallenges`, `loadChallenges`,
  Benachrichtigung `claudeStoreDidChange`.
- `Services/TrackerModels.swift` — `Tracker`, `TrackerLog` (Notiz-Feld), `Tracker.challengeItemId` (Schema V2, 63-1).
- **Aus 63-3 (noch nicht vorhanden):** `ChallengeProgress` (Tag X von N, Impuls des Tages, Status je Tag, letzter Tag,
  Verlängerung), „Eintrag schreiben“ (Tracker anlegen/Log mit Notiz), Challenge-Tracker aus Tracker-Liste und Leiste
  ausgefiltert. Die Karte ist reine Anzeige + Aufruf dieser Funktionen.
- UI-Test-Einspeisung: `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY` (`Meditationstimer_iOSApp.swift`), Beispiele
  `Contracts/deliveries/valid/challenge-*.json`.

## Existing Patterns
- Karten im Tracker-Reiter: Glas-Karten (`.ultraThinMaterial`), Zeilen `TrackerRow`; Notiz-Eingabe gibt es bereits bei
  Trackern der Art „Wahrnehmen“ (Vorbild für das Abschließen mit Notiz).
- Rückfragen als Apple-Sprechblase (`confirmationDialog`, Memory „Rückfrage = Apple-Sprechblase“).
- Kein Hinweis „von Claude“ in der App (PO 30.11.): Karte trägt nur Titel/Symbol der Challenge.

## Dependencies
- **Hart:** 63-3 (Fortschritt + Eintrag schreiben). Spec und Umsetzung erst nach deren Merge, damit Funktionsnamen
  und Statusregeln feststehen. Bis dahin: Analyse + Entwurf (keine Code-Abhängigkeit).
- Folgerunden: 63-5 (ausgelassene Tage: nachholen/verlängern/so lassen) erweitert die Karte; 63-6 Leiste; #65 Runde 2
  (Stufenpläne, Tagesziel-Stufen) zeigt Ziel-Stufen später ebenfalls auf dieser Karte → Entwurf sollte eine Ziel-Stufe
  wenigstens mitdenken, nicht bauen.

## Risks
- **Parallelität:** 63-3 legt Begriffe/Statusregeln fest; der Entwurf darf keine Regel vorwegnehmen, die 63-3 anders
  entscheidet (z. B. wann ein Tag „heute“ ist: Tageswechsel/`cutoffHour`). Vor der Spec 63-3-Spec lesen.
- **Mehrere Challenges gleichzeitig:** Format erlaubt mehrere Rahmen; Entwurf muss zeigen, wie zwei laufende
  Challenges aussehen (gestapelt oder nur eine).
- **Abend-Impuls:** Moment `evening` tagsüber — gleich anzeigen oder erst abends betonen? PO-Thema im Entwurf.
- **Leere Lage:** keine Challenge → Karte verschwindet ganz (keine Leerzustands-Werbung).
- Umfang ~200 App-LoC, nahe an der Grenze; UI-Test Pflicht (Karte sichtbar, Abschließen mit Notiz, „startet am“).

## Analysis

**Type:** Feature (Runde 63-4 von #63). Score 4.

### Entwurf (PO-Freigabe ausstehend)
https://claude.ai/artifact/YT28KzDWZQPx8mX3NZqEqv — Repo: `DOCS/artifacts/feat-155-heute-karte/entwurf.html`
(Heute-Fotos `heute-dunkel.png`/`heute-hell.png` aus Wegwerf-UI-Test im Simulator, 2026-12-01).
- **Entwurf A (Empfehlung):** eigene Überschrift „Heute“ über „Tracker“, Glas-Karte: Symbol + Titel, rechts „Tag X von
  N“, Punktreihe (grün erledigt, grau ohne Eintrag, blau heute), Moment „☀︎ Tagsüber“/„☾ Abends“, Impulstext, Knopf
  „Abschließen“ → Blatt (Abbrechen · „Tag X“ · Abschließen; Nachfrage als Überschrift, falls vorhanden; Notizfeld
  „Notiz (freiwillig)“). Danach „Erledigt“ + Notiz bis Tageswechsel, Antippen ändert Notiz. Vor Start: „Startet am
  <Wochentag>, <Datum>.“ + Beschreibung, kein Knopf. Ende: am Tag nach dem letzten Tag „Die N Tage sind vorbei. Deine
  Notizen findest du an den einzelnen Tagen im Kalender.“, am Tag darauf verschwindet die Karte. Mehrere Challenges:
  Karten untereinander. Keine Challenge: kein „Heute“.
- **Alternative B:** schmale Zeile wie Ja/Nein-Tracker als erste Tracker-Zeile, Kreis hakt ab, Notiz per langem Druck.
- **PO-Fragen im Entwurf:** A oder B; Abschließen per Blatt oder Sofort-Haken; ruhiger Abschluss einen Tag sichtbar.

### Technical Approach (vorläufig, nach Merge 63-3 gegen deren Spec prüfen)
- NEU `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` (Karte, Zustände aus 63-3 `ChallengeProgress`).
- NEU `Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift` (Blatt, ruft 63-3 „Eintrag schreiben“ mit Notiz).
- MODIFY `Meditationstimer iOS/Tabs/TrackerTab.swift` (Abschnitt „Heute“ vor `trackersSection`, liest `loadChallenges`,
  lauscht auf `claudeStoreDidChange`).
- MODIFY `Meditationstimer iOS/Localizable.xcstrings` (DE/EN der neuen Texte).
- Tests: UI-Test (Einspeisung `uitest-claude-apply` mit Challenge, Start = heute: Karte sichtbar, Abschließen mit
  Notiz → „Erledigt“; Start in Zukunft → „Startet am“), Unit-Tests nur für Anzeige-Logik, die 63-3 nicht abdeckt.
- Umfang ~200 App-LoC, 4 Dateien. Risiko mittel (sichtbarer Haupt-Reiter, aber nur additiv).

### Open Questions
- PO: die drei Entwurfsfragen oben.
- Technisch, nach 63-3: Tagesgrenze („heute“) und Statusregeln übernehmen, nicht selbst festlegen.

### PO-Freigabe 2026-12-01
Entwurf A, Blatt mit Notiz, ruhiger Abschluss einen Tag. Alle Texte wörtlich im Issue-Kommentar #155 („Entwurf freigegeben“).
**Generisch (PO):** keine themenspezifische Logik; „Handy-Pausen“ ist nur Beispiel, alle Inhalte kommen aus der Challenge.
63-3-Schnittstelle (Sitzung rippling-doodling-badger): `ChallengeProgress.compute(startDate:days:impulseCount:decisions:entryDays:today:calendar:) -> ChallengeProgress?`
(day, totalDays, lastDay, isFinished, impulseIndex 0-basiert, dayList done/made_up/skipped/open), `ChallengeProgress.normalizedNote`,
`ChallengeEntryWriter(context:save:).complete(itemId:title:symbol:startDate:days:decisions:day:note:today:calendar:) -> Bool`, `tracker(itemId:)`,
`ChallengeTrackerFilter.visible`. 63-3 ändert bis Merge `TrackerTab.swift` (Query-Filter), `SmartRemindersView.swift`, `HabitStrip.swift`, pbxproj → erst danach rebasen.
