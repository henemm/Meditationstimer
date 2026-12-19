# Belege zum Datenschutztext (#335), gelesen auf 8a4d3f83

| Aussage | Beleg |
|---|---|
| Ohne Anmeldung kein Verkehr zum Dienst | `AccountState.withSession`, `ClaudeSync.run` (`notSignedIn`); einzige Netzadresse `ClaudeWiring.swift:5` |
| Schreiben und Lesen in Health | `Services/HealthKitManager.swift:95-124` |
| Herzfrequenz nur auf der Watch, während der Einheit | `Meditationstimer Watch App/ContentView.swift:166,175`, `Services/HeartRateStream.swift` |
| Watch meldet Beginn und Ende an das iPhone | `Meditationstimer Watch App/ContentView.swift:224-234`, `PhoneMindfulnessReceiver.swift` |
| Anmeldung ohne Name und E-Mail | `ClaudeSettingsView.swift`, `requestedScopes = []` |
| Konto: Apple-Kennung und Anlagezeit; Sitzung nur als Prüfsumme | `server/migrations/005_accounts.sql` |
| Sitzung endet nach 90 Tagen ohne Nutzung | `server/src/accounts.ts:77-85` |
| Apple-Zugangsmerkmal verschlüsselt | `server/src/apple-vault.ts:17` (AES-256-GCM) |
| Claude-Zugang nur als Prüfsumme | `server/src/oauth-adapter.ts` (`id_hash`) |
| Einheiten: 90 Tage, höchstens 1000; Bewertung und Notiz nur bei Workouts | `TranscriptBuilder.swift:215-238` |
| Serien aktuell und längste | `TranscriptBuilder.swift:52,102,244` |
| Gewohnheiten höchstens 50; Antworten 90 Tage nur bei Claude-Gewohnheiten | `HabitTranscript.swift:16-19,217,245,289` |
| Stufenpläne mit Stand, Notiz, Summen | `HabitTranscript.swift:52-57,129-130` |
| Erinnerungen | `ReminderTranscript.swift` |
| Serien, selbstfüllende Tage, Summen aus Health-Minuten der App | `StreakManager.swift:170`, `HabitSourceLoader.swift:18`, `HealthKitManager.swift:637` |
| Sendezeitpunkte | `ClaudeSyncTrigger.swift` |
| Wünsche als Text | `server/migrations/004_wishes.sql`, `server/src/mcp.ts:205` |
| Zufällige Kennung der Installation | `DeviceIdentity.swift`, `ServiceClient.swift:90`, `server/src/app-routes.ts:60` |
| Trennen löscht alles und widerruft bei Apple; Abmelden löscht nur die Sitzung | `server/src/accounts.ts:93,117-126`, `AccountState.swift:73,96` |
| Protokolle 14 Tage | nginx `rotate 14`, live gelesen (Issue-Kommentar 2026-12-19) |
| Sicherungen verschlüsselt, höchstens etwa 29 Tage; Hetzner 7 Tage | `henemm-infra/docs/backup-offsite.md` (Tabelle oben, Abschnitt „Healthy Habits Haven“) |
