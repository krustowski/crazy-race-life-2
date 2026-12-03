//
//  test_race.pwn
//
//  Race_RegisterPlayer() wants a driver, and a test NPC cannot drive inside
//  main(), so racers are signed up the way it would: RegisterTestRacer().
//

// The seeded races are ids 1-17; these slots are free.
#define RACE_TEST_FINISH_ID		60
#define RACE_TEST_RANKING_ID	61
#define RACE_TEST_EDITOR_ID		62
#define RACE_TEST_PRIZE_ID		63
#define RACE_TEST_SEEDED_ID		4

stock EnsureRacesLoaded()
{
	if (!gRaces[1][ID])
	{
		Race_Init();
	}

	return 1;
}

stock ResetTestRace(raceid)
{
	gRaces[raceid] = gNullRace;

	for (new i = 0; i < MAX_RACE_PLAYERS; i++)
	{
		gRaces[raceid][RegisteredPlayers][i] = INVALID_PLAYER_ID;
	}

	gRaces[raceid][CountdownTimer] = Timer: INVALID_TIMER;
	gRaces[raceid][StartRaceTimer] = Timer: INVALID_TIMER;
	gRaces[raceid][UpdateRaceInfoTimer] = Timer: INVALID_TIMER;

	return 1;
}

// What Race_RegisterPlayer() records for a racer on grid <slot>
stock RegisterTestRacer(playerid, raceid, slot)
{
	gPlayers[playerid][InMinigame] = true;

	gPlayerRace[playerid][IsRegistered] = true;
	gPlayerRace[playerid][RaceID] = raceid;
	gPlayerRace[playerid][TimeElapsed] = 0;
	gPlayerRace[playerid][CheckpointDoneCount] = 0;
	gPlayerRace[playerid][LastCheckpointTimestamp] = 0;

	gRaces[raceid][RegisteredPlayers][slot] = playerid;
	gRaces[raceid][RegisteredCount]++;

	return 1;
}

stock UnregisterTestRacer(playerid)
{
	gPlayers[playerid][InMinigame] = false;

	gPlayerRace[playerid][IsRegistered] = false;
	gPlayerRace[playerid][RaceID] = 0;
	gPlayerRace[playerid][TimeElapsed] = 0;
	gPlayerRace[playerid][CheckpointDoneCount] = 0;
	gPlayerRace[playerid][LastCheckpointTimestamp] = 0;
	gPlayerRace[playerid][Position] = 0;

	return 1;
}

// <value> against a coordinate column, to a hundredth (the DB keeps two decimals)
stock bool: CoordMatchesDB(Float: value, const query[])
{
	new
		diff = floatround(value * 100.0) - QueryTestInt(query);

	return (diff >= -1 && diff <= 1);
}

