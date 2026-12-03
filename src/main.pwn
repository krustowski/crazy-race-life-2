/*
 *   
 *    d8888888b 88888888b d8888888b 888888888 8888 8888 88888888b d8888888b d8888888b d8888888b 8888 8888 8888888b d8888888b d8888888b
 *    888888888 888888888 888888888 888888888 8888 8888 888888888 888888888 888888888 888888888 8888 8888 88888888 888888888 888888888
 *    8888 8888 8888 8888      8888     d888P 8888 8888 8888 8888      8888 8888 8888 8888 8888 8888      8888     8888 8888      8888
 *    8888      8888888P  d88888888   d888P   8888 8888 8888888P  d88888888 8888      888888888 8888 8888 8888888P 888888888 d88888888
 *    8888 8888 8888 888b 8888 8888 d888P     8888 8888 8888 888b 8888 8888 8888 8888 8888      8888 8888 8888     8888      8888
 *    888888888 8888 8888 888888888 888888888 888888888 8888 8888 888888888 888888888 888888888 8888 8888 8888     888888888 888888888
 *    Y8888888P 8888 8888 Y88888888 888888888 Y88888888 8888 8888 Y88888888 Y8888888P Y8888888P 8888 8888 8888     Y8888888P Y8888888P
 *                                                 8888      8888                               8888
 *                                            d88888888      888888888b                         888888888
 *                                            88888888P      Y888888888                         888888888

 *  CrazyRaceLife2 (CRL2) SA:MP/open.mp Gamemode

 *  Created: 	Jan 2025 (extends legacy CRL gamemode (2008-2010))
 *  Credits: 	krusty, kompry, DRaGsTeR, amdulka, cranyy, neosung, tack
 *  Language:	EN, CZ, BS
 *  Version: 	0.13

 */

#include "support/includes.pwn"

main()
{
	PrintAsciiLogoToLogs();
	printf(" ");
	printf(" * Starting up...");
}

public OnGameModeInit()
{
	// Show the release version in the server browser / query (e.g. "CrazyRaceLife2 v0.13.0").
	new modeText[32];
	format(modeText, sizeof(modeText), "%s v%d.%d.%d", GAMEMODE_NAME,
			CRAZY_RACE_LIFE_2_VERSION_MAJOR,
			CRAZY_RACE_LIFE_2_VERSION_MINOR,
			CRAZY_RACE_LIFE_2_VERSION_PATCH
	      );
	SetGameModeText(modeText);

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

	// What a restart waits for (tmp/r2-qemu/samp.sh).
	printf(" * Up and running.");

	return 1;
}

public OnGameModeExit()
{
	PrintAsciiLogoToLogs();
	printf(" ");
	printf(" * Shutting down...");

	KillTimers();

	// A gmx or the server's end. Everyone hears it and is saved now, while
	// the database is open: the server disconnects nobody before this (and
	// after a gmx not at all), so OnPlayerDisconnect would save into a closed
	// one. After a gmx the players still here come back logged in, where they
	// were (ResumePlayerAfterRestart, RestorePlayerAfterRestart).
	AnnounceRestart();
	BatchSavePlayerData();
	SaveRealEstateData();
	KeepPlayersForRestart();

	SaveGasStationData();

	if (DB_Close(gDbConnectionHandle))
	{
		gDbConnectionHandle = DB: 0;
	}

	return 1;
}

