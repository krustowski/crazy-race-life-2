//
//  test_team.pwn
//

Test: TeamsLoadFromDB()
{
	TEST_START("TeamsLoadFromDB");

	EnsureTeamsLoaded();

	new
		loaded = 0;

	for (new i = 0; i < MAX_TEAMS; i++)
	{
		if (gTeams[i][ID])
		{
			loaded++;
		}
	}

	// Ids 1-10: the "Blank team (stub)" row 0 is skipped, so gTeams[id - 1]
	// is team id (see InitTeams())
	ASSERT_EQ(loaded, MAX_TEAMS);

	new
		name[64],
		expectName[] = "Mechanics",
		mechanicsID = _: gTeams[0][ID],
		mechanicsColor = _: gTeams[0][Color],
		mechanicsSkin = _: gTeams[0][Skins][0];

	format(name, sizeof(name), "%s", gTeams[0][TeamName]);

	ASSERT_EQ(mechanicsID, 1);
	ASSERT_STREQ(name, expectName);
	ASSERT_EQ(mechanicsColor, 0x008B8BAA);
	ASSERT_EQ(mechanicsSkin, 50);

	// Police (000034): nightstick, shotgun, MP5, M4, 9mm, each with its own ammo
	new
		policeID = _: gTeams[_: TEAM_POLICE - 1][ID],
		policeWeapon0 = _: gTeams[_: TEAM_POLICE - 1][Weapons][0],
		policeWeapon2 = _: gTeams[_: TEAM_POLICE - 1][Weapons][2],
		policeWeapon4 = _: gTeams[_: TEAM_POLICE - 1][Weapons][4],
		policeWeapon5 = _: gTeams[_: TEAM_POLICE - 1][Weapons][5],
		policeAmmo0 = _: gTeams[_: TEAM_POLICE - 1][Ammo][0],
		policeAmmo2 = _: gTeams[_: TEAM_POLICE - 1][Ammo][2];

	ASSERT_EQ(policeID, _: TEAM_POLICE);
	ASSERT_EQ(policeWeapon0, 3);	// nightstick
	ASSERT_EQ(policeWeapon2, 29);	// MP5
	ASSERT_EQ(policeWeapon4, 22);	// 9mm
	ASSERT_EQ(policeWeapon5, 0);
	ASSERT_EQ(policeAmmo0, 1);
	ASSERT_EQ(policeAmmo2, 300);

	// The last team, which MAX_TEAMS has to make room for
	new
		robberzID = _: gTeams[_: TEAM_ROBBERS - 1][ID],
		robberzSkin = _: gTeams[_: TEAM_ROBBERS - 1][Skins][0],
		robberzWeapon3 = _: gTeams[_: TEAM_ROBBERS - 1][Weapons][3],
		robberzSalary = _: gTeams[_: TEAM_ROBBERS - 1][SalaryBase],
		robberzVolatile = _: gTeams[_: TEAM_ROBBERS - 1][SalaryVolatile];

	ASSERT_EQ(robberzID, _: TEAM_ROBBERS);
	ASSERT_EQ(robberzSkin, 271);
	ASSERT_EQ(robberzWeapon3, 28);
	ASSERT_EQ(robberzSalary, 1000);
	ASSERT_EQ(robberzVolatile, 500);

	TEST_END("TeamsLoadFromDB");
}

