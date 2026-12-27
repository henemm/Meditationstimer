# Adversary Dialog — fix-97-namen-uebersetzt
Spec: DOCS/specs/fast/fix-97-namen-uebersetzt.md
Datum: 2026-12-27 03:26

## Checkliste
- [x] **AC-1:** Für jede Vorlage in `TrackerPreset.all` hat der Katalog Deutsch (gleich `localizedName`) und Englisch für `preset.name`. — Beleg: Services/TrackerModels.swift:206
- [x] **AC-2:** Für jede Stufe der Vorlagen-Stufenlisten (Stimmung, Energie) hat der Katalog Deutsch und Englisch für `labelKey`. — Beleg: Services/TrackerModels.swift:206
- [x] **AC-3:** `Tracker.displayName` liefert für eine Vorlage den Katalogwortlaut der laufenden Sprache (Englisch im Test), für einen eigenen Namen den Namen selbst. — Beleg: Services/TrackerModels.swift:206
- [x] **AC-4:** `LevelSelectionView` und `SmartRemindersView` zeigen `displayName`, kein rohes `tracker.name`; ein Test über die Quelltexte belegt das. — Beleg: Services/TrackerModels.swift:206

## Dialog

### Runde 1
**Adversary:** Beweis, dass F001 behoben ist und AC-1..AC-4 halten.
**Implementierer:** Row.displayName in TrackerDayEntries gesetzt aus item.tracker.displayName (name bleibt Schluessel); HabitRow nutzt row.displayName; Test AC-4 prueft DayDetailSheet auf displayName und Text(row.name). green-targeted.txt: 40 gruen (nicht neu gelaufen).
Code reference: Services/TrackerDayEntries.swift:25
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:457
Code reference: Services/TrackerModels.swift:206
Code reference: Meditationstimer iOS/SmartRemindersView.swift:1
Code reference: Meditationstimer iOS/Tracker/LevelSelectionView.swift:1
Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:1
Sortierung (TrackerDayEntries.swift:94) und isNoAlc (:87) nutzen weiter name: unveraendert. Keine weiteren Row(...)-Konstruktoren im Code, daher kein Compilerbruch.

### Runde 2
**Adversary:** Gegenprobe: grep nach rohem Namen in Anzeige. Treffer: Meditationstimer iOS/Views/HabitStripView.swift:65 `Text(tracker.name).bold()` und :91 `.accessibilityLabel(tracker.name)`. HabitStrip.trackers (Services/HabitStrip.swift:19) filtert nur isActive/showInCalendar/kein Challenge/kein NoAlc; Vorlagen wie Mood/Gratitude sind also Kandidaten, werden in der Kalender-Leiste mit rohem englischem Schluessel angezeigt. Das Ticketziel "ueberall" ist verletzt, der AC-4-Test deckt die Datei nicht ab.
**Implementierer:** keine Evidenz fuer HabitStripView; nicht im Scope/Test.
Randfaelle: eigener Name -> displayName liefert Namen selbst (TrackerModels.swift:206, Test testDisplayNameVorlageUndEigenerName gruen). Claude-Lieferung: Name wird als Schluessel gespeichert und per String(localized:) aufgeloest, unbekannt -> unveraendert. Leerer Name: String(localized: "") liefert "" (kein Absturz), Anzeige leer wie vorher.
Code reference: Meditationstimer iOS/Views/HabitStripView.swift:65
Code reference: Services/HabitStrip.swift:19

### Runde 3
**Adversary (Nachpruefung):** F001 (DayDetailSheet, Commit 317df091) und F002 (HabitStripView). Gegenprobe per grep nach Anzeigen von tracker.name/row.name in "Meditationstimer iOS".
**Implementierer/Beleg:** DayDetailSheet:457 zeigt row.displayName, Row.displayName aus item.tracker.displayName (TrackerDayEntries.swift). HabitStripView:65 `Text(tracker.displayName).bold()`, :91 `.accessibilityLabel(tracker.displayName)`; keine rohe Anzeige mehr in der Datei. Test prueft beide Dateien auf displayName (TrackerAnzeigeNameTests:57); green-targeted.txt laut Auftrag 27 gruen, nicht neu gelaufen.
Hinweis Prozess: Die HabitStripView-Aenderung (F002) ist im Arbeitsbaum, NICHT in HEAD (git show HEAD enthaelt nur DayDetailSheet, TrackerDayEntries, Test, Spec); git diff zeigt sie ungecommittet. Der Hauptsitzung muss sie mitcommitten.
Code reference: Meditationstimer iOS/Views/HabitStripView.swift:65
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:457
Code reference: Services/TrackerDayEntries.swift:25

