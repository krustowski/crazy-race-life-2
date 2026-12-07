#if defined _CRL2_PLAYER
	#endinput
#endif
#define _CRL2_PLAYER

//
//  player.pwn
//

#define MAX_PLAYER_PROPERTIES 7

#define SPAWN_DEFAULT_X		2248.22
#define SPAWN_DEFAULT_Y		1239.58
#define SPAWN_DEFAULT_Z		10.82

// A dead player cannot be taken out of a vehicle, so the detach-and-retry below
// would never finish on its own.
#define SPAWN_DETACH_RETRIES	5

// The client's "Wasted" sequence runs for well over a second, and longer while
// the body is still falling or tumbling down a slope. Spawning into the middle
// of it leaves client and server disagreeing about whether the player is
// alive, and the client resyncs (a "Loading..." screen) or re-reports the
// death it was still playing out, killing the player a second time. A dead
// client asks to spawn by itself once the sequence is over (OnPlayerRequestClass),
// so the server's own spawn is a fallback for one that has not, this long
// after the death. At 5 s it once landed on a client that had just spawned
// after a fall from a bike (2026-11-29): IsPlayerAlive() is false until the
// first on-foot sync, so it spawned a live player, and the client died again
// and went round the "Loading..." screen.
#define RESPAWN_FALLBACK_MS	15000

// What a gamemode restart (gmx) keeps of a player who stays connected: the
// server's PVars, nothing else. Who they were logged in as (auth.pwn,
// ResumePlayerAfterRestart) and where they were (KeepPlayersForRestart,
// RestorePlayerAfterRestart). r2 samp's PVars are integers: a Float goes in
// as its bits.
#define PVAR_LOGIN_ORMID		"crl2_login"
#define PVAR_RESTART_POS		"crl2_restart"
#define PVAR_RESTART_X			"crl2_rx"
#define PVAR_RESTART_Y			"crl2_ry"
#define PVAR_RESTART_Z			"crl2_rz"
#define PVAR_RESTART_ANGLE		"crl2_ra"
#define PVAR_RESTART_INTERIOR	"crl2_rint"
#define PVAR_RESTART_WORLD		"crl2_rvw"
#define PVAR_RESTART_DRIVING	"crl2_rcar"

#include "support/i18n.pwn"
#include "db/sqlite.pwn"
#include "modules/team.pwn"
#include "support/helpers.pwn"

//
//  Player's props.
//

enum SkinOperation
{
	SKIN_OP_NONE,
	SKIN_OP_NEW,
	SKIN_OP_SELECT,
	SKIN_OP_DELETE
}

enum Player
{
	ID,
	OrmID,
	Name[MAX_PLAYER_NAME],

	PasswordHash[65],
	PasswordSalt[17],
	LoginAttempts,

	PLAYER_TEAM: TeamID,
	Skin,
	Cash,
	Bank,
	Float: Health,
	Float: Armour,
	AdminLevel,
	WantedLevel,
	SpawnPoint,

	PlayerLocale: Locale,
	// Player runs the HD (widescreen) GTA SA, HUD textdraws use the narrower layout (/hd)
	bool: HDVersion,

	bool: IsLogged,
	bool: AFK,
	bool: Hidden,
	bool: Spectating,
	bool: Jailed,
	bool: InsideProperty,
	bool: EditingMode,
	bool: DialogShown,
	bool: TeamMenuShown,
	bool: Listening,
	bool: InMinigame,
	bool: SwitchedControllers,
	bool: AcceptedDeal,

	PlayTime,

	Drugs[MAX_DRUG_TYPES],
	// The login could not read the drugz row, so Drugs[] is not the stored
	// stash: SavePlayerData leaves the row alone rather than zero it.
	bool: DrugsLoadFailed,
	Properties[MAX_PLAYER_PROPERTIES],

	Timer: OnDeathGunsTimer[11],
	Timer: LoginTimer,
	Timer: PlayTimeTimer,

	// Temporary and concurrent vars
	ClickedPlayerID,
	PMTargetID,
	PropertyOwnedID,
	DealPlayerTargetID,
	DrugType: SelectedDrugID,
	SelectedDrugAmount,
	SelectedDrugValue,
	SelectedSkinID,
	NewRaceID,
	RacesHSOffset,

	bool: NPCRecording,
	NPCRecordNo,
	NPCRecordSuffix[16],

	// To precompile and save the currently online player list mappings to the dialog-controlled listitem values.
	OnlinePlayerList[MAX_PLAYERS],

	SkinOperation: SkinOp
}

enum AttachedObject
{
	Offset[Coords],
	Rotation[Coords],
	Scale[Coords]
}

new
	gPlayerAO[MAX_PLAYERS][AttachedObject];

new
	gPlayers[MAX_PLAYERS][Player];

new
	gSpawnDetachTries[MAX_PLAYERS],
	// The fallback spawn waiting for this player (SpawnPlayerDelayed), or 0.
	// A spawn, a new death or a disconnect cancels it.
	gRespawnTimer[MAX_PLAYERS];

//
//
//

forward BatchSavePlayerData();
forward GivePlayerWeaponEx(playerid, timerid, weaponid, ammo);
forward SendPlayerSalary();
forward UpdatePlayerPlayTime();
forward UpdatePlayerScore();

#include "modules/drugz.pwn"

public BatchSavePlayerData()
{
	// Several writes per player: commit them together, not one by one.
	new
		bool: ownTransaction = BeginDBTransaction();

	for (new i = 0; i < GetMaxPlayers(); i++)
	{
		// Ensure only online and logged-in players are subject for autosave
		if (!IsPlayerConnected(i) || !gPlayers[i][IsLogged])
		{
			continue;
		}

		SavePlayerData(i);
	}

	if (ownTransaction && !CommitDBTransaction())
	{
		print("Database error: player autosave was not committed, it will be retried on the next save!");
	}

	return 1;
}

public GivePlayerWeaponEx(playerid, timerid, weaponid, ammo)
{
	KillTimer(_: gPlayers[playerid][OnDeathGunsTimer][timerid]);

	GivePlayerWeapon(playerid, WEAPON: weaponid, ammo);
}

stock LoadPlayerData(playerid)
{
	if (IsPlayerConnected(playerid) && gPlayers[playerid][IsLogged])
	{
		SendClientMessageLocalized(playerid, I18N_USER_DATA_LOAD);
		SetPlayerColor(playerid, COLOR_INVISIBLE);

		new
			query[512];
		format(query, sizeof(query), "SELECT id, cash, bank, adminlvl, wanted, team, class, health, armour, spawn, properties, locale, playtime, hd_version FROM users WHERE nickname = '%s';", gPlayers[playerid][Name]);

		new
			DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			print("Database error: cannot fetch user data!");
			return 0;
		}

		new properties[MAX_PLAYER_PROPERTIES], propertiesString[128];

		gPlayers[playerid][OrmID] = DB_GetFieldIntByName(result, "id");
		gPlayers[playerid][Cash] = DB_GetFieldIntByName(result, "cash");
		gPlayers[playerid][Bank] = DB_GetFieldIntByName(result, "bank");
		gPlayers[playerid][AdminLevel] = DB_GetFieldIntByName(result, "adminlvl");
		gPlayers[playerid][WantedLevel] = DB_GetFieldIntByName(result, "wanted");
		gPlayers[playerid][TeamID] = PLAYER_TEAM: DB_GetFieldIntByName(result, "team");
		gPlayers[playerid][Skin] = DB_GetFieldIntByName(result, "class");
		gPlayers[playerid][Health] = DB_GetFieldIntByName(result, "health");
		gPlayers[playerid][Armour] = DB_GetFieldIntByName(result, "armour");
		gPlayers[playerid][SpawnPoint] = DB_GetFieldIntByName(result, "spawn");
		DB_GetFieldStringByName(result, "properties", propertiesString, sizeof(propertiesString));
		gPlayers[playerid][Locale] = PlayerLocale: DB_GetFieldIntByName(result, "locale");
		gPlayers[playerid][PlayTime] = DB_GetFieldIntByName(result, "playtime");
		gPlayers[playerid][HDVersion] = bool: DB_GetFieldIntByName(result, "hd_version");

		ExtractPropperties(propertiesString, properties);
		gPlayers[playerid][Properties] = properties;

		DB_FreeResultSet(result);

		//
		// Drugz
		//

		format(query, sizeof(query), "SELECT cocaine, heroin, meth, fent, zaza, tobacco, pcp, paper, lighter, joint FROM drugz WHERE owner_id = %d AND owner_type = 1", gPlayers[playerid][OrmID]);

		new
			DBResult: result_drugz = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result_drugz)
		{
			// The rest of the load goes on: stopping here would leave the
			// player logged in without their cash, and the next save would
			// write that. The pockets start empty instead, and the stored
			// stash is kept out of the saves (DrugsLoadFailed).
			printf("Database error: cannot fetch user data (drugz, ID: %d)!", gPlayers[playerid][OrmID]);

			for (new i = 0; i < MAX_DRUG_TYPES; i++)
			{
				gPlayers[playerid][Drugs][i] = 0;
			}

			gPlayers[playerid][DrugsLoadFailed] = true;
		}
		else
		{
			gPlayers[playerid][Drugs][COCAINE] = DB_GetFieldIntByName(result_drugz, "cocaine");
			gPlayers[playerid][Drugs][HEROIN] = DB_GetFieldIntByName(result_drugz, "heroin");
			gPlayers[playerid][Drugs][METH] = DB_GetFieldIntByName(result_drugz, "meth");
			gPlayers[playerid][Drugs][FENT] = DB_GetFieldIntByName(result_drugz, "fent");
			gPlayers[playerid][Drugs][ZAZA] = DB_GetFieldIntByName(result_drugz, "zaza");
			gPlayers[playerid][Drugs][TOBACCO] = DB_GetFieldIntByName(result_drugz, "tobacco");
			gPlayers[playerid][Drugs][PCP] = DB_GetFieldIntByName(result_drugz, "pcp");
			gPlayers[playerid][Drugs][PAPER] = DB_GetFieldIntByName(result_drugz, "paper");
			gPlayers[playerid][Drugs][LIGHTER] = DB_GetFieldIntByName(result_drugz, "lighter");
			gPlayers[playerid][Drugs][JOINT] = DB_GetFieldIntByName(result_drugz, "joint");

			DB_FreeResultSet(result_drugz);

			gPlayers[playerid][DrugsLoadFailed] = false;
		}

		GivePlayerMoney(playerid, gPlayers[playerid][Cash]);
		SetPlayerHealth(playerid, gPlayers[playerid][Health]);
		SetPlayerArmour(playerid, gPlayers[playerid][Armour]);
		SetPlayerSkin(playerid, gPlayers[playerid][Skin]);
		SetPlayerTeam(playerid, _: gPlayers[playerid][TeamID]);
		SetPlayerWantedLevel(playerid, gPlayers[playerid][WantedLevel]);

		if (gPlayers[playerid][TeamID])
		{
			// gTeams[] starts at team id 1, see InitTeams()
			SetPlayerColor(playerid, gTeams[ _: gPlayers[playerid][TeamID] - 1 ][Color]);
		}
		else
		{
			SetPlayerColor(playerid, COLOR_WHITE);
		}

		ShowPlayerClock(playerid);

		SendClientMessageLocalized(playerid, I18N_USER_DATA_LOAD_SUCCESS);

		return 1;
	}

	return 0;
}

