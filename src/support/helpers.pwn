#if defined _CRL2_HELPERS
	#endinput
#endif
#define _CRL2_HELPERS

#define RC_BANDIT   	441
#define RC_BARON    	464
#define RC_GOBLIN  		501
#define RC_RAIDER  		465
#define D_TRAM     		449
#define RC_TANK    		564
#define RC_CAM      	594

enum Coords
{
	Float: CoordX,
	Float: CoordY,
	Float: CoordZ,
	Float: CoordR
}

forward AutosaveData();
forward StartServerReset();

// PLAYER_STATE_WASTED (dead), PLAYER_STATE_SPAWNED (class selection) and
// PLAYER_STATE_NONE (not in the world) all still answer IsPlayerConnected(),
// so anything that kills or respawns a player has to check the state instead.
stock IsPlayerAlive(playerid)
{
	new
		PLAYER_STATE: playerState = GetPlayerState(playerid);

	return (playerState == PLAYER_STATE_ONFOOT || playerState == PLAYER_STATE_DRIVER || playerState == PLAYER_STATE_PASSENGER);
}

public AutosaveData()
{
	BatchSavePlayerData();
	SaveRealEstateData();
	SaveGasStationData();
}

public StartServerReset()
{
	SendRconCommand("gmx");
	return 1;
}

//
//
//

stock chrfind(n, h[], s = 0)
{
	new
		l = strlen(h);

	while (s < l)
	{
		if (h[s] == n) return s;
		s++;
	}

	return -1;
}

stock BanAll()
{
	for (new i; i < MAX_PLAYERS; i++)
	{
		if (IsPlayerConnected(i))
		{
			Ban(i);
		}
	}
}

stock KickAll()
{
	for (new i; i < MAX_PLAYERS; i++)
	{
		if (IsPlayerConnected(i))
		{
			Kick(i);
		}
	}
}

// Kick(playerid) called directly drops any message/dialog shown right before it (per the
// Kick() docs) and can race the player's own reconnect against this slot's cleanup. Delaying
// it by a timer lets the last message reach the client and lets the disconnect settle first.
forward DoDelayedKick(playerid);

public DoDelayedKick(playerid)
{
	if (IsPlayerConnected(playerid))
	{
		Kick(playerid);
	}

	return 1;
}

stock DelayedKick(playerid, delay = 1000)
{
	SetTimerEx("DoDelayedKick", delay, false, "i", playerid);

	return 1;
}

stock SystemMsg(playerid, const msg[])
{
	if (IsPlayerConnected(playerid) && strlen(msg) > 0)
	{
		SendClientMessage(playerid, COLOR_LIGHTGREEN, msg);
	}

	return 1;
}

stock IsNumeric(const input[])
{
	for (new i = 0, j = strlen(input); i < j; i++)
	{
		if (input[i] > '9' || input[i] < '0')
		{
			return 0;
		}
	}

	return 1;
}

stock InvalidCommand(playerid)
{
	return SendClientMessageLocalized(playerid, I18N_NO_SUCH_COMMAND);
}

stock IsPlayerInSphere(playerid, Float:x, Float:y, Float:z, Float:radius)
{
	if (GetPlayerDistanceToPointEx(playerid, x, y, z) < radius)
	{
		return 1;
	}

	return 0;
}

stock GetPlayerDistanceToPointEx(playerid, Float:x, Float:y, Float:z)
{
	new
		Float:x1,
		Float:y1,
		Float:z1,
		Float:tmpdis;

	GetPlayerPos(playerid, x1, y1, z1);

	tmpdis = floatsqroot(floatpower(floatabs(floatsub(x, x1)), 2) + floatpower(floatabs(floatsub(y, y1)), 2) + floatpower(floatabs(floatsub(z, z1)), 2));

	return floatround(tmpdis);
}

stock bool: IsPlayerInValidNosVehicle(playerid, vehicleid)
{
#define MAX_INVALID_NOS_VEHICLES 31

	new InvalidNosVehicles[MAX_INVALID_NOS_VEHICLES] =
	{
		581, 523, 462, 521, 463, 522, 461, 448, 468, 586,
		509, 481, 510, 472, 473, 493, 595, 484, 430, 453,
		452, 446, 454, 590, 569, 537, 538, 570, 449, 522, 520
	};

	new
		vehicleIdCheck = GetPlayerVehicleID(playerid);

	// Return when the target player changed vehicles meanwhile, or has exited the target vehicle.
	if (vehicleid != vehicleIdCheck || !IsPlayerInVehicle(playerid, vehicleid))
	{
		return false;
	}

	// Loop over permitted NoS vehicles.
	for (new i = 0; i < MAX_INVALID_NOS_VEHICLES; i++)
	{
		if (GetVehicleModel(vehicleid) == InvalidNosVehicles[i])
		{
			return false;
		}
	}

	return true;
}