public OnPlayerConnect(playerid)
{
	new 
		playerNameRaw[MAX_PLAYER_NAME], 
		playerName[MAX_PLAYER_NAME], 
		stringToPrint[128];

	ResetPlayerState(playerid);

	// Text inits.
	AddTexts(playerid);

	// Fetch player's name and print it out to outhers online.
	GetPlayerName(playerid, playerNameRaw, sizeof(playerNameRaw));
	SanitizeString(playerNameRaw, playerName, MAX_PLAYER_NAME);
	//SetPlayerName(playerid, playerName);
	gPlayers[playerid][Name] = playerName;

	if (IsPlayerNPC(playerid) || NPC_IsValid(playerid))
	{
		SpawnPlayer(playerid);
		return 1;
	}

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

	SetTimerEx("SendMessageToWebhook", 250, false, "isi", playerid, "connected", -1);

	// Send a welcome text to the connecting new player.
	SendClientMessage(playerid, COLOR_INVISIBLE, "");
	SendClientMessageLocalized(playerid, I18N_WELCOME_MESSAGE);
	//GetLocalizedString(playerid, I18N_WELCOME_MESSAGE_VERSION_FMT, stringToPrint, sizeof(stringToPrint));

	format(stringToPrint, sizeof(stringToPrint), "%s",
			"{FFD700}CrazyRaceLife2{FFFFFF} (CRL2)"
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

	if (!IsPlayerUsingOmp(playerid))
	{
		SendClientMessage(playerid, COLOR_RED, "[ CLIENT ] You don't seem to be using the openMP launcher, some game features may not be available for you. Please visit https://open.mp to get it.");
	}

	PreloadAnimLib(playerid, "CARRY");
	PreloadAnimLib(playerid, "SHOP");
	PreloadAnimLib(playerid, "DEALER");
	PreloadAnimLib(playerid, "FOOD");
	PreloadAnimLib(playerid, "PED");
	PreloadAnimLib(playerid, "BAR");

	// Without this the client spawns at (0.0, 0.0, 3.1): it never went through
	// class selection, so it has no spawn info to work from.
	ApplyPlayerSpawnInfo(playerid);
	SpawnPlayer(playerid);

	// Ask the user to login/register.
	gPlayers[playerid][LoginAttempts] = 0;

	if (IsPlayerConnected(playerid)) 
	{
		//ShowAuthDialog(playerid);
		gPlayers[playerid][LoginTimer] = Timer: SetTimerEx("ShowAuthDialog", 500, false, "i", playerid);
	}

	return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
	// NPCs can be spectated too.
	StopSpectatorsOf(playerid);

	if (IsPlayerNPC(playerid) || NPC_IsValid(playerid))
	{
		return 1;
	}

	StopAudioStreamForPlayer(playerid);
	gPlayers[playerid][Listening] = false;
	gPlayers[playerid][AFK] = false;

	// Drop any /kill or respawn still waiting on a timer, so it cannot fire
	// against whoever takes this slot next.
	gKillDetachTries[playerid] = 0;
	CancelFallbackRespawn(playerid);

	gLastPickupID[playerid] = 0;
	gLastPickupTick[playerid] = 0;

	// Hide the vehicle velocity game text.
	TextDrawHideForPlayer(playerid, gVehicleStatesText[playerid]);

	KillTimer(_: gPlayers[playerid][LoginTimer]);
	//KillTimer(_: gPlayerRace[playerid]);
	KillTimer(_: gPlayerMissions[playerid][TimerElapsed]);
	KillTimer(_: gPlayerMissions[playerid][TimerAttachedCheck]);

	Race_AbortMinigame(playerid);

	AbortTruckingMission(playerid);
	AbortTowMission(playerid);
	AbortPlayerTaxiMission(playerid);
	AbortCombatMission(playerid, false);
	AbortRampageMission(playerid);
	ResetRampageEditor(playerid);
	AbortRobMission(playerid);

	AbortPlayerDrugMission(playerid);

	ResetTaxiPassenger(playerid);

	// Save player's data and set such player to unauthorized.
	if (reason == 1 || reason == 2)
	{
		SavePlayerData(playerid);
	}

	gPlayers[playerid][IsLogged] = false;

	//SendDeathMessage(playerid, INVALID_PLAYER_ID, 201);

	SetTimerEx("SendMessageToWebhook", 250, false, "isi", playerid, "disconnected", reason);

	new 
		stringToPrint[128];

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i))
		{
			continue;
		}

		// Hotfix for the i18n message enum
		if (reason < 0 || reason > 2)
		{
			reason = 3;
		}

		GetLocalizedString(i, I18N_PLAYER_DISCONNECT_CRASH + reason, stringToPrint, sizeof(stringToPrint));
		format(stringToPrint, sizeof(stringToPrint), stringToPrint, gPlayers[playerid][Name]);
		SendClientMessage(i, COLOR_GREY, stringToPrint);
	}

	return 1;
}

public OnPlayerRequestClass(playerid, classid)
{
#pragma unused classid
	if (gPlayers[playerid][IsLogged])
	{
		// Refresh first: skin, team and spawn point can all have changed since
		// login (joining a team, /skin, moving house), and this is the only
		// spawn on the respawn path, so stale info would show as the old skin
		// or the old position on every death. The client asking means it has
		// finished dying, so the fallback spawn must not follow this one.
		CancelFallbackRespawn(playerid);
		ApplyPlayerSpawnInfo(playerid);
		SpawnPlayer(playerid);
	}

	return 1;
}

public OnPlayerRequestSpawn(playerid)
{
	if (!gPlayers[playerid][IsLogged])
	{
		return 0;
	}

	// Returning 1 is what lets the spawn go ahead: calling SpawnPlayer() here
	// as well spawns them a second time, and that spawn makes the client ask
	// again, which is the repeating "Loading..." screen problem pathway.
	return 1;
}

