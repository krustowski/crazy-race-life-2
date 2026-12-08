-- +goose up

-- Data disk quests: find 5 and 20 disks. QUEST_EVT_DATA_DISK_FOUND (21) fires
-- when a hacker takes a data disk pickup (src/modules/disks.pwn,
-- CollectDataDisk) with the number of disks it held, 1 to DISK_MAX_AMOUNT
-- (3), so the targets count disks, not pickups. Only Hackerz can take a disk.
--
-- ids continue from 25; seq_no continues the 10-step ladder from 250. As in
-- 000023, descriptions contain no "\n", and Czech and Bosnian strings stay
-- diacritic-free.

-- Mirrors the QuestEvent enum in src/modules/quest.pwn -- ids must agree.
INSERT INTO "quest_events" VALUES (21,'QUEST_EVT_DATA_DISK_FOUND');

INSERT INTO "quest_types" ("id","event","target","reward","seq_no","active") VALUES
	(26, 21,  5, 15000, 260, 1),
	(27, 21, 20, 50000, 270, 1);

INSERT INTO "quest_labels" ("quest_type","locale","label","desc") VALUES
	(26, 0, 'Find 5 data disks','Join the Hackerz team and pick up 5 data disks (save disk pickups) around San Andreas. Scan for data disks on the phone (Y) names the area of the nearest one and how far it is. One pickup holds 1 to 3 disks.'),
	(26, 1, 'Najdi 5 datovych disket','Pridej se k tymu Hackerz a seber 5 datovych disket (pickupy diskety) po San Andreas. Scan for data disks v mobilu (Y) ti rekne oblast te nejblizsi a jak je daleko. Jeden pickup ma 1 az 3 diskety.'),
	(26, 2, 'Nadji 5 disketa s podacima','Pridruzi se timu Hackerz i pokupi 5 disketa s podacima (pickupi diskete) po San Andreasu. Scan for data disks na mobitelu (Y) ti kaze podrucje najblize i koliko je daleko. Jedan pickup ima 1 do 3 diskete.'),
	(27, 0, 'Find 20 data disks','Keep hunting and pick up 20 data disks in all. A taken disk comes back 5 minutes later somewhere else, so follow the scan around the map. Disks get a failed car lock hack through.'),
	(27, 1, 'Najdi 20 datovych disket','Pokracuj v hledani a seber celkem 20 datovych disket. Sebrana disketa se za 5 minut objevi jinde, takze se ridi scanem po cele mape. Diskety protlaci i nevydareny hack zamku auta.'),
	(27, 2, 'Nadji 20 disketa s podacima','Nastavi s potragom i pokupi ukupno 20 disketa s podacima. Pokupljena disketa se za 5 minuta pojavi negdje drugdje, pa prati scan po cijeloj mapi. Diskete provuku i neuspjeli hak brave auta.');

-- +goose Down
DELETE FROM "quests" WHERE "quest_type" IN (26, 27);
DELETE FROM "quest_labels" WHERE "quest_type" IN (26, 27);
DELETE FROM "quest_types" WHERE "id" IN (26, 27);
DELETE FROM "quest_events" WHERE "id" = 21;
