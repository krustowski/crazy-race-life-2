#if defined _CRL2_REAL
	#endinput
#endif
#define _CRL2_REAL

//
//  real.pwn
//  Real Estate stuff
//

#define MAX_PROPERTIES			512
#define MAX_PLAYER_PROPERTIES	7
#define MAX_PROPERTY_SKINS		5
#define MAX_PROPERTY_PICKUPS	32
#define SPAWN_PICKUP_COUNT		4
#define INVALID_PROPERTY_ID		-1

#include "db/sqlite.pwn"
#include "support/dialogs.pwn"
#include "support/pickups.pwn"
#include "support/helpers.pwn"

// Exterior pickups
enum
{
	PICKUP_TYPE_OFFER,
	PICKUP_TYPE_ENTRANCE
}

// Interior pickups
enum
{
	PICKUP_TYPE_SHIRT,
	PICKUP_TYPE_HEALTH,
	PICKUP_TYPE_PILLS,
	PICKUP_TYPE_EXIT,
	PICKUP_TYPE_INFO
}

enum PropertyEditingType
{
	PREDIT_NONE,
	PREDIT_SPAWN_POINT,
	PREDIT_ENTRANCE_POINT,
	PREDIT_OFFER_POINT,
	PREDIT_MONEY_POINT,
	PREDIT_SHIRT_POINT,
	PREDIT_VEHICLE_POINT
}

enum PropertyType
{
	PROPERTY_TYPE_NONE,
	PROPERTY_TYPE_PERSONAL,
	PROPERTY_TYPE_COMMERCIAL
}

enum PropertyPoint
{
	NULL_POINT,
	SPAWN_POINT,
	HEALTH_POINT,
	DRUGZ_POINT,
	INFO_POINT,
	EXIT_POINT,
	ENTRANCE_POINT,
	VEHICLE_POINT,
	OFFER_POINT,
	MONEY_POINT,
	SHIRT_POINT,
	BLACK_MARKET_POINT
}

enum
{
	FIELD_VEHICLE_MODEL,
	FIELD_VEHICLE_COLOR1,
	FIELD_VEHICLE_COLOR2,
	FIELD_VEHICLE_COMPONENTS
}

enum PropertyPickup
{
	PropertyPoint: PickupType,
	Pickup,
	Text3D: Text,
	Primary[Coords],
	Secondary[Coords]
}

enum VehicleProps
{
	ID,
	Model,
	Paintjob,
	Colours[2],
	CARMODTYPE: Components[16]
}

enum Property
{
	ID,
	UserID,
	Label[64],
	Cost,
	PropertyType: Type,

	Vehicle[VehicleProps],

	PropertyEditingType: EditingMode,

	Float: CoordsSpawn[Coords],
	Float: CoordsEntrance[Coords],
	Float: CoordsOffer[Coords],
	Float: CoordsMoney[Coords],
	Float: CoordsShirt[Coords],
	Float: CoordsVehicle[Coords],
	Float: CoordsMarket[Coords],

	bool: Occupied,
	bool: CustomInterior,

	LockedUntilTime,

	Objects[5],
	Menu[5],
	Pickups[MAX_PROPERTY_PICKUPS],

	Drugs[MAX_DRUG_TYPES],
	Skins[MAX_PROPERTY_SKINS]
}

// The structure of the object+pickups system shown to a player when entering a house.
// Those references are set for the elements to be destroyed afterwards (when player leaves).
enum PlayerPropertyObject
{
	PropertyArrayID,
	Objects[2],
	Pickups[SPAWN_PICKUP_COUNT]
}

new
	gPlayerInteriors[MAX_PLAYERS][PlayerPropertyObject],
	gProperties[MAX_PROPERTIES][Property],
	gPropertyCoords[MAX_PROPERTIES][MAX_PROPERTY_PICKUPS][PropertyPickup];

// A robbed property pays its tenant no commission until this gettime()
// timestamp, set by StopRobbery() in rob.pwn.
new
	gPropertyCommissionBlockedUntil[MAX_PROPERTIES];

// Whether a commercial property's offer label was drawn with the "locked until"
// line, so RefreshCommercialPropertyLabels() redraws it once the lock runs out.
new
	bool: gPropertyLabelShowsLock[MAX_PROPERTIES];

// Whether a property has changed since its rows were last written: set by
// MarkPropertyDirty() wherever a field SaveRealEstateData() writes changes,
// and cleared once a save has committed it. Only these are written, so an
// autosave with nothing changed writes nothing (it used to upsert all ~900
// rows every 3 minutes, which held the server up for 0.3-0.5 s on r2 even
// with nobody online).
new
	bool: gPropertyDirty[MAX_PROPERTIES];

// SaveRealEstateData()'s note of the properties it has written and not yet
// seen committed (a global, not a 512 cell local on the stack).
new
	bool: gPropertyWritten[MAX_PROPERTIES];

// Utilized by lvl5 admins when editing a property.
new
	gPropertyEdit[MAX_PLAYERS][Property];

// Used to flush gPropertyEdit entry when editing is done.
new gNullProperty[Property] =
{
	0,
	0,
	"",
	0,
	PROPERTY_TYPE_NONE,
	0,
	PREDIT_NONE,
	{0.0, 0.0, 0.0, 0.0},
	{0.0, 0.0, 0.0, 0.0},
	{0.0, 0.0, 0.0, 0.0},
	{0.0, 0.0, 0.0, 0.0},
	{0.0, 0.0, 0.0, 0.0},
	{0.0, 0.0, 0.0, 0.0},
	{0.0, 0.0, 0.0, 0.0},
	false,
	false,
	0,
	{0, 0, 0, 0, 0},
	{0, 0, 0, 0, 0},
	{0, 0, 0, 0, 0, 0},
	{0, 0, 0, 0, 0, 0, 0, 0, 0, 0}
};

//
//
//

forward InitRealEstateProperties();
forward SendRealEstateCommission();

public InitRealEstateProperties()
{
	printf("public InitRealEstateProperties()");

	LoadRealEstateData();

	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		if (!gProperties[i][ID])
		{
			continue;
		}

		SpawnProperty(i);
	}

	return 1;
}

public SendRealEstateCommission()
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i) || !gPlayers[i][IsLogged] || gPlayers[i][AFK])
		{
			continue;
		}

		new
			query[256];
		format(query, sizeof(query), "SELECT id, cost FROM properties WHERE user_id = %d AND type = %d",
			gPlayers[i][OrmID],
			_: PROPERTY_TYPE_COMMERCIAL
		);

		new
			DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			printf("Database error: cannot fetch commercial properties by user (user_id: %d)!", gPlayers[i][OrmID]);
			print(query);

			continue;
		}

		if (!DB_GetRowCount(result))
		{
			DB_FreeResultSet(result);
			continue;
		}

		new
			commission;

		do
		{
			new
				arrayid = GetPropertyArrayIDfromID(DB_GetFieldIntByName(result, "id")),
				cost = DB_GetFieldIntByName(result, "cost");

			// Robbed lately: no profit from this one for now.
			if (arrayid != INVALID_PROPERTY_ID && gPropertyCommissionBlockedUntil[arrayid] > gettime())
			{
				continue;
			}

			commission += floatround(cost / 50) + random(cost / 100);
		}
		while (DB_SelectNextRow(result));

		DB_FreeResultSet(result);

		if (commission > 0)
		{
			new
				stringToPrint[128];
			GetLocalizedString(i, I18N_REAL_PERIODIC_COMMISSION_FMT, stringToPrint, sizeof(stringToPrint));
			format(stringToPrint, sizeof(stringToPrint), stringToPrint, commission);

			SendClientMessage(i, COLOR_ORANGE, stringToPrint);
			GivePlayerMoney(i, commission);
		}
	}
}

/*stock SpawnPlayerEntrancePickups(playerid)
{
	for (new i = 0; i < sizeof(gProperties); i++)
	{
		if (gProperties[i][UserID] == gPlayers[playerid][OrmID])
		{
			// Create entrance pickups exclusive to the player
			new
				Float: X = gProperties[i][LocationEntrance][CoordX],
				Float: Y = gProperties[i][LocationEntrance][CoordY],
				Float: Z = gProperties[i][LocationEntrance][CoordZ];

			gProperties[i][Pickups][1] = EnsurePickupCreated(1318, 1, X, Y, Z);

			continue;
		}

		// Hide other entrance pickups
		HidePickupForPlayer(playerid, gProperties[i][Pickups][1]);
	}

	return 1;
}*/

// Player gang zone IDs come from each player's own pool, so they are tracked per player.
new
	gRealZones[MAX_PLAYERS][MAX_PROPERTIES],
	gRealZoneCount[MAX_PLAYERS];

stock RedrawRealZones(playerid)
{
	// Drop every zone drawn last time, so a sold property does not keep its zone.
	for (new i = 0; i < gRealZoneCount[playerid]; i++)
	{
		PlayerGangZoneDestroy(playerid, gRealZones[playerid][i]);
	}

	gRealZoneCount[playerid] = 0;

	new
		query[] = "select c.primary_x, c.primary_y, t.color from property_coords AS c JOIN properties AS p ON p.id = c.property_id JOIN users AS u ON u.id = p.user_id JOIN teams AS t ON t.id = u.team where c.type = 8 AND p.user_id > 0 AND p.occupied = 1";

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);

	if (!result)
	{
		print(query);
		return 1;
	}

	if (!DB_GetRowCount(result))
	{
		DB_FreeResultSet(result);
		return 1;
	}

	do
	{
		new
			Float: X = DB_GetFieldFloatByName(result, "primary_x"),
			Float: Y = DB_GetFieldFloatByName(result, "primary_y"),
			colorString[16],
			color;

		DB_GetFieldStringByName(result, "color", colorString, sizeof(colorString));
		color = HexToInt(colorString);

		new
			const ZONE_OFFSET = 50;

		new
			zoneid = CreatePlayerGangZone(playerid, X - ZONE_OFFSET, Y - ZONE_OFFSET, X + ZONE_OFFSET, Y + ZONE_OFFSET);

		if (zoneid == INVALID_GANG_ZONE)
		{
			break;
		}

		PlayerGangZoneShow(playerid, zoneid, color);
		gRealZones[playerid][gRealZoneCount[playerid]++] = zoneid;

		if (gRealZoneCount[playerid] == MAX_PROPERTIES)
		{
			break;
		}
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return 1;
}

