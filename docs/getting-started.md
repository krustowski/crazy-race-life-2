# Getting Started

This page takes you from the source to a CRL2 server of your own, with the NPC drivers running and players' joins and leaves posted to a Telegram chat. After that it covers the optional airline, Docker, the tests, formatting and these docs.

## Run your own server

The gamemode runs on an [open.mp](https://open.mp) server, or on r2 samp, which the live server uses (see [open.mp and r2 samp](servers.md)). Its NPC drivers are open.mp's server-side NPCs, so a plain SA-MP 0.3.7 server (`samp03svr`) cannot load it: it lacks the `NPC_*` natives.

The steps below set up the server in a directory of its own, `~/crl2-server` here.

### 1. Get the prerequisites

- **sampctl**, which fetches the Pawn compiler and the dependencies: `dnf install sampctl`, or a release from [Southclaws/sampctl](https://github.com/Southclaws/sampctl/releases).
- **The open.mp server**: the Linux x86 archive from the [open.mp releases](https://github.com/openmultiplayer/open.mp/releases), extracted to `~/crl2-server`. Its `components/` must include `NPCs.so`, the NPC component. CRL2 is tested on open.mp 1.5.8.3079.
- **32-bit libraries**, because `omp-server` is a 32-bit program: `dnf install glibc.i686 libgcc.i686 libatomic.i686` on Fedora. On Debian or Ubuntu, run `dpkg --add-architecture i386`, then `apt install libc6:i386 libgcc-s1:i386 libatomic1:i386`.
- **crashdetect** (optional): the plugin from [AmyrAhmady/crashdetect](https://github.com/AmyrAhmady/crashdetect/releases), in `~/crl2-server/plugins/`. It adds stack traces to run time errors in the log.
- **For the webhook**: [adnanh/webhook](https://github.com/adnanh/webhook) (`go install github.com/adnanh/webhook@latest`, or a release binary), plus `curl`, `jq`, and a Telegram bot token from [@BotFather](https://t.me/BotFather).
- **python3**, only to build the optional airline filterscript.

### 2. Set the compile-time options

Two settings are compiled into the `.amx`. The repository holds the live server's values, so change both for a server of your own, and keep these two edits out of your commits.

1. **`R2_SERVER`** in `src/support/includes.pwn`: set it to `false` for open.mp.

    ```pawn
    #define R2_SERVER			false
    ```

    When it is `true`, a trailer is attached to each trucking NPC's cab. An open.mp NPC cannot get into a cab with a trailer attached, so the trucks would never move. `true` also adds two adverts that only make sense on the live servers. See [open.mp and r2 samp](servers.md).

2. **`WEBHOOK_URL`** in `src/support/http.pwn`: where the server POSTs the join and leave messages. Set it to your own webhook from step 6. Write it as `host[:port]/path` with no `http://` in front, the form the Pawn `HTTP()` native takes, and use a plain-HTTP address:

    ```pawn
    static const WEBHOOK_URL[] = "127.0.0.1:9000/hooks/samp-webhook-player";
    ```

    To run without a webhook, point it at a port nothing listens on, such as `127.0.0.1:9/`. Each message then fails, and the failure only goes to the log.

!!! warning "An unchanged build reports to the live chat"
    `WEBHOOK_URL` points at the live CRL2 webhook, so a build that keeps it would report your players to the CRL2 Telegram chat.

### 3. Build

```shell
sampctl ensure      # fetches the dependencies in pawn.json and the compiler
make build          # or: sampctl build
```

This writes `gamemodes/crl2.amx`. `sampctl ensure` pulls the dependencies declared in `pawn.json` (and pinned in `pawn.lock`) into `dependencies/`: `open.mp`/`samp-stdlib`, YSI-Includes, `SA-MP-MySQL`, `Dini`, and a few small utility includes (`code-parse`, `indirection`, `md-sort`).

The debug output (`DebugPrint()` and a few trace lines) is compiled out by default. To build with it:

```shell
sampctl build debug   # the "debug" build in pawn.json
make build DEBUG=1    # the same
make tests DEBUG=1    # the test build, likewise
```

Both pass `DEBUG_ENABLED=1` to pawncc on the command line. They do not use a sampctl `constants` entry on purpose: sampctl writes those into the generated `sampctl_build_file.inc`, where they would stay for later builds, including `make tests`, which does not regenerate that file.

To add the optional [airline](#airline-filterscript), two AT-400 NPCs flying between Las Venturas and San Fierro, also build its filterscript:

```shell
make airline        # filterscripts/airline.amx and npcmodes/recordings/AIR_*.rec
```

### 4. Fill the server directory

```shell
SERVER=~/crl2-server
mkdir -p $SERVER/gamemodes $SERVER/filterscripts $SERVER/npcmodes/recordings $SERVER/scriptfiles

cp gamemodes/crl2.amx          $SERVER/gamemodes/
cp npcmodes/recordings/*.rec   $SERVER/npcmodes/recordings/
cp filterscripts/airline.amx   $SERVER/filterscripts/     # only with the airline
```

The NPC drivers replay recorded routes, the `NPC_TRACK_RACE_*`, `NPC_TRACK_TAXI_*` and `NPC_TRACK_TRUCK_*` files in `npcmodes/recordings/`. The airline plays its own `AIR_*` files. Without the recordings, the drivers have no route to drive.

### 5. Create the database

The gamemode opens `crl2_data.db` in the server's `scriptfiles/` directory. Build it from the migrations with the goose binary that comes with the repository:

```shell
./utils/goose -dir ./sql/migrations sqlite3 $SERVER/scriptfiles/crl2_data.db up
```

Run the same command again whenever you pull new migrations. Note that `make migrate` updates `crl2_data.db` in the repository root, not the one in your server directory. If the server log shows `no such table`, the migrations never reached the database the server opened. See [Database Schema](database.md) for the tables and the migrations.

### 6. Set up the webhook

When a player joins or leaves, the gamemode POSTs a form field named `payload` that holds JSON:

```text
payload={"nickname":"Player","state":"connected","reason":""}
payload={"nickname":"Player","state":"disconnected","reason":"left"}
```

On a join, `reason` is empty. On a leave, it is `crash`, `left` or `kick/ban`. NPCs send nothing. `configs/webhook.json` defines the hook `samp-webhook-player` for adnanh/webhook. The hook passes the nickname, state and reason to `configs/webhook.sh`, which sends them to a Telegram chat.

1. Copy both files out of the repository, so that the bot token can never end up in a commit:

    ```shell
    mkdir -p ~/crl2-webhook
    cp configs/webhook.json configs/webhook.sh ~/crl2-webhook/
    chmod +x ~/crl2-webhook/webhook.sh
    ```

2. In `~/crl2-webhook/webhook.json`, set `execute-command` to the script's absolute path. The copy still says `/home/user/configs/webhook.sh`.
3. In `~/crl2-webhook/webhook.sh`, set `TELEGRAM_TOKEN` to the bot token and `TELEGRAM_GROUP` to the ID of the chat to post to. To find that ID, add the bot to the chat, send a message there, and run the command below. Group IDs are negative.

    ```shell
    curl -s "https://api.telegram.org/bot<token>/getUpdates" | jq '.result[].message.chat.id'
    ```

4. Start the webhook. It listens on port 9000 and serves the hook at `/hooks/samp-webhook-player`. When it runs on the game server's host, bind it to loopback so that nobody else can post to your chat:

    ```shell
    webhook -hooks ~/crl2-webhook/webhook.json -ip 127.0.0.1 -verbose &
    ```

    If it runs on another host, leave out `-ip`, or put a reverse proxy in front of it, and set `WEBHOOK_URL` (step 2) to that host.

5. Send a test message the same way the server does. It should show up in the Telegram chat.

    ```shell
    curl -d 'payload={"nickname":"Test","state":"connected","reason":""}' \
        http://127.0.0.1:9000/hooks/samp-webhook-player
    ```

### 7. Configure the server

Merge these settings into `~/crl2-server/config.json`. The file that comes with the release has many more settings, and those can stay as they are.

```json
{
    "name": "CrazyRaceLife2",
    "max_players": 100,
    "max_bots": 50,
    "network": {
        "port": 7777
    },
    "rcon": {
        "password": "<a password of your own>"
    },
    "pawn": {
        "main_scripts": ["crl2"],
        "side_scripts": ["filterscripts/airline"],
        "legacy_plugins": ["crashdetect.so"]
    }
}
```

- **`max_players`** must be at most 100. The gamemode's player arrays have 100 slots (`MAX_PLAYERS`), and NPCs take their player IDs from the top of that range.
- **`max_bots`** is the NPC limit. At start the gamemode creates 27 driver NPCs: 2 race drivers, 20 taxi drivers and 5 truck drivers. Missions create more while they run: taxi and pizza customers, rampage gunmen, and over 20 NPCs for a combat mission. The live server uses 50. Add 2 if you run the airline. Once the limit is reached, `NPC_Create` fails, and the NPCs it was meant to create are simply missing.
- **`side_scripts`** is only needed with the airline. Drop **`legacy_plugins`** if you don't use crashdetect.

If you use a SA-MP style `server.cfg` instead, the same settings are `hostname`, `maxplayers 100`, `maxnpc 50`, `port 7777`, `rcon_password`, `gamemode0 crl2`, `filterscripts airline` and `plugins crashdetect.so`.

### 8. Start the server and check it

```shell
cd ~/crl2-server && ./omp-server
```

Check the console output (also written to `log.txt`) for these lines:

- `Connected to database successfully!`
- `[npc:join] [NPC]race_drv0 has joined the server`, and the same for `taxi_drv0`–`taxi_drv19` and `truck_drv0`–`truck_drv4`.
- When a player joins or leaves, `Webhook [playerid N]: HTTP OK`. `HTTP <code>` instead means the server could not reach the webhook.

Connect to `127.0.0.1:7777` with a SA-MP 0.3.7 or open.mp client and register an account. To become an admin, log in with `/rcon login <password>`, which passes every admin check, then give your account an admin level with `/lvl [playerID] [0-5]` (see [Commands Reference](commands.md)).

!!! tip "Stopping the server"
    Type `exit` into its console. It may ignore Ctrl+C.

### Updating

To update the server, pull and run `make build`, then copy `gamemodes/crl2.amx` into `~/crl2-server/gamemodes/`. Apply any new migrations with the goose command from [step 5](#5-create-the-database). Then restart the gamemode with `gmx` in the server console, or with `/restart` in game.

### In Docker

`compose.yml` starts the server as `samp-server`, serving `/opt/open.mp/data`, next to a MariaDB container. It names no image of its own: set `OMP_SERVER_IMAGE` in `.env` to the open.mp server image to run, or compose stops with an error. To update it, copy `gamemodes/crl2.amx` into `/opt/open.mp/data/gamemodes/`, apply the migrations to the database there with the goose command from [step 5](#5-create-the-database), and run `docker restart samp-server`. (The Makefile's `run` target, which did this, is commented out.)

!!! danger "Never run `docker compose down -v` on the game host"
    `mariadb-data` is declared in `compose.yml`, and `-v` deletes it. Stop services by name instead.

## Airline filterscript

`filterscripts/airline.pwn` is an optional filterscript, separate from the gamemode. It flies two AT-400s as NPCs, back to back between Las Venturas and San Fierro, playing the recordings `AIR_LVSF` and `AIR_SFLV`. Build it with:

```shell
make airline
```

This writes the two recordings into `npcmodes/recordings/` with `utils/airline/gen_recordings.py`, then compiles `filterscripts/airline.amx`. Both outputs are gitignored. Copy the AMX into the server's `filterscripts/` and the recordings into its `npcmodes/recordings/`, then load it next to the gamemode (`filterscripts airline` in `server.cfg`; on open.mp, `"side_scripts": ["filterscripts/airline"]` under `pawn`). `python3 utils/airline/check_route.py` checks the recordings: where the legs meet, how close the planes come, the flight dynamics, and with `--cadb` the clearance over the terrain.

Loaded before the gamemode, the airline takes vehicle IDs 1 and 2 and two NPC slots. The taxi and pizza missions count every NPC (`NPC_GetAll`), so they get two fewer customers.

## VIP filterscript

`filterscripts/vip.pwn` (0.1.0) gives VIP status to crl2 accounts without touching the gamemode. It keeps who is a VIP, and until when, in its own `scriptfiles/vip.db`, keyed by `users.id`. It reads that id from the `crl2_login` PVar, which crl2 sets at login (`CompletePlayerLogin`) and keeps across a gmx. Build it with `make vip` and load it with `rcon loadfs vip`, or `filterscripts vip` in `server.cfg`.

| | |
|---|---|
| `/vip` | your VIP status and the days left |
| `/vips` | the VIPs online |
| `/vcmd` | the VIP commands |
| `/rainbow` | VIP: cycles the colours of the vehicle you drive, and puts them back when you stop or leave the driver's seat |
| `$text` | VIP chat, for VIPs and RCON admins. From anyone else, a `$` line is public chat. |
| `/vip [playerID] [days]` | RCON admin: makes the player a VIP for that many days from now (up to 3650). `0` takes it away. |
| `rcon vip list`, `rcon vip [playerID] [days]`, `rcon vip del [accountID]` | the same from the console. `del` also works for a player who is offline. |

It hands out nothing that crl2's [anticheat](modules/anticheat.md) would take back (weapons, health, armour, a jetpack), and no money or race advantages. If an owner saves their property vehicle's mods while `/rainbow` runs, the current rainbow colour is saved as the car's colour.

## Web portal

The stats dashboard, the map and these docs run as a web portal in front of the same database. It is its own repository, crl2-web-portal; checked out beside this one, `make portal` there starts it locally; see [Web Portal](portal.md).

## Local Development

### Connecting with open.mp on Linux

```shell
-h "95.216.7.113" -p "39876" -n "krusty" -g "C:\\Program Files (x86)\\Rockstar Games\\GTA San Andreas\\"
```

### Manual NPC connection

NPC drivers (taxi, trucking, race) are normally spawned by the gamemode itself (see [NPC Drivers](modules/npcs.md)), but a bot can be attached manually for testing using the bundled `samp-npc` binary:

```shell
./samp-npc -h "127.0.0.1" -p "39876" -n "[NPC]taxi" -m "taxi"
```

## Tests

Pawn-level tests live under `tests/` (helpers in `tests/includes/`). Run them with:

```shell
make tests
```

This compiles `tests/run_tests.pwn` to `gamemodes/crl2test.amx`, rebuilds `scriptfiles/crl2_test.db` from `sql/migrations`, and runs the suite on `./omp-server`. Results go to `log.txt`; the target prints them and fails unless every test passed.

Nothing is mocked: the tests call the real open.mp natives. Test players are NPCs, so money, health, weapons and connection state come from the server itself. The whole suite runs inside `main()`, before the server's first tick, which shapes how tests are written:

- **Test players are pooled.** `NPC_Destroy()` only takes effect on a later tick, so a destroyed NPC would hold its slot to the end of the run. `DestroyTestPlayer()` returns the NPC to a pool, and `CreateTestPlayer()` hands it out again, renamed and reset to a fresh connection's state (money, weapons, wanted level, interior, checkpoints). Player ids therefore repeat between tests, and neither `ResetPlayerState()` nor the pool wipes `gPlayers[]` or a module's own per-player arrays, so a test sets up whatever state it relies on.
- **Mind the NPC limit.** NPCs the code under test creates (taxi customers, rampage gunmen, combat NPCs) are real and stay until the run ends, all counting towards the test server's `maxnpc` (50). A full combat mission takes over 20. Exercise such code once, and drive the rest of a test by setting state.
- **No driving, no ticks.** An NPC never gets into a vehicle or moves inside `main()`, so entry points that want a driver (`Race_RegisterPlayer`, `SetPlayerTaxiMission`, `CheckPlayerForTruckingMission`) are tested from the state they leave behind. Timers never fire either: a test checks that the code stops the timers it started (`IsValidTimer()`), with `TestIdleTimer` for timers of its own.
- **A run time error ends the suite.** An out-of-bounds index aborts `main()`, and `make tests` stops on it and fails. A crash fix gets a test that shows the abort first.

crashdetect logs a "Long callback execution detected" warning for the run; that is expected. The `ASSERT_*` macros stringify their argument into a `printf` format and cut it at a parenthesised macro, so pass them variables rather than expressions containing string literals, calls with several arguments, or constants such as `INVALID_PICKUP` and `INVALID_NPC_ID`.

## Formatting

The Pawn sources follow the [open.mp style guide](https://open.mp/docs/scripting/language/Style): tab indentation, Allman braces, `case` braces level with their `case`, continuation lines one level in, and a closing `);` back at its statement's level. `make fmt` applies it:

```shell
make fmt DRY=1         # lists the files that need formatting, writes nothing; fails while any are left
make fmt DRY=1 DIFF=1  # also prints the changes
make fmt               # formats them
make fmt FILES=src/modules/real.pwn
```

It only changes whitespace and never adds or removes a line, so the `file.pwn:N` references in these docs stay valid. Before writing anything it proves that: each line has to keep its text, and the gamemode (plain and `DEBUG=1`) and the tests have to compile to the same `.amx` from the formatted files as from the originals, in a temporary copy of `src/` and `tests/`. A file no build includes (`src/support/models.pwn`) cannot be compiled, so it is left alone. The script and its full list of rules are in `utils/pawnfmt/pawnfmt.py`.

## Documentation Tooling

This documentation site is built with [MkDocs](https://www.mkdocs.org/) and the [Material for MkDocs](https://squidfunk.github.io/mkdocs-material/) theme.

```shell
pip install mkdocs mkdocs-material

mkdocs serve   # local preview at http://127.0.0.1:8000
mkdocs build   # static site output in site/
make docs      # the same as mkdocs build
```

The [Web Portal](portal.md) serves the built `site/` publicly at `/docs/`, and the navigation's "Portal sign-in" entry links to its `/login`. That link only works under the portal, so it is dead in `mkdocs serve`.

The pages cite code as `` `src/modules/tow.pwn:125` ``, and those numbers go stale whenever the code above them moves. Check them after changing code:

```shell
make docs-check            # fails when a reference no longer points at the code it names
make docs-check FIX=1      # rewrites the ones it can follow to their new line
make docs-check VERBOSE=1  # also lists the references it cannot check
```

A reference is checked against the code name written just before it (`` `stock AbortTowMission(playerid)` (`src/modules/tow.pwn:125`) ``), or elsewhere in the same sentence, within two lines. A function's own table row is held to its definition. `FIX=1` follows a drifted line through git history the way `git blame` does, or falls back to the function's definition, and only writes a number when the name is really there. A renamed or deleted function is reported for a human to fix. Write new references the same way, with the name just before the location, so they can be checked. The script is `utils/docscheck/check_line_refs.py`.
