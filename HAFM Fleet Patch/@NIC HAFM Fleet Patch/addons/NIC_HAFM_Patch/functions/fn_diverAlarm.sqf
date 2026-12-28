/*
	NIC HAFM Fleet Patch - divers near the hull: the ship gets under way for 5 minutes and ends every pause of its patrol.
	[ship, reason] call NIC_HAFM_fnc_diverAlarm
*/
params ["_ship", "_why"];
if (time > (_ship getVariable ["NIC_HAFM_diverAlarm", -1])) then {[_ship, "DIVERALARM", _why, true] call NIC_HAFM_fnc_gunLog};
_ship setVariable ["NIC_HAFM_diverAlarm", time + 300];
_ship setVariable ["NIC_PATROL_pause", 0];
_ship setVariable ["NIC_FLEET_stop", 0];
_ship setVariable ["NIC_FLEET_stopRest", (_ship getVariable ["NIC_FLEET_stopRest", 0]) max (300 * timeMultiplier)];		// in-game seconds