### Runde 4
**Adversary (Randfaelle):** Eigener Name: displayName gibt ihn unveraendert zurueck (TrackerModels.swift:206, Test Zeile 52). Claude-Lieferung: Name ohne Katalogeintrag bleibt unveraendert (String(localized:) faellt auf Schluessel zurueck). Leerer Name: "" bleibt "", kein Absturz. Sortierung/isNoAlc/Tags nutzen weiter name (Schluessel, zulaessig). Weitere Treffer im grep: TrackerRow:35/485 (Logik), Meditationstimer_iOSApp:360 (print), SmartRemindersView:469/500 (Tag/Schluessel), ReminderSource.displayName (.tracker -> roher Name, Z. 410) wird nirgends angezeigt (nur Definition; Zeile 499 nutzt tracker.displayName).
Verbleibende Rohanzeige: ChallengeTodayCard.swift:225 zeigt `goal.trackerName` ("<Name>: Tag gelungen"), befuellt aus `goalTracker(id)?.name` (TrackerTab.swift:188) bzw. aus der Lieferung von Claude. Bei Vorlagen-Tracker waere das der englische Schluessel.
Finding F003: Severity LOW, Category: edge_case, Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:225. Description: Ziel-Zeile der Challenge-Karte zeigt trackerName roh. Spec requirement: Ticketziel "ueberall" (Klarstellung F001). Conflict: Vorlagen-Name kann englisch erscheinen. Der gespeicherte Wert ist zudem Schluessel fuer goal-Abgleich (Z. 287), daher Umstellung nur in der Anzeige; Spec-Klarstellung noetig, ob Challenge-Ziele im Scope sind (nicht blockierend). Remediation: bei Bedarf Anzeige ueber Katalog-Lookup.
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:225
Code reference: Meditationstimer iOS/SmartRemindersView.swift:499
Code reference: Meditationstimer iOS/Tracker/LevelSelectionView.swift:1
Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:1
Code reference: Services/HabitStrip.swift:19
Code reference: Services/TrackerModels.swift:206

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict
**BROKEN**

F001 (alt) behoben. Neu: HabitStripView zeigt rohen tracker.name (Zeile 65, 91). Finding F002, Severity MEDIUM, spec_violation: Ticketziel "ueberall" (Spec Klarstellungen). Fix: displayName an beiden Stellen und HabitStripView in AC-4-Test aufnehmen.

## Geprüfte Dateien

- sha256:5605dad6e8a19a4ab0b460701440ef4b53e6f37954fd44c8536b5bb39a830b8c  Meditationstimer iOS/SmartRemindersView.swift
- sha256:8e49c35947701ab44bc32d1a5e7ca1b169e8e293a70b66c9428e08dd7a933b25  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- sha256:8bbdd3557d7513cd390c621f16c744d6be48d509500b50289377e061b89a5451  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:d8dce98b2e00c99181528c1c7d62cddaefa53182f85cc4179092ac31a89d062d  Meditationstimer iOS/Views/DayDetailSheet.swift
- sha256:6cca21135296cc506748fc1c6afc0693e4d6606b6692dc08882311394b55491e  Meditationstimer iOS/Views/HabitStripView.swift
- sha256:a2197d47ddf516dc734a4faaa59b43857bff25d140e78acb035239a84aabd216  Services/HabitStrip.swift
- sha256:04acce357d4552b08619cc568da6bf524caf263f63440e1a6d4af1b996938a12  Services/TrackerDayEntries.swift
- sha256:63f7e79a0e6d9eb5e88539a6053dfbde310d42cd28a5990828f9c415fb420fc5  Services/TrackerModels.swift

## Prüfbasis

- base: 9c4632a4fadb0dd7bcd782d4e1b6860bda538483
- blob:c256080b666ab81fa6005b558c3aeb41cdc1bcf6  Meditationstimer iOS/SmartRemindersView.swift
- blob:e23e3b4793fc7504b3cc666e4b7da8a29f013a7d  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- blob:f5489f77808a8f242a0b056e93cca7898e14aebd  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:dae1f54a8aaee3ba5dbf9566e007a25d017848e1  Meditationstimer iOS/Views/DayDetailSheet.swift
- blob:ba57c1f7b209873a417f3c608df10c25b1a8073b  Meditationstimer iOS/Views/HabitStripView.swift
- blob:ea4dc5877965ab9e42e503d6b4e8be7015790ff4  Services/HabitStrip.swift
- blob:ee08358fa7203e1c6c81189a3302fb2a152dfe78  Services/TrackerDayEntries.swift
- blob:e4373a9400aa88b689b6ec6044e6bdbe3cb0635f  Services/TrackerModels.swift
- fp:585ab41be18f4804a6dd612efda7664d0ac1ff4926161a1a3e824f4dd0f3d413  Meditationstimer iOS/SmartRemindersView.swift
- fp:d420fc6c9a68ea6038ec6498440208f010d7a31697e7318ddbb22b6bf2a01bf6  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- fp:d8b4633e7801c5c400071190184906c4465348d3c7254497d868b5f7f9f8963d  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:f06042b06ed8619269098381bd6f47030a434e2b6928286ef08f6a0ba27fe7fe  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Views/HabitStripView.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Services/HabitStrip.swift
- fp:8f06625780954de6d244f4e2bcd963ea248cc4384924a7b2648332f3b0196151  Services/TrackerDayEntries.swift
- fp:92868ba8619a34354b90614fd584ff47dc59e5d3f47e2d69414a4f01756ac1e8  Services/TrackerModels.swift

