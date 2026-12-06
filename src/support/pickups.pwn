#if defined _CRL2_PICKUPS
	#endinput
#endif
#define _CRL2_PICKUPS

// https://www.open.mp/docs/scripting/resources/pickuptypes
#define PICKUP_TYPE_NONE					0
#define PICKUP_TYPE_ALWAYS					1
#define PICKUP_TYPE_RESPAWN_30_SECONDS		2
#define PICKUP_TYPE_RESPAWN_AFTER_DEATH		3
#define PICKUP_TYPE_NO_RESPAWN				19

#define PICKUP_BRIEFCASE			1210
#define PICKUP_INFO					1239
#define PICKUP_HEART				1240
#define PICKUP_PILL					1241
#define PICKUP_ARMOUR				1242
#define PICKUP_STAR					1247
#define PICKUP_SKULL				1254
#define PICKUP_HOUSE_BLUE			1272
#define PICKUP_HOUSE_GREEN			1273
#define PICKUP_DOLLAR				1274
#define PICKUP_SHIRT				1275
#define PICKUP_TIKI					1276
#define PICKUP_RAMPAGE				1313
#define PICKUP_ARROW				1318
#define PICKUP_MOMEY_BAG			1550
#define PICKUP_DRUG_WHITE			1575
#define PICKUP_DRUG_ORANGE			1576
#define PICKUP_DRUG_YELLOW			1577
#define PICKUP_DRUG_GREEN			1578
#define PICKUP_DRUG_BLUE			1579
#define PICKUP_DRUG_RED				1580
#define PICKUP_CARD					1581
#define PICKUP_PUMPKIN				19320
#define PICKUP_HOUSE_RED 			19522
#define PICKUP_HOUSE_YELLOW			19524

#define MAX_DEATH_MONEY_PICKUPS		128
#define MAX_MEDICAL_PICKUPS			16

#include "modules/bank.pwn"
#include "modules/team.pwn"

// Repeat hits on the *same* pickup are ignored for this long, so the player gets
// a window to leave. Standing there past the window re-opens it, which is the
// old behaviour, just slower
#define PICKUP_RETRIGGER_DELAY_MS	5000

new
	gLastPickupID[MAX_PLAYERS],
	gLastPickupTick[MAX_PLAYERS];

new
	gAdminRoomHealth,
	gAdminDoorDown,
	gAdminDoorUp;

new
	gHackerzInteriorEntrance,
	gHackerzInteriorExit,
	gHackerzMoneyBag,
	gHackerBlackMarket;

new
	//gDruggery,
	gDruggeryMarket,
	//gDruggeryEntrance,
#pragma unused gDruggeryExit
	gDruggeryExit;

//new gPlayerWeaponPickup[MAX_PLAYERS];

new
	gPickupSFCentrumEnter,
	gPickupSFCentrumExit,
	gPickupBankLSEnter,
	gPickupBankLSExit;

//
//
//

new
	gMedicalPickups[MAX_MEDICAL_PICKUPS] = {INVALID_PICKUP, ...},
	gMedicalPickupCount = 0;

stock CreateMedicalPickup(Float: X, Float: Y, Float: Z)
{
	if (gMedicalPickupCount == MAX_MEDICAL_PICKUPS)
	{
		return 0;
	}

	gMedicalPickups[gMedicalPickupCount++] = EnsurePickupCreated(PICKUP_HEART, PICKUP_TYPE_ALWAYS, X, Y, Z);

	return 1;
}

forward InitPickups();