public OnPlayerSpawn(playerid)
{
	// Spawned, however: a fallback spawn still waiting would spawn a live
	// player, which makes the client reload the world.
	CancelFallbackRespawn(playerid);

	if (IsPlayerNPC(playerid) || NPC_IsValid(playerid))
	{
		NPC_SetSkin(playerid, 89);
		NPC_SetInvulnerable(playerid, false);

		// Hide the marker for others
		SetPlayerColor(playerid, 0xFFFFFF00);

		return 1;
	}

	if (!gPlayers[playerid][IsLogged])
	{
		TogglePlayerControllable(playerid, false);
		return 1;
	}

	// Restore health here rather than in OnPlayerDeath: at this point the client
	// has finished dying and agrees the player is alive again.
	SetPlayerHealth(playerid, 100.0);

	SetPlayerSkin(playerid, gPlayers[playerid][Skin]);

	// Set the player back to the deathmatch area if is set in game.
	if (gDeathmatch[playerid][InGame])
	{
		ResetPlayerDeathmatchState(playerid);
		return 1;
	}

	if (gPlayers[playerid][TeamID])
	{
		new 
			teamid = _: (gPlayers[playerid][TeamID] - PLAYER_TEAM: 1);

		SetPlayerColor(playerid, gTeams[teamid][Color]);

		ResetPlayerWeapons(playerid);

		for (new i = 0; i < MAX_TEAM_WEAPONS; i++)
		{
			KillTimer(_: gPlayers[playerid][OnDeathGunsTimer][i]);

			if (gTeams[teamid][Weapons][i] && gTeams[teamid][Ammo][i])
			{
       				gPlayers[playerid][OnDeathGunsTimer][i] = Timer: SetTimerEx("GivePlayerWeaponEx", 2000, false, "i,i,i,i", playerid, i, gTeams[teamid][Weapons][i], gTeams[teamid][Ammo][i]);
			}
		}
	}

	if (gPlayers[playerid][InsideProperty])
	{
		DestroyPropertyInterior(playerid);
		gPlayers[playerid][InsideProperty] = false;
	}

	// Back after a gamemode restart: where the mode before left them.
	if (RestorePlayerAfterRestart(playerid))
	{
		return 1;
	}

	// An admin leaving spectate mode goes back to where they started it.
	if (FinishSpectateReturn(playerid))
	{
		return 1;
	}

	// Respawn at player's house.
	if (gPlayers[playerid][SpawnPoint])
	{
		if (SpawnPlayerAtProperty(playerid))
		{
			return 1;
		}
	}

	// Default location to spawrn a player (LV pyramid top).
	//SetPlayerPos(playerid, 2323.73, 1283.18, 97.60);
	SetPlayerPos(playerid, SPAWN_DEFAULT_X, SPAWN_DEFAULT_Y, SPAWN_DEFAULT_Z);

	return 1;
}

public OnNPCCreate(npcid)
{
	// Timer to spawn the NPC after creation
	SetTimerEx("Race_SpawnNPC", 100, false, "i", npcid);
	SetTimerEx("Taxi_SpawnNPC", 200, false, "i", npcid);
	SetTimerEx("Truck_SpawnNPC", 300, false, "i", npcid);

	return 1;
}

public OnNPCSpawn(npcid)
{
	new 
		raceIdx = GetRaceIndexByNPC(npcid),
		taxiIdx = GetTaxiIndexByNPC(npcid),
		truckIdx = GetTruckIndexByNPC(npcid);

	if (raceIdx != -1 && gRaceVehicle[raceIdx] != INVALID_VEHICLE_ID)
	{
		NPC_SetSkin(npcid, RACE_NPC_SKIN);
		NPC_PutInVehicle(npcid, gRaceVehicle[raceIdx], DRIVER_SEAT);
		SetPlayerColor(npcid, RACE_NPC_MARKER_COLOR);

		// Timer of 1 second before starting playback
		SetTimerEx("Race_StartInitialPlayback", 1000, false, "i", npcid);
	}

	if (taxiIdx != -1 && gTaxiVehicle[taxiIdx] != INVALID_VEHICLE_ID)
	{
		NPC_SetSkin(npcid, TAXI_NPC_SKIN);
		NPC_PutInVehicle(npcid, gTaxiVehicle[taxiIdx], DRIVER_SEAT);
		SetPlayerColor(npcid, TAXI_NPC_MARKER_COLOR);

		// Timer of 1 second before starting playback
		SetTimerEx("Taxi_StartInitialPlayback", 1000, false, "i", npcid);

		// #if TRAIN_DEBUG
		// printf("[TRAIN NPC]: Driver of train %s spawned, putting in vehicle", TrainStationNames[trainIdx]);
		// #endif
	}

	if (truckIdx != -1 && gTruckVehicle[truckIdx] != INVALID_VEHICLE_ID)
	{
		NPC_SetSkin(npcid, TRUCK_NPC_SKIN);
		NPC_PutInVehicle(npcid, gTruckVehicle[truckIdx], DRIVER_SEAT);
		SetPlayerColor(npcid, TRUCK_NPC_MARKER_COLOR);

		// Timer of 1 second before starting playback
		SetTimerEx("Truck_StartInitialPlayback", 1000, false, "i", npcid);

		// #if TRAIN_DEBUG
		// printf("[TRAIN NPC]: Driver of train %s spawned, putting in vehicle", TrainStationNames[trainIdx]);
		// #endif
	}

	return 1;
}

