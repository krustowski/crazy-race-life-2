#if defined _CRL2_DIALOGS
	#endinput
#endif
#define _CRL2_DIALOGS

// Top-3-per-area property ranking rows: 4 areas x 3 ranks, with headroom for
// RANK() returning extra rows on ties.
#define MAX_PROPERTY_RANK_ROWS	32

//
//  dialogs.pwn
//  Dialogs frontend logic
//

enum
{
	DIALOG_UNUSED,
	DIALOG_LOGIN,
	DIALOG_REGISTER,
	DIALOG_ADMIN_CMDS,
	DIALOG_COMMON_CMDS,
	DIALOG_CREDITS,
	DIALOG_SERVER_RULES,
	DIALOG_ADMINS_ONLINE
}

enum
{
	DIALOG_PROPERTY_BUY = 0x10,
	DIALOG_PROPERTY_RENT,
	DIALOG_PROPERTY_SELL,
	DIALOG_PROPERTY_DRUGZ,
	DIALOG_PROPERTY_DRUGZ_TRANS,
	DIALOG_PROPERTY_EDIT_MAIN,
	DIALOG_PROPERTY_EDIT_NAME,
	DIALOG_PROPERTY_EDIT_TYPE,
	DIALOG_PROPERTY_EDIT_COST,
	DIALOG_PROPERTY_OPTIONS,
	DIALOG_PROPERTY_SKIN_MAIN,
	DIALOG_PROPERTY_SKIN_LIST,
	DIALOG_PROPERTY_EDITOR_LIST_PER,
	DIALOG_PROPERTY_EDITOR_LIST_COM,
	DIALOG_PROPERTY_EDITOR_MAIN,
	DIALOG_PROPERTY_EDITOR_NEW_ID
}

enum
{
	DIALOG_TRUCKING_INFO = 0x20,
	DIALOG_TRUCKING_POINT_LIST,
	DIALOG_TRUCKING_EDITOR_MAIN,
	DIALOG_TRUCKING_EDITOR_OPTIONS,
	DIALOG_TRUCKING_EDITOR_NAME,
	DIALOG_TRUCKING_EDITOR_TYPE
}

enum 
{
	DIALOG_BANK_OPTIONS = 0x30,
	DIALOG_BANK_DEPOSIT,
	DIALOG_BANK_WITHDRAW
}

enum
{
	DIALOG_HIGH_SCORES_OPTIONS = 0x40,
	DIALOG_HIGH_SCORES_PLAYTIME,
	DIALOG_HIGH_SCORES_PROPERTIES,
	DIALOG_HIGH_SCORES_DEATHMATCH,
	DIALOG_HIGH_SCORES_MISSION_LIST,
	DIALOG_HIGH_SCORES_MISSION_DRUG,
	DIALOG_HIGH_SCORES_RAMPAGE,
	DIALOG_HIGH_SCORES_MISSION_TAXI,
	DIALOG_HIGH_SCORES_MISSION_TOW,
	DIALOG_HIGH_SCORES_MISSION_TRUCK,
	DIALOG_HIGH_SCORES_RACES,
	DIALOG_HIGH_SCORES_COMBAT,
	DIALOG_HIGH_SCORES_MISSION_ROB
}

enum
{
	DIALOG_RACE_EDITOR_MAIN = 0x50,
	DIALOG_RACE_EDITOR_LIST,
	DIALOG_RACE_EDITOR_OPTIONS,
	DIALOG_RACE_EDITOR_NAME,
	DIALOG_RACE_EDITOR_COST,
	DIALOG_RACE_EDITOR_PRIZE,
	DIALOG_RACE_LIST,
	DIALOG_RACE_OPTIONS
}

enum
{
	DIALOG_BLACK_MARKET_MAIN = 0x60,
	DIALOG_BLACK_MARKET_LIST,
	DIALOG_BLACK_MARKET_NEW,
	DIALOG_BLACK_MARKET_AMOUNT,
	DIALOG_BLACK_MARKET_VALUE,
	DIALOG_FENCE_LIST,
	DIALOG_FENCE_AMOUNT
};

enum
{
	DIALOG_LOCALE_LIST = 0x70,
	DIALOG_PLAYER_DRUGZ,
	DIALOG_PLAYER_ACCOUNT,
	DIALOG_DEAL_MAIN,
	DIALOG_DEAL_PLAYER_LIST,
	DIALOG_DEAL_AMOUNT,
	DIALOG_DEAL_VALUE,
	DIALOG_DEAL_CONFIRMATION
}

enum
{
	DIALOG_GET_LIST = 0x80,
	DIALOG_GOTO_LIST,
	DIALOG_PORT_LIST,
	DIALOG_PROPERTY_LIST,
	DIALOG_PRIZE_LIST,
	DIALOG_WANTED_LIST,
	DIALOG_COMBAT_LIST,
	DIALOG_HELP_LIST,
	DIALOG_EDITOR_LIST,
	DIALOG_DEATHMATCH_OPTIONS,
	DIALOG_BRIBE_MAIN,
	DIALOG_BRIBE_NOTE,
	DIALOG_NPC_RECORD_SUFFIX
}

enum
{
	DIALOG_PLAYER_CLICKED_LIST = 0x90,
	DIALOG_PLAYER_SKIN_ID_SET,
	DIALOG_PLAYER_DRUNK_LEVEL_SET,
	DIALOG_PLAYER_WEAPON_SET,
	DIALOG_PLAYER_FAKECHAT,
	DIALOG_PLAYER_ADMIN_LEVEL_SET
}

enum
{
	DIALOG_TAXI_HELP = 0xA0,
	DIALOG_TOW_HELP,
	DIALOG_TRUCKING_HELP,
	DIALOG_COMBAT_HELP,
	DIALOG_PROPERTY_HELP,
	DIALOG_RACE_HELP,
}

enum
{
	DIALOG_PHONE_OPTIONS = 0xB0,
	DIALOG_PHONE_PM_PLAYER_LIST,
	DIALOG_PHONE_PM_TEXT,
}

enum 
{
	DIALOG_RAMPAGE_EDITOR_MAIN = 0xC0,
	DIALOG_RAMPAGE_EDITOR_NAME,
	DIALOG_RAMPAGE_EDITOR_WEAPON,
	DIALOG_RAMPAGE_EDITOR_LOCATION_TYPE,
}

enum
{
	DIALOG_TAXI_START_OPTIONS = 0xD0,
	DIALOG_TAXI_OPTIONS,
	DIALOG_TAXI_DRIVER_DEAL
}

enum
{
	DIALOG_PRIZE_EDITOR_MAIN = 0xE0
}

enum
{
	DIALOG_QUEST_LIST = 0xF0,
	DIALOG_QUEST_DESC
}

#include "modules/real.pwn"
#include "modules/race.pwn"

stock ShowHighScoresRacesDialog(playerid, offset)
{
	new 
		stringToPrint[2048];
	format(stringToPrint, sizeof(stringToPrint), "");
	
	for (new i = offset; i < MAX_RACE_COUNT; i++)
	{
		if (i == offset + 10)
		{
			break;
		}

		if (gHighScores[i][Time][0] == 0 || !strcmp(gRaces[i][Name], ""))
		{
			continue;
		}

		new
			vehicleName[32];
		GetVehicleNameByModel(gHighScores[i][VehicleModel][0], vehicleName);

		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFD700}Race No. %d{FFFFFF}\n\n1st\t{00FF00}%d:%02d{FFFFFF} min\t{FFD700}%s{FFFFFF}\t(%s)\n", 
				stringToPrint, 
				i, 
				(gHighScores[i][Time][0] / 1000) / 60,
				(gHighScores[i][Time][0] / 1000) % 60,
				gHighScores[i][Nickname1], 
				vehicleName
		      );

		if (gHighScores[i][Time][1] != 0)
		{
			GetVehicleNameByModel(gHighScores[i][VehicleModel][1], vehicleName);

			format(stringToPrint, sizeof(stringToPrint), "%s{FFFFFF}2nd\t{00FF00}%d:%02d{FFFFFF} min\t{FFD700}%s{FFFFFF}\t(%s)\n", 
					stringToPrint,
					(gHighScores[i][Time][1] / 1000) / 60,
					(gHighScores[i][Time][1] / 1000) % 60,
					gHighScores[i][Nickname2], 
					vehicleName
			      );
		}

		if (gHighScores[i][Time][2] != 0)
		{
			GetVehicleNameByModel(gHighScores[i][VehicleModel][2], vehicleName);

			format(stringToPrint, sizeof(stringToPrint), "%s{FFFFFF}3rd\t{00FF00}%d:%02d{FFFFFF} min\t{FFD700}%s{FFFFFF}\t(%s)\n", 
					stringToPrint,
					(gHighScores[i][Time][2] / 1000) / 60,
					(gHighScores[i][Time][2] / 1000) % 60,
					gHighScores[i][Nickname3], 
					vehicleName
			      );
		}
	}

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_RACES, DIALOG_STYLE_MSGBOX, "High Scores: Races", stringToPrint, "Next page", "Close");
}

stock ShowAdminCommandsDialog(playerid)
{
	new 
		stringToPrint[2048];
	format(stringToPrint, sizeof(stringToPrint), "");

	if (gPlayers[playerid][AdminLevel] < 1)
	{
		return 1;
	}

	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Level 1{FFFFFF}\n\n%s%s%s%s%s%s%s%s",
			"/acmd\t\t\tshows admin commands per level\n",
			"/admincol ID\t\tchanges the admin color according to color ID\n",
			"/casino\t\t\tteleports the admin into the casino\n",
			"/clear\t\t\tflushes the chat\n",
			"/combat\t\t\tlists the combat missions, or aborts the active one\n",
			"/flip ID\t\t\tflips the player's car\n",
			"/hp ID\t\t\tsets the HP to 100 + armour to player ID\n",
			"/nitro ID\t\tsets the nitrous boost to player's car\n"
	      );

	if (gPlayers[playerid][AdminLevel] < 2)
	{
		return ShowPlayerDialog(playerid, DIALOG_ADMIN_CMDS, DIALOG_STYLE_MSGBOX, "Admin Commands", stringToPrint, "Close", "");
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n{FFD700}Level 2{FFFFFF}\n\n%s%s%s%s%s",
			stringToPrint,
			"/cam ID\t\t\tsets the camera view to a specific place in LV\n",
			"/countdown SEC\tsets the seconds to start the countdown\n",
			"/get ID\t\t\twarps a player ID to the admin\n",
			"/goto ID\t\t\twarps the admin to a player ID\n",
			"/skin pID sID\t\tsets the skin sID to player pID\n"
	      );

	if (gPlayers[playerid][AdminLevel] < 3)
	{
		return ShowPlayerDialog(playerid, DIALOG_ADMIN_CMDS, DIALOG_STYLE_MSGBOX, "Admin Commands", stringToPrint, "Close", "");
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n{FFD700}Level 3{FFFFFF}\n\n%s%s%s%s%s%s%s%s%s%s%s",
			stringToPrint,
			"/crime ID\t\tplays the crime sound (Police T-Code), experimental\n",
			"/drunk ID\t\tsets the drunk level to a player ID, experimental\n",
			"/elevator SUBCMD\t operates the Admin elevator\n",
			"/kick ID\t\t\tkicks the player ID from server\n",
			"/packet ID\t\tprints the packet loss per player ID\n",
			"/radio\t\t\ttoggles the internet radio stream\n",
			"/reset ID\t\tresets cash for a player\n",
			"/spectate ID\t\tsets the spectate mode on a player ID\n",
			"/vehicle ID\t\tspawns a vehicle by ID\n",
			"/weapon pID wID\tsets a weapon wID to a player pID\n",
			"/weapons ID\t\tsets the weapons pack to player ID\n"
		);

	if (gPlayers[playerid][AdminLevel] < 4)
	{
		return ShowPlayerDialog(playerid, DIALOG_ADMIN_CMDS, DIALOG_STYLE_MSGBOX, "Admin Commands", stringToPrint, "Close", "");
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n{FFD700}Level 4{FFFFFF}\n\n%s%s%s%s%s%s",
			stringToPrint,
			"/ban ID\t\t\tbans the player ID (via IP)\n",
			"/edit\t\t\tshows a dialog window with all common editors\n",
			"/fakechat ID TEXT\tsends the fake chat TEXT as the player ID\n",
			"/lvl pID LVL\t\tsets the Admin LVL to player ID\n",
			"/npcrec\t\t\trecords an NPC route, or stops the recording\n",
			"/restart\t\t\tsets the countdown for 60 seconds to restart the server\n"
		);

	return ShowPlayerDialog(playerid, DIALOG_ADMIN_CMDS, DIALOG_STYLE_MSGBOX, "Admin Commands", stringToPrint, "Close", "");
}

