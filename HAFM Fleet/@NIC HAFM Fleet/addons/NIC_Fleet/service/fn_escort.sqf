/*
	Guard of the tanker: keeps its place 620 m from it, once per second (called by the monitor of the ship).
	[ship] call NIC_SERVICE_fnc_escort
	The helmsman gets a point far ahead on the course of the tanker, the distance is held with the speed. Tanker sunk: ordinary patrol.
*/
params ["_ship"];
private _tanker = missionNamespace getVariable ["NIC_FLEET_tanker", objNull];
if (!alive _tanker) exitWith {
	_ship setVariable ["NIC_FLEET_role", ""];
	_ship setVariable ["NIC_SERVICE_back", true];		// full speed to the island
	["ESCORT", "the tanker is lost, joins the patrols", true, _ship] call NIC_PATROL_fnc_log;
	[_ship] spawn NIC_PATROL_fnc_newPatrol;
};
private _pos = getPosWorld _ship select [0, 2];
// Its place is a compass bearing from the tanker and stays the same when the tanker changes its course: nobody has to sail around it.
// Course of the group: to the next waypoint of the tanker
private _dir = getDir _tanker;
private _next = (_tanker getVariable ["NIC_PATROL_route", []]) param [_tanker getVariable ["NIC_PATROL_index", 0], []];
if (_next isNotEqualTo [] && {_tanker distance2D _next > 500}) then {_dir = _tanker getDir _next;};
private _slot = (_tanker getPos [620, _ship getVariable ["NIC_SERVICE_slot", 60]]) select [0, 2];
private _dist = _pos distance2D _slot;
private _move = velocityModelSpace _tanker select 1;		// m/s
private _speed = 0;
private _aim = _slot;
private _along = ((_slot select 0) - (_pos select 0)) * sin _dir + ((_slot select 1) - (_pos select 1)) * cos _dir;		// > 0: the place is ahead
if (_move > 1 && {_dist < 200 || {_along < 0 && {_dist < 600}}}) then {
	// in place or ahead of it: same course, corrected with the speed
	_aim = [(_slot select 0) + 1500 * sin _dir, (_slot select 1) + 1500 * cos _dir];
	_speed = (_move + _along * 0.02) max 0;
} else {
	if (_move > 1) then {_aim = [(_slot select 0) + _move * _dist / 15 * sin _dir, (_slot select 1) + _move * _dist / 15 * cos _dir];};
	if (_dist > 220) then {
		_speed = (sqrt (0.5 * (_dist - 150))) + (_move max 0);
		// first turn, then sail: at full speed the turning circle is 700 m
		private _error = abs ((((_ship getDir _aim) - getDir _ship + 900) % 360) - 180);
		if (_error > 25) then {_speed = _speed min 2.5;};
	};
};
private _top = getNumber (configOf _ship >> "maxSpeed");
if (_top <= 0) then {_top = 60;};
{_ship setVariable _x;} forEach [
	["NIC_PATROL_route", [_aim]], ["NIC_PATROL_index", 0], ["NIC_PATROL_way", []], ["NIC_PATROL_legStart", _pos],
	["NIC_PATROL_cruise", _top], ["NIC_PATROL_limit", [_speed, time + 3]],
	["NIC_PATROL_bestTime", time], ["NIC_PATROL_still", [_pos, time]], ["NIC_PATROL_pause", 0]
];