Test: RacesLoadFromDB()
{
	TEST_START("RacesLoadFromDB");

	EnsureRacesLoaded();

	new
		raceid = RACE_TEST_SEEDED_ID,
		loaded = 0,
		query[192];

	for (new i = 1; i < MAX_RACE_COUNT; i++)
	{
		if (gRaces[i][ID] == i)
		{
			loaded++;
		}
	}

	format(query, sizeof(query), "SELECT COUNT(*) FROM races WHERE id > 0 AND id < %d", MAX_RACE_COUNT);
	ASSERT_EQ(loaded, QueryTestInt(query));

	format(query, sizeof(query), "SELECT COUNT(*) FROM races WHERE id = %d AND name = '%q' AND type = %d AND cost_dollars = %d AND prize_dollars = %d",
			raceid, gRaces[raceid][Name], gRaces[raceid][Type], gRaces[raceid][CostDollars], gRaces[raceid][PrizeDollars]);
	ASSERT_EQ(QueryTestInt(query), 1);

	format(query, sizeof(query), "SELECT CAST(ROUND(start_x * 100) AS INTEGER) FROM races WHERE id = %d", raceid);
	ASSERT_TRUE(CoordMatchesDB(gRaces[raceid][Start][CoordX], query));

	// Nobody signed up, nothing running
	ASSERT_EQ(gRaces[raceid][RegisteredCount], 0);
	ASSERT_FALSE(gRaces[raceid][IsActive]);

	new
		free = 0;

	for (new i = 0; i < MAX_RACE_PLAYERS; i++)
	{
		if (gRaces[raceid][RegisteredPlayers][i] == INVALID_PLAYER_ID)
		{
			free++;
		}
	}

	ASSERT_EQ(free, MAX_RACE_PLAYERS);

	// The track, in seq_no order
	ASSERT_EQ(Race_LoadRaceCheckpoints(raceid), 1);

	format(query, sizeof(query), "SELECT COUNT(*) FROM race_coords WHERE race_id = %d", raceid);
	ASSERT_EQ(gRaces[raceid][CheckPointCount], QueryTestInt(query));

	format(query, sizeof(query), "SELECT CAST(ROUND(x * 100) AS INTEGER) FROM race_coords WHERE race_id = %d ORDER BY seq_no ASC LIMIT 1", raceid);
	ASSERT_TRUE(CoordMatchesDB(gRaceCoords[raceid][0][CoordX], query));

	format(query, sizeof(query), "SELECT CAST(ROUND(y * 100) AS INTEGER) FROM race_coords WHERE race_id = %d ORDER BY seq_no DESC LIMIT 1", raceid);
	ASSERT_TRUE(CoordMatchesDB(gRaceCoords[raceid][gRaces[raceid][CheckPointCount] - 1][CoordY], query));

	// A race without a track has nothing to load
	ResetTestRace(RACE_TEST_FINISH_ID);
	ASSERT_EQ(Race_LoadRaceCheckpoints(RACE_TEST_FINISH_ID), 0);
	ASSERT_EQ(gRaces[RACE_TEST_FINISH_ID][CheckPointCount], 0);

	TEST_END("RacesLoadFromDB");
}

Test: RacePositions()
{
	TEST_START("RacePositions");

	new
		raceid = RACE_TEST_RANKING_ID,
		leader = CreateTestPlayer(),
		second = CreateTestPlayer(),
		third = CreateTestPlayer(),
		outsider = CreateTestPlayer();

	ResetTestRace(raceid);
	gRaces[raceid][ID] = raceid;

	RegisterTestRacer(second, raceid, 0);
	RegisterTestRacer(third, raceid, 1);
	RegisterTestRacer(leader, raceid, 2);

	// More checkpoints is ahead; on the same checkpoint, whoever got there first
	gPlayerRace[leader][CheckpointDoneCount] = 5;
	gPlayerRace[leader][LastCheckpointTimestamp] = 90;
	gPlayerRace[second][CheckpointDoneCount] = 5;
	gPlayerRace[second][LastCheckpointTimestamp] = 100;
	gPlayerRace[third][CheckpointDoneCount] = 3;
	gPlayerRace[third][LastCheckpointTimestamp] = 50;

	Race_CalculatePosition(raceid, leader);
	Race_CalculatePosition(raceid, second);
	Race_CalculatePosition(raceid, third);

	ASSERT_EQ(gPlayerRace[leader][Position], 1);
	ASSERT_EQ(gPlayerRace[second][Position], 2);
	ASSERT_EQ(gPlayerRace[third][Position], 3);

	// The third racer overtakes both
	gPlayerRace[third][CheckpointDoneCount] = 6;
	gPlayerRace[third][LastCheckpointTimestamp] = 110;

	Race_CalculatePosition(raceid, leader);
	Race_CalculatePosition(raceid, second);
	Race_CalculatePosition(raceid, third);

	ASSERT_EQ(gPlayerRace[third][Position], 1);
	ASSERT_EQ(gPlayerRace[leader][Position], 2);
	ASSERT_EQ(gPlayerRace[second][Position], 3);

	// Someone not in this race is left alone
	UnregisterTestRacer(outsider);
	gPlayerRace[outsider][Position] = 7;
	Race_CalculatePosition(raceid, outsider);

	ASSERT_EQ(gPlayerRace[outsider][Position], 7);

	UnregisterTestRacer(leader);
	UnregisterTestRacer(second);
	UnregisterTestRacer(third);
	UnregisterTestRacer(outsider);
	ResetTestRace(raceid);

	DestroyTestPlayer(outsider);
	DestroyTestPlayer(third);
	DestroyTestPlayer(second);
	DestroyTestPlayer(leader);

	TEST_END("RacePositions");
}