stock ExtractPropperties(const input[], properties[MAX_PLAYER_PROPERTIES])
{
	new
		i = 0,
		token1[128],
		token2[128],
		toSplit[128];

	strcopy(toSplit, input);

	do
	{
		SplitIntoTwo(toSplit, token1, token2, sizeof(token1), ",");
		properties[i] = strval(token1);

		strcopy(toSplit, token2);
		i++;
	}
	while (strcmp(token2, ""));

	return properties;
}

stock SavePlayerData(playerid)
{
	if (IsPlayerConnected(playerid) && gPlayers[playerid][IsLogged])
	{
		SendClientMessageLocalized(playerid, I18N_AUTOSAVE_START);

		new
			Float: armour,
			Float: health;

		GetPlayerArmour(playerid, armour);
		GetPlayerHealth(playerid, health);

		// Properties, Real Estate elements.
		new propertiesString[64];

		for (new j = 0; j < MAX_PLAYER_PROPERTIES; j++)
		{
			if (!strcmp(propertiesString, ""))
			{
				format(propertiesString, sizeof(propertiesString), "%d", gPlayers[playerid][Properties][j]);

				continue;
			}

			format(propertiesString, sizeof(propertiesString), "%s,%d", propertiesString, gPlayers[playerid][Properties][j]);
		}

		//writecfg(gPlayers[playerid][Name], "", "properties", propertiesString);

		new
			query[1024];

		format(query, sizeof(query), "UPDATE users SET cash = %d, bank = %d, adminlvl = %d, wanted = %d, team = %d, class = %d, health = %d, armour = %d, spawn = %d, properties = '%s', locale = %d, playtime = %d, hd_version = %d WHERE nickname = '%s';",
			GetPlayerMoney(playerid),
			gPlayers[playerid][Bank],
			gPlayers[playerid][AdminLevel],
			GetPlayerWantedLevel(playerid),
			_: gPlayers[playerid][TeamID],
			GetPlayerSkin(playerid),
			floatround(health),
			floatround(armour),
			gPlayers[playerid][SpawnPoint],
			propertiesString,
			_: gPlayers[playerid][Locale],
			gPlayers[playerid][PlayTime],
			_: gPlayers[playerid][HDVersion],
			gPlayers[playerid][Name]
		);

		new
			DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
		if (!result)
		{
			printf("Database error: cannot write user data (%s)!", gPlayers[playerid][Name]);
			return 0;
		}

		DB_FreeResultSet(result);

		//
		//  Drugz (not when the login could not read them: Drugs[] would
		//  overwrite the stored stash, see LoadPlayerData)
		//

		if (!gPlayers[playerid][DrugsLoadFailed])
		{
			format(query, sizeof(query), "INSERT INTO drugz (owner_type, owner_id, cocaine, heroin, meth, fent, zaza, tobacco, pcp, paper, lighter, joint) VALUES (%d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d) ON CONFLICT(owner_id) DO UPDATE SET cocaine = excluded.cocaine, heroin = excluded.heroin, meth = excluded.meth, fent = excluded.fent, zaza = excluded.zaza, tobacco = excluded.tobacco, pcp = excluded.pcp, paper = excluded.paper, lighter = excluded.lighter, joint = excluded.joint",
				1,
				gPlayers[playerid][OrmID],
				gPlayers[playerid][Drugs][COCAINE],
				gPlayers[playerid][Drugs][HEROIN],
				gPlayers[playerid][Drugs][METH],
				gPlayers[playerid][Drugs][FENT],
				gPlayers[playerid][Drugs][ZAZA],
				gPlayers[playerid][Drugs][TOBACCO],
				gPlayers[playerid][Drugs][PCP],
				gPlayers[playerid][Drugs][PAPER],
				gPlayers[playerid][Drugs][LIGHTER],
				gPlayers[playerid][Drugs][JOINT]
			);

			new
				DBResult: result_drugz = DB_ExecuteQuery(gDbConnectionHandle, query);
			if (!result_drugz)
			{
				printf("Database error: cannot write user data (drugz, ID: %d)!", gPlayers[playerid][OrmID]);
				print(query);
			}
			else
			{
				DB_FreeResultSet(result_drugz);
			}
		}

		SendClientMessageLocalized(playerid, I18N_AUTOSAVE_SUCCESS);
	}

	return 1;
}

public SendPlayerSalary()
{
	new
		gameText[128],
		stringToPrint[256],
		teamSalary;

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i) || !gPlayers[i][IsLogged])
		{
			continue;
		}

		if (gPlayers[i][TeamID] == TEAM_NONE)
		{
			continue;
		}

		if (gPlayers[i][AFK])
		{
			continue;
		}

		teamSalary = gTeams[ _: gPlayers[i][TeamID] - 1 ][SalaryBase] + random(gTeams[ _: gPlayers[i][TeamID] - 1 ][SalaryVolatile]);

		// Send localized client message to a player
		GetLocalizedString(i, I18N_PLAYER_SALARY_FMT, stringToPrint, sizeof(stringToPrint));
		format(stringToPrint, sizeof(stringToPrint), stringToPrint, teamSalary);
		SendClientMessage(i, COLOR_YELLOW, stringToPrint);

		// Show localized game text to a player
		GetLocalizedString(i, I18N_PLAYER_SALARY_GAMETEXT_FMT, gameText, sizeof(gameText));
		format(gameText, sizeof(gameText), gameText, teamSalary);
		GameTextForPlayer(i, gameText, 4000, 1);

		GivePlayerMoney(i, teamSalary);
	}

	return 1;
}

public UpdatePlayerPlayTime()
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i) || !gPlayers[i][IsLogged])
		{
			continue;
		}

		gPlayers[i][PlayTime] += 5000;
	}

	return 1;
}

public UpdatePlayerScore()
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i) || !gPlayers[i][IsLogged])
		{
			continue;
		}

		SetPlayerScore(i, GetPlayerMoney(i));
	}

	return 1;
}

#include "modules/quest.pwn"

stock OnPlayerPrivMsg(playerid, receiverid, text[])
{
	if (GetPlayerMoney(playerid) < 10)
	{
		SendClientMessageLocalized(playerid, I18N_PRIV_MSG_MONEY);
		return 0;
	}

	if (!IsPlayerConnected(receiverid))
	{
		SendClientMessageLocalized(playerid, I18N_PRIV_MSG_NO_PLAYER);
		return 0;
	}

	new
		stringForReceiver[512],
		stringForSender[512];

	GetLocalizedString(receiverid, I18N_PRIV_MSG_RECEIVED_FMT, stringForReceiver, sizeof(stringForReceiver));
	format(stringForReceiver, sizeof(stringForReceiver), stringForReceiver,
		gPlayers[playerid][Name],
		playerid,
		text
	);

	GetLocalizedString(playerid, I18N_PRIV_MSG_SENT_FMT, stringForSender, sizeof(stringForSender));
	format(stringForSender, sizeof(stringForSender), stringForSender,
		gPlayers[receiverid][Name],
		receiverid,
		text
	);

	SendClientMessage(receiverid, COLOR_GREEN, stringForReceiver);
	SendClientMessage(playerid, COLOR_GREEN, stringForSender);

	// Play direct message tones.
	PlayerPlaySound(playerid, 1057, 0.0, 0.0, 0.0);
	PlayerPlaySound(receiverid, 1057, 0.0, 0.0, 0.0);

	new
		gameTextSent[32],
		gameTextReceived[32];

	GetLocalizedString(playerid, I18N_PRIV_MSG_SENT_GAMETEXT, gameTextSent, sizeof(gameTextSent));
	GetLocalizedString(receiverid, I18N_PRIV_MSG_RECEIVED_GAMETEXT, gameTextReceived, sizeof(gameTextReceived));

	GameTextForPlayer(playerid, gameTextSent, 3000, 3);
	GameTextForPlayer(receiverid, gameTextReceived, 3000, 3);

	GivePlayerMoney(playerid, -10);

	FireQuestEvent(playerid, QUEST_EVT_PM_SENT);

	return 1;
}

#include "modules/deathmatch.pwn"
#include "modules/combat.pwn"

