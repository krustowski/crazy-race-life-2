-- +goose up

-- Data disks (src/modules/disks.pwn): save disk pickups (model 1277) that only
-- Hackerz can take. disk_spots is the pool of places a disk can lie: the
-- gamemode keeps DISKS_ACTIVE of them stocked at a time and puts a taken disk
-- back at another spot a while later. /edit -> Disk Editor adds and removes
-- spots in game.
--
-- area is what the phone's disk scan names for a spot: the GTA:SA zone the HUD
-- shows there (data/info.zon + text/american.gxt, looked up in 2D, so a hilltop
-- above a zone's height still gets its name). z is the ground + 1.0, the
-- height pickups placed in game stand at.
--
-- The 26 spots below come from the game's own map placements: payphones and
-- phone kiosks (models 1216, 1346, 1363), and for a few the antenna landmarks
-- (the Mulholland radio masts, the transmitter on Missionary Hill, the Big
-- Ear dishes). Each one was checked against the collision data
-- (utils/mapcheck): ground under it near the object's base and not on the
-- object itself, nothing solid in the point or within 2.6 above it, room for
-- a player around it and walkable ground on at least 4 sides. Payphone
-- clusters were thinned to one spot per ~100 m, and every spot is at least
-- 7 m from the other pickups in the database. As in 000031, the inserts are
-- INSERT OR IGNORE: a spot removed in game is not taken as missing.
CREATE TABLE IF NOT EXISTS "disk_spots" (
	"id"	INTEGER,
	"area"	TEXT NOT NULL,
	"note"	TEXT,
	"x"	REAL NOT NULL,
	"y"	REAL NOT NULL,
	"z"	REAL NOT NULL,
	PRIMARY KEY("id" AUTOINCREMENT)
);

INSERT OR IGNORE INTO "disk_spots" ("id","area","note","x","y","z") VALUES
	(1, 'Commerce', 'payphones outside Unity Station', 1722.13, -1722.40, 13.55),
	(2, 'Little Mexico', 'payphones on the corner', 1804.30, -1600.00, 14.05),
	(3, 'Idlewood', 'payphone at the gas station', 2070.11, -1767.12, 13.56),
	(4, 'Jefferson', 'payphone at the motel', 2167.52, -1155.81, 24.87),
	(5, 'Rodeo', 'payphone on the clifftop road', 280.30, -1630.32, 33.32),
	(6, 'Rodeo', 'phone kiosk', 249.31, -1447.98, 13.61),
	(7, 'Rodeo', 'payphones', 354.70, -1365.41, 14.47),
	(8, 'Rodeo', 'phone kiosk', 546.38, -1495.89, 14.49),
	(9, 'Richman', 'payphones', 637.57, -1229.77, 17.82),
	(10, 'Santa Maria Beach', 'payphone on the pier', 376.80, -1716.09, 23.73),
	(11, 'Mulholland', 'radio mast on the hill', 915.05, -799.82, 114.45),
	(12, 'Mulholland', 'radio mast on the hill', 1463.42, -779.03, 92.51),
	(13, 'Juniper Hill', 'payphone at the supermarket', -2418.24, 718.67, 35.17),
	(14, 'Esplanade North', 'payphone at Pier 69', -1697.89, 1334.48, 7.19),
	(15, 'Cranberry Station', 'payphones at the train station', -1967.36, 161.27, 27.69),
	(16, 'Missionary Hill', 'beside the transmitter and its dishes', -2506.00, -660.00, 139.32),
	(17, 'Bayside', 'phone kiosk at the marina', -2550.37, 2322.08, 4.98),
	(18, 'Roca Escalante', 'payphones', 2277.78, 2524.37, 10.82),
	(19, 'Greenglass College', 'phone kiosk', 1099.16, 1200.14, 10.82),
	(20, 'Blackfield', 'phone kiosk', 1112.98, 1380.75, 10.82),
	(21, 'Randolph Industrial Estate', 'phone kiosk', 1574.73, 738.58, 10.82),
	(22, 'LVA Freight Depot', 'phone kiosk', 1559.96, 1014.92, 10.82),
	(23, 'Las Venturas Airport', 'phone kiosk', 1686.95, 1268.11, 10.82),
	(24, 'Dillimore', 'phone kiosk', 674.03, -589.09, 16.34),
	(25, 'Bone County', 'below a Big Ear dish', -313.47, 1281.34, 36.09),
	(26, 'The Big Ear', 'below a Big Ear dish', -178.83, 1537.59, 35.89);

-- What a player carries besides cash and drugz: one row per user and item kind
-- (src/modules/inventory.pwn). item_types mirrors the ITEM_* enum in
-- src/modules/player.pwn -- ids must agree.
CREATE TABLE IF NOT EXISTS "item_types" (
	"id"	INTEGER,
	"name"	TEXT NOT NULL UNIQUE,
	PRIMARY KEY("id")
);

INSERT OR IGNORE INTO "item_types" ("id","name") VALUES
	(1, 'ITEM_DATA_DISK');

CREATE TABLE IF NOT EXISTS "inventory" (
	"user_id"	INTEGER NOT NULL,
	"item"	INTEGER NOT NULL,
	"amount"	INTEGER NOT NULL DEFAULT 0,
	PRIMARY KEY("user_id","item"),
	FOREIGN KEY("user_id") REFERENCES "users"("id"),
	FOREIGN KEY("item") REFERENCES "item_types"("id")
);

-- +goose Down
DROP TABLE IF EXISTS "inventory";
DROP TABLE IF EXISTS "item_types";
DROP TABLE IF EXISTS "disk_spots";