stock RedrawRealZonesForAll()
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i) || !gPlayers[i][IsLogged])
		{
			continue;
		}

		RedrawRealZones(i);
	}

	return 1;
}

stock SpawnProperty(propertyId)
{
	new
		query[256];

	format(query, sizeof(query), "SELECT type,primary_x,primary_y,primary_z,primary_rot,secondary_x,secondary_y,secondary_z,secondary_rot FROM property_coords WHERE property_id = %d",
		gProperties[propertyId][ID]
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		printf("Database error: cannot list property coords (ID: %d: %d)!", propertyId, gProperties[propertyId][ID]);
		print(query);

		return 0;
	}

	// gPropertyCoords[] holds MAX_PROPERTY_PICKUPS points per property. One
	// more row would stop the caller with a run time error: at boot, every
	// property after this one would stay unspawned.
	new
		rows = DB_GetRowCount(result);

	if (rows > MAX_PROPERTY_PICKUPS)
	{
		printf("Database warning: property %d has %d coords, only the first %d are used", gProperties[propertyId][ID], rows, MAX_PROPERTY_PICKUPS);
		rows = MAX_PROPERTY_PICKUPS;
	}
	else if (!rows)
	{
		printf("Database warning: property %d has no coords", gProperties[propertyId][ID]);
	}

	for (new i = 0; i < rows; i++)
	{
		new
			PropertyPoint: propPoint = PropertyPoint: DB_GetFieldIntByName(result, "type"),
			Float: pX = DB_GetFieldFloatByName(result, "primary_x"),
			Float: pY = DB_GetFieldFloatByName(result, "primary_y"),
			Float: pZ = DB_GetFieldFloatByName(result, "primary_z"),
			Float: pR = DB_GetFieldFloatByName(result, "primary_rot"),
			Float: sX = DB_GetFieldFloatByName(result, "secondary_x"),
			Float: sY = DB_GetFieldFloatByName(result, "secondary_y"),
			Float: sZ = DB_GetFieldFloatByName(result, "secondary_z"),
			Float: sR = DB_GetFieldFloatByName(result, "secondary_rot");

		gPropertyCoords[propertyId][i][PickupType] = PropertyPoint: propPoint;

		switch (propPoint)
		{
			case SPAWN_POINT:
			{
				gPropertyCoords[propertyId][i][Primary][CoordX] = pX;
				gPropertyCoords[propertyId][i][Primary][CoordY] = pY;
				gPropertyCoords[propertyId][i][Primary][CoordZ] = pZ;
				gPropertyCoords[propertyId][i][Primary][CoordR] = pR;
			}
			case HEALTH_POINT:
			{
				if (gPropertyCoords[propertyId][i][Pickup])
				{
					DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
				}

				gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_HEART, 1, pX, pY, pZ);
			}
			case DRUGZ_POINT:
			{
				if (gPropertyCoords[propertyId][i][Pickup])
				{
					DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
				}

				gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_PILL, 1, pX, pY, pZ);
			}
			case INFO_POINT:
			{
				if (gPropertyCoords[propertyId][i][Pickup])
				{
					DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
				}

				gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_INFO, 1, pX, pY, pZ);
			}
			case BLACK_MARKET_POINT:
			{
				if (gPropertyCoords[propertyId][i][Pickup])
				{
					DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
				}

				gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_SKULL, 1, pX, pY, pZ);
			}
			case SHIRT_POINT:
			{
				if (gPropertyCoords[propertyId][i][Pickup])
				{
					DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
				}

				gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_SHIRT, 1, pX, pY, pZ);
			}
			case EXIT_POINT:
			{
				if (gPropertyCoords[propertyId][i][Pickup])
				{
					DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
				}

				gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_ARROW, 1, pX, pY, pZ);
				gPropertyCoords[propertyId][i][Secondary][CoordX] = sX;
				gPropertyCoords[propertyId][i][Secondary][CoordY] = sY;
				gPropertyCoords[propertyId][i][Secondary][CoordZ] = sZ;
				gPropertyCoords[propertyId][i][Secondary][CoordR] = sR;
			}
			case ENTRANCE_POINT:
			{
				if (gPropertyCoords[propertyId][i][Pickup])
				{
					DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
				}

				if (gProperties[propertyId][Occupied])
					gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_ARROW, 1, pX, pY, pZ);

				gPropertyCoords[propertyId][i][Primary][CoordX] = pX;
				gPropertyCoords[propertyId][i][Primary][CoordY] = pY;
				gPropertyCoords[propertyId][i][Primary][CoordZ] = pZ;
				gPropertyCoords[propertyId][i][Primary][CoordR] = pR;

				gPropertyCoords[propertyId][i][Secondary][CoordX] = sX;
				gPropertyCoords[propertyId][i][Secondary][CoordY] = sY;
				gPropertyCoords[propertyId][i][Secondary][CoordZ] = sZ;
				gPropertyCoords[propertyId][i][Secondary][CoordR] = sR;
			}
			case VEHICLE_POINT:
			{
				gPropertyCoords[propertyId][i][Primary][CoordX] = pX;
				gPropertyCoords[propertyId][i][Primary][CoordY] = pY;
				gPropertyCoords[propertyId][i][Primary][CoordZ] = pZ;
				gPropertyCoords[propertyId][i][Primary][CoordR] = pR;

				if (IsValidVehicle(gProperties[propertyId][Vehicle][ID]))
				{
					DestroyVehicle(gProperties[propertyId][Vehicle][ID]);
				}

				if (gProperties[propertyId][Vehicle][Model] && gProperties[propertyId][Vehicle][Model] >= 400 && gProperties[propertyId][Vehicle][Model] <= 611)
				{
					gProperties[propertyId][Vehicle][ID] = CreateVehicle(gProperties[propertyId][Vehicle][Model], pX, pY, pZ, pR, gProperties[propertyId][Vehicle][Colours][0], gProperties[propertyId][Vehicle][Colours][1], -1);

					// Lock property vehicles for everyone
					SetVehicleParamsEx(gProperties[propertyId][Vehicle][ID], false, false, false, true, false, false, false);

					for (new j = 0; j < 16; j++)
					{
						if (gProperties[propertyId][Vehicle][Components][j])
							AddVehicleComponent(gProperties[propertyId][Vehicle][ID], _: gProperties[propertyId][Vehicle][Components][j]);
					}

					ChangeVehiclePaintjob(gProperties[propertyId][Vehicle][ID], gProperties[propertyId][Vehicle][Paintjob]);

					// Lock the vehicle for everyone
					SetVehicleParamsEx(gProperties[propertyId][Vehicle][ID], false, false, false, true, false, false, false);
				}
			}
			case OFFER_POINT:
			{
				gPropertyCoords[propertyId][i][Primary][CoordX] = pX;
				gPropertyCoords[propertyId][i][Primary][CoordY] = pY;
				gPropertyCoords[propertyId][i][Primary][CoordZ] = pZ;
				gPropertyCoords[propertyId][i][Primary][CoordR] = pR;

				switch (gProperties[propertyId][Type])
				{
					case PROPERTY_TYPE_PERSONAL:
					{
						if (gPropertyCoords[propertyId][i][Pickup])
						{
							DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
						}

						if (!gProperties[propertyId][Occupied])
						{
							gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_HOUSE_GREEN, 1, pX, pY, pZ);
						}
						else
						{
							gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_HOUSE_RED, 1, pX, pY, pZ);

							new
								playerName[MAX_PLAYER_NAME];
							GetOwnerName(gProperties[propertyId][UserID], playerName);

							if (strcmp(playerName, ""))
							{
								gPropertyCoords[propertyId][i][Text] = Create3DTextLabel("%s\n\n%s owns this property", COLOR_ORANGE, pX, pY, pZ, 15.0, -1, false, gProperties[propertyId][Label], playerName);
							}
						}
					}
					case PROPERTY_TYPE_COMMERCIAL:
					{
						if (gPropertyCoords[propertyId][i][Pickup])
						{
							DestroyPickup(gPropertyCoords[propertyId][i][Pickup]);
						}

						gPropertyCoords[propertyId][i][Pickup] = EnsurePickupCreated(PICKUP_HOUSE_BLUE, 1, pX, pY, pZ);

						RedrawCommercialPropertyLabel(propertyId, i);
					}
					default:
					{}
				}
			}
			default:
			{}
		}

		DB_SelectNextRow(result);
	}

	DB_FreeResultSet(result);

	RedrawRealZonesForAll();

	return 1;
}

// Draws the tenant label of a commercial property's offer point (coordIndex
// into gPropertyCoords), with the "locked until" line while the lock holds.
stock RedrawCommercialPropertyLabel(propertyId, coordIndex)
{
	if (!gProperties[propertyId][Occupied])
	{
		return 0;
	}

	new
		playerName[MAX_PLAYER_NAME],
		text[128];
	GetOwnerName(gProperties[propertyId][UserID], playerName);

	if (!strcmp(playerName, ""))
	{
		return 0;
	}

	format(text, sizeof(text), "%s\n\nproperty is rented by %s",
		gProperties[propertyId][Label],
		playerName
	);

	gPropertyLabelShowsLock[propertyId] = gProperties[propertyId][LockedUntilTime] && gettime() < gProperties[propertyId][LockedUntilTime];

	if (gPropertyLabelShowsLock[propertyId])
	{
		new
			day,
			month,
			year,
			hour,
			minute,
			second;
		UnixToDateTime(gProperties[propertyId][LockedUntilTime], year, month, day, hour, minute, second);

		format(text, sizeof(text), "%s\n\nlocked until %02d/%02d/%4d %02d:%02d:%02d UTC",
			text,
			day,
			month,
			year,
			hour,
			minute,
			second
		);
	}

	if (gPropertyCoords[propertyId][coordIndex][Text])
	{
		Delete3DTextLabel(gPropertyCoords[propertyId][coordIndex][Text]);
	}

	gPropertyCoords[propertyId][coordIndex][Text] = Create3DTextLabel(text, COLOR_ORANGE,
		gPropertyCoords[propertyId][coordIndex][Primary][CoordX],
		gPropertyCoords[propertyId][coordIndex][Primary][CoordY],
		gPropertyCoords[propertyId][coordIndex][Primary][CoordZ],
		15.0, -1, false
	);

	return 1;
}

forward RefreshCommercialPropertyLabels();