Test: RaceCheckpointsToFinish()
{
	TEST_START("RaceCheckpointsToFinish");

	new
		raceid = RACE_TEST_FINISH_ID,
		playerid = CreateTestPlayer(),
		quitter = CreateTestPlayer(),
		userid = InsertTestUser("race_tester"),
		quitterid = InsertTestUser("race_quitter"),
		query[192];

	format(query, sizeof(query), "DELETE FROM high_scores WHERE type = 1 AND spec_id = %d", raceid);
	ExecDBStatement(query);

	// A two-checkpoint ground race with a $5000 prize, under way
	ResetTestRace(raceid);
	gRaces[raceid][ID] = raceid;
	format(gRaces[raceid][Name], MAX_RACE_NAME, "Finish test");
	gRaces[raceid][Type] = 1;
	gRaces[raceid][PrizeDollars] = 5000;
	gRaces[raceid][CheckPointCount] = 2;
	gRaces[raceid][IsActive] = true;
	// Started alone (Race_StartRace)
	gRaces[raceid][StartedCount] = 1;

	gRaceCoords[raceid][0][CoordX] = 100.0;
	gRaceCoords[raceid][0][CoordY] = 100.0;
	gRaceCoords[raceid][0][CoordZ] = 10.0;
	gRaceCoords[raceid][1][CoordX] = 200.0;
	gRaceCoords[raceid][1][CoordY] = 100.0;
	gRaceCoords[raceid][1][CoordZ] = 10.0;

	gPlayers[playerid][OrmID] = userid;
	gPlayers[quitter][OrmID] = quitterid;

	ResetPlayerMoney(playerid);
	ResetPlayerMoney(quitter);

	RegisterTestRacer(playerid, raceid, 0);
	gPlayerRace[playerid][TimeElapsed] = 42000;

	// First checkpoint: on the way, nothing paid yet
	ASSERT_EQ(Race_CheckCheckpoint(playerid), 1);
	ASSERT_EQ(gPlayerRace[playerid][CheckpointDoneCount], 1);
	ASSERT_TRUE(gPlayerRace[playerid][LastCheckpointTimestamp] > 0);
	ASSERT_TRUE(gPlayerRace[playerid][IsRegistered]);
	ASSERT_EQ(gPlayerRace[playerid][Position], 1);
	ASSERT_EQ(GetPlayerMoney(playerid), 0);

	// The last one: the prize (alone, RACE_SOLO_PRIZE_PERCENT of it), a high
	// score, and the race is over
	Race_CheckCheckpoint(playerid);

	ASSERT_FALSE(gPlayerRace[playerid][IsRegistered]);
	ASSERT_FALSE(gPlayers[playerid][InMinigame]);
	ASSERT_EQ(gPlayerRace[playerid][CheckpointDoneCount], 0);
	ASSERT_EQ(GetPlayerMoney(playerid), 3000);
	ASSERT_EQ(gRaces[raceid][RegisteredCount], 0);
	ASSERT_EQ(gRaces[raceid][RegisteredPlayers][0], INVALID_PLAYER_ID);
	ASSERT_FALSE(gRaces[raceid][IsActive]);

	format(query, sizeof(query), "SELECT COUNT(*) FROM high_scores WHERE type = 1 AND spec_id = %d AND user_id = %d AND value = 42000", raceid, userid);
	ASSERT_EQ(QueryTestInt(query), 1);

	// ...which tops this race's leaderboard
	new
		same = !strcmp(gHighScores[raceid][Nickname1], "race_tester");

	ASSERT_TRUE(same);
	ASSERT_EQ(gHighScores[raceid][Time][0], 42000);

	// Past the finish there is nothing left to check
	ASSERT_EQ(Race_CheckCheckpoint(playerid), 0);

	// Giving up pays nothing and records nothing
	gRaces[raceid][IsActive] = true;
	RegisterTestRacer(quitter, raceid, 1);
	Race_CheckCheckpoint(quitter);
	Race_AbortMinigame(quitter, false);

	ASSERT_FALSE(gPlayerRace[quitter][IsRegistered]);
	ASSERT_EQ(GetPlayerMoney(quitter), 0);
	ASSERT_FALSE(gRaces[raceid][IsActive]);

	format(query, sizeof(query), "SELECT COUNT(*) FROM high_scores WHERE user_id = %d", quitterid);
	ASSERT_EQ(QueryTestInt(query), 0);

	format(query, sizeof(query), "DELETE FROM high_scores WHERE type = 1 AND spec_id = %d", raceid);
	ExecDBStatement(query);

	gHighScores[raceid][Nickname1][0] = EOS;
	gHighScores[raceid][Time][0] = 0;
	gHighScores[raceid][VehicleModel][0] = 0;

	UnregisterTestRacer(playerid);
	UnregisterTestRacer(quitter);
	ResetTestRace(raceid);

	ResetPlayerMoney(playerid);
	ResetPlayerMoney(quitter);
	DeleteTestUserByID(userid);
	DeleteTestUserByID(quitterid);
	DestroyTestPlayer(quitter);
	DestroyTestPlayer(playerid);

	TEST_END("RaceCheckpointsToFinish");
}