stock MovePlayerToPlayer(playerid, targetid, bool: reversed)
{
	if (!IsPlayerConnected(playerid) || !IsPlayerConnected(targetid))
	{
		return SendClientMessageLocalized(playerid, I18N_PLAYER_NOT_CONNECTED);
	}

	if (targetid == playerid)
	{
		return SendClientMessageLocalized(playerid, I18N_MOVE_TO_PLAYER_INVALID_ID);
	}

	new
		interior,
		portedid,
		Float: X,
		Float: Y,
		Float: Z;

	if (!reversed)
	{
		GetPlayerPos(targetid, X, Y, Z);
		interior = GetPlayerInterior(targetid);
		portedid = playerid;
	}
	else
	{
		GetPlayerPos(playerid, X, Y, Z);
		interior = GetPlayerInterior(playerid);
		portedid = targetid;
	}

	if (gDeathmatch[portedid][IsRegistered] || gDeathmatch[portedid][InGame] || gCombatMission[playerid][Active])
	{
		return SendClientMessageLocalized(playerid, I18N_MOVE_TO_PLAYER_IN_MINIGAME_BLOCK);
	}

	new
		PLAYER_STATE: portedPlayerState = GetPlayerState(portedid),
		portedVehicleId = GetPlayerVehicleID(portedid);

	SetPlayerInterior(portedid, interior);

	switch (portedPlayerState)
	{
		case PLAYER_STATE_DRIVER:
		{
			SetVehiclePos(portedVehicleId, X, Y, Z);
		}
		default:
		{
			SetPlayerPos(portedid, X, Y, Z);
		}
	}

	return 1;
}

//
//  Admin spectating (/spectate and the clicked player menu).
//

enum SpectateState
{
	SpectatedPlayer,
	// The vehicle the camera is on, 0 while it is on the player.
	SpectatedVehicle,
	// Where the admin was before spectating, to be spawned back there.
	bool: HasReturnPoint,
	// From stopping until the respawn that leaving spectate mode causes.
	bool: ReturnPending,
	Float: ReturnX,
	Float: ReturnY,
	Float: ReturnZ,
	Float: ReturnAngle,
	ReturnInterior,
	ReturnWorld
}

new
	gSpectate[MAX_PLAYERS][SpectateState];

forward UpdateSpectators();

stock ResetSpectateState(playerid)
{
	gPlayers[playerid][Spectating] = false;

	gSpectate[playerid][SpectatedPlayer] = INVALID_PLAYER_ID;
	gSpectate[playerid][SpectatedVehicle] = 0;
	gSpectate[playerid][HasReturnPoint] = false;
	gSpectate[playerid][ReturnPending] = false;
}

// The camera only works from the target's interior and world, and a target in
// a vehicle is watched through the vehicle.
stock AimSpectateCamera(playerid)
{
	new
		targetid = gSpectate[playerid][SpectatedPlayer],
		vehicleid = GetPlayerVehicleID(targetid);

	SetPlayerInterior(playerid, GetPlayerInterior(targetid));
	SetPlayerVirtualWorld(playerid, GetPlayerVirtualWorld(targetid));

	if (vehicleid)
	{
		PlayerSpectateVehicle(playerid, vehicleid);
	}
	else
	{
		PlayerSpectatePlayer(playerid, targetid);
	}

	gSpectate[playerid][SpectatedVehicle] = vehicleid;
}

// Starts spectating, or moves an admin already spectating on to another target.
stock StartSpectating(playerid, targetid)
{
	if (!IsPlayerConnected(targetid))
	{
		return SendClientMessageLocalized(playerid, I18N_PLAYER_NOT_CONNECTED);
	}

	if (targetid == playerid)
	{
		return SendClientMessageLocalized(playerid, I18N_PLAYER_ID_INVALID);
	}

	if (!gPlayers[playerid][Spectating])
	{
		// Spectate mode takes the admin out of the world, which a minigame or
		// mission in progress would not survive.
		if (gPlayers[playerid][InMinigame] || gDeathmatch[playerid][IsRegistered] || gDeathmatch[playerid][InGame] || gCombatMission[playerid][Active])
		{
			return SendClientMessageLocalized(playerid, I18N_IN_MINIGAME_BLOCK);
		}

		// Back in before the respawn from the last stop: that return point stands.
		if (!gSpectate[playerid][ReturnPending])
		{
			// A property interior exists for its visitor only and goes away on
			// the respawn, so from one (or from the dead) the admin spawns as usual.
			gSpectate[playerid][HasReturnPoint] = (IsPlayerAlive(playerid) && !gPlayers[playerid][InsideProperty]);
			gSpectate[playerid][ReturnInterior] = 0;
			gSpectate[playerid][ReturnWorld] = GetPlayerVirtualWorld(playerid);

			if (gSpectate[playerid][HasReturnPoint])
			{
				GetPlayerPos(playerid, gSpectate[playerid][ReturnX], gSpectate[playerid][ReturnY], gSpectate[playerid][ReturnZ]);
				GetPlayerFacingAngle(playerid, gSpectate[playerid][ReturnAngle]);
				gSpectate[playerid][ReturnInterior] = GetPlayerInterior(playerid);
			}
		}

		gSpectate[playerid][ReturnPending] = false;
		gPlayers[playerid][Spectating] = true;

		TogglePlayerSpectating(playerid, true);
	}

	gSpectate[playerid][SpectatedPlayer] = targetid;
	AimSpectateCamera(playerid);

	return SendClientMessageLocalized(playerid, I18N_SPECTATE_ENABLED);
}

stock StopSpectating(playerid)
{
	if (!gPlayers[playerid][Spectating])
	{
		return 0;
	}

	gPlayers[playerid][Spectating] = false;

	gSpectate[playerid][SpectatedPlayer] = INVALID_PLAYER_ID;
	gSpectate[playerid][SpectatedVehicle] = 0;
	gSpectate[playerid][ReturnPending] = true;

	// Leaving spectate mode respawns the admin, so the spawn info decides where:
	// FinishSpectateReturn() puts the usual one back once they are there.
	if (gSpectate[playerid][HasReturnPoint])
	{
		SetSpawnInfo(playerid, GetPlayerTeam(playerid), gPlayers[playerid][Skin], gSpectate[playerid][ReturnX], gSpectate[playerid][ReturnY], gSpectate[playerid][ReturnZ], gSpectate[playerid][ReturnAngle]);
	}
	else
	{
		ApplyPlayerSpawnInfo(playerid);
	}

	TogglePlayerSpectating(playerid, false);

	return SendClientMessageLocalized(playerid, I18N_SPECTATE_DISABLED);
}

// Called from OnPlayerSpawn; true when the admin was put back where they had
// started spectating from, so the usual spawn point must not apply.
stock bool: FinishSpectateReturn(playerid)
{
	if (!gSpectate[playerid][ReturnPending])
	{
		return false;
	}

	gSpectate[playerid][ReturnPending] = false;

	// Spectating took the admin into the target's interior and world.
	SetPlayerInterior(playerid, gSpectate[playerid][ReturnInterior]);
	SetPlayerVirtualWorld(playerid, gSpectate[playerid][ReturnWorld]);

	if (!gSpectate[playerid][HasReturnPoint])
	{
		return false;
	}

	gSpectate[playerid][HasReturnPoint] = false;

	ApplyPlayerSpawnInfo(playerid);

	SetPlayerPos(playerid, gSpectate[playerid][ReturnX], gSpectate[playerid][ReturnY], gSpectate[playerid][ReturnZ]);
	SetPlayerFacingAngle(playerid, gSpectate[playerid][ReturnAngle]);

	return true;
}

// The target got into or out of a vehicle, or is alive again after a death.
stock AimSpectatorsOf(targetid)
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (gPlayers[i][Spectating] && gSpectate[i][SpectatedPlayer] == targetid && IsPlayerConnected(i))
		{
			AimSpectateCamera(i);
		}
	}
}

stock StopSpectatorsOf(targetid)
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (gPlayers[i][Spectating] && gSpectate[i][SpectatedPlayer] == targetid && IsPlayerConnected(i))
		{
			StopSpectating(i);
		}
	}
}

// Re-aims any camera that lost its target without a state change to show for
// it: an interior entered, a teleport, the target streamed out.
public UpdateSpectators()
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!gPlayers[i][Spectating] || !IsPlayerConnected(i))
		{
			continue;
		}

		new
			targetid = gSpectate[i][SpectatedPlayer];

		// Dead or not spawned yet: coming back alive re-aims the camera anyway.
		if (!IsPlayerAlive(targetid))
		{
			continue;
		}

		if (GetPlayerVehicleID(targetid) != gSpectate[i][SpectatedVehicle] || GetPlayerInterior(targetid) != GetPlayerInterior(i) || !IsPlayerStreamedIn(targetid, i))
		{
			AimSpectateCamera(i);
		}
	}

	return 1;
}

stock SetPlayerVehicleNitro(playerid, targetid)
{
	if (!IsPlayerConnected(targetid))
	{
		return SendClientMessageLocalized(playerid, I18N_PLAYER_NOT_CONNECTED);
	}

	if (!IsPlayerInAnyVehicle(targetid))
	{
		return SendClientMessageLocalized(playerid, I18N_PLAYER_NOT_DRIVER);
	}

	new
		PLAYER_STATE: targetPlayerState = GetPlayerState(targetid),
		targetVehicleId = GetPlayerVehicleID(targetid);

	if (targetPlayerState != PLAYER_STATE_DRIVER)
	{
		return SendClientMessageLocalized(playerid, I18N_PLAYER_NOT_DRIVER);
	}

	if (!IsPlayerInValidNosVehicle(targetid, targetVehicleId))
	{
		return SendClientMessageLocalized(playerid, I18N_VEHICLE_MOD_BLOCKED);
	}

	new
		adminName[MAX_PLAYER_NAME],
		stringToPrint[128];

	GetPlayerName(playerid, adminName, sizeof(adminName));

	// Add the NoS component to such vehicleId.
	AddVehicleComponent(targetVehicleId, 1010);

	GetLocalizedString(targetid, I18N_VEHICLE_MOD_NITRO_INSTALLED_FMT, stringToPrint, sizeof(stringToPrint));
	format(stringToPrint, sizeof(stringToPrint), stringToPrint, adminName);
	SendClientMessage(targetid, COLOR_LIGHTGREEN, stringToPrint);

	GetLocalizedString(playerid, I18N_VEHICLE_MOD_NITRO_INSTALLED_ADMIN, stringToPrint, sizeof(stringToPrint));
	SendClientMessage(playerid, COLOR_GREY, stringToPrint);

	return 1;
}