// Run by a server timer: a label is only drawn on (re)spawn, so once the rent
// lock expires its "locked until" line would stay up until the next rent or gmx.
public RefreshCommercialPropertyLabels()
{
	new
		now = gettime();

	for (new propertyId = 0; propertyId < MAX_PROPERTIES; propertyId++)
	{
		// Only labels showing a lock that has run out need redrawing.
		if (!gPropertyLabelShowsLock[propertyId] || now < gProperties[propertyId][LockedUntilTime])
		{
			continue;
		}

		// Cleared up front, so a redraw that bails out is not retried every tick.
		gPropertyLabelShowsLock[propertyId] = false;

		if (gProperties[propertyId][Type] != PROPERTY_TYPE_COMMERCIAL)
		{
			continue;
		}

		for (new i = 0; i < MAX_PROPERTY_PICKUPS; i++)
		{
			if (gPropertyCoords[propertyId][i][PickupType] == OFFER_POINT)
			{
				RedrawCommercialPropertyLabel(propertyId, i);
			}
		}
	}

	return 1;
}

stock GetOwnerName(userId, playerName[MAX_PLAYER_NAME])
{
	new
		query[256];

	format(query, sizeof(query), "SELECT nickname FROM users WHERE id = %d",
		userId
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		printf("Database error: cannot fetch user nickname (userID: %d)!", userId);
		print(query);

		return 0;
	}

	DB_GetFieldStringByName(result, "nickname", playerName, sizeof(playerName));

	DB_FreeResultSet(result);

	return 1;
}

stock LoadPlayerProperties(playerid)
{
	new
		query[256];

	format(query, sizeof(query), "SELECT id FROM properties WHERE user_id = %d AND occupied = 1 AND type = %d",
		gPlayers[playerid][OrmID],
		_: PROPERTY_TYPE_PERSONAL
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		printf("Database error: cannot list player's properties (ID: %d)!", playerid);
		print(query);

		return 0;
	}

	// The properties table is the source of truth, drop whatever was loaded from users.properties.
	for (new j = 0; j < MAX_PLAYER_PROPERTIES; j++)
	{
		gPlayers[playerid][Properties][j] = 0;
	}

	if (!DB_GetRowCount(result))
	{
		DB_FreeResultSet(result);
		return 1;
	}

	new
		i = 0;

	do
	{
		new
			propertyid = DB_GetFieldIntByName(result, "id");

		if (i >= MAX_PLAYER_PROPERTIES)
		{
			printf("Warning: user %d owns more than %d personal properties, ignoring property %d", gPlayers[playerid][OrmID], MAX_PLAYER_PROPERTIES, propertyid);
			continue;
		}

		gPlayers[playerid][Properties][i] = propertyid;

		new
			arrayid = GetPropertyArrayIDfromID(propertyid);

		if (arrayid != INVALID_PROPERTY_ID && gProperties[arrayid][Vehicle][ID])
		{
			//SetVehicleParamsForPlayer(gProperties[arrayid][Vehicle][ID], playerid, VEHICLE_PARAMS_OFF, VEHICLE_PARAMS_OFF);
		}

		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	//SpawnPlayerEntrancePickups(playerid);

	return 1;
}

stock IsPlayerOwner(playerid, propertyId)
{
	return IsPlayerOwnerOfArrayID(playerid, GetPropertyArrayIDfromID(propertyId));
}

stock IsPlayerOwnerOfArrayID(playerid, arrayid)
{
	if (arrayid < 0 || arrayid >= sizeof(gProperties))
	{
		return false;
	}

	if (!gProperties[arrayid][Occupied])
	{
		return false;
	}

	return (gProperties[arrayid][UserID] == gPlayers[playerid][OrmID]);
}

// Marks a property (its gProperties[] index) to be written by the next
// SaveRealEstateData(). Call it after changing any field that function
// writes: the owner, occupied, the lock, the type, the car or the stash.
stock MarkPropertyDirty(arrayid)
{
	if (arrayid < 0 || arrayid >= MAX_PROPERTIES)
	{
		return 0;
	}

	gPropertyDirty[arrayid] = true;
	return 1;
}

stock SaveRealEstateData()
{
	new
		query[1024];

	// A changed property gets a property and a drugz upsert (plus one for its
	// vehicle). Outside a transaction each would commit and wait on its own
	// disk sync, stalling the server.
	new
		bool: ownTransaction = BeginDBTransaction();

	for (new i = 0; i < sizeof(gProperties); i++)
	{
		new
			vehicle_id = 0,
			bool: failed = false;

		gPropertyWritten[i] = false;

		if (!gProperties[i][ID] || !gPropertyDirty[i])
		{
			continue;
		}

		if (gProperties[i][Vehicle][Model])
		{
			vehicle_id = gProperties[i][ID];

			new
				componentsString[128];

			for (new j = 0; j < 16; j++)
			{
				if (!strcmp(componentsString, ""))
				{
					format(componentsString, sizeof(componentsString), "%d", _: gProperties[i][Vehicle][Components][j]);
					continue;
				}

				format(componentsString, sizeof(componentsString), "%s,%d", componentsString, _: gProperties[i][Vehicle][Components][j]);
			}

			format(query, sizeof(query), "INSERT INTO vehicles (id, model, color1, color2, components, paintjob) VALUES (%d, %d, %d, %d, \"%s\", %d) ON CONFLICT(id) DO UPDATE SET model = excluded.model, color1 = excluded.color1, color2 = excluded.color2, components = excluded.components, paintjob = excluded.paintjob",
				gProperties[i][ID],
				gProperties[i][Vehicle][Model],
				gProperties[i][Vehicle][Colours][0],
				gProperties[i][Vehicle][Colours][1],
				componentsString,
				gProperties[i][Vehicle][Paintjob]
			);

			new
				DBResult: result_vehicle = DB_ExecuteQuery(gDbConnectionHandle, query);
			if (!result_vehicle)
			{
				printf("Database error: cannot write property data (vehicle, ID: %d)!", gProperties[i][ID]);
				print(query);
				failed = true;
			}

			DB_FreeResultSet(result_vehicle);
		}

		format(query, sizeof(query), "INSERT INTO properties (id,type,user_id,vehicle_id,name,cost,occupied,custom_interior,locked_until_timestamp) VALUES (%d, %d, %d, %d, '%q', %d, %d, %d, %d) ON CONFLICT(id) DO UPDATE SET type = excluded.type, occupied = excluded.occupied, user_id = excluded.user_id, custom_interior = excluded.custom_interior, vehicle_id = excluded.vehicle_id, locked_until_timestamp = excluded.locked_until_timestamp",
			gProperties[i][ID],
			_: gProperties[i][Type],
			gProperties[i][UserID],
			vehicle_id,
			gProperties[i][Label],
			gProperties[i][Cost],
			gProperties[i][Occupied],
			gProperties[i][CustomInterior],
			gProperties[i][LockedUntilTime]
		);

		new
			DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			printf("Database error: cannot write property data (ID: %d)!", gProperties[i][ID]);
			print(query);
			failed = true;
		}

		DB_FreeResultSet(result);

		//
		//  Drugz
		//

		format(query, sizeof(query), "INSERT INTO drugz (owner_type, owner_id, cocaine, heroin, meth, fent, zaza, tobacco, pcp, paper, lighter, joint) VALUES (%d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d) ON CONFLICT(owner_id) DO UPDATE SET cocaine = excluded.cocaine, heroin = excluded.heroin, meth = excluded.meth, fent = excluded.fent, zaza = excluded.zaza, tobacco = excluded.tobacco, pcp = excluded.pcp, paper = excluded.paper, lighter = excluded.lighter, joint = excluded.joint",
			2,
			gProperties[i][ID],
			gProperties[i][Drugs][COCAINE],
			gProperties[i][Drugs][HEROIN],
			gProperties[i][Drugs][METH],
			gProperties[i][Drugs][FENT],
			gProperties[i][Drugs][ZAZA],
			gProperties[i][Drugs][TOBACCO],
			gProperties[i][Drugs][PCP],
			gProperties[i][Drugs][PAPER],
			gProperties[i][Drugs][LIGHTER],
			gProperties[i][Drugs][JOINT]
		);

		new
			DBResult: result_drugz = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result_drugz)
		{
			printf("Database error: cannot write property data (drugz, ID: %d)!", gProperties[i][ID]);
			print(query);
			failed = true;
		}

		DB_FreeResultSet(result_drugz);

		// One that failed stays dirty and is tried again next time.
		gPropertyWritten[i] = !failed;
	}

	// Only a commit of its own puts the rows on disk. Inside someone else's
	// transaction (or with no transaction at all, when BEGIN failed) the
	// properties stay dirty, and the next save writes them again in one of
	// its own: a few rows twice rather than a rolled back change lost.
	if (!ownTransaction)
	{
		return 1;
	}

	if (!CommitDBTransaction())
	{
		print("Database error: real estate autosave was not committed, it will be retried on the next save!");
		return 1;
	}

	for (new i = 0; i < sizeof(gProperties); i++)
	{
		if (gPropertyWritten[i])
		{
			gPropertyDirty[i] = false;
		}
	}

	return 1;
}

stock ExtractIntsFromString(const input[], ints[16])
{
	new
		i = 0,
		token1[128],
		token2[128],
		toSplit[128];

	strcopy(toSplit, input);

	do {
		SplitIntoTwo(toSplit, token1, token2, sizeof(token1), ",");
		ints[i] = strval(token1);

		strcopy(toSplit, token2);
		i++;
	} while (strcmp(token2, ""));

	return ints;
}

