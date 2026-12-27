# legion-tty

Rich terminal UI for the LegionIO async cognition engine. Provides onboarding wizard with identity detection, AI chat shell with streaming and 115 slash commands, operational dashboard with panel navigation, extensions browser, config editor, command palette, model/session pickers, theme selection, personality styles, snippets, aliases, macros, templates, debug mode, focus mode, session archiving, and persistent preferences using the tty-ruby gem ecosystem.

## Architecture

```
lib/legion/tty/
  app.rb              # Orchestrator: raw-mode event loop, differential rendering, key dispatch
  screen_manager.rb   # Push/pop screen stack, overlay, render queue
  hotkeys.rb          # Key binding registry
  session_store.rb    # JSON session persistence (~/.legionio/sessions/)
  daemon_client.rb    # HTTP client for LegionIO daemon REST API
  theme.rb            # 4 themes (purple/green/blue/amber) with 17-shade palettes
  screens/
    onboarding.rb     # First-run: rain -> intro -> wizard -> reveal
    chat.rb           # AI REPL: 115 slash commands, streaming, token tracking
    chat/             # Extracted command handlers (session, export, message, ui, model, custom)
    dashboard.rb      # Service/LLM status, extensions, system info, panel nav (j/k/1-5)
    extensions.rb     # LEX gem browser: category filter, detail view
    config.rb         # Settings viewer/editor with vault:// masking
  components/         # digital_rain, input_bar, message_stream, status_bar, tool_panel,
                      # markdown_view, wizard_prompt, token_tracker, command_palette,
                      # model_picker, session_picker, table_view, progress_panel, notification
  background/         # scanner, github_probe, kerberos_probe, bootstrap_config, llm_probe
```

## Key Design Decisions

- **Legion::LLM exclusively** -- no direct RubyLLM calls; `try_settings_llm` is the single LLM path
- `::Process` and `::JSON` must be explicit (namespace collision)
- Background probes use Thread + Queue pattern during onboarding
- Screen navigation: push/pop stack with overlay support; Escape pops/dismisses
- Chat commands extracted into concern modules (`include SessionCommands`, etc.)
- Daemon routing: routes through LegionIO daemon when available, falls back to direct
- If Legion::LLM unavailable, `@llm_chat = nil` -- chat works without LLM (commands still function)
- Hotkeys: Ctrl+D (dashboard), Ctrl+K (palette), Ctrl+S (session picker), Ctrl+L (refresh)
- CLI entry: `legion tty` subcommand in LegionIO CLI
