# greenroom

A Claude Code plugin that runs a [`codeband`](https://github.com/thenvoi/codeband) multi-agent coding swarm (Claude + Codex) against the repo your Claude Code session is in — with **your session as the sole coordinator**. You talk to Claude in natural language; Claude talks to the swarm on the [Band](https://band.ai) platform via [`jam`](https://github.com/ed-lepedus-thenvoi/jam).

## What `/greenroom <task>` does

1. **First run only** — bootstraps the whole stack idempotently (installs `uv`, `gh`, `codex`, `jam`, and `codeband`; configures your `jam` profile; creates the codeband home; registers the 8 Band agents). You only provide three keys.
2. Re-points the codeband home at the **current repo** (works on `origin`/pushed state).
3. Brings your session online as its **own Band agent** via `jam onboard`.
4. **Creates the task room with your session's own agent key**, adds the 8 codeband agents, and sends the task — so your session is `task.owner` and the Conductor reports back to *you*.
5. Arms two persistent **`Monitor`s** — one on the Band inbox (auto-wakes Claude on every swarm message, no polling) and one on `cb pending` (so the PR is announced the moment it opens, regardless of whether the Conductor remembers to @mention you).
6. From there Claude relays progress, surfaces approvals, and announces the PR URL — you never touch `cb feed` or the Band UI.

## Prerequisites

Just three keys (Claude collects them on first run):

- a **Band user API key** (`band_u_…`) — make a free account at https://app.band.ai
- an `ANTHROPIC_API_KEY`
- an `OPENAI_API_KEY`

…plus an authenticated `gh` (`gh auth login`) and Homebrew on macOS. Everything else is installed for you by the bundled `scripts/setup.sh`.

> **Platform note:** the bootstrap currently targets macOS (Homebrew). On Linux, install `uv`, `gh`, `codex`, `jam`, and `codeband` yourself, then `/greenroom` runs the same.

## Install

```bash
claude plugin marketplace add ed-lepedus-thenvoi/jam-marketplace
claude plugin install greenroom@jam-marketplace
```

Or, if you have `jam` installed:

```bash
jam plugin install
```

## Usage

From inside any git repo:

```
/greenroom Add a dark-mode toggle to the settings page and open a PR
```

To stop a run: `kill $(cat ~/projects/codeband/.ensemble/run.pid)` and `jam daemon stop`.

See [`skills/greenroom/SKILL.md`](skills/greenroom/SKILL.md) for the full procedure Claude follows.
