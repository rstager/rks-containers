#!/bin/bash
# =============================================================================
# entrypoint.sh — Baked into Docker image.
# Bootstraps /working volume: clones/pulls repo, sets up /data symlink,
# then hands off to /working/REPO_NAME/startup.sh.
#
# Environment variables (set in pod config or cloud-gpu.json):
#   REPO_NAME        - repo directory name under /working (e.g. autoresearch)
#   GITHUB_REPO      - GitHub repo path (e.g. rstager/autoresearch)
#   DATA_PERSISTENT  - "true" = /data → /working/data | "false" = /data on root fs
# =============================================================================
set -euo pipefail

REPO_NAME="${REPO_NAME:-}"
GITHUB_REPO="${GITHUB_REPO:-}"
DATA_PERSISTENT="${DATA_PERSISTENT:-true}"
WORKING_DIR="/working"

echo "[entrypoint] Starting at $(date)"

# Use the venv baked into the image — ensures uv run works from /working at runtime
export UV_PROJECT_ENVIRONMENT=/opt/venv

# --- Validate required env vars ---
if [ -z "$REPO_NAME" ] || [ -z "$GITHUB_REPO" ]; then
    echo "[entrypoint] ERROR: REPO_NAME and GITHUB_REPO must be set as environment variables"
    tail -f /dev/null
    exit 1
fi

REPO_DIR="$WORKING_DIR/$REPO_NAME"

# --- Verify /working is mounted ---
if [ ! -d "$WORKING_DIR" ]; then
    echo "[entrypoint] ERROR: /working volume not mounted — keeping alive for debug"
    tail -f /dev/null
    exit 1
fi

# --- Clone or pull repo ---
if [ ! -d "$REPO_DIR/.git" ]; then
    echo "[entrypoint] Cloning https://github.com/$GITHUB_REPO → $REPO_DIR"
    git clone "https://github.com/$GITHUB_REPO.git" "$REPO_DIR"
else
    echo "[entrypoint] Updating $REPO_DIR"
    git -C "$REPO_DIR" pull --ff-only || echo "[entrypoint] WARNING: git pull failed, using existing code"
fi

# --- Set up /data ---
if [ "$DATA_PERSISTENT" = "true" ]; then
    echo "[entrypoint] /data → /working/data (persistent)"
    mkdir -p "$WORKING_DIR/data"
    ln -sfn "$WORKING_DIR/data" /data
else
    echo "[entrypoint] /data on container root (ephemeral)"
    mkdir -p /data
fi

# --- Set up /scratch ---
mkdir -p /scratch/tmp /scratch/compile
echo "[entrypoint] /scratch ready (ephemeral)"

# --- Install project-specific dependencies ---
export UV_CACHE_DIR="${UV_CACHE_DIR:-/working/.uv-cache}"
mkdir -p "$UV_CACHE_DIR"
echo "[entrypoint] Running uv sync (project-specific packages)..."
cd "$REPO_DIR"
uv sync --frozen --no-install-project 2>&1 | sed 's/^/[entrypoint:uv] /'
echo "[entrypoint] uv sync complete"

# --- Hand off to repo's startup.sh ---
STARTUP="$REPO_DIR/startup.sh"
if [ -f "$STARTUP" ]; then
    chmod +x "$STARTUP"
    echo "[entrypoint] Handing off to $STARTUP"
    exec bash "$STARTUP"
else
    echo "[entrypoint] WARNING: $STARTUP not found — keeping alive for debug"
    tail -f /dev/null
fi
