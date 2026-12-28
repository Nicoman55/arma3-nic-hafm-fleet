/*
	Makes a patrol less predictable: a new speed every 5 to 10 waypoints, now and then a pause.
	[ship, a waypoint was reached] call NIC_PATROL_fnc_habits
*/
params ["_ship", "_reached"];

// tanker: 20 to 30 km/h, 24 hours to 3 days (in-game) at every waypoint
if ((_ship getVariable ["NIC_FLEET_role", ""]) == "tanker") exitWith {
	_ship setVariable ["NIC_PATROL_cruise", 20 + random 10];
	if (_reached) then {
		private _hours = 24 + random 48;
		_ship setVariable ["NIC_PATROL_pause", _hours * 3600];
		_ship setVariable ["NIC_PATROL_lastPass", time];
		["PAUSE", format ["the tanker stops for %1 in-game hours", _hours toFixed 1], true, _ship] call NIC_PATROL_fnc_log;
	};
};

// to the tanker, and back as far as the first waypoint: full speed, no pause
private _back = _ship getVariable ["NIC_SERVICE_back", false];
if (_back && {_reached}) then {
	_back = false;
	_ship setVariable ["NIC_SERVICE_back", false];
	_ship setVariable ["NIC_PATROL_speedLeft", 0];
};
if (_back || {(_ship getVariable ["NIC_SERVICE_state", ""]) in ["travel", "service"]}) exitWith {
	private _top = getNumber (configOf _ship >> "maxSpeed");
	_ship setVariable ["NIC_PATROL_cruise", [_top, 60] select (_top <= 0)];
};

private _left = (_ship getVariable ["NIC_PATROL_speedLeft", 0]) - ([0, 1] select _reached);
if (_left <= 0) then {
	_left = 5 + floor random 6;
	// both limits never above the ship's own top speed
	private _top = getNumber (configOf _ship >> "maxSpeed");
	if (_top <= 0) then {_top = 60;};
	private _min = (NIC_PATROL_speedMin min NIC_PATROL_speed) min _top;
	private _max = (NIC_PATROL_speedMin max NIC_PATROL_speed) min _top;
	private _cruise = _min + random (_max - _min);
	_ship setVariable ["NIC_PATROL_cruise", _cruise];
	["SPEED", format ["%1 km/h for the next %2 waypoints, top speed of the ship %3", _cruise toFixed 0, _left, _top toFixed 0], false, _ship] call NIC_PATROL_fnc_log;
};
_ship setVariable ["NIC_PATROL_speedLeft", _left];

if (!_reached) exitWith {};
private _since = (_ship getVariable ["NIC_PATROL_sincePause", 0]) + 1;
if (_since >= 5 && {random 100 < NIC_PATROL_pauseChance}) then {
	_since = 0;
	private _min = NIC_PATROL_pauseMin min NIC_PATROL_pauseMax;
	private _max = NIC_PATROL_pauseMin max NIC_PATROL_pauseMax;
	private _hours = _min + random (_max - _min);
	_ship setVariable ["NIC_PATROL_pause", _hours * 3600];
	_ship setVariable ["NIC_PATROL_lastPass", time];
	["PAUSE", format ["the ship stops for %1 in-game hours", _hours toFixed 1], true, _ship] call NIC_PATROL_fnc_log;
};
_ship setVariable ["NIC_PATROL_sincePause", _since];