// SetPlayerAdminLevel gives <targetid> the admin <level> (0-5) on behalf of
// <playerid> and saves it. An RCON admin (/rcon login) may set any level to
// any logged-in player, themselves included, whatever their own account's
// level: that is how the first admins get appointed in-game. Admins of level 4
// and up may only set players below their own level, up to their own level.
// Returns 1 when the level was set, 0 when it was refused (the reason is sent
// to <playerid>).
stock SetPlayerAdminLevel(playerid, targetid, level)
{
	new
		bool: rconAdmin = IsPlayerAdmin(playerid);

	if (!rconAdmin && gPlayers[playerid][AdminLevel] < 4)
	{
		SendClientMessageLocalized(playerid, I18N_LOW_ADMIN_LEVEL);
		return 0;
	}

	if (level < 0 || level > 5)
	{
		SendUsageMessage(playerid, "/lvl [playerID] [0-5]");
		return 0;
	}

	if (!IsPlayerConnected(targetid))
	{
		SendClientMessageLocalized(playerid, I18N_PLAYER_NOT_CONNECTED);
		return 0;
	}

	// SavePlayerData() skips such a player, and the login would overwrite it
	if (!gPlayers[targetid][IsLogged])
	{
		SendClientMessageLocalized(playerid, I18N_ADMIN_LVL_SET_NOT_LOGGED);
		return 0;
	}

	if (!rconAdmin)
	{
		if (targetid == playerid)
		{
			SendClientMessageLocalized(playerid, I18N_PLAYER_ID_INVALID);
			return 0;
		}

		if (gPlayers[playerid][AdminLevel] <= gPlayers[targetid][AdminLevel] || level > gPlayers[playerid][AdminLevel])
		{
			SendClientMessageLocalized(playerid, I18N_ADMIN_LVL_SET_MISMATCH);
			return 0;
		}
	}

	if (level == gPlayers[targetid][AdminLevel])
	{
		SendClientMessageLocalized(playerid, I18N_ADMIN_LVL_SET_SAME);
		return 0;
	}

	new
		adminName[MAX_PLAYER_NAME],
		playerName[MAX_PLAYER_NAME],
		msg[128];

	GetPlayerName(playerid, adminName, sizeof(adminName));
	GetPlayerName(targetid, playerName, sizeof(playerName));

	gPlayers[targetid][AdminLevel] = level;
	SavePlayerData(targetid);

	GetLocalizedString(playerid, I18N_ADMIN_LVL_SET_FMT, msg, sizeof(msg));
	format(msg, sizeof(msg), msg, adminName, playerName, targetid, level);
	SendClientMessage(playerid, COLOR_GREY, msg);

	if (targetid != playerid)
	{
		GetLocalizedString(targetid, I18N_ADMIN_LVL_SET_FMT, msg, sizeof(msg));
		format(msg, sizeof(msg), msg, adminName, playerName, targetid, level);
		SendClientMessage(targetid, COLOR_GREY, msg);
	}

	return 1;
}

stock DepositMoneyToBankAccount(playerid, amount)
{
	if (amount > GetPlayerMoney(playerid))
	{
		return SendClientMessageLocalized(playerid, I18N_ATM_INVALID_AMOUNT);
	}

	gPlayers[playerid][Bank] += amount;
	GivePlayerMoney(playerid, -amount);

	new
		stringToPrint[256];

	FireQuestEvent(playerid, QUEST_EVT_BANK_DEPOSIT);

	GetLocalizedString(playerid, I18N_ATM_DEPOSITED_FMT, stringToPrint, sizeof(stringToPrint));
	format(stringToPrint, sizeof(stringToPrint), stringToPrint, amount, gPlayers[playerid][Bank]);
	SendClientMessage(playerid, COLOR_YELLOW, stringToPrint);

	return 1;
}

stock WithdrawMoneyFromBankAccount(playerid, amount)
{
	if (amount > gPlayers[playerid][Bank])
	{
		return SendClientMessageLocalized(playerid, I18N_ATM_INVALID_AMOUNT);
	}

	gPlayers[playerid][Bank] -= amount;
	GivePlayerMoney(playerid, amount);

	new
		stringToPrint[256];

	GetLocalizedString(playerid, I18N_ATM_WITHDRAWAL_FMT, stringToPrint, sizeof(stringToPrint));
	format(stringToPrint, sizeof(stringToPrint), stringToPrint, amount, gPlayers[playerid][Bank]);
	SendClientMessage(playerid, COLOR_YELLOW, stringToPrint);

	return 1;
}

stock ProcessDealOffer(playerid)
{
	new
		amount = gPlayers[playerid][SelectedDrugAmount],
		value = gPlayers[playerid][SelectedDrugValue],
		price = amount * value,
		DrugType: drugid = gPlayers[playerid][SelectedDrugID],
		dealerid = gPlayers[playerid][DealPlayerTargetID];

	if (!IsPlayerConnected(dealerid))
	{
		//print("[TEST] Dealer not connected");
		SendClientMessageLocalized(playerid, I18N_PLAYER_NOT_CONNECTED);
		return 0;
	}

	if (GetPlayerMoney(playerid) < price)
	{
		//print("[TEST] Not enough money");
		SendClientMessageLocalized(playerid, I18N_DEAL_NO_MONEY);
		return 0;
	}

	if (!gPlayers[playerid][AcceptedDeal])
	{
		//print("[TEST] Deal declined");
		SendClientMessageLocalized(playerid, I18N_DEAL_NOT_ACCEPTED);
		return 0;
	}

	// The dealer's stock was checked when they made the offer, but they could
	// have stashed or sold it since: without this the buyer would still get the
	// drugs and the dealer's stock would go negative.
	if (drugid <= DrugType: TYPE_NONE || _: drugid > MAX_DRUG_TYPES || gPlayers[dealerid][Drugs][_: drugid - 1] < amount)
	{
		gPlayers[playerid][AcceptedDeal] = false;
		CleanDealCounterparts(playerid, dealerid);

		SendClientMessageLocalized(playerid, I18N_DEAL_DEALER_OUT_OF_STOCK);
		SendClientMessageLocalized(dealerid, I18N_DEAL_DEALER_OUT_OF_STOCK);
		return 0;
	}

	// Make the deal
	GivePlayerMoney(playerid, -price);
	GivePlayerMoney(dealerid, price);
	gPlayers[playerid][Drugs][_: drugid - 1] += floatround(amount);
	gPlayers[dealerid][Drugs][_: drugid - 1] -= floatround(amount);

	SendClientMessageLocalized(playerid, I18N_DEAL_ACCPTED_TARGET);
	SendClientMessageLocalized(dealerid, I18N_DEAL_ACCPTED_DEALER);

	// Cleanup
	gPlayers[playerid][AcceptedDeal] = false;

	CleanDealCounterparts(playerid, dealerid);

	return 1;
}

stock CleanDealCounterparts(playerid, dealerid)
{
	gPlayers[playerid][SelectedDrugAmount] = 0;
	gPlayers[dealerid][SelectedDrugAmount] = 0;
	gPlayers[playerid][SelectedDrugValue] = 0;
	gPlayers[dealerid][SelectedDrugValue] = 0;
	gPlayers[playerid][SelectedDrugID] = DrugType: 0;
	gPlayers[dealerid][SelectedDrugID] = DrugType: 0;
	gPlayers[playerid][DealPlayerTargetID] = INVALID_PLAYER_ID;
	gPlayers[dealerid][DealPlayerTargetID] = INVALID_PLAYER_ID;

	return 1;
}

stock ProcessBlackMarketOffer(playerid, listitem)
{
	if (!gBlackMarketItems[listitem][OrmID])
	{
		return SendClientMessageLocalized(playerid, I18N_BLACK_MARKET_ALREADY_PROCESSED);
	}

	new
		offerid = gBlackMarketItems[listitem][OrmID],
		settler_id = gBlackMarketItems[listitem][SettlerID],
		Float: amount = gBlackMarketItems[listitem][Amount],
		value = gBlackMarketItems[listitem][Value],
		DrugType: type = gBlackMarketItems[listitem][Type],
		price = floatround(amount * value);

	if (GetPlayerMoney(playerid) < price)
	{
		return SendClientMessageLocalized(playerid, I18N_BLACK_MARKET_NO_MONEY);
	}

	new
		query[64];
	format(query, sizeof(query), "UPDATE users SET bank = bank + %d WHERE id = %d",
		price,
		settler_id
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		printf("Database error: cannot update players bank account (offer ID %d, settler_id: %d)!", offerid, settler_id);
		return 1;
	}

	DB_FreeResultSet(result);

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (settler_id == gPlayers[i][OrmID] && IsPlayerConnected(i))
		{
			gPlayers[i][Bank] += price;
			//GivePlayerMoney(i, price);

			new
				msg[64];
			GetLocalizedString(i, I18N_BLACK_MARKET_OFFER_ACCEPTED_FMT, msg, sizeof(msg));
			format(msg, sizeof(msg), msg, price);
			SendClientMessage(i, COLOR_ORANGE, msg);
			break;
		}
	}

	// Make the deal
	GivePlayerMoney(playerid, -price);
	gPlayers[playerid][Drugs][_: type] += floatround(amount);

	// Clean the market item
	gBlackMarketItems[listitem][OrmID] = -1;
	gBlackMarketItems[listitem][SettlerID] = -1;
	gBlackMarketItems[listitem][Amount] = 0;
	gBlackMarketItems[listitem][Value] = 0;
	gBlackMarketItems[listitem][Type] = DrugType: TYPE_NONE;

	new
		msg[64];

	GetLocalizedString(playerid, I18N_BLACK_MARKET_OFFER_PROCESSED_FMT, msg, sizeof(msg));
	format(msg, sizeof(msg), msg, offerid, price);
	SendClientMessage(playerid, COLOR_ORANGE, msg);

	format(query, sizeof(query), "DELETE FROM black_market_items WHERE id = %d", offerid);

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result) {
		printf("Database error: cannot delete market item (ID %d)!", offerid);
		return 1;
	}

	DB_FreeResultSet(result);

	return 1;
}

