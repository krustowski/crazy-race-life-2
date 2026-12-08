# Web Portal

The portal puts the gamemode's data on the web: statistics and live server information, a map of everything the gamemode places in San Andreas, and this documentation. It is four small services, kept in their own repository, [crl2-web-portal](https://github.com/krustowski/crl2-web-portal); this page is what the gamemode side needs to know about it. Three of them read the same SQLite database the gamemode writes. They only ever read it, through a local copy each keeps, taken again whenever the file changes: on r2's network disk a single query costs over a second, while copying the whole file costs about one. They never touch a running game.

| Service | Source | Serves | Port |
|---|---|---|---|
| gateway | `gateway/` | sign-in, the landing page (the live server, your standing on the leaderboards, the hall of fame), and the only way in to the other three | 8080 |
| statsui | `statsui/` | `/stats/`: leaderboards, the economy, live server info over the SA-MP query protocol, the RCON console | 8081 |
| mapui | `mapui/` | `/map/`: every place the gamemode puts on the map with its details, map-side stats, and the live layer | 8082 |
| docs | `mkdocs.yml`, `docs/` here; `docker/docs.Dockerfile` there | `/docs/`: this site, built with MkDocs | 8083 |

statsui and mapui have no authentication of their own. The gateway checks every request, then passes it on with who is asking (`X-CRL2-User`, `X-CRL2-Admin-Level`) and drops any such headers the client sent. The backends must therefore never be reachable any other way: bind them to loopback, or keep them on the stack's internal network.

## Who can see what

Players sign in with their game nickname and password. The gateway checks these against `users` with the gamemode's own scheme (uppercase hex of `sha256(password + salt)`, as `SHA256_Hash` in `src/modules/auth.pwn`), so there is no separate portal account. A session lasts 8 hours (`GATEWAY_SESSION`).

