-- +goose up

-- Car theft quests: 5 and 50 stolen cars. QUEST_EVT_VEHICLE_STOLEN (20) fires
-- when a player drives the car of a personal property they do not own at
-- least THEFT_MIN_DISTANCE (100 m) from where they got in
-- (src/modules/theft.pwn). A car counts once until it respawns, so the targets
-- count stolen cars, not trips in the same one.
--
-- ids continue from 23; seq_no continues the 10-step ladder from 230. As in
-- 000023, descriptions contain no "\n", and Czech and Bosnian strings stay
-- diacritic-free.

-- Mirrors the QuestEvent enum in src/modules/quest.pwn -- ids must agree.
INSERT INTO "quest_events" VALUES (20,'QUEST_EVT_VEHICLE_STOLEN');

INSERT INTO "quest_types" ("id","event","target","reward","seq_no","active") VALUES
	(24, 20,  5,  20000, 240, 1),
	(25, 20, 50, 150000, 250, 1);

INSERT INTO "quest_labels" ("quest_type","locale","label","desc") VALUES
	(24, 0, 'Steal 5 cars','Drive off with the car of a house someone else owns (a red house pickup) and get it at least 100 m away. Those cars stand locked: the Hackerz crack the locks with the phone (Y), and a data disk gets a failed hack through.'),
	(24, 1, 'Ukradni 5 aut','Odjed s autem domu, ktery vlastni nekdo jiny (pickup cerveneho domku), a dostan ho aspon 100 m daleko. Ta auta stoji zamcena: Hackerz jim zamky prolomi telefonem (Y) a datova disketa protlaci i nevydareny hack.'),
	(24, 2, 'Ukradi 5 auta','Odvezi se autom kuce koju posjeduje neko drugi (pickup crvene kucice) i odvedi ga najmanje 100 m dalje. Ta auta stoje zakljucana: Hackerz im provale brave telefonom (Y), a disketa s podacima provuce i neuspjeli hak.'),
	(25, 0, 'Steal 50 cars','Keep the car theft business going and drive off with 50 cars from houses other players own. A car counts once until it respawns, so look for a new one each time.'),
	(25, 1, 'Ukradni 50 aut','Pokracuj v kradezich aut a odjed s 50 auty od domu, ktere vlastni jini hraci. Auto se pocita jednou, dokud se znovu neobjevi, takze pokazde hledej nove.'),
	(25, 2, 'Ukradi 50 auta','Nastavi s kradjama auta i odvezi se s 50 auta od kuca koje posjeduju drugi igraci. Auto se racuna jednom dok se ponovo ne pojavi, pa svaki put trazi novo.');

-- +goose Down
DELETE FROM "quests" WHERE "quest_type" IN (24, 25);
DELETE FROM "quest_labels" WHERE "quest_type" IN (24, 25);
DELETE FROM "quest_types" WHERE "id" IN (24, 25);
DELETE FROM "quest_events" WHERE "id" = 20;