public InitPickups()
{
	InitPrizes();
	InitDeathMoneyPickups();

	// Fort Carson
	CreateMedicalPickup(-322.96, 1055.46, 19.74);
	// El Quebrados
	CreateMedicalPickup(-1514.84, 2524.60, 55.79);
	// Los Santos (Downtown/Glen Park)
	CreateMedicalPickup(2034.04, -1404.63, 17.25);
	// Los Santos (All Saints General Hospital)
	CreateMedicalPickup(1177.48, -1323.69, 14.07);
	// San Fierro Medical Center
	CreateMedicalPickup(-2675.39, 633.00, 14.45);
	// Angel Pine Medical Center
	CreateMedicalPickup(-2199.77, -2306.06, 30.62);
	// Las Venturas Hospital
	CreateMedicalPickup(1607.03, 1820.86, 10.82);

	gAdminRoomHealth = EnsurePickupCreated(1240, 1, 2302.85, 1155.93, 85.94);

	gHackerzInteriorEntrance = EnsurePickupCreated(1318, 1, 2866.62, -2125.24, 5.72);
	gHackerzInteriorExit = EnsurePickupCreated(1318, 1, 2853.09, -2125.16, 0.19);
	gHackerzMoneyBag = EnsurePickupCreated(1550, 1, 2838.59, -2141.25, 0.19);
	//gHackerBlackMarket = EnsurePickupCreated(PICKUP_SKULL, 1, 2836.32, -2137.32, 0.19);

	// ???
	//picktunel = EnsurePickupCreated(1318, 1, 2263.41, -755.52, 38.04);

	//------------------------
	//CreatePickup(1274, 1,2029.54, 1320.78, 10.82);
	//	CreatePickup(362, 1,2017.58,1338.44,10.82);

	//CreatePickup(xxx, 1, -1669.09, 1009.93, 7.75);

	// ATMs.
	for (new i = 0; i < sizeof(gBankLocation); i++)
	{
		gBankPickups[i] = EnsurePickupCreated(1274, PICKUP_TYPE_ALWAYS, Float:gBankLocation[i][0], Float:gBankLocation[i][1], Float:gBankLocation[i][2]);
	}

	//
	//  Jobs/Teams.
	//

	new
		query[256];

	format(query, sizeof(query), "SELECT c.team_id, c.x, c.y, c.z FROM team_coords AS c JOIN teams AS t ON t.id = c.team_id ORDER BY c.team_id ASC");

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		printf("Database error: cannot list team coords");
		print(query);

		return 0;
	}

	new
		team_id = 0,
		pickupid = 0;

	do
	{
		new
			id = 0,
			name[64],
			Float: X,
			Float: Y,
			Float: Z;

		X = DB_GetFieldFloatByName(result, "x");
		Y = DB_GetFieldFloatByName(result, "y");
		Z = DB_GetFieldFloatByName(result, "z");

		id = DB_GetFieldIntByName(result, "team_id");

		DB_GetFieldStringByName(result, "name", name, sizeof(name));

		if (id == team_id)
		{
			pickupid++;
		}
		else
		{
			pickupid = 0;
		}

		gTeams[id - 1][Pickups][pickupid] = PICKUP: EnsurePickupCreated(1581, 1, X, Y, Z);
		gTeams[id - 1][Menus][0] = CreateMenu(gTeams[id - 1][TeamName], 1, 150.0, 100.0, 250.0, 150.0);

		AddMenuItem(gTeams[id - 1][Menus][0], 0, "Join team");
		AddMenuItem(gTeams[id - 1][Menus][0], 0, "Leave team");
		AddMenuItem(gTeams[id - 1][Menus][0], 0, "Cancel");

		team_id = id;

	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	/* NEMOVITOSTI --- TBD */

	//2.barak
	CreatePickup(1318,1,1789.27,-2129.97,7.64);  //z baraku
	CreatePickup(1273,1,1782.20,-2125.62,14.07); //do baraku
	//CreatePickup(1254,1,); //zdravi a naboje
	//3.barak
	CreatePickup(1318,1,1801.60,-2125.57,10.9);  //z baraku
	CreatePickup(1273,1,1804.33,-2124.37,13.94); //do baraku
	//CreatePickup(1254,1,); //zdravi a naboje
	//5.barak
	CreatePickup(1318,1,-1063.29,-1193.96,120.53); //z baraku   //farma
	CreatePickup(1273,1,-1059.74,-1205.56,129.22); //do baraku

	// Bank LS
	gPickupBankLSExit = CreatePickup(1318, 1, 1484.13, -1778.76, 6.70);
	gPickupBankLSEnter = CreatePickup(1318, 1, 1481.20, -1770.62, 18.80);
	//CreatePickup(1274,1,1470.34,-1806.61,6.70); //bankomat

	// Centrum SF
	gPickupSFCentrumExit = CreatePickup(1318, 1, -1903.26, 486.28, 21.93);
	gPickupSFCentrumEnter = CreatePickup(1318, 1, -1899.01, 486.52, 35.17);

	return 1;
}

//
//
//

enum DeathMoneyPickup
{
	PickupID,
	Amount,
	Text3D: Text
}

