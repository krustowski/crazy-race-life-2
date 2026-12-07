#if defined _CRL2_CONFIG
	#endinput
#endif
#define _CRL2_CONFIG

//
//  config.pwn
//

#define MAX_OBJECTS		2000
#define MAX_PLAYERS 	100
#define MAX_VEHICLES	2000

#define MAX_DRUG_TYPES	10

#define STRONG_TAGS

// Hotfix for the OOM errors
#pragma dynamic 		10000
#pragma tabsize 		4

//
//  Basic definitions
//

// For the SA:MP 0.3.DL client
#define MODS_ENABLED		false

// Build the gamemode with features only available when running on the r2 samp
// server.
#define R2_SERVER			false

// Debug output: DebugPrint() and trace lines such as [wanted]. Off unless the
// build turns it on: `make build DEBUG=1` (the sampctl "debug" build) or
// `make tests DEBUG=1`, both of which pass DEBUG_ENABLED=1 to pawncc.
#if !defined DEBUG_ENABLED
	#define DEBUG_ENABLED	false
#endif

#define SECOND_MS			1000

#define SOUND_MUSIC10
//#define SOUND_OFF

new const GAMEMODE_NAME[] = "CrazyRaceLife2";

new const MINIMAP_TEXT[] = "~g~Crazy~r~Race~b~Life~y~2";

new const GAMEMODE_CREDITS_OG[] = "krusty, kompry, DRaGsTeR (2008-2010)";
new const GAMEMODE_CREDITS_NEW[] = "amdulka, cranyy, neosung, tack (2025-2026)";