// Every team's loadout from the database, checked the way the game gives it:
// a second weapon in a slot silently replaces the first (Police and Taximen
// lost their AK-47 to the M4 that way before 000034), and a weapon the
// anticheat kicks for, or a satchel whose detonator it never granted, would
// get team members thrown out.
Test: TeamLoadoutsFitTheSlots()
{
	TEST_START("TeamLoadoutsFitTheSlots");

	EnsureTeamsLoaded();

	new
		clashes = 0,
		forbidden = 0,
		given = 0;

	for (new t = 0; t < MAX_TEAMS; t++)
	{
		new
			slotWeapon[AC_WEAPON_SLOTS];

		for (new i = 0; i < MAX_TEAM_WEAPONS; i++)
		{
			new
				weaponid = _: gTeams[t][Weapons][i],
				ammo = _: gTeams[t][Ammo][i];

			// OnPlayerSpawn gives an entry only when both are set.
			if (!weaponid || !ammo)
			{
				continue;
			}

			given++;

			new
				slot = GetWeaponSlotIndex(weaponid);

			if (slot < 0)
			{
				printf("  team %d: weapon %d has no slot", _: gTeams[t][ID], weaponid);
				forbidden++;
				continue;
			}

			if (slotWeapon[slot])
			{
				printf("  team %d: weapon %d replaces %d in slot %d", _: gTeams[t][ID], weaponid, slotWeapon[slot], slot);
				clashes++;
			}
			slotWeapon[slot] = weaponid;

			if (IsBannedHeavyWeapon(weaponid) || weaponid == _: WEAPON_SATCHEL || weaponid == _: WEAPON_BOMB)
			{
				printf("  team %d: weapon %d is not allowed in a loadout", _: gTeams[t][ID], weaponid);
				forbidden++;
			}
		}
	}

	ASSERT_EQ(clashes, 0);
	ASSERT_EQ(forbidden, 0);
	// 000034 gives 33 weapons across the ten teams.
	ASSERT_EQ(given, 33);

	TEST_END("TeamLoadoutsFitTheSlots");
}

// Every team lists five skins (000035), ready for a random one on joining:
// each a skin the client has (0-311, not 74), and none twice, in the team or
// across teams, so a skin still tells the team. A 0 is an empty slot here.
// The Team enum's Skins[5]; this compiler takes no sizeof of an enum field.
#define TEAM_SKIN_SLOTS	5

Test: TeamSkinsAreValid()
{
	TEST_START("TeamSkinsAreValid");

	EnsureTeamsLoaded();

	new
		bool: worn[312],
		filled = 0,
		invalid = 0,
		repeated = 0;

	for (new t = 0; t < MAX_TEAMS; t++)
	{
		for (new i = 0; i < TEAM_SKIN_SLOTS; i++)
		{
			new
				skin = _: gTeams[t][Skins][i];

			if (!skin)
			{
				continue;
			}

			filled++;

			if (skin < 0 || skin >= sizeof(worn) || skin == 74)
			{
				printf("  team %d: skin %d does not exist", _: gTeams[t][ID], skin);
				invalid++;
				continue;
			}

			if (worn[skin])
			{
				printf("  team %d: skin %d is listed twice", _: gTeams[t][ID], skin);
				repeated++;
			}
			worn[skin] = true;
		}
	}

	new
		slots = MAX_TEAMS * TEAM_SKIN_SLOTS;

	ASSERT_EQ(invalid, 0);
	ASSERT_EQ(repeated, 0);
	ASSERT_EQ(filled, slots);

	TEST_END("TeamSkinsAreValid");
}

Test: TeamMembership()
{
	TEST_START("TeamMembership");

	EnsureTeamsLoaded();

	new
		playerid = CreateTestPlayer();

	// Teamless
	ASSERT_FALSE(IsPlayerInTeam(playerid, TEAM_ROBBERS));
	ASSERT_FALSE(IsPlayerInTeam(playerid, TEAM_NONE));

	gPlayers[playerid][TeamID] = TEAM_ROBBERS;
	ASSERT_TRUE(IsPlayerInTeam(playerid, TEAM_ROBBERS));
	ASSERT_FALSE(IsPlayerInTeam(playerid, TEAM_DEALERS));

	gPlayers[playerid][TeamID] = TEAM_MECHANICS;
	ASSERT_TRUE(IsPlayerInTeam(playerid, TEAM_MECHANICS));
	ASSERT_FALSE(IsPlayerInTeam(playerid, TEAM_ROBBERS));

	DestroyTestPlayer(playerid);

	TEST_END("TeamMembership");
}
