/*
	NIC HAFM Fleet Patch - radio call of the HQ to a player who is under fire from a ship (remoteExec from fn_gunImpact.sqf).
	The first time in full, later short, at most every 5 minutes.
	Parameters: a drone directs the fire
*/
params ["_drone"];
if (!hasInterface || {!alive player}) exitWith {};
if (time - (missionNamespace getVariable ["NIC_HAFM_warned", -1000]) < 300) exitWith {};
private _first = isNil "NIC_HAFM_warned";
NIC_HAFM_warned = time;
private _key = ["STR_NIC_HAFM_WARN_SHIP", "STR_NIC_HAFM_WARN_DRONE"] select _drone;
if (!_first) then {_key = _key + "_SHORT"};
[side group player, "HQ"] sideChat localize _key;
playSound "defaultNotification";
