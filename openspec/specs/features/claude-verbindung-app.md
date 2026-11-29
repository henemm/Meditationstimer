# Spec: App verbindet sich mit dem Dienst – Anmeldung, Abgleich, Einstellungsseite (B2d, #57)

**Epic:** #44 · **Analyse:** `DOCS/context/analyse-51-57-claude-app.md` · **Dienst:** `openspec/specs/integrations/claude-dienst.md`,
`claude-anmeldung.md` · **Vorbild:** Loose Ends `LooseEnds/Claude/*` (nur lesen, Muster übernehmen)
**Stand:** 13.11.2026 · **Umsetzung:** am Mac (Swift), hier nur Spezifikation

## Leitlinie (PO 13.11.2026)

Wie Loose Ends, so einfach wie möglich: Das iPhone ist die Wahrheit; die App schickt eine Kopie (Abschrift) an den Dienst und holt
Claudes Lieferungen ab. Die Bausteine von Loose Ends werden übernommen und nur umbenannt.

## Verhalten

1. **Schalter:** Info-Schlüssel `HHClaudeEnabled` (Bool, Vorgabe aus). Eingeschaltet in Debug-Bauten und unter Tests; die
   Store-Version zeigt nichts von der Verbindung. Dienstadresse `HHServiceURL` = `https://habits.henemm.com` (nur https).
2. **Anmelden mit Apple** (wie Loose Ends `AccountState`, `Nonce`): ohne Scopes; Apple bekommt den SHA-256 der Nonce, der Dienst den
   Rohwert; `POST /auth/apple {identityToken, nonce, code}` → `sessionToken`, im Schlüsselbund dieses Geräts (`KeychainSessionStore`).
   Antworten: 401 „Dieses Apple-Konto ist nicht zugelassen“, 503 „Dienst gerade nicht erreichbar, später erneut“.
3. **Abgleich** (`ClaudeSync`) beim Start und beim Wechsel in den Vordergrund, ausgelöst im App-Struct über `.task` und
   `scenePhase` (kein eigener Auslöser-Typ), nur mit Sitzung, unter Tests stumm:
   1. Lieferungen abholen (`POST /app/deliveries/claim`, Kopf `X-Device` = Geräte-UUID aus dem Schlüsselbund), jede mit #51 anwenden
      und das Ergebnis melden (`POST /app/deliveries/result`); höchstens 15 je Durchlauf.
   2. Danach die Abschrift senden (`POST /app/transcript`), **Fassung 1** (`Contracts/transcript/transcript-v1.schema.json`):
      Übungen, Programme, Atemübungen mit Herkunft, letzte 50 Lieferergebnisse. Nichts anderes (Datenschutzgrenze, Konzept 7).
      Fassung 2 (Verlauf) kommt mit #59. **Stand 2026-11-29:** Die App sendet seit #59 Fassung 2
      (`transcript-v2.schema.json`): zusätzlich Verlauf der letzten 90 Tage (Meditation, Workout, Atemübung, höchstens 1000
      Einheiten, Rückmeldung nur bei Workouts) und Serien (aktuell, längste); Details `DOCS/specs/features/feature-59-abschrift-v2.md`.
   Jeder Fehler beendet den Durchlauf still; 401 meldet ab.
4. **Einstellungsseite „Claude-Verbindung“** (Link in den Einstellungen, nur bei eingeschaltetem Schalter): Anmelden/Abmelden,
   Zeitpunkt des letzten Abgleichs, „Verbindung trennen“ mit Rückfrage (`POST /auth/delete`; Geliefertes bleibt auf dem iPhone).
5. **Entitlement:** Sign in with Apple für `henemm.Meditationstimer-iOS` (Portal und Datei, siehe Runbook Schritt 2 in henemm-infra).

## Tests (am Mac, zuerst rot)

- Schalter: Vorgabe aus, Release-Bau zeigt keinen Eintrag; Debug/Test an.
- Anmeldung, Abmelden, Trennen mit einer Transport-Attrappe (wie Loose Ends `HTTPTransport`): richtige Pfade, Körper, Statusbehandlung;
  Sitzung im Schlüsselbund (Attrappe), nie im Klartext gespeichert oder geloggt.