Test: RaceStaleCancelled()
{
	TEST_START("RaceStaleCancelled");

	new
		raceid = RACE_TEST_FINISH_ID,
		playerid = CreateTestPlayer(),
		other = CreateTestPlayer();

	// A two-checkpoint ground race of two, under way
	ResetTestRace(raceid);
	gRaces[raceid][ID] = raceid;
	format(gRaces[raceid][Name], MAX_RACE_NAME, "Stale test");
	gRaces[raceid][Type] = 1;
	gRaces[raceid][PrizeDollars] = 5000;
	gRaces[raceid][CheckPointCount] = 2;
	gRaces[raceid][IsActive] = true;
	gRaces[raceid][StartedCount] = 2;

	gRaceCoords[raceid][0][CoordX] = 100.0;
	gRaceCoords[raceid][0][CoordY] = 100.0;
	gRaceCoords[raceid][0][CoordZ] = 10.0;
	gRaceCoords[raceid][1][CoordX] = 200.0;
	gRaceCoords[raceid][1][CoordY] = 100.0;
	gRaceCoords[raceid][1][CoordZ] = 10.0;

	ResetPlayerMoney(playerid);
	ResetPlayerMoney(other);

	RegisterTestRacer(playerid, raceid, 0);
	RegisterTestRacer(other, raceid, 1);

	// Started long ago, but a checkpoint taken just now keeps it on
	gRaces[raceid][LastProgressTime] = gettime() - RACE_STALE_SECONDS - 10;
	Race_CheckCheckpoint(playerid);
	ASSERT_TRUE(gRaces[raceid][LastProgressTime] >= gettime() - 1);

	Race_CancelStaleRaces();
	ASSERT_TRUE(gRaces[raceid][IsActive]);
	ASSERT_TRUE(gPlayerRace[playerid][IsRegistered]);
	ASSERT_TRUE(gPlayerRace[other][IsRegistered]);

	// Just short of the limit: still on
	gRaces[raceid][LastProgressTime] = gettime() - RACE_STALE_SECONDS + 5;
	Race_CancelStaleRaces();
	ASSERT_TRUE(gRaces[raceid][IsActive]);
	ASSERT_EQ(gRaces[raceid][RegisteredCount], 2);

	// No checkpoint for the whole limit: everyone out, nobody paid, and the
	// race is free to join again
	gRaces[raceid][LastProgressTime] = gettime() - RACE_STALE_SECONDS;
	Race_CancelStaleRaces();

	ASSERT_FALSE(gRaces[raceid][IsActive]);
	ASSERT_FALSE(Race_IsRaceActive(raceid));
	ASSERT_EQ(gRaces[raceid][RegisteredCount], 0);
	ASSERT_EQ(gRaces[raceid][RegisteredPlayers][0], INVALID_PLAYER_ID);
	ASSERT_EQ(gRaces[raceid][RegisteredPlayers][1], INVALID_PLAYER_ID);
	ASSERT_EQ(gRaces[raceid][LastProgressTime], 0);
	ASSERT_EQ(gRaces[raceid][CountdownRemaining], 0);
	ASSERT_FALSE(gPlayerRace[playerid][IsRegistered]);
	ASSERT_FALSE(gPlayerRace[other][IsRegistered]);
	ASSERT_FALSE(gPlayers[playerid][InMinigame]);
	ASSERT_FALSE(gPlayers[other][InMinigame]);
	ASSERT_EQ(GetPlayerMoney(playerid), 0);
	ASSERT_EQ(GetPlayerMoney(other), 0);

	// A count left over with nobody on the grid is called off all the same
	gRaces[raceid][IsActive] = true;
	gRaces[raceid][RegisteredCount] = 1;
	gRaces[raceid][LastProgressTime] = gettime() - RACE_STALE_SECONDS;
	Race_CancelStaleRaces();

	ASSERT_FALSE(gRaces[raceid][IsActive]);
	ASSERT_EQ(gRaces[raceid][RegisteredCount], 0);

	UnregisterTestRacer(playerid);
	UnregisterTestRacer(other);
	ResetTestRace(raceid);

	ResetPlayerMoney(playerid);
	ResetPlayerMoney(other);
	DestroyTestPlayer(other);
	DestroyTestPlayer(playerid);

	TEST_END("RaceStaleCancelled");
}