stock GetVehicleWithinDistance(playerid, Float:x1, Float:y1, Float:z1, Float:dist, &veh)
{
	for (new i = 1; i < MAX_VEHICLES; i++)
	{
		if (!GetVehicleModel(i))
		{
			return 0;
		}

		if (GetPlayerVehicleID(playerid) != i)
		{
			new
				Float: x,
				Float: y,
				Float: z,
				Float: x2,
				Float: y2,
				Float: z2;

			GetVehiclePos(i, x, y, z);

			x2 = x1 - x;
			y2 = y1 - y;
			z2 = z1 - z;

			new
				Float: vDist = (x2 * x2 + y2 * y2 + z2 * z2);

			if (vDist < dist)
			{
				veh = i;
				dist = vDist;
			}
		}
	}

	return 0;
}

stock EnsurePickupCreated(model, type, Float:X, Float:Y, Float:Z)
{
	new
		i = 0,
		MAX_ITERATIONS = 50,
		pId;

	for (;;)
	{
		pId = CreatePickup(model, type, Float:X, Float:Y, Float:Z);

		if (pId)
		{
			break;
		}

		if (i == MAX_ITERATIONS)
		{
			break;
		}

		i++;
	}

	return pId;
}

// Show the release version in the server browser / query (e.g. "CrazyRaceLife2 v0.13.0").
stock SetGameModeTextVersion()
{
	new modeText[32];
	format(modeText, sizeof(modeText), "%s v%d.%d.%d", GAMEMODE_NAME,
		CRAZY_RACE_LIFE_2_VERSION_MAJOR,
		CRAZY_RACE_LIFE_2_VERSION_MINOR,
		CRAZY_RACE_LIFE_2_VERSION_PATCH
	);
	SetGameModeText(modeText);

	return 1;
}

stock ApplyDefaultServerSettings()
{
	AllowAdminTeleport(true);
	AllowInteriorWeapons(true);
	DisableInteriorEnterExits();
	EnableStuntBonusForAll(true);
	EnableZoneNames(true);
	ShowNameTags(true);
	ShowPlayerMarkers(PLAYER_MARKERS_MODE: true);
	UsePlayerPedAnims();

	// SA-MP requires at least one registered class. Without one the client has
	// no spawn data to work from: the class-selection handshake never resolves
	// and it cycles the "Loading..." screen, and SpawnPlayer() falls back to
	// (0.0, 0.0, 0.0) -- Blueberry Acres.
	AddPlayerClass(0, SPAWN_DEFAULT_X, SPAWN_DEFAULT_Y, SPAWN_DEFAULT_Z, 0.0);

	return 1;
}

stock RunGameModulesInits()
{
	InitDB();
	InitPoliceBribePickups();
	InitRampageSlots();
	InitRampagePickups();
	InitBankLocations();
	InitDrugValues();
	InitDrugPickups();
	InitDruggeryPoints();

	InitQuests();
	InitTeams();

	InitRealEstateProperties();
	Race_Init();
	InitHighScores();
	InitTrucking();
	InitGasStations();

	//InitVehicleModels();

	InitPickups();
	InitObjects();
	InitVehicles();
	InitTexts();
	InitTimers();

	InitNPCs();
	InitTaxiStops();

	return 1;
}

// GTA:SA object model for a weapon id, or 0 where no pickup model exists
// (fist, the unused ids 19-21, anything out of range).
stock GetWeaponModel(weaponid)
{
	static const sWeaponModels[47] = {
		0,			// 0  fist
		331,		// 1  brass knuckles
		333,		// 2  golf club
		334,		// 3  nightstick
		335,		// 4  knife
		336,		// 5  baseball bat
		337,		// 6  shovel
		338,		// 7  pool cue
		339,		// 8  katana
		341,		// 9  chainsaw
		321,		// 10 purple dildo
		322,		// 11 dildo
		323,		// 12 vibrator
		324,		// 13 silver vibrator
		325,		// 14 flowers
		326,		// 15 cane
		342,		// 16 grenade
		343,		// 17 tear gas
		344,		// 18 molotov
		0, 0, 0,	// 19-21 unused
		346,		// 22 colt 45
		347,		// 23 silenced pistol
		348,		// 24 desert eagle
		349,		// 25 shotgun
		350,		// 26 sawn-off shotgun
		351,		// 27 combat shotgun
		352,		// 28 micro smg
		353,		// 29 mp5
		355,		// 30 ak-47
		356,		// 31 m4
		372,		// 32 tec-9
		357,		// 33 country rifle
		358,		// 34 sniper rifle
		359,		// 35 rpg
		360,		// 36 hs rocket
		361,		// 37 flamethrower
		362,		// 38 minigun
		363,		// 39 satchel charge
		364,		// 40 detonator
		365,		// 41 spraycan
		366,		// 42 fire extinguisher
		367,		// 43 camera
		368,		// 44 night vision goggles
		369,		// 45 thermal goggles
		371			// 46 parachute
	};

	if (weaponid < 0 || weaponid >= sizeof(sWeaponModels))
	{
		return 0;
	}

	return sWeaponModels[weaponid];
}

