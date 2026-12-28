/*
	Sends the ship to a waypoint of the route. The driving is done by NIC_PATROL_fnc_steer,
	because the AI helmsman swings up to 70 degrees to both sides of his course.
	[ship, index, points to pass before] call NIC_PATROL_fnc_sailTo
*/
params ["_ship", "_index", ["_way", []]];
private _group = group driver _ship;
for "_i" from (count waypoints _group - 1) to 0 step -1 do {deleteWaypoint [_group, _i];};
{driver _ship disableAI _x;} forEach ["MOVE", "PATH"];
_group setBehaviour "AWARE";
_group setCombatMode "YELLOW";
_ship engineOn true;

private _pos = getPosWorld _ship select [0, 2];
private _auto = _ship getVariable ["NIC_PATROL_auto", false];
private _target = (_ship getVariable ["NIC_PATROL_route", []]) select _index;

// Next leg of the patrol: follow the drawn line. Otherwise the line starts at the ship
private _onRoute = _auto && {_index > 0} && {_way isEqualTo []} && {_index == (_ship getVariable ["NIC_PATROL_index", -1]) + 1};
_ship setVariable ["NIC_PATROL_legStart", [_pos, (_ship getVariable ["NIC_PATROL_route", []]) select ((_index - 1) max 0)] select _onRoute];
_ship setVariable ["NIC_PATROL_legTime", time];
_ship setVariable ["NIC_PATROL_index", _index];
_ship setVariable ["NIC_PATROL_way", +_way];
if (_way isNotEqualTo []) then {_target = _way select 0;};
private _dist = _pos distance2D _target;
_ship setVariable ["NIC_PATROL_best", _dist];
_ship setVariable ["NIC_PATROL_bestTime", time];
["LEG", format ["to W%1, %2 m%3", _index + 1, (_pos distance2D ((_ship getVariable ["NIC_PATROL_route", []]) select _index)) toFixed 0,
	["", format [", way over %1", _way apply {_x apply {round _x}}]] select (_way isNotEqualTo [])], false, _ship] call NIC_PATROL_fnc_log;

if (!_auto) then {
	_ship setVariable ["NIC_PATROL_steer", [time, 0, velocityModelSpace _ship select 1, 0]];
	_ship setVariable ["NIC_PATROL_auto", true];
};
