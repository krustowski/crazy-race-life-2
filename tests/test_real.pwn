//
//  test_real.pwn
//

// gProperties[] is not loaded in the tests, so the tail end of it is free for
// a handful of made-up properties.
#define REAL_TEST_FIRST_SLOT		(MAX_PROPERTIES - 6)
#define REAL_TEST_COUNT				5
#define REAL_TEST_FIRST_ID			99101
#define REAL_TEST_USER_ID			777001

stock SetUpRealTestProperty(slot, id, PropertyType: type, userid, bool: occupied)
{
	gProperties[slot][ID] = id;
	gProperties[slot][Type] = type;
	gProperties[slot][UserID] = userid;
	gProperties[slot][Occupied] = occupied;

	return 1;
}

stock TearDownRealTestProperties()
{
	for (new i = 0; i < REAL_TEST_COUNT; i++)
	{
		SetUpRealTestProperty(REAL_TEST_FIRST_SLOT + i, 0, PROPERTY_TYPE_NONE, 0, false);
	}

	return 1;
}

Test: RealEstateOwnership()
{
	TEST_START("RealEstateOwnership");

	new
		playerid = CreateTestPlayer(),
		s = REAL_TEST_FIRST_SLOT;

	gPlayers[playerid][OrmID] = REAL_TEST_USER_ID;

	// No commercial properties at all
	ASSERT_EQ(GetPlayerCommercialShare(playerid), 0);

	// Four shops: one rented by the player, one by someone else, one the
	// player used to rent (UserID left behind, no longer occupied), one free.
	// Plus the player's own house, which is not a shop.
	SetUpRealTestProperty(s + 0, REAL_TEST_FIRST_ID + 0, PROPERTY_TYPE_COMMERCIAL, REAL_TEST_USER_ID, true);
	SetUpRealTestProperty(s + 1, REAL_TEST_FIRST_ID + 1, PROPERTY_TYPE_COMMERCIAL, REAL_TEST_USER_ID + 1, true);
	SetUpRealTestProperty(s + 2, REAL_TEST_FIRST_ID + 2, PROPERTY_TYPE_COMMERCIAL, REAL_TEST_USER_ID, false);
	SetUpRealTestProperty(s + 3, REAL_TEST_FIRST_ID + 3, PROPERTY_TYPE_COMMERCIAL, 0, false);
	SetUpRealTestProperty(s + 4, REAL_TEST_FIRST_ID + 4, PROPERTY_TYPE_PERSONAL, REAL_TEST_USER_ID, true);

	ASSERT_EQ(GetPropertyArrayIDfromID(REAL_TEST_FIRST_ID + 2), s + 2);
	ASSERT_EQ(GetPropertyArrayIDfromID(REAL_TEST_FIRST_ID + 50), -1);

	ASSERT_TRUE(IsPlayerOwnerOfArrayID(playerid, s + 0));
	ASSERT_FALSE(IsPlayerOwnerOfArrayID(playerid, s + 1));
	ASSERT_FALSE(IsPlayerOwnerOfArrayID(playerid, s + 2));
	ASSERT_FALSE(IsPlayerOwnerOfArrayID(playerid, s + 3));
	ASSERT_TRUE(IsPlayerOwnerOfArrayID(playerid, s + 4));
	ASSERT_FALSE(IsPlayerOwnerOfArrayID(playerid, -1));
	ASSERT_FALSE(IsPlayerOwnerOfArrayID(playerid, MAX_PROPERTIES));

	ASSERT_TRUE(IsPlayerOwner(playerid, REAL_TEST_FIRST_ID + 0));
	ASSERT_FALSE(IsPlayerOwner(playerid, REAL_TEST_FIRST_ID + 1));
	ASSERT_FALSE(IsPlayerOwner(playerid, REAL_TEST_FIRST_ID + 50));

	// One shop of four, rounded down
	ASSERT_EQ(GetPlayerCommercialShare(playerid), 25);

	gProperties[s + 3][UserID] = REAL_TEST_USER_ID;
	gProperties[s + 3][Occupied] = true;
	ASSERT_EQ(GetPlayerCommercialShare(playerid), 50);

	gProperties[s + 1][UserID] = REAL_TEST_USER_ID;
	ASSERT_EQ(GetPlayerCommercialShare(playerid), 75);

	gProperties[s + 2][Occupied] = true;
	ASSERT_EQ(GetPlayerCommercialShare(playerid), 100);

	// Someone else entirely
	gPlayers[playerid][OrmID] = REAL_TEST_USER_ID + 5;
	ASSERT_EQ(GetPlayerCommercialShare(playerid), 0);

	TearDownRealTestProperties();
	DestroyTestPlayer(playerid);

	TEST_END("RealEstateOwnership");
}