public OnNPCPlaybackEnd(npcid, recordid)
{
	RaceNPC_StartNextPlayback(npcid);
	TaxiNPC_StartNextPlayback(npcid);
	TruckNPC_StartNextPlayback(npcid);

	return 1;
}

public OnNPCRespawn(npcid)
{
	new
		missionid,
		npcindex,
		ownerid = FindRampageNPC(npcid, missionid, npcindex);

	if (ownerid == INVALID_PLAYER_ID)
	{
		return 1;
	}

	// A respawn hands the NPC a fresh weapon; arming sets that weapon's
	// accuracy too, so it never fires at the component's default aim.
	ArmRampageNPC(npcid);
	RampageNPCEngage(npcid, ownerid);

	return 1;
}

public OnNPCDeath(npcid, killerid, WEAPON:reason)
{
	// No killer (fall, drowning, explosion) arrives as INVALID_PLAYER_ID and
	// must not be used as an array index.
	new
		bool: hasKiller = (killerid != INVALID_PLAYER_ID && killerid < MAX_PLAYERS),
		bool: killerIsNPC = (hasKiller && (NPC_IsValid(killerid) || IsPlayerNPC(killerid)));

	new
		missionid,
		npcindex,
		ownerid = FindRampageNPC(npcid, missionid, npcindex);

	if (ownerid != INVALID_PLAYER_ID)
	{
		// A mission NPC comes back in place: slowly when its own player got
		// it, fast for crossfire, other players or no killer. The killer is
		// left alone; it is alive, and a respawn would only re-arm it.
		new
			recreateDelay = (killerid == ownerid) ? RAMPAGE_RECREATE_DELAY_OWNER_KILL : RAMPAGE_RECREATE_DELAY_CROSSFIRE;

		SetTimerEx("RecreateRampageNPC", recreateDelay, false, "iii", ownerid, missionid, npcindex);

		return 1;
	}

	// A combat gunman stays down whoever got him, crossfire from another
	// gunman included: the respawn below would stand him back up where he
	// fell, no longer shooting, and leave him there for the rest of the
	// mission.
	new
		bool: combatNPC = bool: ReleaseCombatNPC(npcid);

	if (killerIsNPC && !combatNPC)
	{
		// A bystander NPC caught a stray bullet: bring it back as it was.
		// Only mission NPCs fight, so nobody gets aimed at anyone here.
		NPC_Respawn(npcid);

		return 1;
	}

	NPC_Destroy(npcid);

	if (hasKiller && !killerIsNPC)
	{
		AbortPlayerTaxiMission(killerid);
	}

	return 1;
}


public OnPlayerDeath(playerid, killerid, WEAPON: reason)
{
	SendDeathMessage(killerid, playerid, _: reason);

	// Hide velocity meters.
	TextDrawHideForPlayer(playerid, gVehicleStatesText[playerid]);

	// Deliberately ahead of the early returns below, so a kill still counts
	// while the killer is on a rampage or combat mission. The helper decides
	// which kills qualify.
	RaisePlayerWantedLevel(playerid, killerid);

	if (gDeathmatch[playerid][InGame] && playerid != killerid && killerid != INVALID_PLAYER_ID)
	{
		// Increment the killer's score.
		gDeathmatch[killerid][Score]++;

		return ResetPlayerDeathmatchState(playerid);
	}

	AbortRampageMission(playerid); 

	if (IsPlayerConnected(killerid) && gRampageMission[killerid][Active])
	{
		gRampageMission[killerid][KilledCount]++;

		if (IsPlayerNPC(playerid))
		{
			return 1;
		}
	}

	if (gCombatMission[playerid][Active])
	{
		gCombatMission[playerid][Dead] = true;
		AbortCombatMission(playerid, false);
	}

	AbortTruckingMission(playerid);
	AbortTowMission(playerid);
	AbortPlayerTaxiMission(playerid);
	AbortRobMission(playerid);

	Race_AbortMinigame(playerid);

	CreateDeathMoneyPickup(playerid);

	if (killerid != INVALID_PLAYER_ID && IsPlayerConnected(killerid) && killerid != playerid) 
	{
		//HandleCarKill(playerid, killerid, reason);
	}

	// Health is deliberately NOT restored here. Setting it while the client is
	// still playing its death sequence makes the two sides disagree about
	// whether the player is alive; OnPlayerSpawn restores it once they actually
	// are. The client spawns by itself (OnPlayerRequestClass); this is only the
	// fallback for one that does not (RESPAWN_FALLBACK_MS).
	ScheduleFallbackRespawn(playerid);

	return 1;
}