stock DeleteEditorTestRace()
{
	new
		query[96];

	format(query, sizeof(query), "DELETE FROM race_coords WHERE race_id = %d", RACE_TEST_EDITOR_ID);
	ExecDBStatement(query);

	format(query, sizeof(query), "DELETE FROM races WHERE id = %d", RACE_TEST_EDITOR_ID);
	return ExecDBStatement(query);
}

Test: RaceSaveFromEditor()
{
	TEST_START("RaceSaveFromEditor");

	EnsureRacesLoaded();
	DeleteEditorTestRace();

	new
		raceid = RACE_TEST_EDITOR_ID,
		running = RACE_TEST_SEEDED_ID,
		admin = CreateTestPlayer(),
		racer = CreateTestPlayer(),
		query[256];

	ResetTestRace(raceid);

	// Another race is under way while the admin saves a new one
	gRaces[running][IsActive] = true;
	RegisterTestRacer(racer, running, 0);

	gPlayerRaceEdit[admin] = gNullRace;
	gPlayerRaceEdit[admin][ID] = raceid;
	format(gPlayerRaceEdit[admin][Name], MAX_RACE_NAME, "Joe's Sprint");
	gPlayerRaceEdit[admin][CostDollars] = 100;
	gPlayerRaceEdit[admin][PrizeDollars] = 900;
	gPlayerRaceEdit[admin][Start][CoordX] = 1000.0;
	gPlayerRaceEdit[admin][Start][CoordY] = 1000.0;
	gPlayerRaceEdit[admin][Start][CoordZ] = 10.0;
	gPlayerRaceEdit[admin][EditTrackCoordNo] = 3;

	for (new i = 0; i < 3; i++)
	{
		gPlayerRaceEditTrackCoords[admin][i][CoordX] = 1000.0 + 100.0 * float(i + 1);
		gPlayerRaceEditTrackCoords[admin][i][CoordY] = 1000.0;
		gPlayerRaceEditTrackCoords[admin][i][CoordZ] = 10.0;
	}

	new
		saved = SaveRaceData(admin);

	ASSERT_EQ(saved, 1);

	// The race and its whole track, the apostrophe in its name escaped
	format(query, sizeof(query), "SELECT COUNT(*) FROM races WHERE id = %d AND name = 'Joe''s Sprint' AND cost_dollars = 100 AND prize_dollars = 900", raceid);
	ASSERT_EQ(QueryTestInt(query), 1);

	format(query, sizeof(query), "SELECT COUNT(*) * 100 + MIN(seq_no) * 10 + MAX(seq_no) FROM race_coords WHERE race_id = %d", raceid);
	ASSERT_EQ(QueryTestInt(query), 313);

	// ...and in play straight away
	ASSERT_EQ(gRaces[raceid][ID], raceid);
	ASSERT_EQ(gRaces[raceid][CostDollars], 100);
	ASSERT_EQ(gRaces[raceid][PrizeDollars], 900);

	// The race under way still knows its racer
	ASSERT_TRUE(gRaces[running][IsActive]);
	ASSERT_EQ(gRaces[running][RegisteredCount], 1);
	ASSERT_EQ(gRaces[running][RegisteredPlayers][0], racer);

	// The same id again: the INSERT fails and nothing of it is kept
	saved = SaveRaceData(admin);
	ASSERT_EQ(saved, 0);

	format(query, sizeof(query), "SELECT COUNT(*) FROM race_coords WHERE race_id = %d", raceid);
	ASSERT_EQ(QueryTestInt(query), 3);

	// ...and the connection is not left inside a transaction
	new
		bool: opened = BeginDBTransaction();

	ASSERT_TRUE(opened);

	if (opened)
	{
		CommitDBTransaction();
	}

	DeleteEditorTestRace();
	ResetTestRace(raceid);

	UnregisterTestRacer(racer);
	gRaces[running][IsActive] = false;
	gRaces[running][RegisteredCount] = 0;
	gRaces[running][RegisteredPlayers][0] = INVALID_PLAYER_ID;

	gPlayerRaceEdit[admin] = gNullRace;

	DestroyTestPlayer(racer);
	DestroyTestPlayer(admin);

	TEST_END("RaceSaveFromEditor");
}

