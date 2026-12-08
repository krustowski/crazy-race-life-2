# Player Data (Core Player Model)

The central per-player data module for the whole gamemode: defines the `Player` enum and the `gPlayers[MAX_PLAYERS][Player]` array that every other module reads and writes directly, plus the login/load/save pipeline, banking, private messaging, drug-deal/black-market processing, and the global key-press dispatcher (`HandlePlayerKeyStateChange`) that routes input into whichever admin editor or minigame is currently active.

**Source:** `src/modules/player.pwn` (~1674 lines)

## Overview

`player.pwn` is included early in `src/support/includes.pwn` (right after the racing/deathmatch modules, before every other gameplay module) specifically so that the `Player` enum and `gPlayers[]` array exist before `team`, `auth`, `real`, `taxi`, `combat`, `quest`, `bribe`, `tow`, and `npcs` are pulled in — several of those files (`real.pwn`, `race.pwn`, `trucking.pwn`, `taxi.pwn`, `tow.pwn`, `bribe.pwn`, `rampage.pwn`) are in turn `#include`d from *inside* this file (lines 638–639, 1022–1028), so `player.pwn` effectively anchors the middle of the whole include graph rather than being a self-contained module.

The player lifecycle is: connect → `ResetPlayerState` clears all per-player minigame/session flags → the auth module (`modules/auth.pwn`) logs the player in → `LoadPlayerData` pulls the `users`/`drugz` rows for that nickname into `gPlayers[]` and applies them (health, armour, skin, team, wanted level, color) → gameplay happens, with most modules mutating `gPlayers[playerid][...]` directly → `SavePlayerData` persists cash/bank/admin level/wanted/team/skin/health/armour/spawn/properties/locale/playtime/HD layout plus the drug inventory back to SQLite. `BatchSavePlayerData` (a periodic timer) calls `SavePlayerData` for every connected, logged-in player as an autosave.

Three other periodic timers live here: `SendPlayerSalary` (team-based income, skipped for AFK players), `UpdatePlayerPlayTime` (accrues `PlayTime`), and `UpdatePlayerScore` (mirrors `GetPlayerMoney` into the scoreboard via `SetPlayerScore`) — see the Notes section for a bug affecting the latter two.

`HandlePlayerKeyStateChange` is the single dispatcher for special key presses (`KEY_JUMP`, `KEY_SECONDARY_ATTACK`, `KEY_SUBMISSION`, `KEY_YES`, `KEY_NO`), and is where cross-cutting minigame checks happen — e.g. `KEY_SUBMISSION` checks, in order, whether the player is trucking, driving a taxi, towing, or a mechanic near a damaged vehicle; `KEY_NO` is the shared "record current position" key for every admin coordinate editor (NPC recording, rampage, race, property, bribe, trucking).

