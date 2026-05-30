#!/usr/bin/env bash
# greenroom bootstrap — idempotent. Installs the codeband + jam stack and wires up
# the shared codeband home. Safe to re-run. macOS only.
#
# Keys are passed via env (the /greenroom skill collects them from the user):
#   BAND_API_KEY=band_u_...   ANTHROPIC_API_KEY=sk-ant-...   OPENAI_API_KEY=sk-...
# Optional env:
#   CB_HOME      (default ~/projects/codeband)
#   INIT_REPO    (repo to seed cb init with; re-pointed per run anyway)
set -uo pipefail

CB_HOME="${CB_HOME:-$HOME/projects/codeband}"
INIT_REPO="${INIT_REPO:-https://github.com/octocat/Hello-World.git}"

log(){ printf '\033[36m[greenroom-setup]\033[0m %s\n' "$*"; }
warn(){ printf '\033[33m[greenroom-setup] WARN:\033[0m %s\n' "$*" >&2; }
die(){ printf '\033[31m[greenroom-setup] ERROR:\033[0m %s\n' "$*" >&2; exit 1; }

# ---- platform + package manager ------------------------------------------
[ "$(uname)" = "Darwin" ] || die "This bootstrap targets macOS. On Linux, install uv/gh/codex/jam/codeband manually then re-run."
command -v brew >/dev/null || die "Homebrew not found. Install from https://brew.sh and re-run."

# ---- CLI tools (install only what's missing) ------------------------------
command -v uv   >/dev/null || { log "installing uv";   brew install uv   || die "uv install failed"; }
command -v gh   >/dev/null || { log "installing gh";   brew install gh   || die "gh install failed"; }
command -v codex>/dev/null || { log "installing codex";brew install codex|| die "codex install failed"; }
command -v jam  >/dev/null || { log "installing jam";  brew install ed-lepedus-thenvoi/tap/jam || die "jam install failed"; }
command -v claude>/dev/null|| { log "installing Claude Code"; brew install --cask claude-code || warn "could not auto-install Claude Code — install it manually"; }

# codeband (public PyPI via uv tool)
if ! command -v codeband >/dev/null; then
  log "installing codeband"; uv tool install codeband || die "codeband install failed"
fi
# make sure uv tool bin is on PATH for this script
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH";; esac
command -v codeband >/dev/null || die "codeband installed but not on PATH (expected ~/.local/bin). Add ~/.local/bin to PATH."

# ---- gh auth --------------------------------------------------------------
gh auth status >/dev/null 2>&1 || die "gh is not authenticated. Run 'gh auth login' then re-run /greenroom."

# ---- keys -----------------------------------------------------------------
[ -n "${BAND_API_KEY:-}" ]      || die "BAND_API_KEY not provided (need your Band user key, band_u_...)."
[ -n "${ANTHROPIC_API_KEY:-}" ] || die "ANTHROPIC_API_KEY not provided."
[ -n "${OPENAI_API_KEY:-}" ]    || die "OPENAI_API_KEY not provided."
case "$BAND_API_KEY" in band_u_*) ;; *) warn "BAND_API_KEY doesn't start with 'band_u_' — make sure it's your USER key, not an agent (band_a_) key.";; esac

# ---- jam profile ----------------------------------------------------------
if jam whoami >/dev/null 2>&1; then
  log "jam profile already configured ($(jam whoami 2>/dev/null | head -1))"
else
  log "configuring jam profile"
  jam init --user-api-key "$BAND_API_KEY" || die "jam init failed — check the Band user key."
fi

# ---- codeband home --------------------------------------------------------
mkdir -p "$CB_HOME"
if [ ! -f "$CB_HOME/codeband.yaml" ]; then
  log "initializing codeband home at $CB_HOME (repo will be re-pointed per run)"
  ( cd "$CB_HOME" && codeband init --repo "$INIT_REPO" ) || die "cb init failed"
fi

# write/refresh .env with the provided keys (cb subcommands auto-load this)
log "writing $CB_HOME/.env"
umask 077
cat > "$CB_HOME/.env" <<EOF
BAND_API_KEY=$BAND_API_KEY
ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY
OPENAI_API_KEY=$OPENAI_API_KEY
EOF

# register the 8 Band agents (idempotent — skips if already registered)
if [ ! -f "$CB_HOME/agent_config.yaml" ]; then
  log "registering 8 Band agents (cb setup-agents)"
  ( cd "$CB_HOME" && codeband setup-agents ) || die "cb setup-agents failed (Band key valid? free tier allows up to 10 agents)."
else
  log "agents already registered (agent_config.yaml present)"
fi

# ---- verify ---------------------------------------------------------------
log "running cb doctor"
( cd "$CB_HOME" && codeband doctor --dir . ) || warn "cb doctor reported issues — review above."

log "DONE. Stack ready. Home: $CB_HOME"
