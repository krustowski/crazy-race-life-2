-- +goose up

-- The hidden treasure prizes (src/modules/prizes.pwn): 4 Tikis ($10M each)
-- and 7 Pumpkins ($1.5M each), placed in-game. Taken from the production
-- database snapshot of 2026-11-25 (CR922A55.DB, at version 27); ids, names
-- and comments are kept as they are there, coordinates to the 3 decimals
-- they were saved with. 000001 created prize_coords empty and 000015 and
-- 000028 left it out, so a database built from the migrations had no prizes.
--
-- All 11 were shown (hidden 0) in that snapshot and are seeded so. Walking
-- into one pays out and hides it for good; /edit -> Prize Editor shows it
-- again. As in 000015, every insert is INSERT OR IGNORE: where the rows are
-- already there (production) this migration only records the version and
-- keeps which prizes have been found.
INSERT OR IGNORE INTO "prize_coords" ("id","type","name","comment","x","y","z","hidden") VALUES
	(1, 1, NULL, 'the freight wagon on rails in docks', 2254.107, -2261.67, 13.929, 0),
	(2, 1, NULL, NULL, 2130.374, -2275.248, 14.338, 0),
	(3, 2, NULL, NULL, 1090.54, -72.09, 53.63, 0),
	(4, 1, NULL, NULL, 2803.757, -1245.871, 49.152, 0),
	(5, 1, NULL, 'Los Santos Marina', 776.65, -1720.5, 12.5, 0),
	(6, 2, '', '', -2665.97, 2320.35, 23.6, 0),
	(7, 2, '', '', -773.69, 2425.19, 157.09, 0),
	(8, 2, '', '', -1318.36, 2540.12, 87.73, 0),
	(9, 2, '', '', -882.13, 1923.58, 139.74, 0),
	(10, 2, '', '', -1511.56, 1377.97, 3.22, 0),
	(11, 2, '', 'Hankypanky Point', 2642.24, 270.06, 53.71, 0);

-- +goose Down
DELETE FROM "prize_coords" WHERE "id" BETWEEN 1 AND 11;