stock LoadRealEstateData()
{
	new
		i = 0,
		query[512];

	format(query, sizeof(query), "SELECT id,type,user_id,vehicle_id,name,cost,occupied,custom_interior,locked_until_timestamp FROM properties");

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot fetch property data!");
		return 0;
	}

	do
	{
		new
			name[64];

		gProperties[i][ID] = DB_GetFieldIntByName(result, "id");
		gProperties[i][Type] = PropertyType: DB_GetFieldIntByName(result, "type");
		gProperties[i][UserID] = DB_GetFieldIntByName(result, "user_id");
		gProperties[i][Cost] = DB_GetFieldIntByName(result, "cost");
		gProperties[i][Occupied] = bool: DB_GetFieldIntByName(result, "occupied");
		gProperties[i][CustomInterior] = bool: DB_GetFieldIntByName(result, "custom_interior");
		gProperties[i][LockedUntilTime] = DB_GetFieldIntByName(result, "locked_until_timestamp");

		DB_GetFieldStringByName(result, "name", name, sizeof(name));

		gProperties[i][Label] = name;

		//
		//  Vehicle props extraction
		//

		new
			vehicle_id;

		vehicle_id = DB_GetFieldIntByName(result, "vehicle_id");

		if (!vehicle_id)
		{
			i++;
			continue;
		}

		format(query, sizeof(query), "SELECT model,color1,color2,components,paintjob FROM vehicles WHERE id = %d", vehicle_id);

		new
			DBResult: result_vehicle = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result_vehicle)
		{
			print("Database error: cannot fetch property data (vehicle)!");

			i++;
			continue;
		}

		new
			componentsString[256],
			CARMODTYPE: components[16];

		DB_GetFieldString(result_vehicle, FIELD_VEHICLE_COMPONENTS, componentsString, sizeof(componentsString));

		ExtractIntsFromString(componentsString, _: components);
		gProperties[i][Vehicle][Components] = components;

		gProperties[i][Vehicle][Model] = DB_GetFieldInt(result_vehicle, FIELD_VEHICLE_MODEL);
		gProperties[i][Vehicle][Colours][0] = DB_GetFieldInt(result_vehicle, FIELD_VEHICLE_COLOR1);
		gProperties[i][Vehicle][Colours][1] = DB_GetFieldInt(result_vehicle, FIELD_VEHICLE_COLOR2);
		gProperties[i][Vehicle][Paintjob] = DB_GetFieldIntByName(result_vehicle, "paintjob");

		DB_FreeResultSet(result_vehicle);

		//
		//  Skins
		//

		gProperties[i][Skins] = {0, 0, 0, 0, 0};

		format(query, sizeof(query), "SELECT skin_id FROM property_skins WHERE property_id = %d ORDER BY id ASC LIMIT 5",
			gProperties[i][ID]
		);

		new
			DBResult: result_skins = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result_skins)
		{
			print("Database error: cannot fetch property skins!");
		}
		else
		{
			if (DB_GetRowCount(result_skins))
			{
				new
					skin_no = 0;

				do
				{
					gProperties[i][Skins][skin_no] = DB_GetFieldIntByName(result_skins, "skin_id");
					skin_no++;
				}
				while (DB_SelectNextRow(result_skins));
			}

			DB_FreeResultSet(result_skins);
		}

		//
		//   Drugz
		//

		format(query, sizeof(query), "SELECT cocaine, heroin, meth, fent, zaza, tobacco, pcp, paper, lighter, joint FROM drugz WHERE owner_id = %d AND owner_type = 2", gProperties[i][ID]);

		new
			DBResult: result_drugz = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result_drugz)
		{
			print("Database error: cannot fetch property data (drugz)!");

			i++;
			continue;
		}

		gProperties[i][Drugs][COCAINE] = DB_GetFieldIntByName(result_drugz, "cocaine");
		gProperties[i][Drugs][HEROIN] = DB_GetFieldIntByName(result_drugz, "heroin");
		gProperties[i][Drugs][METH] = DB_GetFieldIntByName(result_drugz, "meth");
		gProperties[i][Drugs][FENT] = DB_GetFieldIntByName(result_drugz, "fent");
		gProperties[i][Drugs][ZAZA] = DB_GetFieldIntByName(result_drugz, "zaza");
		gProperties[i][Drugs][TOBACCO] = DB_GetFieldIntByName(result_drugz, "tobacco");
		gProperties[i][Drugs][PCP] = DB_GetFieldIntByName(result_drugz, "pcp");
		gProperties[i][Drugs][PAPER] = DB_GetFieldIntByName(result_drugz, "paper");
		gProperties[i][Drugs][LIGHTER] = DB_GetFieldIntByName(result_drugz, "lighter");
		gProperties[i][Drugs][JOINT] = DB_GetFieldIntByName(result_drugz, "joint");

		DB_FreeResultSet(result_drugz);

		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return 1;
}

stock ExtractCoordsFromString(const input[], Float: coords[Coords])
{
	new
		i = 0,
		token1[128],
		token2[128],
		toSplit[128];

	strcopy(toSplit, input);

	do {
		SplitIntoTwo(toSplit, token1, token2, sizeof(token1), ",");
		coords[Coords: i] = floatstr(token1);

		strcopy(toSplit, token2);
		i++;
	} while (strcmp(token2, ""));

	return 1;
}

stock SpawnPropertyInterior(playerid, arrayID)
{
	if (gPlayers[playerid][InsideProperty])
	{
		return 0;
	}

	if (gProperties[arrayID][CustomInterior])
	{
		return 1;
	}

	gPlayerInteriors[playerid][PropertyArrayID] = arrayID;

	new
		Float: X,
		Float: Y,
		Float: Z;

	GetPlayerPos(playerid, X, Y, Z);

	Z += 1500;

	// The very room object.
	gPlayerInteriors[playerid][Objects][0] = CreatePlayerObject(playerid, 14859, Float:X, Float:Y, Float:Z, 0.0, 0.0, 0.0, 0.0);

	new
		pickupIds[4] = {PICKUP_SHIRT, PICKUP_HEART, PICKUP_PILL, PICKUP_ARROW},
		Float: pickupCoords[4][3];

	// Shirt pickup.
	pickupCoords[0][0] = X+2.50; pickupCoords[0][1] = Y+2.20; pickupCoords[0][2] = Z-1.0;
	// Health pickup.
	pickupCoords[1][0] = X-2.20; pickupCoords[1][1] = Y-2.50; pickupCoords[1][2] = Z-1.0;
	// Pills/drugz pickup.
	pickupCoords[2][0] = X+2.50; pickupCoords[2][1] = Y-2.50; pickupCoords[2][2] = Z-1.0;
	// Exit pickup.
	pickupCoords[3][0] = X-2.42; pickupCoords[3][1] = Y+1.25; pickupCoords[3][2] = Z-1.0;

	for (new i = 0; i < SPAWN_PICKUP_COUNT; i++)
	{
		gPlayerInteriors[playerid][Pickups][i] = EnsurePickupCreated(pickupIds[i], 1, Float:pickupCoords[i][0], Float:pickupCoords[i][1], Float:pickupCoords[i][2]);

		if (!gPlayerInteriors[playerid][Pickups][i] || gPlayerInteriors[playerid][Pickups][i] == -1)
		{
			printf("SpawnPropertyInterior: pickup creation error: pickup no. %d, value: %d", i, gPlayerInteriors[playerid][Pickups][i]);

			SendClientMessageLocalized(playerid, I18N_REAL_INTERIOR_GEN_FAIL);

			DestroyPropertyInterior(playerid);

			return 0;
		}

		//printf("SpawnPropertyInterior: pickup no. %d: %d", i, gPlayerInteriors[playerid][Pickups][i]);
		//ShowPickupForPlayer(playerid, gPlayerInteriors[playerid][Pickups][i]);
	}

	gPlayers[playerid][InsideProperty] = true;

	SetPlayerPos(playerid, Float:X, Float:Y, Float:(Z-1.0));
	SetPlayerFacingAngle(playerid, 0.0);

	return 1;
}

stock DestroyPropertyInterior(playerid)
{
	DestroyPlayerObject(playerid, gPlayerInteriors[playerid][Objects][0]);

	gPlayerInteriors[playerid][PropertyArrayID] = -1;

	for (new j = 0; j < SPAWN_PICKUP_COUNT; j++)
	{
		if (!DestroyPickup(gPlayerInteriors[playerid][Pickups][j]))
		{
			printf("DestroyPropertyInterior: failed to delete pickup no. %d!", j);
		}

		gPlayerInteriors[playerid][Pickups][j] = 0;
	}

	return 1;
}

stock SpawnPlayerAtProperty(playerid)
{
	new
		Float: spawnX,
		Float: spawnY,
		Float: spawnZ;

	if (!GetPlayerPropertySpawnPos(playerid, spawnX, spawnY, spawnZ))
	{
		return 0;
	}

	return SetPlayerPos(playerid, spawnX, spawnY, spawnZ);
}

// Where the player's spawn-point property would put them, without moving them.
stock GetPlayerPropertySpawnPos(playerid, &Float: spawnX, &Float: spawnY, &Float: spawnZ)
{
	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		// Make a quick in-memory data check instead of queriyng the database.
		if (gProperties[i][ID] != gPlayers[playerid][SpawnPoint])
		{
			continue;
		}

		if (!IsPlayerOwnerOfArrayID(playerid, i))
		{
			continue;
		}

		for (new j = 0; j < MAX_PROPERTY_PICKUPS; j++)
		{
			if (gPropertyCoords[i][j][PickupType] != SPAWN_POINT)
			{
				continue;
			}

			spawnX = gPropertyCoords[i][j][Primary][CoordX];
			spawnY = gPropertyCoords[i][j][Primary][CoordY];
			spawnZ = gPropertyCoords[i][j][Primary][CoordZ];

			return 1;
		}
	}

	return 0;
}

stock GetPropertyArrayIDfromID(propertyID)
{
	for (new i = 0; i < sizeof(gProperties); i++)
	{
		if (gProperties[i][ID] == propertyID)
		{
			return i;
		}
	}

	return -1;
}

// Percentage of all commercial properties the player rents right now. Rounded
// down, so 100 means every single one of them.
stock GetPlayerCommercialShare(playerid)
{
	new
		total,
		rented;

	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		if (!gProperties[i][ID] || gProperties[i][Type] != PROPERTY_TYPE_COMMERCIAL)
		{
			continue;
		}

		total++;

		if (IsPlayerOwnerOfArrayID(playerid, i))
		{
			rented++;
		}
	}

	if (!total)
	{
		return 0;
	}

	return rented * 100 / total;
}

