-- +goose up

-- Combat mission 4 (000026) had three points nobody could reach. Two gunmen
-- and a briefcase stayed behind on every run, and one of the gunmen could be
-- seen but not shot.
--
-- The gunman at (2672, 800) and the briefcase at (2690, 820) were inside the
-- slab's east end: from x 2656 east the building site model is a solid
-- block from z 4.32 to 9.95, not basement. The gunman at (2570, 830) stood
-- on the basement floor under the excavation's earth bank, 3.2 below its
-- surface.
--
-- Each moves to the basement and pit, so the counts there stay the same:
-- the gunman to the basement's east end under the slab, the briefcase to
-- the open pit, the other gunman 9 units south-east, out from under the
-- bank. All three have a floor 1.0 below, nothing above but the slab or
-- sky, and can be walked to from the start.
UPDATE "combat_coords" SET "x" = 2650.0, "y" = 795.0
	WHERE "mission_id" = 4 AND "type" = 2 AND "x" = 2672.0 AND "y" = 800.0;
UPDATE "combat_coords" SET "x" = 2575.0, "y" = 822.0
	WHERE "mission_id" = 4 AND "type" = 2 AND "x" = 2570.0 AND "y" = 830.0;
UPDATE "combat_coords" SET "x" = 2625.0, "y" = 840.0
	WHERE "mission_id" = 4 AND "type" = 1 AND "x" = 2690.0 AND "y" = 820.0;

-- +goose Down
UPDATE "combat_coords" SET "x" = 2672.0, "y" = 800.0
	WHERE "mission_id" = 4 AND "type" = 2 AND "x" = 2650.0 AND "y" = 795.0;
UPDATE "combat_coords" SET "x" = 2570.0, "y" = 830.0
	WHERE "mission_id" = 4 AND "type" = 2 AND "x" = 2575.0 AND "y" = 822.0;
UPDATE "combat_coords" SET "x" = 2690.0, "y" = 820.0
	WHERE "mission_id" = 4 AND "type" = 1 AND "x" = 2625.0 AND "y" = 840.0;