public OnVehicleSpawn(vehicleid)
{
	for (new i = 0; i < MAX_PROPERTIES; i++)
	{
		if (gProperties[i][Vehicle][ID] != vehicleid)
		{
			continue;
		}

		if (gProperties[i][Vehicle][Colours][0])
		{
			ChangeVehicleColours(gProperties[i][Vehicle][ID], gProperties[i][Vehicle][Colours][0], gProperties[i][Vehicle][Colours][1]);
		}

		for (new j = 0; j < 16; j++)
		{
			if (gProperties[i][Vehicle][Components][j])
			{
				AddVehicleComponent(gProperties[i][Vehicle][ID], _: gProperties[i][Vehicle][Components][j]);
			}
		}

		ChangeVehiclePaintjob(gProperties[i][Vehicle][ID], gProperties[i][Vehicle][Paintjob]);

		// Lock the vehicle for everyone
		SetVehicleParamsEx(vehicleid, false, false, false, true, false, false, false);

		break;
	}

	SetVehicleNumberPlate(vehicleid, VEHICLE_PLATE);

	return 1;
}

public OnVehicleDeath(vehicleid, killerid)
{
	if (!IsPlayerConnected(killerid))
	{
		return 1;
	}

	if (gTrucking[killerid])
	{
		if (vehicleid == gPlayerMissions[killerid][VehicleID] || vehicleid == gPlayerMissions[killerid][TrailerID])
		{
			return AbortTruckingMission(killerid);
		}
	}

	if (gTaxiMission[killerid][Active] && vehicleid == gTaxiMission[killerid][VehicleID])
	{
		return AbortPlayerTaxiMission(killerid);
	}

	return 1;
}

public OnVehicleMod(playerid, vehicleid, componentid)
{
	for (new i = 0; i < sizeof(gProperties); i++)
	{
		if (gProperties[i][Vehicle][ID] != vehicleid)
		{
			continue;
		}

		new
			CARMODTYPE: componentType = GetVehicleComponentType(componentid);

		if (componentType == CARMODTYPE_NONE)
		{
			break;
		}

		gProperties[i][Vehicle][Components][_: componentType] = CARMODTYPE: componentid;
		SendClientMessageLocalized(playerid, I18N_REAL_VEHICLE_MOD_SAVED);
	}

	return 1;
}

public OnPlayerText(playerid, text[])
{
	if (strlen(text) > 1 && text[0] == '#' && gPlayers[playerid][AdminLevel])
	{
		new
			stringToPrint[256];

		text[0] = ' ';
		format(stringToPrint, sizeof(stringToPrint), "{00FF00}%s: {FFFFFF}(ID: %d): {00FF00}[Admin Chat]:{FFFFFF}%s",
				gPlayers[playerid][Name],
				playerid,
				text
			);

		for (new i = 0; i < MAX_PLAYERS; i++)
		{
			if (IsPlayerConnected(i) && gPlayers[i][AdminLevel])
			{
				SendClientMessage(i, COLOR_LIGHTGREEN, stringToPrint);
			}
		}

		return 0;
	}

	if (strlen(text) > 1 && text[0] == '!' && gPlayers[playerid][TeamID])
	{
		new
			color = gTeams[ _: gPlayers[playerid][TeamID] - 1 ][Color],
			stringToPrint[256];

		text[0] = ' ';
		format(stringToPrint, sizeof(stringToPrint), "{%06x}%s: {FFFFFF}(ID: %d): {%06x}[Team Chat]:{FFFFFF}%s", color >>> 8, gPlayers[playerid][Name], playerid, color >>> 8, text);

		for (new i = 0; i < MAX_PLAYERS; i++)
		{
			if (IsPlayerConnected(i) && gPlayers[i][TeamID] == gPlayers[playerid][TeamID])
			{
				SendClientMessage(i, color, stringToPrint);
			}
		}

		return 0;
	}

	new
		stringToPrint[256];

	format(stringToPrint, sizeof(stringToPrint), "(ID: %d): %s", playerid, text);
	SendPlayerMessageToAll(playerid, stringToPrint);

	return 0;
}

public OnPlayerClickPlayer(playerid, clickedplayerid, CLICK_SOURCE: source)
{
	if (gPlayers[playerid][AdminLevel] < 1)
	{
		return 1;
	}

	return ShowPlayerClickedDialog(playerid, clickedplayerid);
}

public OnPlayerClickMap(playerid, Float:fX, Float:fY, Float:fZ)
{
	if (gPlayers[playerid][AdminLevel] < 3)
	{
		return 0;
	}

	SetPlayerPosFindZ(playerid, fX, fY, fZ);
	return 1;
}