stock ShowCommonCommandsDialog(playerid)
{
	new 
		stringToPrint[2048];

	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Common Commands{FFFFFF}\n\n%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s",
    		"/acc\t\t\tgame account info dump\n",
			"/admins\t\t\tlists admins online\n",
			"/afk\t\t\t(un)sets the Away-From-Keyboard state\n",
			"/animoff\t\tclears all animations\n",
			"/bank SUBCMD\t\tlists banking subcommands\n",

			"/cmd\t\t\tlists available commands for player (this dialog)\n",
			"/dance ID\t\tenables special animations (dancing)\n",
			"/deathmatch SUBCMD\tlists subcommands for the deathmatch module\n",
			"/drugz\t\t\tlists substances in pockets\n",
			"/dwarp\t\t\tteleports the player in vehicle to racing the common location\n",
			"/fuel\t\t\tbuys a fill-up at a petrol station\n",

			"/givecash ID CASH\tsends cash to other player\n",
			"/hd\t\t\t(un)sets the HUD layout for the HD (widescreen) GTA SA\n",
			"/help\t\t\tlists helper information\n",
			"/kill\t\t\tto commit suicide\n",
			"/lay\t\t\tenables special animations (laying)\n",

			"/locale\t\t\tshows the localization list of languages\n",
			"/locate\t\t\tdumps the actual player's coordinates\n",
			"/lock\t\t\tlocks the player's vehicle\n",
			"/phone\t\t\tshows the phone call menu\n",
			"/pm ID TEXT\t\tsends the private message to other player ($10)\n",
			"/port\t\t\tenables to warp to special locations on map\n",

			"/prizes\t\t\tdumps the information about available prizes\n",
			"/property\t\tlists subcommands for property ID handling\n",
			"/quest\t\t\tlists the quests and your progress\n",
			"/race\t\t\tlists subcommands for racing module\n",
			"/rules\t\t\tdumps the server rules information\n",
			"/scores\t\t\tshows the High Scores table\n",

			"/skydive\t\tenables to skydive from random locations\n",
			"/text ID TEXT\t\tsends a public message to other player\n",
			"/taxi\t\t\tstarts a Taxi mission\n",
			"/tow\t\t\tstarts a Tow mission\n",
			"/truck\t\t\tenables/disables the Trucking missions\n",

			"/tut\t\t\tsame as /quest\n",
			"/unlock\t\t\tunlocks the player's vehicle\n",
			//
			"\n{FFD700}Special Team-related Commands{FFFFFF}\n\n",
			//
			"/deal ID\t\t\tlists subcommands for dealerz\n",
			"/fix ID\t\t\trepairs the player's vehicle\n",
			"/hide\t\t\t(un)hides the player on map\n",
			"/search ID SUBCMD\tspecial command for Policemen to search and pre-jail a player by ID\n",
			"/wanted\t\t\tshows the wanted list of online players\n"
		);

	return ShowPlayerDialog(playerid, DIALOG_COMMON_CMDS, DIALOG_STYLE_MSGBOX, "Commands", stringToPrint, "Close", "");
}

stock ShowAdminsOnlineDialog(playerid)
{
	new 
		adminCount = 0, 
		stringToPrint[1024];

	format(stringToPrint, sizeof(stringToPrint), "");

	for (new i = 0; i < MAX_PLAYERS; i++) 
	{
		// IsPlayerAdmin(i) == RCON admin
		if (IsPlayerConnected(i) && (gPlayers[i][AdminLevel] > 0 || IsPlayerAdmin(i)))
		{
			adminCount++;

			new 
				adminName[MAX_PLAYER_NAME];

			// Omit RCON admin(s) in the output for now...
			if (gPlayers[i][AdminLevel] > 0) 
			{
				GetPlayerName(i, adminName, sizeof(adminName));
				format(stringToPrint, sizeof(stringToPrint), "{FFFFFF}%s[ID: %2d]\t{FFD700}%24s{FFFFFF} \t\tLevel: {00FF00}%d{FFFFFF}\n", stringToPrint, i, adminName, gPlayers[i][AdminLevel]);
			}
		}
	}

	if (!adminCount) 
	{
		return SendClientMessage(playerid, COLOR_YELLOW, "[ ! ] No admin online!");
	}

	return ShowPlayerDialog(playerid, DIALOG_ADMINS_ONLINE, DIALOG_STYLE_MSGBOX, "Admins Online", stringToPrint, "Close", "");
}

stock ShowPlayerPocketDrugzDialog(playerid)
{
	new 
		stringToPrint[512] = "Substance/stuff\tIn pockets";

	for (new i = 0; i < MAX_DRUG_TYPES; i++)
	{
		new 
			partial[64];

		format(partial, sizeof(partial), "\n%s\t%d", gDrugz[i][DrugName], gPlayers[playerid][Drugs][i]);
		strcat(stringToPrint, partial, sizeof(stringToPrint));
	}

	return ShowPlayerDialog(playerid, DIALOG_PLAYER_DRUGZ, DIALOG_STYLE_TABLIST_HEADERS, "Pocket Drugz and Stuff", stringToPrint, "Use", "Cancel");
}

stock ShowRaceListDialog(playerid)
{
	new 
		stringToPrint[1024] = "Race ID and Name\tCost ($)\tPrize ($)";

	for (new i = 1; i < MAX_RACE_COUNT; i++)
	{
		if (gRaces[i][CostDollars] == 0)
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n%2d: %s\t%d\t%d", stringToPrint, i, gRaces[i][Name], gRaces[i][CostDollars], gRaces[i][PrizeDollars]);
	}

	return ShowPlayerDialog(playerid, DIALOG_RACE_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Race List", stringToPrint, "Join", "Cancel");
}

// The property each row of a player's DIALOG_PROPERTY_LIST shows, for the
// response to act on that one.
new
	gPropertyListIDs[MAX_PLAYERS][MAX_PLAYER_PROPERTIES];

// The player's personal properties, as gPlayers[playerid][Properties] has
// them: the slots the property options act on. It used to list them from
// the database, in its order (ascending id) and with no `occupied` filter,
// while the response took the row's number as a slot: a house bought into a
// slot after one with a higher id swapped rows, and its car went to the other
// house. Now each row's property is kept in gPropertyListIDs.
stock ShowPropertyListDialog(playerid)
{
	new 
		stringToPrint[512] = "Property Name\tID", 
		query[96],
		rows = 0;

	for (new i = 0; i < MAX_PLAYER_PROPERTIES; i++)
	{
		gPropertyListIDs[playerid][i] = 0;
	}

	for (new i = 0; i < MAX_PLAYER_PROPERTIES; i++)
	{
		new 
			propertyid = gPlayers[playerid][Properties][i],
			name[64];

		if (!propertyid)
		{
			continue;
		}

		format(query, sizeof(query), "SELECT name FROM properties WHERE id = %d", propertyid);

		new 
			DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);

		if (result)
		{
			if (DB_GetRowCount(result))
			{
				DB_GetFieldStringByName(result, "name", name, sizeof(name));
			}

			DB_FreeResultSet(result);
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%5d", 
				stringToPrint,
				name,
				propertyid
		      );

		gPropertyListIDs[playerid][rows++] = propertyid;
	}

	if (!rows)
	{
		return 1;
	}

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Property List", stringToPrint, "Select", "Cancel");
}

stock ShowBankOptionsDialog(playerid)
{
	return ShowPlayerDialog(playerid, DIALOG_BANK_OPTIONS, DIALOG_STYLE_LIST, "Banking", "Deposit money\nWithdraw money\nAccount balance", "Select", "Cancel");
}

stock ShowBankDepositDialog(playerid)
{
	return ShowPlayerDialog(playerid, DIALOG_BANK_DEPOSIT, DIALOG_STYLE_INPUT, "Banking", "Entry cash amount ($) to deposit to your account:", "Deposit", "Cancel");
}

stock ShowBankWithdrawDialog(playerid)
{
	return ShowPlayerDialog(playerid, DIALOG_BANK_WITHDRAW, DIALOG_STYLE_INPUT, "Banking", "Entry cash amount ($) to withdraw from account:", "Withdraw", "Cancel");
}

stock ShowPortListDialog(playerid)
{
	new 
		portList[256];

	format(portList, sizeof(portList), "%s\n%s\n%s\n%s\n%s",
			"Las Venturas Escalators",
			"San Fierro WangCars",
			"Los Santos Airport",
			"San Fierro Ship Parkour",
			"Bone County Parkour"
			//"Combat #2 (experimental)"
		);

	return ShowPlayerDialog(playerid, DIALOG_PORT_LIST, DIALOG_STYLE_LIST, "Port List", portList, "Port", "Cancel");
}

#include "modules/trucking.pwn"

stock ShowTruckingPointListDialog(playerid)
{
	new 
		stringToPrint[1024] = "Point Name\tID";

	for (new i = 0; i < MAX_TRUCKING_POINTS; i++)
	{
		if (!gTruckingPoints[i][Type] || !gTruckingPoints[i][ID])
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d",
				stringToPrint,
				gTruckingPoints[i][Name],
				gTruckingPoints[i][ID]
			);
	}

	return ShowPlayerDialog(playerid, DIALOG_TRUCKING_POINT_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Trucking Points", stringToPrint, "Edit", "Cancel");
}

stock ShowRaceEditorListDialog(playerid)
{
	new 
		stringToPrint[1024] = "Race Name\tID";

	for (new i = 0; i < MAX_RACE_COUNT; i++)
	{
		if (!strcmp(gRaces[i][Name], ""))
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d",
				stringToPrint,
				gRaces[i][Name],
				gRaces[i][ID]
			);
	}

	return ShowPlayerDialog(playerid, DIALOG_RACE_EDITOR_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Race Editor", stringToPrint, "Edit", "Cancel");
}

