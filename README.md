# RPG Craft server (NeoForge 1.21.1)

Docker setup for the RPG Craft modpack. It uses [itzg/minecraft-server](https://docker-minecraft-server.readthedocs.io/).
On startup it installs NeoForge 21.1.268 and downloads every mod in `pack/manifest.json` from CurseForge.
It skips known client-only mods and copies `config/` into the server.

## Layout

| Path | What | In git |
|---|---|---|
| `docker-compose.yml` | server and backup containers | yes |
| `pack/manifest.json` | mod list (CurseForge IDs) | yes |
| `config/` | mod configs, copied to the server on every start | yes |
| `.env.example` | settings template | yes |
| `.env` | real settings and RCON password | **no** |
| `data/` | world, mods, libraries, logs | **no** |
| `backups/` | world backups (every 6 h, kept for 7 days) | **no** |

## First install (on the VPS)

```bash
git clone <your-repo> rpgcraft && cd rpgcraft
./setup.sh
docker compose logs -f mc    # wait for: Done (xx s)! For help, type "help"
```

The first start takes 5–10 minutes while about 120 mods download.

### Network / domain
- Minecraft uses raw TCP on **25565**. It does **not** go through your website's reverse proxy.
- DNS: add an `A` record `mc.yourdomain.com` pointing to the VPS IP. Players then connect to `mc.yourdomain.com`.
- Open TCP 25565 in the VPS provider's firewall, if it has one. Docker bypasses ufw.

## Day to day

```bash
docker exec -it rpgcraft rcon-cli        # console: whitelist add Steve, op Steve, list, ...
docker compose logs -f mc                # live log
docker compose restart mc                # restart
docker compose down                      # stop all
```

### Changing configs / settings
1. Edit `config/...` on your PC, then commit and push.
2. On the VPS: `git pull && docker compose up -d && docker compose restart mc`

Settings in `.env` (RAM, whitelist, MOTD, etc.) are VPS-only. Edit the file, then run `docker compose up -d`.

### Configs stored inside the world
Some mods keep their settings in `data/world/serverconfig/*-server.toml` instead of `config/`.
To control those from git:
1. Create a `defaultconfigs/` folder with the file.
2. Mount it to `/data/defaultconfigs`.

NeoForge copies `defaultconfigs/` only when a **new** world is created.

## Troubleshooting

- **Crash on startup mentioning a client class** (`net.minecraft.client...`, sodium, xaero, ...):
  1. Find the mod in `pack/modlist.html` and get its slug from its CurseForge URL.
  2. Add the slug to `CF_EXCLUDE_MODS` in `.env`.
  3. Run `docker compose up -d`.
- **Not enough memory**: raise `MAX_MEMORY` in `.env`. Leave room for the website and the OS.
- **Reset the world** (destructive): `docker compose down && rm -rf data/world && mkdir data/world && docker compose up -d`
  Always recreate `data/world` yourself before starting. Otherwise Docker creates it owned by root (because `datapacks/` is mounted inside it) and the server can't save.

## Datapacks
`datapacks/` is mounted into the world's `datapacks` folder.
- `artificers-fix`: Artificers 1.20.0 lists a removed item (`flaming_metal_jacket`) in its `artificers:ammo` tag. That empties the tag, so the Arrow Bundle of Plenty accepts nothing. This pack replaces the tag with plain arrows.

## Restoring a backup
```bash
docker compose stop mc
ls backups/                                        # pick an archive
tar -xzf backups/<file>.tgz -C data/               # overwrites world files
docker compose start mc
```

## Players
Players need the same modpack, with the same mod versions as the server.
1. Run `./make-client-zip.sh` to build `dist/RPG-Craft-client.zip` from `pack/` and `config/`.
2. Send the zip to players. Rebuild and resend it whenever you change mods or configs.
3. Players import it:
   - **CurseForge app**: Minecraft → *Create Custom Profile* → *Import* → pick the zip.
   - **Prism Launcher**: *Add Instance* → *Import* → pick the zip.
     Prism may list a few mods it isn't allowed to download. Click each link, download the file, and Prism picks it up.
4. Give the game 6–8 GB of RAM in the launcher's instance settings.
5. Use a real Microsoft account, not an offline profile.