stock ProcessNewBlackMarketOffer(playerid)
{
	new
		query[256];
	format(query, sizeof(query), "INSERT INTO black_market_items (settler_id, drug_type, amount, value) VALUES (%d, %d, %f, %d)",
		gPlayers[playerid][OrmID],
		_: gBlackMarketItemOffer[playerid][Type],
		gBlackMarketItemOffer[playerid][Amount],
		gBlackMarketItemOffer[playerid][Value]
	);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result) {
		printf("Database error: cannot write new market item!");
		return 1;
	}

	DB_FreeResultSet(result);

	gPlayers[playerid][Drugs][ _: gBlackMarketItemOffer[playerid][Type] - 1 ] -= gBlackMarketItemOffer[playerid][Amount];

	gBlackMarketItemOffer[playerid][Type] = DrugType: TYPE_NONE;
	gBlackMarketItemOffer[playerid][Amount] = 0;
	gBlackMarketItemOffer[playerid][Value] = 0;

	return SendClientMessageLocalized(playerid, I18N_BLACK_MARKET_OFFER_PLACED);
}

stock bool: IsPlayerInTeam(playerid, PLAYER_TEAM: teamid)
{
	if (!gPlayers[playerid][TeamID])
	{
		return false;
	}

	if (PLAYER_TEAM: gTeams[ _: gPlayers[playerid][TeamID] - 1 ][ID] == teamid)
	{
		return true;
	}

	return false;
}

forward SpawnPlayerDelayed(playerid);
// Tells the client where it is going BEFORE it spawns. Setting the spawn info
// up front means the client spawns at the destination and there is no teleport
// to race.
stock ApplyPlayerSpawnInfo(playerid)
{
	new
		Float: spawnX = SPAWN_DEFAULT_X,
		Float: spawnY = SPAWN_DEFAULT_Y,
		Float: spawnZ = SPAWN_DEFAULT_Z;

	if (gPlayers[playerid][SpawnPoint])
	{
		GetPlayerPropertySpawnPos(playerid, spawnX, spawnY, spawnZ);
	}

	return SetSpawnInfo(playerid, GetPlayerTeam(playerid), gPlayers[playerid][Skin], spawnX, spawnY, spawnZ, 0.0);
}

stock SetPlayerSkinEx(playerid, skinid)
{
	gPlayers[playerid][Skin] = skinid;

	SetPlayerSkin(playerid, skinid);
	ApplyPlayerSpawnInfo(playerid);

	return 1;
}

// OnPlayerDeath: the fallback spawn for this death, in place of any an
// earlier death left waiting.
stock ScheduleFallbackRespawn(playerid)
{
	CancelFallbackRespawn(playerid);
	gRespawnTimer[playerid] = SetTimerEx("SpawnPlayerDelayed", RESPAWN_FALLBACK_MS, false, "i", playerid);

	return 1;
}

// The client spawns (or asks to) by itself, or is gone: no fallback.
stock CancelFallbackRespawn(playerid)
{
	if (gRespawnTimer[playerid])
	{
		KillTimer(gRespawnTimer[playerid]);
		gRespawnTimer[playerid] = 0;
	}

	gSpawnDetachTries[playerid] = 0;

	return 1;
}

public SpawnPlayerDelayed(playerid)
{
	// Only a death's fallback (and its detach retries below) spawns anybody.
	// When the client has spawned by itself since, that cancelled it, and
	// IsPlayerAlive() alone would not tell: it is false from the client's spawn
	// until its first on-foot sync.
	if (!gRespawnTimer[playerid] || !IsPlayerConnected(playerid) || IsPlayerAlive(playerid))
	{
		gRespawnTimer[playerid] = 0;
		gSpawnDetachTries[playerid] = 0;
		return 1;
	}

	// Death doesn't fire OnPlayerExitVehicle, so a player who died in a vehicle
	// is still attached to it server-side. open.mp's own SpawnPlayer() docs warn
	// it "kills the player if they are in a vehicle" (broken respawn) when called
	// like that, and RemovePlayerFromVehicle() needs a tick to actually take
	// effect, so detach first and only spawn once they're confirmed on foot.
	if (IsPlayerInAnyVehicle(playerid))
	{
		if (gSpawnDetachTries[playerid] < SPAWN_DETACH_RETRIES)
		{
			gSpawnDetachTries[playerid]++;

			RemovePlayerFromVehicle(playerid);
			gRespawnTimer[playerid] = SetTimerEx("SpawnPlayerDelayed", 250, false, "i", playerid);

			return 1;
		}

		// Out of retries, and per the note above SpawnPlayer() would kill a
		// player who is still in a vehicle -- queueing yet another respawn.
		// SetPlayerPos takes them out of it synchronously, so spawn from there.
		new
			Float: playerX,
			Float: playerY,
			Float: playerZ;

		GetPlayerPos(playerid, playerX, playerY, playerZ);
		SetPlayerPos(playerid, playerX, playerY, playerZ);
	}

	gRespawnTimer[playerid] = 0;
	gSpawnDetachTries[playerid] = 0;

	ApplyPlayerSpawnInfo(playerid);

	SpawnPlayer(playerid);

	return 1;
}

//
//  Across a gamemode restart
//

// OnGameModeExit, a gmx or the server's end: every player hears that the
// server is restarting.
stock AnnounceRestart()
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i) || IsPlayerNPC(i))
		{
			continue;
		}

		SendClientMessageLocalized(i, I18N_SERVER_RESTARTING);
		GameTextForPlayer(i, gI18nMessages[I18N_SERVER_RESTARTING_GAMETEXT][gPlayers[i][Locale]], 5000, 3);
	}

	return 1;
}

// OnGameModeExit: where every logged-in player is, for the next mode to put
// them back after a gmx (RestorePlayerAfterRestart).
stock KeepPlayersForRestart()
{
	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i) || IsPlayerNPC(i) || !gPlayers[i][IsLogged])
		{
			continue;
		}

		new
			Float: x,
			Float: y,
			Float: z,
			Float: angle;

		GetPlayerPos(i, x, y, z);
		GetPlayerFacingAngle(i, angle);

		SetPVarInt(i, PVAR_RESTART_X, _: x);
		SetPVarInt(i, PVAR_RESTART_Y, _: y);
		SetPVarInt(i, PVAR_RESTART_Z, _: z);
		SetPVarInt(i, PVAR_RESTART_ANGLE, _: angle);
		SetPVarInt(i, PVAR_RESTART_INTERIOR, GetPlayerInterior(i));
		SetPVarInt(i, PVAR_RESTART_WORLD, GetPlayerVirtualWorld(i));
		SetPVarInt(i, PVAR_RESTART_DRIVING, IsPlayerInAnyVehicle(i));
		SetPVarInt(i, PVAR_RESTART_POS, 1);
	}

	return 1;
}

stock ForgetPlayerRestartPos(playerid)
{
	DeletePVar(playerid, PVAR_RESTART_POS);
	DeletePVar(playerid, PVAR_RESTART_X);
	DeletePVar(playerid, PVAR_RESTART_Y);
	DeletePVar(playerid, PVAR_RESTART_Z);
	DeletePVar(playerid, PVAR_RESTART_ANGLE);
	DeletePVar(playerid, PVAR_RESTART_INTERIOR);
	DeletePVar(playerid, PVAR_RESTART_WORLD);
	DeletePVar(playerid, PVAR_RESTART_DRIVING);

	return 1;
}

// OnPlayerSpawn: the first spawn after a gmx puts the player back where the
// mode before left them. Their vehicle went with that mode's world, so one
// who was in one is put on the ground there (the client finds it). False,
// and nothing done, when there is no such spot.
stock bool: RestorePlayerAfterRestart(playerid)
{
	if (!GetPVarInt(playerid, PVAR_RESTART_POS))
	{
		return false;
	}

	new
		Float: x = Float: GetPVarInt(playerid, PVAR_RESTART_X),
		Float: y = Float: GetPVarInt(playerid, PVAR_RESTART_Y),
		Float: z = Float: GetPVarInt(playerid, PVAR_RESTART_Z),
		Float: angle = Float: GetPVarInt(playerid, PVAR_RESTART_ANGLE),
		bool: driving = bool: GetPVarInt(playerid, PVAR_RESTART_DRIVING);

	SetPlayerInterior(playerid, GetPVarInt(playerid, PVAR_RESTART_INTERIOR));
	SetPlayerVirtualWorld(playerid, GetPVarInt(playerid, PVAR_RESTART_WORLD));

	if (driving)
	{
		SetPlayerPosFindZ(playerid, x, y, z);
	}
	else
	{
		SetPlayerPos(playerid, x, y, z);
	}

	SetPlayerFacingAngle(playerid, angle);
	ForgetPlayerRestartPos(playerid);
	printf("[restart] %s put back at %.1f, %.1f, %.1f (interior %d)", gPlayers[playerid][Name], x, y, z, GetPlayerInterior(playerid));

	return true;
}

#include "modules/real.pwn"
#include "modules/race.pwn"
#include "modules/trucking.pwn"
#include "modules/taxi.pwn"
#include "modules/tow.pwn"
#include "modules/bribe.pwn"
#include "modules/rampage.pwn"
#include "modules/rob.pwn"
#include "modules/pizza.pwn"

stock RaisePlayerWantedLevel(playerid, killerid)
{
	if (killerid == INVALID_PLAYER_ID || !IsPlayerConnected(killerid) || killerid == playerid)
	{
		return 0;
	}

	// An NPC gunning someone down is not earning a wanted level.
	if (IsPlayerNPC(killerid))
	{
		return 0;
	}

	// The deathmatch arena is a sanctioned minigame.
	if (gDeathmatch[playerid][InGame] || gDeathmatch[killerid][InGame])
	{
		return 0;
	}

	gPlayers[killerid][WantedLevel]++;
	SetPlayerWantedLevel(killerid, gPlayers[killerid][WantedLevel]);

#if DEBUG_ENABLED
	printf("[wanted] victim=%d killer=%d -> level=%d", playerid, killerid, gPlayers[killerid][WantedLevel]);
#endif

	return 1;
}

