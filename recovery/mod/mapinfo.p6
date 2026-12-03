// VRANQUEST Part 6 (dev6): Adviser to the Prime Minister. A MAPINFO lump of its own: the engine reads every lump
// named MAPINFO. MAP07 is Parliament Hill (the front desk, the Prime Minister's office, the corridors, the roof);
// MAP08 is the chamber. VrkP6Handler runs only on these two maps (zscript/p6_handler.zs).

Map MAP07 lookup "P6_MAPNAME7"
{
	LevelNum = 7
	Next = "EndTitle"
	NoIntermission
	Cluster = 6
	Sky1 = "P6SKY", 0
	Music = "VRMAP01"
	ExitPic = "VTALLY"
	EnterPic = "VTALLY"
	InterMusic = "VREND"
	NoCrouch
	AllowJump
	EventHandlers = "VrkP6Handler"
}

Map MAP08 lookup "P6_MAPNAME8"
{
	LevelNum = 8
	Next = "MAP07"
	NoIntermission
	Cluster = 6
	Sky1 = "P6SKY", 0
	Music = "VRBOSS"
	ExitPic = "VTALLY"
	EnterPic = "VTALLY"
	InterMusic = "VREND"
	NoCrouch
	AllowJump
	EventHandlers = "VrkP6Handler", "VrkParliamentFire"
}

Cluster 6
{
}

// Editor numbers for Part 6 (tools/build_map_p6.py reads every DoomEdNums block). dev13: 31616 and up are new; the
// arsenal numbers (31621-31625) are only used by these two maps and can be renumbered when the core merges.
DoomEdNums
{
	31600 = VrkP6Receptionist
	31601 = VrkP6Rikki
	31602 = VrkP6Lexie
	31603 = VrkP6PM
	31604 = VrkP6AdviserDesk
	31605 = VrkP6Staffer
	31606 = VrkP6Lobbyist
	31608 = VrkP6ScrumPack
	31609 = VrkP6Keypad
	31610 = VrkP6Wizard
	31611 = VrkP6Speaker
	31612 = VrkP6Bench
	31613 = VrkP6Bell
	31614 = VrkP6Decor
	31615 = VrkP6Snow
	31616 = VrkP6Thrall
	31617 = VrkP6Riot
	31618 = VrkP6Barrier
	31619 = VrkP6HillProp
	31621 = VrkMortar
	31622 = VrkFireworks
	31623 = VrkShells
	31624 = VrkBullets
	31625 = VrkFocusShard
}