stock ShowRaceOptionsDialog(playerid, raceid)
{
	new 
		title[70];
	format(title, sizeof(title), "Race '%s'", gRaces[raceid][Name]);

	return ShowPlayerDialog(playerid, DIALOG_RACE_OPTIONS, DIALOG_STYLE_LIST, title, "Exit race", "Select", "Cancel");
}

stock ShowGetPlayerListDialog(playerid)
{
	new 
		j = 0,
		stringToPrint[512] = "Name\tID";

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i))
		{
			continue;
		}

		new 
			playerName[MAX_PLAYER_NAME];
		GetPlayerName(i, playerName);

		gPlayers[playerid][OnlinePlayerList][j++] = i;

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d",
				stringToPrint,
				playerName,
				i
		      );
	}

	return ShowPlayerDialog(playerid, DIALOG_GET_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Player List", stringToPrint, "Get", "Cancel");
}

stock ShowGotoPlayerListDialog(playerid)
{
	new 
		j = 0,
		stringToPrint[1024] = "Name\tID";

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i))
		{
			continue;
		}

		new 
			playerName[MAX_PLAYER_NAME];
		GetPlayerName(i, playerName);

		gPlayers[playerid][OnlinePlayerList][j++] = i;

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d",
				stringToPrint,
				playerName,
				i
		      );
	}

	return ShowPlayerDialog(playerid, DIALOG_GOTO_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Player List", stringToPrint, "Goto", "Cancel");
}

stock ShowPlayerClickedDialog(playerid, clickedplayerid)
{
	new 
		playerName[MAX_PLAYER_NAME], 
		stringToPrint[512], 
		title[MAX_PLAYER_NAME + 17];

	if (!IsPlayerConnected(clickedplayerid) || gPlayers[playerid][AdminLevel] < 1)
	{
		return 1;
	}

	GetPlayerName(clickedplayerid, playerName);
	format(title, sizeof(title), "Player '%s' Options", playerName);

	gPlayers[playerid][ClickedPlayerID] = clickedplayerid;

	format(stringToPrint, sizeof(stringToPrint), "%s\n%s",
			"Set 100 HP + armour",
			"Install nitro"
		);

	if (gPlayers[playerid][AdminLevel] < 2)
	{
		return ShowPlayerDialog(playerid, DIALOG_PLAYER_CLICKED_LIST, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n%s\n%s\n%s",
			stringToPrint,
			"Port (get) the player",
			"Port (goto) to the player",
			"Set skin ID"
	      );

	if (gPlayers[playerid][AdminLevel] < 3)
	{
		return ShowPlayerDialog(playerid, DIALOG_PLAYER_CLICKED_LIST, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s",
			stringToPrint,
			"Set drunk level",
			"Kick from server",
			"Print the packet loss",
			"Reset cash money",
			"Spectate",
			"Give weapons",
			"Give a specific weapon"
	      );

	if (gPlayers[playerid][AdminLevel] < 4)
	{
		return ShowPlayerDialog(playerid, DIALOG_PLAYER_CLICKED_LIST, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n%s\n%s\n%s",
			stringToPrint,
			"Ban",
			"Send fakechat",
			"Set admin level"
	      );

	return ShowPlayerDialog(playerid, DIALOG_PLAYER_CLICKED_LIST, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
}

stock ShowPlayerSkinIDSetDialog(playerid)
{
	new 
		clickedplayerid = gPlayers[playerid][ClickedPlayerID],
		playerName[MAX_PLAYER_NAME], 
		title[128];

	GetPlayerName(clickedplayerid, playerName);
	format(title, sizeof(title), "Player '%s' Options", playerName);

	return ShowPlayerDialog(playerid, DIALOG_PLAYER_SKIN_ID_SET, DIALOG_STYLE_INPUT, title, "Set player skin ID (0-311):", "Set", "Cancel");
}

stock ShowPlayerDrunkLevelSetDialog(playerid)
{
	new 
		clickedplayerid = gPlayers[playerid][ClickedPlayerID],
		playerName[MAX_PLAYER_NAME], 
		title[128];

	GetPlayerName(clickedplayerid, playerName);
	format(title, sizeof(title), "Player '%s' Options", playerName);

	return ShowPlayerDialog(playerid, DIALOG_PLAYER_DRUNK_LEVEL_SET, DIALOG_STYLE_INPUT, title, "Set player drunk level (0-50000):", "Set", "Cancel");
}

stock ShowPlayerAdminLevelSetDialog(playerid)
{
	new 
		clickedplayerid = gPlayers[playerid][ClickedPlayerID],
		playerName[MAX_PLAYER_NAME], 
		title[128];

	GetPlayerName(clickedplayerid, playerName);
	format(title, sizeof(title), "Player '%s' Options", playerName);

	return ShowPlayerDialog(playerid, DIALOG_PLAYER_ADMIN_LEVEL_SET, DIALOG_STYLE_INPUT, title, "Set player admin level (0-5):", "Set", "Cancel");
}

stock ShowPlayerGiveWeaponDialog(playerid)
{
	new 
		clickedplayerid = gPlayers[playerid][ClickedPlayerID],
		playerName[MAX_PLAYER_NAME], 
		title[128];

	GetPlayerName(clickedplayerid, playerName);
	format(title, sizeof(title), "Player '%s' Options", playerName);

	return ShowPlayerDialog(playerid, DIALOG_PLAYER_WEAPON_SET, DIALOG_STYLE_INPUT, title, "Give player a specific weapon model (0-46):", "Set", "Cancel");
}

stock ShowPlayerFakechatDialog(playerid)
{
	new 
		clickedplayerid = gPlayers[playerid][ClickedPlayerID],
		playerName[MAX_PLAYER_NAME], 
		title[128];

	GetPlayerName(clickedplayerid, playerName);
	format(title, sizeof(title), "Player '%s' Options", playerName);

	return ShowPlayerDialog(playerid, DIALOG_PLAYER_FAKECHAT, DIALOG_STYLE_INPUT, title, "Set a message to be send as a fakechat as clicked player ID:", "Send", "Cancel");
}

#include "modules/deathmatch.pwn"

stock ShowDeathmatchOptionsDialog(playerid)
{
	new 
		stringToPrint[256];

	if (!gDeathmatch[playerid][IsRegistered] && !gDeathmatch[playerid][InGame])
	{
		format(stringToPrint, sizeof(stringToPrint), "%s",
				"Register to Deathmatch"
		      );

		return ShowPlayerDialog(playerid, DIALOG_DEATHMATCH_OPTIONS, DIALOG_STYLE_LIST, "Deathmatch Options", stringToPrint, "Select", "Cancel");
	}

	format(stringToPrint, sizeof(stringToPrint), "%s",
			"Leave Deathmatch"
	      );

	return ShowPlayerDialog(playerid, DIALOG_DEATHMATCH_OPTIONS, DIALOG_STYLE_LIST, "Deathmatch Options", stringToPrint, "Select", "Cancel");
}

stock ShowPhoneOptionsDialog(playerid)
{
	new 
		stringToPrint[256];

	format(stringToPrint, sizeof(stringToPrint), "%s\n%s\n%s\n%s\n%s\n%s",
			"Check Bank account balance",
			"Lock/Unlock personal vehicle",
			"Send SMS to player",
			"Call Taxi",
			"Call Car mechanic",
			"Call Pizza delivery"
		);

	return ShowPlayerDialog(playerid, DIALOG_PHONE_OPTIONS, DIALOG_STYLE_LIST, "Phone Operations List", stringToPrint, "Select", "Cancel");
}

stock ShowPhonePMPlayerListDialog(playerid)
{
	new 
		stringToPrint[512] = "Name\tID";

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i))
		{
			continue;
		}

		new 
			playerName[MAX_PLAYER_NAME];
		GetPlayerName(i, playerName);

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d",
				stringToPrint,
				playerName,
				i
		      );
	}

	return ShowPlayerDialog(playerid, DIALOG_PHONE_PM_PLAYER_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Players List", stringToPrint, "Select", "Cancel");
}

stock ShowPhonePMTextDialog(playerid, clickedplayerid)
{
	new 
		j = 0,
		playerName[MAX_PLAYER_NAME], 
		title[128];

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i))
		{
			continue;
		}
	
		gPlayers[playerid][OnlinePlayerList][j++] = i;
	}

	gPlayers[playerid][ClickedPlayerID] = gPlayers[playerid][OnlinePlayerList][clickedplayerid];

	GetPlayerName(gPlayers[playerid][ClickedPlayerID], playerName, sizeof(playerName));
	format(title, sizeof(title), "New PM to '%s'", playerName);

	return ShowPlayerDialog(playerid, DIALOG_PHONE_PM_TEXT, DIALOG_STYLE_INPUT, title, "Write a new PM to selected player:", "Send", "Cancel");
}

stock ShowPlayerAccountDialog(playerid)
{
	new 
		stringToPrint[512],
		team_name[64];

	if (gPlayers[playerid][TeamID])
	{
		format(team_name, sizeof(team_name), "%s", 
				gTeams[ _: gPlayers[playerid][TeamID] - 1 ][TeamName]
			);
	}
	else
	{
		team_name = "None";
	}

	new 
		version[16];
	GetPlayerVersion(playerid, version, sizeof(version));

	format(stringToPrint, sizeof(stringToPrint), "Account details:\n\n{FFFFFF}Cash: \t\t{00FF00}${FFD700}%d{FFFFFF}\nTeam: \t\t{FFD700}%s{FFFFFF} (ID: {FFD700}%d{FFFFFF})\nSkin ID:\t\t{FFD700}%d{FFFFFF}\nAdmin level: \t{FFD700}%d{FFFFFF}\nWanted level: \t{FFD700}%d{FFFFFF}\nPlayTime: \t{FFD700}%3d h %3d min %2d sec{FFFFFF}\n\nClient version: \t{FFD700}%s{FFFFFF}",
			GetPlayerMoney(playerid),
			team_name,
			_: gPlayers[playerid][TeamID],
			GetPlayerSkin(playerid),
			gPlayers[playerid][AdminLevel],
			GetPlayerWantedLevel(playerid),
			floatround(gPlayers[playerid][PlayTime] / 1000 / 3600),
			floatround(gPlayers[playerid][PlayTime] / 1000 / 60 % 60),
			floatround(gPlayers[playerid][PlayTime] / 1000 % 60),
			version
	      );

	return ShowPlayerDialog(playerid, DIALOG_PLAYER_ACCOUNT, DIALOG_STYLE_MSGBOX, "Player Account Info", stringToPrint, "Close", "");
}

stock ShowServerHelpListDialog(playerid)
{
	new 
		stringToPrint[512];
	format(stringToPrint, sizeof(stringToPrint), "%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s",
			"Show Player Commands",
			"Show Admin Commands",
			"Show Server Rules",
			"Show Gamemode Credits",
			"Taxi Missions Info",
			"Tow Mission Info",
			"Trucking Missions Info",
			"Combat Missions Info",
			"Properties Info",
			"Racing Info",
			"Prizes Info"
		);

	return ShowPlayerDialog(playerid, DIALOG_HELP_LIST, DIALOG_STYLE_LIST, "Server Help", stringToPrint, "Select", "Close");
}

