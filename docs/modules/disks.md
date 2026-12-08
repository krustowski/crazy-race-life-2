# Data Disks (Hackerz)

Save disk pickups (model 1277) lying around San Andreas that only Hackerz can take. A hacker carries the disks in their pockets, finds them with the phone's disk scan, and burns one to get a failed car lock hack through. Admins add and remove the places a disk can lie with the in-game Disk Editor.

**Source:** `src/modules/disks.pwn` (~780 lines), with the pockets in `src/modules/inventory.pwn`

## Overview

`disk_spots` is the pool of places a disk can lie. At startup `InitDataDisks()` loads every row into `gDiskSpots[MAX_DISK_SPOTS]` (48 slots) and lays a disk at `DISKS_ACTIVE` (8) random spots, or at every spot when there are fewer.

- **Taking a disk.** A hacker who walks into a disk gets 1 to `DISK_MAX_AMOUNT` (3) disks (`CollectDataDisk`), as many towards the [disk quests](#quests). Anyone else gets a grey chat line and the disk stays where it is.
- **The replacement.** A taken disk comes back `DISK_RESPAWN_S` (5 minutes) later at another empty spot, picked at random. The spot it was taken from stays empty until then. A 30-second timer (`UpdateDataDisks`) does this, so the wait is up to 30 s longer.
- **Not saved.** Which spots hold a disk is not saved. A restart lays out a fresh random set.

The pickups are `PICKUP_TYPE_ALWAYS`: they stay until a hacker takes them, and the pickup retrigger delay (`IsPickupRetrigger`, 5 s) keeps the line for non-hackers from repeating while they stand on one.

## The seeded spots

`000036_data_disks.sql` seeds 26 spots, taken from the game's own map placements, where a hacker would look:

| Kind | Spots |
|---|---|
| Payphones and phone kiosks (models 1216, 1346, 1363) | 10 in Los Santos, 4 in San Fierro and Bayside, 6 in Las Venturas, 1 in Dillimore |
| Antennas | the Mulholland radio masts (2), the transmitter on Missionary Hill, the Big Ear dishes (2) |

Each spot was checked against the GTA:SA collision data (`utils/mapcheck`):

- The ground under it is near the object's base, and is not the object itself.
- Nothing solid is in the point or within 2.6 above it.
- There is room for a player around it, with walkable ground on at least 4 sides.

Payphone clusters were thinned to one spot per ~100 m, and every spot is at least 7 m from the other pickups in the database. `z` is the ground + 1.0, the height pickups placed in game stand at.

`area` is the name the scan gives: the zone the HUD shows there, looked up in the game's `info.zon` and `american.gxt` in 2D, so a hilltop above a zone's height limit still gets the zone's name.

## The phone's disk scan

Hackerz have one more phone entry, **Scan for data disks**. It is last in the list, so the other entries keep their place for everyone. `ScanForDataDisks` names the area of the nearest disk and a distance rounded up to 50 m steps (`DISK_SCAN_STEP_M`), never less than 50 m. It also says how many disks are out and how many the hacker carries:

```text
[ SCAN ] Nearest data disk signal: Rodeo, about 350 m away (8 signals in all, you carry 2 disks).
```

## The lock hack

The phone's vehicle lock option lets a hacker lock or unlock any property car within 7.5 units (see [Teams](team.md#hackerz-8)). The hack used to fail when the car's alarm was on, and on a 1-in-4 roll. Now `HackerLockHackGoesThrough` spends one data disk instead and the hack goes through.

- A hack with nothing in its way spends no disk.
- A disk also gets past an alarm left on by an earlier failed hack, and unlocks the car (the owner's own unlock already did that).
- Without a disk the hack fails as before and sets the alarm off.

## Quests

| Quest | Target | Reward |
|---|---|---|
| Find 5 data disks | 5 | $15,000 |
| Find 20 data disks | 20 | $50,000 |

`CollectDataDisk` fires `QUEST_EVT_DATA_DISK_FOUND` with the number of disks the pickup held, so the targets count disks, not pickups: 5 disks take 2 to 5 pickups. Disks spent on lock hacks do not count against them. Added by `000040_data_disk_quests.sql`, with the `QUEST_EVT_DATA_DISK_FOUND` (21) `quest_events` row, in all three locales. See [Quests](quest.md#events).

## Disk Editor

Reached through `/edit` → **Disk Editor**, so it has that command's gating (`IsPlayerAdmin` or `AdminLevel >= 4`). The dialog responses check it again (`CanUseDiskEditor`).

The main dialog (`DIALOG_DISK_EDITOR_MAIN`) lists every spot under an **Add a spot where you stand** row:

```text
ID   Area          State   Location
+    Add a spot where you stand
1    Commerce      Disk    1722, -1722
5    Rodeo         Taken   280, -1630
13   Juniper Hill  Empty   -2418, 719
```

`Disk` means a disk lies there now, `Taken` that its disk was taken and the replacement is pending, `Empty` neither.

- **Add.** Stand on foot, outdoors (interior 0, virtual world 0), where the disk should lie, and pick the first row. The position is taken at that moment. An input dialog asks for the area name the scan will give (1 to 31 characters, the HUD's zone name). The row is saved with the note "added in game by <name>". When fewer than `DISKS_ACTIVE` disks are out, the new spot can get one at once.
- **Go there / Remove.** Picking a spot opens **Go there** (teleports the admin to it, for checking a spot in game) and **Remove this spot** (deletes the row and the disk lying there; a disk owed is laid out at another spot). The spot is held by its id, so a list changed by another admin in the meantime does not remove the wrong one.

## Key Functions

| Function | Description |
|---|---|
| `stock InitDataDisks()` (`src/modules/disks.pwn:254`) | Loads `disk_spots` and lays out a fresh set of disks; called again, it drops the old ones first. Called from `RunGameModulesInits`. |
| `stock PlaceDataDisk(exclude = -1)` (`src/modules/disks.pwn:155`) | Lays a disk at a random empty spot, not at `exclude` unless no other spot is free. |
| `stock StockDataDisks()` (`src/modules/disks.pwn:203`) | Lays disks until `DISKS_ACTIVE` are out or on their way back. |
| `stock UpdateDataDisksAt(now)` (`src/modules/disks.pwn:224`) | Puts back the disks taken `DISK_RESPAWN_S` before `now`, then tops up. `public UpdateDataDisks()` calls it with `gettime()` every 30 s. |
| `stock CheckDataDiskPickup(playerid, pickupid)` (`src/modules/disks.pwn:363`) | From `OnPlayerPickUpPickup`: a hacker takes the disk, anyone else gets `I18N_DISK_NOT_HACKER`. |
| `stock CollectDataDisk(playerid, spot)` (`src/modules/disks.pwn:334`) | Gives 1–3 disks, fires `QUEST_EVT_DATA_DISK_FOUND` with that amount, removes the pickup and starts the spot's wait. |
| `stock FindNearestDataDisk(Float: X, Float: Y, Float: Z, &Float: distance)` (`src/modules/disks.pwn:390`) | The spot of the nearest disk out, or -1. |
| `stock ScanForDataDisks(playerid)` (`src/modules/disks.pwn:433`) | The phone's scan, Hackerz only. |
| `stock bool: HackerLockHackGoesThrough(playerid, bool: alarm, bool: unlucky)` (`src/modules/disks.pwn:477`) | Whether a hacker's lock hack goes ahead, spending a disk when the alarm or the roll was against it. |
| `stock AddDataDiskSpot(const area[], Float: X, Float: Y, Float: Z, const note[])` (`src/modules/disks.pwn:504`) | Saves a new spot (`%q` for the area and note) and adds it to the pool. |
| `stock RemoveDataDiskSpot(spot)` (`src/modules/disks.pwn:557`) | Deletes a spot, its disk with it. |
| `stock OnDiskEditorDialogResponse(playerid, dialogid, response, listitem, const inputtext[])` (`src/modules/disks.pwn:660`) | The editor's three dialogs, handed over from `OnDialogResponse`. |

## Data & Integration

- **Database tables:** `disk_spots` (id, area, note, x/y/z), the player's disks in `inventory` (see [Player Core](player.md#inventory)), and `disk_pickups` (`000039`), one row per pickup (`LogDataDiskPickup`, for the [Web Portal](../portal.md)'s stats and map; the gamemode never reads it). See [Database Schema](../database.md#hackerz-data-disks-inventory).
- **Reads/writes `gPlayers[]`:** `Items[ITEM_DATA_DISK]` through `GivePlayerItem`/`TakePlayerItem`/`GetPlayerItem`; `TeamID` through `IsPlayerInTeam`.
- **Calls into:** `support/helpers.pwn` (`EnsurePickupCreated`), `support/i18n.pwn` (`I18N_DISK_*`), `modules/quest.pwn` (`FireQuestEvent`).
- **Called from:** `main.pwn` (`OnPlayerPickUpPickup`), `support/response.pwn` (the phone's lock and scan options, `/edit`), `support/timers.pwn` (`TIMER_UPDATE_DATA_DISKS`), `support/boot.pwn`.
- **Include order:** `includes.pwn` puts it after `modules/prizes.pwn`, so after `support/dialogs.pwn` (the `DIALOG_DISK_EDITOR_*` ids, `0xE1`–`0xE3`) and before `support/response.pwn`.
- **Tests:** `tests/test_disks.pwn` covers the seeded spots, taking a disk (hackers only), its quest progress and its replacement, the scan, the lock hack's disk, the editor's add and remove, and saving and loading the pockets.