Test: RacePrizes()
{
	TEST_START("RacePrizes");

	// Alone: 60%. Against others: all of it to the winner, nothing to the
	// rest. A new record: twice that. (The ASSERT macros take no commas or
	// string literals: locals first.)
	new
		alone = Race_GetPrize(5000, 1, 1, false),
		unstarted = Race_GetPrize(5000, 0, 1, false),
		won = Race_GetPrize(5000, 2, 1, false),
		lost = Race_GetPrize(5000, 3, 2, false),
		aloneRecord = Race_GetPrize(5000, 1, 1, true),
		wonRecord = Race_GetPrize(5000, 2, 1, true),
		lostRecord = Race_GetPrize(5000, 2, 2, true);

	ASSERT_EQ(alone, 3000);
	ASSERT_EQ(unstarted, 3000);
	ASSERT_EQ(won, 5000);
	ASSERT_EQ(lost, 0);
	ASSERT_EQ(aloneRecord, 6000);
	ASSERT_EQ(wonRecord, 10000);
	ASSERT_EQ(lostRecord, 0);

	new
		raceid = RACE_TEST_PRIZE_ID,
		winner = CreateTestPlayer(),
		second = CreateTestPlayer(),
		winnerUser = InsertTestUser("race_winner"),
		secondUser = InsertTestUser("race_second"),
		query[192],
		label[RACE_LABEL_LEN];

	format(query, sizeof(query), "DELETE FROM high_scores WHERE type = 1 AND spec_id = %d", raceid);
	ExecDBStatement(query);

	ResetTestRace(raceid);
	gRaces[raceid][ID] = raceid;
	format(gRaces[raceid][Name], MAX_RACE_NAME, "Prize test");
	gRaces[raceid][Type] = 1;
	gRaces[raceid][PrizeDollars] = 5000;
	gRaces[raceid][CheckPointCount] = 1;
	gRaceCoords[raceid][0][CoordX] = 100.0;
	gRaceCoords[raceid][0][CoordY] = 100.0;
	gRaceCoords[raceid][0][CoordZ] = 10.0;

	// Nobody has finished it: no record to beat, and the label says so
	gHighScores[raceid][Time][0] = 0;

	new
		bool: record = Race_IsNewRecord(raceid, 1000);

	ASSERT_FALSE(record);
	Race_FormatLabel(raceid, label, sizeof(label));

	new
		bool: noRecordShown = strfind(label, "No record yet") != -1,
		bool: hintShown = strfind(label, "/race") != -1;

	ASSERT_TRUE(noRecordShown);
	ASSERT_TRUE(hintShown);

	// A record of 1:00 by somebody else
	format(query, sizeof(query), "INSERT INTO high_scores (type, spec_id, user_id, value, vehicle_model, time) VALUES (1, %d, %d, 60000, 411, 60000)", raceid, secondUser);
	ExecDBStatement(query);
	InitHighScores();
	ASSERT_EQ(gHighScores[raceid][Time][0], 60000);

	new
		bool: faster = Race_IsNewRecord(raceid, 59000),
		bool: equal = Race_IsNewRecord(raceid, 60000),
		bool: slower = Race_IsNewRecord(raceid, 61000);

	ASSERT_TRUE(faster);
	ASSERT_FALSE(equal);
	ASSERT_FALSE(slower);

	Race_FormatLabel(raceid, label, sizeof(label));

	new
		bool: oldRecordShown = strfind(label, "Record: race_second, 1:00 (Infernus)") != -1;

	ASSERT_TRUE(oldRecordShown);

	// Two on the grid; the winner beats the record, the second does not
	ResetPlayerMoney(winner);
	ResetPlayerMoney(second);
	gPlayers[winner][OrmID] = winnerUser;
	gPlayers[second][OrmID] = secondUser;
	RegisterTestRacer(winner, raceid, 0);
	RegisterTestRacer(second, raceid, 1);
	gRaces[raceid][IsActive] = true;
	gRaces[raceid][StartedCount] = 2;
	gPlayerRace[winner][TimeElapsed] = 50000;
	gPlayerRace[second][TimeElapsed] = 55000;

	Race_CheckCheckpoint(winner);
	ASSERT_EQ(GetPlayerMoney(winner), 10000);
	ASSERT_EQ(gRaces[raceid][FinishedCount], 1);

	// ...and the record, on the label, is the winner's now
	ASSERT_EQ(gHighScores[raceid][Time][0], 50000);
	Race_FormatLabel(raceid, label, sizeof(label));

	new
		bool: newRecordShown = strfind(label, "Record: race_winner, 0:50") != -1;

	ASSERT_TRUE(newRecordShown);

	// Faster than the old record, but second: nothing
	Race_CheckCheckpoint(second);
	ASSERT_EQ(GetPlayerMoney(second), 0);
	ASSERT_FALSE(gRaces[raceid][IsActive]);
	ASSERT_EQ(gRaces[raceid][StartedCount], 0);
	ASSERT_EQ(gRaces[raceid][FinishedCount], 0);

	format(query, sizeof(query), "DELETE FROM high_scores WHERE type = 1 AND spec_id = %d", raceid);
	ExecDBStatement(query);

	for (new i = 0; i < 3; i++)
	{
		gHighScores[raceid][Time][i] = 0;
		gHighScores[raceid][VehicleModel][i] = 0;
	}

	gHighScores[raceid][Nickname1][0] = EOS;
	gHighScores[raceid][Nickname2][0] = EOS;

	UnregisterTestRacer(winner);
	UnregisterTestRacer(second);
	ResetTestRace(raceid);
	ResetPlayerMoney(winner);
	ResetPlayerMoney(second);
	DeleteTestUserByID(winnerUser);
	DeleteTestUserByID(secondUser);
	DestroyTestPlayer(second);
	DestroyTestPlayer(winner);

	TEST_END("RacePrizes");
}