stock ShowServerRulesDialog(playerid)
{
	new 
		stringToPrint[512];
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Game Server Rules{FFFFFF}\n\n1. No Carkill, Helikill, or Bikekill\n2. No Minigun or Jetpack usage\n3. No Cheating\n\nAnti-Cheat filterscript enabled (cheating => kick, or ban)");

	return ShowPlayerDialog(playerid, DIALOG_SERVER_RULES, DIALOG_STYLE_MSGBOX, "Server Rules", stringToPrint, "Close", "");
}

stock ShowGameEditorListDialog(playerid)
{
	new 
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "%s\n%s\n%s\n%s\n%s\n%s",
			"Property Editor",
			"Trucking Editor",
			"Race Editor",
			"Police Bribe Editor",
			"Rampage Editor",
			"Prize Editor"
		);

	return ShowPlayerDialog(playerid, DIALOG_EDITOR_LIST, DIALOG_STYLE_LIST, "Game Editors", stringToPrint, "Select", "Cancel");
}

stock ShowBribeEditorMainDialog(playerid)
{
	new 
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "Add new bribe pickup\nDelete a pickup");

	return ShowPlayerDialog(playerid, DIALOG_BRIBE_MAIN, DIALOG_STYLE_LIST, "Police Bribe Editor", stringToPrint, "Select", "Cancel");
}

stock ShowBribeEditorNoteDialog(playerid)
{
	new 
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Police Bribe Pickup Note{FFFFFF}\n\nAdd a note for a new police bribe pickup:\n");

	return ShowPlayerDialog(playerid, DIALOG_BRIBE_NOTE, DIALOG_STYLE_INPUT, "Police Bribe Editor", stringToPrint, "Apply", "Cancel");
}

stock ShowPropertyEditorMainDialog(playerid)
{
	new 
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "%s\n%s\n%s",
			"Draft New Property",
			"List Existing Properties (personal)",
			"List Existing Properties (commercial)"
		);

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_EDITOR_MAIN, DIALOG_STYLE_LIST, "Property Editor", stringToPrint, "Select", "Cancel");
}

stock ShowPropertyEditorNewIDDialog(playerid)
{
	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_EDITOR_NEW_ID, DIALOG_STYLE_INPUT, "Property New ID", "Enter new property ID:", "Apply", "Cancel");
}

stock ShowRaceEditorMainDialog(playerid)
{
	new 
		stringToPrint[128];
	format(stringToPrint, sizeof(stringToPrint), "%s\n%s",
			"Draft New Race",
			"List Existing Races"
		);

	return ShowPlayerDialog(playerid, DIALOG_RACE_EDITOR_MAIN, DIALOG_STYLE_LIST, "Race Editor", stringToPrint, "Select", "Cancel");
}

stock ShowRaceEditorOptionsDialog(playerid, raceid)
{
	new 
		stringToPrint[256],
		title[70];

	format(title, sizeof(title), "Race '%s'", gRaces[raceid][Name]);

	format(stringToPrint, sizeof(stringToPrint), "%s\n%s\n%s\n%s\n%s\n%s",
			"Change Name",
			"Change Cost in Dollars",
			"Change Prize in Dollars",
			"Change Start Coords",
			"Record New Race Track/Path",
			"Save Race Data"
		);

	return ShowPlayerDialog(playerid, DIALOG_RACE_EDITOR_OPTIONS, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
}

stock ShowRaceEditorNameChangeDialog(playerid)
{
	return ShowPlayerDialog(playerid, DIALOG_RACE_EDITOR_NAME, DIALOG_STYLE_INPUT, "Race Editor", "Enter new name for such race:", "Apply", "Cancel");
}

stock ShowRaceEditorCostChangeDialog(playerid)
{
	return ShowPlayerDialog(playerid, DIALOG_RACE_EDITOR_COST, DIALOG_STYLE_INPUT, "Race Editor", "Enter new cost in dollars for such race:", "Apply", "Cancel");
}

stock ShowRaceEditorPrizeChangeDialog(playerid)
{
	return ShowPlayerDialog(playerid, DIALOG_RACE_EDITOR_PRIZE, DIALOG_STYLE_INPUT, "Race Editor", "Enter new prize in dollars for such race:", "Apply", "Cancel");
}

stock ShowTruckingEditorMainDialog(playerid)
{
	new 
		stringToPrint[256];

	format(stringToPrint, sizeof(stringToPrint), "%s%s",
			"New Trucking Point\n",
			"List Existing Points"
	      );

	return ShowPlayerDialog(playerid, DIALOG_TRUCKING_EDITOR_MAIN, DIALOG_STYLE_LIST, "Trucking Point Editor", stringToPrint, "Select", "Cancel");
}

stock ShowTruckingEditorOptionsDialog(playerid)
{
	new 
		stringToPrint[256], 
		title[128];

	format(stringToPrint, sizeof(stringToPrint), "%s%s%s%s%s%s%s%s",
			"Change Name\n",
			"Change Type\n",
			"Record Checkpoint Coords\n",
			"Record Info Pickup Coords\n",
			"Record Truck Coords\n",
			"Record Gas Trailer Coords\n",
			"Record Freight Trailer Coords\n",
			"Save Trucking Point"
		);

	format(title, sizeof(title), "Trucking Point (ID %d): %s", 
			gTruckingEdit[playerid][ID],
			gTruckingPoints[ gTruckingEdit[playerid][ID] ][Name]
		);

	return ShowPlayerDialog(playerid, DIALOG_TRUCKING_EDITOR_OPTIONS, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
}

stock ShowTruckingEditorNameDialog(playerid)
{
	new 
		title[128];

	format(title, sizeof(title), "Trucking Point ID: %d",
			gTruckingEdit[playerid][ID]
		);

	return ShowPlayerDialog(playerid, DIALOG_TRUCKING_EDITOR_NAME, DIALOG_STYLE_INPUT, title, "Enter new name for the trucking point:", "Apply", "Cancel");
}

stock ShowTruckingEditorTypeDialog(playerid)
{
	new 
		stringToPrint[128], 
		title[128];

	format(stringToPrint, sizeof(stringToPrint), "%s%s",
			"Petrol Station\n",
			"Generic Freight Point"
		);

	format(title, sizeof(title), "Trucking Point ID: %d",
			gTruckingEdit[playerid][ID]
		);

	return ShowPlayerDialog(playerid, DIALOG_TRUCKING_EDITOR_TYPE, DIALOG_STYLE_LIST, title, stringToPrint, "Select", "Cancel");
}

stock ShowPrizesInfoDialog(playerid)
{
	new 
		stringToPrint[512];

	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Tiki Pickups{FFFFFF}\n\nTiki prizes have form of a small green sculpture pickup (Tiki).\nThese pickups are placed in the Los Santos area.\n\nPrize: ${00FF00}10M{FFFFFF} + a potential to receive the Admin level\n\n{FFD700}Pumpkin Pickups{FFFFFF}\n\nPumpkin prizes have form of a orange pumpkin pickups.\nThese are located mainly in the Bone County (desert) area.\n\nPrize: ${00FF00}1.5M{FFFFFF}");
		
	return ShowPlayerDialog(playerid, DIALOG_PRIZE_LIST, DIALOG_STYLE_MSGBOX, "Prizes Info", stringToPrint, "Close", "");
}

#include "includes/crazy_race_life_2_version.inc"

stock ShowCreditsDialog(playerid)
{
	new 
		stringToPrint[1024];

	format(stringToPrint, sizeof(stringToPrint), "%s%s%s, %s%s%d.%d.%d",
			"{FFD700}CrazyRaceLife2{FFFFFF} (CRL2)\n\n",
			"Credits: {00FF00}",
			GAMEMODE_CREDITS_OG,
			GAMEMODE_CREDITS_NEW,
			"{FFFFFF}\nVersion: {00FF00}",
		    CRAZY_RACE_LIFE_2_VERSION_MAJOR,
			CRAZY_RACE_LIFE_2_VERSION_MINOR,
			CRAZY_RACE_LIFE_2_VERSION_PATCH
	      );

	return ShowPlayerDialog(playerid, DIALOG_CREDITS, DIALOG_STYLE_MSGBOX, "Gamemode Credits", stringToPrint, "Close", "");
}

stock ShowWantedListDialog(playerid)
{
	new 
		playerName[MAX_PLAYER_NAME], 
		stringToPrint[1024] = "{FFD700}Wanted levels by players{FFFFFF}:\n\n";

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (GetPlayerWantedLevel(i) == 0 || IsPlayerNPC(i))
		{
			continue;
		}

		GetPlayerName(i, playerName, sizeof(playerName));

		format(stringToPrint, sizeof(stringToPrint), "%sWanted Level: {00FF00}%3d{FFFFFF}\t\t{FFD700}%s{FFFFFF} [ID: {00FF00}%2d{FFFFFF}]\n",
				stringToPrint,
				GetPlayerWantedLevel(i),
				playerName,
				i
			);
	}

	return ShowPlayerDialog(playerid, DIALOG_WANTED_LIST, DIALOG_STYLE_MSGBOX, "Wanted List", stringToPrint, "Close", "");
}

stock ShowTaxiHelpDialog(playerid)
{
	new 
		stringToPrint[1024] = "{FFD700}Taxi Missions{FFFFFF}\n\nA mission can be invoked using the {FFD700}/taxi{FFFFFF} command.\nFor the mission to start, player needs to be in any taxi cab.\nThese vehicles are located at train stations and at airports all across the map.\n\n{FFD700}Commissions{FFFFFF}\n\nA commission is calculated using the done missions count and using a special distance coefficient:\nthe more missions driven and the more distance between a start and destination point, the more the commission.";

	return ShowPlayerDialog(playerid, DIALOG_TAXI_HELP, DIALOG_STYLE_MSGBOX, "Taxi Missions", stringToPrint, "Close", "");
}

stock ShowTowHelpDialog(playerid)
{
	new 
		stringToPrint[1024] = "{FFD700}Tow Missions{FFFFFF}\n\nFor a mission to be started, a player needs to be driving any tow truck.\nThese vehicles are located at SF docks, where the car impound checkpoint is located too. A mission is started using the {FFD700}/tow{FFFFFF} command.\nPlayer should be using the controls for the hook rising and downing.\nThe hook must be full risen to tow any vehicle and using the {FFD700}SUBMISSION_KEY{FFFFFF} a vehicle is towed.\n\n{FFD700}Commissions{FFFFFF}\n\nA commission is calculated using the done missions count and using the special distance coefficient:\nthe more missions done and the more distance between the a mission start and the checkpoint, the more commission is earned.";

	return ShowPlayerDialog(playerid, DIALOG_TOW_HELP, DIALOG_STYLE_MSGBOX, "Tow Missions", stringToPrint, "Close", "");
}

stock ShowTruckingHelpDialog(playerid)
{
	new 
		stringToPrint[1024] = "{FFD700}Trucking Missions{FFFFFF}\n\nA mission can be started using the {FFD700}/truck{FFFFFF} command.\nTo start the mission properly, player needs to drive a truck with a proper trailer attached.\nTrucks and trailers are usually located at petrol stations all across the map.\nA mission cannot be done without a trailer, so it needs to be attached the whole time.\n\n{FFD700}Commissions{FFFFFF}\n\nA trucking mission commission is calculated the similar way as at the taxi missions:\nthere is a base ($10k) and bonus taken from the mission done count and distance between the start and destination points.";

	return ShowPlayerDialog(playerid, DIALOG_TRUCKING_HELP, DIALOG_STYLE_MSGBOX, "Trucking Missions", stringToPrint, "Close", "");
}

stock ShowCombatHelpDialog(playerid)
{
	new 
		stringToPrint[1024] = "{FFD700}Combat Missions{FFFFFF}\n\nA combat mission cna be invoked using the {FFD700}/combat{FFFFFF} command.\nCurrent settings spawn around 21 NPCs inside the LV Planning Centre interior.\nThe goal is to pick up as many briefcases as possible before leaving the interior at the top of the interior.\nThen, using a helicopter, a player is to carry the briefcases to the docks in LS to exchange them with money ($0.5M per briefcases).";

	return ShowPlayerDialog(playerid, DIALOG_COMBAT_HELP, DIALOG_STYLE_MSGBOX, "Combat Missions", stringToPrint, "Close", "");
}

stock ShowPropertyHelpDialog(playerid)
{
	new 
		stringToPrint[2048] = "{FFD700}Properties{FFFFFF}\n\nA property is a special type of building that can be either bought (a personal property), or rented (a commercial one).\n\n{FFD700}Personal properties{FFFFFF}\n\nA personal property can be bought using a custom dialog window that is shown to player when enterying a green house pickup.\nThe cost of the personal property is set a bit high, but according to other costs/commissions in the game it is still affordabele.\nThe perosnal property has a common private interior with a palette of pickups (health, skins, drugz and the exit pickup).\nThe property can be sold too, but a 10%% commission is taken by the real estate broker.\nA list of personal properties can be invoked using the {FFD700}/property{FFFFFF} command.\nThe personal property can be used as a spawn point and a custom vehicle can be attached to it as well.\n\n{FFD700}Commercial properties{FFFFFF}\n\nA commercial property is for rent only. It is usually a business located all across the map.\nWhen a player rents this type of property, a rent-lock is activated. This means that no player can rent it away from such player for 3 days.\nThe rented property generates a periodic commission, which is given to player in cash with a custom salary altogether.";

	return ShowPlayerDialog(playerid, DIALOG_PROPERTY_HELP, DIALOG_STYLE_MSGBOX, "Properties Info", stringToPrint, "Close", "");
}

stock ShowRaceHelpDialog(playerid)
{
	new 
		stringToPrint[2048] = "{FFD700}Racing{FFFFFF}\n\nThis gamemode introduces a variety of racing options. A list of all races available can be invoked using the {FFD700}/race{FFFFFF} command.\nEach race has its start/register cost and a prize in dollars.\nThere are 3 types of races: air, ground and naval.\nBefore selecting a race, a player has to be inside any (suitable) vehicle as a driver.\nWhen a race is selected, the player is ported/warped to the starting point of such race.\nThe race starts when a player reaches the first race checkpoint.\nTo finish a race, all checkpoints have to be reached.\nDuring a race, the vehicle cannot be fixed using the {FFD700}/fix{FFFFFF} command, but a car mechanic can repair the vehicle though (so consider taking one with you when racing).\nThere is no limitation for vehicles (yet), this means that the race can be finished on foot too (after leaving a vehicle after a player registers themselves to the race).\nA race can be left prematurely by the {FFD700}/race{FFFFFF} command too.\n\n{FFD700}High Scores{FFFFFF}\n\nEach race being finished is listed in the high scores table: try the {FFD700}/scores{FFFFFF} command to invoke it.\nEach table shows the first 3 positions of racers ordered by the time elapsed when finishing such race (the lower, the better).";

	return ShowPlayerDialog(playerid, DIALOG_RACE_HELP, DIALOG_STYLE_MSGBOX, "Racing Info", stringToPrint, "Close", "");
}

stock ShowTaxiMissionStartOptionsDialog(playerid)
{
	new 
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "%s%s%s%s",
			"Las Venturas\n",
			"San Fierro\n",
			"Los Santos\n",
			"Whole Map"
		);

	return ShowPlayerDialog(playerid, DIALOG_TAXI_START_OPTIONS, DIALOG_STYLE_LIST, "Taxi Mission", stringToPrint, "Select", "Close");
}

