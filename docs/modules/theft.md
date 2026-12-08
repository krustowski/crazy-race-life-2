# Car Theft

Driving off in the car of a personal property someone else owns. It counts toward two quests, Steal 5 cars and Steal 50 cars.

**Source:** `src/modules/theft.pwn` (~215 lines)

## How a theft counts

1. A player takes the wheel of a property car (`OnPlayerStateChange` → `StartVehicleTheft`). It is a theft when:
    - the property is personal (`PROPERTY_TYPE_PERSONAL`) and owned, so it has a car at all,
    - the player does not own it,
    - the car has not been counted as stolen since it last spawned.
2. Where the car stood is remembered. A 2-second timer (`CheckVehicleThefts`) measures how far the car is from there now.
3. At `THEFT_MIN_DISTANCE` (100 m) the theft counts: the thief gets `I18N_VEHICLE_STOLEN` and `QUEST_EVT_VEHICLE_STOLEN` fires.
4. The car then counts for nobody until it spawns again: `OnVehicleSpawn` (a respawn, after being destroyed, or the owner's `/property` respawn) or a new car placed by `real.pwn` clears it (`ClearPropertyVehicleTheft`). Getting in and out of the same car counts nothing.

Getting out of the car, or the car being gone, ends a theft uncounted. So does someone else's theft of the same car counting first.

Property cars stand locked, so in practice a theft starts with a hacker's lock hack (the phone's vehicle lock option, see [Data Disks](disks.md#the-lock-hack)). Anyone who finds such a car open can drive it off too, and it counts for them as well.

## Quests

| Quest | Target | Reward |
|---|---|---|
| Steal 5 cars | 5 | $20,000 |
| Steal 50 cars | 50 | $150,000 |

Added by `000038_car_theft_quests.sql`, with the `QUEST_EVT_VEHICLE_STOLEN` (20) `quest_events` row, in all three locales. See [Quests](quest.md#events).

## Key Functions

| Function | Description |
|---|---|
| `stock GetPropertyOfVehicle(vehicleid)` (`src/modules/theft.pwn:38`) | The owned property (`gProperties[]` index) whose car this is, or -1. |
| `stock bool: IsVehicleTheft(playerid, arrayid)` (`src/modules/theft.pwn:58`) | Whether driving off in that property's car would be a theft that can still count. |
| `stock StartVehicleTheft(playerid, vehicleid)` (`src/modules/theft.pwn:91`) | From `OnPlayerStateChange` when a player becomes a driver; starts a theft and remembers where the car stood. |
| `stock UpdateVehicleTheft(playerid, vehicleid, Float: X, Float: Y, Float: Z)` (`src/modules/theft.pwn:143`) | Measures one theft against where the car is; counts it at 100 m. `vehicleid` 0 means the player is no longer driving. |
| `public CheckVehicleThefts()` (`src/modules/theft.pwn:183`) | The 2-second timer (`TIMER_CHECK_VEHICLE_THEFTS`) over every theft in progress. |
| `stock ClearPropertyVehicleTheft(arrayid)` (`src/modules/theft.pwn:78`) | The property's car can be stolen (and counted) again. |
| `stock ResetPlayerVehicleTheft(playerid)` (`src/modules/theft.pwn:70`) | Ends a player's theft uncounted: on leaving the driver's seat and in `ResetPlayerState`. |

## Data & Integration

- **State:** `gTheftProperty[MAX_PLAYERS]` (the property of the car a player is driving off in, -1 for none), `gTheftStart[MAX_PLAYERS][Coords]`, `gPropertyVehicleStolen[MAX_PROPERTIES]`. None of it is saved: a restart clears it.
- **Log:** every counted theft is a `vehicle_thefts` row (`000039`, `LogVehicleTheft`): the thief, the owner and property then, the model, where the thief got in, and when. The [Web Portal](../portal.md) shows them in its stats and as a map layer; the gamemode never reads them.
- **Reads `gProperties[]`:** `Type`, `Occupied`, `UserID` (through `IsPlayerOwnerOfArrayID`) and `Vehicle[ID]`. See [Real Estate](real.md).
- **Calls into:** `modules/quest.pwn` (`FireQuestEvent`).
- **Tests:** `tests/test_theft.pwn` (`VehicleTheftCountsOncePerCar`).