new
	gDeathMoneyPickups[MAX_DEATH_MONEY_PICKUPS][DeathMoneyPickup],
	gDeathMoneyPickupsPointer = 0;

stock InitDeathMoneyPickups()
{
	for (new i = 0; i < MAX_DEATH_MONEY_PICKUPS; i++)
	{
		gDeathMoneyPickups[i][PickupID] = INVALID_PICKUP;
		gDeathMoneyPickups[i][Amount] = 0;
		gDeathMoneyPickups[i][Text] = INVALID_3DTEXT_ID;
	}

	return 1;
}

stock DestroyDeathMoneyPickup(i)
{
	if (gDeathMoneyPickups[i][PickupID] != INVALID_PICKUP)
	{
		DestroyPickup(gDeathMoneyPickups[i][PickupID]);
	}

	if (gDeathMoneyPickups[i][Text] != INVALID_3DTEXT_ID)
	{
		Delete3DTextLabel(gDeathMoneyPickups[i][Text]);
	}

	gDeathMoneyPickups[i][PickupID] = INVALID_PICKUP;
	gDeathMoneyPickups[i][Amount] = 0;
	gDeathMoneyPickups[i][Text] = INVALID_3DTEXT_ID;

	return 1;
}

// A money bag is as high above the ground as a standing player's position.
#define DEATH_BAG_ABOVE_GROUND		1.0
// Higher than this above where the bag would go is in the air: a jump or a
// step is not.
#define DEATH_BAG_IN_THE_AIR		1.0

new
	bool: gGroundZMissing;

// The ground at x, y: the topmost collision surface in r2 samp's height map
// (SAMP.CFG heightmap), which its databases give as ground_z(x, y) in SQL.
// A database function rather than a native, so that the gamemode still
// loads on open.mp: there the first query fails, and nothing is asked again.
stock bool: FindGroundZ(Float: x, Float: y, &Float: z)
{
	if (gGroundZMissing)
	{
		return false;
	}

	new
		query[96];

	format(query, sizeof(query), "SELECT IFNULL(ground_z(%f, %f), -10000.0) AS z", x, y);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);

	if (!result)
	{
		gGroundZMissing = true;
		print("No ground_z() in SQL (not r2 samp): money bags stay where players die");
		return false;
	}

	new
		Float: ground = DB_GetFieldFloatByName(result, "z");

	DB_FreeResultSet(result);

	// NULL: no height map, or no surface there.
	if (ground < -9999.0)
	{
		return false;
	}

	z = ground;
	return true;
}

// Where a dead player's money bag goes, given the top surface under them:
// down to it from the air (a fall, a shot-down plane), where they died
// otherwise. A player below the top surface is under a bridge, a roof or a
// tunnel's ceiling, which is no ground of theirs. Over the sea the map has
// its bed, and the bag floats on the water instead.
stock Float: GetDeathBagZ(Float: z, Float: ground)
{
	if (ground < 0.0)
	{
		ground = 0.0;
	}

	new
		Float: bag = ground + DEATH_BAG_ABOVE_GROUND;

	return (z > bag + DEATH_BAG_IN_THE_AIR) ? bag : z;
}

stock CreateDeathMoneyPickup(playerid)
{
	if (GetPlayerMoney(playerid) > 0)
	{
		new
			Float: X,
			Float: Y,
			Float: Z,
			Float: ground;

		GetPlayerPos(playerid, X, Y, Z);

		// The height map is of the world outside: an interior has none.
		if (!GetPlayerInterior(playerid) && FindGroundZ(X, Y, ground))
		{
			Z = GetDeathBagZ(Z, ground);
		}

		if (gDeathMoneyPickupsPointer == MAX_DEATH_MONEY_PICKUPS)
		{
			gDeathMoneyPickupsPointer = 0;
		}

		// The ring buffer wrapped onto a bag nobody collected; drop it rather than leak it.
		DestroyDeathMoneyPickup(gDeathMoneyPickupsPointer);

		gDeathMoneyPickups[gDeathMoneyPickupsPointer][PickupID] = EnsurePickupCreated(PICKUP_MOMEY_BAG, 19, Float: X, Float: Y, Float: Z);
		gDeathMoneyPickups[gDeathMoneyPickupsPointer][Amount] = GetPlayerMoney(playerid);
		gDeathMoneyPickups[gDeathMoneyPickupsPointer][Text] = Create3DTextLabel("$%d", COLOR_GREEN, X, Y, Z + 0.5, 15.0, -1, false, gDeathMoneyPickups[gDeathMoneyPickupsPointer][Amount]);
		ResetPlayerMoney(playerid);

		gDeathMoneyPickupsPointer++;

		SendClientMessageLocalized(playerid, I18N_DEATH_MONEY_LOCALITY);
	}

	return 1;
}