stock ShowTaxiMissionOptionsDialog(playerid)
{
	new
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "%s%s",
			"Show next destination\n",
			"Exit minigame"
		);

	return ShowPlayerDialog(playerid, DIALOG_TAXI_OPTIONS, DIALOG_STYLE_LIST, "Taxi Mission Options", stringToPrint, "Select", "Close");
}

stock ShowHighScoresOptionsDialog(playerid)
{
	new 
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "%s%s%s%s%s%s",
			"Races\n",
			"Deathmatch\n",
			"Missions\n",
			"Combat\n",
			"PlayTime\n",
			"Properties"
		);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_OPTIONS, DIALOG_STYLE_LIST, "High Scores", stringToPrint, "Select", "Close");
}

stock ShowHighScoresPlayTimeDialog(playerid)
{
	new 
		query[512] = "SELECT id, nickname, playtime FROM users WHERE playtime IS NOT 0 ORDER BY playtime DESC LIMIT 30";

	new 
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for playtime!");
		print(query);
		return 0;
	}

	if (!DB_GetRowCount(result))
	{
		print("ShowHighScoresPlayTimeDialog: nothing to load from the database");
		DB_FreeResultSet(result);
		return 1;
	}

	new 
		i = 1, 
		stringToPrint[2048] = "{FFD700}Top 30 players by Playtime:{FFFFFF}\n";

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			value;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		value = DB_GetFieldIntByName(result, "playtime");

		format(stringToPrint, sizeof(stringToPrint), "%s\n%2d: %3d h %2d min %2d sec \t\t {FFD700}%s{FFFFFF}", 
				stringToPrint, 
				i, 
				value / 1000 / 3600,
				value / 1000 / 60 % 60,
				value / 1000 % 60,
				nickname
			);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_PLAYTIME, DIALOG_STYLE_MSGBOX, "High Scores: PlayTime", stringToPrint, "Close", "");
}

stock ShowHighScoresPropertiesDialog(playerid)
{
	// Areas 0..3 = whole map, LV, SF, LS -- matching the CASE buckets in the two
	// queries below
	new areaNames[4][] =
	{
		"Whole Map",
		"Las Venturas",
		"San Fierro",
		"Los Santos"
	};

	new
		totalArea[4],
		query[768];

	//
	//  Totals per area, in one pass
	//

	query = "WITH base AS (SELECT name FROM properties WHERE type = 2) SELECT 0 AS area, COUNT(*) AS total FROM base UNION ALL SELECT 1, COUNT(*) FROM base WHERE name LIKE 'LV: %' UNION ALL SELECT 2, COUNT(*) FROM base WHERE name LIKE 'SF: %' UNION ALL SELECT 3, COUNT(*) FROM base WHERE name LIKE 'LS: %' ORDER BY area";

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);

	if (!result)
	{
		print("Database error: cannot read high_scores data for properties (total count)!");
		print(query);

		return 0;
	}

	if (DB_GetRowCount(result))
	{
		do
		{
			new
				area = DB_GetFieldIntByName(result, "area");

			if (area >= 0 && area < sizeof(totalArea))
			{
				totalArea[area] = DB_GetFieldIntByName(result, "total");
			}
		}
		while (DB_SelectNextRow(result));
	}

	DB_FreeResultSet(result);

	//
	//  Top 3 per area, in one pass. Rows come back ordered by area then rank, but
	//  they are buffered rather than printed directly: an area with no owners
	//  still needs its heading, and RANK() can return more than three rows on a
	//  tie.
	//

	new
		rowArea[MAX_PROPERTY_RANK_ROWS],
		rowRank[MAX_PROPERTY_RANK_ROWS],
		rowCount[MAX_PROPERTY_RANK_ROWS],
		rowNickname[MAX_PROPERTY_RANK_ROWS][MAX_PLAYER_NAME],
		rowTotal = 0;

	query = "WITH base AS (SELECT user_id, name FROM properties WHERE occupied = 1 AND type = 2 AND user_id > 0), tagged AS (SELECT user_id, 0 AS area FROM base UNION ALL SELECT user_id, 1 FROM base WHERE name LIKE 'LV: %' UNION ALL SELECT user_id, 2 FROM base WHERE name LIKE 'SF: %' UNION ALL SELECT user_id, 3 FROM base WHERE name LIKE 'LS: %'), counted AS (SELECT area, user_id, COUNT(*) AS property_count, RANK() OVER (PARTITION BY area ORDER BY COUNT(*) DESC) AS rank FROM tagged GROUP BY area, user_id) SELECT c.area, c.rank, c.property_count, u.nickname FROM counted AS c JOIN users AS u ON u.id = c.user_id WHERE c.rank <= 3 ORDER BY c.area, c.rank";

	result = DB_ExecuteQuery(gDbConnectionHandle, query);

	if (!result)
	{
		print("Database error: cannot read high_scores data for properties!");
		print(query);

		return 0;
	}

	if (DB_GetRowCount(result))
	{
		do
		{
			if (rowTotal >= MAX_PROPERTY_RANK_ROWS)
			{
				break;
			}

			rowArea[rowTotal] = DB_GetFieldIntByName(result, "area");
			rowRank[rowTotal] = DB_GetFieldIntByName(result, "rank");
			rowCount[rowTotal] = DB_GetFieldIntByName(result, "property_count");

			DB_GetFieldStringByName(result, "nickname", rowNickname[rowTotal], MAX_PLAYER_NAME);

			rowTotal++;
		}
		while (DB_SelectNextRow(result));
	}

	DB_FreeResultSet(result);

	//
	//  Render.
	//

	new
		stringToPrint[1024] = "{FFD700}Top 3 players by rented property count:{FFFFFF}\n";

	for (new i = 0; i < sizeof(areaNames); i++)
	{
		format(stringToPrint, sizeof(stringToPrint), "%s\n\n{FFD700}%s{FFFFFF}:\n", stringToPrint, areaNames[i]);

		for (new j = 0; j < rowTotal; j++)
		{
			if (rowArea[j] != i)
			{
				continue;
			}

			// An area with no type-2 properties would divide by zero here.
			new
				Float: share = totalArea[i] ? floatmul(floatdiv(rowCount[j], totalArea[i]), 100.0) : 0.0;

			format(stringToPrint, sizeof(stringToPrint), "%s\n%d. {00FF00}%3d{FFFFFF} (%2.2f %%)\t\t{FFD700}%s{FFFFFF}",
					stringToPrint,
					rowRank[j],
					rowCount[j],
					share,
					rowNickname[j]
				);
		}
	}

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_PROPERTIES, DIALOG_STYLE_MSGBOX, "High Scores: Properties", stringToPrint, "Close", "");
}