stock HandlePlayerKeyStateChange(playerid, KEY: newkeys, KEY: oldkeys)
{
	// Robbing is about holding and releasing a key, so it needs both key sets
	// and goes ahead of the exact-match switch below.
	if (HandleRobberyKeys(playerid, newkeys, oldkeys))
	{
		return 1;
	}

	switch (newkeys)
	{
		//case KEY_SPRINT:
		case KEY_JUMP:
		{
			if (!gPlayers[playerid][SwitchedControllers])
			{
				return 1;
			}

			if (!IsPlayerInAnyVehicle(playerid) || GetVehicleModel(GetPlayerVehicleID(playerid)) != 530)
			{
				return 1;
			}

			new
				vehicleid = GetPlayerVehicleID(playerid),
				Float: vx,
				Float: vy,
				Float: vz;

			GetVehicleVelocity(vehicleid, vx, vy, vz);

			vx *= 1.125;
			vy *= 1.125;

			SetVehicleVelocity(vehicleid, vx, vy, vz);

			return 1;
		}
		case KEY_SECONDARY_ATTACK:
		{
			if (!IsPlayerInAnyVehicle(playerid))
			{
				new
					Float: x,
					Float: y,
					Float: z,
					vehicle;

				GetPlayerPos(playerid, x, y, z);
				GetVehicleWithinDistance(playerid, x, y, z, 20.0, vehicle);

				if (IsVehicleRcTram(vehicle))
				{
					PutPlayerInVehicle(playerid, vehicle, 0);
				}
			}
			else
			{
				new vehicleID = GetPlayerVehicleID(playerid);
				if (IsVehicleRcTram(vehicleID) || GetVehicleModel(vehicleID) == RC_CAM)
				{
					if (GetVehicleModel(vehicleID) == D_TRAM)
					{
						new
							Float: x,
							Float: y,
							Float: z;

						GetPlayerPos(playerid, x, y, z);
						SetPlayerPos(playerid, x + 0.5, y, z + 1.0);

						SetCameraBehindPlayer(playerid);
					}
				}
			}
		}
		case KEY_SUBMISSION:
		{
			if (gTrucking[playerid])
			{
				return AbortTruckingMission(playerid);
			}

			if (IsPlayerInTruck(playerid))
			{
				return CheckPlayerForTruckingMission(playerid);
			}

			if (gTaxiMission[playerid][Active])
			{
				return ShowTaxiMissionOptionsDialog(playerid);
			}

			if (IsPlayerInTeam(playerid, TEAM_TAXIMEN) && IsPlayerInTaxiCab(playerid))
			{
				return ShowTaxiMissionStartOptionsDialog(playerid);
			}

			if (gTowMission[playerid][Active])
			{
				return OperateTowTruck(playerid);
			}

			if (IsPlayerInTeam(playerid, TEAM_PIZZAGUYS))
			{
				if (gPizzaMission[playerid][Active])
				{
					return Pizza_ResetMinigame(playerid);
				}

				return Pizza_StartMinigame(playerid);
			}

			if (IsPlayerInTeam(playerid, TEAM_MECHANICS))
			{
				for (new i = 0; i < MAX_PLAYERS; i++)
				{
					if (!IsPlayerConnected(i) || !IsPlayerInAnyVehicle(i))
					{
						continue;
					}

					new
						Float: X,
						Float: Y,
						Float: Z,
						Float: health;

					GetPlayerPos(playerid, X, Y, Z);

					if (!IsPlayerInSphere(i, X, Y, Z, 7.5))
					{
						continue;
					}

					GetVehicleHealth(GetPlayerVehicleID(i), health);

					if (health >= 1000.0)
					{
						//SendClientMessage(playerid, COLOR_YELLOW, "[ FIX ] No need to repair this vehicle");
						continue;
					}

					SetVehicleHealth(GetPlayerVehicleID(i), 1000.0);
					RepairVehicle(GetPlayerVehicleID(i));

					SendClientMessage(i, COLOR_LIGHTGREEN, "[ FIX ] Vehicle fixed!");

					if (i == playerid)
					{
						continue;
					}

					new commission = 1500 + random(1000), stringToPrint[128];
					GivePlayerMoney(playerid, commission);

					format(stringToPrint, sizeof(stringToPrint), "[ FIX ] Vehicle fixed, commission earned: $%d", commission);

					SendClientMessage(playerid, COLOR_YELLOW, stringToPrint);
				}
			}
		}
		case KEY_YES:
		{
			ApplyAnimation(playerid, "ped", "phone_in", 4.1, false, false, false, true, 0);
			SetPlayerAttachedObject(playerid, 3, 330, 6, 0.00, 0.00, 0.05, 59.59, 60.19, -30.50, 1.02, 1.00, 1.00);

			ShowPhoneOptionsDialog(playerid);
		}
		case KEY_NO:
		{
			if (gPlayers[playerid][AdminLevel] < 4)
			{
				return 1;
			}

			if (!gPlayers[playerid][EditingMode])
			{
				return 1;
			}

			if (gPlayers[playerid][NPCRecording])
			{
				StopRecordingPlayerData(playerid);

				new
					recordName[64];
				format(recordName, sizeof(recordName), "NPC_TRACK_%s_%d", gPlayers[playerid][NPCRecordSuffix], ++gPlayers[playerid][NPCRecordNo]);

				StartRecordingPlayerData(playerid, PLAYER_RECORDING_TYPE_DRIVER, recordName);

				return SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Another NPC recording started!");
			}

			if (gRampageEdit[playerid][Active])
			{
				switch (gRampageEdit[playerid][EditType])
				{
					case RMET_PICKUP_COORDS:
					{
						new
							Float: X,
							Float: Y,
							Float: Z;

						GetPlayerPos(playerid, X, Y, Z);

						gRampageEdit[playerid][PickupCoords][CoordX] = X;
						gRampageEdit[playerid][PickupCoords][CoordY] = Y;
						gRampageEdit[playerid][PickupCoords][CoordZ] = Z;

						gRampageEdit[playerid][EditType] = RMET_NONE;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Rampage pickup poistion recorded!");
						return ShowRampageEditorMainDialog(playerid);
					}
					case RMET_NPC_COORDS_PRIMARY:
					{
						if (gRampageEdit[playerid][NPCCount] >= MAX_RAMPAGE_NPC_COUNT)
						{
							gRampageEdit[playerid][EditType] = RMET_NONE;
							SendClientMessage(playerid, COLOR_RED, "[ EDIT ] NPC limit reached for this rampage!");
							return ShowRampageEditorMainDialog(playerid);
						}

						new
							Float: X,
							Float: Y,
							Float: Z,
							npcid = gRampageEdit[playerid][NPCCount],
							missionid = gRampageEdit[playerid][MissionID];

						GetPlayerPos(playerid, X, Y, Z);

						gRampageNPCs[missionid][npcid][Primary][CoordX] = X;
						gRampageNPCs[missionid][npcid][Primary][CoordY] = Y;
						gRampageNPCs[missionid][npcid][Primary][CoordZ] = Z;

						gRampageEdit[playerid][EditType] = RMET_NPC_COORDS_SECONDARY;

						return SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Rampage NPC primary poistion recorded! Press KEY_NO again to record the secondary position");
					}
					case RMET_NPC_COORDS_SECONDARY:
					{
						new
							Float: X,
							Float: Y,
							Float: Z,
							npcid = gRampageEdit[playerid][NPCCount]++,
							missionid = gRampageEdit[playerid][MissionID];

						GetPlayerPos(playerid, X, Y, Z);

						gRampageNPCs[missionid][npcid][Set] = true;
						gRampageNPCs[missionid][npcid][Secondary][CoordX] = X;
						gRampageNPCs[missionid][npcid][Secondary][CoordY] = Y;
						gRampageNPCs[missionid][npcid][Secondary][CoordZ] = Z;

						gRampageEdit[playerid][EditType] = RMET_NONE;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Rampage NPC secondary position recorded!");
						return ShowRampageEditorMainDialog(playerid);
					}
					case RMET_WEAPON_COORDS:
					{
						if (gRampageEdit[playerid][WeaponNo] >= MAX_RAMPAGE_WEAPON_COUNT)
						{
							gRampageEdit[playerid][EditType] = RMET_NONE;
							SendClientMessage(playerid, COLOR_RED, "[ EDIT ] Weapon pickup limit reached for this rampage!");
							return ShowRampageEditorMainDialog(playerid);
						}

						new
							Float: X,
							Float: Y,
							Float: Z,
							slot = gRampageEdit[playerid][WeaponNo]++,
							missionid = gRampageEdit[playerid][MissionID];

						GetPlayerPos(playerid, X, Y, Z);

						// The slot is claimed here; the weapon dialog fills in the id (0 = random).
						gRampageWeapons[missionid][slot][Set] = true;
						gRampageWeapons[missionid][slot][WeaponID] = 0;
						gRampageWeapons[missionid][slot][Position][CoordX] = X;
						gRampageWeapons[missionid][slot][Position][CoordY] = Y;
						gRampageWeapons[missionid][slot][Position][CoordZ] = Z;

						gRampageEdit[playerid][EditType] = RMET_NONE;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Rampage weapon position recorded! Please define the weapon ID (optional)");
						return ShowRampageEditorWeaponDialog(playerid);
					}
					case RMET_HEALTH_COORDS:
					{
						if (gRampageEdit[playerid][HealthNo] >= MAX_RAMPAGE_HEALTH_POINTS_COUNT)
						{
							gRampageEdit[playerid][EditType] = RMET_NONE;
							SendClientMessage(playerid, COLOR_RED, "[ EDIT ] Health pickup limit reached for this rampage!");
							return ShowRampageEditorMainDialog(playerid);
						}

						new
							Float: X,
							Float: Y,
							Float: Z,
							healthid = gRampageEdit[playerid][HealthNo]++,
							missionid = gRampageEdit[playerid][MissionID];

						GetPlayerPos(playerid, X, Y, Z);

						gRampageHealthPoints[missionid][healthid][Set] = true;
						gRampageHealthPoints[missionid][healthid][Position][CoordX] = X;
						gRampageHealthPoints[missionid][healthid][Position][CoordY] = Y;
						gRampageHealthPoints[missionid][healthid][Position][CoordZ] = Z;

						gRampageEdit[playerid][EditType] = RMET_NONE;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Rampage health point poistion recorded!");
						return ShowRampageEditorMainDialog(playerid);
					}
					default:
					{
						return 1;
					}
				}
			}

			if (gPlayerRaceEdit[playerid][ID])
			{
				switch (gPlayerRaceEdit[playerid][EditType])
				{
					case RACE_EDITOR_NONE:
					{}
					case RACE_EDITOR_START_COORDS:
					{
						new
							Float: X,
							Float: Y,
							Float: Z;

						GetPlayerPos(playerid, X, Y, Z);

						gPlayerRaceEdit[playerid][Start][CoordX] = X;
						gPlayerRaceEdit[playerid][Start][CoordY] = Y;
						gPlayerRaceEdit[playerid][Start][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Start coords recorded!");
						return ShowRaceEditorOptionsDialog(playerid, gPlayerRaceEdit[playerid][ID]);
					}
					case RACE_EDITOR_TRACK_COORDS:
					{
						new
							Float: X,
							Float: Y,
							Float: Z;

						GetPlayerPos(playerid, X, Y, Z);

						new
							coord_no = gPlayerRaceEdit[playerid][EditTrackCoordNo],
							stringToPrint[128];

						if (coord_no >= MAX_RACE_CP)
						{
							SendClientMessage(playerid, COLOR_RED, "[ EDIT ] Max track coords count reached!");
							return ShowRaceEditorOptionsDialog(playerid, gPlayerRaceEdit[playerid][ID]);
						}

						gPlayerRaceEditTrackCoords[playerid][coord_no][CoordX] = X;
						gPlayerRaceEditTrackCoords[playerid][coord_no][CoordY] = Y;
						gPlayerRaceEditTrackCoords[playerid][coord_no][CoordZ] = Z;

						gPlayerRaceEdit[playerid][EditTrackCoordNo]++;

						format(stringToPrint, sizeof(stringToPrint), "[ EDIT ] Track coords no. %d recorded!", coord_no);
						SendClientMessage(playerid, COLOR_LIGHTGREEN, stringToPrint);

						return ShowRaceEditorOptionsDialog(playerid, gPlayerRaceEdit[playerid][ID]);
					}
				}
			}

			if (gPropertyEdit[playerid][ID])
			{
				new
					Float: X,
					Float: Y,
					Float: Z,
					Float: R;

				GetPlayerPos(playerid, X, Y, Z);

				switch (gPropertyEdit[playerid][EditingMode])
				{
					case PREDIT_SPAWN_POINT:
					{
						gPropertyEdit[playerid][CoordsSpawn][CoordX] = X;
						gPropertyEdit[playerid][CoordsSpawn][CoordY] = Y;
						gPropertyEdit[playerid][CoordsSpawn][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Spawn coords recorded!");
						gPropertyEdit[playerid][EditingMode] = PREDIT_NONE;

						return ShowPropertyEditDialogMain(playerid);
					}
					case PREDIT_ENTRANCE_POINT:
					{
						gPropertyEdit[playerid][CoordsEntrance][CoordX] = X;
						gPropertyEdit[playerid][CoordsEntrance][CoordY] = Y;
						gPropertyEdit[playerid][CoordsEntrance][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Entrance coords recorded!");
						gPropertyEdit[playerid][EditingMode] = PREDIT_NONE;

						return ShowPropertyEditDialogMain(playerid);
					}
					case PREDIT_OFFER_POINT:
					{
						gPropertyEdit[playerid][CoordsOffer][CoordX] = X;
						gPropertyEdit[playerid][CoordsOffer][CoordY] = Y;
						gPropertyEdit[playerid][CoordsOffer][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Offer coords recorded!");
						gPropertyEdit[playerid][EditingMode] = PREDIT_NONE;

						return ShowPropertyEditDialogMain(playerid);
					}
					case PREDIT_MONEY_POINT:
					{
						gPropertyEdit[playerid][CoordsMoney][CoordX] = X;
						gPropertyEdit[playerid][CoordsMoney][CoordY] = Y;
						gPropertyEdit[playerid][CoordsMoney][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Money coords recorded!");
						gPropertyEdit[playerid][EditingMode] = PREDIT_NONE;

						return ShowPropertyEditDialogMain(playerid);
					}
					case PREDIT_SHIRT_POINT:
					{
						if (!gPropertyEdit[playerid][CustomInterior])
						{
							SendClientMessage(playerid, COLOR_RED, "[ EDIT ] Shirt coords are automatic when the property has no custom interior!");
							return ShowPropertyEditDialogMain(playerid);
						}

						gPropertyEdit[playerid][CoordsShirt][CoordX] = X;
						gPropertyEdit[playerid][CoordsShirt][CoordY] = Y;
						gPropertyEdit[playerid][CoordsShirt][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Shirt coords recorded!");
						gPropertyEdit[playerid][EditingMode] = PREDIT_NONE;

						return ShowPropertyEditDialogMain(playerid);
					}
					case PREDIT_VEHICLE_POINT:
					{
						GetPlayerFacingAngle(playerid, R);

						gPropertyEdit[playerid][CoordsVehicle][CoordX] = X;
						gPropertyEdit[playerid][CoordsVehicle][CoordY] = Y;
						gPropertyEdit[playerid][CoordsVehicle][CoordZ] = Z;
						gPropertyEdit[playerid][CoordsVehicle][CoordR] = R;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Vehicle coords recorded!");
						gPropertyEdit[playerid][EditingMode] = PREDIT_NONE;

						return ShowPropertyEditDialogMain(playerid);
					}
					default:
					{
						return 1;
					}
				}
			}

			if (gBribeEdit[playerid][Type] != BREDIT_NONE)
			{
				new
					Float: X,
					Float: Y,
					Float: Z;

				GetPlayerPos(playerid, X, Y, Z);

				switch (gBribeEdit[playerid][Type])
				{
					case BREDIT_NEW:
					{
						gBribeEdit[playerid][CoordX] = X;
						gBribeEdit[playerid][CoordY] = Y;
						gBribeEdit[playerid][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Bribe pickup coords presaved!");
						return ShowBribeEditorNoteDialog(playerid);
					}
					case BREDIT_DELETE:
					{
						return 1;
					}
					default:
					{
						return 1;
					}
				}
			}

			if (gTruckingEdit[playerid][ID])
			{
				new
					Float: X,
					Float: Y,
					Float: Z,
					Float: R;

				GetPlayerPos(playerid, X, Y, Z);

				switch (gTruckingEdit[playerid][EditType])
				{
					case TREDIT_CHECKPOINT:
					{
						gTruckingEdit[playerid][LocationCheckpoint][CoordX] = X;
						gTruckingEdit[playerid][LocationCheckpoint][CoordY] = Y;
						gTruckingEdit[playerid][LocationCheckpoint][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Checkpoint coords recorded!");
						return ShowTruckingEditorOptionsDialog(playerid);
					}
					case TREDIT_INFO_PICKUP:
					{
						gTruckingEdit[playerid][LocationInfoPickup][CoordX] = X;
						gTruckingEdit[playerid][LocationInfoPickup][CoordY] = Y;
						gTruckingEdit[playerid][LocationInfoPickup][CoordZ] = Z;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Info pickup coords recorded!");
						return ShowTruckingEditorOptionsDialog(playerid);
					}
					case TREDIT_TRUCK:
					{
						GetPlayerFacingAngle(playerid, R);

						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordX] = X;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordY] = Y;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordZ] = Z;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordR] = R;

						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Type] = Truck;
						gTruckingVehiclesIndex++;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Truck vehicle coords recorded!");
						return ShowTruckingEditorOptionsDialog(playerid);
					}
					case TREDIT_GAS:
					{
						GetPlayerFacingAngle(playerid, R);

						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordX] = X;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordY] = Y;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordZ] = Z;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordR] = R;

						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Type] = Gas;
						gTruckingVehiclesIndex++;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Gas trailer vehicle coords recorded!");
						return ShowTruckingEditorOptionsDialog(playerid);
					}
					case TREDIT_FREIGHT:
					{
						GetPlayerFacingAngle(playerid, R);

						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordX] = X;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordY] = Y;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordZ] = Z;
						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Location][CoordR] = R;

						gTruckingVehicles[playerid][gTruckingVehiclesIndex][Type] = Freight;
						gTruckingVehiclesIndex++;

						SendClientMessage(playerid, COLOR_LIGHTGREEN, "[ EDIT ] Freight trailer vehicle coords recorded!");
						return ShowTruckingEditorOptionsDialog(playerid);
					}
					default:
					{
						return 1;
					}
				}
			}
		}
	}

	return 1;
}

