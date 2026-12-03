-- +goose up

-- Race 17 "Bone County Parkour Park Bike Challenge", built in-game on
-- 2026-11-29 on the r2 test server: 20 checkpoints along the Bone County
-- Parkour Park's course (support/parkour.pwn), from beside the /port
-- teleport up to the end of the course. Players bring their own bike (the
-- mountain bikes and BMXs at the course's start, support/vehicles.pwn).
--
-- It was never on the production database, whose race and race_coords ids
-- could not be checked, so neither id is fixed: the race takes the next free
-- one (17 on a database built from the migrations) and its checkpoints
-- follow it by name. A database that has the race already (the r2 server
-- it was built on) is left as it is.
INSERT INTO "races" ("name","type","cost_dollars","prize_dollars","start_x","start_y","start_z")
SELECT 'Bone County Parkour Park Bike Challenge', 1, 1337, 59000, -267.81, 2195.98, 111.6
WHERE NOT EXISTS (SELECT 1 FROM "races" WHERE "name" = 'Bone County Parkour Park Bike Challenge');

INSERT INTO "race_coords" ("race_id","seq_no","x","y","z","rot")
SELECT r."id", c.seq_no, c.x, c.y, c.z, c.rot
FROM "races" r, (
	SELECT 1 AS seq_no, -245.16 AS x, 2192.85 AS y, 112.24 AS z, 0.0 AS rot
	UNION ALL SELECT 2, -231.88, 2191.01, 113.35, 0.0
	UNION ALL SELECT 3, -219.76, 2189.33, 114.44, 0.0
	UNION ALL SELECT 4, -207.89, 2190.05, 115.44, 0.0
	UNION ALL SELECT 5, -196.86, 2194.91, 116.43, 0.0
	UNION ALL SELECT 6, -186.76, 2201.52, 117.94, 0.0
	UNION ALL SELECT 7, -177.47, 2208.23, 119.25, 0.0
	UNION ALL SELECT 8, -167.99, 2215.45, 120.34, 0.0
	UNION ALL SELECT 9, -157.14, 2221.86, 121.45, 0.0
	UNION ALL SELECT 10, -146.15, 2227.0, 122.64, 0.0
	UNION ALL SELECT 11, -133.01, 2231.54, 123.97, 0.0
	UNION ALL SELECT 12, -122.63, 2236.4, 125.24, 0.0
	UNION ALL SELECT 13, -111.0, 2243.51, 126.55, 0.0
	UNION ALL SELECT 14, -100.46, 2251.43, 125.45, 0.0
	UNION ALL SELECT 15, -86.78, 2261.52, 125.55, 0.0
	UNION ALL SELECT 16, -68.46, 2258.84, 121.69, 0.0
	UNION ALL SELECT 17, -47.26, 2252.21, 121.3, 0.0
	UNION ALL SELECT 18, -13.8, 2241.31, 121.3, 0.0
	UNION ALL SELECT 19, 10.01, 2232.2, 125.17, 0.0
	UNION ALL SELECT 20, 26.88, 2242.57, 126.67, 0.0
) c
WHERE r."name" = 'Bone County Parkour Park Bike Challenge'
AND NOT EXISTS (SELECT 1 FROM "race_coords" rc WHERE rc."race_id" = r."id");

-- +goose Down
DELETE FROM "race_coords" WHERE "race_id" IN (SELECT "id" FROM "races" WHERE "name" = 'Bone County Parkour Park Bike Challenge');
DELETE FROM "races" WHERE "name" = 'Bone County Parkour Park Bike Challenge';
