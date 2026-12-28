/*
	Ships and drones of the fleet must stay on the server: helm, guns, cruise missiles and service run there. On a headless client a ship
	would drift. KP Liberation only hands over groups it has made itself (checked 28.12.2026), but ACE Headless takes every group if it is
	switched on, and other scripts may do it as well.
	1. ACE Headless leaves the group alone (acex_headless_blacklist).
	2. Safety net: if the group is handed over anyway, the server takes it back at once. Not if a player is in it.
	[ship or drone, group] call NIC_FLEET_fnc_keepLocal		Server only
*/
params ["_vehicle", "_group"];
if (!isServer || {isNull _group}) exitWith {};
{_x setVariable ["acex_headless_blacklist", true, true]} forEach ([_vehicle, _group] + units _group);
if (_group getVariable ["NIC_FLEET_keep", false]) exitWith {};
_group setVariable ["NIC_FLEET_keep", true];
_group addEventHandler ["Local", {
	params ["_group", "_isLocal"];
	if (_isLocal) exitWith {};
	// not inside of the handover itself
	[{
		params ["_group"];
		if (isNull _group || {local _group} || {(units _group) findIf {isPlayer _x} >= 0}) exitWith {};
		private _owner = groupOwner _group;
		private _done = _group setGroupOwner 2;
		diag_log text format ["NIC_FLEET|LOCAL|t=%1|%2 was handed over to machine %3, taken back: %4", time toFixed 0, typeOf objectParent leader _group, _owner, _done];
	}, [_group], 0.5] call CBA_fnc_waitAndExecute;
}];