public OnPlayerCommandText(playerid, cmdtext[])
{
	if (!gPlayers[playerid][IsLogged])
	{
		return 1;
	}

	// See src/support/dcmd.pwn
	return LoadDcmdAll(playerid, cmdtext);
}

public OnPlayerEnterVehicle(playerid, vehicleid, ispassenger)
{
	if (IsPlayerNPC(playerid) || NPC_IsValid(playerid))
	{
		return 1;
	}

	if (gTrucking[playerid] && vehicleid == gPlayerMissions[playerid][VehicleID])
	{
		SetVehicleParamsForPlayer(vehicleid, playerid, false, false);
	}

	if (!ispassenger)
	{
		new
			gameText[24],
			modelid = GetVehicleModel(vehicleid);

		if (modelid < 400 || modelid > 611)
		{
			return 1;
		}
		
		format(gameText, sizeof(gameText), "~w~%s", gVehicleNames[ modelid - 400 ]);
		GameTextForPlayer(playerid, gameText, 4000, 1);
	}

	return 1;
}

public OnPlayerExitVehicle(playerid, vehicleid)
{
	// Hide velocity meters.
	TextDrawHideForPlayer(playerid, gVehicleStatesText[playerid]);

	if (gTrucking[playerid])
	{
		SetVehicleParamsForPlayer(vehicleid, playerid, true, false);
		SendClientMessage(playerid, COLOR_RED, "[ TRUCK ] You cannot complete the mission on foot, go back into the truck");
		return 1;
	}

	return 1;
}

public OnPlayerStateChange(playerid, PLAYER_STATE: newstate, PLAYER_STATE: oldstate)
{
	// Anyone spectating this player (NPCs too) follows them into or out of a
	// vehicle, and back after a respawn.
	if (newstate == PLAYER_STATE_ONFOOT || newstate == PLAYER_STATE_DRIVER || newstate == PLAYER_STATE_PASSENGER)
	{
		AimSpectatorsOf(playerid);
	}

	if (IsPlayerNPC(playerid) || NPC_IsValid(playerid))
	{
		TextDrawHideForPlayer(playerid, gVehicleStatesText[playerid]);
		return 1;
	}

	// Hide the velocity meter on vehicle exit (spectate mode included).
	if ((oldstate == PLAYER_STATE_DRIVER || oldstate == PLAYER_STATE_PASSENGER) && newstate != PLAYER_STATE_DRIVER && newstate != PLAYER_STATE_PASSENGER)
	{
		TextDrawHideForPlayer(playerid, gVehicleStatesText[playerid]);
	}

	if (newstate == PLAYER_STATE_DRIVER || newstate == PLAYER_STATE_PASSENGER)
	{
		TextDrawShowForPlayer(playerid, gVehicleStatesText[playerid]);
	}

	// A ride in an NPC taxi, see modules/taxistop.pwn
	if (oldstate == PLAYER_STATE_PASSENGER)
	{
		StopTaxiRide(playerid);
	}

	if (newstate == PLAYER_STATE_PASSENGER)
	{
		StartTaxiRide(playerid, GetPlayerVehicleID(playerid));
	}

	// Taking the helicopter of an outdoor combat mission, see modules/combat.pwn
	if (newstate == PLAYER_STATE_DRIVER)
	{
		CheckCombatVehicle(playerid, GetPlayerVehicleID(playerid));
	}

	/*if (newstate == PLAYER_STATE_DRIVER && GetPlayerVehicleID(playerid) == gAdminAuto)
	{
		if (!IsPlayerAdmin(playerid))
		{
			SendClientMessage(playerid, COLOR_YELLOW, "[ ! ] This vehicle is reserved and will be destroyed!");
			GameTextForPlayer(playerid, "~r~Only for ~b~RCON ~g~admins", 5000, 5);
			SetVehicleHealth(GetPlayerVehicleID(playerid), 100.0);
		}
		else
		{
			SendClientMessage(playerid, COLOR_CYAN, "[ ADMIN CAR ] Armoured mode enabled");
			SetVehicleHealth(GetPlayerVehicleID(playerid), 99999 * 1000);
		}
	}*/

	return 1;
}

public OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
	return HandleDialogResponse(playerid, dialogid, response, listitem, inputtext);
}

public OnPlayerEnterCheckpoint(playerid)
{
	if (Pizza_CheckCheckpoint(playerid))
	{
		return 1;
	}

	if (CheckTaxiStopCheckpoint(playerid))
	{
		return 1;
	}

	return 1;
}

public OnPlayerLeaveCheckpoint(playerid)
{
	return 1;
}

public OnPlayerEnterRaceCheckpoint(playerid)
{
	if (Race_CheckCheckpoint(playerid))
	{
		return 1;
	}

	if (CheckTowMissionCheckpoint(playerid))
	{
		return 1;
	}
	
	if (CheckTruckingCheckpoint(playerid))
	{
		return 1;
	}

	if (CheckTaxiMissionCheckpoint(playerid))
	{
		return 1;
	}

	if (CheckCombatCheckpoint(playerid))
	{
		return 1;
	}

	return 1;
}

