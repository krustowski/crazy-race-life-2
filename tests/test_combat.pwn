//
//  test_combat.pwn
//
//  One full run of the outdoor Rockshore mission, and two cases where an NPC
//  create fails. A run creates its two dozen gunmen for real, and a destroyed
//  NPC only leaves on a later tick, so more runs would bring the suite near
//  the server's NPC limit (maxnpc). The failing cases cost one NPC each, the
//  one that takes the name.
//

#define COMBAT_TEST_MISSION_ID	4
#define COMBAT_TEST_NO_MISSION	99

stock CountCombatPickups(CombatPickupType: type)
{
	new
		count = 0;

	for (new i = 0; i < MAX_COMBAT_PICKUPS; i++)
	{
		if (gCombatPickups[i][Type] == type && (type == TYPE_CP || IsValidPickup(gCombatPickups[i][Pickup])))
		{
			count++;
		}
	}

	return count;
}

stock CountCombatNPCs()
{
	new
		count = 0;

	for (new i = 0; i < MAX_COMBAT_NPCS; i++)
	{
		if (gCombatNPC[i] != INVALID_NPC_ID && NPC_IsValid(gCombatNPC[i]))
		{
			count++;
		}
	}

	return count;
}

stock CountCombatRows(missionid, const types[])
{
	new
		query[160];

	format(query, sizeof(query), "SELECT COUNT(*) FROM combat_coords WHERE mission_id = %d AND type IN (%s)", missionid, types);
	return QueryTestInt(query);
}

// The gunman standing on the mission's NPC_MAN point: the briefcase man
stock FindBriefcaseMan(missionid)
{
	new
		query[192];

	format(query, sizeof(query), "SELECT CAST(ROUND(x * 100) AS INTEGER) FROM combat_coords WHERE mission_id = %d AND type = %d", missionid, COMBAT_COORD_NPC_MAN);
	new Float: mX = QueryTestCoord(query);
	format(query, sizeof(query), "SELECT CAST(ROUND(y * 100) AS INTEGER) FROM combat_coords WHERE mission_id = %d AND type = %d", missionid, COMBAT_COORD_NPC_MAN);
	new Float: mY = QueryTestCoord(query);

	for (new i = 0; i < MAX_COMBAT_NPCS; i++)
	{
		if (gCombatNPC[i] == INVALID_NPC_ID)
		{
			continue;
		}

		new
			Float: X,
			Float: Y,
			Float: Z;

		GetPlayerPos(gCombatNPC[i], X, Y, Z);

		if (floatabs(X - mX) < 0.5 && floatabs(Y - mY) < 0.5)
		{
			return gCombatNPC[i];
		}
	}

	return INVALID_NPC_ID;
}

// NPC_Create() fails on a name that is still taken, so taking the name the
// next combat NPC with this prefix would get makes its create fail for real.
// The caller destroys the returned blocker.
stock BlockNextCombatNPCName(const prefix[])
{
	new
		name[MAX_PLAYER_NAME];

	format(name, sizeof(name), "[NPC]%s%d", prefix, gCombatNPCSeq);
	return NPC_Create(name);
}

Test: CombatNPCCreateFails()
{
	TEST_START("CombatNPCCreateFails");

	new
		blocker = BlockNextCombatNPCName("combat"),
		bool: blocked = NPC_IsValid(blocker);

	ASSERT_TRUE(blocked);

	// open.mp's NPC_Create answers a failure with INVALID_PLAYER_ID, not
	// INVALID_NPC_ID; either way the caller gets INVALID_NPC_ID
	// (INVALID_NPC_ID is "(-1)", which the ASSERT macros cannot take)
	new
		npcid = CreateCombatNPC(0, "combat", 0, 2650.0, 795.0, 5.32),
		bool: refused = (npcid == INVALID_NPC_ID),
		bool: slotUntouched = (gCombatNPC[0] == INVALID_NPC_ID);

	ASSERT_TRUE(refused);
	ASSERT_TRUE(slotUntouched);

	if (blocked)
	{
		NPC_Destroy(blocker);
	}

	TEST_END("CombatNPCCreateFails");
}

