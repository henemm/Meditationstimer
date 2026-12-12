# #294 – Nachweis im Betrieb (12.12.2026, 19:47–20:05 MEZ)

Ohne Hennings Konto, ohne Gerät, am Betrieb nur Aufrufe ohne Anmeldung. `state` und `code_challenge` gekürzt (…); keine Zugangsdaten.

## AC-11 Ausrollen
`henemm-infra/scripts/deploy-habits.sh` (henemm-infra#661, PR henemm-infra#662), HH_COMMIT `4bc736559a1730ece1a76a47b23a66235eb5465b` (Merge von #296), davor `fb4a94d`.
Ausgabe: `Quelle auf 4bc7365…` · `baue habits-server:4bc7365` · `/health 200: {"status":"ok","db":"up","migrated":true,…}` · `fertig: habits-server:4bc7365`.

## AC-12 `/oauth/auth` ohne Konto (Client-ID `https://claude.ai/oauth/claude-code-client-metadata`, PKCE S256)
Vorher (fb4a94d): `http://127.0.0.1:6276/callback` → 400, `http://localhost:51234/callback` → 400.
Nachher (4bc7365):

| redirect_uri | Status |
|---|---|
| `http://localhost/callback` | 303 |
| `http://localhost:51234/callback` | 303 |
| `http://127.0.0.1:6276/callback` | 303 |
| `http://127.0.0.1:6276/other` | 400 |
| `http://localhost.evil.example/callback` | 400 |
| `http://127.0.0.1@evil.example/callback` | 400 |
| `https://evil.example/callback` | 400 |
| `http://LOCALHOST:5000/callback` | 400 |
| claude.ai: `https://claude.ai/api/mcp/auth_callback` (Client `…/mcp-oauth-client-metadata`) | 303 |

303 führt nach `https://habits.henemm.com/oauth/interaction/…`, von dort 303 nach `https://appleid.apple.com/auth/authorize` (client_id `henemm.habits.web`).

## AC-15 Echtes Claude Code (2.1.332)
`claude mcp add --transport http --scope local hh-probe-294 https://habits.henemm.com/mcp`, dann `claude mcp login --no-browser hh-probe-294` (Wegwerf-Ordner, Eintrag danach entfernt).
Gesendet: `https://habits.henemm.com/oauth/auth?response_type=code&client_id=https%3A%2F%2Fclaude.ai%2Foauth%2Fclaude-code-client-metadata&code_challenge=…&code_challenge_method=S256&redirect_uri=http%3A%2F%2Flocalhost%3A61409%2Fcallback&state=…&resource=https%3A%2F%2Fhabits.henemm.com%2Fmcp`
- Rücksprung: Host **`localhost`** (nicht `127.0.0.1`), freier Port (hier 61409), Pfad `/callback`; Abweichung von der Annahme „127.0.0.1“ gedeckt durch die Tests `oauth-provider: loopback-port …` (localhost und 127.0.0.1) und die Probe oben.
- Ablauf: `/oauth/auth` 303 → `/oauth/interaction/…` 303 → `appleid.apple.com/auth/authorize` 200. Ende an der Apple-Seite, keine Eingabe.

## AC-14 MCP Inspector 2.19.0
```bash
MCP_AUTO_OPEN_ENABLED=true npx -y @modelcontextprotocol/inspector@2.19.0 --cli https://habits.henemm.com/mcp --transport http \
  --client-metadata-url https://claude.ai/oauth/claude-code-client-metadata --callback-url http://localhost:6276/callback \
  --method initialize --output <ordner>/init.json
```
Hier ohne Browser: `open` im PATH durch ein Protokollskript ersetzt. Geöffnet: `…/oauth/auth?…&redirect_uri=http%3A%2F%2Flocalhost%3A6276%2Fcallback&…&resource=https%3A%2F%2Fhabits.henemm.com%2Fmcp` → 303 → interaction 303 → Apple 200.

## AC-17 Grenze
Die Apple-Anmeldung selbst (Eingabe bei Apple, Rückkehr in den Dienst, Token, Konto) bleibt bis zum Gerätelauf ungeprüft; beide Läufe enden an der Apple-Anmeldeseite.
