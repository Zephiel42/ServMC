#!/usr/bin/env bash
# First-time setup + start for the RPG Craft server.
# Safe to re-run: it never overwrites an existing .env or touches the world.
set -euo pipefail
cd "$(dirname "$0")"

say()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!! \033[0m %s\n' "$*"; }
die()  { printf '\033[1;31mxx \033[0m %s\n' "$*" >&2; exit 1; }

# --- 1. Requirements -------------------------------------------------------
command -v docker >/dev/null || die "docker is not installed"
docker compose version >/dev/null 2>&1 || die "'docker compose' (v2 plugin) is not available"
[[ -f pack/manifest.json ]] || die "pack/manifest.json is missing"
[[ -d config ]] || die "config/ is missing"

# --- 2. .env -----------------------------------------------------------------
set_env() { # set_env KEY VALUE  (values here are simple: letters, digits, _ , ,)
  sed -i "s|^$1=.*|$1=$2|" .env
}

if [[ ! -f .env ]]; then
  say "Creating .env from .env.example"
  cp .env.example .env
  chmod 600 .env
  set_env UID "$(id -u)"
  set_env GID "$(id -g)"
  set_env RCON_PASSWORD "$(LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32)"

  if [[ -t 0 ]]; then
    read -rp "Minecraft usernames to whitelist (comma separated, empty = open server): " wl
    wl="${wl// /}"
    if [[ -n "$wl" ]]; then
      [[ "$wl" =~ ^[A-Za-z0-9_,]+$ ]] || die "usernames may only contain letters, digits, _ and commas"
      set_env ENABLE_WHITELIST true
      set_env WHITELIST "$wl"
    fi
    read -rp "Operator (admin) usernames (comma separated, empty = none): " ops
    ops="${ops// /}"
    if [[ -n "$ops" ]]; then
      [[ "$ops" =~ ^[A-Za-z0-9_,]+$ ]] || die "usernames may only contain letters, digits, _ and commas"
      set_env OPS "$ops"
    fi
  fi
  say ".env created (edit it any time, then: docker compose up -d)"
else
  say ".env already exists, keeping it"
fi

# --- 3. Folders owned by the current user (the container runs as UID/GID) ----
mkdir -p data/world backups   # data/world must exist before Docker mounts datapacks/ into it

# --- 4. Port check -------------------------------------------------------------
if command -v ss >/dev/null && ss -ltn 2>/dev/null | grep -q ':25565 '; then
  if ! docker ps --format '{{.Names}}' | grep -qx rpgcraft; then
    warn "Something else is already listening on port 25565"
  fi
fi

# --- 5. Start ----------------------------------------------------------------
say "Pulling images"
docker compose pull
say "Starting server (first start downloads NeoForge + ~120 mods, give it 5-10 min)"
docker compose up -d

cat <<'EOF'

Done. Useful commands:
  docker compose logs -f mc          follow the server log (wait for "Done (..s)!")
  docker exec -it rpgcraft rcon-cli  server console (whitelist add X, op X, stop...)
  docker compose restart mc          restart
  docker compose down                stop everything

Update after changing the repo:   git pull && docker compose up -d && docker compose restart mc
Remember: open TCP 25565 in your VPS provider's firewall (web panel), if it has one.
(Docker-published ports bypass ufw, so ufw needs no rule.)
EOF
