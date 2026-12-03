-- +goose up

-- One more hidden Pumpkin ($1.5M, src/modules/prizes.pwn), up in El Castillo
-- del Diablo, shown (hidden 0). Unlike the 11 of 000031 it was not in the
-- production database, so it takes the next free id (12 on a database built
-- from the migrations) rather than a fixed one that could already be taken;
-- the guard on its coordinates keeps it from being added twice.
INSERT INTO "prize_coords" ("type","name","comment","x","y","z","hidden")
SELECT 2, NULL, 'El Castillo del Diablo', 31.86, 2278.12, 114.98, 0
WHERE NOT EXISTS (
	SELECT 1 FROM "prize_coords" WHERE "type" = 2 AND "x" = 31.86 AND "y" = 2278.12 AND "z" = 114.98
);

-- +goose Down
DELETE FROM "prize_coords" WHERE "type" = 2 AND "x" = 31.86 AND "y" = 2278.12 AND "z" = 114.98;
