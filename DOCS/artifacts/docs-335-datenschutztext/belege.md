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
| Serien, selbstfüllende Tage, Summen aus dem App-Tagebuch der letzten 90 Tage, nicht aus Health (#337, Wortlaut freigegeben 2026-12-20) | `HabitSourceLoader.diary`, `TranscriptBuilder.readCurrent`, Vorgabe in `ClaudeSync.init` |
| Sendezeitpunkte | `ClaudeSyncTrigger.swift` |
| Wünsche als Text | `server/migrations/004_wishes.sql`, `server/src/mcp.ts:205` |
| Zufällige Kennung der Installation | `DeviceIdentity.swift`, `ServiceClient.swift:90`, `server/src/app-routes.ts:60` |
| Trennen löscht alles; Widerruf bei Apple ist nur ein Versuch (`server/src/auth.ts`, `revokeAfterDelete`); Abmelden löscht nur die Sitzung | `server/src/accounts.ts:93,117-126`, `AccountState.swift:73,96` |
| Protokolle: IP, Adresse, Zeit, Antwortcode, App-/Browserkennung; 14 Tage | `henemm-infra/nginx/nginx.conf:40` (Standardformat „combined“), live gelesen 2026-12-19; nginx `rotate 14` (Issue-Kommentar 2026-12-19) |
| Sicherungen verschlüsselt, höchstens etwa 29 Tage; Hetzner 7 Tage | `henemm-infra/docs/backup-offsite.md` (Tabelle oben, Abschnitt „Healthy Habits Haven“) |
| Sicherungen bleiben bei Ausfall länger | `henemm-infra/scripts/restic-prune-heimserver.sh` (`--keep-within`, zählt ab dem jüngsten Stand) |
| Nur die neueste Abschrift | `server/migrations/002_transcripts.sql` (Schlüssel `account_id`) |
| Abschrift geht auch ohne verbundenes Claude hinaus | `ClaudeSync.run` (prüft nur die Anmeldung) |
| Claude kann die Abschrift lesen, Daten gehen an Anthropic | `server/src/mcp.ts` (Lesewerkzeuge für den angemeldeten Claude-Zugang) |
| Lieferungen mit Inhalt, Verlauf, Ergebnis, Ablehnungsgrund bis zum Trennen | `server/migrations/003_deliveries.sql`, Löschen `server/src/accounts.ts:117-126` |
| Server bei Hetzner in Deutschland | `henemm-infra/docs/monitoring.md:111` (Standort Nürnberg) |
| Sicherungsrechner in Deutschland | eigener Heimserver, `henemm-infra/docs/backup-offsite.md`; Standort steht dort nicht, Angabe im freigegebenen Wortlaut vom 19.12.2026 |
| Fehlerprotokoll des Webservers: gleiche Frist | `/etc/logrotate.d/nginx` gilt für `*.log`, `rotate 14`, live gelesen 2026-12-20 |
| Protokollzeilen des Dienstes ohne personenbezogene Angaben | `server/src/main.ts:40-43` und alle Aufrufe (feste Ereignistexte), live ausgezählt 2026-12-20 |
