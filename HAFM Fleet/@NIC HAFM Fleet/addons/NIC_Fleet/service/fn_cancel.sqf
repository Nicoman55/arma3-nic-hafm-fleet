/*
	Ends the way to the tanker or the service, the ship goes back to its patrol.
	[ship, reason, seconds until the next check] call NIC_SERVICE_fnc_cancel
*/
params ["_ship", "_why", ["_wait", 600]];
["SERVICE", _why, true, _ship] call NIC_PATROL_fnc_log;
private _tanker = [] call NIC_SERVICE_fnc_tanker;
if (!isNull _tanker && {(_tanker getVariable ["NIC_SERVICE_client", objNull]) isEqualTo _ship}) then {_tanker setVariable ["NIC_SERVICE_client", objNull];};
// its drones stay where they are until the ship is at its first waypoint, see fn_tick
{_ship setVariable _x;} forEach [
	["NIC_SERVICE_state", ""], ["NIC_SERVICE_quick", false], ["NIC_SERVICE_nextCheck", time + _wait], ["NIC_SERVICE_back", true], ["NIC_PATROL_limit", [0, -1]]
];
[_ship] spawn NIC_PATROL_fnc_newPatrol;