Test: CombatMissionNeedsBriefcaseMan()
{
	TEST_START("CombatMissionNeedsBriefcaseMan");

	new
		playerid = CreateTestPlayer();

	gCombatOccupant = INVALID_PLAYER_ID;

	// Short of NPC slots, the briefcase man is the one NPC the mission cannot
	// do without. His row is made first, so nothing else has been made when
	// his create fails and the mission gives up.
	new
		blocker = BlockNextCombatNPCName("bcman"),
		bool: blocked = NPC_IsValid(blocker);

	ASSERT_TRUE(blocked);

	SetCombatMission(playerid, COMBAT_TEST_MISSION_ID);

	ASSERT_FALSE(gCombatMission[playerid][Active]);
	ASSERT_FALSE(gPlayers[playerid][InMinigame]);
	ASSERT_EQ(gCombatOccupant, INVALID_PLAYER_ID);
	ASSERT_EQ(CountCombatNPCs(), 0);
	ASSERT_EQ(CountCombatPickups(TYPE_BRIEFCASE), 0);
	ASSERT_EQ(gCombatVehicles[0], INVALID_VEHICLE_ID);

	if (blocked)
	{
		NPC_Destroy(blocker);
	}

	DestroyTestPlayer(playerid);

	TEST_END("CombatMissionNeedsBriefcaseMan");
}

