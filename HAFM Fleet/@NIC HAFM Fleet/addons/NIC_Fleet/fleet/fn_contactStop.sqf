/*
	The ship has found something: it stops and fights, the patrol waits (concept of Chris, in-game time).
	30 minutes to 4 hours by chance, plus 10 minutes per soldier, 30 per vehicle, 60 per tank, 24 hours at most.
	Ends early when all targets are destroyed or forgotten. After it 6 hours without another stop, the ship fires while it sails on.
	[ship, in-game seconds since the last call] call NIC_FLEET_fnc_contactStop
	Returns true while the ship stops.
*/
params ["_ship", "_seconds"];
private _left = _ship getVariable ["NIC_FLEET_stop", 0];
private _rest = ((_ship getVariable ["NIC_FLEET_stopRest", 0]) - _seconds) max 0;
_ship setVariable ["NIC_FLEET_stopRest", _rest];
private _reports = _ship getVariable ["NIC_DRONE_ownReports", createHashMap];		// not for targets of other ships

if (_left <= 0 && {_rest > 0 || {count _reports == 0}}) exitWith {false};
private _counted = _ship getVariable ["NIC_FLEET_stopCounted", []];
private _begin = _left <= 0;
if (_begin) then {
	_counted = [];
	_left = 1800 + random 12600;
	_ship setVariable ["NIC_FLEET_stopSeen", time];
};
private _points = 0;
{
	if !(_x in _counted) then {
		_counted pushBack _x;
		_y params ["_obj"];
		_points = _points + ([[30, 60] select (_obj isKindOf "Tank"), 10] select (_obj isKindOf "CAManBase"));
	};
} forEach _reports;
_ship setVariable ["NIC_FLEET_stopCounted", _counted];
_left = (_left + _points * 60 - _seconds) min 86400;
if (_begin) then {
	["STOP", format ["has found something and stops for up to %1 in-game hours", (_left / 3600) toFixed 1], true, _ship] call NIC_PATROL_fnc_log;
};

if (count _reports > 0) then {_ship setVariable ["NIC_FLEET_stopSeen", time];};
private _quiet = time - (_ship getVariable ["NIC_FLEET_stopSeen", time]) > 60;
if (_left <= 0 || {_quiet}) exitWith {
	_ship setVariable ["NIC_FLEET_stop", 0];
	_ship setVariable ["NIC_FLEET_stopRest", 21600];
	["STOP", format ["over (%1), the patrol goes on", ["time is up", "no targets left"] select _quiet], true, _ship] call NIC_PATROL_fnc_log;
	false
};
_ship setVariable ["NIC_FLEET_stop", _left];
true
