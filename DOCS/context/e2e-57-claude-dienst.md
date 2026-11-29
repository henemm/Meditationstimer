# Context: e2e-57-claude-dienst (#57 Ende-zu-Ende mit dem echten Dienst)

## Request Summary
Letzter offener Punkt von #57 („Fertig, wenn … Ende-zu-Ende mit dem echten Dienst im Simulator“). Kein neuer App-Code
geplant: Die Schnitte 1–5 sind gemergt (5b gestrichen, PO 2026-11-26). Nachzuweisen ist die geschlossene Kette
Claude-Konnektor → Dienst `https://habits.henemm.com` → App im Simulator (Debug-Bau) → Rückmeldung an den Dienst.

## Stand 2026-11-29 (geprüft in dieser Sitzung)
- **Konnektor lebt:** `Healthy_Habits.overview` antwortet in dieser Sitzung (Konto vorhanden, angemeldet als Henning).
  Meldung `no_transcript` („Es gibt noch keine Abschrift der App“), `waiting: 0`, 67 mitgelieferte Übungen, sonst 0.
  ⇒ Die App hat sich mit diesem Konto noch nie abgeglichen. Genau das ist der E2E-Nachweis.
- Dienst: `/health` 200, `/auth/apple` 401 auf Unsinn (Intake-Kommentar 2026-11-29 08:14 UTC).
- #56 (Dienst bereitstellen, Konnektor) noch OPEN; laut PO ist der Konnektor eingerichtet. `ALLOWED_APPLE_SUBS`-Fallback
  (L-AC-8b) gilt: Henning muss das erste Konto sein – ist es (overview liefert sein Konto).
- Simulator iPhone 17 Pro / iOS 27.2 gebootet; **kein Apple-Konto angemeldet** ⇒ native „Mit Apple anmelden“ geht erst,
  wenn Henning sich einmal mit seiner Apple-ID (dieselbe wie beim Konnektor, sonst andere `sub` = anderes Konto) im
  Simulator anmeldet. Zugangsdaten + 2FA ⇒ nur mit ihm.

## Related Files (nur lesen, keine Änderung geplant)
| Datei | Relevanz |
|------|-----------|
| `Meditationstimer iOS/Claude/ClaudeWiring.swift` | Im Debug-Bau immer an; Dienst-Vorgabe `https://habits.henemm.com`; Stand-in nur unter `enable-testing` ⇒ E2E-Lauf **ohne** `enable-testing` starten |
| `Meditationstimer iOS/Claude/AccountState.swift`, `ServiceClient.swift`, `KeychainSessionStore.swift` | Anmeldung, Sitzung im Schlüsselbund |
| `Meditationstimer iOS/Claude/ClaudeSync.swift` | Abgleich: abholen → anwenden → melden → Abschrift; Auslöser Start/Vordergrund |
| `Meditationstimer iOS/Claude/ClaudeSettingsView.swift` | Abschnitt „Claude-Verbindung“: Anmelden, letzter Abgleich, Verbindung trennen |
| `Meditationstimer iOS/Meditationstimer iOS.entitlements` | `com.apple.developer.applesignin` = Default vorhanden |
| `server/src/apple.ts` | Token-Prüfung: `aud` muss in `APPLE_CLIENT_IDS` stehen (Bundle-ID der App `henemm.Meditationstimer-iOS`) |
| `docs/context/feature-57-s4-abgleich.md` | Dienstvertrag der drei App-Routen |

## Ablauf des Nachweises (Plan aus Intake)
1. App (Debug) im Simulator bauen und installieren, ohne Testargumente starten – vor dem Ruf an Henning.
2. Henning: Apple-ID im Simulator anmelden, in der App „Claude-Verbindung“ → „Mit Apple anmelden“.
3. Danach prüfbar ohne Henning: `overview` zeigt Abschrift (Meldung `no_transcript` weg); Lieferung eines Test-Workouts per
   `exercise_define` (vorher Bauplan `forms`/`catalog` lesen, Wortlaut nicht mit Henning nötig? → Regel 3 des Konnektors:
   vor jedem Liefern bestätigen lassen); App in den Vordergrund ⇒ `delivery_status` `accepted`, Workout in der App sichtbar,
   „letzter Abgleich“ in den Einstellungen gesetzt. Screenshots als Beleg ins Issue.
4. Testlieferung danach mit `item_withdraw` zurückziehen bzw. Henning löscht wie andere Workouts (Konnektor löscht nie).