stock ShowHighScoresDeathmatchDialog(playerid)
{
	new 
		query[512] = "SELECT s.value, u.nickname FROM ( SELECT type, value, user_id, ROW_NUMBER() OVER (PARTITION BY type ORDER BY value ASC) AS rank FROM high_scores ) s JOIN users u ON u.id = s.user_id WHERE s.rank <= 5 AND s.type = 2 ORDER BY s.value DESC, s.rank";

	new 
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for deathmatch!");
		print(query);
		return 0;
	}

	if (!DB_GetRowCount(result))
	{
		print("ShowHighScoresDeathmatchDialog: nothing to load from the database");
		DB_FreeResultSet(result);
		return 1;
	}

	new
		i = 1,
		stringToPrint[512] = "{FFD700}Top 5 Deathmatch winners:{FFFFFF}\n";

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			value;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		value = DB_GetFieldIntByName(result, "value");

		format(stringToPrint, sizeof(stringToPrint), "%s\n%d: {00FF00}%3d\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, value, nickname);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_DEATHMATCH, DIALOG_STYLE_MSGBOX, "High Scores: Deathmatch", stringToPrint, "Close", "");
}

stock ShowHighScoresMissionListDialog(playerid)
{
	new
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "%s%s%s%s%s%s%s",
			"Combat\n",
			"Drug\n",
			"Rampage\n",
			"Rob\n",
			"Taxi\n",
			"Tow\n",
			"Truck"
		);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_MISSION_LIST, DIALOG_STYLE_LIST, "High Scores: Missions", stringToPrint, "Select", "Back");
}

#include "modules/taxi.pwn"

stock ShowHighScoresMissionTaxiDialog(playerid)
{
	new 
		query[512] = "SELECT s.value, s.spec_id, u.nickname FROM ( SELECT type, value, spec_id, user_id, ROW_NUMBER() OVER (PARTITION BY type ORDER BY value DESC) AS rank FROM high_scores ) s JOIN users u ON u.id = s.user_id WHERE s.rank <= 10 AND s.type = 3 ORDER BY s.value DESC, s.rank";

	new 
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for taxi missions!");
		print(query);
		return 0;
	}

	new
		i = 1,
		stringToPrint[2048] = "{FFD700}Top 10 Taxi missions and players{FFFFFF}\n";

	do
	{
		new
			nickname[MAX_PLAYER_NAME],
			areaid,
			area[32],
			value;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		value = DB_GetFieldIntByName(result, "value");
		areaid = DB_GetFieldIntByName(result, "spec_id");

		switch (areaid)
		{
			case AREA_LV:
				{
					area = "(Las Venturas)";
				}
			case AREA_SF:
				{
					area = "(San Fierro)";
				}
			case AREA_LS:
				{
					area = "(Los Santos)";
				}
			case AREA_ALL:
				{
					area = "(Whole map)";
				}
		}

		if (value)
		{
			format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF} %16s\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, value, area, nickname);
			i++;
		}
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	query = "SELECT ROW_NUMBER() OVER (ORDER BY MAX(value) DESC) AS rank, u.nickname, spec_id, MAX(value) AS top_mission_count FROM high_scores AS h JOIN users AS u ON u.id = user_id WHERE type = 3 GROUP BY user_id ORDER BY top_mission_count DESC LIMIT 10;";

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for taxi missions (2)!");
		print(query);
		return 0;
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n", stringToPrint);
	i = 1;

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			areaid, 
			area[32], 
			value;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		value = DB_GetFieldIntByName(result, "top_mission_count");
		areaid = DB_GetFieldIntByName(result, "spec_id");

		switch (areaid)
		{
			case AREA_LV:
				{
					area = "(Las Venturas)";
				}
			case AREA_SF:
				{
					area = "(San Fierro)";
				}
			case AREA_LS:
				{
					area = "(Los Santos)";
				}
			case AREA_ALL:
				{
					area = "(Whole map)";
				}
		}

		if (value)
		{
			format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF} %16s\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, value, area, nickname);
			i++;
		}
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_MISSION_TAXI, DIALOG_STYLE_MSGBOX, "High Scores: Taxi Missions", stringToPrint, "Back", "");
}

stock ShowHighScoresMissionTruckDialog(playerid)
{
	new
		stringToPrint[2048],
		query[] = "SELECT s.value, s.spec_id, u.nickname FROM ( SELECT type, value, spec_id, user_id, ROW_NUMBER() OVER (PARTITION BY type ORDER BY value DESC) AS rank FROM high_scores ) s JOIN users u ON u.id = s.user_id WHERE s.rank <= 10 AND s.type = 4 ORDER BY s.value DESC, s.rank";

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for trucking missions!");
		print(query);
		return 0;
	}

	new
		i = 1;
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Top 10 Trucking missions and players{FFFFFF}\n");

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			value;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		value = DB_GetFieldIntByName(result, "value");

		if (value)
		{
			format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF}\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, value, nickname);
			i++;
		}
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	query = "SELECT ROW_NUMBER() OVER (ORDER BY MAX(value) DESC) AS rank, u.nickname, spec_id, MAX(value) AS top_mission_count FROM high_scores AS h JOIN users AS u ON u.id = user_id WHERE type = 4 GROUP BY user_id ORDER BY top_mission_count DESC LIMIT 10;";

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for trucking missions (2)!");
		print(query);
		return 0;
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n", stringToPrint);
	i = 1;

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			value;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		value = DB_GetFieldIntByName(result, "top_mission_count");

		if (value)
		{
			format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF}\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, value, nickname);
			i++;
		}
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_MISSION_TRUCK, DIALOG_STYLE_MSGBOX, "High Scores: Truck Mission", stringToPrint, "Back", "");
}

stock ShowHighScoresMissionTowDialog(playerid)
{
	new
		stringToPrint[2048],
		query[] = "SELECT s.value, s.spec_id, u.nickname FROM ( SELECT type, value, spec_id, user_id, ROW_NUMBER() OVER (PARTITION BY type ORDER BY value DESC) AS rank FROM high_scores ) s JOIN users u ON u.id = s.user_id WHERE s.rank <= 10 AND s.type = 6 ORDER BY s.spec_id DESC, s.rank";

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for tow missions!");
		print(query);
		return 0;
	}

	new
		i = 1;
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Top 10 Tow missions and players{FFFFFF}\n");

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			done, 
			models;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		models = DB_GetFieldIntByName(result, "spec_id");
		done = DB_GetFieldIntByName(result, "value");

		if (done)
		{
			format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF} ({00FF00}%d{FFFFFF} models)\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, done, models, nickname);
			i++;
		}
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	query = "SELECT ROW_NUMBER() OVER (ORDER BY MAX(value) DESC) AS rank, u.nickname, spec_id, MAX(value) AS vehicle_count FROM high_scores AS h JOIN users AS u ON u.id = user_id WHERE type = 6 GROUP BY user_id ORDER BY spec_id DESC LIMIT 10;";

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for tow missions (2)!");
		print(query);
		return 0;
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n", stringToPrint);
	i = 1;

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			done, 
			models;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		models = DB_GetFieldIntByName(result, "spec_id");
		done = DB_GetFieldIntByName(result, "vehicle_count");

		if (done)
		{
			format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF} ({00FF00}%d{FFFFFF} models)\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, done, models, nickname);
			i++;
		}
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_MISSION_TOW, DIALOG_STYLE_MSGBOX, "High Scores: Missions", stringToPrint, "Back", "");
}

stock ShowHighScoresRampageDialog(playerid)
{
	new
		stringToPrint[4096],
		// Top runs across every mission, ranked by kills. `time` is the
		// countdown left at the end, so more of it means a faster run and
		// breaks ties.
		query[512] = "SELECT s.value, s.spec_id, u.nickname, s.time, r.name AS rampage_name FROM high_scores s JOIN users u ON u.id = s.user_id LEFT JOIN rampages r ON r.id = s.spec_id WHERE s.type = 7 AND s.value > 0 ORDER BY s.value DESC, s.time DESC LIMIT 10";

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for rampages!");
		print(query);
		return 0;
	}

	new
		i = 1;
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Top 10 rampage runs (all missions){FFFFFF}\n");

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			rampageName[64],
			killed, 
			time;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		DB_GetFieldStringByName(result, "rampage_name", rampageName, sizeof(rampageName));
		killed = DB_GetFieldIntByName(result, "value");
		time = 300000 - DB_GetFieldIntByName(result, "time");

		if (!killed)
		{
			continue;
		}
			
		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF}\t%2d:%02d ({FFD700}%s{FFFFFF})\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, killed, time / 1000 / 60, time / 1000 % 60, rampageName, nickname);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	// Each player's best run, again ranked by kills. With MAX() SQLite takes
	// the bare columns (time, mission) from the row that holds the maximum.
	query = "SELECT u.nickname, h.time, h.spec_id, r.name AS rampage_name, MAX(h.value) AS killed FROM high_scores AS h JOIN users AS u ON u.id = h.user_id LEFT JOIN rampages AS r ON r.id = h.spec_id WHERE h.type = 7 AND h.value > 0 GROUP BY h.user_id ORDER BY killed DESC, h.time DESC LIMIT 10";

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for rampages (2)!");
		print(query);
		return 0;
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n\n{FFD700}Best run per player{FFFFFF}\n", stringToPrint);
	i = 1;

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			rampageName[64],
			killed, 
			time;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		DB_GetFieldStringByName(result, "rampage_name", rampageName, sizeof(rampageName));
		killed = DB_GetFieldIntByName(result, "killed");
		time = 300000 - DB_GetFieldIntByName(result, "time");

		if (!killed)
		{
			continue;
		}
		
		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF}\t%2d:%02d ({FFD700}%s{FFFFFF})\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, killed, time / 1000 / 60, time / 1000 % 60, rampageName, nickname);
		i++;

	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_RAMPAGE, DIALOG_STYLE_MSGBOX, "High Scores: Rampages", stringToPrint, "Back", "");
}

stock ShowHighScoresMissionRobDialog(playerid)
{
	new
		stringToPrint[2048],
		// Top runs ranked by money earned; the robbed property count (spec_id)
		// breaks ties.
		query[512] = "SELECT s.value, s.spec_id, u.nickname FROM high_scores s JOIN users u ON u.id = s.user_id WHERE s.type = 9 AND s.value > 0 ORDER BY s.value DESC, s.spec_id DESC LIMIT 10";

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for rob missions!");
		print(query);
		return 0;
	}

	new
		i = 1;
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Top 10 Rob missions{FFFFFF}\n");

	do
	{
		new
			nickname[MAX_PLAYER_NAME],
			earned,
			robbed;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		earned = DB_GetFieldIntByName(result, "value");
		robbed = DB_GetFieldIntByName(result, "spec_id");

		if (!earned)
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}$%d{FFFFFF} ({00FF00}%d{FFFFFF} robbed)\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, earned, robbed, nickname);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	// Each player's best run. With MAX() SQLite takes the bare spec_id from
	// the row that holds the maximum.
	query = "SELECT u.nickname, h.spec_id, MAX(h.value) AS earned FROM high_scores AS h JOIN users AS u ON u.id = h.user_id WHERE h.type = 9 AND h.value > 0 GROUP BY h.user_id ORDER BY earned DESC LIMIT 10";

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for rob missions (2)!");
		print(query);
		return 0;
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n\n{FFD700}Best run per player{FFFFFF}\n", stringToPrint);
	i = 1;

	do
	{
		new
			nickname[MAX_PLAYER_NAME],
			earned,
			robbed;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		earned = DB_GetFieldIntByName(result, "earned");
		robbed = DB_GetFieldIntByName(result, "spec_id");

		if (!earned)
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}$%d{FFFFFF} ({00FF00}%d{FFFFFF} robbed)\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, earned, robbed, nickname);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_MISSION_ROB, DIALOG_STYLE_MSGBOX, "High Scores: Rob Missions", stringToPrint, "Back", "");
}