stock ResetPlayerState(playerid)
{
	// Reset the auth status for a new player.
	gPlayers[playerid][IsLogged] = false;
	gPlayers[playerid][TeamID] = TEAM_NONE;

	// Not the failed drugz load of whoever had this slot before
	gPlayers[playerid][DrugsLoadFailed] = false;

	// Not the level of whoever had this slot before: the login loads the own one
	gPlayers[playerid][AdminLevel] = 0;

	gPlayers[playerid][InMinigame] = false;
	gPlayers[playerid][SwitchedControllers] = false;

	// Reset the deathmatch states.
	gDeathmatch[playerid][IsRegistered] = false;
	gDeathmatch[playerid][InGame] = false;
	gDeathmatch[playerid][Score] = 0;

	// Reset the drug mission
	gDrugMission[playerid][Active] = false;
	TextDrawHideForPlayer(playerid, gDrugMission[playerid][InfoText]);

	// Reset trucking
	gTrucking[playerid] = false;
	gPlayerMissions[playerid][TimeElapsed] = 0;
	gPlayerMissions[playerid][Earned] = 0;
	gPlayerMissions[playerid][DoneCount] = 0;
	TextDrawHideForPlayer(playerid, gMissionInfoText[playerid]);

	// Reset towing
	gTowMission[playerid][TruckID] = INVALID_VEHICLE_ID;
	gTowMission[playerid][TowedID] = INVALID_VEHICLE_ID;
	gTowMission[playerid][Active] = false;
	TextDrawHideForPlayer(playerid, gTowMissionText[playerid]);

	// Reset racing
	gPlayerRace[playerid][IsRegistered] = false;
	gPlayerRace[playerid][TimeElapsed] = 0;
	TextDrawHideForPlayer(playerid, gRaceInfoText[playerid]);

	// Combat mission
	gCombatMission[playerid][Active] = false;

	// Taxi mission
	gTaxiMission[playerid][Active] = false;

	// NPC taxi call and ride
	ResetTaxiPassenger(playerid);

	// Rob mission
	gRobMission[playerid][Active] = false;
	gRobMission[playerid][Robbing] = false;
	gRobMission[playerid][PropertyArrayID] = INVALID_PROPERTY_ID;

	// The previous player's zones went away with their pool, nothing to destroy
	gRealZoneCount[playerid] = 0;

	// Reset locale to English
	gPlayers[playerid][Locale] = LOCALE_EN;

	// Classic HUD layout until the account data says otherwise
	gPlayers[playerid][HDVersion] = false;

	gPlayers[playerid][NPCRecording] = false;
	gPlayers[playerid][NPCRecordNo] = 0;

	ResetSpectateState(playerid);

	ResetPlayerQuests(playerid);

	// Weapon ledger + anticheat warnings
	ResetAntiCheatState(playerid);

	return 1;
}

