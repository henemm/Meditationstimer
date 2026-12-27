# Adversary Dialog — fix-97-namen-uebersetzt
Spec: DOCS/specs/fast/fix-97-namen-uebersetzt.md
Datum: 2026-12-27 02:41

## Checkliste
- [x] **AC-1:** Für jede Vorlage in `TrackerPreset.all` hat der Katalog Deutsch (gleich `localizedName`) und Englisch für `preset.name`. — Beleg: de-Werte gleich localizedName (AC-1)
- [x] **AC-2:** Für jede Stufe der Vorlagen-Stufenlisten (Stimmung, Energie) hat der Katalog Deutsch und Englisch für `labelKey`. — Beleg: Stufen AC-2 ok
- [x] **AC-3:** `Tracker.displayName` liefert für eine Vorlage den Katalogwortlaut der laufenden Sprache (Englisch im Test), für einen eigenen Namen den Namen selbst. — Beleg: AC-3, eigene Namen/Claude-Lieferungen
- [x] **AC-4:** `LevelSelectionView` und `SmartRemindersView` zeigen `displayName`, kein rohes `tracker.name`; ein Test über die Quelltexte belegt das. — Beleg: nutzen displayName

## Dialog

### Runde 1
**Adversary:** Katalog vollstaendig? Eigene Namen unveraendert? Tag/Quelle in SmartRemindersView unberuehrt? Weitere rohe tracker.name in Anzeige?
**Implementierer:** Diff gelesen. Katalog: 13 neue Schluessel (Drink Water, Doomscrolling, Snacking, Procrastination, Rumination, Phone During Conversations, Awful..Great, Low/Medium/High) mit de und en; Mood, Feelings, Gratitude, NoAlc, NoAlc.Steady waren schon da. de-Werte gleich localizedName (AC-1), Stufen AC-2 ok. displayName = String(localized: LocalizationValue(name)) unveraendert fuer unbekannte Schluessel (AC-3, eigene Namen/Claude-Lieferungen). SmartRemindersView: nur Text-Zeile geaendert, .tag(ReminderSource.tracker(id, tracker.name)) und sources-Aufbau (Zeile 469) unveraendert. AC-4: LevelSelectionView 64/148 und SmartRemindersView 499 nutzen displayName. HabitStripView bewusst unberuehrt.
Befund: Meditationstimer iOS/Views/DayDetailSheet.swift:457 zeigt Text(row.name) mit row.name = item.tracker.name (Services/TrackerDayEntries.swift:60), also roh und unuebersetzt (Text(String) ist verbatim). Das widerspricht dem Ticketziel "an allen Stellen", steht aber nicht in der Spec-Liste. Auch SmartRemindersView:410/581 (case .tracker(_, name)) nicht geprueft auf Anzeige. Der Test TrackerAnzeigeNameTests wurde von mir nicht ausgefuehrt (Rechnersperre von anderen Laeufen belegt).
Code reference: Services/TrackerModels.swift:205
Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:88
Code reference: Meditationstimer iOS/Tracker/LevelSelectionView.swift:64
Code reference: Meditationstimer iOS/SmartRemindersView.swift:499

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict
**AMBIGUOUS**

AC-1..4 per Code und Diff belegt; Test nicht selbst ausgefuehrt. Offen: DayDetailSheet:457 zeigt Vorlagennamen roh (Produktumfang: Spec-Liste vs. Ticketziel "ueberall").

## Geprüfte Dateien

- sha256:5605dad6e8a19a4ab0b460701440ef4b53e6f37954fd44c8536b5bb39a830b8c  Meditationstimer iOS/SmartRemindersView.swift
- sha256:8e49c35947701ab44bc32d1a5e7ca1b169e8e293a70b66c9428e08dd7a933b25  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- sha256:8bbdd3557d7513cd390c621f16c744d6be48d509500b50289377e061b89a5451  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:63f7e79a0e6d9eb5e88539a6053dfbde310d42cd28a5990828f9c415fb420fc5  Services/TrackerModels.swift

## Prüfbasis

- base: 9c4632a4fadb0dd7bcd782d4e1b6860bda538483
- blob:c256080b666ab81fa6005b558c3aeb41cdc1bcf6  Meditationstimer iOS/SmartRemindersView.swift
- blob:e23e3b4793fc7504b3cc666e4b7da8a29f013a7d  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- blob:f5489f77808a8f242a0b056e93cca7898e14aebd  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:e4373a9400aa88b689b6ec6044e6bdbe3cb0635f  Services/TrackerModels.swift
- fp:585ab41be18f4804a6dd612efda7664d0ac1ff4926161a1a3e824f4dd0f3d413  Meditationstimer iOS/SmartRemindersView.swift
- fp:d420fc6c9a68ea6038ec6498440208f010d7a31697e7318ddbb22b6bf2a01bf6  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- fp:d8b4633e7801c5c400071190184906c4465348d3c7254497d868b5f7f9f8963d  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:92868ba8619a34354b90614fd584ff47dc59e5d3f47e2d69414a4f01756ac1e8  Services/TrackerModels.swift

## Geprüfte Dateien

- sha256:5605dad6e8a19a4ab0b460701440ef4b53e6f37954fd44c8536b5bb39a830b8c  Meditationstimer iOS/SmartRemindersView.swift
- sha256:8e49c35947701ab44bc32d1a5e7ca1b169e8e293a70b66c9428e08dd7a933b25  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- sha256:8bbdd3557d7513cd390c621f16c744d6be48d509500b50289377e061b89a5451  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:63f7e79a0e6d9eb5e88539a6053dfbde310d42cd28a5990828f9c415fb420fc5  Services/TrackerModels.swift

## Prüfbasis

- base: 9c4632a4fadb0dd7bcd782d4e1b6860bda538483
- blob:c256080b666ab81fa6005b558c3aeb41cdc1bcf6  Meditationstimer iOS/SmartRemindersView.swift
- blob:e23e3b4793fc7504b3cc666e4b7da8a29f013a7d  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- blob:f5489f77808a8f242a0b056e93cca7898e14aebd  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:e4373a9400aa88b689b6ec6044e6bdbe3cb0635f  Services/TrackerModels.swift
- fp:585ab41be18f4804a6dd612efda7664d0ac1ff4926161a1a3e824f4dd0f3d413  Meditationstimer iOS/SmartRemindersView.swift
- fp:d420fc6c9a68ea6038ec6498440208f010d7a31697e7318ddbb22b6bf2a01bf6  Meditationstimer iOS/Tracker/LevelSelectionView.swift
- fp:d8b4633e7801c5c400071190184906c4465348d3c7254497d868b5f7f9f8963d  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:92868ba8619a34354b90614fd584ff47dc59e5d3f47e2d69414a4f01756ac1e8  Services/TrackerModels.swift