stock RentProperty(playerid, propertyID)
{
	new
		arrayid = GetPropertyArrayIDfromID(propertyID);

	// Only commercial properties are rentable, personal ones go through the slot-limited purchase.
	if (arrayid == -1 || !propertyID || gProperties[arrayid][Type] != PROPERTY_TYPE_COMMERCIAL)
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_INVALID_CODE);
	}

	if (GetPlayerMoney(playerid) < gProperties[arrayid][Cost])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_NO_MONEY);
	}

	if (gProperties[arrayid][UserID] == gPlayers[playerid][OrmID])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_ALREADY_RENTED_BY_PLAYER);
	}

	if (gProperties[arrayid][LockedUntilTime])
	{
		new
			timestamp = gettime();

		if (timestamp < gProperties[arrayid][LockedUntilTime])
		{
			return SendClientMessageLocalized(playerid, I18N_REAL_STILL_LOCKED);
		}
	}

	//
	//  Proceed
	//

	new
		query[256];
	format(query, sizeof(query), "UPDATE properties SET user_id = %d, occupied = 1 WHERE id = %d",
		gPlayers[playerid][OrmID],
		propertyID
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
		printf("Database error: cannot update property (ID: %d)", propertyID);
		print(query);
		return 0;
	}

	DB_FreeResultSet(result);

	new
		exTenant = gProperties[arrayid][UserID];

	gProperties[arrayid][Occupied] = true;
	gProperties[arrayid][UserID] = gPlayers[playerid][OrmID];
	gProperties[arrayid][LockedUntilTime] = gettime() + 3 * 24 * 60 * 60;
	MarkPropertyDirty(arrayid);

	SpawnProperty(arrayid);

	FireQuestEvent(playerid, QUEST_EVT_PROPERTY_RENTED);
	FireQuestLevelEvent(playerid, QUEST_EVT_COMMERCIAL_SHARE, GetPlayerCommercialShare(playerid));

	GivePlayerMoney(playerid, -gProperties[arrayid][Cost]);
	SendClientMessageLocalized(playerid, I18N_REAL_RENTED_SUCCESSFULLY);

	// Send message to ex-tenant if online
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i) || !gPlayers[i][IsLogged])
		{
			continue;
		}

		if (gPlayers[i][OrmID] == exTenant)
		{
			return SendClientMessageLocalized(i, I18N_REAL_RENT_OUTBOUGHT);
		}
	}

	return 1;
}

stock BuyPlayerProperty(playerid, propertyID)
{
	new
		arrayID,
		freeSlot = -1;

	arrayID = GetPropertyArrayIDfromID(propertyID);

	// Check if there is a free slot for such player
	for (new i = 0; i < MAX_PLAYER_PROPERTIES; i++)
	{
		if (!gPlayers[playerid][Properties][i])
		{
			freeSlot = i;
			break;
		}
	}

	//
	//  Validations
	//

	if (arrayID == INVALID_PROPERTY_ID || !propertyID)
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_INVALID_CODE);
	}

	if (freeSlot < 0)
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_NO_FREE_SLOT);
	}

	if (gProperties[arrayID][Occupied])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_ALREADY_OCCUPIED);
	}

	if (GetPlayerMoney(playerid) < gProperties[arrayID][Cost])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_NO_MONEY);
	}

	// Check the location before touching anything, a bail-out would leave a half-bought property.
	for (new i = 0; i < MAX_PROPERTY_PICKUPS; i++)
	{
		if (gPropertyCoords[arrayID][i][PickupType] != OFFER_POINT)
		{
			continue;
		}

		if (!IsPlayerInSphere(playerid, gPropertyCoords[arrayID][i][Primary][CoordX], gPropertyCoords[arrayID][i][Primary][CoordY], gPropertyCoords[arrayID][i][Primary][CoordZ], 15.0))
		{
			return SendClientMessageLocalized(playerid, I18N_REAL_SELL_PICKUP_MISLOC);
		}
	}

	//
	//  Ok, proceed with the transaction
	//

	gProperties[arrayID][UserID] = gPlayers[playerid][OrmID];

	for (new i = 0; i < MAX_PROPERTY_PICKUPS; i++)
	{
		if (gPropertyCoords[arrayID][i][PickupType] == OFFER_POINT)
		{
			DestroyPickup(gPropertyCoords[arrayID][i][Pickup]);
			gPropertyCoords[arrayID][i][Pickup] = 0;
			gPropertyCoords[arrayID][i][Pickup] = EnsurePickupCreated(PICKUP_HOUSE_RED, 1, gPropertyCoords[arrayID][i][Primary][CoordX], gPropertyCoords[arrayID][i][Primary][CoordY], gPropertyCoords[arrayID][i][Primary][CoordZ]);

			new
				playerName[MAX_PLAYER_NAME];
			GetOwnerName(gProperties[arrayID][UserID], playerName);

			if (strcmp(playerName, ""))
			{
				gPropertyCoords[arrayID][i][Text] = Create3DTextLabel("%s\n\n%s owns this property", COLOR_ORANGE, gPropertyCoords[arrayID][i][Primary][CoordX], gPropertyCoords[arrayID][i][Primary][CoordY], gPropertyCoords[arrayID][i][Primary][CoordZ], 15.0, -1, false, gProperties[arrayID][Label], playerName);
			}
		}

		if (gPropertyCoords[arrayID][i][PickupType] == ENTRANCE_POINT)
		{
			gPropertyCoords[arrayID][i][Pickup] = EnsurePickupCreated(PICKUP_ARROW, 1, gPropertyCoords[arrayID][i][Primary][CoordX], gPropertyCoords[arrayID][i][Primary][CoordY], gPropertyCoords[arrayID][i][Primary][CoordZ]);
		}
	}

	gProperties[arrayID][Occupied] = true;
	gPlayers[playerid][Properties][freeSlot] = propertyID;
	gProperties[arrayID][UserID] = gPlayers[playerid][OrmID];
	MarkPropertyDirty(arrayID);

	GivePlayerMoney(playerid, -gProperties[arrayID][Cost]);

	FireQuestEvent(playerid, QUEST_EVT_PROPERTY_BOUGHT);

	// Play property bought theme sound
	//PlayerPlaySound(playerid, 182, 0.0, 0.0, 0.0);
	SaveRealEstateData();

	RedrawRealZonesForAll();
	AddMapicons(playerid);

	return SendClientMessageLocalized(playerid, I18N_REAL_PROPERTY_ACQ);
}

stock SellPlayerProperty(playerid, propertyID)
{
	new
		arrayID;

	arrayID = GetPropertyArrayIDfromID(propertyID);

	if (arrayID == INVALID_PROPERTY_ID || !propertyID)
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_INVALID_CODE);
	}

	if (!gProperties[arrayID][Occupied])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_SELL_NOT_OCCUPIED);
	}

	if (!IsPlayerOwner(playerid, propertyID))
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_SELL_NOT_OWNED);
	}

	// Check the location before anything is torn down, the entrance pickup may come first.
	for (new i = 0; i < MAX_PROPERTY_PICKUPS; i++)
	{
		if (gPropertyCoords[arrayID][i][PickupType] != OFFER_POINT)
		{
			continue;
		}

		if (!IsPlayerInSphere(playerid, gPropertyCoords[arrayID][i][Primary][CoordX], gPropertyCoords[arrayID][i][Primary][CoordY], gPropertyCoords[arrayID][i][Primary][CoordZ], 15.0))
		{
			return SendClientMessageLocalized(playerid, I18N_REAL_SELL_PICKUP_MISLOC);
		}
	}

	//
	//  Ok, sell the property.
	//

	for (new i = 0; i < MAX_PROPERTY_PICKUPS; i++)
	{
		if (gPropertyCoords[arrayID][i][PickupType] == ENTRANCE_POINT)
		{
			DestroyPickup(gPropertyCoords[arrayID][i][Pickup]);

			// A stale ID would make CheckRealEstatePickup match whatever pickup reuses it.
			gPropertyCoords[arrayID][i][Pickup] = 0;
		}

		if (gPropertyCoords[arrayID][i][PickupType] == OFFER_POINT)
		{
			DestroyPickup(gPropertyCoords[arrayID][i][Pickup]);
			Delete3DTextLabel(gPropertyCoords[arrayID][i][Text]);

			gPropertyCoords[arrayID][i][Pickup] = EnsurePickupCreated(PICKUP_HOUSE_GREEN, 1, gPropertyCoords[arrayID][i][Primary][CoordX], gPropertyCoords[arrayID][i][Primary][CoordY], gPropertyCoords[arrayID][i][Primary][CoordZ]);
		}
	}

	// Free the slot only once the sale can no longer bail out, otherwise the player keeps
	// the property and gets a free slot on top of it.
	if (gPlayers[playerid][SpawnPoint] == propertyID)
	{
		gPlayers[playerid][SpawnPoint] = 0;
	}

	for (new j = 0; j < MAX_PLAYER_PROPERTIES; j++)
	{
		if (gPlayers[playerid][Properties][j] == propertyID)
		{
			gPlayers[playerid][Properties][j] = 0;
			break;
		}
	}

	gProperties[arrayID][Occupied] = false;
	gProperties[arrayID][UserID] = 0;
	MarkPropertyDirty(arrayID);

	/*DestroyPickup(gProperties[arrayID][Pickups][PICKUP_TYPE_OFFER]);
	  gProperties[arrayID][Pickups][PICKUP_TYPE_OFFER] = 0;

	  DestroyPickup(gProperties[arrayID][Pickups][PICKUP_TYPE_ENTRANCE]);
	  gProperties[arrayID][Pickups][PICKUP_TYPE_ENTRANCE] = 0;*/

	/*gProperties[arrayID][Pickups][PICKUP_TYPE_OFFER] = EnsurePickupCreated(1273, 1, Float:gProperties[arrayID][LocationOffer][CoordX], Float:gProperties[arrayID][LocationOffer][CoordY], Float:gProperties[arrayID][LocationOffer][CoordZ]);*/

	GivePlayerMoney(playerid, floatround(float(gProperties[arrayID][Cost]) * 0.9));
	SaveRealEstateData();

	// Zones are read back from the DB, so only redraw once the sale is saved.
	RedrawRealZonesForAll();
	AddMapicons(playerid);

	return SendClientMessageLocalized(playerid, I18N_REAL_SELL_SUCCESS);
}

stock UpdatePropertyVehiclePaintjob(playerid, vehicleid, paintjobid)
{
	if (!IsPlayerInAnyVehicle(playerid))
	{
		return 0;
	}

	new
		arrayID,
		bool: modelMatch = false;

	for (new i = 0; i < MAX_PLAYER_PROPERTIES; i++)
	{
		arrayID = GetPropertyArrayIDfromID(gPlayers[playerid][Properties][i]);

		if (arrayID == -1)
		{
			continue;
		}

		if (GetVehicleModel(vehicleid) == gProperties[arrayID][Vehicle][Model] && vehicleid == gProperties[arrayID][Vehicle][ID])
		{
			modelMatch = true;
			break;
		}
	}

	if (!modelMatch)
	{
		return 0;
	}

	gProperties[arrayID][Vehicle][Paintjob] = paintjobid;
	MarkPropertyDirty(arrayID);

	SendClientMessageLocalized(playerid, I18N_REAL_PAINTJOB_ASSIGNED);

	return 1;
}

