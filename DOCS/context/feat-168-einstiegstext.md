# Kontext: feat-168-einstiegstext (#168, Epic #160 G8)

## Request Summary
Vor der Meditation steht ein kurzer, optionaler Text (Beispiel aus dem Issue: „Spüre, wo der Atem gerade ist.
Nichts ändern.“). Genau ein Schritt: optionaler Text je Meditation, sichtbar vor dem Start.
Nicht enthalten: gesprochene Meditation (A4, zurückgestellt).

Epic-Entwurf A3 (Formenkatalog, https://claude.ai/artifact/XA4djEpqDJ6SKCnNZ3NmDB): eine Karte mit dem Text
(grau, linksbündig) steht oberhalb des Meditationsrings; Notiz: „Der Text steht vor dem Start.“ Die genaue Stelle
(Startkarte im Ruhezustand, Vorlauf-Countdown oder laufender Ring) und die Art der Eingabe zeigt der Entwurf nicht.

## Related Files
- `Meditationstimer iOS/Tabs/MeditationTab.swift` (669 Zeilen) — Karte `openMeditationCard` (:297): zwei Rad-Picker
  Dauer/Ausklang, Zeile `bellRow` (:395, Menü, `@AppStorage("bellEveryMinutes")`, Kennung `meditation.bellInterval`),
  Start-Knopf `play.circle.fill`. Start `startOpenMeditation()` (:358): Health-Prüfung, dann bei
  `countdownBeforeStart > 0` Vorlauf `CountdownOverlayView` als `fullScreenCover` (:244), sonst sofort
  `beginSessionAfterCountdown()` (:428). Laufende Sitzung: `RunCard` (:589, Kennungen `meditation.ring`,
  `meditation.bellLabel`), Titel „Meditation“ bzw. „Ausklang“.
- `Meditationstimer iOS/Views/CountdownOverlayView.swift` — Vorlauf vor dem Start (nur wenn in den Einstellungen
  eine Vorlaufzeit > 0 gesetzt ist; Standard 0).
- `Meditationstimer iOS/Models/FlowSpec.swift` — `FlowStep.text: String?` existiert bereits (optional);
  Brücke `FlowSpec(meditationMinutes:bellEveryMinutes:)` (:109) für die Meditation. Ein Einstiegstext passt als
  optionaler Text des Ablaufs (ADR 0001 nennt „Einstiegstext“ ausdrücklich als Teil der Grundform Ablauf).
- `Meditationstimer iOS/Localizable.xcstrings` — Schlüssel = englischer Quelltext, DE + EN Pflicht (Memory Bug 38).
- `LeanHealthTimerUITests/BackgroundMeditationUITests.swift` — `startFreeMeditation()` als Muster für UI-Tests.
- `LeanHealthTimerTests/FlowSpecBridgeTests.swift` — Golden-Tests der Meditation-Brücke (:299 ff.).

## Existing Patterns
- Einstellungen der offenen Meditation per `@AppStorage` (phase1Minutes, phase2Minutes, bellEveryMinutes).
- Zeilen in der Karte im Stil von `bellRow` (Emoji + Titel links, Wert grau rechts, `.font(.callout)`).
- Kennungen nach Muster `meditation.*`.
- Es gibt genau **eine** offene Meditation (keine Liste von Meditationen); „je Meditation“ heißt praktisch:
  ein Text für die offene Meditation.

## Dependencies / Dependents
- Abhängig von #167 (Intervallglocken) — erledigt, gemergt.
- #169 (G9 Sperrbildschirm) folgt im Epic.
- Claude-Lieferformat (v2, #179) kennt keine Meditation mit Text; Lieferung durch Claude ist nicht Teil von #168.

## Existing Specs
- `openspec/specs/features/meditation-timer.md` — Zweiphasen-Timer, Konfiguration, Audio; kein Text vorgesehen.
- `DOCS/adr/0001-inhaltsmodell-grundformen.md` — Ablauf umfasst „Einstiegstext“; neue Felder optional.

## Risks
- PO-Fragen für den Entwurf: Wo genau erscheint der Text (in der Startkarte über dem Start-Knopf, als kurzer
  Bildschirm nach dem Tippen auf Start, über dem laufenden Ring)? Wie wird er eingegeben (Textfeld direkt in der
  Karte, eigenes Blatt, Auswahl aus Vorschlägen)? Bleibt er nach dem Start sichtbar?
- Platz: Die Karte ist mit zwei Rad-Pickern schon hoch; ein Textfeld darf den Start-Knopf nicht unter den Rand drücken.
- Ein eigener Zwischenbildschirm vor dem Start würde den Start verzögern und mit dem Vorlauf-Countdown kollidieren.
- Leerer Text = keine Anzeige (optional); lange Texte begrenzen (Zeilenzahl/Zeichen).
- Watch und Live Activity: bleiben außen vor (in der Analyse bestätigen).
- Tastatur in einer ScrollView mit Rad-Pickern: Fokus/Schließen der Tastatur testen.

## Analysis

**Type:** Feature (Epic #160, G8)

**Entwurf:** `docs/artifacts/feat-168-einstiegstext/entwurf.html` (claude.ai: https://claude.ai/artifact/B8PxqeKpYiA9Ph6vGTdMHV),
Bilder `img/entwurf-light.png`, `img/entwurf-dark.png`, Heute-Screenshots `img/heute-hell.png`/`heute-dunkel.png`.
Varianten: E1 Text in der Karte über dem Start-Knopf (Empfehlung) vs. E1-alt eigener „Ankommen“-Bildschirm nach Start;
E2 direkt in der Karte schreiben (Hinweis „✎ Einstiegstext hinzufügen“, Tastatur mit „Fertig“) vs. E2-alt Zeile „💬 Einstieg“
mit Blatt; E3 Text während der Dauer über dem Ring statt Titel „Meditation“ (Empfehlung, wie Epic-Entwurf A3) vs. E3-alt
nur vor dem Start. **PO-Freigabe 05.12.2026: E1 + E2 + E3** (Issue-Kommentar mit wörtlichen Texten).

### Affected Files
| Datei | Change | Inhalt |
|---|---|---|
| `Meditationstimer iOS/Tabs/MeditationTab.swift` | MODIFY | `@AppStorage("introText")`, Feld in `openMeditationCard` zwischen `bellRow` und Start, `@FocusState` + Fertig-Taste + `scrollDismissesKeyboard`, Fokus abgeben in `startOpenMeditation`; E3: Snapshot beim Start, `RunCard` zeigt Text statt Titel in Phase 1 |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | Hinweis „Add intro text“ / „Einstiegstext hinzufügen“, „Done“ prüfen (DE+EN) |
| `LeanHealthTimerUITests/IntroTextUITests.swift` | CREATE | Launch-Arg `-introText`, Anzeige in Karte, Eingabe, leer = Hinweis, Sitzung zeigt Text |
| `LeanHealthTimerTests/…` | CREATE (klein) | reine Logik: Text trimmen/leer, Zeichengrenze (z. B. `IntroText.normalized`) |
| `openspec/specs/features/meditation-timer.md` | MODIFY | Requirement „Intro Text“ |

### Scope / Risk
- E1+E2+E3: ca. 50–65 App-LoC, 2 App-Dateien; deutlich unter 250. E1-alt (Ankommen-Bildschirm) ca. 100–130 LoC, kollidiert mit
  Vorlauf-Countdown und verzögert den Start → nicht empfohlen.
- Risiko niedrig: isolierte Karte, neuer Key, Standard leer = Verhalten wie heute.

### Technical Approach
- Speicherung `@AppStorage("introText") String = ""` wie `bellEveryMinutes`; Brücke `FlowSpec(meditationMinutes:bellEveryMinutes:)`
  **nicht** erweitern (kein Leser, toter Code); später, wenn Meditationen als FlowSpec gespeichert werden, wird der Text `text`
  des ersten Schritts (ADR 0001).
- `TextField(axis: .vertical)`, `lineLimit(1...3)`, Zeichengrenze 140 per `onChange`; Anzeige nur, wenn getrimmt nicht leer.
- Tastatur: `@FocusState`, Toolbar-Taste „Fertig“, `.scrollDismissesKeyboard(.interactively)`; beim Start Fokus abgeben.
- E3: Text beim Start sichern (wie `bellEverySnapshot`), `RunCard` Titel in Phase 1 = Text (lineLimit 3, minimumScaleFactor).
- Kennungen: `meditation.introText` (Feld/Anzeige), `meditation.runIntro` (laufende Sitzung).

### Dependencies
- #167 erledigt. Watch/Live Activity unberührt (teilen nur phase1/phase2Minutes). Claude-Lieferung nicht im Umfang.

### Open Questions
- keine (PO hat E1+E2+E3 am 05.12.2026 freigegeben).