## Dependencies
- Upstream: Dienst (#56, henemm-infra), Konnektor in Claude, Apple-Konto im Simulator.
- Downstream: Abschluss #57 → nächstes Teil von Epic #44.

## Risks
- Sign in with Apple im Simulator hängt teils / Fehler 1000 (Apple-Foren thread/676571, thread/837902). Ausweg: iPhone –
  nur auf Hennings Wort „jetzt ist ein Test möglich“.
- Falsche Apple-ID im Simulator ⇒ zweites Konto; durch `ALLOWED_APPLE_SUBS` ggf. abgewiesen (Fallback: Liste evtl. schon gesetzt).
- `aud`-Abweichung (Bundle-ID nicht in `APPLE_CLIENT_IDS`) ⇒ 401 bei Anmeldung; vorher auf dem Server prüfbar (Namen, kein Inhalt).
- Abgleich-Auslöser unter Tests stumm – E2E-Start darf kein `enable-testing` tragen.
- Bei Erfolg entstehen echte Daten in Hennings Konto (Abschrift, Testlieferung) – Testlieferung klar benennen und zurückziehen.

## Analysis

**Type:** Verifikation (Feature-Abschluss #57), kein neuer App-Code. Bewusst ohne Explore-/Plan-Teilagenten analysiert:
alle betroffenen Teile sind gemergt und in den Schnitt-Kontexten beschrieben; offen ist nur der echte Durchlauf
(Aufwand angemessen, PO 2026-11-27).

**Affected Files:** keine Änderung geplant. Neu nur der Beleg: `docs/artifacts/e2e-57-claude-dienst/` (Screenshots) und
Kommentar am Issue.

**Geprüfte Kette im Code (Debug-Bau, Start ohne Testargumente):**
- `ClaudeWiring.makeAccount` → im Debug immer an, echter Dienst `https://habits.henemm.com`, Schlüsselbund, echter Apple-Knopf.
- `Meditationstimer_iOSApp` Z. 97/99: Abgleich beim Start (`.task`) und bei `scenePhase == .active`; stumm nur unter
  `enable-testing`/XCTest.
- `ClaudeSettingsView`: Anmelden startet **keinen** Abgleich. Nach der Anmeldung braucht es einen Wechsel in den
  Vordergrund oder Neustart – deckt sich mit „erscheint beim nächsten Öffnen“ (Issue). Im Durchlauf: App per Home-Geste
  verlassen und wieder öffnen (simctl), dann „letzter Abgleich“ prüfen. Kein Defekt, aber im Bericht erwähnen.

**Technical Approach (Nachweis-Schritte):**
1. Debug-Bau iPhone 17 Pro / iOS 27.2 bauen, installieren, ohne Argumente starten (vor dem Ruf an Henning).
2. Henning: Apple-ID in den Simulator-Einstellungen, dann in der App „Claude-Verbindung“ → „Mit Apple anmelden“.
3. App in den Hintergrund und zurück ⇒ erster Abgleich: Abschrift beim Dienst (`overview` ohne `no_transcript`),
   „Letzter Abgleich“ gesetzt (Screenshot).
4. Testlieferung (eine Übung, Name klar als Test) per Konnektor, Wortlaut vorher von Henning bestätigen lassen
   (Konnektor-Regel 3); App erneut in den Vordergrund ⇒ `delivery_status` = accepted, Übung in der App sichtbar (Screenshot).
5. Testlieferung mit `item_withdraw` zurückziehen, Rückzug im nächsten Abgleich prüfen.

**Scope/Risk:** Niedrig für die App (nichts wird geändert). Mittel für den Ablauf: Sign in with Apple im Simulator ist
laut Apple-Foren unzuverlässig (Fehler 1000 / hängt).

**Alternativen:**
- (A, empfohlen) Simulator mit Hennings Apple-ID – so verlangt es die Definition of Done.
- (B) iPhone statt Simulator – zuverlässiger für Sign in with Apple, aber nur auf Hennings Wort; kippt „im Simulator“ der DoD.
- (C) Teil-E2E ohne Apple: Abholen/Melden/Abschrift mit einer per Server-Werkzeug ausgestellten Sitzung – umgeht genau die
  Anmeldung, die der riskanteste Teil ist; nur als Rückfall, falls A und B scheitern.

**Open Questions:** keine an den PO vor der Spec; der Termin mit Henning (Apple-ID-Eingabe) wird nach Freigabe der Spec
vorbereitet und erst gerufen, wenn alles startklar ist.

## Stand Übergabe (29.11.2026 10:15 MEZ)
- Durchlauf AC-1 bis AC-4 gefahren, Beleg `DOCS/artifacts/e2e-57-claude-dienst/green-durchlauf.txt` + Screenshots 01/02
  (Ordner gitignored), Ergebnis als Issue-Kommentar #57 (issuecomment-7253590549).
- AC-3-Befund „Einzelübung in der App nicht sichtbar“: PO entschied „in der Übungsauswahl“ → eigenes Ticket #141.
  AC-3 gilt für #57 als erfüllt auf Datenebene (accepted + im App-Zustand); Sichtbarkeit = #141.
- Kleiner Befund (ohne Ticket, PO nicht gefragt): offene Seite „Claude“ aktualisiert „Letzter Abgleich“ nicht.
- Henning ist im Simulator iPhone 17 Pro mit seiner Apple-ID und in der App angemeldet – nicht abmelden.
- Offen im Workflow: AC-5 Unit-Suite (qa_gate --run) als GREEN-Artefakt, auto-green, Adversary-Dialog (Spec-Punkte gegen
  Beleg), Validate, Spec/Kontext/Briefing sichern (Commit war vor Adversary gesperrt), PR + Merge, #57 schließen.
