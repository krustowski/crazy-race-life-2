#if defined _CRL2_BOOT
	#endinput
#endif
#define _CRL2_BOOT

//
//  boot.pwn
//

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