// A racer is frozen on the grid until the countdown ends, and coming back from
// AFK unfreezes, so /afk is refused to a racer. (The AFK guard on joining is
// not covered: a test NPC is no driver, which Race_RegisterPlayer() refuses
// anyway.)
Test: RaceAfkBlocked()
{
	TEST_START("RaceAfkBlocked");

	new
		raceid = RACE_TEST_RANKING_ID,
		racer = CreateTestPlayer();

	ResetTestRace(raceid);
	gRaces[raceid][ID] = raceid;

	gPlayers[racer][AFK] = false;
	gDeathmatch[racer][InGame] = false;
	gDeathmatch[racer][IsRegistered] = false;

	// On the grid: /afk does nothing
	RegisterTestRacer(racer, raceid, 0);

	dcmd_afk(racer, "");
	ASSERT_FALSE(gPlayers[racer][AFK]);
	dcmd_afk(racer, "");
	ASSERT_FALSE(gPlayers[racer][AFK]);

	// Out of the race, /afk toggles as before
	UnregisterTestRacer(racer);
	ResetTestRace(raceid);

	dcmd_afk(racer, "");
	ASSERT_TRUE(gPlayers[racer][AFK]);
	dcmd_afk(racer, "");
	ASSERT_FALSE(gPlayers[racer][AFK]);

	DestroyTestPlayer(racer);

	TEST_END("RaceAfkBlocked");
}