stock ShowHighScoresMissionDrugDialog(playerid)
{
	new
		stringToPrint[2048],
		query[512] = "SELECT s.value, s.spec_id, u.nickname, s.time FROM ( SELECT type, value, spec_id, user_id, time, ROW_NUMBER() OVER (PARTITION BY type ORDER BY value DESC) AS rank FROM high_scores ) s JOIN users u ON u.id = s.user_id WHERE s.rank <= 10 AND s.type = 8 ORDER BY s.value DESC, s.rank";

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for drug missions!");
		print(query);
		return 0;
	}

	new
		i = 1;
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Top 10 Drug missions and players{FFFFFF}\n");

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			amount,
			time;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		amount = DB_GetFieldIntByName(result, "value");
		time = DB_GetFieldIntByName(result, "time");

		if (!amount)
		{
			continue;
		}
			
		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF}\t %3d:%02d min\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, amount, time / 1000 / 60, time / 1000 % 60, nickname);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	query = "SELECT ROW_NUMBER() OVER (ORDER BY MAX(value) DESC) AS rank, u.nickname, time, spec_id, MAX(value) AS amount FROM high_scores AS h JOIN users AS u ON u.id = user_id WHERE type = 8 GROUP BY user_id ORDER BY MAX(value) DESC LIMIT 10;";

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for drug missions (2)!");
		print(query);
		return 0;
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n", stringToPrint);
	i = 1;

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			amount,
			time;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		amount = DB_GetFieldIntByName(result, "amount");
		time = DB_GetFieldIntByName(result, "time");

		if (!amount)
		{
			continue;
		}
			
		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF}\t %3d:%02d min\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, amount, time / 1000 / 60, time / 1000 % 60, nickname);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_MISSION_DRUG, DIALOG_STYLE_MSGBOX, "High Scores: Drug Missions", stringToPrint, "Back", "");
}

stock ShowHighScoresCombatDialog(playerid)
{
	new 
		query[512] = "SELECT s.value, s.spec_id, u.nickname FROM ( SELECT type, value, spec_id, user_id, ROW_NUMBER() OVER (PARTITION BY type ORDER BY value DESC) AS rank FROM high_scores ) s JOIN users u ON u.id = s.user_id WHERE s.rank <= 10 AND s.type = 5 ORDER BY s.value DESC, s.rank", 
		stringToPrint[1024];

	new 
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for combat missions!");
		print(query);
		return 0;
	}

	new 
		i = 1, 
		s = 0;

	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Top 10 Combat missions and players{FFFFFF}\n");

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			value, 
			missionid;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		missionid = DB_GetFieldIntByName(result, "spec_id");
		value = DB_GetFieldIntByName(result, "value");

		if (!missionid)
		{
			i = 0;
		}

		if (s != missionid)
		{
			i = 1;
		}
		s = missionid;

		if (!value)
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF} briefcases (mission no. %d)\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, value, missionid, nickname);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	query = "SELECT ROW_NUMBER() OVER (ORDER BY MAX(value) DESC) AS rank, u.nickname, spec_id, MAX(value) AS done FROM high_scores AS h JOIN users AS u ON u.id = user_id WHERE type = 5 GROUP BY user_id ORDER BY spec_id DESC LIMIT 10;";

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot read high_scores data for combat missions (2)!");
		print(query);
		return 0;
	}

	format(stringToPrint, sizeof(stringToPrint), "%s\n", stringToPrint);
	i = 1;

	do
	{
		new 
			nickname[MAX_PLAYER_NAME], 
			done, 
			missionid;

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		missionid = DB_GetFieldIntByName(result, "spec_id");
		done = DB_GetFieldIntByName(result, "done");

		if (!done)
		{
			continue;
		}

		format(stringToPrint, sizeof(stringToPrint), "%s\n{FFFFFF}%d: {00FF00}%3d{FFFFFF} briefcases (mission no. %d)\t\t {FFD700}%s{FFFFFF}", stringToPrint, i, done, missionid, nickname);
		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_HIGH_SCORES_COMBAT, DIALOG_STYLE_MSGBOX, "High Scores: Combat Mission", stringToPrint, "Back", "");
}

stock ShowCombatListDialog(playerid)
{
	new 
		stringToPrint[512], 
		query[256] = "select id, name from combat_mission where id > 0";

	new 
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot fetch combat mission list");
		print(query);
		return 1;
	}

	if (!DB_GetRowCount(result))
	{
		print("ShowCombatListDialog: nothing to load from the database");
		return 1;
	}

	do
	{
		new 
			id, 
			name[64];

		id = DB_GetFieldIntByName(result, "id");
		DB_GetFieldStringByName(result, "name", name, sizeof(name));

		format(stringToPrint, sizeof(stringToPrint), "%s%2d: %s\n", stringToPrint, id, name);
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_COMBAT_LIST, DIALOG_STYLE_LIST, "Combat Missions", stringToPrint, "Select", "Close");
}

stock ShowPlayerLocaleListDialog(playerid)
{
	new 
		stringToPrint[128], 
		query[64] = "SELECT lang_name FROM locale_types";

	new 
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot fetch locale lang names");
		print(query);
		return 1;
	}

	if (!DB_GetRowCount(result))
	{
		print("ShowPlayerLocaleListDialog: nothing to load from the database");
		return 1;
	}

	do
	{
		new 
			name[64];

		DB_GetFieldStringByName(result, "lang_name", name, sizeof(name));

		format(stringToPrint, sizeof(stringToPrint), "%s%s\n", stringToPrint, name);
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_LOCALE_LIST, DIALOG_STYLE_LIST, "Localization List", stringToPrint, "Select", "Close");
}

stock ShowBlackMarketItemListDialog(playerid)
{
	new 
		stringToPrint[1024],
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, 
			"SELECT i.id, u.id AS uid, u.nickname, t.id AS tid, t.name, i.amount, i.value, p.price FROM (SELECT id, drug_type, settler_id, amount, value FROM black_market_items) i JOIN users u ON u.id = i.settler_id JOIN drug_types t ON t.id = i.drug_type JOIN drug_prices p ON p.id = i.drug_type");
	if (!result) 
	{
		print("Database error: cannot fetch black market items!");
		return 1;
	}

	if (!DB_GetRowCount(result))
	{
		DB_FreeResultSet(result);
		return SendClientMessage(playerid, COLOR_YELLOW, "[ MARKET ] No offers set on market!");
	}

	new 
		i = 0;

	do
	{
		if (i + 1 == MAX_MARKET_ITEMS)
		{
			break;
		}

		new 
			settler_id = DB_GetFieldIntByName(result, "uid"),
		    	offer_id = DB_GetFieldIntByName(result, "id"),
		    	type = DB_GetFieldIntByName(result, "tid") - 1,
		    	Float: amount = DB_GetFieldFloatByName(result, "amount"),
		   	price = DB_GetFieldIntByName(result, "price"),
			value = DB_GetFieldIntByName(result, "value"),
			nickname[MAX_PLAYER_NAME], drug_name[64];

		if (!amount)
		{
			break;
		}

		DB_GetFieldStringByName(result, "nickname", nickname, sizeof(nickname));
		DB_GetFieldStringByName(result, "name", drug_name, sizeof(drug_name));

		gBlackMarketItems[i][OrmID] = offer_id;
		gBlackMarketItems[i][SettlerID] = settler_id;
		gBlackMarketItems[i][Amount] = amount;
		gBlackMarketItems[i][Value] = value;
		gBlackMarketItems[i][Type] = DrugType: type;

		format(stringToPrint, sizeof(stringToPrint), "%s{FFFFFF}[%3d] {FFD700}%.2f{FFFFFF} %s (%s): {00FF00}$%d{FFFFFF} (mkt: %d)\n",
				stringToPrint,
				offer_id,
				amount,
				drug_name,
				nickname,
				value,
				floatround(price * gBlackMarketRatio)
			);

		i++;
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_BLACK_MARKET_LIST, DIALOG_STYLE_LIST, "Black Market Items", stringToPrint, "Buy", "Close");
}

stock ShowBlackMarketMainDialog(playerid, bool: withFence = false)
{
	new 
		stringToPrint[128] = "List actual market items\nPlace new offer";

	if (withFence)
	{
		strcat(stringToPrint, "\nSell to the fence (Dealerz)");
	}

	return ShowPlayerDialog(playerid, DIALOG_BLACK_MARKET_MAIN, DIALOG_STYLE_LIST, "Black Market Mainmenu", stringToPrint, "Select", "Close");
}

stock ShowFenceDialog(playerid)
{
	if (gPlayers[playerid][TeamID] != TEAM_DEALERS)
	{
		return SendClientMessageLocalized(playerid, I18N_FENCE_DEALERZ_ONLY);
	}

	new
		unitsLeft,
		dollarsLeft;

	if (!GetFenceAllowance(playerid, unitsLeft, dollarsLeft))
	{
		return SendClientMessageLocalized(playerid, I18N_FENCE_CLOSED);
	}

	new 
		caption[64],
		stringToPrint[512] = "Substance/stuff\tIn pockets\tFence pays per unit";

	for (new i = 0; i < MAX_DRUG_TYPES; i++)
	{
		new 
			partial[64];

		format(partial, sizeof(partial), "\n%s\t%d\t$%.2f", gDrugz[i][DrugName], gPlayers[playerid][Drugs][i], GetFenceUnitPrice(i));
		strcat(stringToPrint, partial, sizeof(stringToPrint));
	}

	format(caption, sizeof(caption), "Fence (left this hour: %d g, $%d)", unitsLeft, dollarsLeft);

	return ShowPlayerDialog(playerid, DIALOG_FENCE_LIST, DIALOG_STYLE_TABLIST_HEADERS, caption, stringToPrint, "Select", "Close");
}

stock ShowFenceAmountDialog(playerid)
{
	new
		drugid = _: gFenceSelectedDrug[playerid] - 1;

	if (drugid < 0 || drugid >= MAX_DRUG_TYPES)
	{
		return 1;
	}

	new 
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}Fence{FFFFFF}\n\nSubstance: {FFD700}%s{FFFFFF}\nIn pockets: {00FF00}%d{FFFFFF}\nFence pays (per unit): {00FF00}$%.2f{FFFFFF}\n\nSet the amount you want to sell:",
			gDrugz[drugid][DrugName],
			gPlayers[playerid][Drugs][drugid],
			GetFenceUnitPrice(drugid)
		);

	return ShowPlayerDialog(playerid, DIALOG_FENCE_AMOUNT, DIALOG_STYLE_INPUT, "Fence", stringToPrint, "Sell", "Close");
}