stock CheckMedicalPickup(playerid, pickupid)
{
	for (new i = 0; i < MAX_MEDICAL_PICKUPS; i++)
	{
		if (gMedicalPickups[i] != pickupid)
		{
			continue;
		}

		SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ HP ] Health 100.0!");
		SetPlayerHealth(playerid, 100.0);

		return 1;
	}

	return 0;
}

stock CheckDeathMoneyPickup(playerid, pickupid)
{
	for (new i = 0; i < MAX_DEATH_MONEY_PICKUPS; i++)
	{
		if (gDeathMoneyPickups[i][PickupID] != pickupid)
		{
			continue;
		}

		GivePlayerMoney(playerid, gDeathMoneyPickups[i][Amount]);
		DestroyDeathMoneyPickup(i);

		return 1;
	}

	return 0;
}

stock CheckBlackMarketPickup(playerid, pickupid)
{
	if (pickupid != gDruggeryMarket || GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
	{
		return 0;
	}

	return ShowBlackMarketMainDialog(playerid);
}

stock CheckGenericPickup(playerid, pickupid)
{
	// if (pickupid == gDruggeryEntrance)
	// {
	// 	new
	// 		Float: dX,
	// 		Float: dY,
	// 		Float: dZ;

	// 	GetObjectPos(gDruggery, dX, dY, dZ);
	// 	return SetPlayerPos(playerid, dX, dY, dZ);
	// }

	if (CheckPrizePickup(playerid, pickupid))
	{
		return 1;
	}

	if (pickupid == gPickupSFCentrumEnter)
	{
		SetPlayerPos(playerid, -1898.89, 486.52, 21.93);
		return 1;
	}
	else if (pickupid == gPickupSFCentrumExit)
	{
		SetPlayerPos(playerid, -1902.57, 486.75, 35.17);
		return 1;
	}
	else if (pickupid == gPickupBankLSEnter)
	{
		SetPlayerPos(playerid, 1483.94, -1783.11, 6.70);
		return 1;
	}
	else if (pickupid == gPickupBankLSExit)
	{
		SetPlayerPos(playerid, 1481.15, -1765.18, 18.79);
		return 1;
	}

	if (pickupid == gAdminRoomHealth)
	{
		SetPlayerHealth(playerid, 100.0);
		return 1;
	}
	else if (pickupid == gHackerzInteriorEntrance)
	{
		SetPlayerPos(playerid, 2845.28, -2125.33, 0.19);
		return 1;
	}
	else if (pickupid == gHackerzInteriorExit)
	{
		SetPlayerPos(playerid, 2881.27, -2123.99, 4.32);
		return 1;
	}
	else if (pickupid == gHackerBlackMarket)
	{
		if (GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
		{
			return 1;
		}

		return ShowBlackMarketMainDialog(playerid);
	}

	else if (pickupid == gHackerzMoneyBag)
	{
		GivePlayerMoney(playerid, 100000);
		DestroyPickup(gHackerzMoneyBag);
		gHackerzMoneyBag = INVALID_PICKUP;

		return 1;
	}
	else if (pickupid == gAdminDoorDown)
	{
		SetPlayerPos(playerid, 1007.98, -1164.11, 50.95);
		return 1;
	}
	else if (pickupid == gAdminDoorUp)
	{
		SetPlayerPos(playerid, 981.84, -1158.15, 23.86);
		return 1;
	}

	return 0;
}

stock bool: CheckPickupLastTick(playerid, pickupid)
{
	new
		tick = GetTickCount();
	
	if (gLastPickupID[playerid] == pickupid && (tick - gLastPickupTick[playerid]) < PICKUP_RETRIGGER_DELAY_MS)
	{
		return true;
	}

	gLastPickupID[playerid] = pickupid;
	gLastPickupTick[playerid] = tick;

	return false;
}