stock UpdatePropertyVehicle(playerid)
{
	if (!IsPlayerInAnyVehicle(playerid))
	{
		return 0;
	}

	new
		arrayID,
		bool: modelMatch = false, vehicleID;

	vehicleID = GetPlayerVehicleID(playerid);

	for (new i = 0; i < MAX_PLAYER_PROPERTIES; i++)
	{
		new
			propertyID = gPlayers[playerid][Properties][i];

		if (!propertyID)
		{
			continue;
		}

		arrayID = GetPropertyArrayIDfromID(propertyID);

		if (arrayID == -1)
		{
			continue;
		}

		if (GetVehicleModel(vehicleID) == gProperties[arrayID][Vehicle][Model] && vehicleID == gProperties[arrayID][Vehicle][ID])
		{
			modelMatch = true;
			break;
		}
	}

	if (!modelMatch)
	{
		return 0;
	}

	new
		colour1,
		colour2,
		paintjobid;

	GetVehicleColours(vehicleID, colour1, colour2);
	paintjobid = GetVehiclePaintjob(vehicleID);

	gProperties[arrayID][Vehicle][Colours][0] = colour1;
	gProperties[arrayID][Vehicle][Colours][1] = colour2;
	gProperties[arrayID][Vehicle][Paintjob] = paintjobid;

	for (new i = 0; i < 16; i++)
	{
		gProperties[arrayID][Vehicle][Components][i] = CARMODTYPE: GetVehicleComponentInSlot(vehicleID, CARMODTYPE: i);
	}

	MarkPropertyDirty(arrayID);

	SendClientMessageLocalized(playerid, I18N_REAL_VEHMOD_SAVED);

	return 1;
}

//
//
//

stock EditProperty(playerid)
{
	new
		propertyid = gPropertyEdit[playerid][ID];

	if (!propertyid || propertyid < 10101)
	{
		SendClientMessageLocalized(playerid, I18N_REAL_INVALID_CODE);
		return 0;
	}

	new
		arrayid = GetPropertyArrayIDfromID(propertyid),
		bool: existingRecord = false;

	if (arrayid >= 0)
	{
		//gProperties[arrayid] = gPropertyEdit[playerid];
		existingRecord = true;
	}

	new propertyPoolSize = 0;

	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		if (gProperties[i][ID])
		{
			propertyPoolSize++;
		}
	}

	if (propertyPoolSize == MAX_PROPERTIES)
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_PROPERTY_LIMIT_REACHED);
	}

	new
		query[2048];

	format(query, sizeof(query), "INSERT INTO properties (id, type, user_id, name, cost, occupied, custom_interior, locked_until_timestamp) VALUES (%d, %d, %d, '%q', %d, %d, %d, %d) ON CONFLICT(id) DO UPDATE SET user_id = excluded.user_id, name = excluded.name, cost = excluded.cost, occupied = excluded.occupied, custom_interior = excluded.custom_interior, locked_until_timestamp = excluded.locked_until_timestamp",
		gPropertyEdit[playerid][ID],
		_: gPropertyEdit[playerid][Type],
		gPropertyEdit[playerid][UserID],
		gPropertyEdit[playerid][Label],
		gPropertyEdit[playerid][Cost],
		gPropertyEdit[playerid][Occupied],
		gPropertyEdit[playerid][CustomInterior],
		gPropertyEdit[playerid][LockedUntilTime]
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
		printf("Database error: cannot write property data (ID: %d)!", propertyid);
		print(query);

		return 0;
	}

	DB_FreeResultSet(result);

	if (!existingRecord && gPropertyEdit[playerid][CoordsSpawn][CoordX] != 0.0 && gPropertyEdit[playerid][CoordsSpawn][CoordY] != 0.0)
	{
		format(query, sizeof(query), "INSERT INTO property_coords (property_id, type, primary_x, primary_y, primary_z, primary_rot) VALUES (%d, %d, %.2f, %.2f, %.2f, %.2f)",
			gPropertyEdit[playerid][ID],
			_: SPAWN_POINT,
			gPropertyEdit[playerid][CoordsSpawn][CoordX],
			gPropertyEdit[playerid][CoordsSpawn][CoordY],
			gPropertyEdit[playerid][CoordsSpawn][CoordZ],
			0.0
		);

		result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
			printf("Database error: cannot write property data: new spawn point (ID: %d)!", gPropertyEdit[playerid][ID]);
			print(query);

			return 0;
		}

		DB_FreeResultSet(result);
	}

	if (!existingRecord && gPropertyEdit[playerid][CoordsEntrance][CoordX] != 0.0 && gPropertyEdit[playerid][CoordsEntrance][CoordY] != 0.0)
	{
		format(query, sizeof(query), "INSERT INTO property_coords (property_id, type, primary_x, primary_y, primary_z, primary_rot) VALUES (%d, %d, %.2f, %.2f, %.2f, %.2f)",
			gPropertyEdit[playerid][ID],
			_: ENTRANCE_POINT,
			gPropertyEdit[playerid][CoordsEntrance][CoordX],
			gPropertyEdit[playerid][CoordsEntrance][CoordY],
			gPropertyEdit[playerid][CoordsEntrance][CoordZ],
			0.0
		);

		result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
			printf("Database error: cannot write property data: new entrance point (ID: %d)!", gPropertyEdit[playerid][ID]);
			print(query);

			return 0;
		}

		DB_FreeResultSet(result);
	}

	if (!existingRecord && gPropertyEdit[playerid][CoordsOffer][CoordX] != 0.0 && gPropertyEdit[playerid][CoordsOffer][CoordY] != 0.0)
	{
		format(query, sizeof(query), "INSERT INTO property_coords (property_id, type, primary_x, primary_y, primary_z, primary_rot) VALUES (%d, %d, %.2f, %.2f, %.2f, %.2f)",
			gPropertyEdit[playerid][ID],
			_: OFFER_POINT,
			gPropertyEdit[playerid][CoordsOffer][CoordX],
			gPropertyEdit[playerid][CoordsOffer][CoordY],
			gPropertyEdit[playerid][CoordsOffer][CoordZ],
			0.0
		);

		result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
			printf("Database error: cannot write property data: new offer point (ID: %d)!", gPropertyEdit[playerid][ID]);
			print(query);

			return 0;
		}

		DB_FreeResultSet(result);
	}

	if (!existingRecord && gPropertyEdit[playerid][CoordsMoney][CoordX] != 0.0 && gPropertyEdit[playerid][CoordsMoney][CoordY] != 0.0)
	{
		format(query, sizeof(query), "INSERT INTO property_coords (property_id, type, primary_x, primary_y, primary_z, primary_rot) VALUES (%d, %d, %.2f, %.2f, %.2f, %.2f)",
			gPropertyEdit[playerid][ID],
			_: MONEY_POINT,
			gPropertyEdit[playerid][CoordsMoney][CoordX],
			gPropertyEdit[playerid][CoordsMoney][CoordY],
			gPropertyEdit[playerid][CoordsMoney][CoordZ],
			0.0
		);

		result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
			printf("Database error: cannot write property data: new money point (ID: %d)!", gPropertyEdit[playerid][ID]);
			print(query);

			return 0;
		}

		DB_FreeResultSet(result);
	}

	if (!existingRecord && gPropertyEdit[playerid][CustomInterior] && gPropertyEdit[playerid][CoordsShirt][CoordX] != 0.0 && gPropertyEdit[playerid][CoordsShirt][CoordY] != 0.0)
	{
		format(query, sizeof(query), "INSERT INTO property_coords (property_id, type, primary_x, primary_y, primary_z, primary_rot) VALUES (%d, %d, %.2f, %.2f, %.2f, %.2f)",
			gPropertyEdit[playerid][ID],
			_: SHIRT_POINT,
			gPropertyEdit[playerid][CoordsShirt][CoordX],
			gPropertyEdit[playerid][CoordsShirt][CoordY],
			gPropertyEdit[playerid][CoordsShirt][CoordZ],
			0.0
		);

		result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
			printf("Database error: cannot write property data: new shirt point (ID: %d)!", gPropertyEdit[playerid][ID]);
			print(query);

			return 0;
		}

		DB_FreeResultSet(result);
	}

	if (!existingRecord && gPropertyEdit[playerid][CoordsVehicle][CoordX] != 0.0 && gPropertyEdit[playerid][CoordsVehicle][CoordY] != 0.0)
	{
		format(query, sizeof(query), "INSERT INTO property_coords (property_id, type, primary_x, primary_y, primary_z, primary_rot) VALUES (%d, %d, %.2f, %.2f, %.2f, %.2f)",
			gPropertyEdit[playerid][ID],
			_: VEHICLE_POINT,
			gPropertyEdit[playerid][CoordsVehicle][CoordX],
			gPropertyEdit[playerid][CoordsVehicle][CoordY],
			gPropertyEdit[playerid][CoordsVehicle][CoordZ],
			gPropertyEdit[playerid][CoordsVehicle][CoordR]
		);

		result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
			printf("Database error: cannot write property data: new vehicle point (ID: %d)!", gPropertyEdit[playerid][ID]);
			print(query);

			return 0;
		}

		DB_FreeResultSet(result);
	}

	//
	//  Save and spawn property in memory
	//

	// Update the server memory
	if (existingRecord)
	{
		gProperties[arrayid] = gPropertyEdit[playerid];
	}
	else
	{
		gProperties[propertyPoolSize] = gPropertyEdit[playerid];
	}

	SpawnProperty( GetPropertyArrayIDfromID( gPropertyEdit[playerid][ID] ) );
	MarkPropertyDirty( GetPropertyArrayIDfromID( gPropertyEdit[playerid][ID] ) );

	gPropertyEdit[playerid] = gNullProperty;
	gPlayers[playerid][EditingMode] = false;

	return SendClientMessageLocalized(playerid, I18N_REAL_PROPERTY_SAVED);
}