- Abgleich: Abholen → Anwenden → Melden → Abschrift, Höchstzahl, Abbruch bei Fehler, 401 meldet ab.
- Abschrift: aus festen Beständen erzeugt und gegen eingecheckte Goldendateien verglichen; die Goldendateien prüft die Contracts-CI mit
  dem Schema (`transcript-v1.schema.json`) — eine einzige Quelle der Regeln.
- UI-Test der Einstellungsseite mit Stand-in statt echtem Apple-Dialog. Echte Anmeldung erst nach der Inbetriebnahme (#56) und nur auf
  Hennings „jetzt ist ein Test möglich“.

## Schnitte (je ≤ 4–5 Dateien, ~250 Zeilen)

1. Schalter, Nonce, Schlüsselbund, Geräte-UUID (übernommen aus Loose Ends). **Erledigt 23.11.2026**
   (`docs/specs/features/feature-57-s1-bausteine.md`, noch nicht verdrahtet). Abweichungen: Der Schalter braucht keinen
   Info-Plist-Eintrag (an im Debug-Bau und unter `enable-testing`, im Release nur bei echtem Bool `HHClaudeEnabled`);
   `InMemorySessionStore` und das Entitlement Sign in with Apple wandern nach Schnitt 2; Sitzung und Geräte-UUID teilen
   die Abfrage-Hilfe `KeychainEntry`.
2. `ServiceClient` und `AccountState` (übernommen, Pfade angepasst), dazu `InMemorySessionStore`. Wegen der
   Zeilengrenze in zwei Runden: **2a** `ServiceClient` (nur Auth-Routen `/auth/apple`, `/auth/logout`, `/auth/delete`)
   und `InMemorySessionStore` (`docs/specs/features/feature-57-s2-serviceclient.md`), **2b** `AccountState` ohne
   `withSession` (das kommt mit Schnitt 4). Das Entitlement Sign in with Apple wandert nach Schnitt 5.
   **Erledigt 24.11.2026** (2a: `feature-57-s2-serviceclient.md`; 2b: `docs/specs/features/feature-57-s2b-accountstate.md`,
   157 Zeilen statt Zielwert 125–140, noch nicht verdrahtet).
3. Abschrift Fassung 1 + Goldendateien + CI-Schritt. **Erledigt 24.11.2026** (`DOCS/specs/features/feature-57-s3-abschrift.md`, noch nicht verdrahtet).
   Seit 2026-11-29 ersetzt durch Fassung 2 (#59, `DOCS/specs/features/feature-59-abschrift-v2.md`); die App baut kein Fassung 1 mehr.
4. Abgleich und Auslöser (Start und Vordergrund), in den App-Start eingehängt; dazu `withSession` und die
   Lieferungs-Routen des `ServiceClient`. **Erledigt 24.11.2026** (`DOCS/specs/features/feature-57-s4-abgleich.md`,
   ohne Sitzung stumm, unter Tests aus). Abweichungen: Das Entitlement Sign in with Apple wandert nach Schnitt 5
   (der Abgleich braucht es nicht); `lastSnapshotAt` beim Abmelden löschen ebenfalls Schnitt 5.
5. Einstellungsseite mit Texten DE/EN und UI-Test; dazu das Entitlement Sign in with Apple, zusammen mit dem
   Portal-Schritt aus #56 (Fähigkeit an der App-ID), damit Gerätebauten aus Xcode nicht an einem Profil ohne die
   Fähigkeit scheitern, und das Löschen von `lastSnapshotAt` bei Abmelden und Konto löschen. Wegen der Zeilengrenze
   in zwei Runden: **5a** eigene Seite „Claude-Verbindung“ (Anmelden mit Apple bzw. Stand-in unter Tests, letzter
   Abgleich, Abmelden, Verbindung trennen mit Rückfrage), ein gemeinsames `AccountState` im App-Struct, `lastSnapshotAt`
   löschen bei Sitzungsende (Abmelden, Trennen, 401), Entitlement (`DOCS/specs/features/feature-57-s5-einstellungen.md`);
   **5b** gestrichen (PO 2026-11-26): keine Lieferliste und kein „Was Claude sieht“ in der App. Bestätigt wird im
   Gespräch mit Claude; Geliefertes erscheint und wird gelöscht wie jeder andere Baustein, mehr nicht.
