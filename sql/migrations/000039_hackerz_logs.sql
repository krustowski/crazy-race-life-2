-- +goose up

-- Logs of the Hackerz features, for the portal's stats and map: one row per
-- data disk pickup a hacker takes (src/modules/disks.pwn, CollectDataDisk)
-- and one per car theft that counts (src/modules/theft.pwn,
-- UpdateVehicleTheft). Neither is read back by the gamemode. Times are unix
-- seconds from gettime().
--
-- disk_pickups.spot_id has no foreign key: the Disk Editor can delete a spot,
-- and its pickups stay counted. vehicle_thefts keeps the owner and the
-- property as they were at the theft (a property changes hands), x/y/z is
-- where the thief got in, and model the car's model id.

CREATE TABLE IF NOT EXISTS "disk_pickups" (
	"id"	INTEGER,
	"user_id"	INTEGER NOT NULL,
	"spot_id"	INTEGER NOT NULL,
	"amount"	INTEGER NOT NULL,
	"taken_at"	INTEGER NOT NULL,
	PRIMARY KEY("id" AUTOINCREMENT),
	FOREIGN KEY("user_id") REFERENCES "users"("id")
);

CREATE INDEX IF NOT EXISTS "disk_pickups_user" ON "disk_pickups" ("user_id");

CREATE TABLE IF NOT EXISTS "vehicle_thefts" (
	"id"	INTEGER,
	"user_id"	INTEGER NOT NULL,
	"owner_id"	INTEGER NOT NULL,
	"property_id"	INTEGER NOT NULL,
	"model"	INTEGER NOT NULL,
	"x"	REAL NOT NULL,
	"y"	REAL NOT NULL,
	"z"	REAL NOT NULL,
	"stolen_at"	INTEGER NOT NULL,
	PRIMARY KEY("id" AUTOINCREMENT),
	FOREIGN KEY("user_id") REFERENCES "users"("id")
);

CREATE INDEX IF NOT EXISTS "vehicle_thefts_user" ON "vehicle_thefts" ("user_id");
CREATE INDEX IF NOT EXISTS "vehicle_thefts_property" ON "vehicle_thefts" ("property_id");

-- +goose Down
DROP INDEX IF EXISTS "vehicle_thefts_property";
DROP INDEX IF EXISTS "vehicle_thefts_user";
DROP TABLE IF EXISTS "vehicle_thefts";
DROP INDEX IF EXISTS "disk_pickups_user";
DROP TABLE IF EXISTS "disk_pickups";
