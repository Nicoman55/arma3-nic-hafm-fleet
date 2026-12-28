/*
	Creates several ships around the island, each at the first waypoint of its own patrol, at least 4 km apart from each other
	and 4 km away from every player if possible.
	[class names, guards of the tanker] spawn NIC_FLEET_fnc_addFleet
	With guards (Chris, 27.12.2026): the tanker 32 to 38 km off the coast, its guards 620 m around it, the others 1200 to 1900 m.
	They sail to the island from there at full speed.
*/
params ["_classes", ["_guards", []]];
if (!isServer) exitWith {};
if (missionNamespace getVariable ["NIC_FLEET_arriving", false]) exitWith {systemChat "Fleet: still arriving, please wait.";};
NIC_FLEET_arriving = true;
private _sunkBefore = NIC_FLEET_stats select 3;
private _tankerClass = "HAFM_Replenishment_OPF";
if (_guards isNotEqualTo [] && {isClass (configFile >> "CfgVehicles" >> _tankerClass)} && {!alive (missionNamespace getVariable ["NIC_FLEET_tanker", objNull])}) then {
	private _route = [] call NIC_SERVICE_fnc_tankerRoute;
	if (_route isEqualTo []) exitWith {};		// the old way
	private _pos = _route select 0;
	private _dir = _pos getDir (_route select 1);
	private _tanker = [_tankerClass, _pos, _dir] call NIC_FLEET_fnc_createShip;
	if (isNull _tanker) exitWith {};
	sleep 4;
	[_tanker, _route, "tanker"] call NIC_FLEET_fnc_addShip;
	{
		private _slot = [60, -60, 180] select (_forEachIndex % 3);
		private _ship = [_x, (_pos getPos [620, _dir + _slot]) select [0, 2], _dir] call NIC_FLEET_fnc_createShip;
		sleep 2;
		if (!isNull _ship) then {[_ship, [], "guard", (_dir + _slot + 360) % 360] call NIC_FLEET_fnc_addShip;};
	} forEach (_guards select [0, 3]);
	private _step = 360 / (count _classes max 1);
	{
		private _ship = [_x, (_pos getPos [1200 + random 700, _dir + 120 + _step * _forEachIndex]) select [0, 2], _dir] call NIC_FLEET_fnc_createShip;
		sleep 2;
		if (!isNull _ship) then {
			_ship setVariable ["NIC_SERVICE_back", true];		// full speed as far as the first waypoint of its patrol
			[_ship] call NIC_FLEET_fnc_addShip;
		};
	} forEach _classes;
	_classes = [];
};
{
	private _class = _x;
	private _best = [];
	private _bestDist = -1;
	for "_t" from 1 to 3 do {
		private _route = [[], _class] call NIC_FLEET_fnc_plan;
		if (_route isNotEqualTo []) then {
			private _start = _route select 0;
			private _dist = 1e6;
			{_dist = _dist min (_x distance2D _start);} forEach (NIC_FLEET_ships + (allPlayers select {alive _x}));
			if (_dist > _bestDist) then {_best = _route; _bestDist = _dist;};
		};
		if (_bestDist > 4000) exitWith {};
	};
	if (_best isEqualTo [] || {_bestDist < 700}) then {
		["ARRIVAL", format ["no place found for %1", _class], true] call NIC_PATROL_fnc_log;
	} else {
		private _ship = [_class, _best select 0, (_best select 0) getDir (_best select 1)] call NIC_FLEET_fnc_createShip;
		if (!isNull _ship) then {[_ship, _best] call NIC_FLEET_fnc_addShip;};
	};
	sleep 1;
} forEach _classes;
NIC_FLEET_arriving = false;
if (NIC_FLEET_ships isEqualTo [] && {(NIC_FLEET_stats select 3) > _sunkBefore}) then {
	// everything was sunk while the fleet was still arriving
	[NIC_FLEET_stats select 3] remoteExec ["NIC_FLEET_fnc_victory", 0];
	["NIC_FLEET_destroyed", []] call CBA_fnc_localEvent;
};
["ARRIVAL", format ["%1 ships on patrol", count NIC_FLEET_ships], true] call NIC_PATROL_fnc_log;
