/*
	Course to the tanker (rules of Chris, 27.12.2026): straight if the line is free, 3000 m clear of the coast. Otherwise around the island,
	4 to 5 km off the coast, in both directions. The first waypoint with a free line to the tanker is the way out, the shorter course counts.
	[from, to, ship] call NIC_SERVICE_fnc_course   (scheduled)
	Returns [points with the tanker as the last one, the first one can be reached in a straight line], [] = no course.
*/
params ["_from", "_to", "_ship"];
[] call NIC_PATROL_fnc_scan;
private _start = diag_tickTime;
private _depth = ([_ship] call NIC_PATROL_fnc_draft) select 0;
if ([_from, _to, 3000, _depth] call NIC_SERVICE_fnc_free) exitWith {
	["COURSE", format ["free line to the tanker, %1 km", ((_from distance2D _to) / 1000) toFixed 1], true, _ship] call NIC_PATROL_fnc_log;
	[[_to], true]
};

([4000, _depth] call NIC_PATROL_fnc_contour) params [["_points", []], ["_out", []]];
if (_points isEqualTo []) then {
	([4700] call NIC_PATROL_fnc_farContour) params [["_p", []], ["_o", []]];
	_points = _p;
	_out = _o;
};
private _n = count _points;
if (_n < 10) exitWith {[]};
private _cell = NIC_PATROL_grid select 0;
private _nearest = 0;
private _best = 1e9;
{
	private _d = _x distance2D _from;
	if (_d < _best) then {_best = _d; _nearest = _forEachIndex;};
} forEach _points;
private _fnc_place = {
	params ["_i", "_off"];
	_i = ((_i % _n) + _n) % _n;
	private _p = _points select _i;
	private _o = _out select _i;
	[(_p select 0) + (_o select 0) * _off, (_p select 1) + (_o select 1) * _off]
};

private _courses = [];
private _lengths = [];
{
	private _dir = _x;
	private _path = [];
	private _i = _nearest;
	private _walked = 0;
	private _escape = false;
	private _cur = [_i, random 800] call _fnc_place;
	_path pushBack _cur;
	private _run = true;
	while {_run && {_walked < _n}} do {
		if ([_cur, _to, 3000, _depth] call NIC_SERVICE_fnc_free) then {
			_escape = true;
			_run = false;
		} else {
			// next waypoint 2 to 6 km on, closer if land is in between
			private _cells = ceil ((2000 + random 4000) / _cell);
			private _next = [];
			while {_next isEqualTo [] && {_cells > 1}} do {
				private _p = [_i + _dir * _cells, random 800] call _fnc_place;
				if ([_cur, _p, 3000, _depth] call NIC_SERVICE_fnc_free) then {_next = _p;} else {_cells = floor (_cells * 0.8);};
			};
			if (_next isEqualTo []) then {_run = false;} else {
				_i = _i + _dir * _cells;
				_walked = _walked + _cells;
				_cur = _next;
				_path pushBack _cur;
			};
		};
	};
	if (_escape) then {
		// the ship does not have to start at the nearest point
		while {count _path > 1 && {[_from, _path select 1, 3000, _depth] call NIC_SERVICE_fnc_free}} do {_path deleteAt 0;};
		_path pushBack _to;
		private _len = 0;
		private _last = _from;
		{_len = _len + (_last distance2D _x); _last = _x;} forEach _path;
		_courses pushBack [_len, _dir, _path];
		_lengths pushBack format ["%1 %2 km", ["anticlockwise", "clockwise"] select (_dir > 0), (_len / 1000) toFixed 1];
	};
} forEach [1, -1];
if (_courses isEqualTo []) exitWith {
	["COURSE", "no course to the tanker found", true, _ship] call NIC_PATROL_fnc_log;
	[]
};
_courses sort true;
private _path = (_courses select 0) select 2;
// Start in a bay: the way out is closer than 3000 m to the coast anyway. Is the line to the next point no worse than the one to the first, the
// first one is a detour for nothing (Chris, 28.12.2026)
private _fnc_near = {		// [smallest distance to the coast, metres of the line closer than 3000 m]
	params ["_a", "_b"];
	private _len = (_a distance2D _b) max 1;
	private _min = 1e6;
	private _bad = 0;
	for "_s" from 0 to _len step 200 do {
		private _q = [(_a select 0) + ((_b select 0) - (_a select 0)) * _s / _len, (_a select 1) + ((_b select 1) - (_a select 1)) * _s / _len];
		private _d = [_q, 3000] call NIC_PATROL_fnc_coastDist;
		if (getTerrainHeightASL _q > -_depth) then {_d = 0;};
		_min = _min min _d;
		if (_d < 3000) then {_bad = _bad + 200;};
	};
	[_min, _bad]
};
while {count _path > 1 && {
	([_from, _path select 0] call _fnc_near) params ["_min1", "_bad1"];
	([_from, _path select 1] call _fnc_near) params ["_min2", "_bad2"];
	_bad1 > 0 && {_min2 >= 500} && {_min2 >= _min1 * 0.9} && {_bad2 <= _bad1 + 1000}
}} do {_path deleteAt 0;};
["COURSE", format ["around the island: %1. Takes the shorter one, %2 waypoints, worked out in %3 s", _lengths joinString ", ", count _path, (diag_tickTime - _start) toFixed 1], true, _ship] call NIC_PATROL_fnc_log;
[_path, [_from, _path select 0, 3000, _depth] call NIC_SERVICE_fnc_free]
