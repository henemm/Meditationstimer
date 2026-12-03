# API-Festlegungen aus den RED-Tests (#164)
Von den Tests vorausgesetzt, in der Spec teils nicht namentlich festgelegt:
- `enum BreathDisplay: String, Codable { case rings, circle }` (top-level, Typ-Ort AtemView.swift; `AtemView.Preset` ist in `enum AtemView` verschachtelt)
- `AtemView.Preset.display: BreathDisplay?` (var, letztes Feld); Init `display: BreathDisplay? = nil` nach `sections:`; nil wird nicht kodiert, `.circle` als "circle"
- `AtemView.circleScale(cue: StepCue, fraction: Double, untilTap: Bool) -> Double` (static; min 0.35, max 1.0, Klemmung, untilTap vor cue)
- `AtemView.circleOpacity(cue: StepCue, fraction: Double, untilTap: Bool) -> Double` (static; in der Spec nicht benannt, Test setzt: == circleScale)
- `AtemView.circleWord(for: StepCue) -> String` (static): Lokalisierungsschluessel "Inhale" / "Hold" (holdIn und holdOut) / "Exhale"
- `applyBreath`: Update uebernimmt `display` der alten Vorgabe, neue Vorgabe nil (Test ruft `apply(...)`)
Lokalisierung: "Inhale" (DE Einatmen) und "Exhale" (DE Ausatmen) existieren in Localizable.xcstrings; "Hold" fehlt (neu: DE Halten, EN Hold); neu: "Display"/"Darstellung", "Rings"/"Ringe", "Circle"/"Kreis" (Schluessel frei, UI-Test erwartet deutsche Beschriftung "Ringe"/"Kreis").
Kennungen (UI): `atem.editor.display` (Segment-Picker; Segmente als Buttons "Ringe"/"Kreis", `isSelected` zeigt Auswahl), `atem.session.circle`, `atem.session.circleWord` (Label enthaelt "Einatmen" in der ersten Phase), `atem.session.phaseRing`, `atem.session.phaseIcon` (nur Ringe-Modus), bestehend `atem.session.roundLabel/holdTimer/holdTap/heldLabel`.
Hinweis: `run-uitests.sh` baut auch das Unit-Target; UI-Tests laufen erst, wenn die Unit-Tests kompilieren.
Hinweis UI-Tests: Der Umschalter muss im Editor per Scrollen erreichbar sein (laut Spec direkt unter "Name", also ohne Scrollen sichtbar).
