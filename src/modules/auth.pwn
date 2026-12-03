#if defined _CRL2_AUTH
	#endinput
#endif
#define _CRL2_AUTH

//
//  auth.pwn
//

#include "support/dialogs.pwn"

// SetPlayerAccountLogin sets the IsLogged Player value to 'true' if the <text> input, hashed, is equal to the hash stored in database.
stock SetPlayerAccountLogin(playerid, const text[])
{
	new 
		hashedPwd[65], 
		hashedPwdDb[65], 
		saltDb[17],
		query[256];

	// Fetch the sha256 hash and salt from DB
	format(query, sizeof(query), "SELECT id, pwdhash, salt FROM users WHERE nickname = '%s'", gPlayers[playerid][Name]);

	new 
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result) 
	{
		print("Database error: cannot fetch user data!");
		return 0;
	}

	DB_GetFieldStringByName(result, "pwdhash", hashedPwdDb, sizeof(hashedPwdDb));
	DB_GetFieldStringByName(result, "salt", saltDb, sizeof(saltDb));

	// Keep the ORM ID for further transactions
	gPlayers[playerid][OrmID] = DB_GetFieldIntByName(result, "id");

	DB_FreeResultSet(result);

	// Hash the input and compare it with the saved pwd fingerprint
	SHA256_Hash(text, saltDb, hashedPwd, sizeof(hashedPwd));

	if (strcmp(hashedPwd, hashedPwdDb))
	{
		SystemMsg(playerid, "[ AUTH ] Wrong password, try again!");
		return 0;
	}

	return CompletePlayerLogin(playerid);
}

// The account (gPlayers[playerid][OrmID]) is the player's: their data loaded,
// their world drawn, and spawned. Also remembered in a PVar, which the server
// keeps across a gamemode restart, so the next mode logs them in again
// (ResumePlayerAfterRestart).
stock CompletePlayerLogin(playerid)
{
	gPlayers[playerid][IsLogged] = true;
	SetPVarInt(playerid, PVAR_LOGIN_ORMID, gPlayers[playerid][OrmID]);

	LoadPlayerData(playerid);
	LoadPlayerProperties(playerid);
	LoadPlayerQuests(playerid);

	// Picks up the commercial properties a player already rents, which no
	// rent event reports until they rent another one.
	FireQuestLevelEvent(playerid, QUEST_EVT_COMMERCIAL_SHARE, GetPlayerCommercialShare(playerid));

	RedrawRealZones(playerid);

	// Draw mapicons for the user.
	AddMapicons(playerid);

	TogglePlayerControllable(playerid, true);

	// Skin, team and spawn property are known by now, so hand the client its
	// real spawn position rather than teleporting it after the fact.
	ApplyPlayerSpawnInfo(playerid);
	SpawnPlayer(playerid);

	return 1;
}

stock SetPlayerAccountRegistration(playerid, const text[])
{
	new
		query_test[256];

	format(query_test, sizeof(query_test), "SELECT pwdhash, salt FROM users WHERE nickname = '%s'", gPlayers[playerid][Name]);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query_test);
	if (!result)
	{
		print("Database error: cannot fetch user data!");
		return 0;
	}

	if (DB_GetRowCount(result))
	{
		DB_FreeResultSet(result);
		return 0;
	}

	DB_FreeResultSet(result);

	new 
		hashedPwd[65], 
		salt[17];

	// 16 random characters from 33 to 126 (in ASCII) for the salt
	for (new i = 0; i < 16; i++) 
	{
		salt[i] = random(94) + 33;
	}

	SHA256_Hash(text, salt, hashedPwd, sizeof(hashedPwd));

	// The salt alphabet includes the apostrophe (ASCII 39), so the salt must be
	// escaped with %q, or roughly one in six registrations breaks the INSERT.
	new
		query[512];
	format(query, sizeof(query), "INSERT INTO users (nickname, pwdhash, salt, cash, bank, adminlvl, wanted, team, class, health, armour, spawn, properties) VALUES ('%s', '%s', '%q', %d, %d, %d, %d, %d, %d, %.2f, %.2f, %d, '%s');",
			gPlayers[playerid][Name], 
			hashedPwd, 
			salt, 
			10000, 
			0, 
			0, 
			0, 
			0, 
			0, 
			100.0, 
			100.0, 
			0, 
			"0,0,0,0,0"
	);

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result) 
	{
		print(query);
		print("Database error: cannot write (register) user data!");
		return 0;
	}

	DB_FreeResultSet(result);

	format(query, sizeof(query), "SELECT id FROM users WHERE nickname = '%s'", gPlayers[playerid][Name]);

	result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result) 
	{
		print("Database error: cannot read (register) user data!");
		return 0;
	}

	gPlayers[playerid][OrmID] = DB_GetFieldIntByName(result, "id");

	DB_FreeResultSet(result);

	gPlayers[playerid][IsLogged] = true;
	SetPVarInt(playerid, PVAR_LOGIN_ORMID, gPlayers[playerid][OrmID]);
	LoadPlayerData(playerid);
	
	RedrawRealZones(playerid);

	// Draw mapicons for the user.
	AddMapicons(playerid);

	SetPlayerHealth(playerid, 100.0);

	TogglePlayerControllable(playerid, true);

	// Skin, team and spawn property are known by now, so hand the client its
	// real spawn position rather than teleporting it after the fact.
	ApplyPlayerSpawnInfo(playerid);
	SpawnPlayer(playerid);

	return 1; 
}