| Path | Who |
|---|---|
| `/docs/`, `/login` | everyone, signed in or not |
| `/api/pulse`: whether the server is up, its hostname and gamemode, how many are playing | everyone; it is what a SA-MP server browser shows, and it carries no player names |
| `/`, `/stats/`, `/map/`, `/teams` (statsui's Teams tab) | any signed-in player, admin level 0 included |
| the RCON console and the server's raw log (`/stats/api/rcon`, `/stats/api/rcon/log`) | admin level 4 and up (`GATEWAY_MIN_ADMIN_RCON`) |
| the Tiki and Pumpkin spawns and the data disk spots on the map (`/map/api/prizes`, `/map/api/disks`) | admin level 4 and up (`GATEWAY_MIN_ADMIN_PRIZES`) |

Below the bar, the RCON console is hidden and the map simply draws no prizes and no disk spots. The admin level is read from `users.adminlvl` at sign-in and kept in the session, so a player whose level changes (see [Commands Reference](commands.md#rcon-level-5)) gets the new level after signing in again.

## The live layer

Given a live map to read, mapui draws every player and NPC as they move, and statsui shows what each of them is doing. statsui can also read the server's log for restarts, joins and leaves, and errors. The live map is a feature of r2's SA-MP server (`map_port` and `map_key` in its `SAMP.CFG`). open.mp has nothing like it, so against the open.mp server the live layer stays off. It is off whenever `CRL2_LIVE_MAP` is empty, and the log view is off whenever `CRL2_LOG_PATH` is empty.

The docs home page carries a live badge from that endpoint (`docs/assets/javascripts/crl2.js`). It shows the address players connect to only when the gateway is given one (`GATEWAY_CONNECT`). Served without the gateway, under `mkdocs serve`, the badge stays hidden, and the Pricedown font and the skyline, which are the gateway's public assets, fall back to Impact and to nothing.

## Running it locally

Check out [crl2-web-portal](https://github.com/krustowski/crl2-web-portal) beside this repository. Its Makefile reads from this checkout, which it finds through `CRL2_REPO` (default `../crazy-race-life-2`): `crl2_data.db` and `sql/migrations` for local runs and tests, `mkdocs.yml` and `docs/` for the docs image, `compose.yml` for the stack, and `.env` for the shared settings.

```shell
make portal          # in crl2-web-portal
```

This builds these docs (`make docs` here), starts statsui, mapui and the gateway on loopback with `go run` against this repository's `crl2_data.db`, and serves the portal at <http://127.0.0.1:8070>. Ctrl-C stops all three. It needs Go and MkDocs. The target runs the portal's `gateway/run-stack.sh`, whose environment variables (`CRL2_DB`, `CRL2_SERVER`, `CRL2_RCON_PASSWORD`, the listen addresses) override its defaults.

Each backend also runs on its own, without sign-in, so keep it on loopback:

```shell
make stats                     # statsui on http://127.0.0.1:8081
cd mapui && go run .           # mapui on http://127.0.0.1:8082
```

The portal's targets (`portal`, `stats`, `images`, `images-push`, `stack-secrets`, `stack-deploy`, `stack-rm`) can also be run from here, through a gitignored `Makefile.local` that hands them over to the portal's Makefile. It finds the portal through `CRL2_PORTAL_DIR` (default `../crl2-web-portal`), set in `.env`.

`.env`, in this repository's root (gitignored), holds the settings both sides read, such as `CRL2_SERVER` or `CRL2_RCON_PASSWORD`: the portal's Makefile includes it, and so does `docker compose`, which runs from here.

## Containers and the swarm stack

The portal's `compose.portal.yml` defines the four services, with their swarm settings, as a layer on this repository's `compose.yml`, which holds the game server and its database. Always pass both, `compose.yml` first: `docker compose -f compose.yml -f $CRL2_PORTAL_DIR/compose.portal.yml`, or list both in `COMPOSE_FILE` in `.env`. Compose resolves every relative path against the first file's directory, this one, so the portal's build contexts reach its checkout through `CRL2_PORTAL_DIR`. `make stack-deploy` passes both. The portal file gives the services two networks of their own: `portal-edge`, where the gateway publishes its port (`PORTAL_PORT`), and the internal `portal-net`, where the gateway reaches the other three. statsui and mapui also join `samp-net`, which they need to reach the game server and the live map.

```shell
make images            # build the four images
make images-push       # build them and push them to CRL2_REGISTRY, tagged CRL2_TAG
make stack-secrets     # once per swarm: crl2_rcon_password (from .env) and a fresh crl2_rcon_token
docker node update --label-add crl2_data=true <node>
make stack-deploy      # deploy both files as the stack STACK (default crl2)
make stack-rm          # remove the stack
```

- **Label the node.** The gateway, statsui and mapui bind-mount the gamemode's data directory (`CRL2_DATA_DIR`) read-only at `/data` and open `/data/crl2_data.db`. Their tasks are therefore pinned to the node labelled `crl2_data=true`, and without that label they stay pending.
- **`make stack-deploy` strips the top-level `name:`** from `compose.yml`. `docker compose` uses that key but the stack schema rejects it, so stripping it lets one file serve both. The stack therefore also includes `compose.yml`'s own services (the game server and MariaDB), and needs `OMP_SERVER_IMAGE` set like any other use of that file.
- **`docker stack deploy` does not read `.env`.** `make stack-deploy` gets the values through the portal's Makefile; to deploy by hand, export them in the shell first.
- **Put TLS in front** and set `GATEWAY_SECURE=1`. Without it, session cookies travel in the clear.
- **Sessions survive a redeploy** because the gateway keeps its signing key in the `gateway-keys` volume. Running more than one gateway replica needs a shared key instead (`GATEWAY_SESSION_KEY_FILE`).

!!! danger "Never run `docker compose down -v` with these files on the game host"
    `mariadb-data` is declared in `compose.yml`, which every portal run merges in, and `-v` deletes it. Stop the portal by name instead: `docker compose stop gateway statsui mapui docs`.

| Variable | Default | Meaning |
|---|---|---|
| `CRL2_PORTAL_DIR` | `../crl2-web-portal` | Where the portal is checked out, relative to this repository |
| `CRL2_DATA_DIR` | `/opt/open.mp/data` | Host directory holding `crl2_data.db` (and the server log), mounted read-only |
| `PORTAL_PORT` | `8080` | The gateway's published port |
| `CRL2_REGISTRY`, `CRL2_TAG` | *(local)*, `latest` | Image names, `$CRL2_REGISTRY/<service>:$CRL2_TAG` |
| `OMP_SERVER_IMAGE` | *(required)* | The open.mp server image `compose.yml` runs |
| `STACK` | `crl2` | Stack name, for the Make targets |
| `CRL2_SERVER` | `server:39876` | The game server statsui queries |
| `CRL2_RCON_PASSWORD` | *(unset)* | The server's `rcon_password`; `make stack-secrets` stores it as `crl2_rcon_password` |
| `CRL2_TOP_N` | `10` | Leaderboard length |
| `CRL2_LIVE_MAP`, `CRL2_LIVE_MAP_KEY` | *(empty)* | The live map's address and its `map_key`; empty means no live layer |
| `CRL2_LOG_PATH` | *(empty)* | The server's log as the container sees it, e.g. `/data/SAMP.LOG`; empty means no log view |
| `GATEWAY_SESSION` | `8h` | Session lifetime |
| `GATEWAY_SECURE` | *(empty)* | `1` behind TLS |
| `CRL2_CONNECT` | *(empty)* | The game server's public address, which `/api/pulse` and the docs badge then show (the gateway's `GATEWAY_CONNECT`) |
| `GATEWAY_MIN_ADMIN_RCON`, `GATEWAY_MIN_ADMIN_PRIZES` | `4`, `4` | Admin levels for RCON and for the map's prizes and data disk spots |

## When the schema changes

The tools query the gamemode's tables directly. The gateway reads `users` (`nickname`, `pwdhash`, `salt`, `adminlvl`) to sign players in, and statsui and mapui read most of the rest. A migration that renames or drops a column one of them reads will break that tool. mapui's tests build their database from `sql/migrations`, so run them after a schema change:

```shell
make test            # in crl2-web-portal: all three, mapui's from this checkout's migrations
```

statsui's Teams tab reads each team's data from `teams` and `team_coords`, but what a team alone can do is written down by hand in the portal's `statsui/teams.go`, from [Teams](modules/team.md). Its test reads this checkout's `src/` and fails when a file starts or stops checking for a team (`TEAM_POLICE` and the like) without `teams.go` following, so a new team-only feature here wants a line there too.

Each tool's own `README.md` in the portal repository (`gateway/`, `statsui/`, `mapui/`) and its `docker/README.md` go further: every setting, the APIs, and troubleshooting the live map.