public OnPlayerLeaveRaceCheckpoint(playerid)
{
	return 1;
}

public OnRconCommand(cmd[])
{
	return 1;
}

public OnObjectMoved(objectid)
{
	return 1;
}

public OnPlayerObjectMoved(playerid, objectid)
{
	return 1;
}

public OnPlayerPickUpPickup(playerid, pickupid)
{
	// Hotfix due to the logic of EnsurePickupCreated(...) function
	if (!pickupid)
	{
		return 1;
	}

	new
		tick = GetTickCount();

	if (gLastPickupID[playerid] == pickupid && (tick - gLastPickupTick[playerid]) < PICKUP_RETRIGGER_DELAY_MS)
	{
		return 1;
	}

	gLastPickupID[playerid] = pickupid;
	gLastPickupTick[playerid] = tick;

	if (CheckMedicalPickup(playerid, pickupid))
	{
		return 1;
	}

	if (CheckDruggeryPointPickup(playerid, pickupid))
	{
		return 1;
	}

	if (CheckRampagePickup(playerid, pickupid))
	{
		return 1;
	}

	//
	//  Banking
	//

	for (new i = 0; i < MAX_ATM_PICKUPS; i++)
	{
		if (gBankPickups[i] != pickupid)
		{
			continue;
		}

		if (GetPlayerDialogID(playerid) != INVALID_DIALOG_ID)
		{
			break;
		}

		return ShowBankOptionsDialog(playerid);
	}

	//
	//  Various jobs/teams pickups (TODO: refctor)
	//

	for (new i = 0; i < MAX_TEAMS; i++)
	{
		for (new j = 0; j < MAX_TEAM_PICKUPS; j++)
		{
			if (pickupid == _: gTeams[i][Pickups][j] && !gPlayers[playerid][TeamMenuShown])
			{
				gPlayers[playerid][TeamMenuShown] = true;

				return ShowMenuForPlayer(Menu:gTeams[i][Menus][0], playerid);
			}
		}
	}

	//
	//  Combat pickups
	//

	if (CheckCombatPickup(playerid, pickupid))
	{
		return 1;
	}

	if (CheckDeathmatchPickups(playerid, pickupid))
	{
		return 1;
	}

	//
	//  Death pickups
	//

	if (CheckDeathMoneyPickup(playerid, pickupid))
	{
		return 1;
	}

	//
	//  Real Estate pickups
	//

	if (CheckRealEstatePickup(playerid, pickupid))
	{
		return 1;
	}

	//
	//  Drugz
	//

	if (CheckDrugzPickup(playerid, pickupid))
	{
		return 1;
	}

	if (CheckBlackMarketPickup(playerid, pickupid))
	{
		return 1;
	}

	//
	//  Other pickups --- entries, baggies etc
	//

	if (CheckGenericPickup(playerid, pickupid))
	{
		return 1;
	}

	if (CheckPoliceBribePickup(playerid, pickupid))
	{
		return 1;
	}

	return 1;
}

public OnPlayerSelectedMenuRow(playerid, row)
{
	new
		Menu: currentMenu = GetPlayerMenu(playerid);
		
	gPlayers[playerid][TeamMenuShown] = false;

	if (row == 2)
	{
		return 1;
	}

	if (row == 1)
	{
		ResetPlayerWeapons(playerid);
		gPlayers[playerid][TeamID] = TEAM_NONE;

		SetPlayerTeam(playerid, 0);
		SetPlayerColor(playerid, COLOR_WHITE);

		SendClientMessage(playerid, COLOR_GREY, "[ TEAM ] You left the team!");

		return 1;
	}

	for (new i = 0; i < MAX_TEAMS; i++)
	{
		if (currentMenu == gTeams[i][Menus][0])
		{
			SetPlayerTeamEx(playerid, i);
			break;
		}
	}

	return 1;
}

public OnPlayerExitedMenu(playerid)
{
	gPlayers[playerid][TeamMenuShown] = false;

	return 1;
}

public OnPlayerUpdate(playerid)
{
	return 1;
}

public OnPlayerKeyStateChange(playerid, KEY:newkeys, KEY:oldkeys)
{
	return HandlePlayerKeyStateChange(playerid, newkeys, oldkeys);
}

public OnEnterExitModShop(playerid, enterexit, interiorid)
{
	if (enterexit == 0) // If enterexit is 0, this means they are exiting
	{
		UpdatePropertyVehicle(playerid);
	}

	return 1;
}

public OnVehiclePaintjob(playerid, vehicleid, paintjobid)
{
	UpdatePropertyVehiclePaintjob(playerid, vehicleid, paintjobid);

	return 1;
}