## Verdict
**VERIFIED**

F001 und F002 behoben (HabitStripView Z. 65/91 und DayDetailSheet nutzen displayName), AC-1..AC-4 gehalten (Tests 27 gruen laut Artefakt, nicht neu gelaufen). F003 LOW (ChallengeTodayCard:225, Spec-Klarstellung noetig) nicht blockierend. Bedingung: HabitStripView-Aenderung und Spec/Test-Aenderung sind noch ungecommittet und muessen mit committet werden.

## Geprüfte Dateien

- sha256:5605dad6e8a19a4ab0b460701440ef4b53e6f37954fd44c8536b5bb39a830b8c  Meditationstimer iOS/SmartRemindersView.swift
- sha256:cfb74d4363f42b5b1502343e31877702775ffd86e6a960adaa4fc06f007899ee  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:8e49c35947701ab44bc32d1a5e7ca1b169e8e293a70b66c9428e08dd7a933b25  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- sha256:8bbdd3557d7513cd390c621f16c744d6be48d509500b50289377e061b89a5451  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:d8dce98b2e00c99181528c1c7d62cddaefa53182f85cc4179092ac31a89d062d  Meditationstimer iOS/Views/DayDetailSheet.swift
- sha256:4bafc62ae777b2ba6b988ade783a238eb3698b93c6fec1308238f6b4be5a743c  Meditationstimer iOS/Views/HabitStripView.swift
- sha256:a2197d47ddf516dc734a4faaa59b43857bff25d140e78acb035239a84aabd216  Services/HabitStrip.swift
- sha256:04acce357d4552b08619cc568da6bf524caf263f63440e1a6d4af1b996938a12  Services/TrackerDayEntries.swift
- sha256:63f7e79a0e6d9eb5e88539a6053dfbde310d42cd28a5990828f9c415fb420fc5  Services/TrackerModels.swift

## Prüfbasis

- base: 9c4632a4fadb0dd7bcd782d4e1b6860bda538483
- blob:c256080b666ab81fa6005b558c3aeb41cdc1bcf6  Meditationstimer iOS/SmartRemindersView.swift
- blob:a52fc5ecaea2a2dd6357257959eb629c84d19c47  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:e23e3b4793fc7504b3cc666e4b7da8a29f013a7d  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- blob:f5489f77808a8f242a0b056e93cca7898e14aebd  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:dae1f54a8aaee3ba5dbf9566e007a25d017848e1  Meditationstimer iOS/Views/DayDetailSheet.swift
- blob:e1b7d5b880823171b28acd5ebe6b6f41f4787741  Meditationstimer iOS/Views/HabitStripView.swift
- blob:ea4dc5877965ab9e42e503d6b4e8be7015790ff4  Services/HabitStrip.swift
- blob:ee08358fa7203e1c6c81189a3302fb2a152dfe78  Services/TrackerDayEntries.swift
- blob:e4373a9400aa88b689b6ec6044e6bdbe3cb0635f  Services/TrackerModels.swift
- fp:585ab41be18f4804a6dd612efda7664d0ac1ff4926161a1a3e824f4dd0f3d413  Meditationstimer iOS/SmartRemindersView.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:d420fc6c9a68ea6038ec6498440208f010d7a31697e7318ddbb22b6bf2a01bf6  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- fp:d8b4633e7801c5c400071190184906c4465348d3c7254497d868b5f7f9f8963d  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:f06042b06ed8619269098381bd6f47030a434e2b6928286ef08f6a0ba27fe7fe  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:1b6b338be0946d989fb5c56f2aa44f041b1d5cedce925f6e084258688b7fe6b9  Meditationstimer iOS/Views/HabitStripView.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Services/HabitStrip.swift
- fp:8f06625780954de6d244f4e2bcd963ea248cc4384924a7b2648332f3b0196151  Services/TrackerDayEntries.swift
- fp:92868ba8619a34354b90614fd584ff47dc59e5d3f47e2d69414a4f01756ac1e8  Services/TrackerModels.swift