Test: PropertyListPicksListedRow()
{
	TEST_START("PropertyListPicksListedRow");

	new
		playerid = CreateTestPlayer(),
		noText[1],
		first = REAL_TEST_FIRST_ID + 4,
		second = REAL_TEST_FIRST_ID + 1;

	for (new i = 0; i < MAX_PLAYER_PROPERTIES; i++)
	{
		gPlayers[playerid][Properties][i] = 0;
	}

	SetUpRealTestProperty(REAL_TEST_FIRST_SLOT, first, PROPERTY_TYPE_PERSONAL, REAL_TEST_USER_ID, true);
	SetUpRealTestProperty(REAL_TEST_FIRST_SLOT + 1, second, PROPERTY_TYPE_PERSONAL, REAL_TEST_USER_ID, true);

	// Bought in this order: the second house has the lower id, which is
	// what used to swap the rows (the list came from the DB, by id)
	gPlayers[playerid][Properties][0] = first;
	gPlayers[playerid][Properties][1] = second;

	ShowPropertyListDialog(playerid);
	ASSERT_EQ(gPropertyListIDs[playerid][0], first);
	ASSERT_EQ(gPropertyListIDs[playerid][1], second);
	ASSERT_EQ(gPropertyListIDs[playerid][2], 0);

	// The row picked is the property the options act on
	HandleDialogResponse(playerid, DIALOG_PROPERTY_LIST, 1, 1, noText);
	ASSERT_EQ(gPlayers[playerid][PropertyOwnedID], second);
	HandleDialogResponse(playerid, DIALOG_PROPERTY_LIST, 1, 0, noText);
	ASSERT_EQ(gPlayers[playerid][PropertyOwnedID], first);

	// A slot a sale emptied is no row: the rows close up, and still match
	gPlayers[playerid][Properties][0] = 0;
	ShowPropertyListDialog(playerid);
	ASSERT_EQ(gPropertyListIDs[playerid][0], second);
	ASSERT_EQ(gPropertyListIDs[playerid][1], 0);
	HandleDialogResponse(playerid, DIALOG_PROPERTY_LIST, 1, 0, noText);
	ASSERT_EQ(gPlayers[playerid][PropertyOwnedID], second);

	// A row past the list, or a bad one, picks nothing
	gPlayers[playerid][PropertyOwnedID] = -1;
	HandleDialogResponse(playerid, DIALOG_PROPERTY_LIST, 1, 1, noText);
	HandleDialogResponse(playerid, DIALOG_PROPERTY_LIST, 1, MAX_PLAYER_PROPERTIES, noText);
	HandleDialogResponse(playerid, DIALOG_PROPERTY_LIST, 1, -1, noText);
	ASSERT_EQ(gPlayers[playerid][PropertyOwnedID], -1);

	for (new i = 0; i < MAX_PLAYER_PROPERTIES; i++)
	{
		gPlayers[playerid][Properties][i] = 0;
		gPropertyListIDs[playerid][i] = 0;
	}

	TearDownRealTestProperties();
	DestroyTestPlayer(playerid);

	TEST_END("PropertyListPicksListedRow");
}

