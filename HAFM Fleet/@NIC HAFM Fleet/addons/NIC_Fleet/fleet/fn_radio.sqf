/*
	Short radio call of the HQ to a player.
	[stringtable key, values for the text] call NIC_FLEET_fnc_radio   (remoteExec)
*/
params ["_key", ["_args", []]];
if (!hasInterface) exitWith {};
[side group player, "HQ"] sideChat format ([localize _key] + _args);