`MAX_PLAYER_PROPERTIES` (7) bounds the `Properties[]` field; `MAX_DRUG_TYPES` (10) bounds `Drugs[]` and is defined in `src/support/includes.pwn:14` — it has to exist before the `Player` enum, while `drugz.pwn` itself is now included *after* `gPlayers[]` (`src/modules/player.pwn:161`) because the Drug Mission code it owns reads that array. See [Drugz — Include position](drugz.md#include-position).

## Spawning and respawning

`SpawnPlayer()` places a player wherever their *spawn info* says. This gamemode spawns players directly from `OnPlayerConnect` rather than through class selection, so without explicit spawn info the client has none to work from and lands at `(0.0, 0.0, 3.1)` — the void near Blueberry Acres. `OnPlayerSpawn` then teleporting them out with `SetPlayerPos` races the client's own spawn placement and only sometimes wins.

`ApplyPlayerSpawnInfo(playerid)` closes that off: it resolves the destination up front — the player's spawn-point property via `GetPlayerPropertySpawnPos` (`modules/real.pwn`), else `SPAWN_DEFAULT_X/Y/Z` (`src/modules/player.pwn:12`, the LV default also used by `OnPlayerSpawn`) — and hands it to the client with `SetSpawnInfo`, preserving the player's current team and skin. It is called before every `SpawnPlayer()` that matters: connect (`main.pwn`), login and registration (`modules/auth.pwn`), and the respawn fallback here. `OnGameModeInit` also registers one `AddPlayerClass` (`src/main.pwn:56`), which SA-MP requires before any spawn info is meaningful.

The respawn path after a death is:

```text
OnPlayerDeath            → schedules SpawnPlayerDelayed after RESPAWN_FALLBACK_MS (15s), a fallback only
OnPlayerRequestClass     → the client says it has finished dying; spawns logged-in players here
OnPlayerSpawn            → restores health, applies skin/team, repositions as a safety net
```

`OnPlayerRequestClass` refreshes the spawn info before spawning, because skin, team and spawn point can all change during a session. The client sends it once its death sequence completes, which is the only safe moment to respawn — spawning earlier lands mid-sequence and the client re-reports the death it was still playing out, killing the player a second time. `SpawnPlayerDelayed` exists only for clients that never send one. Calling `SpawnPlayer()` on a live player makes the client reload the world, so the fallback must never land on one, and `IsPlayerAlive()` (`support/helpers.pwn:28`) alone does not tell: it is false from the client's spawn until its first on-foot sync. So every death schedules the fallback through `ScheduleFallbackRespawn()`, which replaces one an earlier death left waiting, and `OnPlayerRequestClass`, `OnPlayerSpawn` and `OnPlayerDisconnect` cancel it (`CancelFallbackRespawn()`). It waits 15 s: the client's own respawn takes about 3 s after most deaths, but longer while the body is still falling or tumbling down a slope. At 5 s it once landed on a client that had just spawned after a fall from a bike (2026-11-29): the player died a second time and the client went round the "Loading..." screen.

Health is deliberately **not** restored in `OnPlayerDeath` — doing so while the client is still dying leaves the two sides disagreeing about whether the player is alive. `OnPlayerSpawn` restores it instead.

`SPAWN_DETACH_RETRIES` (5) bounds the detach-and-retry loop for a player who died in a vehicle: death does not fire `OnPlayerExitVehicle`, so they stay attached server-side, and a dead player cannot be removed from a vehicle at all — an unbounded retry would never spawn them.

!!! note "Debug tracing"
    The temporary `[spawn]` trace lines (and their `DEBUG_SPAWN` switch) are gone now that the spawn handshake is fixed. What debug output is left — `DebugPrint()` and the `[wanted]` line in `RaisePlayerWantedLevel` — is behind `DEBUG_ENABLED` (`src/support/includes.pwn:42`), which is off unless the build turns it on with `make build DEBUG=1` or `make tests DEBUG=1`.

### Changing a player's skin

A skin lives in three places, and they drift apart silently if you set only one:

| | what it is | set by |
|---|---|---|
| the live ped | what everyone sees right now | `SetPlayerSkin` |
| `gPlayers[][Skin]` | persisted to `users.class` by `SavePlayerData`; re-applied by `OnPlayerSpawn` | direct assignment |
| the client's spawn info | what the ped looks like the instant it spawns | `SetSpawnInfo`, via `ApplyPlayerSpawnInfo` |

`SetPlayerSkinEx(playerid, skinid)` sets all three and is what every skin change should call. Setting only the live ped means the skin is reverted by the next respawn and never reaches the database — which is exactly what `SetPlayerTeamEx` used to do, so a team skin looked right until the player next died.

Current call sites: `SetPlayerTeamEx` (team skin, `src/modules/player.pwn:2169` — invoked *after* `SetPlayerTeam` so the spawn-info refresh carries the new team), `SelectPropertySkin` (property wardrobe, `src/modules/real.pwn:2475`), `/skin` (`src/support/dcmd.pwn`), and the admin skin dialog (`src/support/response.pwn`).

The two remaining bare `SetPlayerSkin` calls — in `OnPlayerSpawn` and `LoadPlayerData` — are *apply* sites that push the already-cached `gPlayers[][Skin]` onto the ped, so they correctly stay as they are.

## Across a gamemode restart

A `gmx` keeps every player connected (on r2 samp, see [open.mp and r2 samp](../servers.md)), and the server keeps a player's PVars, but nothing of the gamemode's own state. So:

- `OnGameModeExit` calls `AnnounceRestart()` (a localized chat line and game text: the server is restarting, progress saved), saves every player (`BatchSavePlayerData()`) and the real estate while the database is still open, and `KeepPlayersForRestart()` stores where each logged-in player is: position, facing, interior, virtual world, and whether they were in a vehicle, in `crl2_r*` PVars. r2 samp's PVars are integers, so a `Float` goes in as its bits.
- The new mode's `OnPlayerConnect` comes for each of them again. `ShowAuthDialog` logs them in with no password (`ResumePlayerAfterRestart()`, from the `crl2_login` PVar that `CompletePlayerLogin()` keeps) and welcomes them back.
- Their first spawn after it (`OnPlayerSpawn`, `RestorePlayerAfterRestart()`) puts them back where they were. Their vehicle went with the old mode's world, so someone who was in one lands on the ground there (`SetPlayerPosFindZ`).
- `OnGameModeInit` ends by logging ` * Up and running.`, which a restart script can wait for.

## Player Data Model

Every field of the `Player` enum (`src/modules/player.pwn:75`), backing `gPlayers[MAX_PLAYERS][Player]` (`src/modules/player.pwn:161`) — 51 fields in total:

| Field | Type | Purpose |
|---|---|---|
| `ID` | int | Declared but not referenced anywhere else in the codebase (appears vestigial). |
| `OrmID` | int | The row id of this player's `users` table record; used as the FK for `drugz`, `quests`, `high_scores`, `black_market_items`. |
| `Name[MAX_PLAYER_NAME]` | string | Cached nickname, used as the `WHERE nickname = ...` key for DB lookups. |
| `PasswordHash[65]` | string | Stored password hash for the auth system (`modules/auth.pwn`). |
| `PasswordSalt[17]` | string | Per-account salt paired with `PasswordHash`. |
| `LoginAttempts` | int | Failed-login counter used by the auth flow. |
| `TeamID` | `PLAYER_TEAM:` | The player's faction (dealers/police/mechanics/none/etc — see `modules/team.pwn`). |
| `Skin` | int | Current player skin/model id. |
| `Cash` | int | Snapshot of cash loaded from `users.cash` at login and given via `GivePlayerMoney`; not kept in sync afterward — live balance is read with `GetPlayerMoney`, which is what `SavePlayerData` writes back. |
| `Bank` | int | Bank account balance (separate from carried cash), adjusted by `/bank depo`/`/bank draw` and black-market settlements. |
| `Health` (Float) | float | Health value loaded from/saved to the DB row. |
| `Armour` (Float) | float | Armour value loaded from/saved to the DB row. |
| `AdminLevel` | int | Staff privilege level (0–5) gating admin commands (`/lvl`, `/kick`, `/ban`, etc.). |
| `WantedLevel` | int | Police wanted stars; mirrors `SetPlayerWantedLevel`/`GetPlayerWantedLevel`, incremented by `radar.pwn`'s `HandleCarKill`. |
| `SpawnPoint` | int | Id of the player's selected spawn location. |
| `Locale` | `PlayerLocale:` | `LOCALE_EN`/`LOCALE_CZ` — selects which row of `gI18nMessages` is used. See [Localization](../localization.md). |
| `HDVersion` | bool | Player runs the HD (widescreen) GTA SA; picks the narrower clock TextDraw (`ShowPlayerClock`). Toggled by `/hd`, persisted to `users.hd_version`. |
| `IsLogged` | bool | True after successful login/registration; gates autosave inclusion and most gameplay. |
| `AFK` | bool | Away-from-keyboard flag; excludes the player from `SendPlayerSalary` payouts. |
| `Hidden` | bool | Toggled by `/hide` (admin-only); alpha-fades the player's blip color. |
| `Spectating` | bool | True while the player is in spectate mode; the target and return point are in `gSpectate[]` (see `StartSpectating`). |
| `Jailed` | bool | Declared but not referenced anywhere else in the codebase (appears vestigial). |
| `InsideProperty` | bool | True while inside an owned/rented real-estate interior; blocks `/dwarp`, `/port`, etc. |
| `EditingMode` | bool | True while an admin is in one of the coordinate-recording editors; routes `KEY_NO` in `HandlePlayerKeyStateChange`. |
| `DialogShown` | bool | Tracks whether a follow-up input dialog (e.g. bank deposit/withdraw amount) is currently open. |
| `Listening` | bool | Toggled by the admin-only `/radio` command to start/stop an internet radio audio stream. |
| `InMinigame` | bool | Central mutex flag — true whenever racing, drug-missioning, in a deathmatch, or in combat; checked by other modules to block overlapping activities. |
| `SwitchedControllers` | bool | Enables an extra velocity boost on `KEY_JUMP` for a specific vehicle model (530) in `HandlePlayerKeyStateChange`. |
| `AcceptedDeal` | bool | True once the counterpart has accepted a proposed drug deal; checked by `ProcessDealOffer`. |
| `PlayTime` | int | Cumulative milliseconds played; persisted to `users.playtime`. |
| `Drugs[MAX_DRUG_TYPES]` | int[10] | Per-type drug inventory (zaza/tobacco/paper/joint/lighter/cocaine/heroin/meth/fent/pcp); persisted to the `drugz` table. See [Drugz](drugz.md). |
| `DrugsLoadFailed` | bool | Set when the login could not read the `drugz` row: `Drugs[]` starts empty and is not the stored stash, so `SavePlayerData` leaves the row alone until a load reads it. Cleared by `ResetPlayerState`. |
| `Items[MAX_ITEM_TYPES]` | int[2] | What the player carries besides cash and drugz, indexed by `item_types.id` (the `ITEM_*` enum: slot 0 `ITEM_NONE` is unused, 1 is `ITEM_DATA_DISK`); persisted to the `inventory` table. See [Inventory](#inventory). Cleared by `ResetPlayerState`. |
| `ItemsLoadFailed` | bool | As `DrugsLoadFailed`, for the `inventory` rows. |
| `Properties[MAX_PLAYER_PROPERTIES]` | int[7] | Owned property ids (`modules/real.pwn`); persisted as a comma-joined string in `users.properties`. |
| `OnDeathGunsTimer[11]` | `Timer:`[] | Pending "regive weapon after death" timer handles, one slot per weapon (see `GivePlayerWeaponEx`). |
| `LoginTimer` | `Timer:` | Handle for the login/registration timeout timer. |
| `PlayTimeTimer` | `Timer:` | Handle for the player's play-time accrual timer. |
| `ClickedPlayerID` | int | Last player id selected via an online-player-list dialog. |
| `PMTargetID` | int | Target playerid for a pending `/pm`-style dialog flow. |
| `PropertyOwnedID` | int | Currently selected/owned property id in the real-estate dialog flow. |
| `DealPlayerTargetID` | int | The counterpart playerid in a pending drug deal. |
| `SelectedDrugID` | `DrugType:` | The drug type currently selected in the deal/black-market flow. |
| `SelectedDrugAmount` | int | Quantity selected in the pending deal/offer. |
| `SelectedDrugValue` | int | Unit price selected in the pending deal/offer. |
| `SelectedSkinID` | int | Skin id selected in the skin-change dialog flow. |
| `NewRaceID` | int | Race id being created/edited in the race editor dialog flow. |
| `RacesHSOffset` | int | Pagination offset into the high-scores races list dialog. |
| `NPCRecording` | bool | True while an admin is recording an NPC playback track. |
| `NPCRecordNo` | int | Sequential number appended to the current NPC recording's filename. |
| `NPCRecordSuffix[16]` | string | Filename suffix (kind, e.g. `RACE_00`) for the recording in progress. |
| `OnlinePlayerList[MAX_PLAYERS]` | int[] | Precomputed mapping from a dialog's list-item index to actual playerid. |
| `SkinOp` | `SkinOperation:` | Current step of the skin-management dialog flow (`SKIN_OP_NONE`/`NEW`/`SELECT`/`DELETE`). |

## Inventory

`modules/inventory.pwn` keeps `Items[]`, included from this file right after `drugz.pwn`. Its first item is the Hackerz [data disk](disks.md).

- **Load.** `LoadPlayerData` calls `LoadPlayerInventory`, which reads the player's `inventory` rows. A player without rows has nothing. A failed read leaves the pockets empty and sets `ItemsLoadFailed`, as for drugz.
- **Save.** `SavePlayerData` calls `SavePlayerInventory`, which upserts one row per item the player has. An item at 0 only sets an existing row to 0, so a player who never had an item gets no row for it. Nothing is written while `ItemsLoadFailed` is set.
- **Use.** `GivePlayerItem(playerid, item, amount)` returns the new count, `TakePlayerItem(playerid, item, amount = 1)` takes the amount only if the player has that many and says whether it did, `GetPlayerItem(playerid, item)` reads it.

A new item kind is a new `item_types` row and a new `ITEM_*` entry before `MAX_ITEM_TYPES` in `player.pwn`, with the same id. No new column or table is needed.

## Key Functions

| Function | Description |
|---|---|
| `stock LoadPlayerData(playerid)` (`src/modules/player.pwn:214`) | Loads `users` and `drugz` rows for a logged-in player into `gPlayers[]` and applies them to the live player (health, skin, team, wanted, color). If only the `drugz` query fails, the rest still loads (stopping would leave the player logged in without their cash, which the next save writes); the pockets start empty and `DrugsLoadFailed` is set. |
| `stock SavePlayerData(playerid)` (`src/modules/player.pwn:349`) | Persists cash/bank/admin/wanted/team/skin/health/armour/spawn/properties/locale/playtime/hd_version plus drug inventory back to SQLite. The drug row is skipped while `DrugsLoadFailed` is set, so a failed load is not saved as zeros. |
| `public BatchSavePlayerData()` (`src/modules/player.pwn:182`) | Periodic autosave — calls `SavePlayerData` for every connected, logged-in player. |
| `public SendPlayerSalary()` (`src/modules/player.pwn:452`) | Periodic team-based income payout, skipping AFK players. |
| `public UpdatePlayerPlayTime()` (`src/modules/player.pwn:494`) | Periodic accrual of `PlayTime` for connected, logged-in players. |
| `public UpdatePlayerScore()` (`src/modules/player.pwn:509`) | Periodic scoreboard sync (`SetPlayerScore` from `GetPlayerMoney`). |
| `public GivePlayerWeaponEx(playerid, timerid, weaponid, ammo)` (`src/modules/player.pwn:207`) | Timer callback that (re)gives a weapon after a death-related delay and clears the matching `OnDeathGunsTimer` slot. |
| `stock ExtractPropperties(input[], properties[])` (`src/modules/player.pwn:326`) | Parses the comma-separated `users.properties` string back into an int array. |
| `stock OnPlayerPrivMsg(playerid, receiverid, text[])` (`src/modules/player.pwn:526`) | Sends a `/pm`, charging the sender $10 and playing tones/gametext on both ends. |
| `stock MovePlayerToPlayer(playerid, targetid, reversed)` (`src/modules/player.pwn:585`) | Admin teleport helper — warps one player (or their vehicle) to another, blocked during deathmatch/combat. |
| `stock StartSpectating(playerid, targetid)` / `StopSpectating(playerid)` (`src/modules/player.pwn:703,753`) | Admin spectating for `/spectate` and the clicked-player menu. Start remembers where the admin is (`gSpectate[]`) and switches an admin who is already spectating over to the new target; it is blocked while the admin is in a minigame. Stop points the spawn info at that spot, and `FinishSpectateReturn` (called from `OnPlayerSpawn`) puts back the admin's interior and their usual spawn info. |
| `stock AimSpectateCamera(playerid)` / `public UpdateSpectators()` (`src/modules/player.pwn:681,837`) | Moves the spectator into the target's interior and world, then points the camera at the target, or at their vehicle if they are in one. `OnPlayerStateChange` re-aims every spectator of a player who gets into or out of a vehicle or respawns (`AimSpectatorsOf`). `OnPlayerDisconnect` ends spectating of a player who leaves (`StopSpectatorsOf`). The 1 s `UpdateSpectators` timer re-aims any camera whose target changed interior or vehicle, or is no longer streamed in. |
| `stock SetPlayerVehicleNitro(playerid, targetid)` (`src/modules/player.pwn:864`) | Admin helper that installs a NoS component on a target's vehicle. |
| `stock DepositMoneyToBankAccount(playerid, amount)` / `WithdrawMoneyFromBankAccount` (`src/modules/player.pwn:992,1014`) | Implements `/bank depo`/`/bank draw`, moving funds between `Cash` (via `GivePlayerMoney`) and `Bank`. |
| `stock ProcessDealOffer(playerid)` / `CleanDealCounterparts` (`src/modules/player.pwn:1034,1094`) | Executes an accepted dealer-to-player drug sale (money + inventory transfer) and clears both sides' deal-selection fields. |
| `stock ProcessBlackMarketOffer(playerid, listitem)` (`src/modules/player.pwn:1108`) | Buys a listed black-market offer, crediting the seller's bank (even if offline) and the buyer's drug inventory. |
| `stock ProcessNewBlackMarketOffer(playerid)` (`src/modules/player.pwn:1192`) | Lists a new black-market sell offer from the player's own drug inventory. |
| `stock bool: IsPlayerInTeam(playerid, teamid)` (`src/modules/player.pwn:1221`) | Convenience check against `gPlayers[][TeamID]`. |
| `stock ApplyPlayerSpawnInfo(playerid)` (`src/modules/player.pwn:1240`) | Resolves where the player should appear (their spawn-point property, else the `SPAWN_DEFAULT_*` position) and hands it to the client via `SetSpawnInfo` **before** spawning. See [Spawning and respawning](#spawning-and-respawning). |
| `stock SetPlayerSkinEx(playerid, skinid)` (`src/modules/player.pwn:1255`) | The only correct way to change a skin: updates the live ped, the cached `gPlayers[][Skin]`, **and** the client's spawn info. See [Changing a player's skin](#changing-a-players-skin). |
| `stock ScheduleFallbackRespawn(playerid)` (`src/modules/player.pwn:1267`) | `OnPlayerDeath`: starts the fallback respawn timer (`gRespawnTimer[]`), in place of one an earlier death left waiting. |
| `stock CancelFallbackRespawn(playerid)` (`src/modules/player.pwn:1276`) | The client spawned, asked to, or left: kills the waiting fallback. |
| `public SpawnPlayerDelayed(playerid)` (`src/modules/player.pwn:1289`) | The fallback respawn. Does nothing unless a death's fallback is still waiting (or its own detach retry), and nothing for a player who is alive; bounds its detach-and-retry loop, and applies spawn info before calling `SpawnPlayer`. |
| `stock AnnounceRestart()` (`src/modules/player.pwn:1347`) | `OnGameModeExit`: tells every player the server is restarting. |
| `stock KeepPlayersForRestart()` (`src/modules/player.pwn:1365`) | `OnGameModeExit`: each logged-in player's spot, in PVars, for after a `gmx`. |
| `stock bool: RestorePlayerAfterRestart(playerid)` (`src/modules/player.pwn:1414`) | The first spawn after a `gmx`: back to the kept spot, once. |
| `stock HandlePlayerKeyStateChange(playerid, newkeys, oldkeys)` (`src/modules/player.pwn:1486`) | Central special-key dispatcher for minigame shortcuts and every admin coordinate editor's "record position" key. |
| `stock ResetPlayerState(playerid)` (`src/modules/player.pwn:2082`) | Resets all per-session minigame/editor flags on connect (auth, deathmatch, drug mission, trucking, towing, racing, combat, taxi, locale, HD layout, NPC recording, spectating). |

## Commands

Several commands surfaced elsewhere in `dcmd.pwn` call directly into this file: `/bank` → `DepositMoneyToBankAccount`/`WithdrawMoneyFromBankAccount`, `/pm` → `OnPlayerPrivMsg`, `/givecash` (admin-gate-free but self-funded transfer), `/lvl` (`AdminLevel` ≥ 4 or RCON, calls `SetPlayerAdminLevel`, which sets a logged-in player's `AdminLevel` and calls `SavePlayerData`; RCON admins may set any level to anyone, themselves included), `/hide` (`TEAM_ADMINZ` only, toggles `Hidden`), `/radio` (`AdminLevel` ≥ 3, toggles `Listening`), `/nitro` (calls `SetPlayerVehicleNitro`), `/npcrec` (`AdminLevel` ≥ 4, toggles `NPCRecording`/`EditingMode`). See [Commands Reference](../commands.md) for the full list and exact admin-level gating.

## Data & Integration

- **`gPlayers[]`:** this file defines the array and touches essentially every field at some point (see the Player Data Model table above); it is the canonical read/write site for `IsLogged`, `Cash`/`Bank`, `Drugs[]`, `Properties[]`, and all of the transient dialog-flow fields (`ClickedPlayerID`, `SelectedDrugID`, `NewRaceID`, etc).
- **Database tables:** `users` (core profile — cash, bank, adminlvl, wanted, team, class/skin, health, armour, spawn, properties, locale, playtime, hd_version), `drugz` (per-player drug inventory, upserted via `ON CONFLICT`), `inventory` (other items, through `modules/inventory.pwn`), `black_market_items` (inserted/deleted by the black-market offer functions). See [Database Schema](../database.md).
- **Calls into / called from:** `modules/drugz.pwn` (drug catalog/pickups and the Drug Mission — included *after* `gPlayers[]` is declared), `modules/team.pwn` (`gTeams[]`, `TEAM_*` constants), `modules/quest.pwn` (`FireQuestEvent`, included at line 473 so the PM/bank/team handlers can reach it), `modules/real.pwn`, `modules/race.pwn`, `modules/trucking.pwn`, `modules/taxi.pwn`, `modules/tow.pwn`, `modules/bribe.pwn`, `modules/rampage.pwn`, and `modules/deathmatch.pwn`/`modules/combat.pwn` (all `#include`d from inside this file). `support/i18n.pwn` for every localized message. `radar.pwn`'s `HandleCarKill` reads/writes `WantedLevel`.

## Notes

- `ExtractPropperties` (note the typo, kept as-is since it's the real function name) assumes exactly `MAX_PLAYER_PROPERTIES` comma-separated tokens in the stored string; a malformed `users.properties` value could read past the array via the `token1`/`token2` split loop.
- `ID` and `Jailed` are declared on the `Player` enum but have no other reference anywhere in `src/` — both appear to be unused/vestigial fields.
- The Drug Mission (`ToggleDrugMission`, `CheckDrugzPickup`, `UpdateDrugMissionInfoText`) no longer lives here — it moved to [`drugz.pwn`](drugz.md) alongside the rest of the drug economy, and `UpdateBlackMarketRatio` has followed it there. The deal and black-market offer functions above are the drug code still defined in this file.