#include "modules/quest.pwn"

stock SetPlayerTeamEx(playerid, teamid)
{
	ResetPlayerWeapons(playerid);

	for (new i = 0; i < MAX_TEAM_WEAPONS; i++)
	{
		KillTimer(_: gPlayers[playerid][OnDeathGunsTimer][i]);

		if (gTeams[teamid][Weapons][i] && gTeams[teamid][Ammo][i])
		{
			gPlayers[playerid][OnDeathGunsTimer][i] = Timer: SetTimerEx("GivePlayerWeaponEx", 2000, false, "iiii", playerid, i, gTeams[teamid][Weapons][i], gTeams[teamid][Ammo][i]);
		}
	}

	SetPlayerColor(playerid, gTeams[teamid][Color]);
	SetPlayerTeam(playerid, gTeams[teamid][ID]);

	gPlayers[playerid][TeamID] = PLAYER_TEAM: gTeams[teamid][ID];

	// After the team is assigned, so the spawn info refresh inside picks it up.
	SetPlayerSkinEx(playerid, gTeams[teamid][Skins][random(5)]);

	new
		stringToPrint[128];

	format(stringToPrint, sizeof(stringToPrint), "[ TEAM ] Player %s joined the %s team!", gPlayers[playerid][Name], gTeams[teamid][TeamName]);
	SendClientMessageToAll(COLOR_YELLOW, stringToPrint);

	if (gPlayers[playerid][TeamID] == TEAM_ROBBERS)
	{
		SendClientMessageLocalized(playerid, I18N_ROB_TEAM_HINT);
	}

	FireQuestEvent(playerid, QUEST_EVT_TEAM_JOINED);

	SavePlayerData(playerid);

	RedrawRealZonesForAll();

	return 1;
}

stock SendWelcomeMessage(playerid)
{
	new
		stringToPrint[256];

	// Send a welcome text to the connecting new player.
	SendClientMessage(playerid, COLOR_INVISIBLE, "");
	SendClientMessageLocalized(playerid, I18N_WELCOME_MESSAGE);

	format(stringToPrint, sizeof(stringToPrint), "%s",
		"{FFD700}CrazyRaceLife2{FFFFFF} (CRL2) SA:MP/open.mp Freeroam Gamemode"
	);
	SendClientMessage(playerid, COLOR_GREY, stringToPrint);
	format(stringToPrint, sizeof(stringToPrint), "%s%s, %s",
		"Credits: {00FF00}",
		GAMEMODE_CREDITS_OG,
		GAMEMODE_CREDITS_NEW
	);
	SendClientMessage(playerid, COLOR_GREY, stringToPrint);
	format(stringToPrint, sizeof(stringToPrint), "%s%d.%d.%d (%s)",
		"Version: {FFD700}",
		CRAZY_RACE_LIFE_2_VERSION_MAJOR,
		CRAZY_RACE_LIFE_2_VERSION_MINOR,
		CRAZY_RACE_LIFE_2_VERSION_PATCH,
		SAMPCTL_BUILD_COMMIT_SHORT
	);
	SendClientMessage(playerid, COLOR_GREY, stringToPrint);
	SendClientMessage(playerid, COLOR_INVISIBLE, "");

	return 1;
}

stock BroadcastPlayerConnected(const playerName[MAX_PLAYER_NAME])
{
	if (!strlen(playerName))
	{
		return 0;
	}

	new
		stringToPrint[128];

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i))
		{
			continue;
		}

		GetLocalizedString(i, I18N_PLAYER_CONNECTED_FMT, stringToPrint, sizeof(stringToPrint));
		format(stringToPrint, sizeof(stringToPrint), stringToPrint, playerName);
		SendClientMessage(i, COLOR_GREY, stringToPrint);
	}

	return 1;
}

stock PreloadAnimLibs(playerid)
{
	if (playerid >= MAX_PLAYERS)
	{
		return 0;
	}

	PreloadAnimLib(playerid, "CARRY");
	PreloadAnimLib(playerid, "SHOP");
	PreloadAnimLib(playerid, "DEALER");
	PreloadAnimLib(playerid, "FOOD");
	PreloadAnimLib(playerid, "PED");
	PreloadAnimLib(playerid, "BAR");

	return 1;
}

stock bool: CheckPlayerID(playerid)
{
	if (playerid < 0 || playerid >= MAX_PLAYERS || !IsPlayerConnected(playerid))
	{
		return false;
	}

	return true;
}

stock bool: HasPlayerAdminLevel(playerid, level = 1)
{
	if (!CheckPlayerID(playerid))
	{
		return false;
	}

	if (IsPlayerAdmin(playerid))
	{
		return true;
	}

	return gPlayers[playerid][AdminLevel] >= level;
}

stock bool: IsPlayerLogged(playerid)
{
	if (!CheckPlayerID(playerid))
	{
		return false;
	}

	return gPlayers[playerid][IsLogged];
}

stock bool: IsPlayerInAnyTeam(playerid)
{
	if (!CheckPlayerID(playerid))
	{
		return false;
	}

	return gPlayers[playerid][TeamID] > PLAYER_TEAM: 0;
}

stock bool: IsPlayerTeamMatch(playerid, otherid)
{
	if (!CheckPlayerID(playerid) || !CheckPlayerID(otherid))
	{
		return false;
	}

	if (!gPlayers[playerid][TeamID] || !gPlayers[otherid][TeamID])
	{
		return false;
	}

	return gPlayers[playerid][TeamID] == gPlayers[otherid][TeamID];
}

stock SetPlayerAttachedObjectCoords(playerid, Float: fOffsetX, Float: fOffsetY, Float: fOffsetZ, Float: fRotX, Float: fRotY, Float: fRotZ, Float: fScaleX, Float: fScaleY, Float: fScaleZ)
{
	if (!CheckPlayerID(playerid))
	{
		return 0;
	}

	gPlayerAO[playerid][Offset][CoordX] = fOffsetX;
	gPlayerAO[playerid][Offset][CoordY] = fOffsetY;
	gPlayerAO[playerid][Offset][CoordZ] = fOffsetZ;
	gPlayerAO[playerid][Rotation][CoordX] = fRotX;
	gPlayerAO[playerid][Rotation][CoordY] = fRotY;
	gPlayerAO[playerid][Rotation][CoordZ] = fRotZ;
	gPlayerAO[playerid][Scale][CoordX] = fScaleX;
	gPlayerAO[playerid][Scale][CoordY] = fScaleY;
	gPlayerAO[playerid][Scale][CoordZ] = fScaleZ;

	return 1;
}

stock SetPlayerAttachedObjectEx(playerid, index, modelid, boneid)
{
	new
		Float: fOffsetX = gPlayerAO[playerid][Offset][CoordX],
		Float: fOffsetY = gPlayerAO[playerid][Offset][CoordY],
		Float: fOffsetZ = gPlayerAO[playerid][Offset][CoordZ],
		Float: fRotX = gPlayerAO[playerid][Rotation][CoordX],
		Float: fRotY = gPlayerAO[playerid][Rotation][CoordY],
		Float: fRotZ = gPlayerAO[playerid][Rotation][CoordZ],
		Float: fScaleX = gPlayerAO[playerid][Scale][CoordX],
		Float: fScaleY = gPlayerAO[playerid][Scale][CoordY],
		Float: fScaleZ = gPlayerAO[playerid][Scale][CoordZ];

	SetPlayerAttachedObject(playerid, index, modelid, boneid, fOffsetX, fOffsetY, fOffsetZ, fRotX, fRotY, fRotZ, fScaleX, fScaleY, fScaleZ);

	return 1;
}

stock bool: CheckTeamPickup(playerid, pickupid)
{
	for (new i = 0; i < MAX_TEAMS; i++)
	{
		for (new j = 0; j < MAX_TEAM_PICKUPS; j++)
		{
			if (pickupid == _: gTeams[i][Pickups][j] && !gPlayers[playerid][TeamMenuShown])
			{
				gPlayers[playerid][TeamMenuShown] = true;

				return bool: ShowMenuForPlayer(Menu:gTeams[i][Menus][0], playerid);
			}
		}
	}

	return false;
}
