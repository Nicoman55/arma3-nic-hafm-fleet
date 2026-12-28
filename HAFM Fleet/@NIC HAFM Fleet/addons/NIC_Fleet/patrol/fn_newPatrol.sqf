/*
	Plans a new round for a ship and sends it off. Only one route is planned at a time.
	[ship, known route] spawn NIC_PATROL_fnc_newPatrol
*/
params ["_ship", ["_route", []]];
if (_ship getVariable ["NIC_PATROL_busy", false] || {(_ship getVariable ["NIC_SERVICE_state", ""]) in ["travel", "service"]}) exitWith {};
private _role = _ship getVariable ["NIC_FLEET_role", ""];
if (_role == "guard") exitWith {		// sails with the tanker, see NIC_SERVICE_fnc_escort
	{deleteMarkerLocal _x;} forEach (_ship getVariable ["NIC_PATROL_markers", []]);
	// place in the group: the side of the tanker where the ship is now, 60 degrees away from the other guards
	private _tanker = missionNamespace getVariable ["NIC_FLEET_tanker", objNull];
	if (!isNull _tanker) then {
		private _others = (NIC_FLEET_ships select {_x != _ship && {alive _x} && {(_x getVariable ["NIC_FLEET_role", ""]) == "guard"}}) apply {_x getVariable ["NIC_SERVICE_slot", 0]};
		private _now = _tanker getDir _ship;
		private _turns = [0, 15, -15, 30, -30, 45, -45, 60, -60, 90, -90, 120, -120, 150, -150, 180];
		private _i = _turns findIf {private _s = _now + _x; (_others findIf {abs (((_s - _x + 900) % 360) - 180) < 60}) < 0};
		if (_i >= 0) then {_ship setVariable ["NIC_SERVICE_slot", (_now + (_turns select _i) + 360) % 360];};
	};
	{_ship setVariable _x;} forEach [["NIC_PATROL_markers", []], ["NIC_SERVICE_back", false], ["NIC_PATROL_route", [getPosWorld _ship select [0, 2]]], ["NIC_PATROL_on", true]];
	[_ship, 0] call NIC_PATROL_fnc_sailTo;
};
_ship setVariable ["NIC_PATROL_busy", true];
if (_route isEqualTo []) then {
	_route = if (_role == "tanker") then {
		// the round begins with the waypoint after the nearest one
		private _new = [] call NIC_SERVICE_fnc_tankerRoute;
		private _near = _new apply {_x distance2D _ship};
		private _i = (_near find selectMin _near) + 1;
		(_new select [_i, count _new]) + (_new select [0, _i])
	} else {
		[getPosWorld _ship select [0, 2], typeOf _ship] call NIC_FLEET_fnc_plan
	};
};
if (!alive _ship) exitWith {};
_ship setVariable ["NIC_PATROL_index", 0];
_ship setVariable ["NIC_PATROL_way", []];
_ship setVariable ["NIC_PATROL_best", 1e6];		// forget the distance to the last waypoint of the old route, otherwise the new W1 counts as passed
_ship setVariable ["NIC_PATROL_bestTime", time];
_ship setVariable ["NIC_PATROL_busy", false];
if (_route isEqualTo []) exitWith {
	["ROUTE", "no route found, next try in 5 minutes", true, _ship] call NIC_PATROL_fnc_log;
	_ship setVariable ["NIC_PATROL_auto", false];
	[{if (alive (_this select 0)) then {_this spawn NIC_PATROL_fnc_newPatrol}}, [_ship], 300] call CBA_fnc_waitAndExecute;
};
_ship setVariable ["NIC_PATROL_route", _route];
_ship setVariable ["NIC_PATROL_on", true];
[_ship] call NIC_PATROL_fnc_draw;
if (_role == "tanker") exitWith {
	[_ship, 0] call NIC_PATROL_fnc_sailTo;
	[_ship, false] call NIC_PATROL_fnc_habits;
};
[_ship, 0] call NIC_PATROL_fnc_approach;
