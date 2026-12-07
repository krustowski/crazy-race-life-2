-- +goose up

-- Five skins a team, all five slots of "skins", for a random team skin on
-- joining later. Until then SetPlayerTeamEx puts a joining player in the first
-- one, so the first is each team's signature look; Mechanics keep 50 and
-- Robberz 271 there. Most teams used to wear a skin that had nothing to do
-- with the job (Taximen a Grove Street gangster, Adminz a drug dealer), and
-- Mechanics/Truckerz (50) and Adminz/Dealerz (29) shared one.
--
-- Rules every list keeps (test_team.pwn's TeamSkinsAreValid checks them):
--   * five skins, each one the client has: 0-311, not 74;
--   * no skin twice, in the team or across teams, so a skin tells the team;
--   * a skin 0 would read as an empty slot (ExtractSkinsFromString), so none.
-- 307 needs a 0.3.7 RC3+ client, which /skin already assumes (it takes 0-311).
--
--  1 Mechanics  mechanic, Dwaine, Jethro, Michelle Cannes, construction worker
--  2 Adminz     two MIB agents, Mike Toreno, FBI agent, businesswoman
--  3 Police     LSPD, SFPD (female), LVPD, LSPD motorbike cop, SWAT
--  4 Truckerz   trucker, farmer, Mr. Whittaker (RS Haul), cowboy, farmer (female)
--  5 Taximen    cab drivers (four), chauffeur
--  6 Dustmen    airport ground worker and construction worker (hi-vis), janitor,
--               gardener, homeless (the old Dustmen skin)
--  7 Pizzaboyz  Well Stacked Pizza, Cluckin' Bell, Burger Shot (female),
--               hot dog vendor, noodle vendor
--  8 Hackerz    Zero, scientist, punk, hippy, street girl
--  9 Dealerz    drug dealers of SF, LS and LV, biker dealer, Catalina
-- 10 Robberz    Ryder, Ryder in a robbery mask, Balla, Vagos, Denise
UPDATE "teams" SET "skins" = '50,268,42,192,27'     WHERE "id" = 1;
UPDATE "teams" SET "skins" = '165,166,295,286,141'  WHERE "id" = 2;
UPDATE "teams" SET "skins" = '280,307,282,284,285'  WHERE "id" = 3;
UPDATE "teams" SET "skins" = '202,133,15,34,201'    WHERE "id" = 4;
UPDATE "teams" SET "skins" = '261,7,182,142,255'    WHERE "id" = 5;
UPDATE "teams" SET "skins" = '16,260,8,35,230'      WHERE "id" = 6;
UPDATE "teams" SET "skins" = '155,167,205,168,209'  WHERE "id" = 7;
UPDATE "teams" SET "skins" = '289,70,181,72,13'     WHERE "id" = 8;
UPDATE "teams" SET "skins" = '29,28,30,254,298'     WHERE "id" = 9;
UPDATE "teams" SET "skins" = '271,86,102,108,195'   WHERE "id" = 10;

-- +goose Down
UPDATE "teams" SET "skins" = '50,0,0,0,0'   WHERE "id" = 1;
UPDATE "teams" SET "skins" = '29,0,0,0,0'   WHERE "id" = 2;
UPDATE "teams" SET "skins" = '285,0,0,0,0'  WHERE "id" = 3;
UPDATE "teams" SET "skins" = '50,0,0,0,0'   WHERE "id" = 4;
UPDATE "teams" SET "skins" = '107,0,0,0,0'  WHERE "id" = 5;
UPDATE "teams" SET "skins" = '230,0,0,0,0'  WHERE "id" = 6;
UPDATE "teams" SET "skins" = '250,0,0,0,0'  WHERE "id" = 7;
UPDATE "teams" SET "skins" = '170,0,0,0,0'  WHERE "id" = 8;
UPDATE "teams" SET "skins" = '29,0,0,0,0'   WHERE "id" = 9;
UPDATE "teams" SET "skins" = '271,0,0,0,0'  WHERE "id" = 10;
