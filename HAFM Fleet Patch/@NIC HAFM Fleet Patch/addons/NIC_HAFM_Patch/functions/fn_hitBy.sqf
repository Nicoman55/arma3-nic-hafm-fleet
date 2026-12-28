/*
	NIC HAFM Fleet Patch - has this vehicle or boat hit the ship during the last 2 minutes? (list from fn_shipDamage.sqf)
	[ship, vehicle] call NIC_HAFM_fnc_hitBy
*/
params ["_ship", "_veh"];
time - ((_ship getVariable ["NIC_HAFM_hitList", createHashMap]) getOrDefault [hashValue _veh, -1000]) < 120
