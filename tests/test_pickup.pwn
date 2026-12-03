//
//  test_pickup.pwn
//

Test: PickupCreate()
{
	TEST_START("PickupCreate");
	
	new 
		id = EnsurePickupCreated(1272, 1, 0.0, 0.0, 0.0);

	ASSERT_TRUE(id > 0);

	DestroyPickup(id);

	TEST_END("PickupCreate");
}


Test: DeathMoneyPickups()
{
	TEST_START("DeathMoneyPickups");

	InitDeathMoneyPickups();
	gDeathMoneyPickupsPointer = 0;

	// (The ASSERT macros cut their argument at a parenthesised macro)
	new
		invalidPickup = INVALID_PICKUP,
		Text3D: noLabel = INVALID_3DTEXT_ID,
		victimid = CreateTestPlayer(),
		finderid = CreateTestPlayer();

	ResetPlayerMoney(victimid);
	ResetPlayerMoney(finderid);
	PlaceTestPlayer(victimid, 500.0, 500.0, 10.0);

	// Broke: no bag
	CreateDeathMoneyPickup(victimid);
	ASSERT_EQ(gDeathMoneyPickupsPointer, 0);
	ASSERT_EQ(gDeathMoneyPickups[0][PickupID], invalidPickup);

	// The money drops into a bag where the victim died
	GivePlayerMoney(victimid, 1234);
	CreateDeathMoneyPickup(victimid);

	new
		bagid = gDeathMoneyPickups[0][PickupID];

	ASSERT_EQ(gDeathMoneyPickupsPointer, 1);
	ASSERT_EQ(GetPlayerMoney(victimid), 0);
	ASSERT_EQ(gDeathMoneyPickups[0][Amount], 1234);
	ASSERT_TRUE(IsValidPickup(bagid));
	ASSERT_TRUE(gDeathMoneyPickups[0][Text] != noLabel);

	// Anyone walking into it takes all of it, once
	ASSERT_EQ(CheckDeathMoneyPickup(finderid, bagid), 1);
	ASSERT_EQ(GetPlayerMoney(finderid), 1234);
	ASSERT_FALSE(IsValidPickup(bagid));
	ASSERT_EQ(gDeathMoneyPickups[0][PickupID], invalidPickup);
	ASSERT_EQ(gDeathMoneyPickups[0][Amount], 0);

	ASSERT_EQ(CheckDeathMoneyPickup(finderid, bagid), 0);
	ASSERT_EQ(GetPlayerMoney(finderid), 1234);

	// The ring buffer wraps onto the oldest bag nobody collected, which goes
	GivePlayerMoney(victimid, 100);
	gDeathMoneyPickupsPointer = 0;
	CreateDeathMoneyPickup(victimid);

	new
		oldBagid = gDeathMoneyPickups[0][PickupID];

	GivePlayerMoney(victimid, 200);
	gDeathMoneyPickupsPointer = MAX_DEATH_MONEY_PICKUPS;
	CreateDeathMoneyPickup(victimid);

	ASSERT_EQ(gDeathMoneyPickupsPointer, 1);
	ASSERT_EQ(gDeathMoneyPickups[0][Amount], 200);
	ASSERT_TRUE(IsValidPickup(gDeathMoneyPickups[0][PickupID]));
	ASSERT_TRUE(oldBagid == gDeathMoneyPickups[0][PickupID] || !IsValidPickup(oldBagid));

	DestroyDeathMoneyPickup(0);
	gDeathMoneyPickupsPointer = 0;

	DestroyTestPlayer(finderid);
	DestroyTestPlayer(victimid);

	TEST_END("DeathMoneyPickups");
}

Test: DeathBagZ()
{
	TEST_START("DeathBagZ");

	// (The ASSERT macros split their arguments at commas: locals first)
	new
		Float: fromTheAir = GetDeathBagZ(150.0, 100.0),
		Float: standing = GetDeathBagZ(101.0, 100.0),
		Float: jumping = GetDeathBagZ(101.8, 100.0),
		Float: underBridge = GetDeathBagZ(12.0, 40.0),
		Float: overSea = GetDeathBagZ(80.0, -30.0),
		Float: swimming = GetDeathBagZ(0.2, -30.0);

	// From the air down to the ground, a standing player's height above it
	ASSERT_FLOAT_EQ(fromTheAir, 101.0);
	// On the ground, or a jump above it: where they died
	ASSERT_FLOAT_EQ(standing, 101.0);
	ASSERT_FLOAT_EQ(jumping, 101.8);
	// Below the map's top surface is under a bridge, a roof or a ceiling
	ASSERT_FLOAT_EQ(underBridge, 12.0);
	// The map has the sea's bed: the bag floats on the water
	ASSERT_FLOAT_EQ(overSea, 1.0);
	ASSERT_FLOAT_EQ(swimming, 0.2);

	// ground_z() is r2 samp's: open.mp has none, and then nothing is found
	// (nor asked for again). Found, it is on the map.
	new
		Float: ground = -12345.0,
		bool: found = FindGroundZ(-281.0, 2170.9, ground),
		bool: again = FindGroundZ(-281.0, 2170.9, ground);

	new
		bool: untouched = found || ground == -12345.0,
		bool: onTheMap = !found || (ground > 100.0 && ground < 120.0);

	ASSERT_TRUE(found == again);
	ASSERT_TRUE(untouched);
	ASSERT_TRUE(onTheMap);

	TEST_END("DeathBagZ");
}
