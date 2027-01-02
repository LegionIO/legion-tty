# Changelog

## [0.5.7] - 2027-01-02

### Fixed
- Provider diagnostics let canonical routing select the model instead of pinning a configured default, and report the selected model without retrying another inference path on failure.
- Model picker selections preserve the chosen provider and explicit model preference, leaving model selection dynamic instead of using configured defaults or provider names as models.

## [0.5.6] - 2026-07-02

### Changed
- **Probes route through identity provider extensions** — `Background::KerberosProbe` now resolves the principal via `lex-identity-kerberos` `Helpers::Resolver` when loaded, falling back to inline `klist` parsing for TTY-only mode. `Background::GitHubProbe` now resolves its token via `lex-identity-github` `Helpers::TokenResolver` when loaded, falling back to the inline env-var + `gh` CLI path. Both degrade gracefully when the identity gems are unavailable (closes #26)

## [0.5.5] - 2026-07-02

### Fixed
- **Teams onboarding auth crash** — onboarding no longer requires the deleted `lex-microsoft_teams` `Helpers::TokenCache` / `Helpers::BrowserAuth`, which were migrated to `lex-identity-entra`. `build_teams_browser_auth`, `store_teams_token`, and `teams_already_authenticated?` now route through `Legion::Extensions::Identity::Entra::Helpers::{BrowserAuth,TokenManager,Scopes}`, matching the entra delegated CLI login flow (closes #29)

## [0.5.4] - 2026-04-28

### Fixed
- **LLM provider probe routing** — `Background::LlmProbe` now validates enabled providers through `Legion::LLM.ask` with the configured provider/model instead of calling RubyLLM directly.
- **Extension catalog provider stack** — the extensions screen now categorizes native `lex-llm-*` provider gems as AI extensions and shows `lex-llm-gateway` as legacy compatibility instead of an active Core extension.
- **Future native LLM providers** — the extensions screen now classifies future `lex-llm-*` provider gems as AI automatically while preserving `lex-llm-gateway` as Legacy.
- **Development dependency cleanup** — removed the stale direct `ruby_llm` Gemfile dependency so local TTY development follows the Legion-native LLM path.

## [0.5.3] - 2026-04-20

### Fixed
- **Scroll performance** — `MessageStream` now caches rendered lines per message keyed on `(object_id, content_hash, role, width, reactions, annotations, tags, pinned)`; cache invalidates automatically on content change (streaming), display option change, or width change — markdown re-parsing only runs for new/changed messages (closes #23)
- **Input coalescing** — `App#run_loop` drains all queued keys before the next `render_frame`, so rapid typing no longer triggers O(total-messages) renders per keystroke (closes #23)
- **PgUp/PgDn scroll step** — now scrolls by half-viewport (`(height-3)/2`) instead of a fixed 10 lines, matching Ctrl+B/Ctrl+F behavior (closes #23)

## [0.5.1] - 2026-04-18

### Fixed
- **Alternate screen buffer** — `App#run_loop` now enables `\e[?1049h` on startup and `\e[?1049l` on shutdown so the TUI no longer pollutes shell scrollback and the prior shell session is restored on exit (closes #20)
- **Mouse wheel scroll** — enabled SGR mouse tracking (`\e[?1000h` + `\e[?1006h`) and routed wheel-up/wheel-down events to `MessageStream#scroll_up` / `#scroll_down` with 3-line increments (closes #20)
- **Vim-style scroll bindings** — added `Ctrl+B` (half-page up) and `Ctrl+F` (half-page down) on the Chat screen; wired `Home` / `End` to jump-to-top / jump-to-bottom when the input bar is empty (closes #20)
- **Scroll hint in status bar** — `scroll_segment` now shows directional arrows (`↑↓ scroll` or `↑ scroll`) alongside the position counter when content overflows the viewport (closes #20)
- **Help text updated** — added scroll binding reference line to the help overlay

## [0.5.0] - 2026-04-17

### Added
- **`Legion::Tools::Registry` integration** — `/tools` now queries `Legion::Tools::Registry.all_tools` to display registered tool names, descriptions, MCP tiers, and deferred status; falls back to gem scan when Registry is unavailable (closes #15)
- **`/tool <name> [json-args]`** — new slash command to invoke any registered tool directly from chat; tries local Registry first, falls back to `DaemonClient.run_tool` (closes #15)
- **Tool schemas in inference** — `build_tool_schemas` passes always-loaded tool schemas to every `DaemonClient.inference` call so the LLM can use registered tools (closes #15)
- **TriggerIndex intent routing** — when `Legion::Tools::TriggerIndex` is non-empty and a user message matches a registered trigger word, routes to `Legion::Tools::Do.call` directly without an LLM round-trip (closes #15)
- **`DaemonClient.run_tool`** — new method: `POST /api/tools/run`; returns `{status: :ok/:error/:unavailable}` (closes #15)
- **`/skills`** — new slash command: lists all registered `Legion::LLM::Skills` with namespace, trigger type, trigger words, and description (closes #16)
- **`/skills load <path>`** — loads a `.md` skill file at runtime via `Legion::LLM::Skills::DiskLoader` (closes #16)
- **`/skills run <namespace>:<name>`** — invokes a registered skill and shows its injected content (closes #16)
- **`/apollo query/ingest/graph/status/autoingest`** — new slash command family for the `Legion::Apollo` knowledge store: semantic query with confidence-ranked results, content ingestion, graph traversal by entity ID, and live status (closes #17)
- **Apollo dashboard panel** — System Info panel on the dashboard now shows `Apollo: started/transport/data` availability (closes #17)
- **`Legion::TTY::NotificationGate`** — new module wrapping `Legion::Gaia::NotificationGate`; `status_bar.notify` now gates `info`/`success`/`warning` notifications through Gaia's presence, behavioral, and schedule evaluators; `error` level always delivers (closes #18)
- **`/gaia status`** — shows Gaia NotificationGate evaluator state: presence, arousal score, and quiet-hours status (closes #18)
- **`/gaia presence <status>`** — sets user presence (`Available`, `DoNotDisturb`, `Away`, etc.) for the session, controlling notification threshold (closes #18)
- **`/context` auto-inject skills** — `/context` output now includes auto-inject skill names when `Legion::LLM::Skills::Registry` is available (closes #16)
- **Debug mode skill count** — status bar debug segment shows `skills:N` when `Legion::LLM::Skills::Registry` is available (closes #16)

### Changed
- `handle_tools` refactored into `handle_tools_registry` + `handle_tools_gem_scan` helpers for clarity

## [0.4.42] - 2026-04-08

### Changed
- `DaemonClient` now uses `Legion::Logging::Helper` (structured logging via `log.info`/`log.debug`) instead of inline `Legion::Logging.method if defined?` guards for all logging and exception handling
- Bumped `legion-logging` minimum dependency from `>= 1.2.8` to `>= 1.5.0` to use `handle_exception` from `Legion::Logging::Helper`
- Extracted `store_manifest` and `parse_inference_response` private helpers to reduce method complexity in `fetch_manifest` and `inference`

### Fixed
- `KerberosProbe#days_in_month` used `Time.new(year, month, -1)` which raises `ArgumentError` for day `-1`; replaced with `Date.new(year, month, -1).day` (correct Ruby idiom for last day of month)

## [0.4.41] - 2026-03-31

### Added
- `KeybindingManager`: context-aware keybinding system with named contexts (`global`, `chat`, `dashboard`, `extensions`, `config`, `command_palette`, `session_picker`, `history`), chord sequence support (`@pending_chord` state machine), `resolve(key, active_contexts:)` method, and user-customizable overrides via `~/.legionio/keybindings.json` (closes #10)
- `Legion::TTY::Notify`: OS-level terminal notification module with auto-detection of iTerm2 (OSC 9), Kitty (`kitten notify`), Ghostty (OSC 99), Linux (`notify-send`), macOS (`osascript`), and bell fallback; settings integration via `notifications.terminal.enabled` / `notifications.terminal.backend` (closes #11)

### Changed
- `SessionStore#load` now normalizes both TTY v1 format and CLI legacy format (RubyLLM `model`+`stats`+`summary` fields) into a canonical `{ role: :symbol, content:, tool_panels: [] }` shape; fills in default `version`, `metadata`, `name`, and `saved_at` when absent (closes #9)
- `SessionStore::SESSION_DIR` confirmed as `~/.legionio/sessions/` (no legacy `~/.legion/` references)

## [0.4.40] - 2026-03-28

### Changed
- All LLM calls in the chat screen now route exclusively through the LegionIO daemon API (`POST /api/llm/inference`) via `Legion::TTY::DaemonClient.inference`
- Removed soft fallback to raw RubyLLM (`send_via_direct` / `@llm_chat.ask`) — if the daemon is not running, a clear error is displayed: "LegionIO daemon is not running. Start it with: legionio start"
- Fixed `send_via_daemon`: was calling `Legion::LLM.ask` (which never returns `{status: :done}`) and falling through to direct on every call; now calls `DaemonClient.inference` with the full conversation history
- Fixed `daemon_available?`: was checking `Legion::LLM::DaemonClient` (an unrelated module); now calls `Legion::TTY::DaemonClient.available?` directly
- `try_settings_llm` in `App` no longer creates a raw `Legion::LLM.chat` session; daemon availability is logged instead
- System prompt is now injected per-request as part of the messages array sent to `/api/llm/inference`, not pre-set on a session object
- Added `DaemonClient.inference` method: `POST /api/llm/inference` with messages array, tools, model, provider; returns `{status: :ok/:error/:unavailable, data:}`
- Added `build_inference_messages`: assembles system + conversation history + current message for the inference call
- Added `track_inference_tokens`: tracks input/output tokens from the `data` hash returned by `/api/llm/inference`

## [0.4.39] - 2026-03-28

### Fixed
- Onboarding wizard now installs GAIA cognitive extension gems when waking GAIA: after the daemon starts (or is already running), `offer_gaia_gems` checks for the 21 agentic/GAIA-tier gems via `Gem::Specification.find_by_name` and prompts the user to install any that are missing
- `LlmProbe` now returns `:configured` status (instead of `:error`) when a provider is enabled but the ping fails (e.g. Vault-injected providers unknown to `apply_provider_config`); these providers are shown with a key icon and "configured, not validated" label and are selectable as the default when no fully-validated `:ok` providers exist
- `LlmProbe` accepts a `wait_queue:` argument so it waits for the bootstrap config thread to complete before probing, ensuring Vault-sourced provider settings are written to `~/.legionio/settings/llm.json` first
- `select_provider_default` falls back to `:configured` providers when no `:ok` providers exist, so Vault-resolved providers are usable as the chat default

## [0.4.38] - 2026-03-26

### Added
- `build_system_prompt` injects a live self-awareness section from `lex-agentic-self` Metacognition when the gem is loaded; guarded with a `defined?` check and `rescue StandardError` so chat is unaffected if the module is absent or raises; narrative is stripped and capped at 2000 chars to prevent prompt bloat

## [0.4.37] - 2026-03-26

### Fixed
- Token tracking uses `model_id` from RubyLLM::Message response (was incorrectly checking non-existent `model` method)
- Initialize TokenTracker with actual model from LLM chat session when available
- Guard against blank `model_id` in `track_response_tokens` — a nil `model_id` no longer overwrites the previously-set model with an empty string

### Added
- Daemon path token tracking via `track_daemon_tokens` (reads `meta[:tokens_in]`/`meta[:tokens_out]` from daemon response)
- Extracted `update_status_bar_tokens` helper to DRY up status bar updates after tracking

## [0.4.36] - 2026-03-26

### Changed
- Rebuild rendering engine with raw-mode event loop replacing synchronous readline blocking
- App#run_loop uses character-by-character input via IO.select + $stdin.raw with manual escape sequence parsing
- Differential rendering compares frame buffers line-by-line to eliminate screen flicker
- Overlay compositing renders TTY::Box frames centered over screen content, persists until Escape
- Key normalization maps raw escape sequences and control chars to symbols for dispatch
- InputBar rewritten with handle_key line buffer for non-blocking single-key processing
- Chat screen uses render/handle_input contract with page_up/page_down scroll
- Streaming flag enables 50ms refresh during LLM streaming for responsive re-rendering
- Hotkeys now use normalized symbol keys (:ctrl_d, :ctrl_l, :ctrl_k, :ctrl_s)
- Screens (Dashboard, Extensions, Config) driven by App event loop instead of standalone blocking loops

## [0.4.35] - 2026-03-25

### Changed
- Guard bootsnap behind `LEGION_BOOTSNAP=true` env var in `exe/legion-tty`, default to disabled

## [0.4.34] - 2026-03-24

### Fixed
- Remove `caller:` from `send_via_daemon` since `Legion::LLM.ask` has a fixed signature and does not accept keyword arguments

## [0.4.33] - 2026-03-23

### Changed
- Add `caller:` identity to direct streaming LLM path in `try_settings_llm`

## [0.4.32] - 2026-03-23

### Changed
- Add `caller:` identity to daemon path LLM call in `send_via_daemon`

## [0.4.31] - 2026-03-22

### Changed
- Update gemspec dependency version constraints: `legion-json >= 1.2.0`, `legion-logging >= 1.2.8`

## [0.4.30] - 2026-03-22

### Fixed
- Add `Legion::Logging.debug/warn` to all previously silent rescue blocks across lib/ files
- Add rubocop disable/enable directives for Metrics cops on methods whose complexity increased from logging additions

## [0.4.29] - 2026-03-20

### Fixed
- RuboCop `Style/SingleArgumentDig` offense in onboarding teams detection
- RuboCop `Layout/LineLength` offense in onboarding teams spec

## [0.4.28] - 2026-03-19

### Added
- `Legion::TTY::DaemonClient` module for daemon-first manifest fetching, intent matching, and LLM routing
- Manifest caching to `~/.legionio/catalog.json` with intent confidence threshold matching
- `chat` method for daemon-routed LLM requests via `/api/llm/chat`

## [0.4.27] - 2026-03-19

### Added
- `/transform <op>` command: apply string transformations (upcase/downcase/reverse/strip/squeeze) to last assistant message
- `/concat` command: concatenate all assistant messages into a single system message
- `/split <N> [pattern]` command: split a message at index N by pattern (default: paragraph break)
- `/swap <A> <B>` command: swap two messages by index
- `/prefix [text|clear]` command: set/show/clear auto-prefix for outgoing messages
- `/suffix [text|clear]` command: set/show/clear auto-suffix for outgoing messages
- `/timer <seconds> [message] | cancel` command: countdown timer with background thread and status bar notification
- `/notify <message>` command: send a manual toast notification to status bar
- `apply_message_decorators` method: prepends prefix and appends suffix to user messages before LLM send

### Changed
- Total slash commands: 115
- Total specs: 1817 examples, 150 files

## [0.4.26] - 2026-03-19

### Added
- `/goto <N>` command: jump to specific message by index
- `/inject <role> <text>` command: inject a message with specific role (user/assistant/system)
- `/stopwatch [start|stop|lap|reset]` command: built-in stopwatch with MM:SS.ms format
- `/ago <N>` command: show what was said N messages ago

### Changed
- Updated README.md and CLAUDE.md to reflect 107 slash commands, 1732 specs, 146 files

## [0.4.25] - 2026-03-19

### Added
- `/ask <question>` command: quick concise Q&A mode (instructs LLM to answer in one paragraph)
- `/define <term>` command: ask LLM for a concise definition
- `/status` command: comprehensive view of all 18 toggleable modes and settings
- `/prefs [key] [value]` command: persistent user preferences in `~/.legionio/prefs.json`
- `/about` command: show legion-tty name, version, author, license, GitHub URL
- `/commands [pattern]` command: list all slash commands with optional pattern filter and count

### Changed
- Total slash commands: 103 (milestone)

## [0.4.24] - 2026-03-19

### Added
- `/mark <label>` command: insert named markers/bookmarks in conversation, list all markers
- `/freq` command: word frequency analysis with top 20 words (excludes stop words)
- `/draft <text>` command: save text to draft buffer, show/clear/send draft
- `/revise <text>` command: replace content of last user message
- `/color [on|off]` command: toggle colorized output (strip ANSI codes when off)
- `/timestamps [on|off]` command: toggle timestamp display on messages
- `/top` command: scroll to top of message history
- `/bottom` command: scroll to bottom of message history
- `/head [N]` command: peek at first N messages (default 5)
- `/tail [N]` command: peek at last N messages (default 5)

## [0.4.23] - 2026-03-19

### Added
- `/wrap [N|off]` command: set custom word wrap width for message display
- `/number [on|off]` command: toggle message numbering with `[N]` prefix
- `/echo <text>` command: add user-defined system messages (notes/markers)
- `/env` command: show environment info (Ruby version, platform, terminal, PID, Legion gems)
- `/speak [on|off]` command: toggle text-to-speech for assistant messages (macOS only, via `say`)
- `/silent` command: toggle silent mode (responses tracked but not displayed), `[SILENT]` indicator
- `/ls [path]` command: list directory contents with directory markers
- `/pwd` command: show current working directory

## [0.4.22] - 2026-03-19

### Added
- `/truncate [N|off]` command: display-only truncation of long messages (preserves originals)
- `/archive [name]` command: archive session to `~/.legionio/archives/` with timestamp and start fresh
- `/archives` command: list all archived sessions with file sizes
- `/tee <path>` command: copy new messages to file in real-time (like Unix tee)
- `/pipe <command>` command: pipe last assistant response through a shell command
- `/calc <expression>` command: safe math expression evaluator with Math functions
- `/rand [N|min..max]` command: generate random numbers (float, integer, or range)

## [0.4.21] - 2026-03-19

### Added
- `/annotate [N] <text>` command: add notes/annotations to specific messages with timestamps
- `/annotations` command: list all annotated messages with their notes
- `/filter [role|tag|pinned|clear]` command: filter displayed messages by role, tag, or pinned status
- `/multiline` command: toggle multi-line input mode (submit with empty line)
- `/export yaml` format: export chat history as YAML alongside existing md/json/html formats
- Annotation rendering in message stream (displayed after reactions)
- `[ML]` status bar indicator for multi-line input mode

## [0.4.20] - 2026-03-19

### Added
- `/prompt save|load|list|delete` command: persist and reuse custom system prompts
- `/reset` command: reset session to clean state (clears messages, modes, aliases, macros)
- `/replace old >>> new` command: find and replace text across all messages
- `/highlight` command: highlight text patterns in message rendering with ANSI color

## [0.4.19] - 2026-03-19

### Added
- `/chain` command: send a sequence of pipe-separated prompts to the LLM sequentially
- `/info` command: comprehensive session info (modes, counts, aliases, snippets, macros, provider)
- `/scroll [top|bottom|N]` command: navigate to specific scroll position in message stream
- `/summary` command: generate a local conversation summary (topics, lengths, duration)

## [0.4.18] - 2026-03-19

### Added
- `/focus` command: toggle minimal UI mode (hides status bar for distraction-free writing)
- `/retry` command: resend last user message to LLM, replacing previous assistant response
- `/merge <session>` command: import messages from another saved session into current conversation
- `/sort [length|role]` command: display messages sorted by character length or grouped by role

## [0.4.17] - 2026-03-19

### Added
- `/template` command: 8 predefined prompt templates (explain, review, summarize, refactor, test, debug, translate, compare)
- `/fav` and `/favs` commands: persistent favorites saved to `~/.legionio/favorites.json`
- `/log [N]` command: view last N lines of boot log (default 20)
- `/version` command: show legion-tty version, Ruby version, and platform

## [0.4.16] - 2026-03-19

### Added
- Extensions screen category filter: 'f' cycles through Core/AI/Service/Agentic/Other, 'c' clears
- Config screen backup: 'b' creates .bak copy, auto-backup before edits
- `/repeat` command: re-execute the last slash command
- `/count <pattern>` command: count messages matching a pattern with per-role breakdown

## [0.4.15] - 2026-03-19

### Added
- `/autosave [N|off]` command: toggle periodic auto-save with configurable interval (default 60s)
- `/react <emoji>` command: add emoji reactions to messages (displayed in render)
- `/macro record|stop|play|list|delete` command: record and replay slash command sequences
- `/tag` and `/tags` commands: tag messages with labels, filter by tag, show tag statistics

## [0.4.14] - 2026-03-19

### Added
- LLM response timing: tracks elapsed time per response, shows notification, includes avg in `/stats`
- `/wc` command: word count statistics per role (user/assistant/system) with averages
- `/import <path>` command: import session from any JSON file path with validation
- `/mute` command: toggle system message display in chat (messages still tracked, just hidden)

## [0.4.13] - 2026-03-19

### Added
- Help overlay: `/help` now renders as a categorized overlay (SESSION/CHAT/LLM/NAV/DISPLAY/TOOLS) via screen manager
- Session message count in status bar ("N msgs" segment)
- `/welcome` command: redisplay the welcome message
- `/tips` command: show random usage tips (15 tips covering commands, hotkeys, features)

## [0.4.12] - 2026-03-19

### Added
- `/grep <pattern>` command: regex search across message history (case-insensitive, with RegexpError handling)
- `/time` command: display current date, time, and timezone

### Changed
- Refactored Chat screen into 6 concern modules (chat.rb 1220 -> 466 lines):
  - `chat/session_commands.rb` — save/load/sessions/delete/rename
  - `chat/export_commands.rb` — export/bookmark/html/json/markdown
  - `chat/message_commands.rb` — compact/copy/diff/search/grep/undo/pin/pins
  - `chat/ui_commands.rb` — help/clear/dashboard/hotkeys/palette/context/stats/debug/history/uptime/time
  - `chat/model_commands.rb` — model/system/personality switching
  - `chat/custom_commands.rb` — alias/snippet management

## [0.4.11] - 2026-03-19

### Added
- Dashboard LLM status panel: shows provider, model, started/daemon status with green/red icons
- Dashboard panel navigation: j/k/arrows to move between panels, 1-5 to jump, 'e' to open extensions
- `/uptime` command: show current chat session elapsed time
- `/bookmark` command: export all pinned messages to markdown file

## [0.4.10] - 2026-03-19

### Added
- `/context` command: display active session state summary (model, personality, plan mode, system prompt, session, message count, pinned count, token usage)
- `/alias` command: create short aliases for frequently used slash commands; aliases expand and re-dispatch transparently
- `/snippet save|load|list|delete <name>` command: save last assistant message as a named snippet, insert snippets as user messages, persist to `~/.legionio/snippets/`
- `/debug` command: toggle debug mode; adds `[DEBUG]` line to render output showing msgs/scroll/plan/personality/aliases/snippets/pinned counts; StatusBar shows `[DBG]` indicator

## [0.4.9] - 2026-03-19

### Added
- StatusBar notifications: transient toast-style messages with TTL expiry (wired to save/load/export/theme)
- `/undo` command: remove last user+assistant message pair
- `/history` command: show last 20 input entries
- `/pin` and `/pins` commands: pin important messages, view pinned list
- `/rename <name>` command: rename current session (deletes old, saves new)

## [0.4.8] - 2026-03-19

### Added
- `/export html` format: dark-theme HTML export with XSS-safe content escaping
- Extension homepage opener: press 'o' in extensions browser to open gem homepage in browser
- Config JSON validation: validates data before saving to prevent corrupt config files

## [0.4.7] - 2026-03-19

### Added
- Smart session auto-naming: generates slug from first user message instead of "default"
- Message timestamps: each message records creation time, displayed in user message headers
- Scroll position indicator in status bar (shows current/total when content is scrollable)

## [0.4.6] - 2026-03-19

### Added
- `/stats` command: show conversation statistics (message counts, characters, token summary)
- `/personality <style>` command: switch between default/concise/detailed/friendly/technical personas
- Notification component: transient message display with TTL expiry and level-based icons/colors

## [0.4.5] - 2026-03-19

### Added
- `/compact [N]` command: remove older messages, keep last N pairs (default 5)
- `/copy` command: copy last assistant response to clipboard (macOS pbcopy, Linux xclip)
- `/diff` command: show new messages since last session load
- Session load tracking: `@loaded_message_count` for diff comparison

## [0.4.4] - 2026-03-19

### Added
- Animated spinner in status bar thinking indicator (cycles through frames on each render)
- `/search <text>` command: case-insensitive search across chat message history
- `/theme <name>` command: switch between purple, green, blue, amber themes at runtime
- Chat input history: up/down arrow navigation through previous inputs (via TTY::Reader history_cycle)

## [0.4.3] - 2026-03-19

### Added
- Daemon-first chat routing: chat screen routes through LegionIO daemon when available
- `send_via_daemon` and `send_via_direct` methods with automatic fallback
- `daemon_available?` guard for `Legion::LLM::DaemonClient` presence

## [0.4.2] - 2026-03-19

### Added
- Multi-provider model switching: `/model <provider>` creates new Legion::LLM.chat instance
- Model picker integration: `open_model_picker` for interactive provider/model selection
- ToolPanel wiring in MessageStream: `add_tool_call`, `update_tool_call` methods
- Tool call rendering in chat messages (`:tool` role with panel display)

### Fixed
- Flaky table_view_spec: added explicit `require 'tty-table'` to prevent test ordering failures

## [0.4.1] - 2026-03-19

### Added
- Progress panel component wrapping tty-progressbar for long operations
- Tab completion for slash commands (type `/` + Tab to cycle through matches)
- InputBar now accepts `completions:` parameter for configurable auto-complete

### Changed
- README.md updated to reflect 0.4.x features, hotkeys, architecture
- CLAUDE.md updated to reflect current version, components, LLM integration notes

## [0.4.0] - 2026-03-19

### Fixed
- /model crash: empty or invalid model name no longer crashes the shell
- Removed all RubyLLM direct usage -- all LLM access goes through Legion::LLM exclusively
- Kerberos username key mismatch in vault auth pre-fill (was :samaccountname, now :username)
- Overlay rendering: help overlay now actually displays on screen
- Thinking indicator: status bar shows "thinking..." during LLM requests
- --skip-rain CLI option now forwarded to onboarding

### Added
- Per-model token pricing (Opus/Sonnet/Haiku, GPT-4o/4o-mini, Gemini Flash/Pro)
- Markdown rendering for assistant messages via TTY::Markdown
- /system command: set or override system prompt at runtime
- /delete command: delete saved sessions
- /plan command: toggle read-only bookmark mode with [PLAN] status indicator
- /palette command: fuzzy-search command palette for all commands, screens, sessions
- /extensions command: browse installed LEX gems by category
- /config command: view and edit ~/.legionio/settings/*.json files
- Command palette component with fuzzy search
- Model picker component for switching LLM providers
- Session picker component for quick session switching
- Table view component wrapping tty-table
- Extensions browser screen (grouped by core/agentic/service/AI/other)
- Config viewer/editor screen with vault:// masking
- Hotkeys: Ctrl+K (palette), Ctrl+S (sessions), Escape (back)
- Plan mode: bookmark messages without sending to LLM

### Changed
- Token tracker now uses per-model rates with provider fallback
- Hotkey ? removed (conflicted with typing questions)
- Help text updated with all new commands and hotkey reference

### Removed
- RubyLLM direct fallback in app.rb (PROVIDER_MAP, try_credentials_llm, configure_llm_provider)

## [0.3.1] - 2026-03-19

### Fixed
- LLM boot order: follow Legion::Service init sequence (logging -> settings -> crypt -> resolve_secrets -> LLM merge -> start) instead of ad-hoc loading
- TTY shell now correctly discovers LLM providers configured in ~/.legionio/settings/llm.json

### Added
- `boot_legion_subsystems` method mirrors Service.rb initialization order
- `settings_search_path` helper matching Service default config search paths

## [0.2.9] - 2026-03-18

### Fixed
- Chat LLM not configured: setup_llm now reads from Legion::Settings llm.json first, falls back to legacy credentials.json

## [0.2.8] - 2026-03-18

### Added
- Extension detection in onboarding: background scan via lex-detect during digital rain
- "hooking into X..." typed output for each discovered service
- Offers to install missing extensions when uninstalled gems are detected
- Graceful skip when lex-detect gem is not installed
- 7 new specs for extension detection and gem availability (381 total)

## [0.2.7] - 2026-03-18

### Added
- AWS Bedrock provider option in wizard prompt
- Skip for now option in provider selection (both static and dynamic paths)

## [0.2.6] - 2026-03-18

### Fixed
- Remove local path references from Gemfile (legionio, legion-rbac, lex-kerberos)

## [0.2.5] - 2026-03-18

### Added
- Bootstrap config auto-import: detects `LEGIONIO_BOOTSTRAP_CONFIG` env var during onboarding
- Fetches config from local file or HTTP/HTTPS URL (raw JSON or base64-encoded)
- Splits top-level keys into individual settings files (`~/.legionio/settings/{key}.json`)
- Deep merges with existing config files if present
- Bootstrap summary line in reveal box showing imported sections
- 14 new specs (374 total)

## [0.2.4] - 2026-03-18

### Added
- Cache service awakening: detects running Redis/Memcached, offers to activate if missing
- GAIA daemon discovery: checks for running legionio daemon, offers to start it
- Cinematic typed prompts: "extending neural pathways", "GAIA is awake", "cognitive threads synchronized"
- Cache and GAIA status lines in reveal summary box
- 46 new specs (360 total)

## [0.2.3] - 2026-03-18

### Added
- Vault LDAP auth step in onboarding: prompts to connect to configured vault clusters
- Default username from Kerberos samaccountname or `$USER`, hidden password input
- `WizardPrompt#ask_secret` (masked) and `#ask_with_default` methods
- Vault cluster connection status in reveal summary box
- 26 new specs for vault auth and wizard prompt methods

## [0.2.2] - 2026-03-18

### Added
- Dotfile scanning: gitconfig (name, email, signing key), JFrog CLI servers, Terraform credential hosts
- `Scanner#scan_dotfiles`, `#scan_gitconfig`, `#scan_jfrog`, `#scan_terraform` methods
- Onboarding reveal box now displays discovered dotfile configuration
- Specs for all dotfile scanning and summary display methods

## [0.2.1] - 2026-03-18

### Changed
- Onboarding replaces credential prompts with LLM provider auto-detection and ping-testing
- Shows green checkmark or red X with latency for each configured provider
- Auto-selects default provider or lets user choose if multiple are available

### Added
- `Background::LlmProbe` for async provider ping-testing during onboarding
- `WizardPrompt#display_provider_results` and `#select_default_provider` methods
- Bootsnap and YJIT startup optimizations in `exe/legion-tty`

## [0.2.0] - 2026-03-18

### Added
- Token tracker with per-provider pricing (claude, openai, gemini, azure, local)
- Session persistence (save/load/list/delete) via JSON in ~/.legionio/sessions/
- Operational dashboard screen with service status, extensions, system info, recent activity
- Hotkey system with register/handle pattern and Ctrl+D dashboard toggle
- Slash commands: /cost, /export, /tools, /model, /session, /dashboard, /hotkeys, /save, /load, /sessions
- LegionIO CLI integration via `legion tty` subcommand (autoloaded)
- Background environment rescan on second-run
- LLM setup with Legion::LLM and ruby_llm fallback
- Export to markdown and JSON formats
- README with feature comparison table (vs Claude Code, Codex CLI)
- 306 specs covering all components, screens, background probes, and integration

### Changed
- Chat screen now supports full slash command dispatch
- App orchestrator wires hotkeys, dashboard toggle, help overlay, and environment rescan

## [0.1.0] - 2026-03-17

### Added
- Initial gem scaffold
- Onboarding wizard with digital rain, identity detection, API key collection
- Chat screen with streaming LLM responses and message history
- Theme system with 17-shade purple palette and semantic colors
- Screen manager with push/pop stack pattern
- Components: DigitalRain, InputBar, MessageStream, StatusBar, ToolPanel, MarkdownView, WizardPrompt
- Background probes: Scanner (services, repos, configs), GitHubProbe, KerberosProbe
- Boot logger for startup diagnostics