Test: CombatMissionRun()
{
	TEST_START("CombatMissionRun");

	new
		mission = COMBAT_TEST_MISSION_ID,
		playerid = CreateTestPlayer(),
		rival = CreateTestPlayer(),
		userid = InsertTestUser("combat_tester"),
		query[160];

	gPlayers[playerid][OrmID] = userid;
	gCombatOccupant = INVALID_PLAYER_ID;
	ResetPlayerMoney(playerid);

	// A mission with no layout does not start, and holds nothing
	SetCombatMission(playerid, COMBAT_TEST_NO_MISSION);

	ASSERT_FALSE(gCombatMission[playerid][Active]);
	ASSERT_FALSE(gPlayers[playerid][InMinigame]);
	ASSERT_EQ(gCombatOccupant, INVALID_PLAYER_ID);

	// The real one: armed, with its gunmen, briefcases, health and helicopter
	SetCombatMission(playerid, mission);

	ASSERT_TRUE(gCombatMission[playerid][Active]);
	ASSERT_TRUE(gPlayers[playerid][InMinigame]);
	ASSERT_EQ(gCombatOccupant, playerid);
	ASSERT_EQ(gCombatMission[playerid][MissionID], mission);
	ASSERT_EQ(gCombatMission[playerid][BriefcaseCount], 0);
	ASSERT_TRUE(IsWeaponGranted(playerid, 26));
	ASSERT_TRUE(IsWeaponGranted(playerid, 31));

	new
		timerUpdate = _: gCombatMission[playerid][TimerUpdate],
		timerMan = _: gCombatMission[playerid][TimerBriefcaseMan];

	ASSERT_TRUE(IsValidTimer(timerUpdate));
	ASSERT_TRUE(IsValidTimer(timerMan));

	// (ASSERT takes no string literals, hence the counts up front)
	new
		gunmenRows = CountCombatRows(mission, "2, 8"),
		briefcaseRows = CountCombatRows(mission, "1"),
		healthRows = CountCombatRows(mission, "3"),
		checkpointRows = CountCombatRows(mission, "7"),
		gunmen = CountCombatNPCs(),
		briefcasePickups = CountCombatPickups(TYPE_BRIEFCASE),
		healthPickups = CountCombatPickups(CombatPickupType: TYPE_HEALTH),
		checkpoints = CountCombatPickups(TYPE_CP);

	ASSERT_EQ(gunmen, gunmenRows);
	ASSERT_EQ(briefcasePickups, briefcaseRows);
	ASSERT_EQ(healthPickups, healthRows);
	ASSERT_EQ(checkpoints, checkpointRows);

	new
		heli = gCombatVehicles[0];

	ASSERT_TRUE(IsValidVehicle(heli));
	ASSERT_EQ(GetVehicleModel(heli), 487);

	// One mission at a time: the arrays are shared by the whole server
	SetCombatMission(rival, mission);

	ASSERT_FALSE(gCombatMission[rival][Active]);
	ASSERT_EQ(gCombatOccupant, playerid);

	// Every briefcase counts once
	new
		briefcases = briefcaseRows;

	for (new i = 0; i < MAX_COMBAT_PICKUPS; i++)
	{
		if (gCombatPickups[i][Type] == TYPE_BRIEFCASE)
		{
			CheckCombatPickup(playerid, gCombatPickups[i][Pickup]);
		}
	}

	ASSERT_EQ(gCombatMission[playerid][BriefcaseCount], briefcases);

	// Not a mission pickup at all
	ASSERT_EQ(CheckCombatPickup(playerid, -5), 0);

	// Outdoors there is no exit pickup: taking the helicopter shows the way
	ASSERT_FALSE(gCombatMission[playerid][CheckpointShown]);
	CheckCombatVehicle(playerid, heli);
	ASSERT_TRUE(gCombatMission[playerid][CheckpointShown]);

	// Handing the briefcases over: $50000 each, and the mission is done
	new
		man = FindBriefcaseMan(mission),
		bool: foundMan = (man != INVALID_NPC_ID);

	ASSERT_TRUE(foundMan);

	// Made ahead of the gunmen, so a server short of NPC slots still has him
	ASSERT_EQ(man, gCombatNPC[0]);

	if (man != INVALID_NPC_ID)
	{
		new
			Float: X,
			Float: Y,
			Float: Z;

		GetPlayerPos(man, X, Y, Z);
		PlaceTestPlayer(playerid, X + 1.0, Y, Z);
		SetPlayerInterior(playerid, 0);

		CheckBriefcaseManProximity(playerid, man);
	}

	ASSERT_EQ(GetPlayerMoney(playerid), briefcases * COMBAT_BRIEFCASE_DOLLARS);
	ASSERT_FALSE(gCombatMission[playerid][Active]);
	ASSERT_FALSE(gPlayers[playerid][InMinigame]);
	ASSERT_EQ(gCombatOccupant, INVALID_PLAYER_ID);

	format(query, sizeof(query), "SELECT COUNT(*) FROM high_scores WHERE type = 5 AND spec_id = %d AND value = %d AND user_id = %d", mission, briefcases, userid);
	ASSERT_EQ(QueryTestInt(query), 1);

	// Everything it made is gone, and nothing of it is remembered
	ASSERT_FALSE(IsValidTimer(timerUpdate));
	ASSERT_FALSE(IsValidTimer(timerMan));
	ASSERT_FALSE(IsValidVehicle(heli));
	ASSERT_EQ(CountCombatNPCs(), 0);

	new
		left = 0;

	for (new i = 0; i < MAX_COMBAT_PICKUPS; i++)
	{
		if (gCombatPickups[i][Pickup] != INVALID_PICKUP || gCombatPickups[i][Type] != CombatPickupType: TYPE_NONE)
		{
			left++;
		}
	}

	ASSERT_EQ(left, 0);

	// Ending a mission that is not running does nothing
	ASSERT_EQ(AbortCombatMission(playerid, true), 1);
	ASSERT_EQ(GetPlayerMoney(playerid), briefcases * COMBAT_BRIEFCASE_DOLLARS);

	format(query, sizeof(query), "DELETE FROM high_scores WHERE type = 5 AND user_id = %d", userid);
	ExecDBStatement(query);

	gCombatMission[playerid][Dead] = false;
	gCombatMission[rival][Dead] = false;

	ResetPlayerMoney(playerid);
	ResetPlayerWeapons(playerid);
	DeleteTestUserByID(userid);
	DestroyTestPlayer(rival);
	DestroyTestPlayer(playerid);

	TEST_END("CombatMissionRun");
}