forward ShowAuthDialog(playerid);

// Still connected across a gamemode restart (gmx) and logged in before it:
// logged in again with no password asked, and welcomed back. The PVar is
// the server's alone (no client can set one), but the account still has to
// be there under this name. False for anybody else, who logs in as usual.
stock bool: ResumePlayerAfterRestart(playerid)
{
	new
		ormid = GetPVarInt(playerid, PVAR_LOGIN_ORMID);

	if (ormid <= 0)
	{
		return false;
	}

	new
		query[160];

	format(query, sizeof(query), "SELECT id FROM users WHERE id = %d AND nickname = '%q'", ormid, gPlayers[playerid][Name]);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query),
		bool: found = result && DB_GetRowCount(result) > 0;

	if (result)
	{
		DB_FreeResultSet(result);
	}

	if (!found)
	{
		DeletePVar(playerid, PVAR_LOGIN_ORMID);
		ForgetPlayerRestartPos(playerid);
		return false;
	}

	gPlayers[playerid][OrmID] = ormid;
	CompletePlayerLogin(playerid);
	SendClientMessageLocalized(playerid, I18N_SERVER_RESTARTED_WELCOME);
	printf("[restart] %s (user %d) logged in again after a gamemode restart", gPlayers[playerid][Name], ormid);

	return true;
}

public ShowAuthDialog(playerid)
{
	if (ResumePlayerAfterRestart(playerid))
	{
		return 1;
	}

	new
		query[256],
		stringToPrint[256];

	format(query, sizeof(query), "SELECT pwdhash, salt FROM users WHERE nickname = '%s'", gPlayers[playerid][Name]);

	new
		DBResult: result = DB_ExecuteQuery(gDbConnectionHandle, query);
	if (!result)
	{
		print("Database error: cannot fetch user data (auth dialog)!");

		SystemMsg(playerid, "[ AUTH ] Login is temporarily unavailable, please reconnect later.");
		return DelayedKick(playerid);
	}

	if (DB_GetRowCount(result))
	{
		format(stringToPrint, sizeof(stringToPrint), "{FFD700}Login{FFFFFF}\n\nPlayer ({00FF00}%s{FFFFFF}) has already registered their account. Log-in using your password:", gPlayers[playerid][Name]);

		ShowPlayerDialog(playerid, DIALOG_LOGIN, DIALOG_STYLE_PASSWORD, "Login", stringToPrint, "Log-in", "Cancel");

		// from now on, the player has 30 seconds to login
	 	//Player[playerid][LoginTimer] = SetTimerEx("OnLoginTimeout", SECONDS_TO_LOGIN * 1000, false, "d", playerid);
	}
	else 
	{
		format(stringToPrint, sizeof(stringToPrint), "{FFD700}Register{FFFFFF}\n\nWelcome {00FF00}%s{FFFFFF}! Register your account by entering a password:", gPlayers[playerid][Name]);

		ShowPlayerDialog(playerid, DIALOG_REGISTER, DIALOG_STYLE_PASSWORD, "Registration", stringToPrint, "Register", "Cancel");
	}

	DB_FreeResultSet(result);

	return 1;
}