stock IsVehicleRcTram(vehicleid)
{
	new
		model = GetVehicleModel(vehicleid);

	switch (model)
	{
		case D_TRAM, RC_GOBLIN, RC_BARON, RC_BANDIT, RC_RAIDER, RC_TANK:
		{
			return 1;
		}
		default:
		{
			return 0;
		}
	}

	return 0;
}

stock SplitIntoTwo(const input[], token1[], token2[], tokenSize, const delimiter[2] = " ")
{
	new
		spacePos = strfind(input, delimiter);

	if (spacePos == -1)
	{
		strmid(token1, input, 0, strlen(input), tokenSize);
		token2[0] = '\0';
		return 1;
	}

	strmid(token1, input, 0, spacePos, tokenSize);

	strmid(token2, input, spacePos + 1, strlen(input), tokenSize);

	return 2;
}

stock DebugPrint(const str[])
{
#if DEBUG_ENABLED
	printf("[DEBUG]: %s ", str);
#else
#pragma unused str
#endif
}

stock PrintAsciiLogoToLogs()
{
	printf(" *************************************************************************************   ");
	printf(" *");
	printf(" *    d888b 8888b d888b 88888 88 88 8888b d888b d888b d888b 88 88 888b d888b d888b");
	printf(" *    88 88 88 88    88   d8P 88 88 88 88    88 88 88 88 88 88    88   88 88    88");
	printf(" *    88    888P  d8888  d8P  88 88 888P  d8888 88    88888 88 88 888P 88888 d8888");
	printf(" *    88 88 88 88 88 88 d8P   88 88 88 88 88 88 88 88 88    88 88 88   88    88");
	printf(" *    Y888P 88 88 Y8888 88888 Y8888 88 88 Y8888 Y888P Y888P 88 88 88   Y888P Y888P");
	printf(" *                               88    88                   88");
	printf(" *                            8888P    Y8888                88888");
	printf(" ");
	printf(" *  CrazyRaceLife2 Gamemode (v%d.%d.%d, commit %s)", CRAZY_RACE_LIFE_2_VERSION_MAJOR, CRAZY_RACE_LIFE_2_VERSION_MINOR, CRAZY_RACE_LIFE_2_VERSION_PATCH, SAMPCTL_BUILD_COMMIT_SHORT);
	printf(" ");
	printf(" *  Credits: %s, %s", GAMEMODE_CREDITS_OG, GAMEMODE_CREDITS_NEW);
	printf(" ");
	printf(" *************************************************************************************   ");
}

// GPT-generated
stock UnixToDateTime(timestamp, &year, &month, &day, &hour, &minute, &second)
{
	new
		days,
		secs;

	secs = timestamp % 86400;
	days = timestamp / 86400;

	hour = secs / 3600;
	secs %= 3600;
	minute = secs / 60;
	second = secs % 60;
	year = 1970;

	for (;;)
	{
		new
			leap = (year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)),
			year_days = leap ? 366 : 365;

		if (days >= year_days)
		{
			days -= year_days;
			year++;
		}
		else break;
	}

	// Days in each month
	new month_days[12] = {
		31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31
	};

	// Adjust February for leap year
	new
		is_leap = (year % 4 == 0 && (year % 100 != 0 || year % 400 == 0));

	if (is_leap)
	{
		month_days[1] = 29;
	}
	else
	{
		month_days[1] = 28;
	}

	month = 1;

	for (new i = 0; i < 12; i++)
	{
		if (days >= month_days[i])
		{
			days -= month_days[i];
			month++;
		}
		else break;
	}

	day = days + 1;
}

//stock BroadcastMessageLocalized(msg_id, color)

stock BroadcastMessage(color, const str[])
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i))
		{
			continue;
		}

		//GetLocalizedString(i, msg_id, str, size);
		//format(str, size, str, playerName, targetName, token2);

		SendClientMessage(i, color, str);
	}

	return 1;
}

stock SendUsageMessage(playerid, const usage[])
{
	new
		msg[64];

	GetLocalizedString(playerid, I18N_CMD_USAGE_FMT, msg, sizeof(msg));
	format(msg, sizeof(msg), msg, usage);

	return SendClientMessage(playerid, COLOR_YELLOW, msg);
}

stock SanitizeString(const input[], output[], size)
{
	new
		j = 0;

	for (new i = 0; i < strlen(input) && j < size - 2; i++)
	{
		if (input[i] == '\'')
		{
			output[j++] = '\'';
			output[j++] = '\'';
		}
		else
		{
			output[j++] = input[i];
		}
	}

	output[j] = '\0';
}

new
	bool: gCountDownStarted = false;

forward CountDownHelper(remaining);
public CountDownHelper(remaining)
{
	if (!remaining || !gCountDownStarted)
	{
		return 0;
	}

	GameTextForAll("~n~~n~~n~~n~~n~~n~%d", 1000, 4, remaining);
	return SetTimerEx("CountDownHelper", 1000, false, "i", --remaining);
}

stock PreloadAnimLib(playerid, const animlib[])
{
	ApplyAnimation(playerid, animlib, "null", 0.0, false, false, false, false, 0, FORCE_SYNC: 0);
}