stock CheckRealEstatePickup(playerid, pickupid)
{
	new
		stringToPrint[512];

	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		for (new j = 0; j < MAX_PROPERTY_PICKUPS; j++)
		{
			// Continue on zero/invalid pickup ID
			if (!gPropertyCoords[i][j][Pickup])
			{
				continue;
			}

			if (pickupid != gPropertyCoords[i][j][Pickup])
			{
				continue;
			}

			switch (gPropertyCoords[i][j][PickupType])
			{
				case INFO_POINT:
				{
					//
					return 1;
				}
				case HEALTH_POINT:
				{
					SetPlayerHealth(playerid, 100.0);
					SetPlayerArmour(playerid, 100.0);

					return SendClientMessageLocalized(playerid, I18N_PLAYER_HP_SET);
				}
				case DRUGZ_POINT:
				{
					if (GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
					{
						break;
					}

					return ShowPlayerDrugzDialog(playerid);
				}
				case SHIRT_POINT:
				{
					if (GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
					{
						break;
					}

					return ShowPropertySkinMainDialog(playerid, gProperties[i][ID]);
				}
				case BLACK_MARKET_POINT:
				{
					if (GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
					{
						break;
					}

					return ShowBlackMarketMainDialog(playerid);
				}
				case EXIT_POINT:
				{
					gPlayers[playerid][InsideProperty] = false;

					// Make the player exit the property interior, which is then destroyed
					SetPlayerPos(playerid, gPropertyCoords[i][j][Secondary][CoordX], gPropertyCoords[i][j][Secondary][CoordY], gPropertyCoords[i][j][Secondary][CoordZ]);

					if (!gProperties[i][CustomInterior])
					{
						DestroyPropertyInterior(playerid);
					}

					return 1;
				}
				case ENTRANCE_POINT:
				{
					if (!IsPlayerOwnerOfArrayID(playerid, i))
					{
						return SendClientMessageLocalized(playerid, I18N_REAL_PRIVATE_PROPERTY_ENTRANCE_BLOCK);
					}

					// Spawn the room.
					if (!gProperties[i][CustomInterior])
					{
						SpawnPropertyInterior(playerid, i);
					}
					else
					{
						gPlayers[playerid][InsideProperty] = true;
						gPlayerInteriors[playerid][PropertyArrayID] = i;
						SetPlayerPos(playerid, gPropertyCoords[i][j][Secondary][CoordX], gPropertyCoords[i][j][Secondary][CoordY], gPropertyCoords[i][j][Secondary][CoordZ]);
					}

					return 1;
				}
				case OFFER_POINT:
				{
					if (GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
					{
						return 0;
					}

					switch (gProperties[i][Type])
					{
						case PROPERTY_TYPE_PERSONAL:
						{
							if (!gProperties[i][Occupied])
							{
								GetLocalizedString(playerid, I18N_REAL_PROPERTY_FOR_SELL_FMT, stringToPrint, sizeof(stringToPrint));
								format(stringToPrint, sizeof(stringToPrint), stringToPrint,
									gProperties[i][Label],
									gProperties[i][Cost],
									float(gProperties[i][Cost]) / 1000000,
									gProperties[i][ID]
								);
								return ShowPlayerDialog(playerid, DIALOG_PROPERTY_BUY, DIALOG_STYLE_INPUT, "Real Estate", stringToPrint, "Buy", "Cancel");
							}

							if (!IsPlayerOwnerOfArrayID(playerid, i))
							{
								return SendClientMessageLocalized(playerid, I18N_REAL_PROPERTY_ALREADY_SOLD);
							}

							GetLocalizedString(playerid, I18N_REAL_PROPERTY_FOR_SELL_OWNED_FMT, stringToPrint, sizeof(stringToPrint));
							format(stringToPrint, sizeof(stringToPrint), stringToPrint,
								gProperties[i][Label],
								gProperties[i][Cost],
								float(gProperties[i][Cost]) / 1000000,
								gProperties[i][ID]
							);

							return ShowPlayerDialog(playerid, DIALOG_PROPERTY_SELL, DIALOG_STYLE_INPUT, "Real Estate", stringToPrint, "Sell", "Cancel");
						}
						case PROPERTY_TYPE_COMMERCIAL:
						{
							if (!gProperties[i][Occupied])
							{
								GetLocalizedString(playerid, I18N_REAL_PROPERTY_FOR_RENT_FMT, stringToPrint, sizeof(stringToPrint));
								format(stringToPrint, sizeof(stringToPrint), stringToPrint,
									gProperties[i][Label],
									gProperties[i][Cost],
									float(gProperties[i][Cost]) / 1000000,
									gProperties[i][ID]
								);

								return ShowPlayerDialog(playerid, DIALOG_PROPERTY_RENT, DIALOG_STYLE_INPUT, "Real Estate (Commercial)", stringToPrint, "Rent", "Cancel");
							}

							if (IsPlayerOwnerOfArrayID(playerid, i))
							{
								return SendClientMessageLocalized(playerid, I18N_REAL_ALREADY_RENTED_BY_PLAYER);
							}

							if (gProperties[i][LockedUntilTime] > gettime())
							{
								return SendClientMessageLocalized(playerid, I18N_REAL_STILL_LOCKED);
							}

							new
								playerName[MAX_PLAYER_NAME];
							GetOwnerName(gProperties[i][UserID], playerName);

							GetLocalizedString(playerid, I18N_REAL_PROPERTY_FOR_RENT_OWNED_FMT, stringToPrint, sizeof(stringToPrint));
							format(stringToPrint, sizeof(stringToPrint), stringToPrint,
								gProperties[i][Label],
								playerName,
								gProperties[i][Cost],
								float(gProperties[i][Cost]) / 1000000,
								gProperties[i][ID]
							);

							return ShowPlayerDialog(playerid, DIALOG_PROPERTY_RENT, DIALOG_STYLE_INPUT, "Real Estate (Commercial)", stringToPrint, "Rent", "Cancel");
						}
						default:
						{}
					}

				}
			}
		}
	}

	for (new i = 0; i < SPAWN_PICKUP_COUNT; i++)
	{
		if (pickupid != gPlayerInteriors[playerid][Pickups][i])
		{
			continue;
		}

		switch (i)
		{
			case PICKUP_TYPE_SHIRT:
			{
				if (GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
				{
					break;
				}

				return ShowPropertySkinMainDialog(playerid, gProperties[ gPlayerInteriors[playerid][PropertyArrayID] ][ID]);
			}
			case PICKUP_TYPE_HEALTH:
			{
				SetPlayerHealth(playerid, 100.0);
				SetPlayerArmour(playerid, 100.0);

				return SendClientMessageLocalized(playerid, I18N_PLAYER_HP_SET);
			}
			case PICKUP_TYPE_PILLS:
			{
				if (GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
				{
					break;
				}

				return ShowPlayerDrugzDialog(playerid);
			}
			case PICKUP_TYPE_EXIT:
			{
				new
					query[256];

				format(query, sizeof(query), "SELECT primary_x,primary_y,primary_z FROM property_coords WHERE property_id = %d AND type = 1",
					gProperties[ gPlayerInteriors[playerid][PropertyArrayID] ][ID]
				);

				new
					DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
				if (!result)
				{
					printf("Database error: cannot fetch spawn point (property ID: %d)!", gProperties[ gPlayerInteriors[playerid][PropertyArrayID] ]);
					print(query);

					return 0;
				}

				new
					Float: pX = DB_GetFieldFloatByName(result, "primary_x"),
					Float: pY = DB_GetFieldFloatByName(result, "primary_y"),
					Float: pZ = DB_GetFieldFloatByName(result, "primary_z");

				DB_FreeResultSet(result);

				SetPlayerPos(playerid, pX, pY, pZ);

				DestroyPropertyInterior(playerid);
				gPlayers[playerid][InsideProperty] = false;

				return 1;
			}
			case PICKUP_TYPE_INFO:
			{
				return 1;
			}
		}
	}

	return 0;
}

stock RespawnPropertyVehicle(playerid, propertyid)
{
	if (!IsPlayerOwner(playerid, propertyid))
	{
		return 0;
	}

	new
		arrayid = GetPropertyArrayIDfromID(propertyid),
		vehicleid = gProperties[arrayid][Vehicle][ID];

	if (vehicleid)
	{
		SetVehicleToRespawn(vehicleid);

		// Lock the vehicle for everyone
		SetVehicleParamsEx(vehicleid, false, false, false, true, false, false, false);

		SendClientMessageLocalized(playerid, I18N_REAL_ATTACHED_VEHICLE_RESPAWN_SET);
	}

	return 1;
}

stock AttachVehicleToProperty(playerid, propertyid)
{
	if (!IsPlayerOwner(playerid, propertyid))
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_NOT_OWNED_BY_PLAYER);
	}

	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		if (gProperties[i][ID] != propertyid || !gProperties[i][Occupied])
		{
			continue;
		}

		if (!IsPlayerInAnyVehicle(playerid) || GetPlayerState(playerid) != PLAYER_STATE_DRIVER)
		{
			return SendClientMessageLocalized(playerid, I18N_REAL_NOT_DRIVING_VEHICLE);
		}

		new
			vehicleId = GetPlayerVehicleID(playerid),
			modelId = GetVehicleModel(vehicleId);

		if (gProperties[i][Vehicle][Model] == modelId)
		{
			return SendClientMessageLocalized(playerid, I18N_REAL_VEHICLE_MODEL_ALREADY_ATTACHED);
		}

		new
			vehiclePickupID = 0,
			pickupFound = false;

		for (new j = 0; j < MAX_PROPERTY_PICKUPS; j++)
		{
			if (gPropertyCoords[i][j][PickupType] != VEHICLE_POINT)
			{
				continue;
			}

			vehiclePickupID = j;
			pickupFound = true;
		}

		if (!pickupFound)
		{
			return SendClientMessageLocalized(playerid, I18N_REAL_NO_VEHICLE_SLOT);
		}

		gProperties[i][Vehicle][Model] = modelId;

		new
			colour1,
			colour2,
			paintjob;

		GetVehicleColours(vehicleId, colour1, colour2);
		paintjob = GetVehiclePaintjob(vehicleId);

		gProperties[i][Vehicle][Colours][0] = colour1;
		gProperties[i][Vehicle][Colours][1] = colour2;

		for (new j = 0; j < 16; j++)
		{
			gProperties[i][Vehicle][Components][j] = CARMODTYPE: GetVehicleComponentInSlot(vehicleId, CARMODTYPE: j);
		}

		MarkPropertyDirty(i);

		if (gProperties[i][Vehicle][ID])
		{
			DestroyVehicle(gProperties[i][Vehicle][ID]);
		}

		new
			Float: pX,
			Float: pY,
			Float: pZ,
			Float: pR;

		pX = gPropertyCoords[i][vehiclePickupID][Primary][CoordX],
			pY = gPropertyCoords[i][vehiclePickupID][Primary][CoordY],
			pZ = gPropertyCoords[i][vehiclePickupID][Primary][CoordZ],
			pR = gPropertyCoords[i][vehiclePickupID][Primary][CoordR];


		gProperties[i][Vehicle][ID] = CreateVehicle(modelId, pX, pY, pZ, pR, colour1, colour2, -1);
		ChangeVehiclePaintjob(gProperties[i][Vehicle][ID], paintjob);

		for (new j = 0; j < 16; j++)
		{
			if (gProperties[i][Vehicle][Components][j])
			{
				AddVehicleComponent(gProperties[i][Vehicle][ID], _: gProperties[i][Vehicle][Components][j]);
			}
		}

		return SendClientMessageLocalized(playerid, I18N_REAL_VEHICLE_ATTACHED_SUCCESSFULLY);
	}

	return 1;
}

stock SetSpawnPointAtProperty(playerid, propertyid)
{
	if (!IsPlayerOwner(playerid, propertyid))
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_NOT_OWNED_BY_PLAYER);
	}

	for (new i = 0; i < sizeof(gProperties); i++)
	{
		if (gProperties[i][ID] != propertyid || !gProperties[i][Occupied])
		{
			continue;
		}

		gPlayers[playerid][SpawnPoint] = propertyid;

		SendClientMessageLocalized(playerid, I18N_REAL_SPAWN_POINT_CHANGED);
		break;
	}

	return 1;
}

