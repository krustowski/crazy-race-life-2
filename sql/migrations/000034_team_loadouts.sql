-- +goose up

-- New team loadouts: each team gets a signature melee weapon, a gun that fits
-- the job and, for some, one tool or throwable for fun. Most teams used to get
-- a knife and a Tec-9, and Police (AK-47 + M4) and Taximen (AK-47 + M4) listed
-- two guns in the same slot, so the second one silently replaced the first.
--
-- Rules every loadout keeps (see modules/anticheat_ledger.pwn):
--   * one weapon per slot (test_team.pwn checks this);
--   * no heat-seeker, flamethrower or minigun (the anticheat kicks for those),
--     no rocket launcher (spawn griefing), and no satchel charge: the client
--     adds a detonator that GivePlayerWeapon never granted;
--   * melee weapons, the camera and the parachute take ammo 1 or more, since
--     OnPlayerSpawn skips an entry whose ammo is 0;
--   * at most 11 entries (MAX_TEAM_WEAPONS), padded with zeros.
-- Tools and throwables come first and the main gun last: the 2 s give timers
-- are set in this order, so that is the one a player ends up holding.
--
--  1 Mechanics  chainsaw, fire extinguisher, 9mm
--  2 Adminz     parachute, katana, sniper rifle, Desert Eagle
--  3 Police     nightstick, shotgun, MP5, M4, 9mm
--  4 Truckerz   pool cue, country rifle, shotgun
--  5 Taximen    baseball bat, Tec-9, Desert Eagle
--  6 Dustmen    shovel, 9mm
--  7 Pizzaboyz  knife, micro Uzi (fires from the scooter)
--  8 Hackerz    camera, silenced 9mm
--  9 Dealerz    molotovs, brass knuckles, AK-47, Tec-9
-- 10 Robberz    tear gas, baseball bat, sawn-off, micro Uzi, silenced 9mm
UPDATE "teams" SET "weapons" = '9,42,22,0,0,0,0,0,0,0,0',     "ammu" = '1,500,150,0,0,0,0,0,0,0,0'        WHERE "id" = 1;
UPDATE "teams" SET "weapons" = '46,8,34,24,0,0,0,0,0,0,0',    "ammu" = '1,1,20,100,0,0,0,0,0,0,0'         WHERE "id" = 2;
UPDATE "teams" SET "weapons" = '3,25,29,31,22,0,0,0,0,0,0',   "ammu" = '1,50,300,150,200,0,0,0,0,0,0'     WHERE "id" = 3;
UPDATE "teams" SET "weapons" = '7,33,25,0,0,0,0,0,0,0,0',     "ammu" = '1,30,60,0,0,0,0,0,0,0,0'          WHERE "id" = 4;
UPDATE "teams" SET "weapons" = '5,32,24,0,0,0,0,0,0,0,0',     "ammu" = '1,200,70,0,0,0,0,0,0,0,0'         WHERE "id" = 5;
UPDATE "teams" SET "weapons" = '6,22,0,0,0,0,0,0,0,0,0',      "ammu" = '1,100,0,0,0,0,0,0,0,0,0'          WHERE "id" = 6;
UPDATE "teams" SET "weapons" = '4,28,0,0,0,0,0,0,0,0,0',      "ammu" = '1,250,0,0,0,0,0,0,0,0,0'          WHERE "id" = 7;
UPDATE "teams" SET "weapons" = '43,23,0,0,0,0,0,0,0,0,0',     "ammu" = '50,150,0,0,0,0,0,0,0,0,0'         WHERE "id" = 8;
UPDATE "teams" SET "weapons" = '18,1,30,32,0,0,0,0,0,0,0',    "ammu" = '3,1,150,250,0,0,0,0,0,0,0'        WHERE "id" = 9;
UPDATE "teams" SET "weapons" = '17,5,26,28,23,0,0,0,0,0,0',   "ammu" = '3,1,50,300,170,0,0,0,0,0,0'       WHERE "id" = 10;

-- +goose Down
UPDATE "teams" SET "weapons" = '4,32,0,0,0,0,0,0,0,0,0',  "ammu" = '1,500,0,0,0,0,0,0,0,0,0'      WHERE "id" = 1;
UPDATE "teams" SET "weapons" = '32,0,0,0,0,0,0,0,0,0,0',  "ammu" = '1000,0,0,0,0,0,0,0,0,0,0'     WHERE "id" = 2;
UPDATE "teams" SET "weapons" = '30,31,32,0,0,0,0,0,0,0,0', "ammu" = '500,100,111,0,0,0,0,0,0,0,0' WHERE "id" = 3;
UPDATE "teams" SET "weapons" = '32,0,0,0,0,0,0,0,0,0,0',  "ammu" = '100,0,0,0,0,0,0,0,0,0,0'      WHERE "id" = 4;
UPDATE "teams" SET "weapons" = '5,30,31,0,0,0,0,0,0,0,0', "ammu" = '1,100,1000,0,0,0,0,0,0,0,0'    WHERE "id" = 5;
UPDATE "teams" SET "weapons" = '4,32,0,0,0,0,0,0,0,0,0',  "ammu" = '1,10,0,0,0,0,0,0,0,0,0'       WHERE "id" = 6;
UPDATE "teams" SET "weapons" = '4,24,0,0,0,0,0,0,0,0,0',  "ammu" = '1,111,0,0,0,0,0,0,0,0,0'      WHERE "id" = 7;
UPDATE "teams" SET "weapons" = '4,24,0,0,0,0,0,0,0,0,0',  "ammu" = '1,111,0,0,0,0,0,0,0,0,0'      WHERE "id" = 8;
UPDATE "teams" SET "weapons" = '4,32,0,0,0,0,0,0,0,0,0',  "ammu" = '1,100,0,0,0,0,0,0,0,0,0'      WHERE "id" = 9;
UPDATE "teams" SET "weapons" = '5,23,26,28,0,0,0,0,0,0,0', "ammu" = '1,170,50,300,0,0,0,0,0,0,0'  WHERE "id" = 10;