// TODO: This does not work properly in game: deattached trailer is not recognized or this playback is not called at all..
public OnTrailerUpdate(playerid, vehicleid)
{
	if (!gTrucking[playerid])
	{
		return 1;
	}

	/*if (vehicleid != gPlayerMissions[playerid][TrailerID])
	  {
	  return 1;
	  }*/

	/*if (IsTrailerAttachedToVehicle(gPlayerMissions[playerid][VehicleID]))
	  {
	  SetVehicleParamsForPlayer(vehicleid, playerid, false, false);
	  return 1;
	  }

	  SetVehicleParamsForPlayer(vehicleid, playerid, true, false);
	  SendClientMessage(playerid, COLOR_ORANGE, "[ TRUCK ] The trailer has just detached from the cab, reatach it to continue the mission");*/

	return 1;
}

enum AO
{
	Float: X,
	Float: Y,
	Float: Z,
	Float: rX,
	Float: rY,
	Float: rZ,
	Float: sX,
	Float: sY,
	Float: sZ
}

new gPlayerAO[MAX_PLAYERS][AO];

public OnPlayerEditAttachedObject(playerid, EDIT_RESPONSE:response, index, modelid, boneid, Float:fOffsetX, Float:fOffsetY, Float:fOffsetZ, Float:fRotX, Float:fRotY, Float:fRotZ, Float:fScaleX, Float:fScaleY, Float:fScaleZ)
{
	switch (response)
	{
		case EDIT_RESPONSE_FINAL:
			{
				gPlayerAO[playerid][X] = fOffsetX;
				gPlayerAO[playerid][Y] = fOffsetY;
				gPlayerAO[playerid][Z] = fOffsetZ;
				gPlayerAO[playerid][rX] = fRotX;
				gPlayerAO[playerid][rY] = fRotY;
				gPlayerAO[playerid][rZ] = fRotZ;
				gPlayerAO[playerid][sX] = fScaleX;
				gPlayerAO[playerid][sY] = fScaleY;
				gPlayerAO[playerid][sZ] = fScaleZ;
			}
		case EDIT_RESPONSE_CANCEL:
			{
				SetPlayerAttachedObject(playerid, index, modelid, boneid, gPlayerAO[playerid][X], gPlayerAO[playerid][Y], gPlayerAO[playerid][Z], gPlayerAO[playerid][rX], gPlayerAO[playerid][rY], gPlayerAO[playerid][rZ], gPlayerAO[playerid][sX], gPlayerAO[playerid][sY], gPlayerAO[playerid][sZ]);

				new 
					stringToPrint[512];
				format(stringToPrint, sizeof(stringToPrint), "AO: X: %.2f, Y: %.2f, Z: %.2f, rX: %.2f, rY: %.2f, rZ: %.2f, sX: %.2f, sY: %.2f, sZ: %.2f", 
						gPlayerAO[playerid][X],
						gPlayerAO[playerid][Y],
						gPlayerAO[playerid][Z],
						gPlayerAO[playerid][rX],
						gPlayerAO[playerid][rY],
						gPlayerAO[playerid][rZ],
						gPlayerAO[playerid][sX],
						gPlayerAO[playerid][sY],
						gPlayerAO[playerid][sZ]
				      );

				SendClientMessage(playerid, COLOR_GREY, stringToPrint);
				ClearAnimations(playerid);
			}
	}

	return 1;
}

public OnPlayerLeavePlayerGangZone(playerid, zoneid)
{
	if (zoneid == gDeathmatchGangZone[playerid])
	{
		new 
			stringToPrint[64];
		format(stringToPrint, sizeof(stringToPrint), "[ DEATHMATCH ] Get back to the arena!");
		SendClientMessage(playerid, COLOR_RED, stringToPrint);
	}

	return 1;
}

/*public OnPlayerRequestDownload(playerid, DOWNLOAD_REQUEST: type, crc)
{
	if (!IsPlayerConnected(playerid)) 
	{
		return 0;
	}

	new 
		fullURL[256], 
		fileName[64], 
		foundFileName = 0;

	if (type == DOWNLOAD_REQUEST_TEXTURE_FILE)
	{
		foundFileName = FindTextureFileNameFromCRC(crc, fileName, sizeof(fileName));
	}
	else if (type == DOWNLOAD_REQUEST_MODEL_FILE)
	{
		foundFileName = FindModelFileNameFromCRC(crc, fileName, sizeof(fileName));
	}

	if (foundFileName)
	{
		format(fullURL, sizeof fullURL, "%s/%s", gModelsUrl, fileName);
		RedirectDownload(playerid, fullURL);
	}

	return 0;
}

public OnPlayerFinishedDownloading(playerid, virtualworld)
{
	return 1;
}*/