Test: CommercialLabelDropsExpiredLock()
{
	TEST_START("CommercialLabelDropsExpiredLock");

	new
		s = REAL_TEST_FIRST_SLOT,
		userid = InsertTestUser("RealLabelTenant"),
		text[128],
		bool: lockShown,
		bool: tenantShown,
		bool: untouched;

	SetUpRealTestProperty(s, REAL_TEST_FIRST_ID, PROPERTY_TYPE_COMMERCIAL, userid, true);
	format(gProperties[s][Label], 64, "Test Shop");
	gPropertyCoords[s][0][PickupType] = OFFER_POINT;
	gPropertyCoords[s][0][Primary][CoordX] = 1000.0;
	gPropertyCoords[s][0][Primary][CoordY] = 1000.0;
	gPropertyCoords[s][0][Primary][CoordZ] = 10.0;

	// Just rented: the label shows the lock
	gProperties[s][LockedUntilTime] = gettime() + 60;
	ASSERT_TRUE(RedrawCommercialPropertyLabel(s, 0));
	ASSERT_TRUE(gPropertyLabelShowsLock[s]);
	Get3DTextLabelText(gPropertyCoords[s][0][Text], text);
	lockShown = strfind(text, "locked until") != -1;
	ASSERT_TRUE(lockShown);

	// Lock still on: the refresh leaves the label alone
	Update3DTextLabelText(gPropertyCoords[s][0][Text], COLOR_ORANGE, "untouched");
	RefreshCommercialPropertyLabels();
	ASSERT_TRUE(gPropertyLabelShowsLock[s]);
	Get3DTextLabelText(gPropertyCoords[s][0][Text], text);
	untouched = !strcmp(text, "untouched");
	ASSERT_TRUE(untouched);

	// Lock ran out: the refresh redraws the label without it
	gProperties[s][LockedUntilTime] = gettime() - 1;
	RefreshCommercialPropertyLabels();
	ASSERT_FALSE(gPropertyLabelShowsLock[s]);
	Get3DTextLabelText(gPropertyCoords[s][0][Text], text);
	lockShown = strfind(text, "locked until") != -1;
	tenantShown = strfind(text, "rented by RealLabelTenant") != -1;
	ASSERT_FALSE(lockShown);
	ASSERT_TRUE(tenantShown);

	// ... and only once
	Update3DTextLabelText(gPropertyCoords[s][0][Text], COLOR_ORANGE, "untouched");
	RefreshCommercialPropertyLabels();
	Get3DTextLabelText(gPropertyCoords[s][0][Text], text);
	untouched = !strcmp(text, "untouched");
	ASSERT_TRUE(untouched);

	Delete3DTextLabel(gPropertyCoords[s][0][Text]);
	gPropertyCoords[s][0][Text] = Text3D: 0;
	gPropertyCoords[s][0][PickupType] = NULL_POINT;
	gProperties[s][LockedUntilTime] = 0;
	gProperties[s][Label][0] = EOS;

	TearDownRealTestProperties();
	DeleteTestUserByID(userid);

	TEST_END("CommercialLabelDropsExpiredLock");
}

// More coords rows than gPropertyCoords[] has room for: SpawnProperty reads
// the first MAX_PROPERTY_PICKUPS and warns (one more was a run time error, which
// at boot left every later property unspawned). No rows reads none.
Test: SpawnPropertyCapsCoords()
{
	TEST_START("SpawnPropertyCapsCoords");

	new
		s = REAL_TEST_FIRST_SLOT,
		query[256];

	SetUpRealTestProperty(s, REAL_TEST_FIRST_ID, PROPERTY_TYPE_PERSONAL, 0, false);

	format(query, sizeof(query), "DELETE FROM property_coords WHERE property_id = %d", REAL_TEST_FIRST_ID);
	ExecDBStatement(query);

	// No rows: nothing is read into the slots
	gPropertyCoords[s][0][PickupType] = SPAWN_POINT;
	ASSERT_EQ(SpawnProperty(s), 1);
	ASSERT_TRUE(gPropertyCoords[s][0][PickupType] == SPAWN_POINT);

	// Spawn points only: no pickups or vehicles to clean up afterwards
	for (new i = 0; i <= MAX_PROPERTY_PICKUPS; i++)
	{
		format(query, sizeof(query), "INSERT INTO property_coords (property_id, type, primary_x, primary_y, primary_z, primary_rot) VALUES (%d, %d, %d.0, 0.0, 10.0, 0.0)", REAL_TEST_FIRST_ID, _: SPAWN_POINT, i + 1);
		ExecDBStatement(query);
	}

	ASSERT_EQ(SpawnProperty(s), 1);

	new
		Float: firstX = gPropertyCoords[s][0][Primary][CoordX],
		Float: lastX = gPropertyCoords[s][MAX_PROPERTY_PICKUPS - 1][Primary][CoordX];

	ASSERT_TRUE(gPropertyCoords[s][MAX_PROPERTY_PICKUPS - 1][PickupType] == SPAWN_POINT);
	ASSERT_TRUE(firstX == 1.0);
	ASSERT_TRUE(lastX == float(MAX_PROPERTY_PICKUPS));

	format(query, sizeof(query), "DELETE FROM property_coords WHERE property_id = %d", REAL_TEST_FIRST_ID);
	ExecDBStatement(query);

	for (new i = 0; i < MAX_PROPERTY_PICKUPS; i++)
	{
		gPropertyCoords[s][i][PickupType] = NULL_POINT;
		gPropertyCoords[s][i][Primary][CoordX] = 0.0;
		gPropertyCoords[s][i][Primary][CoordY] = 0.0;
		gPropertyCoords[s][i][Primary][CoordZ] = 0.0;
		gPropertyCoords[s][i][Primary][CoordR] = 0.0;
	}

	TearDownRealTestProperties();

	TEST_END("SpawnPropertyCapsCoords");
}