stock ShowBlackMarketNewDialog(playerid)
{
	new 
		stringToPrint[512] = "Substance/stuff\tIn pockets\tMarket price";

	new DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, "SELECT id, name, price FROM drug_prices");
	if (!result) 
	{
		print("Database error: cannot fetch drug type names and prices!");
		return 1;
	}

	do
	{
		new 
			id = DB_GetFieldIntByName(result, "id");
		if (!id)
		{
			continue;
		}

		new 
			name[64],
			price = DB_GetFieldIntByName(result, "price");

		DB_GetFieldStringByName(result, "name", name, sizeof(name));

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d\t%d", 
				stringToPrint, 
				name, 
				gPlayers[playerid][Drugs][id - 1], 
				floatround(price * gBlackMarketRatio) 
			);
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_BLACK_MARKET_NEW, DIALOG_STYLE_TABLIST_HEADERS, "Black Market New Offer", stringToPrint, "Select", "Close");
}

stock ShowBlackMarketAmountDialog(playerid)
{
	new 
		stringToPrint[256] = "{FFD700}New Market Offer{FFFFFF}\n\nSet the amount you want to place in offer:";

	return ShowPlayerDialog(playerid, DIALOG_BLACK_MARKET_AMOUNT, DIALOG_STYLE_INPUT, "Black Market New Offer", stringToPrint, "Set", "Close");
}

stock ShowBlackMarketValueDialog(playerid)
{
	new 
		stringToPrint[256] = "{FFD700}New Market Offer{FFFFFF}\n\nSet the value per unit you want to place in offer:";

	return ShowPlayerDialog(playerid, DIALOG_BLACK_MARKET_VALUE, DIALOG_STYLE_INPUT, "Black Market New Offer", stringToPrint, "Set", "Close");
}

stock ShowDealMainDialog(playerid)
{
	new 
		stringToPrint[512] = "Substance/stuff\tIn pockets\tMarket price";

	new DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, "SELECT id, name, price FROM drug_prices");
	if (!result) 
	{
		print("Database error: cannot fetch drug type names and prices!");
		return 1;
	}

	do
	{
		new 
			id = DB_GetFieldIntByName(result, "id");
		if (!id)
		{
			continue;
		}

		new 
			name[64],
			price = DB_GetFieldIntByName(result, "price");

		DB_GetFieldStringByName(result, "name", name, sizeof(name));

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d\t%d",
				stringToPrint,
				name,
				gPlayers[playerid][Drugs][id - 1],
				floatround(price * gBlackMarketRatio)
			);
	}
	while (DB_SelectNextRow(result));

	DB_FreeResultSet(result);

	return ShowPlayerDialog(playerid, DIALOG_DEAL_MAIN, DIALOG_STYLE_TABLIST_HEADERS, "New Deal Offer", stringToPrint, "Select", "Close");
}

stock ShowDealAmountDialog(playerid)
{
	new 
		stringToPrint[256] = "{FFD700}New Deal Offer{FFFFFF}\n\nSet the amount you want to place in offer:";

	return ShowPlayerDialog(playerid, DIALOG_DEAL_AMOUNT, DIALOG_STYLE_INPUT, "Deal New Offer", stringToPrint, "Set", "Close");
}

stock ShowDealValueDialog(playerid)
{
	new 
		stringToPrint[256] = "{FFD700}New Deal Offer{FFFFFF}\n\nSet the value per unit you want to place in offer:";

	return ShowPlayerDialog(playerid, DIALOG_DEAL_VALUE, DIALOG_STYLE_INPUT, "Deal New Offer", stringToPrint, "Set", "Close");
}

stock ShowDealPlayerListDialog(playerid)
{
	new 
		j = 0,
		stringToPrint[1024] = "Name\tID";

	for (new i = 0; i < MAX_PLAYERS; i++)
	{
		if (!IsPlayerConnected(i))
		{
			continue;
		}

		new 
			playerName[MAX_PLAYER_NAME];
		GetPlayerName(i, playerName);

		gPlayers[playerid][OnlinePlayerList][j++] = i;

		format(stringToPrint, sizeof(stringToPrint), "%s\n%s\t%d",
				stringToPrint,
				playerName,
				i
		      );
	}

	return ShowPlayerDialog(playerid, DIALOG_DEAL_PLAYER_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Player List", stringToPrint, "Goto", "Cancel");
}

stock ShowDealConfirmationDialog(playerid)
{
	if (!gPlayers[playerid][SelectedDrugID])
	{
		return 1;
	}

	new
		stringToPrint[256];
	format(stringToPrint, sizeof(stringToPrint), "{FFD700}New Deal Offer{FFFFFF}\n\nSubstance: {FFD700}%s{FFFFFF}\nAmount: {00FF00}%d{FFFFFF}\nValue (per unit): {00FF00}%d{FFFFFF}\n\nAre you accepting such offer?",
			gDrugz[ _: gPlayers[playerid][SelectedDrugID] - 1 ][DrugName],
			gPlayers[playerid][SelectedDrugAmount],
			gPlayers[playerid][SelectedDrugValue]
		);

	return ShowPlayerDialog(playerid, DIALOG_DEAL_CONFIRMATION, DIALOG_STYLE_MSGBOX, "Deal Confirmation", stringToPrint, "Accept", "Decline");
}

// The NPC taxi driver's offer (modules/taxistop.pwn), with what that amount
// is worth on the market for comparison.
stock ShowTaxiDriverDealDialog(playerid, DrugType: type, amount, price)
{
	new
		drugid = _: type - 1,
		stringToPrint[512];

	GetLocalizedString(playerid, I18N_TAXI_DEAL_OFFER_FMT, stringToPrint, sizeof(stringToPrint));
	format(stringToPrint, sizeof(stringToPrint), stringToPrint,
			gDrugz[drugid][DrugName],
			amount,
			price,
			floatround(float(gDrugz[drugid][DrugPrice] * amount) * gBlackMarketRatio)
		);

	return ShowPlayerDialog(playerid, DIALOG_TAXI_DRIVER_DEAL, DIALOG_STYLE_MSGBOX, "Taxi Driver", stringToPrint, "Buy", "No thanks");
}

#include "modules/rampage.pwn"

stock ShowRampageEditorMainDialog(playerid)
{
	new
		stringToPrint[192] = "Rampage Name\nRampage Location Type\nRampage Pickup Coords\nRampage NPC Coords\nRampage Weapon\nHealth Pickup Coords\nSave Rampage\nDiscard Recordings";

	// A fresh session (see ResetRampageEditor) takes the next free slot; a
	// running one keeps its slot so recordings never split across two.
	if (!gRampageEdit[playerid][Active])
	{
		new
			query[128] = "SELECT id FROM rampages ORDER BY id DESC LIMIT 1",
			slotid = 1;

		new
			DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);

		if (result)
		{
			if (DB_GetRowCount(result))
			{
				slotid = DB_GetFieldIntByName(result, "id") + 1;
			}

			DB_FreeResultSet(result);
		}

		if (slotid >= MAX_RAMPAGE_MISSION_COUNT)
		{
			new
				msg[128];

			format(msg, sizeof(msg), "[ EDIT ] All %d rampage slots are in use, raise MAX_RAMPAGE_MISSION_COUNT to add more!", MAX_RAMPAGE_MISSION_COUNT);
			return SendClientMessage(playerid, COLOR_RED, msg);
		}

		gRampageEdit[playerid][MissionID] = slotid;
		gRampageEdit[playerid][Active] = true;
	}

	gPlayers[playerid][EditingMode] = true;

	return ShowPlayerDialog(playerid, DIALOG_RAMPAGE_EDITOR_MAIN, DIALOG_STYLE_LIST, "Rampage Editor", stringToPrint, "Select", "Close");
}

stock ShowRampageEditorNameDialog(playerid)
{
	new
		stringToPrint[128] = "Set a new rampage mission name below:";

	return ShowPlayerDialog(playerid, DIALOG_RAMPAGE_EDITOR_NAME, DIALOG_STYLE_INPUT, "Rampage Editor: Name", stringToPrint, "Apply", "Close");
}

stock ShowRampageEditorWeaponDialog(playerid)
{
	new
		stringToPrint[128] = "Type in the weapon ID (1-46). Leave blank for a random gun on every run:";

	return ShowPlayerDialog(playerid, DIALOG_RAMPAGE_EDITOR_WEAPON, DIALOG_STYLE_INPUT, "Rampage Editor: Weapon ID", stringToPrint, "Apply", "Close");
}

stock ShowRampageEditorLocationTypeDialog(playerid)
{
	new
		stringToPrint[128] = "None\nLas Venturas\nSan Fierro\nLos Santos";

	return ShowPlayerDialog(playerid, DIALOG_RAMPAGE_EDITOR_LOCATION_TYPE, DIALOG_STYLE_LIST, "Rampage Editor: Location Type", stringToPrint, "Apply", "Close");
}

stock ShowNPCRecordingDialog(playerid)
{
	return ShowPlayerDialog(playerid, DIALOG_NPC_RECORD_SUFFIX, DIALOG_STYLE_INPUT, "NPC Recording Suffix", "Enter a suffix (xxx) for the recording file name (NPC_TRACK_xxx):\n\n", "Apply", "Cancel");
}

stock ShowPlayerQuestListDialog(playerid)
{
	new
		// 17 quests come to ~900 characters, room to grow before rows get cut off.
		stringToPrint[2048] = "Quest ID and Name\tReward\tProgress\tTarget";


	for (new i = 1; i < MAX_QUESTS; i++)
	{
		if (!gQuests[i][ID])
		{
			continue;
		}

		new
			color = (gPlayerQuests[playerid][i][Completed]) ? 0x00FF00 : 0xFFFFFF,
			PlayerLocale: locale = gPlayers[playerid][Locale];

		format(stringToPrint, sizeof(stringToPrint), "%s\n{%06x}%s\t%d\t{%06x}%d\t%d",
				stringToPrint,
				color,
				gQuestLabels[i][locale],
				gQuests[i][Reward],
				color,
				gPlayerQuests[playerid][i][Progress],
				gQuests[i][Target]
			);
	}

	return ShowPlayerDialog(playerid, DIALOG_QUEST_LIST, DIALOG_STYLE_TABLIST_HEADERS, "Quest List", stringToPrint, "Show", "Close");
}

stock ShowPlayerQuestDescDialog(playerid, questid)
{
	new
		PlayerLocale: locale = gPlayers[playerid][Locale],
		stringToPrint[512];

	format(stringToPrint, sizeof(stringToPrint), "{FFD700}%s{FFFFFF}\n\n%s",
			gQuestLabels[questid][locale],
			gQuestDesc[questid][locale]
		);

	return ShowPlayerDialog(playerid, DIALOG_QUEST_DESC, DIALOG_STYLE_MSGBOX, "Quest Description", stringToPrint, "Back", "");
}
