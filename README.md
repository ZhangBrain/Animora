# Animora

AI-powered animation DSL generator + Flutter authoring studio.

This monorepo contains two pieces that talk to each other over a local
WebSocket:

- **`agent_service/`** — Node.js / TypeScript service that turns a natural
  language prompt into a structured animation plan (scenes, objects,
  timeline actions). Talks to an LLM provider to do the generation.
- **`studio/`** — Flutter desktop app (macOS / iOS / Android / ...). Hosts
  the authoring UI, auto-starts `agent_service` on launch, and connects
  to it over `ws://localhost:30011`.

## Quick start

```bash
# 1. Backend
cd agent_service
cp .env.example .env          # then edit .env to set your API key
npm install
npm run dev                   # starts on :30011

# 2. Studio (in a second terminal)
cd studio
flutter pub get
flutter run -d macos          # auto-spawns agent_service if not running
```

The studio's `AgentServiceManager` probes `http://localhost:30011/health`
on startup. If the service isn't there it spawns it itself — you don't
need to start it manually unless you want to.

## Architecture

```
┌──────────────────┐  WebSocket (ws://localhost:30011)  ┌────────────────────┐
│  Flutter Studio  │ ◄────────────────────────────────► │  agent_service     │
│  (lib/state,     │  JSON envelopes: type discriminator │  (Node + ts-node)  │
│   lib/services)  │                                    │                    │
└──────────────────┘                                    └────────┬───────────┘
                                                                  │ HTTPS
                                                                  ▼
                                                          ┌──────────────┐
                                                          │  LLM Provider│
                                                          │  (MiniMax /  │
                                                          │   Anthropic) │
                                                          └──────────────┘
```

### Wire format

Every message is a JSON object with a `type` discriminator. See
`agent_service/src/socket/socket_server.ts` for the canonical contract;
`studio/lib/models/agent_models.dart` mirrors it on the client side.

**Studio → Agent** (requests):
- `generate.animation` — produce a full plan from a prompt
- `edit.animation` — apply a JSON-Patch to an existing plan
- `repair.plan` — fix a plan that failed validation
- `rewrite.copy` — regenerate the copy/text in a plan
- `cancel.request` — abort an in-flight request
- `ping` — liveness

**Agent → Studio** (events):
- `agent.ready` — welcome / pong
- `agent.progress` — `{stage, message}` updates
- `agent.plan.generated` — full plan payload
- `agent.dsl.patch` — incremental patch
- `agent.done` / `agent.error` / `agent.cancelled` — terminal

## Configuration

`agent_service/.env` (gitignored) is the source of truth for backend
config. Copy from `.env.example`:

| Var | Purpose |
| --- | --- |
| `MINIMAX_API_KEY` | MiniMax / Anthropic-compatible API key |
| `MINIMAX_MODEL` | Model name (e.g. `MiniMax-M2.7-highspeed`) |
| `MINIMAX_BASE_URL` | Override the API base URL |
| `ANTHROPIC_API_KEY` | Alternative to MiniMax — native Anthropic key |
| `AGENT_SERVICE_PORT` | Port the service listens on (default `30011`) |

The studio reads `AGENT_SERVICE_URL` and `AGENT_SERVICE_DIR` from the
environment if set, otherwise it expects the service to be a sibling
directory (`../agent_service`) on the default port.

## Project layout

```
Animora/
├── README.md                ← you are here
├── .gitignore               ← excludes .env, node_modules, build/, ...
├── agent_service/           ← Node 18+, TypeScript, ws, zod
│   ├── src/
│   │   ├── graph/           ← AnimationGraph state machine + validators
│   │   ├── llm/             ← LLM client (MiniMax / Anthropic)
│   │   ├── prompts/         ← prompt templates
│   │   ├── schemas/         ← Zod schemas (wire format)
│   │   ├── socket/          ← WebSocket server
│   │   ├── validators/      ← plan / DSL validation
│   │   └── index.ts         ← entry point
│   └── test/                ← vitest
└── studio/                  ← Flutter 3.35+, Dart 3.9
    ├── lib/
    │   ├── main.dart
    │   ├── models/          ← AgentEnvelope, GenerateAnimationRequest, ...
    │   ├── services/        ← AgentServiceManager, AgentSocketService
    │   ├── state/           ← AgentState (ChangeNotifier)
    │   └── screens/         ← HomeScreen
    └── integration_test/    ← end-to-end socket test
```

## Development

```bash
# Run the integration test (auto-spawns agent_service, drives a full
# generate.animation request through the real socket layer)
cd studio
dart run integration_test/socket_integration_test.dart

# Backend tests
cd agent_service
npm test
```

## License

Private / unreleased.
