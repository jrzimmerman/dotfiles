# Dotfiles

This repository backs up machine configuration as partial baselines. Merge these settings into the machine's files; never copy the baselines over them. Never copy this AGENTS.md into the home folder.

Keep every Codex and Pi OpenAI model at a 272,000-token context window to stay under OpenAI's 272K long-context pricing tier. Set `model_context_window = 272000` in `.codex/config.toml` and explicit per-model overrides in `.pi/agent/models.json`.

Leave LazyVim's `lazy-lock.json` and `lazyvim.json` out of this repository.
