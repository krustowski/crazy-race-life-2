# open.mp and r2 samp

The gamemode runs on two servers:

- **open.mp's `omp-server`**: the test suite (`make tests`) and local test servers.
- **r2 samp**: the SA-MP 0.3.7 compatible server of r2 (`r2_app/cpp/samp`). The live server runs it, and so does the r2 test instance in QEMU.

The same AMX has to load on both. Where the two servers differ, this page says how, and what the gamemode does about it.

## `R2_SERVER`

`src/support/includes.pwn` defines `R2_SERVER` as `true`. It switches on:

- **Truck trailers** (`modules/npcs.pwn`): the trucking NPCs' cabs get their trailers (`AttachTrailerToVehicle`). An open.mp NPC cannot get into a cab that has a trailer attached.
- **Two adverts** (`support/advert.pwn`): who hosts the server, and the AT-400 airliners (the `airline` filterscript the r2 servers load).

The tests are built with `R2_SERVER true` too, and they run on `omp-server`. So nothing behind `R2_SERVER` may call a native that open.mp lacks: open.mp refuses to load an AMX that does. A build for a local `omp-server` sets it to `false` (`tmp/omp-local`). A feature that only r2 samp has goes through something both servers have instead: the ground lookup below is an SQL function, not a native.

## Only on r2 samp

- **The ground under a point:** `SELECT ground_z(x, y)`, in any database the gamemode opens, gives the topmost collision surface there, from the server's height map (`SAMP.CFG`'s `heightmap`, r2 samp 0.9.0). The death money bag drops to the ground with it (`support/pickups.pwn`, `FindGroundZ()`). On open.mp the first such query fails, nothing is asked again, and a bag stays where its player died.
- **PVars are integers only:** r2 samp has `SetPVarInt`, `GetPVarInt` and `DeletePVar`, and no float or string PVars. A `Float` goes in as its bits (`_: x`, back with `Float: GetPVarInt(...)`), as the restart PVars in `modules/player.pwn` do.
- **No file natives:** there is no `fopen` and its kin. The databases are the only files the gamemode reaches.
- **8.3 file names:** r2's FAT disks hold only 8.3 names, so r2 samp maps each name the gamemode gives: `crl2_data.db` is `SCRIPTS/CR922A55.DB` on the disk (r2 samp's `src/paths.hpp`).

## Where they behave differently

| | open.mp | r2 samp | What the gamemode does |
|---|---|---|---|
| A failed `NPC_Create` | returns `INVALID_PLAYER_ID` (65535) | returns `INVALID_NPC_ID` (-1) | checks `NPC_IsValid()` on the id, never compares it |
| Death in a vehicle | the dead player stays attached to the vehicle server-side | the server takes them out of it at the death | `SpawnPlayerDelayed` detaches them and retries before a fallback spawn (needed on open.mp only) |
| Gamemode restart (`gmx`) | filterscripts stay loaded | filterscripts are unloaded and loaded again. Every player still connected gets `OnPlayerConnect` again and keeps their PVars. A database opened again is read again from disk if it changed there (0.9.1) | `OnGameModeExit` saves everyone. The new mode logs each player back in from a PVar and puts them back where they were (`ResumePlayerAfterRestart`, `RestorePlayerAfterRestart`). This relies on the server keeping PVars across a `gmx`, as r2 samp does |
| Shutdown | `omp-server` ignores `SendRconCommand("exit")`, and SIGINT early in its life; the tests type `exit` into its console | RCON `exit` runs `OnGameModeExit`, then disconnects the players, so their `OnPlayerDisconnect` comes after the mode has closed its database | `OnGameModeExit` saves every player and the real estate while the database is still open |
| Databases | ordinary SQLite files, with the journal on disk | each database is read whole into memory at its first open, the journal is kept in memory, and changes are written back at every commit. A kill while samp writes back can tear the file | nothing outside writes a database the gamemode has open. On r2 a migration runs while a holding mode has the server (`tmp/r2-qemu/samp.sh restart --migrate`) |
| Player addresses | the clients' own | in a kontik (kontd), every player and remote console has kontd's address, `10.33.0.1` | the anticheat only prints the IP; a ban by IP there would turn away everyone |
| `HTTP()` | open.mp's | r2 samp's. `http 0` in `SAMP.CFG` answers every request with error 3 (`HTTP_ERROR_CANT_CONNECT`) | test servers must not post the live webhook (Telegram): r2 ones set `http 0`, the local `omp-server` build points `WEBHOOK_URL` at `127.0.0.1:9` |

## Restarting a running server

On r2 samp, a restart that keeps the players connected is a `gmx`. The gamemode file has to be where the `gmx` will read it again, and a migration needs a moment when nothing has the database open. The r2 test instance does it this way (`tmp/r2-qemu/samp.sh`; its `README.md` has the details):

1. A new `crl2.amx` is copied onto the netdisk beside the running one and renamed in, with the players still on.
2. RCON `gmx`. crl2's `OnGameModeExit` tells everyone the server is restarting and saves them.
3. For a migration, a tiny holding mode (`hold.pwn`) runs as crl2 for the few seconds it takes. It opens no database, keeps the players connected and tells them to wait.
4. crl2 starts again and logs everyone back in where they were.

Only a new server binary, kernel or boot image needs a full stop, and that disconnects everyone (saved first).
