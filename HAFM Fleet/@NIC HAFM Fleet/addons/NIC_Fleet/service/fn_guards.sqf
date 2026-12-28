/*
	Guards of the tanker by difficulty (Chris, 27.12.2026): 1 destroyer at level 0-3, 2 at 4-6, 3 at 7.
	[level] call NIC_SERVICE_fnc_guards
*/
params ["_level"];
_level = round _level;
["HAFM_052C", "HAFM_052D", "HAFM_052C"] select [0, [1, [2, 3] select (_level >= 7)] select (_level >= 4)]