stock SavePropertySkin(playerid)
{
	if (!gPlayers[playerid][InsideProperty])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_PLAYER_NOT_INSIDE);
	}

	if (!IsPlayerOwnerOfArrayID(playerid, gPlayerInteriors[playerid][PropertyArrayID]))
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_NOT_OWNED_BY_PLAYER);
	}

	new
		arrayid = gPlayerInteriors[playerid][PropertyArrayID],
		freeSlot = -1,
		skin_model = GetPlayerSkin(playerid);

	for (new i = 0; i < MAX_PROPERTY_SKINS; i++)
	{
		if (gProperties[arrayid][Skins][i] == skin_model)
		{
			return SendClientMessageLocalized(playerid, I18N_REAL_SKIN_ALREADY_SAVED);
		}

		if (gProperties[arrayid][Skins][i])
		{
			continue;
		}

		freeSlot = i;
		break;
	}

	if (freeSlot == -1)
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_SKIN_NO_FREE_SLOT);
	}

	new
		query[256];
	format(query, sizeof(query), "INSERT INTO property_skins (property_id, skin_id) VALUES (%d, %d)",
		gProperties[arrayid][ID],
		skin_model
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		printf("Database error: cannot save new property skin (property_id: %d)!", gProperties[arrayid][ID]);
		return 0;
	}

	DB_FreeResultSet(result);

	gProperties[arrayid][Skins][freeSlot] = skin_model;
	return SendClientMessageLocalized(playerid, I18N_REAL_SKIN_SAVED);
}

stock SelectPropertySkin(playerid, skinid)
{
	if (!gPlayers[playerid][InsideProperty])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_PLAYER_NOT_INSIDE);
	}

	new
		arrayid = gPlayerInteriors[playerid][PropertyArrayID];

	if (!IsPlayerOwnerOfArrayID(playerid, arrayid))
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_NOT_OWNED_BY_PLAYER);
	}

	if (!gProperties[arrayid][Skins][skinid])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_SKIN_FREE_SLOT);
	}

	SetPlayerSkinEx(playerid, gProperties[arrayid][Skins][skinid]);

	return SendClientMessageLocalized(playerid, I18N_REAL_SKIN_SET);
}

stock DeletePropertySkin(playerid, skinid)
{
	if (!gPlayers[playerid][InsideProperty])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_PLAYER_NOT_INSIDE);
	}

	new
		arrayid = gPlayerInteriors[playerid][PropertyArrayID];

	if (!IsPlayerOwnerOfArrayID(playerid, arrayid))
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_NOT_OWNED_BY_PLAYER);
	}

	if (!gProperties[arrayid][Skins][skinid])
	{
		return SendClientMessageLocalized(playerid, I18N_REAL_SKIN_FREE_SLOT);
	}

	new
		query[256];
	format(query, sizeof(query), "DELETE FROM property_skins WHERE property_id = %d AND skin_id = %d",
		gProperties[arrayid][ID],
		gProperties[arrayid][Skins][skinid]
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		SendClientMessageLocalized(playerid, I18N_REAL_DATABASE_ERROR);
		printf("Database error: cannot write property data)!");
		print(query);

		return 0;
	}

	DB_FreeResultSet(result);

	gProperties[arrayid][Skins][skinid] = 0;
	return SendClientMessageLocalized(playerid, I18N_REAL_SKIN_DELETED);
}

//
//
//

stock ShowPropertyEditDialogMain(playerid)
{
	new
		propertyid = gPropertyEdit[playerid][ID],
		stringToPrint[256],
		title[32];

	format(title, sizeof(title), "Edit property ID: %d", propertyid);
	format(stringToPrint, sizeof(stringToPrint), "%s%s%s%s%s%s%s%s%s%s%s%s",
		"Name\n",
		"Type\n",
		"Cost in dollars\n",
		"Spawn point coords\n",
		"Entrance pickup coords\n",
		"Offer pickup coords\n",
		"Money pickup coords\n",
		"Shirt pickup coords\n",
		"Vehicle coords\n",
		"Toggle Occupied state\n",
		"Toggle Custom interior state\n",
		"Save property"
	);

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_EDIT_MAIN, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
}

stock ShowPropertyEditDialogName(playerid)
{
	new
		propertyid = gPropertyEdit[playerid][ID],
		title[32];

	format(title, sizeof(title), "Edit property ID: %d", propertyid);

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_EDIT_NAME, DIALOG_STYLE_INPUT, title, "Enter a new property name:", "Enter", "Cancel");
}

stock ShowPropertyEditDialogType(playerid)
{
	new
		propertyid = gPropertyEdit[playerid][ID],
		stringToPrint[128],
		title[32];

	format(stringToPrint, sizeof(stringToPrint), "%s%s",
		"Personal Property\n",
		"Commercial Property"
	);

	format(title, sizeof(title), "Edit property ID: %d", propertyid);

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_EDIT_TYPE, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
}

stock ShowPropertyEditDialogCost(playerid)
{
	new
		propertyid = gPropertyEdit[playerid][ID],
		title[32];

	format(title, sizeof(title), "Edit property ID: %d", propertyid);

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_EDIT_COST, DIALOG_STYLE_INPUT, title, "Enter a new property cost in dollars:", "Enter", "Cancel");
}

stock ShowPlayerDrugzDialog(playerid)
{
	new
		stringToPrint[512] = "Substance/stuff\tIn pockets\tAt home";

	for (new i = 0; i < MAX_DRUG_TYPES; i++)
	{
		new
			partial[64],
			propertyID = gPlayerInteriors[playerid][PropertyArrayID];

		format(partial, sizeof(partial), "\n%s\t%d\t%d", gDrugz[i][DrugName], gPlayers[playerid][Drugs][i], gProperties[propertyID][Drugs][i]);
		strcat(stringToPrint, partial, sizeof(stringToPrint));
	}

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_DRUGZ, DIALOG_STYLE_TABLIST_HEADERS, "Drugz", stringToPrint, "Transfer", "Cancel");
}

stock ShowPropertyOptionsDialog(playerid)
{
	new
		propertyName[64],
		arrayID = GetPropertyArrayIDfromID(gPlayers[playerid][PropertyOwnedID]);

	// A property that is not loaded has no options (and gProperties[-1] would
	// abort the dialog's callback).
	if (arrayID == INVALID_PROPERTY_ID)
	{
		return 0;
	}

	format(propertyName, sizeof(propertyName), "%s", gProperties[arrayID][Label]);

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_OPTIONS, DIALOG_STYLE_LIST, propertyName, "Set spawn point\nAttach new vehicle\nRespawn attached vehicle\nSell property", "Select", "Cancel");
}

stock ShowPropertyEditorListPerDialog(playerid)
{
	new
		stringToPrint[3048] = "Property Name\tID";

	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		if (!gProperties[i][ID] || gProperties[i][Type] != PROPERTY_TYPE_PERSONAL)
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d",
			stringToPrint,
			gProperties[i][Label],
			gProperties[i][ID]
		);
	}

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_EDITOR_LIST_PER, DIALOG_STYLE_TABLIST_HEADERS, "Property Editor", stringToPrint, "Edit", "Cancel");
}

stock ShowPropertyEditorListComDialog(playerid)
{
	new
		stringToPrint[3048] = "Property Name\tID";

	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		if (!gProperties[i][ID] || gProperties[i][Type] != PROPERTY_TYPE_COMMERCIAL)
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d",
			stringToPrint,
			gProperties[i][Label],
			gProperties[i][ID]
		);
	}

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_EDITOR_LIST_COM, DIALOG_STYLE_TABLIST_HEADERS, "Property Editor", stringToPrint, "Edit", "Cancel");
}

stock ShowPropertySkinMainDialog(playerid, propertyid)
{
	new
		stringToPrint[256],
		title[128];

	format(stringToPrint, sizeof(stringToPrint), "%s%s%s",
		"Save new skin\n",
		"Select saved skin\n",
		"Delete saved skin"
	);

	format(title, sizeof(title), "Property Skins for '%s'",
		gProperties[ GetPropertyArrayIDfromID(propertyid) ][Label]
	);

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_SKIN_MAIN, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
}

stock ShowPropertySkinListDialog(playerid)
{
	new
		stringToPrint[256] = "ID\tSkin Model";

	if (!gPlayers[playerid][InsideProperty])
	{
		return 1;
	}

	for (new i = 0; i < MAX_PROPERTY_SKINS; i++)
	{
		if (!gProperties[ gPlayerInteriors[playerid][PropertyArrayID] ][Skins][i])
		{
			format(stringToPrint, sizeof(stringToPrint), "%s\n%d\t---free slot---",
				stringToPrint,
				i
			);
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n%d\t%d",
			stringToPrint,
			i,
			gProperties[ gPlayerInteriors[playerid][PropertyArrayID] ][Skins][i]
		);
	}

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_SKIN_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Property Skins", stringToPrint, "Select", "Cancel");
}
