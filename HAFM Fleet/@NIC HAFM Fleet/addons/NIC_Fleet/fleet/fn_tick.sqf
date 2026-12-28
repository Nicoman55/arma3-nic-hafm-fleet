/*
	Work of the fleet, five times per second. Every ship has its turn once per second, spread over time.
	Measures the load of the server: log line LOAD once per minute.
*/
if (NIC_FLEET_ships isEqualTo []) exitWith {};
private _begin = diag_tickTime;
{
	private _ship = _x;
	if (isNull _ship || {!alive _ship}) then {
		["SUNK", format ["%1 is lost", getText (configOf _ship >> "displayName")], true, _ship] call NIC_PATROL_fnc_log;
		[_ship] call NIC_FLEET_fnc_removeShip;
	} else {
		if (time >= (_ship getVariable ["NIC_FLEET_next", 0])) then {
			_ship setVariable ["NIC_FLEET_next", time + 1];
			[_ship] call NIC_PATROL_fnc_monitor;
			[_ship] call NIC_SERVICE_fnc_tick;
			if ((_ship getVariable ["NIC_FLEET_role", ""]) != "tanker") then {[_ship] call NIC_DRONE_fnc_tick;};
		};
	};
} forEach +NIC_FLEET_ships;
NIC_FLEET_load = NIC_FLEET_load + diag_tickTime - _begin;
NIC_FLEET_loadMax = NIC_FLEET_loadMax max (diag_tickTime - _begin);
if (diag_tickTime - NIC_FLEET_loadStart > 60) then {
	private _seconds = diag_tickTime - NIC_FLEET_loadStart;
	private _drones = 0;
	{_drones = _drones + count (_x getVariable ["NIC_DRONE_list", []]);} forEach NIC_FLEET_ships;
	["LOAD", format ["%1 ships, %2 drones, %3 possible targets: %4 ms per second for the watch, %5 ms per second for steering, longest single step %6 ms, fps %7",
		count NIC_FLEET_ships, _drones, count (missionNamespace getVariable ["NIC_DRONE_targets", []]), (1000 * NIC_FLEET_load / _seconds) toFixed 1,
		(1000 * NIC_FLEET_loadSteer / _seconds) toFixed 1, (1000 * NIC_FLEET_loadMax) toFixed 1, diag_fps toFixed 0]] call NIC_PATROL_fnc_log;
	NIC_FLEET_load = 0;
	NIC_FLEET_loadSteer = 0;
	NIC_FLEET_loadMax = 0;
	NIC_FLEET_loadStart = diag_tickTime;
};
